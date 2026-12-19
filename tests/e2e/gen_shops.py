#!/usr/bin/env python3
"""Generates data and zero-stock-delay test objects for the e2e `shops` scenario.

Reads the map's placed shops (`projects/<map>/src/war3map.j`) and object data (`objects/war3map.w3{u,t}.txt`),
checks that every custom unit/item listed in any shop's `useu`/`usei` actually exists in the object data, and writes:
  - staged `objects/` copy with `usst = 0` / `isst = 0` on every shop unit/item (test build only, never released),
  - `05-e2e-shops-data.j` with the shop order, expected goods, and page-arrow transitions,
  - `shops_expect.json` for `tests/e2e/check_e2e.py`.
"""
import argparse
import json
import re
import shutil
import sys
from pathlib import Path

# Non-gameplay neutral units that happen to have usei in object data (lobby/mode decor).
IGNORED_SHOPS = {"h001", "h01G", "hhou"}

# Page-arrow dummy units mapped to the shop page rawcode Trig_page_system selects.
PAGE_ARROWS = {
    "h02U": "n02U",
    "h02V": "n00R",
    "h03P": "n03L",
    "h03O": "n02U",
    "h02X": "n02V",
    "h03S": "n03Z",
    "h02Y": "n02N",
    "h03T": "n02V",
    "h037": "n02Z",
    "h038": "n01Y",
}

# Pre-existing legacy stale IDs in shop usei/useu that predate 7.9.9W-rc6.
KNOWN_STALE = {
    "799x": {"n007": {"I032"}},
    "solo": {"n007": {"I032"}},
}


def is_custom_id(code: str) -> bool:
    """Whether a 4-char rawcode is a custom map object (has a digit in positions 1-3)."""
    return len(code) == 4 and any(c.isdigit() for c in code[1:])


def parse_object_fields(text: str) -> dict[str, dict[str, str]]:
    """Parses format-v3 object text into {code: {field: raw_value}}."""
    objs: dict[str, dict[str, str]] = {}
    cur = None
    for line in text.splitlines():
        m = re.match(r"^\[(\w{4})\b", line)
        if m:
            cur = m.group(1)
            objs.setdefault(cur, {})
        elif cur is not None:
            mf = re.match(r'^(\w+)\s+\w+\s*=\s*(.+?)(?:\s+#.*)?$', line)
            if mf:
                val = mf.group(2).strip().split(" @")[0].strip().strip('"')
                objs[cur][mf.group(1)] = val
    return objs


def zero_stock_delay(path: Path, codes: set[str], field: str) -> None:
    """Sets `field int = 0` on every object in `codes` inside a format-v3 object text file."""
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    out: list[str] = []
    cur: str | None = None
    seen_field = False
    found: set[str] = set()

    def flush_missing() -> None:
        if cur in codes and not seen_field:
            out.append(f"{field} int = 0")

    for line in lines:
        m = re.match(r"^\[(\w{4})\b", line)
        if m:
            flush_missing()
            cur = m.group(1)
            seen_field = False
            if cur in codes:
                found.add(cur)
            out.append(line)
            continue
        if cur in codes and re.match(rf"^{field}\s+int\s*=", line):
            out.append(f"{field} int = 0")
            seen_field = True
            continue
        if cur in codes and line.strip() == "" and not seen_field:
            out.append(f"{field} int = 0")
            seen_field = True
        out.append(line)
    flush_missing()

    for code in sorted(codes - found):
        out.extend(["", f"[{code}]", "end = base", f"{field} int = 0"])
    path.write_text("\n".join(out) + "\n", encoding="utf-8")


def build_plan(map_name: str, project_dir: Path) -> tuple[list[dict], list[dict], set[str], set[str]]:
    """Collects placed gameplay shops, their goods, and page transitions from the project."""
    w3u = parse_object_fields((project_dir / "objects" / "war3map.w3u.txt").read_text(encoding="utf-8", errors="replace"))
    w3t = parse_object_fields((project_dir / "objects" / "war3map.w3t.txt").read_text(encoding="utf-8", errors="replace"))
    w3j = (project_dir / "src" / "war3map.j").read_text(encoding="utf-8", errors="replace")

    placed: set[str] = set(re.findall(r"BlzCreateUnitWithSkin\([^,]+,\s*'(\w{4})'", w3j))
    stale_map = KNOWN_STALE.get(map_name, {})

    shops_by_id: dict[str, dict] = {}
    all_units: set[str] = set()
    all_items: set[str] = set()
    missing: list[str] = []

    for sid in sorted(placed):
        if sid in IGNORED_SHOPS or sid not in w3u:
            continue
        u = w3u[sid]
        raw_u = [x.strip() for x in u.get("useu", "").split(",") if x.strip()]
        raw_i = [x.strip() for x in u.get("usei", "").split(",") if x.strip()]
        if not raw_u and not raw_i:
            continue

        arrows: list[tuple[str, str]] = []
        goods_u: list[str] = []
        goods_i: list[str] = []
        stale = stale_map.get(sid, set())

        for code in raw_u:
            if code in PAGE_ARROWS:
                arrows.append((code, PAGE_ARROWS[code]))
                all_units.add(code)
            elif code in stale:
                continue
            else:
                if is_custom_id(code) and code not in w3u:
                    missing.append(f"{sid}.useu:{code}")
                goods_u.append(code)
                all_units.add(code)

        for code in raw_i:
            if code in stale:
                continue
            if is_custom_id(code) and code not in w3t:
                missing.append(f"{sid}.usei:{code}")
            goods_i.append(code)
            all_items.add(code)

        shops_by_id[sid] = {
            "id": sid,
            "units": goods_u,
            "items": goods_i,
            "arrows": arrows,
            "apiv": "Apiv" in u.get("uabi", ""),
            "slots": 12 if (len(goods_u) + len(goods_i)) >= 12 else 11,
        }

    # Drop hidden (Apiv) shops that no visible shop's page arrow can reach (e.g. legacy Creep Shop #3 n03L).
    reachable: set[str] = {sid for sid, s in shops_by_id.items() if not s["apiv"]}
    changed = True
    while changed:
        changed = False
        for sid in list(reachable):
            for _, target in shops_by_id[sid]["arrows"]:
                if target in shops_by_id and target not in reachable:
                    reachable.add(target)
                    changed = True
    shops_by_id = {sid: s for sid, s in shops_by_id.items() if sid in reachable}

    if missing:
        sys.exit(f"gen_shops: shop(s) list missing custom object(s): {', '.join(missing)}")

    # Order: multi-page chains first (so Page 2 is tested right after clicking Next Page), then single-page shops.
    steps: list[dict] = []
    pages: list[dict] = []
    visited: set[str] = set()

    # Follow two-way chains starting from visible root pages (not Apiv).
    for root in ("n00R", "n01Y"):
        if root not in shops_by_id:
            continue
        cur = root
        chain_visited: set[str] = set()
        while cur and cur in shops_by_id and cur not in chain_visited:
            chain_visited.add(cur)
            visited.add(cur)
            s = shops_by_id[cur]
            nxt_arrow = next(((a, t) for a, t in s["arrows"] if t in shops_by_id), None)
            select_by_script = (cur == root)
            steps.append({
                "shop": cur,
                "select_script": select_by_script,
                "slots": s["slots"],
                "units": s["units"],
                "items": s["items"],
                "arrow": nxt_arrow[0] if nxt_arrow else "",
                "arrow_to": nxt_arrow[1] if nxt_arrow else "",
            })
            if nxt_arrow:
                pages.append({"from": cur, "arrow": nxt_arrow[0], "to": nxt_arrow[1]})
                cur = nxt_arrow[1]
            else:
                cur = ""

    # Remaining shops (including any standalone page like n03L that links back to n02U).
    for sid in sorted(shops_by_id):
        if sid in visited:
            continue
        s = shops_by_id[sid]
        nxt_arrow = next(((a, t) for a, t in s["arrows"] if t in shops_by_id), None)
        steps.append({
            "shop": sid,
            "select_script": True,
            "slots": s["slots"],
            "units": s["units"],
            "items": s["items"],
            "arrow": nxt_arrow[0] if nxt_arrow else "",
            "arrow_to": nxt_arrow[1] if nxt_arrow else "",
        })
        if nxt_arrow:
            pages.append({"from": sid, "arrow": nxt_arrow[0], "to": nxt_arrow[1]})

    return steps, pages, all_units, all_items


def emit_jass(steps: list[dict]) -> str:
    """Renders 05-e2e-shops-data.j with the ordered shop test table and each shop's goods."""
    lines = [
        "// generated by tests/e2e/gen_shops.py: every placed gameplay shop, its goods, and its page arrows.",
        "globals",
        "    integer FF_SH_n = 0",
        "    integer array FF_SH_shop",
        "    boolean array FF_SH_select",
        "    integer array FF_SH_start",
        "    integer array FF_SH_count",
        "    integer array FF_SH_arrow",
        "    integer array FF_SH_arrowTo",
        "    integer FF_SH_gn = 0",
        "    integer array FF_SH_good",
        "endglobals",
        "",
        "function FF_SH_Add takes integer shop, boolean sel, integer start, integer count, integer arrow, integer arrowTo returns nothing",
        "    set FF_SH_shop[FF_SH_n] = shop",
        "    set FF_SH_select[FF_SH_n] = sel",
        "    set FF_SH_start[FF_SH_n] = start",
        "    set FF_SH_count[FF_SH_n] = count",
        "    set FF_SH_arrow[FF_SH_n] = arrow",
        "    set FF_SH_arrowTo[FF_SH_n] = arrowTo",
        "    set FF_SH_n = FF_SH_n + 1",
        "endfunction",
        "",
        "function FF_SH_AddGood takes integer rawId returns nothing",
        "    set FF_SH_good[FF_SH_gn] = rawId",
        "    set FF_SH_gn = FF_SH_gn + 1",
        "endfunction",
        "",
        "function FF_SH_LoadData takes nothing returns nothing",
    ]
    offset = 0
    for st in steps:
        sel = "true" if st["select_script"] else "false"
        goods = [*st["units"], *st["items"]]
        arrow = f"'{st['arrow']}'" if st["arrow"] else "0"
        arrow_to = f"'{st['arrow_to']}'" if st["arrow_to"] else "0"
        lines.append(f"    call FF_SH_Add('{st['shop']}', {sel}, {offset}, {len(goods)}, {arrow}, {arrow_to})")
        for g in goods:
            lines.append(f"    call FF_SH_AddGood('{g}')")
        offset += len(goods)
    lines.append("endfunction")
    return "\n".join(lines) + "\n"


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--map", required=True, choices=["799x", "solo"])
    ap.add_argument("--project", required=True, type=Path)
    ap.add_argument("--out-jass", required=True, type=Path)
    ap.add_argument("--out-expect", required=True, type=Path)
    ap.add_argument("--out-objects", required=True, type=Path)
    args = ap.parse_args()

    steps, pages, all_units, all_items = build_plan(args.map, args.project)
    args.out_jass.parent.mkdir(parents=True, exist_ok=True)
    args.out_jass.write_text(emit_jass(steps), encoding="utf-8")

    expect = {
        "map": args.map,
        "shops": [
            {"id": st["shop"], "units": st["units"], "items": st["items"]}
            for st in steps
        ],
        "pages": pages,
    }
    args.out_expect.write_text(json.dumps(expect, indent=2) + "\n", encoding="utf-8")

    if args.out_objects.exists():
        shutil.rmtree(args.out_objects)
    shutil.copytree(args.project / "objects", args.out_objects)
    zero_stock_delay(args.out_objects / "war3map.w3u.txt", all_units, "usst")
    zero_stock_delay(args.out_objects / "war3map.w3t.txt", all_items, "isst")
    print(f"gen_shops: {len(steps)} shops, {len(all_units)} units, {len(all_items)} items, {len(pages)} page arrows")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

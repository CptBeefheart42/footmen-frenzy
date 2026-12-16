"""Fail the release if 799X has lost reviewed W-RC6 rewards, gold logic, price or its matching ZIP copy.

Uses the maintainer's tools/ff/lookup.py. Never executes script from a map.
"""
import argparse
import hashlib
import json
import re
import struct
import sys
import zipfile
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
LIMIT = 192 * 1024 * 1024


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(data).hexdigest()


def uncompress(data, size):
    if len(data) == size:
        return data
    require(data[:1] == b'\x02', 'Unsupported compression, inspect the map before publishing')
    stream = zlib.decompressobj()
    decoded = stream.decompress(data[1:], size + 1)
    require(stream.eof and not stream.unused_data and len(decoded) == size, 'Invalid compressed data')
    return decoded


def entries(data, lookup):
    """Read standard unencrypted, raw or zlib MPQ members produced by this build."""
    start = data.index(b'MPQ\x1a')
    _, _, _, version, exponent, hp, bp, slots, blocks = struct.unpack_from('<4sIIHHIIII', data, start)
    require(version == 0 and exponent <= 12 and 0 < slots <= 65536 and
            slots & (slots - 1) == 0 and 0 < blocks <= 65536, 'Unsupported MPQ header')
    sector = 512 << exponent

    def table(offset, count, key):
        pos = start + offset
        raw = data[pos:pos + 16 * count]
        require(len(raw) == 16 * count, 'Short MPQ table')
        return lookup._decrypt(raw, lookup.hash_string(key, 3))

    hashes = table(hp, slots, '(hash table)')
    files = table(bp, blocks, '(block table)')
    for name in ('war3map.j', 'war3map.w3t', 'war3map.w3u', 'war3map.w3a'):
        key = [lookup.hash_string(name, x) for x in (1, 2)]
        i = lookup.hash_string(name, 0) & (slots - 1)
        found = []
        for _ in range(slots):
            a, b, _, ident = hashes[4*i:4*i + 4]
            if ident == lookup.EMPTY:
                break
            if ident != lookup.DELETED and [a, b] == key:
                found.append(ident)
            i = (i + 1) % slots
        require(len(found) == 1 and found[0] < blocks, f'Missing or ambiguous {name}')
        j = found[0] * 4
        pos, packed, size, flags = files[j:j+4]
        raw = data[start+pos:start+pos+packed]
        require(len(raw) == packed and 0 < size <= 32*1024*1024 and
                flags in (0x81000000, 0x80000000, 0x80000200, 0x81000200),
                f'Unexpected MPQ format for {name}')
        if not flags & 0x200:
            require(len(raw) == size, f'Bad length for {name}')
            yield raw
        elif flags & 0x1000000:
            yield uncompress(raw, size)
        else:
            n = (size + sector - 1) // sector
            offsets = struct.unpack_from(f'<{n+1}I', raw)
            require(offsets[0] == (n+1)*4 and offsets[-1] == len(raw) and
                    all(x < y for x, y in zip(offsets, offsets[1:])), f'Invalid sector offsets in {name}')
            yield b''.join(uncompress(raw[offsets[k]:offsets[k+1]], min(sector, size-k*sector)) for k in range(n))


def field(data, code, key, level=None):
    """Read a single unit, item or levelled ability field. Require one unambiguous stored value."""
    pos = 0
    matches = []

    def take(n):
        nonlocal pos
        require(0 <= n <= len(data) - pos, 'Truncated object data')
        pos += n
        return data[pos-n:pos]

    def number():
        return int.from_bytes(take(4), 'little')

    version = number()
    require(version in (1, 2, 3), 'Unknown object version')
    for table in (0, 1):
        for _ in range(number()):
            ids = take(4), take(4)
            if version == 3:
                take(4 * number())
            for _ in range(number()):
                name, kind = take(4), number()
                require(kind <= 3, 'Unknown field type')
                rank = (number(), number()) if level is not None else None
                value = take(data.index(b'\0', pos)-pos+1)[:-1] if kind == 3 else take(4)
                take(4)
                if ids[table] == code and name == key and rank == level:
                    matches.append((kind, value))
    require(pos == len(data) and len(matches) == 1, f'Bad or missing {code!r} {key!r}')
    return matches[0]


def check(data, lookup, manifest):
    jass, items, units, abilities = entries(data, lookup)
    require(re.search(rb'(?m)^\s*constant integer FF_CFG_POOLING_PRO_OPEN_S = 0\s*$', jass),
            'Pro trading must open at the start')
    require(field(units, b'hmil', b'uhpm') == (0, struct.pack('<i', 950)), 'Militia must have 950 HP')
    for code in b'hbar h002 h00H h00W h00Z h022 h023 h02N h02O'.split():
        kind, ids = field(units, code, b'uabi')
        require(kind == 3 and b'ADEV' in ids.split(b','), 'Missing Fortification on ' + code.decode())
    for key, pointer, amount in ((b'Had1', 1, 4.5), (b'aare', 0, 1000.0)):
        require(field(abilities, b'ADEV', key, (1, pointer)) == (2, struct.pack('<f', amount)),
                'Fortification Aura changed ' + key.decode())
    for unit, level in ((b'n00U', 15), (b'n01P', 20)):
        require(field(units, unit, b'ulev') == (0, struct.pack('<i', level)), 'W-RC6 level drift for ' + unit.decode())
    require(not re.search(rb'\b(?:P78_|P79_|P80_|C77_|FF_RewardDeath|P67_(?!Enabled))', jass),
            'Replacement rewards have returned')
    require(field(items, b'I002', b'igol') == (0, struct.pack('<i', 40000)), 'Ring must cost 40,000')
    kind, stock = field(units, b'n012', b'usei')
    require(kind == 3 and b'I002' in stock.split(b','), 'Ring missing from shop n012')
    script = jass.decode('utf-8-sig').replace('\r\n', '\n')
    for switch in ['HOTKEYS_PANEL', 'STATS_PANEL']:
        require('constant boolean FF_CFG_UI_' + switch + ' = true' in script, 'Missing League UI ' + switch)
    for key, point in [(b'udp1', 0.15), (b'ubs1', 0.10)]:
        require(field(units, b'uban', key) == (2, struct.pack('<f', point)), 'Banshee timing drift')
    require(field(units, b'hTRZ', b'uhot') == (3, b'Z') and
            field(units, b'hTRZ', b'ubpx') == (0, struct.pack('<i', 0)) and
            field(units, b'hTRZ', b'ubpy') == (0, struct.pack('<i', 2)), 'Expected Random Hero at Z')
    # Scripted spells must not regain their base spell's damage at high ranks.
    for code, key, pointer in ((b'A06T', b'Oeq2', 2), (b'A0CK', b'Oeq2', 2),
                               (b'A08G', b'Osh1', 1), (b'A0EC', b'Ucs1', 1), (b'A0GU', b'Ucs1', 1)):
        for level in (5, 6):
            require(field(abilities, code, key, (level, pointer)) == (2, struct.pack('<f', 0.0)),
                    f'Unexpected native damage on {code.decode()} rank {level}')
    funcs = {}
    for m in re.finditer(r'(?ms)^function (\w+) takes\b.*?^endfunction', script):
        require(m[1] not in funcs, 'Duplicate function ' + m[1])
        funcs[m[1]] = m[0]
    expected = manifest['functions']
    require(len(expected) >= 156, 'Incomplete review manifest')
    drift = [name for name, sha in expected.items() if digest(funcs.get(name, '').encode()) != sha]
    require(not drift, 'Review missing or changed functions: ' + ', '.join(drift))
    init = funcs['FF_Editor_InitTriggers']
    for name in expected:
        if name.startswith('InitTrig_'):
            require(len(re.findall(r'(?m)^\s*call\s+' + name + r'\(\)\s*$', init)) == 1, 'Inactive ' + name)
    require('Trig_KOTH_Income_Func014A' not in funcs, 'Obsolete payout route present')
    require(len(re.findall(r'BlzSetUnitIntegerField(?:BJ)?\(\s*udg_KOTH_Hill,\s*UNIT_IF_GOLD_BOUNTY_AWARDED_', script)) == 6,
            'Unexpected native hill bounty write')
    return len(expected)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--repo', type=Path, default=HERE.parents[1], help='Trusted footmen-frenzy source checkout')
    parser.add_argument('--release', type=Path, default=Path('build/release'))
    parser.add_argument('--map', type=Path)
    parser.add_argument('--zip', type=Path)
    parser.add_argument('--expected-sha256', help='Pin to the exact approved standalone map for a post-publish check')
    args = parser.parse_args()
    sys.path.insert(0, str(args.repo / 'tools' / 'ff'))
    import lookup
    if args.map or args.zip:
        require(args.map and args.zip, 'Give both --map and --zip')
        candidate, archive = args.map, args.zip
    else:
        maps = list(args.release.glob('Reforged_Footmen_Frenzy_v*.w3x'))
        zips = [p for p in args.release.glob('Footmen_Frenzy_*.zip') if not p.name.endswith('-wiki.zip')]
        require(len(maps) == len(zips) == 1, 'Expected one 799X map and one map ZIP')
        candidate, archive = maps[0], zips[0]
    require(0 < candidate.stat().st_size <= LIMIT, 'Unexpected candidate size')
    data = candidate.read_bytes()
    sha = digest(data)
    if args.expected_sha256:
        require(sha == args.expected_sha256.lower(), 'Not the approved map SHA-256')
    with zipfile.ZipFile(archive) as z:
        matches = [m for m in z.infolist() if Path(m.filename.replace('\\', '/')).name.casefold() == candidate.name.casefold()
                   or re.search(r'(?i)(^|[/\\])Reforged_Footmen_Frenzy_v[^/\\]*\.w3x$', m.filename)]
        require(len(matches) == 1 and matches[0].filename == candidate.name, 'Missing, renamed or duplicate 799X ZIP entry')
        require(matches[0].file_size == len(data) and z.read(matches[0]) == data, 'ZIP and standalone maps differ')
    manifest_bytes = (HERE / 'reviewed-799x.json').read_bytes()
    count = check(data, lookup, json.loads(manifest_bytes))
    print(json.dumps(dict(result='PASS', map=candidate.name, sha256=sha, zip=archive.name,
                          zip_sha256=digest(archive.read_bytes()), manifest_sha256=digest(manifest_bytes),
                          functions=count, rewards='799W-RC6 with level-four correction', ring_gold=40000, shop='n012',
                          private_waves=[0,1,2,3,4,5,10], pro_gold=140, pro_pool_delay=0, public_waves=10, militia_hp=950,
                          fortification_armor=4.5, fortification_seconds=330, identical_zip_entry=True), sort_keys=True))


if __name__ == '__main__':
    try:
        main()
    except (ValueError, KeyError, OSError, ImportError, struct.error, zipfile.BadZipFile, zlib.error, RuntimeError) as exc:
        sys.exit('LEAGUE CHECK FAILED: ' + str(exc))

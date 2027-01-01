"""Checks the keys the map presses for a hero skill (FF_HK_LoadKeys in 51o-settings-hotkeys.j of 799X).

A player's own skill key makes the map press the key Warcraft III has for that skill: Z, X, C or V by its place in the
lowest row of the command card, or the key FF_HK_LoadKeys lists for the skill. A skill missing there would do nothing.
"""
from __future__ import annotations

import dataclasses
import re
from pathlib import Path

ADDON = '51o-settings-hotkeys.j'
ROW_KEYS = 'ZXCV'
SKILL_ROW = 2


@dataclasses.dataclass(frozen=True)
class Skill:
    """A hero skill's button: its ability code, place on the command card and key."""
    code: str
    x: int
    y: int
    key: str


@dataclasses.dataclass(frozen=True)
class Listed:
    """A skill of FF_HK_LoadKeys: the key the map presses and its own place, -1 for the one in the map's data."""
    key: str
    place: int


def listed(addons: Path) -> dict[str, Listed]:
    """Ability code -> its entry in FF_HK_LoadKeys; empty when the map has no such addon."""
    source = addons / ADDON
    if not source.is_file():
        return {}
    return {code: Listed(key, int(place)) for code, key, place in
            re.findall(r"FF_HK_Other\('(\w{4})', \"(\w)\", (-?\d)\)", source.read_text(encoding='utf-8'))}


def heroes(catalog: dict) -> dict[str, list[Skill]]:
    """Hero code -> its skills with a key, from a wiki export, the game's standard heroes included."""
    objects, found = catalog['objects'], {}
    for hero in (entry for entry in objects.values() if entry['group'] == 'heroes'):
        skills = found.setdefault(hero['id'], [])
        for code in next((field['ids'] for field in hero['linked_fields'] if field['field'] == 'uhab'), []):
            cast = ((objects.get(f'abilities/{code}') or {}).get('command') or {}).get('cast') or {}
            if cast.get('key'):
                skills.append(Skill(code, int(cast.get('x') or 0), int(cast.get('y') or 0), cast['key'].upper()))
    return found


def pressed(skill: Skill, others: dict[str, Listed]) -> tuple[int, str]:
    """The place (0-3) and the key the map has for a skill; (-1, '') when it would do nothing."""
    other = others.get(skill.code)
    place = other.place if other and other.place >= 0 else skill.x if skill.y == SKILL_ROW else -1
    if not 0 <= place < len(ROW_KEYS):
        return -1, ''
    return place, other.key if other else ROW_KEYS[place]


def mismatches(known: dict[str, list[Skill]], others: dict[str, Listed]) -> list[str]:
    """What is wrong with the list, in words: a skill with another key than the map presses, two skills of a hero on
    one key, and a listed skill no hero has."""
    wrong = set()
    for hero, skills in known.items():
        places = {}
        for skill in skills:
            place, key = pressed(skill, others)
            if key != skill.key:
                wrong.add(f"{skill.code}: the game's key is {skill.key}, the map presses {key or 'none'}: {ADDON}")
            first = places.setdefault(place, skill)
            if first.key != skill.key:
                wrong.add(f'{hero}: {first.code} and {skill.code} are both skill {place + 1}: {ADDON}')
    used = {skill.code for skills in known.values() for skill in skills}
    return sorted(wrong) + [f'{code}: no hero has this skill: {ADDON}' for code in sorted(set(others) - used)]

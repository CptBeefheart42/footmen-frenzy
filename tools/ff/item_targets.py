"""Checks which items the map takes for ones that need a target (FF_IT_LoadAimed in 51m-settings-items.j of 799X).

A player's own item key uses an item at once, or waits for a click when the item needs a target. The game does not tell
a map which ones do, so the map has a list of item types. An item missing there would do nothing.
"""
from __future__ import annotations

import re
from pathlib import Path

ADDON = '51m-settings-items.j'
# Warcraft III's abilities that need a unit or a place, as far as items of our maps are based on them
AIMED_BASES = {
    'ACsh': 'Shockwave', 'ACsi': 'Silence', 'ACsl': 'Sleep', 'AIbg': 'tiny building', 'AIbk': 'Blink',
    'AIbl': 'tiny building', 'AIdi': 'Dispel', 'AIhw': 'Healing Ward', 'AIil': 'Illusions', 'AIin': 'Inferno',
    'AImt': 'Staff of Teleportation', 'AIpw': 'Purge', 'AIrl': 'Healing Salve', 'AIse': 'Silence',
    'AIsw': 'Sentry Ward', 'AItp': 'Town Portal', 'ANcl': 'Channel', 'ANpr': 'Preservation', 'AOeq': 'Earthquake',
    'Aam2': 'Anti-magic Shell', 'Aens': 'Ensnare', 'Afod': 'Finger of Death', 'Arej': 'Rejuvenation',
    'Asta': 'Stasis Trap', 'Aste': 'Mana Steal',
}


def listed(addons: Path) -> set[str]:
    """The item codes in FF_IT_LoadAimed; empty when the map has no such addon."""
    source = addons / ADDON
    return set(re.findall(r"FF_IT_Aim\('(\w{4})'\)", source.read_text(encoding='utf-8'))) if source.is_file() else set()


def aimed(catalog: dict) -> dict[str, str]:
    """Code -> name of every item with an ability that needs a target, from a wiki export."""
    objects, found = catalog['objects'], {}
    for item in (entry for entry in objects.values() if entry['group'] == 'items'):
        codes = next((field['ids'] for field in item['linked_fields'] if field['field'] == 'iabi'), [])
        if any(((objects.get(f'abilities/{code}') or {}).get('parent') or code) in AIMED_BASES for code in codes):
            found[item['id']] = item['name']
    return found


def mismatches(needed: dict[str, str], known: set[str]) -> list[str]:
    """What is missing in the list, in words. An item too many does no harm: it is not in the game."""
    return [f'{code}: {name} needs a target, but {ADDON} does not list it'
            for code, name in sorted(needed.items()) if code not in known]

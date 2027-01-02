"""Who owns the skins of a map's shop: reads the list of owners and turns it into the map's addon.

The list is JSON, `{"groups": {"<group>": ["Name#1234", ...]}}`: a file of the project (skin-owners.json) for test
maps, and what the league's website answers at /skin_owners for a release.
"""
from __future__ import annotations

import json
import re
from pathlib import Path

ADDON = '07-skin-owners.j'
SKIN_LIST = '52a-skins-list.j'
_BATTLETAG = re.compile(r'[^\W\d_]\w{1,11}#\d{3,8}')
_GROUP = re.compile(r'^\s*set \w+ = FF_SK_Group\("(\w+)", "[^"]+"\)', re.M)


def groups(addons: Path) -> list[str]:
    """The groups of people the map's skins are for, as its skin list names them."""
    return _GROUP.findall((addons / SKIN_LIST).read_text(encoding='utf-8'))


def read(path: Path, wanted: list[str]) -> dict[str, list[str]]:
    """The owners of every wanted group. Other groups of the list are left out: the map has no skins for them.

    Raises:
        ValueError: The file is no list of owners, a wanted group is missing or has nobody in it, or an entry is no
            battletag. A map is not built then, because people would lose their skins with it.
    """
    try:
        listed = json.loads(path.read_text(encoding='utf-8'))['groups']
        found = {group: listed[group] for group in wanted}
    except KeyError as error:
        raise ValueError(f'{path.name}: no owners of skins for {error}') from error
    except (ValueError, TypeError) as error:
        raise ValueError(f'{path.name} is no list of skin owners: {error}') from error
    for group, battletags in found.items():
        if not isinstance(battletags, list) or not battletags:
            raise ValueError(f'{path.name}: nobody owns the skins for "{group}"')
        for battletag in battletags:
            if not isinstance(battletag, str) or not _BATTLETAG.fullmatch(battletag):
                raise ValueError(f'{path.name}: not a battletag in "{group}": {battletag!r}')
    return found


def addon(owners: dict[str, list[str]]) -> str:
    """The addon with the owners: FF_OW_battletag and the group each belongs to, FF_OW_group."""
    entries = [(battletag, group) for group, battletags in owners.items() for battletag in battletags]
    sets = [f'    set FF_OW_battletag[{number}] = "{battletag}"\n    set FF_OW_group[{number}] = "{group}"\n'
            for number, (battletag, group) in enumerate(entries, 1)]
    return ('// Who owns the skins of the shop, written by ff build (docs/skins.md).\n'
            'globals\n'
            f'    constant integer FF_OW_COUNT = {len(entries)}\n'
            '    string array FF_OW_battletag\n    string array FF_OW_group\n'
            'endglobals\n\n'
            'function FF_OW_Init takes nothing returns nothing\n' + ''.join(sets) + 'endfunction\n')

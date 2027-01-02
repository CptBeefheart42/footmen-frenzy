"""Turns the map's own help texts into the pages "Commands" and "Credits" of the Settings window (F9).

The game puts a text of war3map.wts only where the World Editor would; a frame shows its name, "TRIGSTR_711". So the
build writes the texts into the script, line by line.
"""
from __future__ import annotations

import hotkeys
from repo import Project
from whats_new import jass_string

ADDON = '08-info-pages.j'
COMMANDS = 711
MODELS = 1060
LINKS = ['Discord: |cffffff00tiny.cc/footmen|r', 'Website and wiki: |cffffff00footmen-frenzy.com|r']


def pages(project: Project) -> dict[str, list[str]]:
    """Page name -> its lines. Credits are the links, who made the map, and who made its models."""
    strings = hotkeys.read_strings(project.src / 'war3map.wts')
    return {'Commands': strings[COMMANDS].splitlines(),
            'Credits': [*LINKS, '', *project.release.credits_line().split('|n'), '', *strings[MODELS].splitlines()]}


def addon(project: Project) -> str:
    """The addon with one function per page, FF_INFO_<page>, which fills a text box."""
    functions = []
    for name, lines in pages(project).items():
        # a box leaves out a line without any letter
        calls = ''.join(f'    call BlzFrameAddText(box, {jass_string(line.strip() or " ")})\n' for line in lines)
        functions.append(f'function FF_INFO_{name} takes framehandle box returns nothing\n{calls}endfunction\n')
    return '// The texts of the pages "Commands" and "Credits", made by ff build (tools/ff/info_texts.py).\n\n' + '\n'.join(functions)

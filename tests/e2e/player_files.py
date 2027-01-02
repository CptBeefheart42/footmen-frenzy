"""The files players keep on their own computer, for a game the e2e runner plays.

The maps read them at every start, so a choice left from another game would change a test. During a run the client has
only the files the run brings; its own ones are set aside and come back afterwards, also after a run that was broken off.
"""
from __future__ import annotations

import shutil
from pathlib import Path

NAMES = ("ff-settings.txt", "ff-skins.txt", "ff-config.txt", "FFR_Zoom.txt", "FF799X_Hotkeys.pld")
ASIDE = "player-files-aside"


def copy_files(data: Path, folder: Path) -> None:
    """Copies the player files of a running game: the game itself reads a file only once."""
    folder.mkdir(parents=True, exist_ok=True)
    for name in NAMES:
        if (data / name).is_file():
            shutil.copy2(data / name, folder / name)


class PlayerFiles:
    """The player files of a test client, for one run.

    Attributes:
        data: The game's CustomMapData folder.
        aside: Where the client's own files wait.
        folder: The run's files: brought into the game, and as the game left them afterwards; None for none.
    """

    def __init__(self, data: Path, root: Path, folder: Path | None = None):
        self.data, self.aside, self.folder = data, root / ASIDE, folder

    def _move(self, source: Path, target: Path) -> None:
        for name in NAMES:
            if (source / name).is_file():
                shutil.move(str(source / name), str(target / name))

    def _clear(self) -> None:
        for name in NAMES:
            (self.data / name).unlink(missing_ok=True)

    def __enter__(self) -> "PlayerFiles":
        self.data.mkdir(parents=True, exist_ok=True)
        if not self.aside.is_dir():
            self.aside.mkdir()
            self._move(self.data, self.aside)
        # a folder that is still there holds the client's own files from a run that was broken off
        self._clear()
        for name in NAMES if self.folder else ():
            if (self.folder / name).is_file():
                shutil.copy2(self.folder / name, self.data / name)
        return self

    def __exit__(self, *_) -> None:
        for name in NAMES if self.folder else ():
            (self.folder / name).unlink(missing_ok=True)
        if self.folder:
            self.folder.mkdir(parents=True, exist_ok=True)
            self._move(self.data, self.folder)
        self._clear()
        self._move(self.aside, self.data)
        self.aside.rmdir()

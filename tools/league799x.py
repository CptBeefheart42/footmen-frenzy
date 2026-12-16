"""Prepare the optional 799X League rules in a NEW local clone. Never edits the source checkout."""
from pathlib import Path
import argparse
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
RULES = Path('projects/799x/league-rules')
PARTS = ('rewards', 'private', 'troops', 'ring', 'random', 'spells')


def run(folder, *args):
    subprocess.run(args, cwd=folder, check=True)


def prepare(dest):
    if dest.exists():
        raise SystemExit(f'Choose an unused destination. {dest} already exists.')
    revision = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
    run(ROOT, 'git', 'clone', '--quiet', '--no-checkout', '--no-hardlinks', '--', str(ROOT), str(dest))
    run(dest, 'git', 'config', '--local', 'core.autocrlf', 'false')
    run(dest, 'git', 'checkout', '--quiet', '--detach', revision)
    # A local clone points origin at a folder. The runner needs an HTTPS LFS endpoint.
    # Do not copy a maintainer's private origin or give the review clone a push target.
    run(dest, 'git', 'remote', 'set-url', '--push', 'origin', 'disabled://review-only')
    run(dest, 'git', 'remote', 'set-url', 'origin', 'https://github.com/CptBeefheart42/footmen-frenzy.git')
    parts = [str(RULES / (name + '.patch')) for name in PARTS]
    # Stop on the first incompatible rule. No fuzzy three-way merge and no writes to the source checkout.
    for part in parts:
        run(dest, 'git', 'apply', '--index', '--whitespace=nowarn', part)
    if (ROOT / '.tools').is_dir():
        for name in ('blobs', 'lua', 'pjass', 'pjass.exe'):
            source = ROOT / '.tools' / name
            if source.is_dir():
                shutil.copytree(source, dest / '.tools' / name)
            elif source.is_file():
                (dest / '.tools').mkdir(exist_ok=True)
                shutil.copy2(source, dest / '.tools' / name)
    print(f'League rules staged on {revision} in {dest}. Inspect with git diff --cached.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('destination', type=Path, help='New directory for the League build')
    parser.add_argument('--check', action='store_true', help='Run the full map checks after staging')
    args = parser.parse_args()
    dest = args.destination.resolve()
    prepare(dest)
    if args.check:
        run(dest, sys.executable, 'tools/ff', 'check')


if __name__ == '__main__':
    main()

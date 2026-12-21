"""Compose any selection against an unmodified 7.10.0-rc3 checkout."""
import argparse
import hashlib
import json
import pathlib
import re
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
DATA = json.loads((HERE / 'rc3.json').read_text(encoding='utf8'))


def selection(names):
    result = []
    def include(key):
        if key not in DATA['picks']:
            raise SystemExit('Unknown pick ' + key + '. Try --list.')
        if key not in result:
            for dep in DATA['picks'][key]:
                include(dep)
            result.append(key)
    for key in sorted(set(names)):
        include(key)
    return result


def compose(root, names):
    # Each hunk addresses the original RC3 lines. Ignore unchanged context
    # when combining neighboring picks, but validate it against the original.
    inputs, edits, endings = {}, {}, {}
    for key in names:
        patch = (HERE / 'rc3' / (key + '.patch')).read_bytes().replace(b'\r\n', b'\n')
        for section in patch.split(b'diff --git ')[1:]:
            lines = section.split(b'\n')
            path = lines[2].decode().removeprefix('+++ b/')
            if path not in DATA['files'] or '..' in path or not path.startswith('projects/799x/'):
                raise SystemExit('Unexpected file ' + path)
            if path not in inputs:
                raw = (root / path).read_bytes()
                endings[path] = b'\r\n' if b'\r\n' in raw else b'\n'
                if hashlib.sha256(raw.replace(b'\r\n', b'\n')).hexdigest() != DATA['files'][path]:
                    raise SystemExit('Expected clean RC3 input for ' + path)
                inputs[path] = raw.split(b'\n')
                edits[path] = []
            cursor = None
            pending = []
            def flush():
                if pending:
                    edits[path].append((pending[0], cursor, pending[1:]))
                    pending.clear()
            for line in lines[3:]:
                if line.startswith(b'@@'):
                    flush()
                    cursor = int(re.match(rb'@@ -(\d+)', line)[1]) - 1
                elif line:
                    if line[:1] == b' ':
                        flush()
                    elif line[:1] in (b'-', b'+'):
                        if not pending:
                            pending.append(cursor)
                        if line[:1] == b'+':
                            pending.append(line[1:])
                            continue
                    else:
                        raise SystemExit('Invalid patch ' + key)
                    if inputs[path][cursor].removesuffix(b'\r') != line[1:]:
                        raise SystemExit('Context mismatch in ' + key + ' at ' + path)
                    cursor += 1
            flush()
    outputs = {}
    for path, changes in edits.items():
        start, result = 0, []
        for a, b, new in sorted(changes, key=lambda edit: edit[:2]):
            if a < start:
                raise SystemExit('Overlapping changes in ' + path)
            result.extend(inputs[path][start:a])
            result.extend(line + endings[path][:-1] for line in new)
            start = b
        result.extend(inputs[path][start:])
        outputs[path] = b'\n'.join(result)
    return outputs


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('picks', nargs='*')
    parser.add_argument('--root', type=pathlib.Path, default=pathlib.Path.cwd())
    parser.add_argument('--list', action='store_true')
    parser.add_argument('--all', action='store_true')
    parser.add_argument('--apply', action='store_true', help='write selected files and refresh hotkeys')
    args = parser.parse_args()
    if args.list:
        for name, deps in DATA['picks'].items():
            print(name, ('requires ' + ', '.join(deps)) if deps else '')
        return
    if not args.picks and not args.all:
        parser.error('provide pick names, --all or --list')
    names = selection(DATA['picks'] if args.all else args.picks)
    root = args.root.resolve()
    outputs = compose(root, names)
    print('Selected', ', '.join(names))
    print('Files', ', '.join(outputs))
    if not args.apply:
        print('Dry run passed. Add --apply to write.')
        return
    hotkeys = 'projects/799x/hotkeys.csv'
    if any('/objects/' in path for path in outputs):
        original = (root / hotkeys).read_bytes()
        if hashlib.sha256(original.replace(b'\r\n', b'\n')).hexdigest() != DATA['files'][hotkeys]:
            raise SystemExit('Expected clean RC3 hotkeys.csv')
        outputs[hotkeys] = original
    backups = {path: (root / path).read_bytes() for path in outputs}
    try:
        for path, data in outputs.items():
            (root / path).write_bytes(data)
        if hotkeys in outputs:
            subprocess.run([sys.executable, 'tools/ff', 'hotkeys', '799x'], cwd=root, check=True)
    except BaseException:
        for path, data in backups.items():
            (root / path).write_bytes(data)
        raise
    print('Applied. Build with python tools/ff build 799x')


if __name__ == '__main__':
    main()

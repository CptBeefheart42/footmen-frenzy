"""Cache the pinned public art used by the overnight ports. No credentials are needed."""
import hashlib
import json
import os
import tempfile
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = 'https://media.githubusercontent.com/media/NorthStarEnergy/Footmen-Frenzy/d4572b3296dbfe3546568e7f48ad6a2157690815/blobs/'
HASHES = set("""
076214ccc5b39ad232189944e4ed13aff618e76e07deeb02ce4a2d914cfe400a
a4deddab626e1d7f0d296720b73dc51141d134648dff227d67aa3802e0e8c1b1
73c10b2788323779bb6d490b559e0bbfb483989501588d0af7de52d934dda95a
513f61a3bc310b0d78bc11715f8eb0a4e09bcb2ecc4b7ae00e2022d43f601884
1faf0530e868ce5f57766596f38ae728e68dfa0e7abf295f37719b28785b9ed8
90e05fd83ece9cfef6300cfd850405bf3f8f8bca8e33f5a2541b2a2a1b81a7c7
e8e69fab015e305f06ec2a9bfe23fc38cf260ea7050ea7a21d43d4fe76072077
2fca226f7802d54f7caea3de8cedda80b7e3ddff02b0f0b4fc7c38cbe497bc34
736fff63d0a57077e1d1733fc95049f19e6baf905b4f7913d81d598c839140ec
feb1b99b31abf74c67df2bc7edac92386dc74b5c08cc2db3f0eb7cbb179e7fc7
650cf4b9aae783c388705a7c901266f079bb301fac5803930ba80d3311b9d76f
""".split())

def main():
    cache = ROOT / '.tools' / 'blobs'
    cache.mkdir(parents=True, exist_ok=True)
    required = {v['sha256']: v['size'] for family in ('799x','solo')
                for v in json.loads((ROOT/'projects'/family/'binaries.json').read_bytes()).values()
                if v['sha256'] in HASHES}
    for sha, size in sorted(required.items()):
        target = cache / sha
        if target.is_file() and hashlib.sha256(target.read_bytes()).hexdigest() == sha:
            continue
        with urllib.request.urlopen(SOURCE + sha, timeout=30) as response:
            data = response.read(size + 1)
        if len(data) != size or hashlib.sha256(data).hexdigest() != sha:
            raise ValueError('Art failed verification ' + sha)
        with tempfile.NamedTemporaryFile(dir=cache, delete=False) as temp:
            temp.write(data)
        os.replace(temp.name, target)
    print(f'Verified {len(required)} art files in {cache}')

if __name__ == '__main__':
    main()

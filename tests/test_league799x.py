"""The League command must never prepare a variant in an existing checkout."""
import tempfile
import unittest
from pathlib import Path
from tools import league799x


class LeagueIsolationTest(unittest.TestCase):
    def test_existing_directory_is_never_modified(self):
        with tempfile.TemporaryDirectory() as tmp:
            dest = Path(tmp)
            f = dest / 'keep.txt'
            f.write_bytes(b'keep')
            with self.assertRaises(SystemExit):
                league799x.prepare(dest)
            self.assertEqual(f.read_bytes(), b'keep')

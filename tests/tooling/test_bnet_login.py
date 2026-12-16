"""The Battle.net login's credentials file handling."""
import os
import tempfile
import unittest
from unittest.mock import patch
from pathlib import Path

from tests.e2e import bnet_login


class EnvFileTest(unittest.TestCase):

    def test_parse_env(self):
        text = ('# test account\n'
                'export FF_E2E_BNET_EMAIL="tester@example.org"\n'
                "  FF_E2E_BNET_PASSWORD='p=a#ss'  \n"
                'NOT A LINE\n')
        self.assertEqual(bnet_login.parse_env(text),
                         {"FF_E2E_BNET_EMAIL": "tester@example.org", "FF_E2E_BNET_PASSWORD": "p=a#ss"})

    def write(self, tmp, text, mode):
        f = Path(tmp) / "e2e-bnet.env"
        f.write_text(text)
        os.chmod(f, mode)
        return f

    def private_file(self, f):
        # The runner uses POSIX mode bits. Windows chmod changes only the read-only flag.
        # Keep testing the real fail-closed behavior and model 0600 just for the parsing path.
        if os.name != "nt":
            return bnet_login.creds(f)
        self.assertTrue(f.stat().st_mode & 0o077)
        with self.assertRaisesRegex(SystemExit, "readable by others"):
            bnet_login.creds(f)
        mode = f.stat()
        private = os.stat_result((mode.st_mode & ~0o077, *mode[1:]))
        original = Path.stat
        with patch.object(Path, "stat", lambda p, **kw: private if p == f else original(p, **kw)):
            return bnet_login.creds(f)

    def test_creds_from_a_private_file(self):
        with tempfile.TemporaryDirectory() as tmp:
            f = self.write(tmp, "FF_E2E_BNET_EMAIL=a@b.c\nFF_E2E_BNET_PASSWORD=x\n", 0o600)
            self.assertEqual(self.private_file(f), ("a@b.c", "x"))

    def test_refuses_a_file_others_can_read(self):
        with tempfile.TemporaryDirectory() as tmp:
            f = self.write(tmp, "FF_E2E_BNET_EMAIL=a@b.c\nFF_E2E_BNET_PASSWORD=x\n", 0o644)
            with self.assertRaises(SystemExit) as e:
                bnet_login.creds(f)
        self.assertIn("readable by others", str(e.exception))

    def test_refuses_missing_values(self):
        with tempfile.TemporaryDirectory() as tmp:
            f = self.write(tmp, "FF_E2E_BNET_EMAIL=a@b.c\n", 0o600)
            with self.assertRaisesRegex(SystemExit, "no credentials in"):
                self.private_file(f)


if __name__ == "__main__":
    unittest.main()

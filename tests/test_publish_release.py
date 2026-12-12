"""Tests of .github/scripts/publish_release.py against a local HTTP server that answers like the forge's release API."""
import contextlib
import importlib.util
import io
import json
import os
import tempfile
import threading
import unittest
import unittest.mock
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
NOTES = '## Footmen Frenzy 7.10.0-rc1\n\nDownload the zip.\n\n<!-- ff-release-manifest v1 {"maps":{}} -->\n'


def load_script():
    """The publish script as a module (it lives outside the import path)."""
    spec = importlib.util.spec_from_file_location('publish_release', ROOT / '.github/scripts/publish_release.py')
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


publish_release = load_script()


class Forge(BaseHTTPRequestHandler):
    """Keeps at most one release, in `server.release`, and creates, reads and edits it as the forge does."""

    def answer(self, code: int, body=None) -> None:
        """Sends `body` as JSON."""
        data = json.dumps(body).encode() if body is not None else b''
        self.send_response(code)
        self.send_header('Content-Length', str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def body(self) -> bytes:
        """The request's body."""
        return self.rfile.read(int(self.headers['Content-Length']))

    def do_GET(self):
        """The release of a tag."""
        release = self.server.release
        found = release is not None and self.path.endswith(f'/releases/tags/{release["tag_name"]}')
        self.answer(200, release) if found else self.answer(404, {})

    def do_POST(self):
        """Creates the release, or attaches a file to it."""
        data = self.body()
        if '/assets?name=' in self.path:
            assets = self.server.release['assets']
            assets.append({'id': len(assets) + 100, 'name': self.path.split('name=')[1]})
            return self.answer(201, assets[-1])
        self.server.release = {'id': 1, 'assets': [], **json.loads(data)}
        return self.answer(201, self.server.release)

    def do_PATCH(self):
        """Edits the release."""
        self.server.release.update(json.loads(self.body()))
        self.answer(200, self.server.release)

    def do_DELETE(self):
        """Removes one attached file."""
        asset = int(self.path.rsplit('/', 1)[1])
        self.server.release['assets'] = [a for a in self.server.release['assets'] if a['id'] != asset]
        self.answer(204)

    def log_message(self, *args):
        """Keeps the test output quiet."""


class PublishReleaseTest(unittest.TestCase):
    """A release gets its notes and zips, and keeps what was typed into it."""

    def setUp(self):
        self.forge = HTTPServer(('127.0.0.1', 0), Forge)
        self.forge.release = None
        threading.Thread(target=self.forge.serve_forever, daemon=True).start()
        self.addCleanup(self.forge.server_close)
        self.addCleanup(self.forge.shutdown)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        (self.folder / 'notes.md').write_text(NOTES, encoding='utf-8')
        (self.folder / 'Footmen_Frenzy_7.10.0-rc1.zip').write_bytes(b'zip')

    def publish(self, tag: str = '7.10.0-rc1') -> dict:
        """Runs the script for `tag` and returns the forge's release."""
        with unittest.mock.patch.object(publish_release, 'FOLDER', self.folder), \
                unittest.mock.patch.dict(os.environ, {'TOKEN': 'secret'}), \
                contextlib.redirect_stdout(io.StringIO()):
            publish_release.main(f'http://127.0.0.1:{self.forge.server_port}', tag, 'abc')
        return self.forge.release

    def test_a_pushed_tag_creates_the_release(self):
        release = self.publish()
        self.assertEqual((release['name'], release['body'], release['prerelease']), ('7.10.0-rc1', NOTES, True))
        self.assertEqual([a['name'] for a in release['assets']], ['Footmen_Frenzy_7.10.0-rc1.zip'])

    def test_a_tag_without_rc_is_a_full_release(self):
        self.assertFalse(self.publish('7.10.0')['prerelease'])

    def test_a_release_published_by_hand_keeps_its_title_and_text(self):
        self.forge.release = {'id': 1, 'tag_name': '7.10.0-rc1', 'name': 'The big one', 'assets': [],
                              'body': 'New heroes.\r\nNew taverns.\r\n'}
        release = self.publish()
        self.assertEqual(release['name'], 'The big one')
        self.assertEqual(release['body'], 'New heroes.\nNew taverns.\n\n' + NOTES)

    def test_a_rerun_replaces_notes_and_zips_instead_of_adding_them_again(self):
        self.forge.release = {'id': 1, 'tag_name': '7.10.0-rc1', 'name': '', 'assets': [], 'body': 'New heroes.'}
        first = dict(self.publish())
        again = self.publish()
        self.assertEqual(again['body'], first['body'])
        self.assertEqual(len(again['assets']), 1)


if __name__ == '__main__':
    unittest.main()

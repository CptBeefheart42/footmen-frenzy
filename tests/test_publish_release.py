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
    """Keeps at most one release, in `server.release`, and creates, reads and edits it as the forge does.

    With `server.tags` (tag: commit) it also answers the calls that only GitHub knows.
    """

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
        """The release of a tag, or the tag itself."""
        if '/git/ref/tags/' in self.path:
            target = self.server.tags.get(self.path.rsplit('/', 1)[1])
            if not target:
                return self.answer(404, {})
            obj = target if isinstance(target, dict) else {'sha': target, 'type': 'commit'}
            return self.answer(200, {'object': obj})
        if '/git/tags/' in self.path:
            target = self.server.tag_objects.get(self.path.rsplit('/', 1)[1])
            return self.answer(200, {'object': target}) if target else self.answer(404, {})
        release = self.server.release
        found = release is not None and self.path.endswith(f'/releases/tags/{release["tag_name"]}')
        self.answer(200, release) if found else self.answer(404, {})

    def do_POST(self):
        """Creates the release, or attaches a file to it."""
        data = self.body()
        if '/assets?name=' in self.path:
            assets = self.server.release['assets']
            assets.append({'id': len(assets) + 100, 'name': self.path.split('name=')[1]})
            self.server.uploads.append((self.path, self.headers['Content-Type'], data))
            return self.answer(201, assets[-1])
        upload_url = f'http://127.0.0.1:{self.server.server_port}/uploads/1/assets{{?name,label}}'
        self.server.release = {'id': 1, 'assets': [], 'upload_url': upload_url, **json.loads(data)}
        return self.answer(201, self.server.release)

    def do_PATCH(self):
        """Edits the release."""
        self.server.release.update(json.loads(self.body()))
        self.answer(200, self.server.release)

    def do_DELETE(self):
        """Removes one attached file."""
        self.server.deleted.append(self.path)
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
        self.forge.tags, self.forge.tag_objects, self.forge.uploads, self.forge.deleted = {}, {}, [], []
        threading.Thread(target=self.forge.serve_forever, daemon=True).start()
        self.addCleanup(self.forge.server_close)
        self.addCleanup(self.forge.shutdown)
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = Path(folder.name)
        (self.folder / 'notes.md').write_text(NOTES, encoding='utf-8')
        (self.folder / 'Footmen_Frenzy_7.10.0-rc1.zip').write_bytes(b'zip')
        (self.folder / 'Reforged_Footmen_Frenzy_v7.10.0-rc1.w3x').write_bytes(b'map')

    def publish(self, tag: str = '7.10.0-rc1', *options: str, token: str = 'secret') -> dict:
        """Runs the script for `tag` and returns the server's release."""
        with unittest.mock.patch.object(publish_release, 'FOLDER', self.folder), \
                unittest.mock.patch.dict(os.environ, {'TOKEN': token}), \
                unittest.mock.patch.multiple(publish_release, MIRROR_WAIT=0.2, MIRROR_POLL=0.05), \
                contextlib.redirect_stdout(io.StringIO()):
            publish_release.main([*options, f'http://127.0.0.1:{self.forge.server_port}', tag, 'abc'])
        return self.forge.release

    def test_a_pushed_tag_creates_the_release(self):
        release = self.publish()
        self.assertEqual((release['name'], release['body'], release['prerelease']), ('7.10.0-rc1', NOTES, True))
        self.assertEqual(release['target_commitish'], 'abc')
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

    def test_github_gets_the_zips_the_maps_and_only_the_generated_notes(self):
        self.forge.tags = {'7.10.0-rc1': 'abc'}
        release = self.publish('7.10.0-rc1', '--github')
        self.assertEqual((release['name'], release['body'], release['prerelease']), ('7.10.0-rc1', NOTES, True))
        self.assertNotIn('target_commitish', release)
        self.assertEqual(self.forge.uploads,
                         [('/uploads/1/assets?name=Footmen_Frenzy_7.10.0-rc1.zip', 'application/zip', b'zip'),
                          ('/uploads/1/assets?name=Reforged_Footmen_Frenzy_v7.10.0-rc1.w3x',
                           'application/octet-stream', b'map')])

    def test_a_github_rerun_drops_other_text_and_replaces_the_files(self):
        self.forge.tags = {'7.10.0-rc1': 'abc'}
        self.publish('7.10.0-rc1', '--github')
        self.forge.release.update(name='The big one', body='Typed text.\n\n' + NOTES)
        release = self.publish('7.10.0-rc1', '--github')
        self.assertEqual((release['name'], release['body']), ('7.10.0-rc1', NOTES))
        self.assertEqual(self.forge.deleted, ['/releases/assets/100', '/releases/assets/101'])
        self.assertEqual(len(release['assets']), 2)

    def test_github_waits_for_the_mirror_to_bring_the_tag(self):
        threading.Timer(0.1, self.forge.tags.update, [{'7.10.0-rc1': 'abc'}]).start()
        self.assertIsNotNone(self.publish('7.10.0-rc1', '--github'))

    def test_github_peels_annotated_tags_to_their_commit(self):
        self.forge.tags = {'7.10.0-rc1': {'sha': 'tag-obj-1', 'type': 'tag'}}
        self.forge.tag_objects = {'tag-obj-1': {'sha': 'abc', 'type': 'commit'}}
        self.assertIsNotNone(self.publish('7.10.0-rc1', '--github'))

    def test_github_rejects_annotated_tag_pointing_to_other_commit(self):
        self.forge.tags = {'7.10.0-rc1': {'sha': 'tag-obj-1', 'type': 'tag'}}
        self.forge.tag_objects = {'tag-obj-1': {'sha': 'other', 'type': 'commit'}}
        with self.assertRaises(TimeoutError):
            self.publish('7.10.0-rc1', '--github')
        self.assertIsNone(self.forge.release)

    def test_github_gets_no_release_while_its_tag_is_missing_or_elsewhere(self):
        for tags in ({}, {'7.10.0-rc1': 'other'}):
            self.forge.tags = tags
            with self.subTest(tags=tags), self.assertRaises(TimeoutError):
                self.publish('7.10.0-rc1', '--github')
            self.assertIsNone(self.forge.release)

    def test_github_is_skipped_without_a_token(self):
        self.assertIsNone(self.publish('7.10.0-rc1', '--github', token=''))


if __name__ == '__main__':
    unittest.main()

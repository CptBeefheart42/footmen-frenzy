"""Unit tests for the Sphinx requirements traceability checker (tools/ff/docs.py)."""
from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools' / 'ff'))

import docs  # noqa: E402


class TestDocsTraceability(unittest.TestCase):
    def test_repo_requirements_are_valid(self) -> None:
        reqs, errors = docs.check(ROOT)
        self.assertEqual(errors, [], '\n'.join(errors))
        self.assertGreaterEqual(len(reqs), 20)
        ids = {r.req_id for r in reqs}
        self.assertIn('REQ-SHOP-001', ids)
        self.assertIn('REQ-BLINK-001', ids)
        self.assertIn('REQ-ITEM-001', ids)
        self.assertIn('REQ-KOTH-001', ids)

    def test_rejects_duplicate_ids_missing_tests_and_unknown_tags(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / 'docs' / 'requirements').mkdir(parents=True)
            (root / 'tests').mkdir(parents=True)
            (root / 'tests' / 'ok.lua').write_text('-- req: REQ-FOO-001 REQ-NOPE-999\n', encoding='utf-8')
            (root / 'docs' / 'requirements' / 'foo.md').write_text(
                '```{req} Valid requirement\n'
                ':id: REQ-FOO-001\n'
                ':status: active\n'
                ':map: both\n'
                ':priority: P0\n'
                ':coverage: sim\n'
                ':tests: tests/ok.lua\n'
                '\nBody.\n```\n\n'
                '```{req} Duplicate ID and broken path\n'
                ':id: REQ-FOO-001\n'
                ':status: active\n'
                ':map: 9v3\n'
                ':priority: P1\n'
                ':coverage: e2e\n'
                ':tests: tests/missing.j\n'
                '\nBody.\n```\n',
                encoding='utf-8',
            )
            _, errors = docs.check(root)
            joined = '\n'.join(errors)
            self.assertIn('duplicate requirement ID REQ-FOO-001', joined)
            self.assertIn('test path does not exist: tests/missing.j', joined)
            self.assertIn('unknown requirement tag "REQ-NOPE-999"', joined)


if __name__ == '__main__':
    unittest.main()

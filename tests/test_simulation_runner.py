"""Unit tests for the parallel simulation runner (`tests/simulation/run.py`)."""
from __future__ import annotations

import contextlib
import io
import stat
import sys
import tempfile
import unittest
from pathlib import Path

from tests.simulation import run as sim_run


class MapsOfTest(unittest.TestCase):
    """A scenario's file name says on which maps and variants it runs."""

    def maps(self, name: str) -> tuple[str, ...]:
        """The maps of the scenario <name>.lua."""
        return sim_run.maps_of(Path(f'{name}.lua'))

    def test_prefixes(self):
        self.assertEqual(self.maps('799x_mode_pub'), ('799x',))
        self.assertEqual(self.maps('799x-nomenu_game'), ('799x-nomenu',))
        self.assertEqual(self.maps('result_contract'), sim_run.MAPS)

    def test_the_settings_run_with_own_keys_on_and_off(self):
        self.assertEqual(self.maps('799x_settings_file'), ('799x', '799x-hotkeys'))
        self.assertEqual(self.maps('799x-hotkeys_items'), ('799x-hotkeys',))
        self.assertEqual(self.maps('799x_own_keys_off'), ('799x',))


class ParallelSimulationRunnerTest(unittest.TestCase):
    """Parallel scenario execution keeps deterministic output order and accurate pass/fail counts."""

    def test_parallel_run_preserves_order_and_counts(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            lua_dir, out_dir, scen_dir = root / 'lua', root / 'out', root / 'scenarios'
            lua_dir.mkdir()
            scen_dir.mkdir()
            (lua_dir / '799x.lua').write_text('-- stub\n', encoding='utf-8')
            # solo.lua intentionally omitted to exercise missing-map reporting.

            s1 = scen_dir / '799x_first.lua'
            s2 = scen_dir / '799x_second.lua'
            s3 = scen_dir / 'both_third.lua'
            for p in (s1, s2, s3):
                p.write_text('-- stub\n', encoding='utf-8')

            fake_lua = root / 'fake_lua.py'
            fake_lua.write_text(
                f'#!{sys.executable}\n'
                'import sys, time\n'
                'name = sys.argv[4]\n'
                'scen = sys.argv[5]\n'
                'if scen.endswith("799x_first.lua"):\n'
                '    time.sleep(0.05)\n'
                '    print("PASS first :: ok")\n'
                '    print("XFAIL first :: known")\n'
                'elif scen.endswith("799x_second.lua"):\n'
                '    print("FAIL second :: boom")\n'
                '    sys.exit(1)\n'
                'else:\n'
                '    print("PASS third :: ok")\n',
                encoding='utf-8',
            )
            fake_lua.chmod(fake_lua.stat().st_mode | stat.S_IXUSR)

            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                summary = sim_run.run(lua_dir, out_dir, str(fake_lua), [s1, s2, s3], jobs=3)

            output_lines = buf.getvalue().splitlines()
            self.assertEqual(summary.passed, 2)
            self.assertEqual(summary.failed, 2)
            self.assertEqual(summary.known_bugs, 1)
            self.assertEqual(summary.broken, ['799x/799x_second', 'solo/both_third'])
            # Order matches submission order even though 799x_first slept longer than 799x_second.
            self.assertEqual(
                output_lines[:5],
                [
                    'PASS [799x] first :: ok',
                    'XFAIL [799x] first :: known',
                    'FAIL [799x] second :: boom',
                    'PASS [799x] third :: ok',
                    f'FAIL [solo] both_third :: {lua_dir / "solo"}.lua missing',
                ],
            )


if __name__ == '__main__':
    unittest.main()

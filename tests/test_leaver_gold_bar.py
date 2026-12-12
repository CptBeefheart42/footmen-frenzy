"""799X's Leaver Gold bar stays small: a gold coin instead of a text label, two short Auto and Split buttons with small
labels, on a panel just above the minimap."""
from pathlib import Path
import re
import unittest

ADDON = Path(__file__).resolve().parents[1] / 'projects' / '799x' / 'addons' / '49-leavergold.j'


def constants(script: str) -> dict[str, str]:
    """The `constant <type> FF_LG_<name> = <value>` lines of the addon.

    Args:
        script: The addon's text.

    Returns:
        Constant name mapped to its value as written.
    """
    return dict(re.findall(r'constant \w+ (FF_LG_\w+) = (.+)', script))


def function_body(script: str, name: str) -> str:
    """The text of JASS function `name` in `script`."""
    start = script.index(f'function {name} takes')
    return script[start:script.index('endfunction', start)]


class LeaverGoldBarTest(unittest.TestCase):
    def setUp(self):
        self.script = ADDON.read_text(encoding='utf-8')
        self.values = constants(self.script)
        self.create = function_body(self.script, 'FF_LG_Create')

    def test_coin_instead_of_label(self):
        self.assertNotIn('"TEXT"', self.create)
        self.assertNotIn('Leaver Gold', self.create)
        self.assertEqual(self.values['FF_LG_COIN_ICON'], '"UI\\\\Feedback\\\\Resources\\\\ResourceGold.blp"')
        self.assertIn('BlzFrameSetTexture(coin, FF_LG_COIN_ICON', self.create)

    def test_short_buttons(self):
        self.assertLessEqual(float(self.values['FF_LG_BUTTON_H']), 0.020)
        self.assertLessEqual(float(self.values['FF_LG_BUTTON_W']), 0.045)
        self.assertLessEqual(float(self.values['FF_LG_FONT_SIZE']), 0.010)
        button = function_body(self.script, 'FF_LG_Button')
        self.assertIn('BlzFrameSetSize(button, FF_LG_BUTTON_W, FF_LG_BUTTON_H)', button)
        self.assertIn('BlzFrameSetFont(label, FF_LG_FONT, FF_LG_FONT_SIZE, 0)', button)
        for name in ('FF_LG_autoBtn', 'FF_LG_splitBtn'):
            self.assertIn(f'FF_LG_Button({name}, ', self.create)

    def test_bar_fits_coin_and_buttons(self):
        coin, width, bar, pad, gap = (float(self.values[k]) for k in
                                      ('FF_LG_COIN', 'FF_LG_BUTTON_W', 'FF_LG_BAR_W', 'FF_LG_PAD', 'FF_LG_GAP'))
        self.assertGreaterEqual(bar, 2 * pad + coin + gap + 2 * width + gap - 1e-9)
        self.assertLessEqual(bar, 0.120)
        self.assertLessEqual(float(self.values['FF_LG_BAR_H']), 0.024)

    def test_panel_above_the_minimap(self):
        self.assertIn('BlzCreateFrame("EscMenuControlBackdropTemplate", ui, 0, 0)', self.create)
        self.assertIn('ORIGIN_FRAME_MINIMAP', self.create)
        self.assertNotIn('"Multiboard"', self.create)


if __name__ == '__main__':
    unittest.main()

"""Staging an e2e build: the client added to the map's real hosting-bot list, and each map's own core addon."""
import tempfile
import unittest
from pathlib import Path

from tests.e2e import stage
from tests.tooling.fixtures import COMMON_J


class AddBotTest(unittest.TestCase):

    def test_bot_is_accepted_first_and_the_list_is_kept(self):
        text = COMMON_J.read_text()
        staged = stage.add_bot(text, "(E2E)Tester#100000")
        self.assertEqual(staged.count('FF_EndsWith(name, "(E2E)Tester#100000")'), 1)
        head = staged.split(stage.BOT_FUNC, 1)[1].splitlines()
        self.assertEqual(head[0], '    if name != null and FF_EndsWith(name, "(E2E)Tester#100000") then')
        self.assertEqual(staged.replace("\n".join(head[:3]) + "\n", "", 1), text, "nothing else changes")

    def test_refuses_an_ambiguous_list(self):
        with self.assertRaises(ValueError):
            stage.add_bot(stage.BOT_FUNC * 2, "A#1")

    def test_valid_bot(self):
        self.assertTrue(stage.valid_bot("(E2E)Tester#100000"))
        self.assertTrue(stage.valid_bot("Local Player"))
        self.assertFalse(stage.valid_bot("no tag"))
        self.assertFalse(stage.valid_bot('evil"#1'))

    def test_client_name_addon(self):
        self.assertIn('return ""', stage.client_name_addon("Local Player"))
        self.assertIn('return "A#1"', stage.client_name_addon("A#1"))


class StageTest(unittest.TestCase):
    """The real staging of a scenario: the core addon of the staged map, not the other map's."""

    def staged_vote_hook(self, map_name):
        with tempfile.TemporaryDirectory() as tmp:
            stage.stage(map_name, "afk", Path(tmp) / "out", "(E2E)Tester#100000")
            return (Path(tmp) / "out" / "map" / "05-e2e-map-vote.j").read_text()

    def test_799x_answers_the_pooling_vote_of_a_bot_hosted_game(self):
        hook = self.staged_vote_hook("799x")
        self.assertIn('return "0.5 0.542"', hook)
        self.assertIn("FFVoteKind != 0", hook)

    def test_solo_has_no_vote_to_answer(self):
        hook = self.staged_vote_hook("solo")
        self.assertIn('return ""', hook)
        self.assertIn("return false", hook)


if __name__ == "__main__":
    unittest.main()

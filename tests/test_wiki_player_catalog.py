"""Regression checks for the player-facing league wiki graph."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from wiki.player_catalog import player_trace


class PlayerCatalogTest(unittest.TestCase):
    def setUp(self):
        self.objects = {}
        self.trace = dict(roots={}, edges={}, via={}, support=[], parents=[], waves={}, summon_rules={}, visuals={})

    def obj(self, key, name, source=None):
        group, uid = key.split('/')
        self.objects[key] = dict(name=name, id=uid, parent=uid, group=group, fields=[], linked_fields=[])
        self.trace['via'][key] = None
        if source:
            self.trace['roots'][key] = [['Created by trigger', source]]
        return key

    def link(self, a, b, label, source='map', ranks=()):
        self.trace['edges'].setdefault(a, []).append(dict(to=b, label=label, sources=[source],
                                                         reference_only=False, levels=list(ranks)))

    def test_items_need_a_player_source(self):
        shop = self.obj('units/n000', 'Archvault', 'CreateBuildings')
        for uid, source in [('I001', 'FF_TestExtraHero'), ('ICPP', 'Trig_CPP_Create_Pathing_Checker_Actions'),
                            ('I002', 'Trig_debug_Actions'), ('X033', 'FFCH_BuildArea / udg_FFCH_Item')]:
            self.obj('items/' + uid, uid, source)
        recipe = self.obj('items/I003', 'Recipe')
        self.link(shop, 'items/I001', 'Items sold')
        self.link('items/I001', recipe, 'Crafting results')
        self.link(recipe, 'items/I002', 'Crafting results', 'Trig_ITEM_Scroll_of_Frenzy_Actions')
        loot = self.obj('items/I004', 'Drop')
        self.link(shop, loot, 'Drops')
        result = player_trace(self.trace, self.objects)
        self.assertEqual(set(result['via']), {shop, 'items/I001', recipe, loot})
        self.assertEqual(result['via']['items/I001'], shop)
        self.assertNotIn('items/I001', result['roots'])

    def test_state_changes_and_proxy_casts(self):
        hero = self.obj('units/N01C', 'Alchemist', 'hero roster')
        rage = self.obj('abilities/ANcr', 'Chemical Rage')
        self.link(hero, rage, 'Hero abilities')
        form = self.obj('units/Nal2', 'Alchemist')
        self.link(rage, form, 'Alternate Form Unit', ranks=[2])
        self.link(rage, hero, 'Normal Form Unit')
        spider = self.obj('units/n05L', 'Spiderling')
        dummy = self.obj('units/dmmy', 'Spell Dummy', 'map')
        proxy = self.obj('abilities/A0MQ', 'Spiderling Swarm')
        spell = self.obj('abilities/A0NF', 'Spiderling Swarm', 'hero roster')
        self.link(spell, dummy, 'Scripted summon', 'SpiderCast:123')
        self.link(rage, dummy, 'Scripted summon', 'UnrelatedCast:9')
        self.link(dummy, proxy, 'Triggered abilities', 'SpiderCast')
        self.link(proxy, spider, 'Summoned Unit Type', ranks=[1, 2])
        self.trace['visuals'] = {'rage': [form, rage], 'caster': [dummy]}
        result = player_trace(self.trace, self.objects)
        self.assertEqual(set(result['via']), {hero, rage, spell, spider})
        self.assertNotIn(rage, result['edges'])
        self.assertEqual(result['edges'][spell][0]['levels'], [1, 2])
        self.assertEqual(result['visuals'], {'rage': [rage]})


if __name__ == '__main__':
    unittest.main()

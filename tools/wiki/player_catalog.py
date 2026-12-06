"""Player-facing view of the technical object trace shared by both league maps."""
from collections import deque
import re

# These callbacks give an item to a temporary spell caster, test walkability or
# sell/refund a spell choice. None of those operations awards equipment to a player.
# Reject the source, not the rawcode: another shop/drop may give the same item.
INTERNAL_ITEM_SOURCES = {
    'ST_Init', 'Trig_CPP_Create_Pathing_Checker_Actions',
    'Trig_HERO_Architect_tower_heal_Actions', 'Trig_HERO_Blooddancer_Illusions_Warhymn_Actions',
    'Trig_HERO_HdH_Ulti_Actions', 'Trig_HERO_Not_Guilty_Actions', 'Trig_UNIT_Moonwell_heal_Actions',
    'Trig_ITEM_Scroll_of_Illusion_Func007A', 'Trig_ITEM_Scroll_of_Frenzy_Actions',
    'FFCH_BuildArea', 'FFCH_Refund',
}
MENU_BUILDINGS = {'units/h001', 'units/h01G'}  # Info 1/2/3 buttons in the mode selectors.
TEST_CALLBACKS = {'LX_Summon', 'ST_Summon', 'FF_TestExtraHero'}
FORM_LINKS = {'Normal Form Unit', 'Alternate Form Unit'}


def callback(source):
    return source.partition(' / ')[0].partition(':')[0]


def visible_unit(obj):
    if obj['group'] not in ('heroes', 'buildings', 'units'):
        return True
    name = obj['name'].casefold().strip()
    if ('dummy' in name or '(spell test)' in name or name in {'next page', 'previous page'}
            or any(f[0] == 'unsf' and re.search(r'\bno\s*mute\b', str(f[3]), re.I) for f in obj['fields'])):
        return False
    # Locust alone is not evidence of a helper: Carrion Swarm and Locust Swarm
    # create real attackers with it. These objects instead cast or detect for a spell.
    return not (name in {'caster', 'global silence aura source', 'destiny detection', 'shadow step vision',
                         'thunder', 'waterfall', 'ice chaos orb', 'fire chaos orb', 'lightning chaos orb',
                         'ball', 'random hero'}
                and any(f['field'] == 'uabi' and 'Aloc' in f['ids'] for f in obj['linked_fields']))


def proxy_summons(owner, link, trace, allowed):
    """Follow a hidden spell caster only through grants from this particular cast.

    For example, the Spider Queen's dummy casts Spiderling Swarm. Other spells
    create that same dummy type but must never inherit its spiderlings.
    """
    if not owner.startswith('abilities/') or link['label'] != 'Scripted summon':
        return
    calls = {callback(part) for s in link['sources'] for part in s.split(' → ')}
    for grant in trace['edges'].get(link['to'], ()):
        shared = calls.intersection(grant['sources'])
        if grant['label'] != 'Triggered abilities' or not shared:
            continue
        for spawn in trace['edges'].get(grant['to'], ()):
            if (spawn['to'] in allowed and spawn['to'].startswith('units/') and not spawn['reference_only']
                    and re.search('summon|ward unit type|spawn unit id|swarm unit type', spawn['label'], re.I)):
                yield dict(spawn, label='Scripted summon', sources=sorted(shared) + spawn['sources'])


def player_trace(trace, objects):
    """Re-walk from player-facing sources. Never reuse a path through a removed parent."""
    def root_ok(key, reason, source):
        fn = callback(source)
        if fn in TEST_CALLBACKS or 'debug' in fn.lower():
            return False
        return not (key.startswith('items/') and fn in INTERNAL_ITEM_SOURCES)

    def edge_ok(key, edge):
        label = edge['label']
        if label in FORM_LINKS or label.startswith('Morph Units -'):
            return False
        if label == 'Items sold' and key in MENU_BUILDINGS:
            return False
        if label == 'Crafting results':
            return any(callback(s) not in INTERNAL_ITEM_SOURCES for s in edge['sources'])
        return True

    allowed = {key for key in trace['via'] if visible_unit(objects[key])}
    roots = {key: [r for r in reasons if root_ok(key, *r)]
             for key, reasons in trace['roots'].items() if key in allowed}
    roots = {key: reasons for key, reasons in roots.items() if reasons}
    via = dict.fromkeys(sorted(roots))
    queue = deque(via)
    edges = {}
    while queue:
        owner = queue.popleft()
        links = []
        outgoing = list(trace['edges'].get(owner, ()))
        for link in tuple(outgoing):
            if link['to'] not in allowed:
                outgoing.extend(proxy_summons(owner, link, trace, allowed))
        for edge in outgoing:
            key = edge['to']
            if not edge_ok(owner, edge):
                continue
            if edge['reference_only']:
                if 'require' in edge['label'].lower():
                    links.append(edge)
                continue
            if key not in allowed:
                continue
            links.append(edge)
            if key not in via:
                via[key] = owner
                queue.append(key)
        if links:
            edges[owner] = links
    support = {e['to'] for links in edges.values() for e in links if e['reference_only']} - via.keys()
    parents = set()
    for key in via.keys() | support:
        while key in objects:
            parent = key.split('/')[0] + '/' + objects[key]['parent']
            if parent == key or parent in parents or parent not in objects:
                break
            parents.add(parent)
            key = parent
    visuals = {model: [k for k in owners if k in via] for model, owners in trace['visuals'].items()}
    return dict(trace, via=via, roots=roots, edges=edges, support=sorted(support),
                parents=sorted(parents - via.keys() - support),
                waves={k: v for k, v in trace['waves'].items() if k in via},
                summon_rules={k: v for k, v in trace['summon_rules'].items() if k in via},
                visuals={m: owners for m, owners in visuals.items() if owners})

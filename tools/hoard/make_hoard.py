"""Draws the scene of the end screen's winners: a hill of gold to stand on, a smaller heap for its sides, the grass hill
their army stands on, the land around it all with its sky, one for every scene (SCENES), and a halo.

Usage: make_hoard.py <folder>

The files are listed in a project's binaries.json with `ff blobs add 799x war3mapImported/<file> <folder>/<file>`.
"""
import math
import random
import struct
import sys
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from observer_minimap import to_blp  # noqa: E402

FOLDER = 'war3mapImported\\'
COINS, GEAR, GRASS = FOLDER + 'ffcoins.blp', FOLDER + 'ffgear.blp', FOLDER + 'ffgrass.blp'
GOLD = 'Textures\\gold.blp'
CITY_SKY, FOREST_SKY = FOLDER + 'ffcitysky.blp', FOLDER + 'ffforestsky.blp'
# The floor tiles the map itself is paved with; the first and the last of the 4 by 4 tiles of such a
# picture are whole ones.
CITY = 'TerrainArt\\Cityscape\\City_'
SANDSTONE, MARBLE, COBBLES = CITY + 'SquareTiles.blp', CITY + 'WhiteMarble.blp', CITY + 'RoundTiles.blp'
# The game's own picture of its summer trees, and the parts of it that are used: needles from above, bark.
TREE = 'ReplaceableTextures\\LordaeronTree\\LordaeronSummerTree.blp'
NEEDLES, BARK = (0.0, 0.5, 0.5, 1.0), (0.51, 0.01, 0.74, 0.47)
# How a texture is drawn when it is not plain (the model format's filter and flags): needles have holes and two sides, the
# sky shines by itself, and nothing of the land fades in the scene's dark fog.
LOOKS = {TREE: (1, 0x30), CITY_SKY: (0, 0x31), FOREST_SKY: (0, 0x31), GRASS: (0, 0x20), SANDSTONE: (0, 0x20), MARBLE: (0, 0x20), COBBLES: (0, 0x20)}
# How wide one repeat of the coin picture is.
TILE = 110
# The gear picture is a sheet of 4 by 4 colours; every part of the gear takes one of them.
COLOURS = {'steel': (206, 218, 230), 'iron': (120, 130, 142), 'wood': (122, 78, 40), 'leather': (92, 48, 26),
           'ruby': (232, 26, 48), 'emerald': (22, 206, 92), 'sapphire': (40, 104, 255), 'amethyst': (176, 64, 236),
           'red': (168, 28, 30), 'blue': (32, 62, 150), 'green': (30, 112, 52), 'silver': (232, 238, 244)}
WHOLE = (0.0, 0.0, 1.0, 1.0)
GEMS = ('ruby', 'emerald', 'sapphire', 'amethyst')


def colour(name: str) -> tuple[float, float, float, float]:
    """The part of the gear picture that holds a colour."""
    i = list(COLOURS).index(name)
    u, v = i % 4 / 4, i // 4 / 4
    return u + .03, v + .03, u + .22, v + .22


def cross(a, b) -> list[float]:
    """The direction at right angles to both `a` and `b`."""
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(v) -> list[float]:
    """The same direction with length 1."""
    length = sum(k * k for k in v) ** .5 or 1
    return [k / length for k in v]


@dataclass
class Frame:
    """Where a thing lies and how it is turned: its foot, and its own directions to the side, the front and up."""

    foot: list
    side: list
    front: list
    up: list
    size: float = 1.0

    def at(self, s: float, f: float, u: float) -> list[float]:
        """The place `s` to the side, `f` to the front and `u` up from the foot."""
        return [self.foot[k] + (self.side[k] * s + self.front[k] * f + self.up[k] * u) * self.size for k in range(3)]

    def moved(self, s: float, f: float, u: float) -> 'Frame':
        """The same frame with its foot at another place."""
        return Frame(self.at(s, f, u), self.side, self.front, self.up, self.size)


@dataclass
class Mesh:
    """The surfaces that share one texture."""

    points: list = field(default_factory=list)
    normals: list = field(default_factory=list)
    spots: list = field(default_factory=list)
    faces: list = field(default_factory=list)

    def face(self, corners, normals, rect=WHOLE) -> None:
        """Adds a surface with three or four corners, counter-clockwise; `rect` is its part of the texture."""
        first = len(self.points)
        self.points.extend(corners)
        self.normals.extend(normals)
        self.spots.extend([(rect[0], rect[3]), (rect[2], rect[3]), (rect[2], rect[1]), (rect[0], rect[1])][:len(corners)])
        for k in range(1, len(corners) - 1):
            self.faces.extend([first, first + k, first + k + 1])

    def brick(self, frame: Frame, low, high, rect=WHOLE) -> None:
        """Adds a closed box between two opposite corners given in the frame's own directions."""
        ends = (low, high)
        axes = (frame.side, frame.front, frame.up)
        for i in range(3):
            j, k = (i + 1) % 3, (i + 2) % 3
            for end in (0, 1):
                corners = []
                for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)) if end else ((0, 0), (0, 1), (1, 1), (1, 0)):
                    spot = [0.0, 0.0, 0.0]
                    spot[i], spot[j], spot[k] = ends[end][i], ends[a][j], ends[b][k]
                    corners.append(frame.at(*spot))
                self.face(corners, [[n * (1 if end else -1) for n in axes[i]]] * 4, rect)

    def lathe(self, frame: Frame, outline, parts: int, rect=WHOLE) -> None:
        """Adds a round thing: `outline` lists its radius and height from the bottom up, `parts` is how round it is."""
        turn = [(math.cos(2 * math.pi * k / parts), math.sin(2 * math.pi * k / parts)) for k in range(parts + 1)]
        for (r0, h0), (r1, h1) in zip(outline, outline[1:]):
            out, rise = unit((h1 - h0, r0 - r1, 0))[:2]
            for (c0, s0), (c1, s1) in zip(turn, turn[1:]):
                corners = [frame.at(c0 * r0, s0 * r0, h0), frame.at(c1 * r0, s1 * r0, h0), frame.at(c1 * r1, s1 * r1, h1), frame.at(c0 * r1, s0 * r1, h1)]
                normals = [[out * (c * frame.side[i] + s * frame.front[i]) + rise * frame.up[i] for i in range(3)] for c, s in ((c0, s0), (c1, s1), (c1, s1), (c0, s0))]
                if r0 == 0:
                    corners, normals = corners[1:], normals[1:]
                elif r1 == 0:
                    corners, normals = corners[:3], normals[:3]
                self.face(corners, normals, rect)


@dataclass
class Heap:
    """A heap of gold: its reach along x and y, its height, how much of it is flat enough to stand on, and its things."""

    reach_x: float
    reach_y: float
    height: float
    flat: float
    coins: Mesh = field(default_factory=Mesh)
    gear: Mesh = field(default_factory=Mesh)
    gold: Mesh = field(default_factory=Mesh)
    grass: Mesh = field(default_factory=Mesh)

    def parts(self) -> dict[str, Mesh]:
        """The meshes by their texture, without the empty ones."""
        meshes = {COINS: self.coins, GEAR: self.gear, GOLD: self.gold, GRASS: self.grass}
        return {texture: mesh for texture, mesh in meshes.items() if mesh.points}

    def high(self, x: float, y: float) -> float:
        """How high the heap is at a place."""
        r = min(1.0, math.hypot(x / self.reach_x, y / self.reach_y))
        slope = max(0.0, (r - self.flat) / (1 - self.flat))
        dents = math.sin(x / 19 + 1) * math.cos(y / 23) * 4 + math.sin(x / 9 + y / 13) * 2
        return max(-4.0, self.height * (1 - .2 * r) * (1 + math.cos(math.pi * slope)) / 2 + dents * (1 - r * r) - 4 * r)

    def mound(self, rings: int, spokes: int) -> None:
        """Adds the closed surface of the heap."""
        mesh, first = self.coins, len(self.coins.points)
        for ring in range(rings + 1):
            for spoke in range(spokes):
                r, a = ring / rings, 2 * math.pi * spoke / spokes
                x, y = self.reach_x * r * math.cos(a), self.reach_y * r * math.sin(a)
                slope_x, slope_y = self.high(x + 3, y) - self.high(x - 3, y), self.high(x, y + 3) - self.high(x, y - 3)
                mesh.points.append([x, y, self.high(x, y)])
                mesh.normals.append(unit((-slope_x / 6, -slope_y / 6, 1)))
                mesh.spots.append((x / TILE, y / TILE))
        for ring in range(rings):
            for spoke in range(spokes):
                a, b = first + ring * spokes + spoke, first + ring * spokes + (spoke + 1) % spokes
                mesh.faces.extend([a, a + spokes, b + spokes, a, b + spokes, b])

    def frame(self, x: float, y: float, lean=(0.0, 0.0), turn: float = 0.0, size: float = 1.0, sink: float = 0.0) -> Frame:
        """A frame on the heap at `x`, `y`: `lean` tilts it, `turn` turns it, and `sink` is how deep it sticks in."""
        up = unit((lean[0], lean[1], 1))
        side = unit(cross(up, (math.cos(turn), math.sin(turn), 0)))
        return Frame([x, y, max(0.0, self.high(x, y)) - sink * size], side, cross(up, side), up, size)

    def scatter(self, coins: int, gems: int) -> None:
        """Adds single coins on the heap and around it at all angles, and gems on its front."""
        for i in range(coins + gems):
            r, a = 1.1 * random.random() ** .6, random.uniform(0, 2 * math.pi)
            x, y = self.reach_x * r * math.cos(a), self.reach_y * r * math.sin(a)
            lean = (random.uniform(-.7, .7) + x / self.reach_x / 2, random.uniform(-.7, .7) + y / self.reach_y / 2)
            if i < coins:
                round_ = random.uniform(6, 9)
                self.coins.lathe(self.frame(x, y, lean, a), [(0, .4), (round_, .4), (round_, 3), (0, 3)], 8, (.44, .44, .56, .56))
            else:
                self.gem(self.frame(abs(x), y, lean, a, random.uniform(.9, 1.5)), GEMS[i % 4])

    def gem(self, frame: Frame, name: str) -> None:
        """Adds a cut stone."""
        self.gear.lathe(frame, [(0, -4), (8, 6), (5, 11), (0, 11)], 6, colour(name))

    def sword(self, frame: Frame) -> None:
        """Adds a broad sword with its point in the gold."""
        self.gear.brick(frame, (-8.5, -2, 0), (8.5, 2, 124), colour('steel'))
        self.gear.brick(frame, (-3, -3.5, 0), (3, 3.5, 118), colour('silver'))
        self.gold.brick(frame, (-25, -4.5, 123), (25, 4.5, 131))
        self.gear.brick(frame, (-3.5, -3.5, 131), (3.5, 3.5, 159), colour('leather'))
        self.gold.lathe(frame.moved(0, 0, 157), [(0, 0), (8, 6), (8, 10), (0, 15)], 8)

    def axe(self, frame: Frame) -> None:
        """Adds an axe with two blades."""
        self.gear.brick(frame, (-3, -3, 0), (3, 3, 150), colour('wood'))
        self.gold.brick(frame, (-6, -5, 108), (6, 5, 138))
        for sign in (1, -1):
            inner, outer = ((sign * 5, 112), (sign * 5, 134)), ((sign * 42, 90), (sign * 48, 123), (sign * 42, 156))
            for face in (1, -1):
                shape = [frame.at(inner[0][0], face * 4, inner[0][1])] + [frame.at(s, 0, u) for s, u in outer] + [frame.at(inner[1][0], face * 4, inner[1][1])]
                if sign * face > 0:
                    shape.reverse()
                normal = [face * k for k in frame.front]
                self.gear.face(shape[:3], [normal] * 3, colour('steel'))
                self.gear.face([shape[0], *shape[2:]], [normal] * 4, colour('steel'))

    def hammer(self, frame: Frame) -> None:
        """Adds a war hammer."""
        self.gear.brick(frame, (-3.5, -3.5, 0), (3.5, 3.5, 118), colour('wood'))
        self.gear.brick(frame, (-32, -14, 100), (32, 14, 130), colour('iron'))
        for side in (-24, 24):
            self.gold.brick(frame, (side - 4, -15.5, 98.5), (side + 4, 15.5, 131.5))

    def spear(self, frame: Frame) -> None:
        """Adds a spear with its shaft in the gold."""
        self.gear.brick(frame, (-2.5, -2.5, 0), (2.5, 2.5, 170), colour('wood'))
        self.gold.lathe(frame.moved(0, 0, 166), [(5, 0), (5, 8)], 8)
        self.gear.lathe(frame.moved(0, 0, 172), [(3, 0), (9, 12), (0, 46)], 4, colour('steel'))

    def shield(self, frame: Frame, name: str) -> None:
        """Adds a round shield; its face looks along the frame's up."""
        self.gold.lathe(frame, [(33, 0), (35, 3), (30, 6)], 18)
        self.gear.lathe(frame, [(30, 5), (18, 9), (9, 10)], 18, colour(name))
        self.gold.lathe(frame, [(9, 9), (8, 14), (0, 17)], 10)

    def helmet(self, frame: Frame) -> None:
        """Adds a helmet with a nose guard and a crest."""
        self.gear.lathe(frame, [(17, 0), (18, 12), (15, 24), (8, 31), (0, 33)], 14, colour('steel'))
        self.gold.lathe(frame, [(18, 0), (19.5, 3), (18.5, 7)], 14)
        self.gold.brick(frame, (-2.5, 15, -6), (2.5, 20, 20))
        self.gear.brick(frame, (-2, -19, 20), (2, 14, 42), colour('red'))

    def goblet(self, frame: Frame) -> None:
        """Adds a golden goblet with stones in its bowl."""
        self.gold.lathe(frame, [(11, 0), (11, 2), (3, 5), (2.5, 16), (4, 19), (11, 26), (12, 38), (10.5, 38), (9, 27), (0, 24)], 12)
        for k in range(4):
            a = k * math.pi / 2 + .4
            self.gear.lathe(frame.moved(11 * math.cos(a), 11 * math.sin(a), 29), [(0, 0), (3, 3), (0, 6)], 5, colour('ruby'))

    def crown(self, frame: Frame) -> None:
        """Adds a king's crown."""
        self.gold.lathe(frame, [(20, 0), (22, 14), (20, 14), (18, 0)], 16)
        for k in range(8):
            c, s = math.cos(k * math.pi / 4), math.sin(k * math.pi / 4)
            self.gold.lathe(frame.moved(21 * c, 21 * s, 12), [(5.5, 0), (0, 18)], 4)
            self.gold.lathe(frame.moved(21 * c, 21 * s, 27), [(0, 0), (3.4, 3.4), (0, 6.8)], 6)
            self.gear.lathe(frame.moved(21.5 * c, 21.5 * s, 4), [(0, 0), (3.6, 3.6), (0, 7.2)], 6, colour(GEMS[k % 3]))
        self.gear.lathe(frame, [(17.5, 8), (13, 20), (0, 24)], 12, colour('red'))

    def bars(self, frame: Frame) -> None:
        """Adds a small stack of gold bars."""
        for side, up in ((-15, 0), (0, 0), (15, 0), (-7.5, 9), (7.5, 9), (0, 18)):
            self.gold.brick(frame, (side - 6.5, -17, up), (side + 6.5, 17, up + 8.5))


def hill() -> Heap:
    """Builds the hill the winners stand on; its front looks along +x, a unit's facing."""
    heap = Heap(reach_x=330, reach_y=560, height=92, flat=.3)
    heap.mound(22, 64)
    heap.scatter(300, 46)
    heap.sword(heap.frame(148, 98, (.3, .25), .4, 1.0, 25))
    heap.sword(heap.frame(80, -385, (.25, -.45), 2.0, 1.15, 25))
    heap.axe(heap.frame(60, 375, (.2, .4), 1.2, 1.1, 30))
    heap.axe(heap.frame(150, -295, (.35, -.4), .2, 1.0, 30))
    heap.hammer(heap.frame(165, 285, (.45, .4), .1, 1.05, 24))
    heap.hammer(heap.frame(20, -440, (.1, -.5), .3, 1.1, 24))
    heap.spear(heap.frame(20, 430, (.05, .5), 0, 1.1, 40))
    heap.spear(heap.frame(130, -95, (.25, -.22), 0, .85, 40))
    heap.shield(heap.frame(205, -95, (1.6, -.2), 0, 1.25, -6), 'blue')
    heap.shield(heap.frame(165, 390, (1.5, .5), 0, 1.25, -6), 'red')
    heap.shield(heap.frame(150, -450, (1.4, -.6), 0, 1.25, -6), 'green')
    heap.crown(heap.frame(215, 15, (.35, .1), 0, 1.5, 3))
    heap.helmet(heap.frame(225, 130, (.4, .2), -1.57, 1.2, 3))
    heap.helmet(heap.frame(210, -300, (.3, -.3), -1.57, 1.2, 3))
    for x, y, lean in ((262, -40, (.2, .1)), (240, 200, (.9, .6)), (228, -170, (.3, -.2)), (190, 320, (.2, .3)), (262, 95, (1.6, -.8))):
        heap.goblet(heap.frame(x, y, lean, 0, 1.25, 2))
    heap.bars(heap.frame(255, -110, (.3, 0), .4, 1.1, 3))
    heap.bars(heap.frame(238, 275, (.3, .1), -.5, 1.1, 3))
    return heap


def rise_high(x: float, y: float) -> float:
    """How high the grass hill behind the gold is at a place; the scene places the army on it with the same formula
    (FF_WN_Rise in projects/799x/addons/49c-winners.j)."""
    up = min(max((-x - 190) * .36, 0), 200)
    side = max(0.0, min(1.0, (abs(y) - 540) / 100))
    return up * (1 - .2 * (y / 560) ** 2 if side == 0 else .8 * (1 + math.cos(math.pi * side)) / 2)


def rise() -> Heap:
    """Builds the grass hill the army stands on, with coins that have rolled up from the gold."""
    heap = Heap(reach_x=1, reach_y=1, height=0, flat=0)
    mesh, rows, columns = heap.grass, 30, 48
    for i in range(rows + 1):
        for j in range(columns + 1):
            x, y = -170 - 950 * i / rows, -640 + 1280 * j / columns
            rough = 0 if i in (0, rows) or j in (0, columns) else random.uniform(-3, 3)
            slope = (rise_high(x + 4, y) - rise_high(x - 4, y), rise_high(x, y + 4) - rise_high(x, y - 4))
            mesh.points.append([x, y, rise_high(x, y) + rough])
            mesh.normals.append(unit((-slope[0] / 8 + random.uniform(-.08, .08), -slope[1] / 8 + random.uniform(-.08, .08), 1)))
            mesh.spots.append((x / 260, y / 260))
    for i in range(rows):
        for j in range(columns):
            a, b = i * (columns + 1) + j, (i + 1) * (columns + 1) + j
            mesh.faces.extend([a, a + 1, b + 1, a, b + 1, b])
    for _ in range(170):
        x, y = -230 - 520 * random.random() ** 1.6, random.uniform(-620, 620)
        frame = heap.frame(0, 0, (random.uniform(.1, .8), random.uniform(-.3, .3)), random.uniform(0, 6))
        frame.foot = [x, y, rise_high(x, y) + 1]
        heap.coins.lathe(frame, [(0, .4), (8, .4), (8, 3), (0, 3)], 8, (.44, .44, .56, .56))
    return heap


def sky_wall() -> Mesh:
    """The sky as a bent wall far behind the scene, which looks along -x."""
    sky = Mesh()
    steps, reach = 24, 2500
    for k in range(steps + 1):
        turn = math.radians(-52 + 104 * k / steps)
        for up, v in ((-120, 1), (1250, 0)):
            sky.points.append([-math.cos(turn) * reach, math.sin(turn) * reach, up])
            sky.normals.append([math.cos(turn), -math.sin(turn), 0])
            sky.spots.append((k / steps, v))
    for k in range(steps):
        sky.faces.extend([2 * k, 2 * k + 2, 2 * k + 3, 2 * k, 2 * k + 3, 2 * k + 1])
    return sky


def paving(x: float, y: float) -> str:
    """Which tiles lie at a place of the court: sandstone, a marble edge around the lawn, cobbles further out."""
    if (640 < abs(y) < 768 and -1152 < x < -128) or (-1280 < x < -1152 and abs(y) < 768):
        return MARBLE
    return COBBLES if abs(y) > 1152 or x < -1664 else SANDSTONE


def city() -> dict[str, Mesh]:
    """Builds the land of the city scene: a paved court like the map's own ground, and hedges. The columns and statues are the
    game's own (FF_WN_PlaceColumns)."""
    parts = {key: Mesh() for key in (SANDSTONE, MARBLE, COBBLES, GRASS)}
    size = 128
    for i in range(-20, 7):
        for j in range(-20, 20):
            x, y, spot = i * size, j * size, random.choice((0, .75))
            corners = [[x, y, 1], [x + size, y, 1], [x + size, y + size, 1], [x, y + size, 1]]
            parts[paving(x + size / 2, y + size / 2)].face(corners, [[0, 0, 1]] * 4, (spot + .004, spot + .004, spot + .246, spot + .246))
    for side in (-1, 1):
        for x in (-560, -1010):
            frame = Frame([x, side * 860, 0], [0, 1, 0], [1, 0, 0], [0, 0, 1])
            parts[GRASS].brick(frame, (-30, -170, 0), (30, 170, 62), (0, 0, 1.3, .3))
    return {**parts, CITY_SKY: sky_wall()}


def tree(mesh: Mesh, x: float, y: float, foot: float, height: float) -> None:
    """Adds a fir: a trunk, and four skirts of needles that get smaller to the top."""
    frame = Frame([x, y, foot], [1, 0, 0], [0, 1, 0], [0, 0, 1], height / 100)
    mesh.lathe(frame, [(3.4, 0), (2.4, 40)], 5, BARK)
    middle, half = ((NEEDLES[0] + NEEDLES[2]) / 2, (NEEDLES[1] + NEEDLES[3]) / 2), .245
    for low, high, reach in ((14, 58, 31), (32, 74, 26), (50, 88, 20), (67, 103, 13)):
        turn, lean = random.uniform(0, math.pi), random.uniform(-2, 2)
        first = len(mesh.points)
        mesh.points.append(frame.at(lean, lean, high))
        mesh.normals.append([0, 0, 1])
        mesh.spots.append(middle)
        for k in range(7):
            c, s = math.cos(turn + k * math.pi / 3), math.sin(turn + k * math.pi / 3)
            mesh.points.append(frame.at(c * reach, s * reach, low))
            mesh.normals.append(unit((c, s, .9)))
            mesh.spots.append((middle[0] + c * half, middle[1] + s * half))
        for k in range(6):
            mesh.faces.extend([first, first + 1 + k, first + 2 + k])


def land_high(x: float, y: float) -> float:
    """How high the meadow is: flat where the scene stands, rolling further out."""
    far = min(1.0, max(0.0, max(abs(y) - 700, -x - 1100) / 700))
    return 1 + far * (16 + 14 * math.sin(x / 210) + 14 * math.sin(y / 170 + x / 400))


def forest() -> dict[str, Mesh]:
    """Builds the land of the forest scene: a meadow, and a wood that opens behind the army so that the sky shows there."""
    grass, wood = Mesh(), Mesh()
    rows, columns = 26, 40
    for i in range(rows + 1):
        for j in range(columns + 1):
            x, y = 900 - 3500 * i / rows, -2600 + 5200 * j / columns
            grass.points.append([x, y, land_high(x, y)])
            slope = (land_high(x + 9, y) - land_high(x - 9, y), land_high(x, y + 9) - land_high(x, y - 9))
            grass.normals.append(unit((-slope[0] / 18, -slope[1] / 18, 1)))
            grass.spots.append((x / 260, y / 260))
    for i in range(rows):
        for j in range(columns):
            a, b = i * (columns + 1) + j, (i + 1) * (columns + 1) + j
            grass.faces.extend([a, a + 1, b + 1, a, b + 1, b])
    for side in (-1, 1):
        for deep in range(8):
            for k in range(17):
                x = -60 - 210 * deep + random.uniform(-55, 55)
                y = 440 + 108 * k + 54 * (deep % 2) + random.uniform(-34, 34)
                edge = 800 if x > -1150 else 520
                if edge < y < 2300:
                    tree(wood, x, side * y, land_high(x, y) - 6, random.uniform(230, 290) + .16 * min(900, y - 440))
    return {GRASS: grass, TREE: wood, FOREST_SKY: sky_wall()}


def pile() -> Heap:
    """Builds the smaller heap."""
    heap = Heap(reach_x=150, reach_y=150, height=105, flat=.02)
    heap.mound(14, 30)
    heap.scatter(80, 18)
    heap.sword(heap.frame(10, -14, (.1, .22), 1.3, .6, 25))
    heap.axe(heap.frame(50, 58, (.4, .38), .8, .6, 30))
    heap.spear(heap.frame(-35, -50, (-.1, -.4), 0, .6, 40))
    heap.shield(heap.frame(82, -30, (1.3, -.3), 0, .8, -5), 'red')
    heap.helmet(heap.frame(88, 45, (.5, .3), -1.57, 1.0, 3))
    heap.goblet(heap.frame(108, 5, (.3, 0), 0, 1.1, 2))
    heap.crown(heap.frame(70, -88, (.4, -.4), 0, 1.0, 3))
    return heap


def halo() -> dict[str, Mesh]:
    """Builds a golden ring that floats flat over a hero's head."""
    ring = Mesh()
    turn = [math.radians(36 * k - 90) for k in range(11)]
    frame = Frame([0, 0, 14], [1, 0, 0], [0, 1, 0], [0, 0, 1])
    ring.lathe(frame, [(27 + 4.2 * math.cos(a), 4.2 * math.sin(a)) for a in turn], 28)
    return {GOLD: ring}


def text(value: str, size: int) -> bytes:
    """A fixed-length name as the model format stores it."""
    return value.encode().ljust(size, b'\0')


def chunk(tag: str, body: bytes) -> bytes:
    """A tagged block with its length in front."""
    return tag.encode() + struct.pack('<I', len(body)) + body


def model(name: str, parts: dict[str, Mesh], looks: dict | None = None) -> bytes:
    """Writes the meshes as a Warcraft III model (MDX, version 800) with one still animation."""
    points = [p for mesh in parts.values() for p in mesh.points]
    low, high = [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]
    extent = struct.pack('<7f', max(math.dist(p, (0, 0, 0)) for p in points), *low, *high)
    materials, geosets = b'', b''
    for index, (path, mesh) in enumerate(parts.items()):
        layer = struct.pack('<IIIIIIf', 28, *(looks or LOOKS).get(path, (0, 0)), index, 0xFFFFFFFF, 0, 1.0)
        material = struct.pack('<II', 0, 0) + b'LAYS' + struct.pack('<I', 1) + layer
        materials += struct.pack('<I', len(material) + 4) + material
        count, corners = len(mesh.points), len(mesh.faces)
        body = b'VRTX' + struct.pack('<I', count) + b''.join(struct.pack('<3f', *p) for p in mesh.points)
        body += b'NRMS' + struct.pack('<I', count) + b''.join(struct.pack('<3f', *n) for n in mesh.normals)
        body += b'PTYP' + struct.pack('<II', 1, 4) + b'PCNT' + struct.pack('<II', 1, corners)
        body += b'PVTX' + struct.pack(f'<I{corners}H', corners, *mesh.faces) + b'GNDX' + struct.pack('<I', count) + bytes(count)
        body += b'MTGC' + struct.pack('<II', 1, 1) + b'MATS' + struct.pack('<II', 1, 0)
        body += struct.pack('<III', index, 0, 4) + extent + struct.pack('<I', 1) + extent
        body += b'UVAS' + struct.pack('<I', 1) + b'UVBS' + struct.pack('<I', count) + b''.join(struct.pack('<2f', *s) for s in mesh.spots)
        geosets += struct.pack('<I', len(body) + 4) + body
    bone = struct.pack('<I', 96) + text('Root', 80) + struct.pack('<IiI', 0, -1, 256) + struct.pack('<ii', -1, -1)
    return b'MDLX' + b''.join([
        chunk('VERS', struct.pack('<I', 800)),
        chunk('MODL', text(name, 80) + text('', 260) + extent + struct.pack('<I', 150)),
        chunk('SEQS', text('Stand', 80) + struct.pack('<IIfIfI', 100, 1100, 0, 0, 0, 0) + extent),
        chunk('TEXS', b''.join(struct.pack('<I', 0) + text(path, 260) + struct.pack('<I', 3) for path in parts)),
        chunk('MTLS', materials), chunk('GEOS', geosets), chunk('BONE', bone), chunk('PIVT', struct.pack('<3f', 0, 0, 0))])


def coins(size: int = 256) -> Image.Image:
    """Draws gold coins that lie over each other and repeat without a seam."""
    big, s = Image.new('RGB', (2 * size, 2 * size), (92, 56, 10)), 2 * size
    pen = ImageDraw.Draw(big)
    for i in range(560):
        x, y, r, shade = random.random() * s, random.random() * s, random.uniform(.05, .066) * s, .55 + .45 * i / 560
        tint = [int(k * shade * random.uniform(.92, 1.06)) for k in (255, 200, 62)]
        flat = random.uniform(.62, 1)
        for ox in (-s, 0, s):
            for oy in (-s, 0, s):
                ring = lambda k, dx=0, dy=0: [x + ox - r * k + dx, y + oy - r * k * flat + dy, x + ox + r * k + dx, y + oy + r * k * flat + dy]
                pen.ellipse(ring(1.04, 3, 5), fill=(70, 40, 6))
                pen.ellipse(ring(1), fill=tuple(tint))
                pen.ellipse(ring(.8, -1, -1), fill=tuple(min(255, k + 34) for k in tint))
                pen.ellipse(ring(.7, 1, 1), fill=tuple(int(k * .9) for k in tint))
    return big.resize((size, size), Image.Resampling.LANCZOS)


def gear(size: int = 128) -> Image.Image:
    """Draws the sheet of the gear's colours, each a little brighter in its middle."""
    picture, cell = Image.new('RGB', (size, size)), size // 4
    for i, tint in enumerate(COLOURS.values()):
        for x in range(cell):
            k = .72 + .28 * (1 - abs(x / (cell - 1) * 2 - 1))
            left, top = i % 4 * cell + x, i // 4 * cell
            ImageDraw.Draw(picture).line([left, top, left, top + cell - 1], fill=tuple(int(c * k) for c in tint))
    return picture


def grass(size: int = 256) -> Image.Image:
    """Draws grass that repeats without a seam: soft patches of light and shade under single blades."""
    picture = Image.new('RGB', (size, size))
    turn = 2 * math.pi / size
    for x in range(size):
        for y in range(size):
            k = 1 + .10 * math.sin(3 * x * turn + 2 * math.sin(2 * y * turn)) + .10 * math.sin(4 * y * turn + 2 * math.sin(3 * x * turn))
            picture.putpixel((x, y), tuple(int(c * k) for c in (104, 142, 58)))
    draw = ImageDraw.Draw(picture)
    for _ in range(5200):
        x, y, lean, length = random.randrange(size), random.randrange(size), random.uniform(-3, 3), random.uniform(4, 9)
        k = random.uniform(.65, 1.5)
        blade = tuple(int(c * k) for c in random.choice(((100, 146, 54), (126, 160, 62), (90, 126, 58), (148, 152, 76))))
        for dx in (0, size, -size):
            for dy in (0, size, -size):
                draw.line([x + dx, y + dy, x + dx + lean, y + dy - length], fill=blade)
    return picture


def town(draw: ImageDraw.ImageDraw, size: int, high: int) -> None:
    """Draws the roofs and towers of a town in the haze."""
    for tint, base, tall in (((148, 178, 202), .80, 40), ((120, 148, 168), .86, 26)):
        x = 0
        while x < size:
            tower = random.random() < .2
            wide = random.randint(8, 12) if tower else random.randint(18, 46)
            top = base * high - random.uniform(.6, 1.0) * tall if tower else base * high - random.uniform(0, .35) * tall
            peak = top - (1.8 * wide if tower else random.uniform(0, .32) * wide)
            draw.rectangle([x, top, x + wide, high], fill=tint)
            draw.polygon([(x - 1, top), (x + wide + 1, top), (x + wide / 2, peak)], fill=tint)
            x += wide


def hills(draw: ImageDraw.ImageDraw, size: int, high: int) -> None:
    """Draws blue hills in the haze."""
    for tint, base, rough in (((132, 168, 196), .77, 13), ((98, 138, 150), .83, 9)):
        shift = random.uniform(0, 9)
        for x in range(size):
            turn = 2 * math.pi * x / size
            rise = rough * (math.sin(6 * turn + shift) + .6 * math.sin(13 * turn + 2 * shift) + .3 * math.sin(37 * turn))
            draw.line([x, base * high - rise, x, high], fill=tint)


def sky_picture(horizon, size: int = 1024) -> Image.Image:
    """Draws the sky down to what `horizon` draws there: deep blue at the top, so that white words stand out on it."""
    high = size // 4
    line = .80 * high
    picture = Image.new('RGB', (size, high))
    draw = ImageDraw.Draw(picture)
    top, low = (36, 92, 168), (186, 216, 238)
    for y in range(high):
        t = min(1.0, y / line) ** 1.6
        draw.line([0, y, size, y], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, low)))
    clouds = Image.new('L', (size, high))
    puff = ImageDraw.Draw(clouds)
    for _ in range(26):
        # few clouds at the upper left: the title stands there
        x, y, wide = random.uniform(0, size), random.uniform(.40, .72) * high, random.uniform(20, 50)
        if x < .45 * size and y < .62 * high:
            continue
        for _ in range(16):
            dx, r = random.uniform(-wide, wide), random.uniform(.10, .24) * wide
            dy = random.uniform(-.16, .04) * wide * (1 - abs(dx) / wide)
            puff.ellipse([x + dx - 1.7 * r, y + dy - .6 * r, x + dx + 1.7 * r, y + dy + .6 * r], fill=random.randint(90, 200))
    picture.paste((250, 252, 255), (0, 0), clouds.filter(ImageFilter.GaussianBlur(2.2)))
    horizon(draw, size, high)
    return picture


# What can surround the winners (the setting `winners.scene`): the land, and what stands at its horizon.
SCENES = {'city': (city, town), 'forest': (forest, hills)}


def main() -> None:
    """Writes the models and their pictures into the folder given on the command line."""
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    random.seed(4)
    big, small, grass_hill = hill(), pile(), rise()
    files = {'ffhill.mdx': model('FFHill', big.parts()), 'ffhoard.mdx': model('FFHoard', small.parts()),
             'ffrise.mdx': model('FFRise', grass_hill.parts()),
             'ffcoins.blp': to_blp(coins()), 'ffgear.blp': to_blp(gear()), 'ffgrass.blp': to_blp(grass()),
             'ffhalo.mdx': model('FFHalo', halo(), {GOLD: (0, 1)})}
    state = random.getstate()
    for name, (land, horizon) in SCENES.items():
        random.setstate(state)  # so that no scene changes when another one does
        files[f'ff{name}.mdx'] = model(f'FF{name}', land())
        files[f'ff{name}sky.blp'] = to_blp(sky_picture(horizon))
    for name, data in files.items():
        (folder / name).write_bytes(data)
    print('the hill is', [round(big.high(0, y)) for y in (-190, 0, 190)], 'high under the winners')


if __name__ == '__main__':
    main()

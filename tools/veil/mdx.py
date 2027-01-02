"""Writes animated Warcraft III models (MDX, version 800) from plain meshes."""
import math
import struct
from dataclasses import dataclass, field

NONE = 0xFFFFFFFF
LINEAR = 1
BONE = 0x100
# A joint that stays upright: it turns to the camera around the upright axis only, whatever it hangs on leans to.
UPRIGHT = 0x40
# How a layer is drawn (the model format's filter modes) and its flags.
BLEND, ADDITIVE = 2, 3
UNSHADED, TWO_SIDED, UNFOGGED = 0x1, 0x10, 0x20


@dataclass
class Track:
    """A value that changes over time: its tag in the format, and (time in ms, numbers) keys with straight lines between.

    A track with `loop` runs on the model's own clock with that number, whatever animation plays.
    """

    tag: str
    keys: list
    loop: int = NONE

    def pack(self) -> bytes:
        """The track as the format stores it."""
        head = self.tag.encode() + struct.pack('<III', len(self.keys), LINEAR, self.loop)
        return head + b''.join(struct.pack(f'<i{len(value)}f', time, *value) for time, value in self.keys)


@dataclass
class Bone:
    """A joint that carries meshes; `parent` is the number of the joint it hangs on, -1 for none, `kind` adds UPRIGHT."""

    name: str
    parent: int = -1
    pivot: tuple = (0.0, 0.0, 0.0)
    tracks: list = field(default_factory=list)
    kind: int = 0


@dataclass
class Mesh:
    """Surfaces with one texture and one bone; `fade` is how solid they are over time (a KGAO track)."""

    texture: str
    look: tuple
    bone: int
    points: list = field(default_factory=list)
    normals: list = field(default_factory=list)
    spots: list = field(default_factory=list)
    faces: list = field(default_factory=list)
    fade: Track | None = None

    def grid(self, rows: int, columns: int, place) -> None:
        """Adds a bent sheet; `place(row, column)` gives a corner's point, normal and spot on the texture."""
        first = len(self.points)
        for row in range(rows + 1):
            for column in range(columns + 1):
                point, normal, spot = place(row, column)
                self.points.append(point)
                self.normals.append(normal)
                self.spots.append(spot)
        for row in range(rows):
            for column in range(columns):
                a = first + row * (columns + 1) + column
                b = a + columns + 1
                self.faces.extend([a, b, b + 1, a, b + 1, a + 1])


@dataclass
class Animation:
    """A named stretch of the model's time line, in ms."""

    name: str
    start: int
    end: int
    once: bool = False


def text(value: str, size: int) -> bytes:
    """A fixed-length name as the format stores it."""
    return value.encode().ljust(size, b'\0')


def chunk(tag: str, body: bytes) -> bytes:
    """A tagged block with its length in front."""
    return tag.encode() + struct.pack('<I', len(body)) + body


def sized(body: bytes) -> bytes:
    """A block that starts with its own length, the length included."""
    return struct.pack('<I', len(body) + 4) + body


def extent_of(meshes: list[Mesh]) -> bytes:
    """The space the meshes take: a radius and two opposite corners."""
    points = [p for mesh in meshes for p in mesh.points]
    low, high = [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]
    return struct.pack('<7f', max(math.dist(p, (0, 0, 0)) for p in points), *low, *high)


def geoset(mesh: Mesh, material: int, extent: bytes, animations: int) -> bytes:
    """A mesh as a block of the format."""
    count, corners = len(mesh.points), len(mesh.faces)
    return sized(b''.join([
        b'VRTX', struct.pack('<I', count), *(struct.pack('<3f', *p) for p in mesh.points),
        b'NRMS', struct.pack('<I', count), *(struct.pack('<3f', *n) for n in mesh.normals),
        b'PTYP', struct.pack('<II', 1, 4), b'PCNT', struct.pack('<II', 1, corners),
        b'PVTX', struct.pack(f'<I{corners}H', corners, *mesh.faces), b'GNDX', struct.pack('<I', count), bytes(count),
        b'MTGC', struct.pack('<II', 1, 1), b'MATS', struct.pack('<II', 1, mesh.bone),
        struct.pack('<III', material, 0, 4), extent, struct.pack('<I', animations), extent * animations,
        b'UVAS', struct.pack('<I', 1), b'UVBS', struct.pack('<I', count), *(struct.pack('<2f', *s) for s in mesh.spots)]))


def model(name: str, meshes: list[Mesh], bones: list[Bone], animations: list[Animation], loops: list[int]) -> bytes:
    """Puts a model together.

    Args:
        name: The model's name.
        meshes: What is drawn, in drawing order.
        bones: The joints; a mesh or a bone names them by their place in this list.
        animations: The stretches of time the game can play.
        loops: The lengths in ms of the model's own clocks (see Track).

    Returns:
        The contents of an .mdx file.
    """
    extent = extent_of(meshes)
    textures = list(dict.fromkeys(mesh.texture for mesh in meshes))
    materials, geosets, fades, joints = b'', b'', b'', b''
    for index, mesh in enumerate(meshes):
        layer = struct.pack('<IIIIIIf', 28, *mesh.look, textures.index(mesh.texture), NONE, 0, 1.0)
        materials += sized(struct.pack('<II', 0, 0) + b'LAYS' + struct.pack('<I', 1) + layer)
        geosets += geoset(mesh, index, extent, len(animations))
        if mesh.fade:
            fades += sized(struct.pack('<fI3fI', 1.0, 0, 1, 1, 1, index) + mesh.fade.pack())
    for index, bone in enumerate(bones):
        joints += sized(text(bone.name, 80) + struct.pack('<IiI', index, bone.parent, BONE | bone.kind)
                        + b''.join(track.pack() for track in bone.tracks)) + struct.pack('<II', NONE, NONE)
    sequences = b''.join(text(a.name, 80) + struct.pack('<IIfIfI', a.start, a.end, 0, int(a.once), 0, 0) + extent
                         for a in animations)
    return b'MDLX' + b''.join([
        chunk('VERS', struct.pack('<I', 800)),
        chunk('MODL', text(name, 80) + text('', 260) + extent + struct.pack('<I', 150)),
        chunk('SEQS', sequences), chunk('GLBS', struct.pack(f'<{len(loops)}I', *loops)),
        chunk('MTLS', materials),
        chunk('TEXS', b''.join(struct.pack('<I', 0) + text(path, 260) + struct.pack('<I', 3) for path in textures)),
        chunk('GEOS', geosets), chunk('GEOA', fades), chunk('BONE', joints),
        chunk('PIVT', b''.join(struct.pack('<3f', *bone.pivot) for bone in bones))])

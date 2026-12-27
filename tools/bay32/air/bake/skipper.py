"""Build the miniature Skipper with python3 -B tools/bay32/air/bake/skipper.py.
Y up, nose along -Z. Dimensions and pivots in metres from main wheel contact.
"""
import json
from math import sin, cos, radians, pi, tau
from pathlib import Path
from struct import pack
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "art"))
from mesh import Model, add, cross, dot, length, mid, mul, rgb, sub, unit

IVORY, CORAL, GOLD = "fff2d4", "e74733", "ffb633"
TEAL, DEEP, GLASS = "127983", "123e54", "306882"
TYRE, STEEL, INK = "242531", "c0d1cd", "1d3642"
FIXED, PROP, MAINS, NOSE, FORK, FLAP, AILERON, ELEVATOR, RUDDER = range(9)
SIDES = (-1, 1)


class Plane(Model):
    # One opaque surface. UV.x stores shader joint and finish, constant per triangle.
    joint = FIXED

    def poly(self, points, color, normals=None):
        if normals is None:
            n = unit(cross(sub(points[1], points[0]), sub(points[2], points[0])))
            normals = [n] * len(points)
        finish = {GLASS: 10, STEEL: 20, TYRE: 30}.get(color, 0)
        ids = []
        for p, n in zip(points, normals):
            key = tuple(p) + n + rgb(color) + (self.joint + finish, 0)
            if key not in self.cache:
                self.cache[key] = len(self.verts)
                self.verts.append(key)
            ids.append(self.cache[key])
        for k in range(1, len(ids) - 1):
            self.indices.extend((ids[0], ids[k], ids[k + 1]))

    def loft(self, rings, tint):
        """Smooth shared normals across changes of livery. Flat end caps."""
        centers = list(map(mid, rings))
        count = len(rings[0])
        normals = []
        for i, ring in enumerate(rings):
            row = []
            for j, pos in enumerate(ring):
                across = sub(ring[(j + 1) % count], ring[j - 1])
                along = sub(rings[min(i + 1, len(rings) - 1)][j], rings[max(i - 1, 0)][j])
                n = unit(cross(across, along))
                row.append(n if dot(n, sub(pos, centers[i])) > 0 else mul(n, -1))
            normals.append(row)
        for i in range(len(rings) - 1):
            for j in range(count):
                indices = [(i, j), (i, j - 1), (i + 1, j - 1), (i + 1, j)]
                pts = [rings[u][v] for u, v in indices]
                ns = [normals[u][v] for u, v in indices]
                if dot(cross(sub(pts[1], pts[0]), sub(pts[2], pts[0])), mid(ns)) < 0:
                    pts.reverse()
                    ns.reverse()
                self.poly(pts, tint(i, j), ns)
        for index, neighbor in ((0, 1), (-1, -2)):
            self.face(rings[index], centers[neighbor], tint(index, 0))

    def write(self):
        for i in range(0, len(self.indices), 3):
            verts = [self.verts[k] for k in self.indices[i:i + 3]]
            a, b, c = (v[:3] for v in verts)
            assert len({v[9] for v in verts}) == 1
            assert length(cross(sub(b, a), sub(c, a))) > 1e-8
        assert all(abs(length(v[3:6]) - 1) < 1e-5 for v in self.verts)
        assert {v[9] % 10 for v in self.verts} == set(range(9))
        raw = b''.join(pack('<11f', *v) for v in self.verts)
        indices = pack('<%dH' % len(self.indices), *self.indices)
        chunk = raw + indices + b'\0' * (-len(indices) % 4)
        attrs = dict(POSITION=0, NORMAL=1, COLOR_0=2, TEXCOORD_0=3)
        acc = [dict(bufferView=0, byteOffset=k * 12, count=len(self.verts),
                    componentType=5126, type="VEC2" if k == 3 else "VEC3") for k in range(4)]
        acc[0].update(min=list(map(min, zip(*self.verts)))[:3], max=list(map(max, zip(*self.verts)))[:3])
        acc.append(dict(bufferView=1, count=len(self.indices), componentType=5123, type="SCALAR"))
        data = dict(asset=dict(version="2.0", generator="Maple Bay"), scene=0, scenes=[dict(nodes=[0])],
                    nodes=[dict(name="Skipper", mesh=0)], accessors=acc,
                    meshes=[dict(name="Skipper", primitives=[dict(attributes=attrs, indices=4)])],
                    bufferViews=[dict(buffer=0, byteLength=len(raw), byteStride=44, target=34962),
                                 dict(buffer=0, byteOffset=len(raw), byteLength=len(indices), target=34963)],
                    buffers=[dict(byteLength=len(chunk))])
        header = json.dumps(data, separators=(',', ':')).encode()
        header += b' ' * (-len(header) % 4)
        out = ROOT / 'assets/coast/bay32/air/skipper.glb'
        out.write_bytes(pack('<4sIII4s', b'glTF', 2, 28 + len(header) + len(chunk), len(header), b'JSON')
                        + header + pack('<I4s', len(chunk), b'BIN\0') + chunk)
        print(out.name, len(self.indices) // 3, 'triangles', len(self.verts), 'vertices')


def fuselage(m):
    # Longitudinal stations: Z, half beam, belt height, crown and keel height.
    stations = [
        (-1.607, .212, .857, 1.050, .655), (-1.567, .263, .861, 1.084, .583),
        (-1.46, .319, .868, 1.125, .526), (-1.32, .343, .878, 1.149, .496),
        (-1.29, .347, .881, 1.153, .493), (-1.048, .383, .895, 1.194, .476),
        (-.933, .399, .901, 1.322, .469), (-.749, .421, .907, 1.486, .459),
        (-.669, .433, .910, 1.520, .455), (-.623, .440, .910, 1.536, .454),
        (-.327, .454, .910, 1.556, .451), (-.104, .451, .910, 1.549, .456),
        (-.052, .447, .908, 1.542, .46), (.184, .425, .904, 1.472, .478),
        (.372, .388, .896, 1.368, .496), (.433, .373, .893, 1.325, .504),
        (.76, .307, .885, 1.198, .558), (1.28, .208, .900, 1.095, .666),
        (1.68, .143, .921, 1.061, .741), (2.07, .096, .951, 1.051, .823),
        (2.266, .056, .975, 1.036, .908), (2.318, .022, .990, 1.015, .963)]
    angles = [0, 18, 37, 54, 64, 72, 76, 82, 86, 90, 97, 114, 132, 145, 162, 176, 180]
    rings = []
    for z, r, belt, top, base in stations:
        pts = []
        for side in SIDES:
            for a in angles[:-1]:
                t = radians(a)
                c = cos(t) * side
                pts.append((side * r * sin(t), belt + c * ((top - belt) if c > 0 else (belt - base)), z))
        rings.append(pts)

    def paint(i, j):
        # Twin curved stripes, wraparound windscreen, pillars and quarter lights.
        j = j if 0 < j <= 16 else 33 - (j or 32)
        a = angles[j - 1]
        if i < 3:
            return CORAL
        if i == 3:
            return GOLD
        if (5 <= i <= 7 and 90 < a < 176) or (i in (9, 10, 12, 13) and 90 < a < 143):
            return GLASS
        if a <= 64:
            return TEAL
        if a == 76:
            return CORAL
        if a == 86:
            return GOLD
        return IVORY

    m.loft(rings, paint)
    for s in SIDES:
        # Dual air inlets, chrome rims, short exhausts and service vents.
        for z, radius, col in ((-1.569, .071, GOLD), (-1.577, .058, INK)):
            m.ball((s * .199, .842, z), (radius, radius * .75, .056), col, 10, 5)
        m.beam((s * .209, .56, -1.414), (s * .226, .422, -1.271), .042, STEEL)
        for k in range(4):
            m.box((s * (.362 + k * .009), .932, -1.206 + k * .052), (.018, .116, .024), INK, (19, 0, 0))
        m.box((s * .453, .932, -.181), (.023, .026, .112), STEEL, bevel=.008)
        m.beam((s * .34, .728, .399), (s * .443, .5, .406), .016, STEEL)
        m.box((s * .492, .49, .405), (.139, .026, .183), DEEP)
    m.beam((0, 1.412, .224), (0, 1.648, .335), .019, DEEP)


def propeller(m):
    m.joint = PROP
    hub = (0, .857, -1.694)
    profile = [(-.243, .024), (-.212, .083), (-.141, .134), (-.087, .149),
               (-.056, .154), (-.024, .154), (.035, .132), (.084, .121)]
    m.loft([[add(hub, (r * sin(i * tau / 20), r * cos(i * tau / 20), z)) for i in range(20)]
            for z, r in profile], lambda i, j: GOLD if i == 3 else CORAL if i < 5 else DEEP)
    for k in range(3):
        angle = tau * k / 3
        sections = []
        # Each blade twists out towards the tip; leading edges sweep slightly aft.
        for r, sweep, width, twist in [(.104, 0, .036, 37), (.302, .012, .073, 24),
                                       (.493, .005, .067, 17), (.581, -.012, .061, 13),
                                       (.62, -.026, .055, 12), (.693, -.063, .042, 9),
                                       (.712, -.075, .021, 8)]:
            pts = []
            for i in range(8):
                u = width * cos(tau * i / 8)
                x = sweep + u * cos(radians(twist))
                z = u * sin(radians(twist)) + .014 * sin(tau * i / 8)
                pts.append(add(hub, (x * cos(angle) - r * sin(angle), r * cos(angle) + x * sin(angle), z)))
            sections.append(pts)
        m.loft(sections, lambda i, j: GOLD if i >= 4 else IVORY if i == 3 else INK)
        m.ball(add(hub, (.124 * cos(angle), .124 * sin(angle), -.131)), .014, STEEL, 6, 3)

    m.joint = FIXED


def foil(m, stations, tint, upright=False):
    # Cambered cross section from rounded leading edge to narrow hinge line.
    contour = [(0, 0), (.057, .39), (.225, .6), (.42, .55), (.75, .38), (1, .16),
               (1, -.12), (.64, -.24), (.25, -.4), (.058, -.28)]
    rings = []
    for span, height, front, back, thickness in stations:
        pts = []
        for t, y in contour:
            z = front + (back - front) * t
            h = height + y * thickness
            pts.append((h, span, z) if upright else (span, h, z))
        rings.append(pts)
    m.loft(rings, tint)


def roundel(m, at, radius, normal, across, up):
    """Raised enamel maple roundel with an inlaid three-lobed leaf."""
    def p(x, y, z):
        return add(at, mul(add(add(mul(across, x), mul(up, y)), mul(normal, z)), radius))
    for rad, depth, col in ((1, 0, GOLD), (.88, .025, IVORY)):
        m.poly([p(rad * cos(i * tau / 20), rad * sin(i * tau / 20), depth) for i in range(20)], col)
    outline = [(0, .77), (.168, .441), (.32, .518), (.235, .12), (.428, .315),
               (.477, .192), (.714, .213), (.624, -.008), (.716, -.067),
               (.339, -.304), (.409, -.429), (.052, -.374), (.045, -.68)]
    shape = outline + [(-x, y) for x, y in reversed(outline[1:])]
    for k, (x, y) in enumerate(shape):
        m.tri(p(0, 0, .05), p(x, y, .05), p(*shape[k - 1], .05), CORAL)


def wings(m):
    for s in SIDES:
        stations = [(.2, -.825, .126, .18), (.644, -.775, .126, .169), (1.47, -.628, .126, .138),
                    (2.25, -.45, .126, .103), (2.43, -.397, .126, .098), (2.49, -.379, .126, .093),
                    (2.521, -.365, .304, .088), (2.68, -.31, .266, .076),
                    (2.762, -.236, .207, .063), (2.79, -.132, .123, .044)]
        foil(m, [(s * x, .62 + .062 * x, front, back, h) for x, front, back, h in stations],
             lambda i, j: CORAL if i >= 5 else GOLD if i == 4 else DEEP if i == 3 else IVORY)
        for k in range(3):
            # Walk pads at the root and three exposed stainless hinge knuckles.
            x = .488 + k * .065
            m.box((s * x, .743 + k * .004, -.414), (.049, .011, .34), DEEP, (4, 0, 0))
            x = .6 + k * .806
            m.beam((s * (x - .03), .625 + .062 * x, .13), (s * (x + .03), .625 + .062 * x, .13), .018, STEEL)
        roundel(m, (s * 1.908, .818, -.234), .218, (0, 1, 0), (1, s * .037, .201), (.18, .031, -1))
        m.joint = FLAP
        foil(m, [(s * x, .62 + .062 * x, .124, z, .059) for x, z in
                 ((.454, .386), (1.441, .356))], lambda i, j: IVORY)
        m.joint = AILERON
        foil(m, [(s * x, .62 + .062 * x, .124, z, .048) for x, z in
                 ((1.454, .355), (2.25, .327), (2.43, .311), (2.495, .303))],
             lambda i, j: DEEP if i == 1 else GOLD if i == 2 else IVORY)
        m.joint = FIXED

        foil(m, [(s * x, 1.03, z, 2.119, .077) for x, z in
                 ((.023, 1.54), (.79, 1.736), (.844, 1.757), (.926, 1.806), (1.01, 1.937))],
             lambda i, j: CORAL if i >= 2 else GOLD if i == 1 else TEAL)
        m.joint = ELEVATOR
        foil(m, [(s * x, 1.03, 2.116, z, .041) for x, z in
                 ((.132, 2.313), (.79, 2.279), (.844, 2.269), (.926, 2.237), (1.01, 2.17))],
             lambda i, j: CORAL if i >= 2 else GOLD if i == 1 else TEAL)
        m.joint = FIXED

    foil(m, [(y, 0, z, 2.216, w) for y, z, w in
             ((.99, 1.163, .126), (1.132, 1.494, .12), (1.702, 1.877, .102),
              (1.755, 1.91, .096), (1.847, 1.988, .078), (1.878, 2.071, .058))],
         lambda i, j: CORAL if i < 2 else GOLD if i == 2 else DEEP, True)
    for s in SIDES:
        roundel(m, (.071 * s, 1.443, 1.988), .172, (s, 0, 0), (0, 0, 1), (0, 1, 0))
    m.joint = RUDDER
    foil(m, [(y, 0, 2.213, z, .051) for y, z in
             ((1.06, 2.394), (1.106, 2.434), (1.702, 2.41), (1.755, 2.405), (1.853, 2.375), (1.878, 2.319))],
         lambda i, j: CORAL if i < 2 else GOLD if i == 2 else DEEP, True)
    m.joint = FIXED


def undercarriage(m):
    for s in SIDES:
        m.beam((s * .257, .567, -.108), (s * .496, .198, 0), .041, IVORY)
        m.beam((s * .496, .302, -.032), (s * .496, .155, 0), .028, STEEL)
        m.beam((s * .488, .156, 0), (s * .615, .156, 0), .029, DEEP)
    m.joint = FORK
    m.beam((0, .496, -1.237), (0, .218, -1.237), .031, STEEL)
    for s in SIDES:
        m.beam((0, .26, -1.237), (.06 * s, .214, -1.237), .017, DEEP)
        m.beam((.06 * s, .214, -1.237), (.06 * s, .122, -1.237), .018, DEEP)
    for x, y, z in ((-.57, .156, 0), (.57, .156, 0), (0, .122, -1.237)):
        m.joint = MAINS if x else NOSE
        m.loft([[(x + d * y, y + r * y * sin(i * tau / 16), z + r * y * cos(i * tau / 16)) for i in range(16)]
                for d, r in [(-.36, .61), (-.32, .85), (-.21, .981), (0, 1),
                             (.21, .981), (.32, .85), (.36, .61)]], lambda i, j: TYRE)
        for radius, width, color in ((.618, .755, STEEL), (.497, .775, DEEP), (.223, .817, GOLD)):
            m.cyl((x, y, z), radius * y, width * y, color, 12, rot=(0, 0, 90))
        for k in range(5):
            a = tau * k / 5
            m.box((x, y + cos(a) * y * .337, z + sin(a) * y * .337),
                  (.786 * y, .324 * y, .086 * y), STEEL, (k * 72, 0, 0))
    m.joint = FIXED


if __name__ == '__main__':
    plane = Plane()
    fuselage(plane)
    wings(plane)
    undercarriage(plane)
    propeller(plane)
    plane.write()

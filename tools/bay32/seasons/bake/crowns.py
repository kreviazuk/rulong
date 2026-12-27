"""Bake the four shared, branch-fitted detail meshes.

Run python3 -B tools/bay32/seasons/bake/crowns.py, then import with Godot.
Only the coordinates of the original shoots are sampled. The detail meshes
do not contain a second copy of the street tree or its stem.
"""
import math
import random
import sys
from math import sin, cos, pi, tau
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[4]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / 'tools/cafe_study'))
import flora as f
from mesh import Model, add, sub, mul, dot, cross, unit, mid, rgb, length

OUT = ROOT / 'assets/coast/bay32/seasons'
UP = (0, 1, 0)
rng = random.Random()
R = rng.uniform


def sample():
    """Replay the café generator without consuming any of its random numbers."""
    shoots, forks = [], []
    limb = f.limb

    def record(model, path, widths, sides):
        if sides == 4:
            shoots.append([])
        elif sides == 6:
            forks.append(path)
        limb(model, path, widths, sides)

    def blade(model, points, normals, colors, indices):
        if len(points) == 6:
            shoots[-1].append((points[0], points[3]))

    with patch.object(f, 'limb', record), patch.object(f, 'patch', blade):
        f.tree(0)
    assert len(forks) == 13 and len(shoots) == 91
    assert all(len(leaves) == 45 for leaves in shoots)
    return shoots, forks


def tip(leaves, normal):
    return max(leaves, key=lambda leaf: dot(normal, leaf[1]))


def polar(x, y, angle):
    return add(mul(x, cos(angle)), mul(y, sin(angle)))


def fan(model, points, normals, colors):
    indices = []
    for k in range(1, len(points)):
        indices.extend((0, k, (k % (len(points) - 1)) + 1))
    f.patch(model, points, normals, colors, indices)


def spring(m, leaves, axis, index):
    # Offset several tightly cupped flowers along a single terminal shoot.
    stem, end = tip(leaves, axis)
    centre = f.mix(stem, end, .88)
    x = unit(cross(axis, UP))
    y = cross(axis, x)
    tone = rng.choice(['ffe1de', 'ffedf1', 'ffb6c5', 'ffd0db'])
    for k in range(2 + (index % 2)):
        a = index * f.GOLDEN + k * 2.17
        direction = polar(x, y, a)
        origin = add(centre, mul(direction, R(.058, .105)))
        face = unit(add(axis, mul(direction, R(.3, 1.))))
        radius = R(.074, .124) * (.83 if k else 1.)
        e = unit(cross(face, direction))
        t = cross(face, e)
        m.tri(add(stem, mul(e, .007)), sub(stem, mul(e, .007)), origin, 'a66656')
        points, colors, normals = [origin], [rgb('d95174')], [face]
        for lobe in range(5):
            bearing = (lobe + .23 * k) * tau / 5
            scale = R(.94, 1.1)
            for offset, span, rise in [(-.63, .49, .045), (-.34, .93, .28),
                                       (.04, 1., .38), (.41, .92, .26)]:
                ray = polar(e, t, bearing + offset)
                delta = add(mul(ray, span), mul(face, rise))
                points.append(add(origin, mul(delta, scale * radius)))
                normals.append(unit(sub(face, mul(ray, .38))))
                colors.append(rgb(tone if span > .6 else 'ff849f'))
        fan(m, points, normals, colors)
        # The warm raised pollen cluster catches the evening rim light.
        heart = add(origin, mul(face, .09 * radius))
        fan(m, [add(heart, mul(face, radius * .18))] + [
            add(heart, mul(polar(e, t, j * tau / 5), radius * .23)) for j in range(5)
        ], [face] * 6, [rgb('fff5ba')] + [rgb('ffa641')] * 5)


def summer(m, leaves, axis, index):
    # Veined sprays extend towards the canopy edge and fill gaps between tiers.
    for side in [1, -1]:
        direction = unit(add(axis, mul(cross(axis, UP), side * .78)))
        stem, end = tip(leaves, direction)
        start = f.mix(stem, end, .23)
        line = sub(end, start)
        right = unit(cross(direction, UP))
        light = unit(add(axis, (0, .81, 0)))
        for k in range(5):
            origin = add(start, mul(line, .16 * k))
            wing = mul(right, (1 if k % 2 else -1) * (1.15 - k * .23))
            front = add(add(direction, wing), (0, R(-.27, .45), 0))
            vec = mul(unit(front), R(.19, .31))
            span = mul(unit(cross(vec, light)), length(vec) * .26)
            crest = add(f.mix(origin, add(origin, vec), .39), mul(light, .033))
            edge = sub(crest, mul(light, .022))
            tone = rgb(rng.choice(['388a53', '70ae3e', '91c847', '548c38', '38805f']))
            fan(m, [crest, origin, add(edge, span), add(origin, vec), sub(edge, span)],
                [light, light, add(light, span), light, sub(light, span)],
                [mul(tone, 1.35), mul(tone, .49), tone, mul(tone, 1.19), mul(tone, .84)])


# Five tapering lobes. A lifted midrib makes the blade readable from underneath.
MAPLE = [(-.16, -.38), (-.64, -.49), (-.52, -.25), (-.87, -.19),
         (-.46, .02), (-.81, .47), (-.41, .39), (-.23, .30), (0., 1.),
         (.22, .31), (.43, .4), (.81, .47), (.46, .02), (.87, -.19),
         (.52, -.25), (.64, -.49), (.13, -.38), (0., -.44)]


def maple(m, origin, face, heading, size, tone):
    right = unit(cross(heading, face))
    up = cross(face, right)
    base = sub(origin, mul(up, size * .42))
    stem = sub(origin, mul(up, size * .91))
    m.tri(add(base, mul(right, .006)), sub(base, mul(right, .006)), stem, '93372c')
    points = [origin]
    colors = [mul(tone, 1.23)]
    normals = [face]
    for x, y in reversed(MAPLE):
        fold = .16 * abs(x) + .09 * y * y
        move = add(add(mul(up, y), mul(right, x)), mul(face, fold))
        points.append(add(origin, mul(move, size)))
        normals.append(sub(face, mul(right, x * .51)))
        colors.append(f.mix(tone, rgb('ffce57'), max(0., y) * .35))
    fan(m, points, normals, colors)


def autumn(m, leaves, axis, index):
    tone = rng.choice(['ffae29', 'dd3c18', 'ba2520', 'f9620d', 'ffcd43'])
    for side in [-1, 1]:
        tangent = unit(cross(axis, UP))
        face = unit(add(axis, mul(tangent, side * .6)))
        stem, end = tip(leaves, face)
        vec = unit(add(sub(end, stem), mul(tangent, .12 * side)))
        maple(m, f.mix(stem, end, .95), face, vec, R(.127, .19), rgb(tone))


def cushion(m, origin, radius, height, angle, width=.86):
    # A continuous scalloped lip under a domed top, shaded in cool reflected light.
    sides = 7
    phase = R(0., tau)
    points = [add(origin, (0, height, 0))]
    colors = [rgb('fffdf5')]
    normals = [UP]
    indices = []
    for k in range(sides):
        a = k * tau / sides
        d = f.radial(angle + a)
        delta = mul(polar(f.radial(angle), f.radial(angle + pi/2, width), a),
                    radius * R(.91, 1.1))
        dip = .21 * cos(3 * a + phase)
        for scale, rise, vertical, tint in [(.77, .71 + dip * .46, 1., 'edf7ff'),
                                           (1., .17 + dip, .27, 'c4def9'),
                                           (.77, -.53 + dip, -.65, '8ba7ce')]:
            points.append(add(origin, add(mul(delta, scale), (0, height * rise, 0))))
            normals.append(add(d, (0, vertical, 0)))
            colors.append(rgb(tint))
        p, q = k * 3 + 1, ((k+1) % sides) * 3 + 1
        indices.extend((0, q, p))
        for j in (0, 1):
            indices.extend((p+j, q+j, p+j+1, p+j+1, q+j, q+j+1))
        indices.extend((p+2, q+2, 3*sides+1))
    points.append(sub(origin, (0, height * .74, 0)))
    normals.append((0, -1, 0))
    colors.append(rgb('7795b6'))
    f.patch(m, points, normals, colors, indices)


def winter(m, leaves, axis, index):
    high = sorted((p for _, p in leaves), key=lambda p: -p[1])
    centre = mid(high[:9])
    size = R(.182, .30)
    cushion(m, centre, size, R(.07, .15), R(0, tau))
    if index % 3 == 1:
        cushion(m, f.mix(centre, high[9], .53), size * .63, .084, R(0, tau))


def bake():
    shoots, forks = sample()
    f.mesh.out = OUT
    OUT.mkdir(parents=True, exist_ok=True)
    for season, draw in enumerate((spring, summer, autumn, winter)):
        rng.seed(2026320 + season)
        m = Model()
        for i, leaves in enumerate(shoots):
            v = mid([p for _, p in leaves])
            axis = unit((v[0], .73 * (v[1] - 3.51), v[2]))
            draw(m, leaves, axis, i)
        # Keep all windfalls inside the existing tree pit on the pavement.
        if draw == autumn:
            for _ in range(15):
                maple(m, f.radial(R(0, tau), R(.22, .38), R(.005, .014)), UP,
                      f.radial(R(0, tau)), R(.042, .092), rgb(rng.choice(
                          ['ffac23', 'e64d11', 'c33714', 'ee8929'])))
        if draw == winter:
            for fork in forks:
                for a, b in zip(fork[1:], fork[2:]):
                    midline = add(mid([a, b]), (0, .037, 0))
                    cushion(m, midline, length(sub(b, a)) * .51, .047,
                            math.atan2(b[2]-a[2], b[0]-a[0]), .36)
            for i in range(8):
                a = i * f.GOLDEN
                cushion(m, f.radial(a, .205, .018), R(.146, .252), R(.059, .12), a)
        # Back faces are lit from below. Reject folds and reversed winding.
        for i, j, k in zip(*[iter(m.indices)]*3):
            a, b, c = m.verts[i], m.verts[j], m.verts[k]
            normal = cross(sub(b[:3], a[:3]), sub(c[:3], a[:3]))
            assert dot(normal, mid([a[3:6], b[3:6], c[3:6]])) > 1e-10
        f.save(draw.__name__, m)


if __name__ == '__main__':
    bake()

"""Bake the street miniatures. Run python3 -B tools/bay32/street/bake/props.py."""
from math import cos, sin, tau, pi
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[4]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / 'art'))
import mesh
from mesh import Model, add

MILK, GOLD, ROSE = 'fff4d6', 'ffbd50', 'e85348'
HONEY, OAK, NUT = 'edb463', 'b6633e', '743a2c'
JADE, PINE, INK = '3eb6a6', '275859', '28283d'


def stool():
    # Sized for the coast mini's bent knee, including the rounded seat pad.
    m = Model()
    for i in range(3):
        x, z = cos(tau*i/3), sin(tau*i/3)
        m.beam((x*.160, .014, z*.160), (x*.109, .174, z*.109), .024, OAK)
        m.cyl((x*.160, .013, z*.160), .026, .026, NUT, 8)
    m.cyl((0, .153, 0), .169, .032, HONEY, 16, top=.197)
    m.cyl((0, .180, 0), .200, .025, NUT, 16)
    m.cyl((0, .196, 0), .211, .016, GOLD, 16, top=.209)
    m.cyl((0, .214, 0), .209, .020, JADE, 16, top=.185)
    return m


def piece(m, x, z, kind, white, h=.56):
    tint = MILK if white else INK
    accent = 'd78234' if white else JADE
    segments = 8
    def disc(y, a, b, height, color=tint):
        m.cyl((x, h+y+height/2, z), a, height, color, segments, b)
    disc(0, .035, .031, .014)
    disc(.014, .029, .027, .006, accent)
    if kind == 'rook':
        disc(.020, .027, .021, .048)
        disc(.068, .024, .033, .014)
        for i in range(4):
            a = i*pi/2
            m.box((x+.021*cos(a), h+.089, z+.021*sin(a)), (.015, .016, .015), tint)
    else:
        neck = .040 if kind == 'pawn' else .070
        disc(.020, .028, .014, neck-.018)
        disc(neck, .026, .022, .006, accent)
        m.ball((x, h+neck+.024, z), (.021, .024, .021), tint, 8, 4)
        if kind == 'king':
            m.box((x, h+.128, z), (.011, .042, .011), tint)
            m.box((x, h+.134, z), (.011, .010, .040), tint)


def board():
    m = Model()
    # Chessboard top is 56 cm above the ground. Pieces on the two outer
    # files are separate moving meshes. A clear middle keeps shoes free.
    for y, radius, height, tint, top in [
            (.019, .274, .038, PINE, .267), (.050, .251, .030, JADE, .190),
            (.090, .160, .050, PINE, .092), (.246, .089, .278, PINE, .078),
            (.353, .092, .021, GOLD, .092), (.420, .082, .100, JADE, .213)]:
        m.cyl((0, y, 0), radius, height, tint, 16, top)
    m.box((0, .486, 0), (.754, .060, .754), NUT, bevel=.021)
    m.box((0, .526, 0), (.866, .052, .866), OAK, bevel=.021)
    m.box((0, .547, 0), (.833, .014, .833), GOLD, bevel=.006)
    m.box((0, .554, 0), (.810, .007, .810), NUT)
    for i in range(8):
        for j in range(8):
            x, z = .098*(i-3.5), .098*(j-3.5)
            d = .049
            m.quad((x-d, .56, z-d), (x-d, .56, z+d), (x+d, .56, z+d),
                   (x+d, .56, z-d), 'ffe4aa' if (i+j)%2 else '3e8173')
    for s in [-1, 1]:
        for i, j in [(2.5, 3.5), (1.5, 1.5), (2.5, -.5), (.5, -2.5)]:
            piece(m, -.098*i*s, .098*j*s, 'pawn', s == 1)
        piece(m, -.343*s, -.147*s, 'king', s == 1)
        piece(m, -.245*s, -.245*s, 'bishop', s == 1)
    return m


def rook(white):
    m = Model()
    piece(m, 0., 0., 'rook', white, 0.)
    return m


def easel():
    # Local -Z faces the ocean. Canvas surface at -.52 belongs to the
    # painter's frame of reference; the brush tip reaches that plane.
    m = Model()
    for s in [-1, 1]:
        m.beam((.285*s, .015, -.431), (.062*s, 1.310, -.591), .028, HONEY)
        m.cyl((.285*s, .015, -.431), .033, .030, NUT, 8)
    m.beam((0, .015, -.823), (0, 1.307, -.591), .030, OAK)
    m.cyl((0, .015, -.823), .032, .030, NUT)
    m.box((0, 1.298, -.595), (.206, .064, .065), OAK, bevel=.012)
    m.box((0, 1.308, -.553), (.100, .082, .020), GOLD, bevel=.008)
    m.box((0, .500, -.506), (.430, .044, .042), OAK, bevel=.006)
    m.box((0, .719, -.529), (.745, .036, .109), HONEY, bevel=.008)
    m.box((0, .740, -.477), (.746, .034, .016), NUT, bevel=.006)
    m.box((0, .990, -.563), (.690, .496, .037), OAK, bevel=.009)
    m.box((0, .990, -.540), (.664, .474, .024), MILK, bevel=.003)
    # A painted miniature of the bay with the lighthouse and sailboat.
    def patch(color, z, *xy):
        m.poly([(x, .990+y, -.527+z*.0007) for x, y in xy], color)
    def rect(c, z, x, y, w, h):
        patch(c, z, (x, y), (x+w, y), (x+w, y+h), (x, y+h))
    rect('92d0e9', 0, -.304, -.209, .608, .418)
    m.ball((-.156, 1.099, -.526), (.061, .061, .001), 'ffdc89', 16, 6)
    for x, y in ((.085, .137), (.201, .107), (-.096, .088)):
        m.ball((x, .990+y, -.524), (.062, .009, .001), MILK, 10, 4)
    for x, y in [(-.198, .034), (-.077, .064), (.020, .044)]:
        patch('7794b3', 4, (max(-.304, x-.149), -.03), (x, y), (x+.132, -.03))
    rect('268bb0', 5, -.304, -.209, .608, .188)
    patch(JADE, 6, (-.304, -.209), (.304, -.209), (.304, -.099), (-.304, -.142))
    patch(PINE, 6, (-.304, -.094), (-.221, -.019), (-.103, -.016), (-.061, -.043), (-.304, -.129))
    rect(MILK, 7, -.212, -.044, .041, .116)
    for y in [-.006, .043]:
        rect(ROSE, 8, -.212, y, .041, .024)
    rect(INK, 8, -.210, .072, .037, .020)
    patch(ROSE, 8, (-.231, .092), (-.152, .092), (-.191, .127))
    patch(NUT, 7, (.069, -.131), (.201, -.131), (.234, -.102), (.038, -.102))
    rect(NUT, 8, .143, -.105, .007, .171)
    patch(MILK, 9, (.041, -.084), (.131, -.084), (.131, .063))
    patch(GOLD, 9, (.163, -.072), (.232, -.072), (.163, .038))
    for x, y in [(-.179, -.154), (-.049, -.094), (.123, -.158), (.181, -.179)]:
        rect('bbe8d2', 9, x, y, .091, .008)
    return m


def palette():
    m = Model()
    m.ball((-.049, 0, -.019), (.148, .021, .106), HONEY, 16)
    for j, c in enumerate([ROSE, GOLD, MILK, JADE, '2f659b', INK]):
        a = j*.726+.20
        m.ball((-.047+.106*cos(a), .018, -.015-.071*sin(a)), (.023, .011, .021), c, 8, 4)
    return m


def brush():
    m = Model()
    m.cyl((0, 0, -.029), .009, .269, '326478', 8, top=.012, rot=(90, 0, 0))
    m.cyl((0, 0, -.177), .014, .045, GOLD, 8, rot=(90, 0, 0))
    m.cyl((0, 0, -.214), .003, .035, ROSE, 8, top=.014, rot=(90, 0, 0))
    return m


def apron():
    # Draped canvas over both original jacket styles. Keep arms and pockets
    # clear, and tie both ends on the back above the waist.
    m = Model()
    for s in [-1, 1]:
        m.beam((.102*s, .856, -.15), (.107*s, 1.000, -.102), .018, PINE)
        m.beam((.107*s, 1.000, -.102), (.133*s, 1.029, -.015), .018, PINE)
        m.ball((.106*s, .874, -.182), .013, GOLD, 8, 4)
    m.box((0., .724, -.157), (.271, .372, .040), '347e76', bevel=.019)
    m.box((0., .644, -.18), (.196, .091, .022), PINE, bevel=.010)
    for x, y, c in [(-.046, .802, GOLD), (.026, .710, ROSE), (-.036, .769, MILK), (.078, .637, JADE)]:
        m.ball((x, y, -.192 if y<.70 else -.178), (.012, .016, .005), c, 8, 4)
    return m


def umbrella():
    m = Model()
    # The grip sits at the origin. The brim dips toward each rib tip.
    m.cyl((0, .57, 0), .011, 1.27, INK, 8)
    m.cyl((0, -.020, 0), .020, .188, HONEY, 10)
    m.cyl((0, .067, 0), .023, .021, NUT, 10)
    prev = (0, -.114, 0)
    for j in range(1, 9):
        a = pi*j/8
        p = (0, -.114-.058*sin(a), .058-.058*cos(a))
        m.beam(prev, p, .019, OAK)
        prev = p
    m.ball(prev, .020, GOLD, 8, 4)
    m.cyl((0, .914, 0), .025, .094, HONEY)
    m.cyl((0, 1.248, 0), .022, .111, INK)
    m.ball((0, 1.298, 0), .026, GOLD, 10, 5)
    rows = [(.00, 1.238), (.22, 1.222), (.49, 1.165), (.73, 1.073), (.925, .95), (.953, .928), (1., .880)]
    for i in range(10):
        def point(row, k):
            t, y = row
            a = tau*(i+.25*k)/10
            r = .822*t
            return (r*cos(a), y+.061*sin(k*pi/4)*t*t, r*sin(a))
        base = 'e95642' if i % 2 else 'ff8b4a'
        for j, (u, v) in enumerate(zip(rows, rows[1:])):
            for k in range(4):
                m.quad(point(u, k), point(u, k+1), point(v, k+1), point(v, k),
                       MILK if j==4 else base)
            m.beam(point(u, 0), point(v, 0), .005, '7d3a39', 5)
        m.ball(point(rows[-1], 0), .015, GOLD, 7, 4)
        m.beam((0, .911, 0), point(rows[2], 0), .006, INK, 5)
    return m


def cup():
    m = Model()
    # The origin is the palm centre, not the bottom of the takeaway cup.
    m.cyl((0, 0, 0), .049, .169, MILK, 14, .067)
    m.cyl((0, -.006, 0), .055, .082, PINE, 14, .064)
    m.cyl((0, .086, 0), .073, .014, NUT, 14)
    m.cyl((0, .101, 0), .067, .019, OAK, 14, .061)
    for s in [-1, 1]:
        m.ball((.059*s, -.006, 0), (.007, .022, .015), GOLD, 8, 4)
    return m


def bag():
    m = Model()
    for s in [-1, 1]:
        m.beam((.046*s, -.132, -.097), (0, 0, 0), .011, HONEY)
        m.beam((.046*s, -.132, .097), (0, 0, 0), .011, HONEY)
    m.box((0, -.249, 0), (.169, .226, .256), 'f1cd92', bevel=.017)
    m.box((0, -.148, 0), (.172, .034, .261), ROSE, bevel=.008)
    m.box((0, -.129, 0), (.148, .004, .235), OAK)
    for s in [-1, 1]:
        m.ball((.082*s, -.246, 0), (.007, .051, .047), ROSE, 12)
        m.ball((.088*s, -.237, 0), (.006, .029, .025), MILK, 10)
    for i in range(5):
        m.ball((.036*cos(i*2), -.112, .062+.04*sin(i*2)),
               (.030, .075, .031), [JADE, PINE, '96bc52'][i%3], 7, 4, rot=(i*12, 0, i*24))
    m.ball((0, -.086, -.112), (.046, .135, .039), HONEY, 10, 6, rot=(-28, 0, 0))
    for j in range(3):
        m.ball((-.007, -.065+j*.026, -.161-j*.012), (.021, .008, .009), MILK, 8, 4)
    return m


def beret():
    # Dimensions relative to the head joint, including both the headphone
    # arch and the runner's side curls under a loose rolled wool brim.
    m = Model()
    profile = [
        (1.520, .359, .333, .000), (1.556, .433, .368, .000),
        (1.608, .444, .380, .000), (1.644, .475, .402, -.008),
        (1.715, .462, .398, -.017), (1.793, .379, .353, -.053),
        (1.844, .265, .260, -.081), (1.867, .096, .097, -.095)]
    colors = ['822840', 'a93849', 'cd4554', 'd94956', 'da4d55', 'e85356', 'f36559']
    prev = []
    for j, (y, w, d, dx) in enumerate(profile):
        row = []
        for k in range(24):
            a = tau*k/24
            row.append((w*cos(a)+dx, y-1.077+.012*cos(a)*min(j, 3), .009-d*sin(a)))
        if prev:
            for k in range(24):
                m.quad(prev[k-1], prev[k], row[k], row[k-1], colors[j-1])
        else:
            m.poly(row[::-1], colors[0])
        prev = row
    m.poly(row, colors[-1])
    m.beam((-.095, .778, .009), (-.115, .847, .021), .024, '972947')
    m.ball((-.115, .847, .021), .024, 'b23a4b', 8, 4)
    for x in [-.384, .384]:
        m.ball((x, .523, -.177), (.018, .022, .018), GOLD, 8, 4)
    return m


def spectacles():
    m = Model()
    for s in [-1, 1]:
        points = []
        for k in range(17):
            a = k*tau/16
            x = .116 + .086*cos(a)
            points.append((s*x, .217+.081*sin(a), -.313+.34*(x-.116)))
        for u, v in zip(points, points[1:]):
            m.beam(u, v, .0075, NUT, 5)
        m.ball(points[0], .012, GOLD, 7, 4)
        m.beam(points[0], (.321*s,.236,-.039), .007, NUT, 6)
        m.beam((.034*s,.240,-.339), (0,.247,-.341), .006, GOLD, 6)
    return m


if __name__ == '__main__':
    mesh.out = ROOT / 'assets/coast/bay32/street'
    mesh.out.mkdir(exist_ok=True, parents=True)
    total = 0
    for build in [board, stool, easel, brush, palette, apron, umbrella, cup, bag, beret, spectacles]:
        total += build().save(build.__name__)
    for dark in [True, False]:
        total += rook(not dark).save('rook_dark' if dark else 'rook_light')
    print(f'Street props: {total} triangles')

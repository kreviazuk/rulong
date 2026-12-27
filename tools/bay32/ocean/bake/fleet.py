"""Originate the three coastal boats using Maple Bay's flat-shaded art kit.

Run python3 -B tools/bay32/ocean/bake/fleet.py before Godot import.
Units are metres, local -Z is forward, waterline at y=0. Each vessel is
one indexed mesh with a single draw surface, including the signal flags.
"""
import sys
from math import sin, cos, tau
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
sys.path.insert(0, str(ROOT / "art"))
import mesh

mesh.out = ROOT / "assets/coast/bay32/ocean"
mesh.out.mkdir(parents=True, exist_ok=True)
IVORY, PAPER, INK = "fff3d7", "fffaf1", "19364a"
STEEL, LINE, BRASS = "45717a", "6d4937", "efa73e"
WOOD, OAK, RUBBER = "c88e58", "8d5746", "242c38"
RED, CORAL, TEAL = "b53433", "ea5941", "13878d"
# Reserved swatches in marine.gdshader.
GLASS, GLASS2 = "23566e", "34829b"
PORT, STARBOARD, BEACON = "ff291d", "25f599", "ffda6c"
BUNTING, STRIPE = "ff233a", "fff36b"


def hull(m, length, beam, freeboard, main, waist, cap, fishing=False):
    """Sweep the keel out into a hard chine, then flare the sides into the bow."""
    # station, half-beam, sheer
    stations = [(-1, .012, .39), (-.935, .244, .31), (-.8, .567, .20),
                (-.64, .80, .11), (-.45, .943, .053), (-.21, .999, .008),
                (.08, 1, 0), (.46, .996, .005), (.73, .965, .024),
                (.88, .902, .047), (.963, .79, .07), (1, .592, .086)]
    if not fishing:
        stations = [(z, min(1, w * 1.12), s * .62) for z, w, s in stations]
    # y, transverse scale, longitudinal scale, accent of the top sheer.
    strakes = [(-.55, .49, .88, 0, "722f32"), (-.08, .86, .944, 0, "9c3337"),
               (.16, .929, .965, .04, "d34a37"), (.22, .943, .969, .08, IVORY),
               (.73, .976, .992, .68, main), (.81, .983, .994, .78, waist),
               (.939, .99, .996, .94, main), (.948, 1, .999, .95, cap),
               (1, 1, 1, 1, cap)]
    rows = []
    for y, w, scale, upsweep, paint in strakes:
        half = [(beam*.5*x*w, freeboard*(y+s*upsweep), length*.5*z*scale)
                for z, x, s in stations]
        row = half + [(-x, y, z) for x, y, z in reversed(half)]
        if rows:
            prev = rows[-1]
            for i, p in enumerate(row):
                m.face([prev[i-1], prev[i], p, row[i-1]], (0, 0, 0), paint)
        rows.append(row)
    m.face(rows[0], (0, 0, 0), "772e32")
    for i in range(1, len(half)):
        a, b = half[i-1:i+1]
        m.face([a, b, row[-i-1], row[-i]], (0, 0, 0), WOOD if fishing else "a8987e")
    return half


def guard(m, half, height, start, end, color=IVORY, radius=.038):
    """Twin rails track the sheer; the working deck can remain open astern."""
    for side in (-1, 1):
        def at(i, h):
            x, y, z = half[i]
            return x * side * .937, y + height*h, z*.975
        for i in range(start, end+1):
            m.beam(at(i, 0), at(i, 1), radius, color, 5)
            if i > start:
                for h in (.45, 1):
                    m.beam(at(i-1, h), at(i, h), radius*(.72 if h<1 else 1), color, 5)


def ring(m, center, radius, life=True):
    """Striped lifebuoy or solid tyre normal to X."""
    x, y, z = center
    sides = 16 if life else 12
    for i in range(sides):
        def point(j, r, a):
            t = tau*j/sides
            return x+a*radius, y+r*radius*sin(t), z+r*radius*cos(t)
        color = (IVORY if i%4==0 else "ff6125") if life else RUBBER
        for s in (-1, 1):
            m.quad(point(i, .54, s*.21), point(i, 1, s*.21),
                   point(i+1, 1, s*.21), point(i+1, .54, s*.21), color)
        m.quad(point(i, 1, -.21), point(i+1, 1, -.21),
               point(i+1, 1, .21), point(i, 1, .21), color)


def cabin(m, y, z, w, h, length, count, roof, trim=STEEL):
    """Pilot house with wraparound glazing above a solid sill."""
    m.box((0, y+h*.5, z), (w, h, length), IVORY, bevel=.105)
    m.box((0, y+h*.36, z), (w+.08, h*.06, length+.08), trim)
    for side in (-1, 1):
        for i in range(count):
            pitch = (length-.15)/count
            m.box((side*w*.5, y+h*.68, z+pitch*(i-(count-1)*.5)),
                  (.054, h*.44, pitch*.81), GLASS if i%3 else GLASS2)
        for i in range(4):
            m.box(((i-1.5)*w*.233, y+h*.68, z+side*length*.5),
                  (w*.187, h*.45, .052), GLASS2 if i==0 else GLASS)
    m.box((0, y+h+.073, z), (w+.38, .19, length+.36), roof, bevel=.061)
    for s, color in ((-1, PORT), (1, STARBOARD)):
        m.ball((s*w*.5, y+h+.235, z-length*.44), (.124,.153,.136), color, 7, 4)


def signal(m, y, z, height, w, pole=IVORY):
    top = y+height
    m.cyl((0, y+height*.5, z), .087, height, pole, 7, .046)
    m.beam((-w, top-.99, z), (w, top-.99, z), .051, pole, 6)
    m.ball((0, top, z), .125, BEACON, 8, 4)
    for x in (-w, w):
        m.beam((x, top-1, z), (0, top-1.71, z), .027, pole, 5)
        m.cyl((x, top-.86, z), .095, .19, BEACON, 6)
    # Flexible swallowtail, vertex offset driven by distance aft from the mast.
    for i in range(10):
        for side in (-1, 1):
            def edge(k, outer):
                u = k/10
                return (0, top-.49-.05*u+side*.31*outer, z+u*(1.03+.36*outer))
            m.quad(edge(i,0), edge(i,1), edge(i+1,1), edge(i+1,0),
                   STRIPE if i in (2,3) else BUNTING)


def trawler(m):
    rail = hull(m, 10, 3.78, 1.12, TEAL, "f9b452", INK, True)
    guard(m, rail, .56, 0, 5)
    guard(m, rail, .43, 6, 11, OAK)
    # Scuffed aft deck, under-house coaming and the winch.
    for i in range(13):
        m.box(((i-6)*.218, 1.156, 2.21), (.21, .052, 3.79),
              (WOOD,"d89b65","b97d50")[i%3])
    m.box((0, 1.32, -.98), (2.53, .39, 3.12), INK, bevel=.09)
    cabin(m, 1.51, -.98, 2.32, 1.68, 2.93, 3, CORAL, TEAL)
    m.box((0, 3.38, -.98), (1.96, .118, 2.63), RED, bevel=.05)
    m.cyl((0, 3.77, -1.72), .118, .75, STEEL, 7)
    m.cyl((0, 4.1, -1.72), .353, .24, IVORY, 10)
    m.cyl((.68, 3.84, .08), .166, 1, INK, 8)
    m.cyl((.68, 4.17, .08), .187, .114, CORAL, 8)
    signal(m, 3.43, -.65, 2.82, .99, BRASS)
    for s in (-1, 1):
        # A-frame net hoist and a pair of rigged towing booms.
        base = (s*1.16, 1.14, 1.3)
        pivot = (s*.5, 4.51, 1.35)
        end = (s*1.72, 3.75, 4.45)
        m.beam(base, pivot, .075, TEAL, 7)
        m.beam(base, end, .069, BRASS, 6)
        m.beam(pivot, end, .029, LINE, 5)
        m.beam(pivot, (0, 5.58, -.65), .021, LINE, 5)
        m.beam(end, (s*1.5, 1.63, 4.37), .019, LINE, 5)
        m.ball(end, .135, CORAL, 7, 4)
        ring(m, (s*1.265, 1.91, -.088), .304)
        for z in (-1.57, .5, 2.14):
            m.beam((s*1.734, 1.26, z), (s*1.86, .76, z), .035, WOOD, 5)
            ring(m, (s*1.88, .65, z), .358, False)
        for i in range(4):
            z = 1.72 + i*.52
            m.beam((s*1.61, 1.57, z), (s*1.682, 1.42, z), .021, LINE, 4)
            m.ball((s*1.64, 1.42, z), .194, "ff782f" if i%2 else IVORY, 7, 4)
        # Foredeck cleats.
        m.cyl((s*.42, 1.49, -3.79), .091, .39, INK, 6)
        m.cyl((s*.42, 1.663, -3.79), .139, .058, BRASS, 6)
    m.beam((-.52,4.51,1.35),(.52,4.51,1.35),.079,TEAL,6)
    m.cyl((0, 1.76, 1.34), .398, 1.61, WOOD, 12, rot=(0,0,90))
    for x in (-.79,.79):
        m.cyl((x,1.76,1.34),.516,.103,TEAL,12,rot=(0,0,90))
    # Stacked fish boxes, coiled nets and the skipper in a yellow sou'wester.
    for x, y, z in ((.71,1.45,2.86),(.71,2,2.86),(-.47,1.45,3.66)):
        m.box((x,y,z),(.93,.49,1.03),"429ba8",bevel=.06)
        m.box((x,y+.2,z),(1,.099,1.1),"a9ddd9")
    for i in range(3):
        m.cyl((-.52,1.32+i*.157,2.54),.394-i*.045,.19,"9aac73",9)
    m.cyl((-.47,1.91,3.66),.365,.32,"9aac73",9,.19)
    for s in (-1,1):
        m.beam((1.406,.0+1.16,-1.1+s*.111),(1.406,1.54,-1.1+s*.086),.096,INK,6)
    m.cyl((1.406,1.67,-1.1),.244,.454,"ffb530",8,.188)
    m.ball((1.406,2.085,-1.1),.225,"e7a473",9,5)
    m.cyl((1.406,2.232,-1.1),.321,.142,"ffc03c",10,.2)
    m.ball((1.406,2.289,-1.1),(.218,.156,.218),BRASS,8,4)


def pods(m, x, y, z):
    """Enclosed orange lifeboats in white davits."""
    for s in (-1,1):
        for d in (-.69,.69):
            m.beam(((x-.28)*s,y-.52,z+d),((x+.15)*s,y+.58,z+d),.067,IVORY,5)
        m.ball((x*s,y,z),(.47,.405,1.22),"ff7626",9,5)
        m.box((x*s,y+.23,z),(.633,.385,1.41),"ff9942",bevel=.12)
        m.box((x*s,y+.30,z),(.653,.14,1.08),INK)


def freighter(m):
    rail = hull(m, 26, 6.4, 2.33, "214566", RED, IVORY)
    guard(m,rail,.62,0,4)
    guard(m,rail,.62,8,11)
    # Five bays, three abreast. A painted corner casting, corrugations,
    # reinforced upper and lower sills and twin doors on the exposed ends.
    cargo = ("cd4333", "2b878c", "ef9d39", "447298", "a84035", "deceaa")
    for bay, rows in enumerate(((2,1,2),(2,2,2),(1,2,2),(2,2,1),(2,1,2))):
        for j, count in enumerate(rows):
            for k in range(count):
                x, y, z = (j-1)*1.79, 3.091+k*1.52, -7.04+3.25*bay
                col = cargo[(3*bay+5*j+k*2+bay*j+1)%len(cargo)]
                m.box((x,y,z),(1.727,1.464,3.16),col)
                if j==1 and k==0:
                    continue
                for s in (-1,1):
                    if j != 1+s:
                        continue
                    # Folded metal ribs. Avoid closed box geometry on each one.
                    for l in range(8):
                        u = z+(l-3.5)*.364
                        a, b = x+s*.864, x+s*.906
                        m.face([(a,y-.648,u-.086),(a,y+.648,u-.086),
                                (b,y+.648,u),(b,y-.648,u)],(x,y,z),col)
                        m.face([(b,y-.648,u),(b,y+.648,u),
                                (a,y+.648,u+.086),(a,y-.648,u+.086)],(x,y,z),col)
                    m.box((x+.877*s,y+.635,z),(.064,.092,3.143), col)
                    m.box((x+.889*s,y-.478,z+1.20),(.047,.188,.347),IVORY)
                if bay==0:
                    for d in (-.43,.43):
                        m.box((x+d,y,z-1.596),(.055,1.3,.059),IVORY)
    m.box((0,3.792,8.711),(4.85,2.935,3.46),IVORY,bevel=.17)
    for s in (-1,1):
        for j in range(3):
            for k in range(2):
                m.box((s*2.43,3.38+k*1.355,7.744+j*.936),(.06,.477,.508),GLASS)
        m.cyl((s*.96,2.859,-10.034),.174,.655,INK,7)
        m.cyl((s*.96,3.145,-10.034),.238,.111,BRASS,7)
        for k in range(4):
            m.box((s*3.175,1.056+k*.166,-.105),(.027,.078,.357),IVORY)
    cabin(m,5.23,8.376,5.723,1.57,3.27,4,STEEL)
    pods(m,2.571,4.107,8.887)
    m.box((0,5.311,10.984),(1.691,5.72,1.295),RED,bevel=.118)
    m.box((0,7.640,10.984),(1.756,.433,1.348),IVORY)
    m.box((0,8.152,10.984),(1.754,.609,1.347),INK,bevel=.078)
    signal(m,6.947,7.57,3.55,1.374)
    # Foredeck derrick, wire stays and lifting hook.
    m.cyl((0,4.526,-9.514),.277,4.223,BRASS,8,.22)
    m.cyl((0,6.72,-9.514),.521,.4,BRASS,8)
    m.cyl((0,7.38,-9.514),.159,1.59,IVORY,6)
    m.ball((0,8.193,-9.514),.144,BEACON,7,4)
    for s in (-1,1):
        m.beam((s*.194,6.7,-9.514),(s*.107,6.353,-3.04),.107,BRASS,6)
        m.beam((0,8.111,-9.514),(s*.107,6.353,-3.04),.038,LINE,5)
        m.beam((s*1.629,2.632,-9.824),(0,6.538,-9.514),.028,LINE,5)
    m.beam((0,6.354,-3.04),(0,5.923,-3.04),.044,LINE,5)
    m.ball((0,5.887,-3.04),.145,INK,7,4)


def liner(m):
    rail = hull(m,22,6,1.917,IVORY,TEAL,"f4b848")
    guard(m,rail,.579,0,5)
    guard(m,rail,.579,7,11)
    for i in range(11):
        x,y,z = rail[4 if i<3 else 6]
        for s in (-1,1):
            # Inset portholes follow the flare at the waterline.
            m.cyl((s*2.894,1.101,-5+i*1.107),.174,.135,INK,8,rot=(0,0,90))
    # A stepped, chamfered promenade deck and a wraparound observation lounge.
    for i in range(2):
        y,z = 1.916+i*1.51, .946-.412*i
        w, length = 5.25-.652*i, 15.91-2.194*i
        m.box((0,y+.754,z),(w,1.509,length),PAPER,bevel=.267)
        m.box((0,y+.83,z),(w+.095,.873,length+.075),INK,bevel=.274)
        for s in (-1,1):
            for j in range(11-i):
                m.box((s*(w*.5+.048),y+.84,z+(j-(10-i)*.5)*1.275),
                      (.025,.546,1.153),GLASS if j%3 else GLASS2)
            for j in range(4):
                m.box(((j-1.5)*.928,y+.866,z+s*(length*.5+.031)),(.818,.571,.049),GLASS)
        m.box((0,y+1.46,z),(w+.477,.192,length+.358),TEAL if i==0 else IVORY,bevel=.062)
    for z in (3.417,6.214):
        pods(m,2.494,4.18,z)
    cabin(m,4.937,-3.734,4.245,1.39,3.48,4,IVORY,BRASS)
    signal(m,6.478,-3.225,2.785,1.279)
    # Back-raked twin funnel pair and radar domes.
    for z in (.825,3.263):
        for dy,h,paint in ((.84,2.16,"e75737"),(1.807,.264,IVORY),(2.183,.517,INK)):
            m.box((0,4.919+dy,z+dy*.31),(1.756,h,1.475),paint,(17,0,0),bevel=.123)
        for s in (-1,1):
            m.box((s*.885,6.036,z+.346),(.075,.466,.466),IVORY,(45,0,0))
    for x in (-1.344,1.344):
        m.cyl((x,5.423,-1.212),.149,1.115,STEEL,7)
        m.ball((x,6.018,-1.212),.363,IVORY,9,5)
    for i in range(3):
        m.cyl((0,2.293,9.255+i*.369),.362,.338,TEAL,7)


if __name__ == "__main__":
    for name, build, width, length in (("fishing",trawler,4,10),
                                        ("cargo",freighter,6.4,26),
                                        ("ferry",liner,6,22)):
        boat = mesh.Model()
        build(boat)
        assert all(abs(v[0])<=width*.5 and abs(v[2])<=length*.5 for v in boat.verts)
        print(name,boat.save(name),"triangles")

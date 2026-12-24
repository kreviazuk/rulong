"""Run from the project root. River frontage uses the town's +Z doors and glass."""
from pathlib import Path
import sys

sys.path.insert(0, "art")
import mesh
from houses import (House, PaintedType, CREAM, GOLD, INK, LEAF, MILK, MINT, NAVY,
                    OAK, PINE, PLUM, RED, ROSE, SEA, SKY, SUN, TEAL, TERRA, WOOD)


def pub(h):
    h.shell(4.02, 'FFCC99', WOOD, WOOD, side_trim=CREAM)
    h.roof(4.02, 1.65, TERRA, 1.15, ribs=10)
    h.chimney(-2.1, 6.04, 'BB6352')
    h.door('934337', CREAM, solid=True)
    h.b(0, 2.91, 2.01, 6.56, .17, .18, WOOD)
    for s in (-1, 1):
        x = s*1.99
        h.bay(x, 1.5, 1.77, 1.74, WOOD, arch=.47)
        h.awning(x, 2.46, 2.13, '9F3E39', alt='F48758')
        h.lantern(.94*s, 1.91)
        h.b(s*.94, 2, 2.026, .14, 3.97, .12, WOOD)
        h.b(x, .97, 2.13, 1.69, .085, .28, OAK)
        for j, color in enumerate((PINE, 'A83E31', LEAF, OAK)):
            u = x + (j-1.5)*.31
            h.rect(u, 1.17, 2.119, .18, .325, color, .04)
            h.rect(u, 1.38, 2.12, .077, .18, color)
            h.rect(u, 1.17, 2.129, .18, .128, CREAM)
        h.planter(x, .44, 1.82, bloom=RED, material=WOOD)
        h.rod((1.87*s, 2.95, 2.04), (3.06*s, 3.82, 2.04), .072, WOOD)
    h.sign('PUB', 3.39, 2.14, 3.16, 1.01, '742C39', GOLD)
    # Foaming tankard on the roof medallion.
    h.dot(0, 4.57, 2.06, .827, WOOD, .19, 20)
    h.oval(0, 4.57, 2.168, .76, .76, GOLD, 20)
    h.oval(0, 4.57, 2.181, .69, .69, '742C39', 20)
    h.oval(.275, 4.56, 2.19, .258, .281, MILK)
    h.oval(.275, 4.56, 2.201, .169, .18, '742C39')
    h.rect(-.09, 4.51, 2.21, .691, .834, MILK, .082)
    h.rect(-.09, 4.51, 2.22, .56, .65, GOLD, .04)
    for i in (-1, 0, 1):
        h.rect(-.09+i*.168, 4.47, 2.226, .063, .442, SUN, .03)
        h.oval(-.09+i*.213, 4.88-.06*abs(i), 2.23, .193, .169, MILK)


def arcade(h):
    berry = '9C3858'
    h.shell(3.9, 'FFCEB0', berry, NAVY, side_trim=CREAM)
    h.flat(3.9, ROSE, NAVY, SUN)
    h.door('C64253')
    h.b(0, 2.66, 2.29, 6.56, .26, .825, NAVY)
    h.b(0, 2.79, 2.29, 6.65, .118, .887, ROSE)
    h.sign('ARCADE', 3.35, 2.102, 4.07, .957, NAVY, ROSE, SUN)
    for s in (-1, 1):
        h.bay(2*s, 1.51, 1.954, 1.78, berry, split=0)
        for i in range(3):
            h.rect(s*(2.28+.299*i), 3.369, 2.005, .188, .44, (ROSE, GOLD, TEAL)[i], .058)
        for j in range(9):
            h.oval(s*(.195+.35*j), 2.66, 2.715, .065, .065, 'A2E0DB', 8)
        for side in (-1, 1):
            x = 2*s+.395*side
            hue = TEAL if side*s > 0 else 'DE4953'
            h.rect(x, 1.226, 2.119, .702, 1.157, hue, .069)
            h.rect(x, 1.431, 2.136, .568, .49, INK, .06)
            h.rect(x, 1.431, 2.148, .469, .385, '468FA9', .039)
            h.b(x, 1.114, 2.182, .684, .104, .22, NAVY)
            h.b(x-.16, 1.22, 2.21, .031, .144, .031, INK)
            h.m.ball((x-.16, 1.29, 2.21), .058, ROSE, 6, 4)
            h.b(x+.16, 1.185, 2.21, .12, .058, .094, GOLD)
    # Oversized joystick, set back from the edge of the marquee.
    h.m.box((0, 4.32, 1.543), (2.275, .421, 1.217), NAVY, bevel=.078)
    h.b(0, 4.38, 2.16, 2.174, .086, .033, MINT)
    h.rod((-.31, 4.49, 1.525), (-.68, 5.31, 1.525), .131, MILK, 9)
    h.m.ball((-.68, 5.31, 1.525), .44, RED, 12, 7)
    h.oval(-.8, 5.441, 1.95, .096, .069, CREAM, 9, 24)
    for i, color in enumerate((GOLD, MINT)):
        h.post(.236+i*.537, 4.601, 1.53, .223, .171, color)


def pool(h):
    h.shell(3.829, 'FCE3B8', PINE, PINE, side_trim=MILK)
    h.gable(0, 3.829, 2.218, -2.368, 3.51, 1.949, TEAL, SEA)
    h.b(0, 3.84, 2.11, 6.693, .157, .279, PINE)
    h.door(TEAL, CREAM)
    h.sign('POOL', 3.333, 2.096, 3.42, .813, PINE, GOLD)
    for s in (-1, 1):
        x = s*2.017
        h.bay(x, 1.49, 1.895, 1.76, PINE, split=0, arch=.39)
        h.awning(x, 2.46, 2.213, TEAL)
        h.lantern(.94*s, 2)
        h.topiary(s*2.73, pot=OAK)
        h.b(x, .958, 2.102, 1.657, .196, .131, WOOD)
        h.b(x, 1.087, 2.109, 1.649, .092, .125, TEAL)
        for i, color in enumerate((RED, GOLD, NAVY, MILK)):
            h.oval(x+s*(i*.271-.528), 1.247, 2.132, .115, .115, color)
        h.rod((-s*1.61, 4.03, 2.265), (s*1.61, 4.686, 2.265), .036, CREAM)
        h.rod((-s*1.61, 4.03, 2.265), (-s*.905, 4.174, 2.265), .062, OAK)
    h.dot(0, 4.513, 2.38, .724, GOLD, .132, 20)
    h.oval(0, 4.513, 2.462, .667, .667, INK, 20)
    h.oval(-.05, 4.563, 2.474, .402, .402, MILK, 18)
    mesh.Model.text(PaintedType(h.m), '8', (-.05, 4.563, 2.485), .498, INK)


def mart(h):
    h.shell(3.893, 'FFECBC', TEAL, MILK)
    h.roof(3.893, 1.257, PLUM, .531, ribs=12)
    h.door(TEAL)
    h.b(0, 3.358, 2.004, 6.548, .781, .128, TEAL)
    h.b(0, 3.354, 2.074, 6.612, .184, .055, SUN)
    h.awning(0, 2.492, 6.49, 'ED6841', n=17, rise=.431)
    h.sign('MINI MART', 3.418, 2.177, 4.489, .853, PINE, MILK)
    for s in (-1, 1):
        x = s*2.027
        h.bay(x, 1.517, 1.846, 1.826, TEAL, split=0)
        h.lantern(.979*s, 2.03)
        for row in range(2):
            y = .89+row*.482
            h.b(x, y, 2.138, 1.61, .077, .168, WOOD)
            for i, color in enumerate((RED, GOLD, TEAL, SKY, ROSE)):
                u = x+s*(i-2)*.288
                h.rect(u, y+.212, 2.132, .239, .352, color, .035)
                h.rect(u, y+.245, 2.141, .197, .086, MILK)
        h.planter(x, .446, 1.746, bloom=GOLD, material=TEAL)
    # A folded rice ball in front of a round saffron sun.
    h.dot(0, 4.369, 2.106, .692, 'E55A3F', .163, 18)
    h.oval(0, 4.369, 2.207, .62, .62, GOLD, 18)
    h.face((0, 4.369, 2.229), [(-.445,-.31),(.445,-.31),(.48,-.189),
                              (.111,.411),(0,.449),(-.111,.411),(-.48,-.189)], MILK)
    h.rect(0, 4.211, 2.245, .35, .334, PINE, .031)


if __name__ == '__main__':
    mesh.out = Path('assets/coast/mesh')
    for build in (pub, arcade, pool, mart):
        house = House()
        build(house)
        name = 'river_' + build.__name__
        print(name, house.m.save(name))

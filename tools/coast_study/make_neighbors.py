"""The town cast, re-rigged for the coast. Run python3 -B tools/coast_study/make_neighbors.py."""
from math import cos, sin, tau

from make_mini_actors import MiniRig
import people
from mini_detail import depth, EYELINE


def features(m, index):
    # Fit the original spectacles around the larger, moving café-film eyes.
    if index in people.SPECS:
        rim = people.SPECS[index]
        for side in (-1, 1):
            frame = []
            for j in range(25):
                a = tau*j/24
                pair = []
                for radius in (.077, .088):
                    x = side*.116 + radius*cos(a)
                    y = EYELINE + radius*.92*sin(a)
                    pair.append((x, y, depth(x, y)+.025))
                frame.append(pair)
            people.ribbon(m, frame, rim)
            m.beam((side*.20, EYELINE, depth(.20, EYELINE)+.025),
                   (side*.31, 1.297, .024), .006, rim, 6)
            m.beam((side*.036, EYELINE+.008, .303), (0, EYELINE+.016, .306), .006, rim, 6)
    if index in (2, 8, 12, 15, 17):
        hair = people.CAST[index][1]
        for side in (-1, 1):
            m.ball((side*.043, 1.205, .264), (.053, .019, .021), hair, 14, 7,
                   rot=(0, side*11, -side*13))
        if index in (12, 17):
            m.ball((0, 1.102, .18), (.115, .054, .054), hair, 14, 7)


if __name__ == '__main__':
    # Leave Mia at her terrace. Ruby is only present with her family.
    for i in range(2, len(people.CAST)):
        if i == 16:
            continue
        rig = MiniRig(f'neighbor_{i}', i)
        rig.draw('Head', features, i)
        rig.write()

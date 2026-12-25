"""Store plan in metres. The fixtures and the instanced product display share these bays."""
import json
from math import pi
from pathlib import Path
from random import Random

ROOT = Path(__file__).resolve().parents[1]
DEPARTMENTS = json.loads((ROOT / 'data/donki.json').read_text(encoding='utf-8'))
LEVELS = (.30, .94, 1.58)
# Index in each department, from the floor to the top. Feature a rotated selection below.
SLOTS = ((5, 2, 7, 0), (4, 5, 6, 7), (0, 1, 2, 3))
BAYS = (-2.64, -.88, .88, 2.64)
RACKS = [(x, z) for z in (4., .2, -3.6, -7.4) for x in (-5.6, 5.6)]
# Low stepped island in front of the sweets counter. One product per compartment.
ISLAND = (('dk_matcha', 'dk_senbei', 'dk_castella'),
          ('dk_melon', 'dk_peach', 'dk_yuzu'),
          ('dk_ramune', 'dk_sencha', 'dk_latte'))
PODIUM = ((8.34,.42),(7.74,.74),(7.14,1.06))
END_LEVELS = (.305,.902,1.499)


def place_stock(bounds):
    """One batch per SKU. Position is the bottom centre. Last two fields are scale and yaw."""
    random = Random(481)
    layout = {key: [] for key in bounds}

    def put(key,x,y,z,size,angle):
        layout[key].append([round(v,5) for v in (x,y,z,size,angle)])

    for index, (x,z) in enumerate(RACKS):
        items = DEPARTMENTS[index]['items']
        for row, slots in enumerate(SLOTS):
            for u, slot in zip(BAYS, slots):
                key = items[slot]['id']
                w,h,d = bounds[key]
                # Leave room for the edge strip and a few degrees of rotation.
                count = min(5, max(3, int(1.56/(w*.86+.033))))
                step = 1.55/count
                scale = min(.86,(step-.019)/(w+.061*d),.49/h,.54/(d+.061*w))
                for face in (-1,1):
                    for k in range(count):
                        px = x+u+(k-(count-1)/2)*step
                        pz = z+face*(.648-(d+.061*w)*scale/2-random.uniform(.0,.04))
                        angle = (0 if face>0 else pi)+random.uniform(-.06,.06)
                        py = LEVELS[row]+.002
                        put(key,px,py,pz,scale,angle)
                        # Only trays/closed boxes with flat bases can be stacked.
                        if key in ('dk_bento','dk_katsu','dk_curry','dk_yakisoba') and 2*h*scale < .49 and (row==0 or k%2):
                            put(key,px,py+h*scale,pz,scale,angle)
        # Centre-facing shelf ends. None protrude into the three-metre main path.
        side = -1 if x<0 else 1
        for level, py in enumerate(END_LEVELS):
            key = items[(index+level*3)%8]['id']
            w,h,d = bounds[key]
            scale = min(.74,.325/d,.45/h)
            count = min(4, int(1.20/(scale*w+.018)))
            for k in range(count):
                put(key,1.736*side,py,z+(k-(count-1)/2)*1.20/count,scale,-side*pi/2)

    for products,(pz,py) in zip(ISLAND,PODIUM):
        for col,key in enumerate(products):
            w,h,d = bounds[key]
            scale = min(.94,.52/d)
            count = min(6,int(1.56/(w*scale+.023)))
            for k in range(count):
                px = 6.2+(col-1)*1.67+(k-(count-1)/2)*1.56/count
                put(key,px,py,pz,scale,random.uniform(-.055,.055))
    return layout

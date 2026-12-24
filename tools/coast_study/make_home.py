"""Build the family home's individual, replaceable layers (metres, Y up)."""
import sys
from pathlib import Path
from random import Random
from math import pi, cos, sin
ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'art'))
import mesh
OUT=ROOT/'assets'/'coast'/'home'

def house():
    r=Random(1810)
    oak,trim,iron='AB714B','FFF1D5','344946'
    room=mesh.Model()
    box=room.box
    box((0,-.115,2),(12.2,.205,15),'79513D')
    # Staggered wide oak boards, with fine chamfers to catch the light.
    for row in range(56):
        z=-3.69+.225*row
        x=-6.
        while x<5.999:
            end=min(6.,x+(r.uniform(.55,2.42) if x==-6. else r.uniform(1.94,3.2)))
            if end-x<.04:break
            box(((x+end)/2,-.014,z),(end-x-.002,.028,.2235),r.choice(['DCAD7D','DAA574','E0AE7A','D3A271','DEAA7A','D79E6E']),bevel=.002)
            x=end
    for s in [-1,1]:
        # Continuous high walls keep even a low tilted camera within the room.
        box((s*4.16,3,-3.91),(3.82,6,.21),'E5D6B9' if s<0 else 'F5D5BB')
        box((s*6.09,3,2),(.18,6,11.8),'D9D2B8' if s<0 else 'F4DCC3')
        box((s*5.963,.072,2),(.06,.144,11.65),trim,bevel=.012)
        box((s*4.16,.072,-3.759),(3.81,.144,.077),trim,bevel=.01)
        box((s*4.16,3.08,-3.743),(3.82,.082,.128),trim,bevel=.012)
        box((s*4.16,3.18,-3.72),(3.82,.122,.17),'D1B38C',bevel=.014)
        box((s*5.941,3.08,2),(.128,.082,11.65),trim,bevel=.012)
        box((s*5.923,3.18,2),(.166,.122,11.65),'D1B38C',bevel=.014)
    # A permeable oak screen between the bedroom and the lounge.
    for i in range(14):
        box((2.39,1.515,-3.695+.188*i),(.103,3.03,.067),'B97F54' if i%2 else 'BF8C60',bevel=.009)
    for y in [.04,3.044]:
        box((2.39,y,-2.46),(.16,.08,2.628),oak,bevel=.008)
    box((0,4.578,-3.91),(4.5,3.05,.21),'F4E9D6')
    box((0,.108,-3.91),(4.52,.215,.24),trim)
    box((0,.225,-3.785),(4.72,.072,.355),oak,bevel=.014)
    for j in [-2,-1,1,2]:
        box((j*1.113,1.64,-3.87),(.046 if abs(j)==1 else .093,2.84,.105),iron,bevel=.005)
    for h in [.27,2.665,3.011]:
        box((0,h,-3.87),(4.51,.053,.115),iron,bevel=.006)
    box((0,3.11,-3.66),(5.12,.114,.202),trim,bevel=.021)
    # Folded linen curtains, gathered with a brass tie.
    for s in [-1,1]:
        for j in range(17):
            sections=[]
            for i in range(26):
                t=i/25
                h=.043+2.998*t
                slack=.17+.83*min(1,abs(t-.375)*1.83)**.7
                x=s*(2.345-j*.037*slack-.033*sin(4*t))
                z=-3.535+.047*cos(j*1.45+.74*t)*(.5+slack)
                sections.append((x,h,z))
            if j:
                for k in range(1,len(sections)):
                    points=[prev[k-1],sections[k-1],sections[k],prev[k]]
                    room.poly(points if s<0 else points[::-1],('BF8D47' if k==10 else ('DBC29F' if j%4==2 else 'F3E3CB')))
            prev=sections
    # Twin framed coastal prints hang above the dining bench.
    for j in range(2):
        z=-.31+j*1.025
        box((-5.958,1.897,z),(.062,1.203,.892),'8E6240',bevel=.009)
        box((-5.921,1.897,z),(.018,1.125,.817),'FFF1D5')
        box((-5.906,1.898,z),(.012,.931,.646),['DEEADB','FFDCB8'][j])
        room.cyl((-5.892,2.1,z+.071),.125,.013,['E17C50','F9A148'][j],24,rot=(0,0,-90))
        for k,color in enumerate(['84B8AE','438A87','1E5459']):
            for i in range(18):
                def pt(u,bottom):
                    h=1.434 if bottom else 1.919-k*.119+.068*sin(u*.28+k*2.11+j)
                    return (-5.887+k*.008,h,z-.32+u*.64/18.)
                room.quad(pt(i,1),pt(i,0),pt(i+1,0),pt(i+1,1),color)
    room.save('interior')
    bay=mesh.Model()
    for i in range(11):
        bay.box((0,.01,-4.-i*.137),(12.5,.08,.13),'A57A58')
    for i in range(-14,15):
        bay.box((i*.46,.48,-5.35),(.023,.918,.023),'405251')
    bay.box((0,.951,-5.35),(13.7,.075,.07),oak,bevel=.014)
    bay.save('balcony')

if __name__=='__main__':
    mesh.out=OUT
    OUT.mkdir(exist_ok=True,parents=True)
    house()
    if '--shell' not in sys.argv:
        import home_kitchen,home_lounge,home_bedroom
        from make_actors import Rig,wardrobe
        actor=Rig('alex',at_home=True)
        actor.build(wardrobe.father)
        actor.write(OUT/'alex_home.glb')
        for area in (home_kitchen,home_lounge,home_bedroom):
            area.build(OUT)

"""Generate the waterfront's flat, single-draw distant buildings, in metres.

Run python3 -B tools/coast_study/distant.py. The two source modules only supply
dimensions, materials and selected contour functions. Their GLBs are untouched.
"""
from pathlib import Path
import sys
from math import sin,cos,pi,hypot,isfinite
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'cafe_study'))
import blocks as b
import shop as cafe
import mesh
mesh.out=HERE.parents[1]/'assets'/'coast'/'mesh'

# +Z faces the street. All openings and narrow strips are one quad.
def panel(x,y,z,w,h,c):
    b.facade(False,z,x,y,w,h,c,False)


def box(x,y,z,w,h,d,c):
    m.box((x,y,z),(w,h,d),c)


def roof(x,y,z,w,d,c):
    a,e=x-w/2,x+w/2
    g,h=z-d/2,z+d/2
    m.quad((a,y,g),(a,y,h),(e,y,h),(e,y,g),c)


def strokes(x,y,z,line,width,c):
    for (a,d),(e,f) in zip(line,line[1:]):
        length=hypot(e-a,f-d)
        u,v=(e-a)/length*width/2,(f-d)/length*width/2
        m.quad((x+a-u+v,y+d-v-u,z),(x+e+u+v,y+f+v-u,z),
               (x+e+u-v,y+f+v+u,z),(x+a-u-v,y+d-v+u,z),c)


def grid(x,z,hx,hz,y,levels,step,nx,nz,ratio,chance,trim,balcony=None,omit=None):
    # All three cold glass swatches enter the exact same interior shader.
    # One cold facade per side supports the warm panels, mullions and fascias.
    # Draw glass choices in the same order as blocks.panes, including hidden walls.
    for j in range(levels):
        for side in b.sides:
            for axis,radius,dist,cols in [(False,hx,hz,nx),(True,hz,hx,nz)]:
                colors=[b.glass(chance) for i in range(cols)]
                if omit and omit(side,axis,j):continue
                center,depth=(z,x) if axis else (x,z)
                width=radius*2/cols
                level=y+step*j
                def face(u,v,w,h,c,extra=0.):
                    b.facade(axis,depth+side*(dist+extra),center+u,v,w,h,c,side<0)
                if not j or (omit and omit(side,axis,j-1)):
                    top=y+levels*step
                    face(0,(level+top)/2.,radius*2,top-level,b.cold[0])
                    for i in range(1,cols):
                        face(-radius+i*width,(level+top)/2.,max(.064,width*(1-ratio)),top-level,trim,.064)
                for i,c in enumerate(colors):
                    if c in b.warm:
                        face((i+.5)*width-radius,level+.516*step,width*ratio,step*.821,c,.037)
                if balcony and (balcony[2] or not axis):
                    lip,rail,_,extra=balcony
                    face(0,level+.162,2*radius+extra,.342,lip,.108)
                    face(0,level+.724,2*radius+extra*.73,.789,rail,.127)
                else:
                    face(0,level+.245,radius*2,.485,trim,.094)


def lobby(hx,hz,h):
    grid(0,0,hx-.165,hz-.165,0,1,h,10,7,.915,.36,b.cream)
    box(0,h,0,hx*2,.36,hz*2,b.cream)


def utility(x,y,z,w,d,h):
    box(x,y+h/2,z,w,h,d,'A1A69D')
    roof(x,y+h+.113,z,w+.38,d+.39,'E3E5D6')


def tower_a():
    lobby(11,9,4.272)
    grid(0,0,10.45,8.54,4.3,16,3.23,9,7,.963,.185,b.silver,('F4EAE0','4E7D86',True,.39))
    for s in b.sides:
        for z in (-5.602,.098):
            b.facade(True,10.89*s,z,30.105,1.31,51.79,'F2E5D4',s<0)
        panel(s*3.891,30.105,8.74,.33,51.79,'E9DFCC')
    b.band(b.streamline(11,9,-8.91,2.506,2),56.27,1.043,'F2E6CF',True)
    utility(-.33,56.697,-1.81,8.16,7.39,3.192)
    utility(6.442,56.683,-1.01,3.63,6.11,1.421)


def tower_b():
    lobby(9.5,8.5,4.311)
    grid(-1.574,.846,7.344,7.109,4.318,22,3.205,10,10,.969,.115,'203844')
    grid(6.153,-1.165,3.129,7.106,4.307,19,3.228,4,8,.954,.192,'2F454C')
    for s in b.sides:
        for x in (-8.93,-4.448,1.431,5.76):
            b.facade(False,.846+s*7.28,x,39.577,.241,70.512,b.silver,s<0)
        for z in (-6.,-1.26,3.299,7.972):
            b.facade(True,-1.574+s*7.5,z,39.577,.223,70.512,b.silver,s<0)
    box(6.109,65.772,-1.158,6.76,.316,14.634,b.cream)
    box(-1.574,74.924,.846,15.015,.367,14.462,b.cream)
    box(-1.574,76.247,.846,14.403,2.468,13.51,'345363')
    box(-1.574,76.991,.846,14.577,.135,13.758,b.aqua)
    utility(-1.63,77.41,.518,9.16,8.287,.463)


def tower_c():
    lobby(14,9,4.266)
    for i,(x,z,w,d,levels) in enumerate([(-8.562,-1.153,4.55,6.90,10),
                                          (0,.806,4.37,6.92,13),
                                          (8.514,-1.386,4.29,6.98,11)]):
        h=levels*3.149
        def omit(s,side,j):
            return side and ((i==0 and s>0) or (i==2 and s<0))
        grid(x,z,w,d,4.28,levels,3.149,5,6,.861,.29,'BE9C87' if i!=1 else 'EAD1BC',
             (b.rose if i!=1 else b.cream,'577D81',False,.31),omit)
        if i!=1:
            # The staggered rear exposes the edge of the otherwise shared wall.
            b.facade(True,x+(-w if i==2 else w),z,4.28+h/2,d*2,h,'BE9C87',i==2)
        for s in b.sides:
            for u in (-w,w):
                b.facade(False,z+s*(d+.19),x+u,4.28+h*.5,.431,h,'F2D3B7',s<0)
        box(x,4.296+h,z,w*2+.602,.45,d*2+2.25,b.milk)
        utility(x-.25,4.511+h,z-.993,w*1.2,d*1.2,2.413)


def hotel():
    # Three-segment streamline corners retain the Miami-style stepped profile.
    b.band(b.streamline(8.91,5.775,-5.93,1.73,3),6.668,13.336,b.blush,True)
    for j,(y,h) in enumerate([(0.35,3.485),(4.09,2.82),(7.22,2.82),(10.35,2.82)]):
        mid=y+h/2
        for s in b.sides:
            arc=[(s*(7.18+1.785*sin(k*pi/6)),4.045+1.785*cos(k*pi/6)) for k in range(4)]
            b.band(arc,mid,h-.18,b.glass(.13),reverse=s<0)
            for k in range(3):
                x=s*(2.978+1.654*k)
                panel(x,mid,5.86,1.382,h-.217,b.glass(.39))
                panel(x,mid,5.934,.055,h-.158,b.milk)
            for k in range(5):
                b.facade(True,s*8.987,3.059-k*1.94,mid,1.557,h-.44,b.glass(),s<0)
            for k in range(4):
                b.facade(False,-5.969,s*(1.14+k*2.163),mid,1.657,h-.49,b.glass(),True)
        if j:
            contour=b.streamline(9.354,6.63,3.493,2.19,2)[:-1]
            b.band(contour,y+.227,.455,b.rose)
            b.band(contour,y+1,.082,b.brass)
    for i,t in enumerate((3.933,7.068,10.198,13.338)):
        b.band(b.streamline(9.45,6.80,-6.048,2.284,3),t,.229,b.cream,True)
        b.band(b.streamline(9.466,6.816,-6.064,2.30,3),t-.021,.062,b.aqua if i in (0,3) else b.pink)
    b.band(b.streamline(9.12,5.979,-6.055,1.936,2),13.81,.86,b.rose,True)
    b.band(b.streamline(9.166,6.025,-6.062,1.982,2),14.184,.078,b.pink)
    for s in b.sides:
        box(1.736*s,7.64,5.875,.664,15.28,1.918,b.rose)
        box(1.199*s,8.089,6.045,.511,16.178,1.946,b.cream)
        for dx in (1.064,1.242,1.419):
            panel(dx*s,10.166,7.075,.048,11.746,b.aqua)
        panel(1.724*s,9.751,6.907,.144,10.465,b.cream)
    box(0,8.592,5.998,1.996,17.184,2.487,b.rose)
    panel(0,10.213,7.459,1.318,10.589,b.ink)
    for s in b.sides:panel(.639*s,10.199,7.494,.06,10.613,b.honey)
    glyphs=[
        [[(-.36,-.54),(-.36,.54)],[(.36,-.54),(.36,.54)],[(-.36,0),(.36,0)]],
        [[(-.22,-.54),(-.38,-.38),(-.38,.38),(-.22,.54),(.22,.54),(.38,.38),(.38,-.38),(.22,-.54),(-.22,-.54)]],
        [[(-.414,.534),(.414,.534)],[(0,.534),(0,-.54)]],
        [[(.35,.534),(-.345,.534),(-.345,-.534),(.35,-.534)],[(-.34,0),(.253,0)]],
        [[(-.33,.54),(-.33,-.534),(.335,-.534)]]]
    for i,letter in enumerate(glyphs):
        for stroke in letter:
            strokes(0,13.601-i*1.683,7.643,stroke,.137,b.pink)
    for i in range(4):panel(0,16.213+i*.228,7.36,2.07,.071,b.pink)
    box(0,17.373,6.12,1.137,.712,1.994,b.cream)
    box(0,17.662,6.12,.616,.576,1.46,b.rose)
    for i in range(4):
        panel((i-1.5)*.867,1.715,7.348,.81,2.991,b.glass(.69))
    for s in b.sides:
        panel(s*2.082,1.832,7.845,.235,3.44,b.cream)
        panel(s*1.861,2.787,7.563,.255,.255,b.honey)
    for y,w,z,h,col in [(3.631,2.51,8.32,.261,b.rose),(3.666,2.523,8.36,.082,b.honey),
                        (.084,2.52,8.401,.168,b.cream)]:
        b.band(b.streamline(w,z,5.808,.56,2),y,h,col,True)
    box(0,14.568,-.241,4.26,1.52,4.632,b.rose)


def shop():
    # The shop uses role 4. Recess the display glass and lamps in the shader's
    # lit volume (z=1.13..1.8) and keep the ivory sign past z=2.08.
    box(0,1.98,-.32,6.46,3.96,3.74,cafe.chalk)
    box(0,3.872,-.125,6.99,.195,4.87,cafe.dark)
    panel(0,1.44,1.88,1.475,2.74,cafe.nut)
    panel(0,1.614,1.965,.954,1.192,'46605B')
    panel(0,.234,1.973,1.13,.207,cafe.gilt)
    panel(0,.305,1.87,6.44,.61,cafe.mortar)
    panel(0,3.28,1.94,6.46,1.36,cafe.chalk)
    for s in b.sides:
        for x in (.795,3.025):
            panel(x*s,1.547,1.966,.177 if x<2 else .31,2.55,cafe.putty)
        panel(s*1.865,1.587,1.647,1.948,1.949,'635246')
        panel(s*1.865,2.061,1.97,1.892,.066,cafe.pine)
        panel(s*1.865,.681,1.97,1.905,.108,cafe.pine)
        panel(s*1.865,.502,2.427,1.643,.222,'A15B3F')
        for j in (-1,1):
            lamp=s*1.86+j*.506
            panel(lamp,1.895+j*.065,1.708,.312,.121,cafe.glow)
            panel(lamp,2.019+j*.065,1.718,.344,.126,'B36536')
        for z in (-1.02,.717):
            b.facade(True,s*3.273,z,1.693,1.406,1.937,cafe.pine,s<0)
            b.facade(True,s*3.308,z,1.706,1.119,1.62,'65828A',s<0)
            b.facade(True,s*3.339,z,1.706,.067,1.64,cafe.sage,s<0)
            b.facade(True,s*3.362,z,2.051,1.088,.078,cafe.sage,s<0)
        x=s*3.235
        m.face([(x,3.73,-2.18),(x,3.73,1.93),(x,5.22,-.125)],(0,3.86,0),cafe.chalk)
        b.facade(True,x,-.125,4.253,.93,.55,cafe.pine,s<0)
        for j in range(5):
            a=-.125+s*2.439*j/5
            d=-.125+s*2.439*(j+1)/5
            top=5.304-1.29*j/5
            low=top-1.29/5
            m.face([(-3.506,low,d),(3.506,low,d),(3.506,top,a),(-3.506,top,a)],
                   (0,3.2,0),cafe.terra[j])
        x=1.199*s
        m.face([(0,5.368,2.33),(x,3.914,2.33),(x,3.914,-.07),(0,5.368,-.07)],(0,4.22,1),'A24C34')
    m.tri((-1.189,3.902,2.303),(1.189,3.902,2.303),(0,5.368,2.303),cafe.chalk)
    box(-2.157,5.209,-.44,.586,1.259,.592,'976149')
    box(-2.157,5.816,-.44,.747,.118,.745,cafe.putty)
    box(-2.157,5.99,-.44,.491,.268,.25,'9F4E35')
    panel(0,3.432,2.118,6.54,.878,cafe.pine)
    for y in (3.064,3.786):panel(0,y,2.14,6.148,.033,cafe.gilt)
    for s in b.sides:panel(s*2.035,3.425,2.143,1.324,.036,cafe.gilt)
    # Front faces only. Keep the source letter shapes and discard their side walls.
    class Enamel:
        def poly(self,points,color):m.poly(points,color)
        def quad(self,*args):pass
    cafe.m=Enamel()
    cafe.letters()
    cafe.m=m
    cafe.oval(0,4.522,2.434,.622,.622,cafe.gilt,n=14)
    cafe.oval(0,4.522,2.482,.548,.548,cafe.pine,n=14)
    cafe.oval(.249,4.485,2.502,.162,.121,cafe.ivory,n=6)
    cafe.oval(.262,4.49,2.522,.104,.064,cafe.pine,n=6)
    m.quad((-.168,4.325,2.541),(.131,4.325,2.541),(.26,4.586,2.541),(-.319,4.586,2.541),cafe.ivory)
    panel(0,4.281,2.55,.641,.063,cafe.gold)
    for i in range(19):
        x=-3.266+6.532*i/19
        d=x+6.532/19
        color='789782' if i%2==0 else 'F7E8C5'
        m.quad((x,2.5,2.78),(d,2.5,2.78),(d,2.952,2.038),(x,2.952,2.038),color)
        panel((x+d)*.5,2.418,2.781,d-x,.164,color)


if __name__=='__main__':
    # Preserve the near geometry's seed and glass draw order, starting at hotel.
    for fn in [hotel,tower_a,tower_b,tower_c,shop]:
        m=b.m=mesh.Model()
        fn()
        assert all(isfinite(n) for v in m.verts for n in v)
        assert all(abs(mesh.length(v[3:6])-1)<1e-5 for v in m.verts)
        assert max(m.indices)<len(m.verts) and len(m.indices)%3==0
        name='far_'+fn.__name__
        print(name, m.save(name),'triangles')

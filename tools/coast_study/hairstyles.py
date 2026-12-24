"""Fitted hairstyles for the four seaside walkers. Coordinates within a head
are in millimetres before scaling. The face points along -Z, the nape along +Z.
Draw into the currently active head part so the rig owns every strand.
"""
from math import pi, sin, cos
import walkers as w

# Height, half-width and depth. Follow the forehead and clear the ears, with
# the extra fullness concentrated above the temples and behind the crown.
SECTIONS = [(-94,66,76),(-72,81,89),(-39,93,104),(0,97,113),
            (35,98,115),(63,95,111),(81,88,103),(105,72,85),
            (120,55,65),(130,38,47),(137,18,23),(139,0,0)]


def sample(table, value):
    for a,b in zip(table,table[1:]):
        if value<=b[0]:
            t=max(0,min(1,(value-a[0])/(b[0]-a[0])))
            return tuple(x+(y-x)*t for x,y in zip(a[1:],b[1:]))
    return table[-1][1:]


def dye(color, gain):
    return ''.join('%02X'%max(0,min(255,round(int(color[j:j+2],16)*gain)))
                   for j in (0,2,4))


def draw(y,scale,col,haircol,style,z=-.041):
    factor=scale*.001
    def point(x,h,d):
        return x*factor, y+h*factor, z+d*factor

    def lock(path,c,steps=7):
        # Parallel transported, flattened sections. Width and depth taper into
        # the root and tip instead of cutting a straight line across the skin.
        w.loft([(point(*p[:3]),p[3]*factor,p[4]*factor) for p in path],c,steps)

    def spot(center,radii,c,n=9,r=5):
        w.ball(point(*center),tuple(t*factor for t in radii),c,n=n,r=r)

    def scalp(a,h,extra=0):
        rx,rz=sample(SECTIONS,h)
        return ((rx+extra)*sin(a), h, 4-(rz+extra)*cos(a))

    pony=style=='pony'
    long_hair=style in ('pony','bun')
    hero=style in ('pony','short')
    dark,base,mid,light=[dye(haircol,k) for k in (.79,1.,1.12,1.25)]
    n=32 if hero else 18
    # A fitted, asymmetrical hairline. Front at 0, ears at +/-90, nape at 180.
    hairline=[(0,62),(23,58),(45,45),(61,29),(70,4),(78,10),
              (90,11),(102,8),(114,-39),(132,-70 if long_hair else -55),
              (157,-81 if long_hair else -70),(180,-79 if long_hair else -66)]
    crown=point(0,139,4)
    ref=point(0,19,0)
    prev=[]
    cuts=[.032,.12,.245,.395,.57,.74,.9,1.] if hero else [.12,.32,.55,.78,1.]
    for r in cuts+[1.06]:
        ring=[]
        for i in range(n):
            angle=2*pi*i/n
            edge=sample(hairline,360*min(i,n-i)/n)[0]+2.1*sin(5*angle)
            h=139-(139-edge)*min(1.,r)
            extra=sin(pi*r)*(1.7*sin(7*angle+3*r)+1.3*sin(4*angle-r))
            if r>1:extra=-18.
            ring.append(point(*scalp(angle,h,extra)))
        for i in range(n):
            if prev:
                c=dark if r>1 or (r>.88 and i%4==2) else base
                w.m.face([prev[i-1],prev[i],ring[i],ring[i-1]],ref,c)
            else:
                w.m.face([crown,ring[i-1],ring[i]],ref,base)
        prev=ring

    # The two passers-by keep their old silhouette. The sun hat on the bun
    # is drawn by walkers.visitor(), while this is the baseball cap itself.
    if style=='cap':
        spot((0,65,2),(105,81,125),'7B3B2D',16,8)
        w.ball(point(0,48,-114),(.104*scale,.010*scale,.091*scale),
               '803426',rot=(8,0,0),n=16,r=5)
        spot((0,146,4),(9,5,9),'6D352C',8,4)
        return
    if style=='bun':
        spot((0,-17,121),(58,52,58),base,12,7)
        spot((1,-13,144),(52,46,37),mid,12,6)
        for side in (-1,1):
            lock([(side*71,34,-62,11,9),(side*87,5,-42,10,8),
                  (side*93,-25,-30,6,5),(side*82,-47,-12,2,2)],mid)
        return

    # Asymmetric fringe, parted just to the right of centre. Each lock starts
    # halfway inside the cap, passes across it and ends in a separate point.
    lock([(31,98,-55,12,8),(16,102,-86,22,13),(-17,87,-103,20,12),
          (-50,66,-91,17,9),(-74,47,-69,10,7),(-85,26,-54,2,2)],mid)
    lock([(28,84,-73,6,5),(11,76,-100,13,10),(-17,63,-108,12,8),
          (-43,52,-99,10,6),(-65,33,-86,6,4),(-76,18,-74,1.4,1.4)],base)
    lock([(33,87,-66,6,4),(45,86,-87,15,9),(62,70,-85,15,9),
          (78,43,-68,11,8),(82,19,-52,3,2)],mid)
    for s in (-1,1):
        lock([(s*73,57,-56,14,7),(s*87,36,-47,15,8),(s*91,13,-32,11,7),
              (s*87,-9,-29,7,5),(s*85,-29,-30,2,2)],base)
    # A fine ridge along the sweep catches the low sun.
    lock([(14,107,-93,1,1),(-7,100,-109,3,2),(-28,87,-111,3,2),
          (-51,70,-98,2,2),(-70,52,-80,1,1)],light,5)

    if style=='short':
        # Swept top, with a few higher, less tightly combed tips.
        for j in range(5):
            depth=-78+j*29
            lock([(31,98,depth*.73,7,8),(12,129-abs(depth)*.16,depth,18,20),
                  (-15,142-abs(depth)*.24,depth,15,20),
                  (-43,130-abs(depth)*.27,depth,15,18),
                  (-71,102-abs(depth)*.28,depth*.88,10,12),
                  (-94,66-abs(depth)*.18,depth*.64,2,2)],
                 [light,mid,base,mid,base][j])
        # Short tapered locks on the back and behind each ear.
        for i in range(-5,6):
            a=pi+i*.225
            last=-72+33*(abs(i)/5)**4+3*sin(7*i)
            path=[(*scalp(a+.11*(1-k/5),h,bias),u,v)
                  for k,(h,bias,u,v) in enumerate([(112,-3,7,5),(85,1,14,7),
                    (47,1,15,7),(5,0,14,6),(last*.66,0,10,5),(last,0,1.2,1.2)])]
            lock(path,[base,mid,base,dark][i%4],6)
        for side in (-1,1):
            lock([(side*67,88,11,9,6),(side*92,64,17,17,8),
                  (side*96,31,26,13,8),(side*94,3,32,7,4),
                  (side*89,-21,38,1.6,1.6)],mid)
        return

    # Pulled-back sections sweep uphill towards the elastic. Loose cheek
    # wisps stay out of the eyes, clear of the ears and above the collar.
    for s in (-1,1):
        for j in range(4):
            lock([(s*(58+j*6),83-18*j,-51,9,6),(s*(82+5*j),86-25*j,-10,10,6),
                  (s*(72+6*j),86-28*j,53,13,6),(s*(49+6*j),81-20*j,91,11,7),
                  (s*18,64-9*j,119,5,4)],(mid,light,mid,base)[j],6)
        lock([(s*77,42,-49,7,6),(s*87,5,-41,7,5),(s*89,-26,-44,6,4),
              (s*84,-54,-39,4,3),(s*88,-67,-29,1,1)],mid,6)

    # Several tapered sections trail a curved central ponytail. Keep a
    # generous gap from the back so a head turn won't slice the shoulder.
    tail=[(0,53,97,29,26),(0,67,144,29,30),(-6,56,176,40,34),
          (-17,10,196,48,39),(-19,-49,202,46,40),(-7,-108,205,41,32),
          (19,-164,211,27,19),(34,-204,207,6,4)]
    lock(tail,base,12)
    for j in range(7):
        a=j*2*pi/7
        path=[]
        for k,(x,h,d,u,v) in enumerate(tail[1:]):
            t=k/6
            phase=a+.65*sin(4*t)
            radius=14*sin(pi*t)**.62+1.6
            path.append((x+cos(phase)*u*.87,h+t**5*(18*sin(a)-6),
                         d+sin(phase)*v*.86,radius,radius*.66))
        lock(path,[mid,light,mid,base,mid,base,dark][j],6)
    # Two folded loops, a central knot and separate narrow ribbon tails.
    for s in (-1,1):
        lock([(s*6,74,179,8,5),(s*26,80,172,19,11),(s*56,90,162,31,18),
              (s*75,96,159,27,14),(s*82,98,157,15,8)],'D8333C',9)
        lock([(s*10,79,189,2,2),(s*38,95,187,8,5),(s*65,105,175,9,6),
              (s*75,103,169,1,1)],'F45D54',6)
        lock([(s*11,69,174,9,4),(s*38,49,179,14,4),(s*56,22,183,15,4),
              (s*69,3,174,12,3)],'B72536',7)
    spot((0,76,191),(19,17,14),'E84448',10,6)

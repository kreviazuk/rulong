"""Small articulated silhouettes for walkers.hand. All lengths follow palm width."""
from math import sin, cos, pi
import walkers as w
from mesh import add, sub, mul, unit, dot, cross, length


def draw(wrist, p, col, width):
    # d is along the metacarpals, thumbward is across them, palm is the
    # direction in which the fingertips curl. Actors look towards -Z.
    d = unit(sub(p, wrist))
    right = 1 if wrist[0] > 0 else -1
    clasp = abs(wrist[0]) > .34
    if clasp:
        # The clasped hands present opposing palms. Keep the two contact
        # surfaces at the supplied grip point, with the palm mass behind it.
        palm = unit(sub(w.Z, mul(d, dot(d, w.Z))))
        palm = mul(palm, -right)
        thumbward = mul(cross(d, palm), right)
    else:
        thumbward = unit(sub(mul(d, dot(d, w.Z)), w.Z))
        palm = mul(cross(thumbward, d), right)
    span = length(sub(p, wrist))/width

    def local(t, x, z):
        pos = add(mul(d, t), add(mul(thumbward, x), mul(palm, z)))
        return add(wrist, mul(pos, width))

    # The thenar pad swells near the thumb. The base of the little finger
    # sits behind the central knuckles. Blend back into the existing wrist.
    depth = -.34 if clasp else 0.
    rows = [
        (-.162, .00, .00, .615, .507),
        (.028, .00, .00, .697, .581),
        (.264, .06, .03, .793, .555),
        (.464, .072, .02, .946, .523),
        (.712, .016, .00, .945, .462),
        (.911, .00, .00, .969, .379),
        (1.046, .00, .00, .849, .292)]
    for j, (f, shift, bulge, radius, thickness) in enumerate(rows):
        center = local(span*f, shift, bulge+depth*max(0., f))
        ring = []
        for k in range(10):
            angle = 2*pi*k/10
            x,z = cos(angle),sin(angle)
            rise = .078*max(x, 0.)*max(z, 0.) if j in (2,3,4) else 0.
            drop = (.20*x*x-.075*x)*max(0., (f-.5)*1.8)
            plane = center if not j else add(center, mul(d, -drop*width))
            surface = add(mul(thumbward, radius*x),mul(palm, thickness*z+rise))
            ring.append(add(plane, mul(surface, width)))
        if j:
            inside = w.tween(prev_center, center, .5)
            for k in range(10):
                a,b,c,e = previous[k-1],previous[k],ring[k],ring[k-1]
                w.m.face([a,b,c], inside, col)
                w.m.face([a,c,e], inside, col)
        if j==0 or j==len(rows)-1:
            inside = add(center, mul(d, width*(.55 if j==0 else -.55)))
            for k in range(10):
                w.m.face([ring[k-1],ring[k],center], inside, col)
        previous,prev_center = ring,center

    # Index, middle, ring and little finger. Slightly converging rays and a
    # progressive ulnar curl keep the fingers together in the resting pose.
    for i, (x,reach,girth,setback) in enumerate([
            (.626,1.64,.229,.053),(.204,1.77,.232,0.),
            (-.228,1.634,.217,.074),(-.626,1.272,.189,.195)]):
        t = span-setback-.153
        z = depth-.056*x*x-(.112 if clasp else 0.)
        finger = []
        if clasp:
            angles = (.10,.20,.44,1.00,1.68,2.12,2.29)
        else:
            angles = (.015,.048,.097,.294,.54,.683,.735)
        for j, (f,r) in enumerate([(0.,1.07),(.16,1.),(.387,.891),(.46,.947),
                                    (.65,.821),(.744,.845),(.914,.729),(1.,.394)]):
            if j:
                angle = angles[j-1]+(.042 if clasp else .056)*i
                segment = reach*(f-last_f)
                t += segment*cos(angle)
                z += segment*sin(angle)
            pos = local(t,x*(1.-.096*f),z)
            finger.append((pos,girth*r*width,girth*r*width*.929))
            last_f = f
        w.loft(finger,col,6)

    # The thumb opposes the fingers across the palm side, instead of sitting
    # in the same plane. Keep its broad base inside the heel of the hand.
    thumb = []
    for f,x,z,r in [(.276,.39,.23,.381),(.45,.662,.339,.357),
                    (.62,.834,.449,.309),(.79,.992,.591,.258),
                    (.924,1.071,.727,.261),(1.042,1.094,.831,.218),
                    (1.094,1.086,.878,.12)]:
        oppose = max(0.,f-.56)*(1. if clasp else .32)
        q = local(span*f+.125*oppose,x-.75*oppose,z+depth*f-.13*oppose)
        thumb.append((q,width*r,width*r*.883))
    w.loft(thumb,col,7)

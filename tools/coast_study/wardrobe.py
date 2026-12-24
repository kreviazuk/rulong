"""Seafront outfits. Geometry is emitted into walkers' active rig part."""
from math import cos, sin, pi, tau, copysign, sqrt
import walkers as w
from mesh import add, mul, sub, mid, unit, cross

def stitch(points,radius,col,sides=5):
    for a,b in zip(points,points[1:]):
        w.m.beam(a,b,radius,col,sides)

def signed(x,power):
    return copysign(abs(x)**power,x)

def shell(rows,n,color,corner=1.,drape=None,caps=True):
    """Horizontal sections with optional pleats and a softly squared profile."""
    last=None
    for j,(y,width,depth,z) in enumerate(rows):
        ring=[]
        for i in range(n):
            a=i*tau/n
            gain,dy=(1.,0.) if drape is None else drape(a,y)
            ring.append((gain*width*signed(cos(a),corner),y+dy,z-gain*depth*signed(sin(a),corner)))
        if j:
            tint=color[j-1] if isinstance(color,list) else color
            for i in range(n):
                w.m.quad(last[i-1],last[i],ring[i],ring[i-1],tint)
        if caps and (not j or j==len(rows)-1):
            c=mid(ring)
            for i in range(n):
                w.m.tri(c,ring[i-1] if j else ring[i],ring[i] if j else ring[i-1],
                        (color[-1 if j else 0] if isinstance(color,list) else color))
        last=ring

def strap(path,width,thickness,col):
    """Soft flat webbing. The x offsets follow the slope of diagonal strips."""
    for j,p in enumerate(path):
        vec=unit(sub(path[min(j+1,len(path)-1)],path[max(j-1,0)]))
        u=unit(sub((1,0,0),mul(vec,vec[0])))
        v=cross(vec,u)
        ring=[add(p,add(mul(u,width*s*.5),mul(v,thickness*t*.5)))
              for s,t in [(1,1),(-1,1),(-1,-1),(1,-1)]]
        if not j:w.m.poly(ring[::-1],col)
        else:
            for k in range(4):
                w.m.quad(last[k-1],last[k],ring[k],ring[k-1],col)
        last=ring
    w.m.poly(last,col)

def shoe(x,z,s,lift,col,trim):
    """Layered rubber outsole, curved leather upper, toe guard and laces."""
    child=s<.75
    n=16
    def local(l,y,d):
        return (x+l*s,(y+lift*(.78+4.3*d))*s,z+d*s)
    for i,(base,width,front,back,tint) in enumerate([
        (.000,.058,-.173,.084,'C09B76' if not child else 'BD7360'),
        (.008,.062,-.181,.089,'CCB495'),(.024,.062,-.181,.089,trim),
        (.029,.062,-.180,.088,'DB9A86' if child else 'B88968'),
        (.036,.061,-.179,.087,trim),(.044,.061,-.176,.084,col),
        (.066,.058,-.168,.081,col),(.084,.053,-.112,.078,col),
        (.101,.051,-.071,.072,col),(.119,.049,-.048,.061,col),
        (.115,.032,-.036,.046,'843738' if child else '5E392A')]):
        ring=[]
        for k in range(n):
            a=tau*k/n
            t=(signed(sin(a),.85)+1)*.5
            d=back+(front-back)*t
            h=base+max(0.,-d-.123)**2*3.3
            if i>=6:h+=(.012 if i==6 else .008)*(1.-t)
            ring.append(local(width*signed(cos(a),.78)*(.892+.137*t),h,d))
        if i:
            for k in range(n):
                w.m.quad(last[k-1],last[k],ring[k],ring[k-1],tint)
        else:w.m.poly(ring[::-1],tint)
        last=ring
    w.m.poly(last,'5B372D')
    # Contrast heel patch, tab, and criss-crossed cotton laces.
    w.m.box(local(0,.086,.075),(.052*s,.043*s,.014*s),trim,(11,0,0),bevel=.004*s)
    w.m.box(local(0,.115,.065),(.019*s,.046*s,.013*s),col,(10,0,0))
    for j in range(3):
        d=-.117+.021*j
        for k in w.both:
            stitch([local(.026*k,.081+j*.009,d),local(-.026*k,.088+j*.009,d+.015)],.0034*s,trim)

def pack():
    # Soft padded back, a canvas shell with a leather bottom and two pockets.
    deep='155B53'
    body='207969'
    piping='124F48'
    tan='AC663B'
    gold='E0AE66'
    for s in w.both:
        strap([(.14*s,1.174,-.103),(.139*s,1.296,-.151),(.128*s,1.412,-.146),
               (.129*s,1.481,-.091),(.132*s,1.501,-.027),(.129*s,1.489,.045),
               (.113*s,1.417,.126)],.051,.023,deep)
        strap([(.141*s,1.188,-.098),(.174*s,1.153,-.04),(.169*s,1.13,.054),
               (.133*s,1.125,.119)],.027,.016,piping)
        stitch([(.141*s,1.205,-.095),(.14*s,1.266,-.124),
                (.134*s,1.325,-.149)],.005,'468D7B')
        w.m.box((.141*s,1.197,-.113),(.045,.035,.016),'4B3931',(17,0,0),bevel=.004)
        w.m.box((.141*s,1.197,-.122),(.031,.013,.008),gold,(17,0,0))
    shell([(1.051,.102,.061,.164),(1.071,.148,.089,.162),
           (1.142,.156,.097,.16),(1.282,.157,.093,.153),
           (1.381,.151,.086,.146),(1.421,.135,.074,.135),
           (1.447,.095,.053,.132),(1.455,.052,.045,.133)],20,
          ['76492E',body,body,'257F70','2A8675','318C7B','389181'],.65)
    shell([(1.047,.102,.058,.167),(1.057,.132,.081,.166),
           (1.074,.152,.092,.163),(1.098,.154,.096,.161)],20,
          ['77432E',tan,'B27745'],.62)
    shell([(1.272,.111,.034,.231),(1.285,.132,.04,.229),
           (1.33,.141,.046,.219),(1.387,.138,.038,.201),
           (1.427,.11,.034,.169),(1.442,.073,.021,.152)],20,
          [piping,'328C7A','389884','409F8C','439783'],.66)
    # Broad curved lower pocket, with a slightly recessed zip.
    shell([(1.103,.09,.027,.244),(1.119,.126,.04,.246),
           (1.166,.132,.046,.245),(1.212,.127,.043,.241),
           (1.224,.122,.043,.24),(1.248,.102,.031,.234),
           (1.258,.064,.023,.227)],20,
          [deep,'237567','277E70',piping,'33917D','33917D'],.68)
    stitch([(-.104,1.217,.269),(-.068,1.216,.283),(0,1.216,.288),
            (.068,1.216,.283),(.104,1.217,.269)],.0028,gold)
    w.m.box((.074,1.201,.288),(.014,.037,.009),tan,(6,0,-11),bevel=.002)
    # Folded side pockets, seam binding, brass fittings.
    for s in w.both:
        w.m.box((.149*s,1.162,.153),(.055,.128,.105),deep,bevel=.02)
        w.m.box((.149*s,1.221,.153),(.055,.013,.108),piping,bevel=.005)
        stitch([(.154*s,1.263,.169),(.154*s,1.357,.162),
                (.141*s,1.41,.152),(.102*s,1.445,.142)],.005,piping)
        strap([(.094*s,1.229,.269),(.094*s,1.273,.261),
               (.094*s,1.302,.266),(.094*s,1.334,.262)],.024,.008,tan)
        w.m.cyl((.094*s,1.319,.269),.004,.003,gold,8,rot=(82,0,0))
        w.m.box((.094*s,1.267,.269),(.034,.031,.009),gold,bevel=.0035)
        w.m.box((.094*s,1.266,.275),(.021,.016,.005),'75442B')
    # Padded grab handle and the original diamond lash tab.
    stitch([(-.055,1.438,.137),(-.041,1.475,.138),(0,1.483,.138),
            (.041,1.475,.138),(.055,1.438,.137)],.008,deep,7)
    w.m.box((0,1.361,.259),(.063,.063,.012),'BC7841',(-22,0,45),bevel=.005)
    for s in w.both:
        w.m.box((.011*s,1.362,.266),(.006,.023,.008),'613B29',(-22,0,0))

def father():
    for s in w.both:
        front=s<0
        z=-.243 if front else .251
        hip=(s*.091,.932,.001)
        ankle=(s*.096,.087 if front else .142,z)
        knee=(s*.092,.497,-.183 if front else .027)
        w.loft([(hip,.073,.084),(w.tween(hip,knee,.145),.088,.104),
                (w.tween(hip,knee,.38),.087,.103),(w.tween(hip,knee,.67),.076,.087),
                (w.tween(hip,knee,.838),.066,.077),(knee,.065,.074),
                (w.tween(knee,ankle,.09),.063,.069),(w.tween(knee,ankle,.19),.064,.074),
                (w.tween(knee,ankle,.49),.058,.064),(w.tween(knee,ankle,.77),.052,.057),
                (w.tween(knee,ankle,.836),.056,.061),(w.tween(knee,ankle,.902),.052,.055),
                (ankle,.057,.056)],w.denim,14)
        w.limb(ankle,knee,[(0,.059,.059),(.073,.059,.059)],'56728D',14)
        w.limb(ankle,knee,[(.068,.06,.06),(.079,.059,.059)],'77869A',14)
        w.shoe(s*.096,z,1.,0 if front else .089,'955D3C',w.milk)
    w.torso([(.813,.142,.09,0),(.866,.177,.123,0),(.959,.171,.115,0),(.995,.16,.106,0)],w.denim,16)
    def wrinkle(a,y):
        loose=max(0.,1.-(y-.93)*3.1)
        return (1+loose*(.032*sin(6*a+31*y)+.017*sin(9*a-21*y)),
                loose*(.008*cos(3*a+16*y)+.004*cos(7*a)))
    shell([(.921,.192,.132,.004),(.927,.198,.137,.004),(.941,.195,.136,.003),
           (.953,.193,.136,.005),(.995,.189,.133,.003),(1.034,.181,.123,.001),
           (1.054,.182,.124,0),(1.105,.174,.113,-.006),(1.209,.184,.122,-.016),
           (1.315,.205,.136,-.021),(1.405,.209,.125,-.025),(1.458,.186,.107,-.026),
           (1.487,.139,.089,-.029),(1.513,.078,.069,-.032)],24,
          ['B57928','D08C2D','DCA038']+[w.mustard]*10,.89,wrinkle)
    w.torso([(1.465,.068,.067,-.03),(1.543,.059,.058,-.038),
             (1.586,.055,.061,-.038)],w.skin,16)
    shell([(1.495,.093,.084,-.032),(1.501,.093,.085,-.032),
           (1.52,.078,.076,-.034),(1.522,.067,.069,-.034)],20,
          ['AC6922','C38125','EDAF44'])
    # Henley placket, stitched patch pocket and matching sleeve bands.
    strap([(0,1.498,-.117),(0,1.466,-.13),(0,1.417,-.151),(0,1.378,-.157)],.029,.006,'CA8729')
    for y,z in [(1.47,-.136),(1.438,-.149),(1.401,-.157)]:
        w.m.cyl((0,y,z),.0065,.006,'F1CB81',8,rot=(90,0,0))
    w.m.box((-.072,1.303,-.15),(.074,.075,.009),'DD9F36',(0,13,0),bevel=.004)
    w.m.box((-.072,1.339,-.151),(.077,.01,.014),'E4AB45',(0,13,0))
    for s in w.both:
        shoulder=(.199*s,1.407,-.021)
        elbow=(.307,1.092,.018) if s>0 else (-.266,1.115,.152)
        wrist=(.417,.827,.013) if s>0 else (-.24,.84,.188)
        fingers=(.456,.772,.006) if s>0 else (-.239,.745,.159)
        w.loft([(shoulder,.058,.065),(w.tween(shoulder,elbow,.63),.056,.057),
                (elbow,.044,.045),(w.tween(elbow,wrist,.256),.049,.046),
                (w.tween(elbow,wrist,.575),.041,.038),
                (w.tween(elbow,wrist,.845),.0315,.028),(wrist,.028,.023)],w.skin,12)
        w.limb(shoulder,elbow,[(-.172,.036,.041),(-.097,.064,.073),
              (.013,.078,.081),(.241,.079,.083),(.477,.075,.08),
              (.576,.071,.078),(.62,.074,.079)],w.mustard,14)
        w.limb(shoulder,elbow,[(.598,.074,.08),(.638,.074,.08)],'C38328',14)
        w.limb(shoulder,elbow,[(.633,.074,.08),(.649,.073,.079)],'EEAF41',14)
        if s<0:
            w.limb(elbow,wrist,[(.825,.041,.041),(.904,.039,.038)],w.ink,12)
            w.limb(elbow,wrist,[(.846,.041,.042),(.86,.041,.042)],'926844',12)
        w.hand(wrist,fingers,w.skin,.042)
    w.pack()
    w.head(1.655,.998,w.skin,w.hair,'short')

def flower(p,r,direction=1):
    # Five small satin petals in relief above the fabric surface.
    for j in range(5):
        a=tau*j/5+.22
        u=(cos(a)*r,sin(a)*r,0)
        v=(-sin(a)*r,cos(a)*r,0)
        tip=add(p,mul(u,.97))
        fold=add(add(p,mul(u,.54)),(0,0,.23*r*direction))
        edge=[p,add(add(p,mul(u,.521)),mul(v,-.31)),add(tip,mul(v,-.16)),
              add(tip,mul(v,.16)),add(add(p,mul(u,.521)),mul(v,.31))]
        for k in range(5):
            a,b=edge[k-1],edge[k]
            w.m.tri(fold,a if direction>0 else b,b if direction>0 else a,'FFF6DC')
    w.m.cyl(add(p,(0,0,.16*r*direction)),r*.241,r*.225,'F9C14E',7,rot=(90,0,0))

def bow():
    # Two gathered loops with darker lining and bound, hanging tails.
    for s in w.both:
        loops=[]
        for x,y,z,h,d in [(.006,.662,.122,.011,.008),(.034,.672,.13,.024,.011),
                           (.062,.673,.121,.038,.016),(.079,.672,.11,.032,.009)]:
            ring=[(x*s,y+h*cos(i*tau/12),z+d*sin(i*tau/12)) for i in range(12)]
            if loops:
                for i in range(12):
                    quad=[loops[i-1],loops[i],ring[i],ring[i-1]]
                    w.m.poly(quad if s>0 else quad[::-1],'F78074' if i<=6 else 'C94A51')
            loops=ring
        w.m.poly(loops if s>0 else loops[::-1],'D45C59')
        strap([(.012*s,.668,.122),(.028*s,.64,.128),
               (.038*s,.594,.14),(.069*s,.563,.142)],.027,.007,'DF595C')
    w.m.box((0,.665,.128),(.036,.032,.025),'D34A4D',bevel=.011)
    flower((0,.665,.143),.011)

def ruby():
    for s in w.both:
        front=s>0
        z=-.169 if front else .164
        hip=(s*.063,.552,0)
        knee=(s*.06,.311,-.119 if front else .012)
        ankle=(s*.064,.053 if front else .091,z)
        w.loft([(hip,.054,.055),(w.tween(hip,knee,.51),.045,.05),
                (knee,.035,.041),(w.tween(knee,ankle,.183),.038,.041),
                (w.tween(knee,ankle,.41),.036,.039),
                (w.tween(knee,ankle,.73),.027,.029),(ankle,.023,.027)],w.peach,12)
        w.limb(knee,ankle,[(.612,.034,.036),(.659,.036,.038),
               (.714,.034,.035),(.826,.031,.033),(1.027,.028,.028)],w.milk,12)
        for r in [.624,.679]:
            w.limb(knee,ankle,[(r,.037,.039),(r+.021,.037,.039)],w.coral,12)
        w.shoe(s*.064,z,.692,0 if front else .052,w.red,w.milk)
        shoulder=(s*.112,.851,-.015)
        elbow=(-.276,.781,-.006) if s<0 else (.165,.69,.072)
        wrist=(-.39,.773,.009) if s<0 else (.172,.532,.086)
        fingers=(-.439,.768,.007) if s<0 else (.169,.483,.069)
        w.loft([(shoulder,.036,.036),(w.tween(shoulder,elbow,.48),.034,.035),
                (elbow,.029,.03),(w.tween(elbow,wrist,.33),.028,.029),
                (w.tween(elbow,wrist,.78),.022,.019),(wrist,.018,.016)],w.peach,12)
        # Gathered white sleeves and narrow ribbed cuffs.
        w.limb(shoulder,elbow,[(-.204,.027,.028),(-.113,.048,.047),
               (.024,.054,.053),(.192,.056,.054),(.351,.054,.053),
               (.428,.051,.051),(.509,.043,.043)],'FFF4DD',14)
        w.limb(shoulder,elbow,[(.48,.047,.046),(.545,.044,.045)],'F2DCC4',14)
        w.limb(shoulder,elbow,[(.541,.046,.046),(.566,.044,.045)],'FFF8EA',14)
        w.hand(wrist,fingers,w.peach,.027)
    w.torso([(.639,.103,.078,0),(.751,.107,.078,-.009),(.807,.114,.081,-.011),
             (.858,.13,.072,-.014),(.883,.115,.065,-.017),
             (.911,.061,.057,-.018),(.916,.046,.043,-.018)],'FFF7E9',18)
    w.torso([(.881,.044,.046,-.02),(.933,.04,.039,-.023),(.978,.039,.038,-.023)],w.peach,16)
    w.torso([(.897,.077,.067,-.018),(.911,.061,.059,-.018),(.921,.046,.046,-.019)],'F0E1C6',18)
    # A lined, softly pleated skirt. Its forward flare clears the leading
    # knee through the swing and its underside stays open at the hem.
    def skirt(a,y):
        f=max(0.,min(1.,(.681-y)/.283))
        angle=a+.069*f
        return (1+(.021+.029*f)*sin(10*angle)+.012*sin(5*angle+.6)+.006*cos(17*angle),
                (.003+.005*f)*cos(5*a+.85)+.002*f*sin(10*a+.9))
    shell([(.369,.196,.208,-.029),(.38,.199,.213,-.028),
           (.402,.193,.206,-.026)],50,['FCF1D7','E6A595'],1.,skirt,False)
    shell([(.377,.204,.221,-.028),(.386,.207,.223,-.028),(.391,.205,.221,-.028),
           (.408,.201,.216,-.027),(.414,.20,.215,-.026),
           (.468,.178,.181,-.016),(.526,.158,.145,-.006),(.572,.144,.126,.002),
           (.635,.121,.104,.001),(.664,.114,.097,.0),(.679,.11,.093,-.001)],
          50,['CA5051','F8AC90',w.coral,'FFBC9F','EE7471',w.coral,w.coral,
              'EB6B6A','DF5B5C','C3484F'],1.,skirt,False)
    shell([(.641,.121,.108,0),(.647,.124,.108,0),(.679,.12,.099,-.002),
           (.684,.115,.096,-.002)],24,['C3474D','D85559','F48C7C'],.85)
    # The bib follows the blouse. The two shoulder straps cross on the back.
    shell([(.674,.115,.096,-.002),(.733,.111,.092,-.008),
           (.78,.111,.089,-.012),(.793,.109,.088,-.012)],
          20,['D6575B','EA6868','F99480'],.87)
    for s in w.both:
        strap([(.066*s,.767,-.091),(.075*s,.845,-.079),
               (.075*s,.88,-.073),(.073*s,.901,-.045),
               (.072*s,.901,-.003),(.07*s,.881,.045),
               (.066*s,.851,.058),(.036*s,.811,.073),
               (.0,.765,.091+.004*s),(-.066*s,.671,.09)],
              .026,.009,'E85F5E')
        for y,z in [(.789,-.093),(.683,.092)]:
            w.m.cyl((.066*s,y,z),.009,.006,'EEAF53',9,rot=(90,0,0))
        # Narrow stitched slash pockets catch a highlight at the hip.
        points=[]
        for i in range(6):
            t=i/5
            a=.445+.372*t if s>0 else pi-.445-.372*t
            y=.572-.046*t
            g,dy=skirt(a,y)
            x=(.146+.014*t)*g*cos(a)
            z=.002-.008*t-(.128+.019*t)*g*sin(a)
            points.append((x,y+dy,z))
        stitch(points,.0025,'FFAC8E',5)
    flower((0,.74,-.104),.025,-1)
    for i in range(12):
        angle=i*tau/12+pi/2
        g,dy=skirt(angle,.437)
        x,z=.191*g*cos(angle),-.021-.203*g*sin(angle)
        if abs(sin(angle))>.66:
            sign=-1 if sin(angle)>0 else 1
            flower((x,.437+dy,z+sign*.004),.011,sign)
    bow()
    w.head(1.035,.846,w.peach,w.brown,'pony',z=-.021)

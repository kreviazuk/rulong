"""Fifteen buildings for Maple Bay. Metres, +Y up, front door toward +Z."""
from math import cos, sin, radians, pi, atan2, degrees, hypot
from mesh import Model

NAMES = ('cafe', 'home', 'market', 'inn', 'bakery', 'clinic', 'school', 'garage',
         'bank', 'library', 'florist', 'diner', 'post', 'museum', 'station')
MILK, CREAM, STONE = 'FFFBE2', 'FFE7B9', 'D69A6B'
WOOD, OAK, BARK = '673A35', 'A65D3C', '442E38'
GOLD, SUN, RED, ROSE = 'FFAE38', 'FFE579', 'E54A35', 'FF7772'
NAVY, INK, BLUE, SKY = '253852', '19364A', '33699B', '79D0E8'
PINE, TEAL, MINT = '155553', '16877F', '47C6A4'
LEAF, LIME = '38805C', '99CF42'
TERRA = ('D45937', 'B04034', 'FF9661')
SLATE = ('4076A1', '33547A', '7CB5C3')
SEA = ('198C87', '176067', '52C7A2')
PLUM = ('82405B', '552F4D', 'CC7583')
COPPER = ('519F88', '2F7371', 'A2D48F')


def tint(color, gain):
    return ''.join('%02X' % min(255, round(gain*int(color[n:n+2],16))) for n in (0,2,4))


class PaintedType:
    """Reuse the town lettering as painted faces rather than thick blocks."""
    def __init__(self,model):
        self.m=model

    def box(self, center, size, color, **kw):
        x,y,z=center
        w,h,d=size
        a,b= w*.5,h*.5
        z+=d*.5
        self.m.quad((x-a,y-b,z),(x+a,y-b,z),(x+a,y+b,z),(x-a,y+b,z),color)


class House:
    def __init__(self):
        self.m = Model()
        self.front = 1.94
        self.w = 3.21
        self.back = -2.19

    def b(self, x,y,z,w,h,d,c, spin=0):
        self.m.box((x,y,z),(w,h,d),c,rot=(0,0,spin))

    def rod(self, a,b,r,c,n=6):
        self.m.beam(a,b,r,c,sides=n)

    def post(self,x,y,z,r,h,c,n=10,top=None):
        self.m.cyl((x,y,z),r,h,c,sides=n,top=top)

    def dot(self,x,y,z,r,c,depth=.035,n=12):
        self.m.cyl((x,y,z),r,depth,c,sides=n,rot=(90,0,0))

    def oval(self,x,y,z,rx,ry,c,n=12,angle=0):
        ca,sa=cos(radians(angle)),sin(radians(angle))
        p=[]
        for i in range(n):
            a=2*pi*i/n
            u,v=rx*cos(a),ry*sin(a)
            p.append((x+u*ca-v*sa,y+u*sa+v*ca,z))
        self.m.poly(p,c)

    def face(self, xyz, points, color, side=0, lift=0):
        """Window coordinates share one winding on all four elevations."""
        x,y,z=xyz
        fx,fz=((1,0),(0,-1),(-1,0),(0,1))[side]
        p=[(x+fx*u-fz*lift,y+v,z+fz*u+fx*lift) for u,v in points]
        self.m.poly(p,color)

    def rect(self, x,y,z,w,h,c,cut=0):
        u,v=w*.5,h*.5
        if cut:
            k=min(cut,u*.9,v*.9)
            p=[(-u+k,-v),(u-k,-v),(u,-v+k),(u,v-k),(u-k,v),(-u+k,v),(-u,v-k),(-u,-v+k)]
        else:
            p=[(-u,-v),(u,-v),(u,v),(-u,v)]
        self.face((x,y,z),p,c)

    def roof(self, y, rise, colors, hip=.8, w=3.53, z=2.27, x=0, mid=-.14, walls=CREAM, ribs=0):
        """Four pitched planes, a boxed cornice, ridge covers and seam caps."""
        top,shade,lit=colors
        b,f=mid-z,mid+z
        l,r=x-w,x+w
        a=(l,y,f); d=(l,y,b); c=(r,y,b); e=(r,y,f)
        p=(l+hip,y+rise,mid); q=(r-hip,y+rise,mid)
        self.b(x,y-.13,mid,w*2-.15,.18,z*2-.18,shade)
        self.b(x,y-.035,mid,w*2,.115,z*2,top)
        self.m.quad(a,e,q,p,top)
        self.m.quad(c,d,p,q,shade)
        self.m.tri(d,a,p,shade if hip else walls)
        self.m.tri(e,c,q,shade if hip else walls)
        for k,j in ((p,a),(p,d),(q,e),(q,c)):
            self.rod(k,j,.065,lit if hip else top)
        self.rod(p,q,.096,lit,8)
        if ribs:
            for i in range(1,ribs):
                dx=(1-2*i/ribs)*(w-hip)
                self.rod((x+dx,y,f),(x+dx,y+rise,mid),.025,lit,4)

    def gable(self,x,y,f,b,w,h,body,roof):
        # Front-facing gable. The ridge runs to the rear.
        top,shade,edge=roof
        ll=(x-w,y,f); rr=(x+w,y,f); t=(x,y+h,f)
        lb=(x-w,y,b); rb=(x+w,y,b); tb=(x,y+h,b)
        self.m.tri(ll,rr,t,body)
        self.m.tri(rb,lb,tb,body)
        self.m.quad(ll,t,tb,lb,top)
        self.m.quad(t,rr,rb,tb,shade)
        self.rod(tb,t,.082,edge,6)
        for s in (-1,1):
            a=(x+s*w,y,f); q=(x+s*w,y,b)
            self.rod(a,q,.102,shade)
            for at,z in ((f,.06),(b,-.05)):
                p=(x+s*(w+.05),y-.03,at+z)
                self.rod(p,(x,y+h+.03,at+z),.12,shade,6)
                if at==f:
                    self.rod((p[0],p[1]+.035,p[2]+.08),(x,y+h+.065,f+.14),.068,edge,5)

    def shell(self,h,wall,base,trim=CREAM,windows=(1.59,),corner=True,side_trim=None):
        f,b,w=self.front,self.back,self.w
        depth=f-b
        center=(b+f)*.5
        self.b(0,h*.5,center,w*2,h,depth,wall)
        self.b(0,.23,center,w*2+.075,.46,depth+.075,base)
        self.b(0,.49,center,w*2+.14,.097,depth+.14,trim)
        self.b(0,.078,center,w*2+.16,.152,depth+.16,tint(base,.74))
        self.b(0,h-.15,center,w*2+.16,.19,depth+.16,trim)
        for s in (-1,1):
            if corner:
                for z in (f,b):
                    self.b(s*(w-.05),h*.5,z,.21,h-.036,.15,trim)
            for y in windows:
                for z in (-1.10,.85):
                    self.pane(s*(w+.015),y,z,1.12,1.42,side_trim or trim,side=1 if s==1 else 3)
                for i in range(2):
                    self.pane(s*(1+i*1.48),y,b-.015,1,1.34,trim,side=2)
        self.b(0,.067,f+.365,1.99,.132,.78,tint(trim,.77))
        self.b(0,.135,f+.358,1.98,.06,.72,trim)

    def pane(self,x,y,z,w,h,trim,side=0,arch=0,warm=False,split=1,transom=True,glint=True):
        # Recess, rim, sea reflection, lower glow and pane dividers.
        xyz=(x,y,z)
        def outline(pad,clr,lift):
            u,v=w/2-pad,h/2-pad
            a=max(0,arch-pad)
            pts=[(-u,-v),(u,-v),(u,v-a)]
            if a:
                pts.extend((u*cos(i*pi/8),v-a+a*sin(i*pi/8)) for i in range(1,9))
            else:
                pts.append((-u,v))
            self.face(xyz,pts,clr,side,lift)
        def box(cx,cy,W,H,c,lift):
            self.face(xyz,[(cx-W/2,cy-H/2),(cx+W/2,cy-H/2),
                (cx+W/2,cy+H/2),(cx-W/2,cy+H/2)],c,side,lift)
        outline(-.035,tint(trim,.64),0)
        outline(0,trim,.012)
        outline(.082,INK,.023)
        outline(.132,'EB8843' if warm else '28516D',.034)
        u,v=w/2-.132,h/2-.132
        box(0,-v*.31,2*u,v*1.38,'FFCE6D' if warm else '468FA9',.042)
        box(0,-v*.71,2*u,v*.58,'FFF6A4' if warm else '76CACC',.05)
        if glint:
            self.face(xyz,[(-u*.92,-v*.22),(-u*.50,-v*.22),
                    (u*.13,v*.77),(-u*.29,v*.77)],'FFE793' if warm else 'A2E0DB',side,.058)
        for k in range(1,split+1):
            a=u*(2*k/(split+1)-1)
            box(a,0,.052,2*v,trim,.067)
        if transom:
            box(0,v*.28,2*u,.06,trim,.073)
        if not side:
            self.b(x,y-h/2,z+.09,w+.15,.108,.22,trim)

    def bay(self,x,y=1.54,w=1.65,h=1.76,trim=MILK,**kw):
        self.pane(x,y,self.front+.05,w,h,trim,**kw)

    def door(self,c,trim=MILK,z=None,arch=0,solid=False):
        z=self.front if z is None else z
        self.b(0,1.285,z+.067,1.59,2.30,.16,trim)
        self.b(0,1.273,z+.166,1.40,2.25,.08,tint(c,.63))
        self.b(0,1.262,z+.214,1.29,2.17,.042,c)
        if arch:
            self.pane(0,2.38,z+.185,1.54,.68,trim,arch=.33,split=0,transom=False,glint=False)
        if solid:
            self.pane(0,1.794,z+.252,.85,.8,trim,split=0,arch=.31)
        else:
            self.pane(0,1.60,z+.249,1.03,1.218,c,split=0)
        self.rect(0,.579,z+.251,1.025,.54,tint(c,.72),.07)
        for x in (-.24,.24):
            self.rect(x,.58,z+.265,.398,.392,tint(c,1.10),.04)
        self.dot(.515,1.065,z+.30,.08,GOLD,.087,8)

    def sign(self,name,y,z=None,w=4.25,h=.81,bg=NAVY,edge=GOLD,ink=MILK):
        z=self.front+.115 if z is None else z
        self.b(0,y,z,w,h,.14,edge)
        self.rect(0,y,z+.08,w-.113,h-.095,bg,.082)
        Model.text(PaintedType(self.m),name,(0,y,z+.116),min(h*.63,(w-.4)/(.82*len(name))),ink,depth=.037)
        for s in (-1,1):
            self.oval(s*(w*.5-.148),y,z+.098,.037,.037,edge,6)

    def awning(self,x,y,w,col,n=7,z=None,d=.61,rise=.37,alt=MILK):
        z=self.front+.075 if z is None else z
        for i in range(n):
            a=x-w*.5+i*w/n
            b=x-w*.5+(i+1)*w/n
            c=col if i%2==0 else alt
            self.m.quad((a,y,z+d),(b,y,z+d),(b,y+rise,z),(a,y+rise,z),c)
            self.m.quad((b,y,z+d),(a,y,z+d),(a,y+rise,z),(b,y+rise,z),tint(c,.72))
            l=(b-a)/2
            self.face(((a+b)/2,y,z+d),[(-l,-.085),(-.69*l,-.155),(0,-.18),
                (.69*l,-.155),(l,-.085),(l,0),(-l,0)],c)
        for q in (x-w/2,x+w/2):
            self.m.tri((q,y,z),(q,y,z+d),(q,y+rise,z),tint(col,.85)) if q<x else self.m.tri(
                (q,y,z+d),(q,y,z),(q,y+rise,z),tint(col,.85))
        self.b(x,y+rise,z,w+.055,.075,.092,tint(col,.67))

    def chimney(self,x,y,body=CREAM,z=-.88,cap=WOOD):
        self.b(x,y-.85,z,.57,1.64,.58,body)
        self.b(x,y-.18,z,.64,.1,.64,cap)
        self.b(x,y-.035,z,.78,.15,.78,cap)
        self.rect(x-.08,y-.39,z+.296,.28,.105,tint(body,.78))
        self.rect(x+.12,y-.51,z+.296,.20,.105,tint(body,.78))

    def planter(self,x,y,w=1.40,z=None,bloom=ROSE,material=OAK):
        z=self.front+.269 if z is None else z
        self.b(x,y,z,w,.214,.33,material)
        self.b(x,y+.09,z,w+.112,.083,.40,tint(material,1.18))
        self.b(x,y+.177,z,w-.033,.136,.31,LEAF)
        for i in range(5):
            u=x+(i/4-.5)*(w-.165)
            h=y+.244+.05*(i%2)
            self.oval(u-.056,h,z+.169,.055,.113,LIME,5,33)
            self.oval(u+.052,h+.034,z+.167,.064,.114,LEAF,5,-38)
            self.oval(u,h+.043,z+.186,.084,.081,bloom if i%2==0 else SUN,7)
            self.oval(u,h+.047,z+.196,.032,.031,MILK,5)

    def clock(self,x,y,z,r=.5,rim=WOOD):
        self.dot(x,y,z,r,rim,.114,16)
        self.oval(x,y,z+.073,r*.83,r*.83,MILK,16)
        for i in range(12):
            a=i*pi/6
            self.oval(x+r*.69*cos(a),y+r*.69*sin(a),z+.087,r*.046,r*.046,WOOD,5)
        for end in [(x+.44*r,y+.43*r,z+.097),(x-.42*r,y+.14*r,z+.097)]:
            self.rod((x,y,z+.097),end,.031,NAVY,5)
        self.oval(x,y,z+.141,r*.116,r*.116,RED,8)

    def lantern(self,x,y,z=None):
        z=self.front+.32 if z is None else z
        self.b(x,y+.24,z-.122,.08,.086,.35,WOOD)
        self.post(x,y+.128,z,.158,.156,NAVY,6,.055)
        self.post(x,y-.045,z,.104,.225,SUN,6,.126)
        self.post(x,y-.185,z,.089,.087,WOOD,6,.133)

    def coffee(self, y, z):
        self.dot(0,y,z,.752,WOOD,.145,18)
        self.dot(0,y,z+.081,.689,GOLD,.044,18)
        self.oval(0,y,z+.116,.622,.622,PINE,18)
        self.oval(.295,y-.061,z+.132,.209,.166,CREAM,12)
        self.oval(.307,y-.061,z+.139,.128,.09,PINE,10)
        self.oval(-.05,y-.32,z+.14,.442,.064,CREAM,10)
        self.face((-.041,y,z+.161),[(-.186,-.29),(.186,-.29),(.283,-.19),
            (.33,.095),(-.33,.095),(-.283,-.19)],MILK)
        self.oval(-.04,y+.079,z+.173,.309,.046,OAK,12)
        self.oval(-.04,y+.07,z+.187,.178,.023,CREAM,8)
        for j in (-1,0,1):
            u=j*.145-.049
            self.oval(u,y+.277+(.044 if j==0 else 0),z+.141,.036,.125,MILK,6,-14)

    def cafe(self):
        self.shell(4.04,'FFE7BA',TEAL,trim=PINE,side_trim=MILK)
        self.roof(4.04,1.54,TERRA,1.2,ribs=8)
        self.chimney(-2.1,5.97,'F1B479',-.33,WOOD)
        self.b(0,3.43,1.975,6.51,.94,.165,TEAL)
        self.b(0,3.86,2.055,6.63,.088,.184,MINT)
        self.b(0,3.02,2.055,6.63,.09,.192,PINE)
        self.door(TEAL,MILK)
        for s in (-1,1):
            self.bay(s*1.954,1.54,1.87,1.74,MILK,split=2)
            self.planter(s*1.96,.49,1.78,bloom=RED)
            for dx in (-.68,.0,.68):
                self.rect(s*1.93+dx,1.098,2.083,.193,.264,CREAM,.036)
                self.rect(s*1.93+dx,1.201,2.102,.213,.064,RED)
            self.b(s*1.94,.977,2.099,1.62,.085,.125,OAK)
            self.lantern(s*2.99,1.97,2.237)
            for k in (0,1):
                self.rect(s*2.504,3.376+.14*k,2.076,.937,.048,CREAM)
        self.awning(0,2.535,6.561,TEAL,17,d=.753,rise=.444)
        self.sign('CAFE',3.467,2.18,3.206,.88,PINE,GOLD)
        self.gable(0,3.99,2.07,.16,1.297,1.46,CREAM,TERRA)
        self.coffee(4.676,2.256)

    def home(self):
        self.shell(5.15,'FFBF94',OAK,MILK,windows=(1.54,3.829))
        self.roof(5.15,1.55,SLATE,1.75)
        self.chimney(2.066,7.015,CREAM,-.625,NAVY)
        self.door('B74E39',MILK,solid=True)
        for y in (1.541,3.841):
            for s in (-1,1):
                x=2.032*s
                self.bay(x,y,1.269,1.491,trim=MILK)
                for k in (-1,1):
                    u=x+k*.831
                    self.b(u,y,2.028,.309,1.461,.104,PINE)
                    for j in range(6):
                        self.rect(u,y-.537+j*.213,2.097,.247,.14,TEAL)
                if y<2:
                    self.planter(x,y-.832,bloom='F079AD')
        self.bay(0,3.827,1.312,1.737,trim=MILK,warm=True,arch=.4)
        self.b(0,2.755,-.113,6.622,.14,4.313,MILK)
        self.b(0,2.79,2.349,2.435,.157,.898,NAVY)
        self.b(0,3.602,2.76,2.392,.085,.105,WOOD)
        for i in range(9):
            self.b(-1.107+i*.276,3.211,2.747,.063,.776,.067,WOOD)
        for s in (-1,1):
            self.b(s*1.147,3.602,2.389,.088,.085,.804,WOOD)
            self.lantern(s*.937,1.922)
        self.sign('HOME',2.779,2.749,1.816,.582,TEAL,CREAM)

    def market(self):
        self.shell(3.94,'FFE3A2','45833D',MILK)
        self.roof(3.94,.998,SEA,.36,ribs=12)
        self.door(PINE)
        for s in (-1,1):
            x=1.981*s
            self.bay(x,1.52,1.936,1.833,trim=PINE,split=2)
            self.b(x,.41,2.242,1.739,.547,.492,OAK)
            for j in range(2):
                self.b(x,.301+j*.237,2.509,1.841,.183,.077,'DB8950')
            self.b(x,.716,2.294,1.825,.128,.552,WOOD)
            for k in range(5):
                for u in range(2):
                    hue=(('EF5440','FF9E25'),('9BCB3C','FFDA3B'))[s==1][k>1]
                    self.m.ball((x+(k-2)*.32,.817+.193*u,2.366-u*.163),(.193,.185,.178),
                        hue,sides=6,rings=3)
            self.awning(x,2.472,2.407,'68B746',7)
        self.sign('MARKET',3.379,2.034,4.088,.931,'266143',MILK)
        self.dot(0,4.262,2.078,.537,CREAM,.158,14)
        for s in (-1,1):
            self.oval(s*.113,4.221,2.168+s*.006,.211,.255,RED,10,-8*s)
        self.oval(.107,4.503,2.189,.076,.178,LEAF,6,-63)
        self.oval(-.166,4.301,2.196,.039,.067,MILK,7,-22)
        for s in (-1,1):
            self.rect(2.621*s,3.349,2.032,.855,.147,LEAF)
        self.awning(0,2.565,1.744,'68B746',5,d=.754)

    def inn(self):
        self.shell(4.51,'FFE3B8',WOOD,WOOD,windows=(1.5,3.538),side_trim=CREAM)
        self.gable(0,4.51,2.211,-2.301,3.51,2.456,'FFD599',SEA)
        self.chimney(1.87,6.452,'C07359',-1.086)
        self.door(OAK,CREAM,solid=True)
        for j,y in enumerate((2.639,4.529)):
            self.b(0,y,2.091+.136*j,6.596,.215,.202,WOOD)
        for x in (-3.069,-.954,.954,3.069):
            self.b(x,3.543,2.072,.143,1.873,.169,WOOD)
        for s in (-1,1):
            self.bay(s*1.994,1.516,1.477,1.674,CREAM,warm=True,arch=.6)
            self.bay(s*1.998,3.507,1.198,1.237,CREAM,split=1,warm=True)
            self.planter(1.986*s,2.852,1.442,bloom=RED)
            self.rod((s*1.318,4.569,2.264),(s*2.231,5.432,2.264),.089,WOOD,4)
            self.b(s*1.065,5.341,2.277,.145,1.613,.111,WOOD)
            self.lantern(.96*s,1.923)
        self.b(0,6.085,2.264,.168,1.558,.124,WOOD)
        self.rod((-1.556,5.849,2.264),(1.556,5.849,2.264),.096,WOOD,4)
        self.dot(0,5.203,2.317,.535,WOOD,.107,12)
        self.oval(0,5.203,2.387,.428,.428,TEAL,12)
        self.oval(-.079,5.228,2.396,.282,.282,SUN,13)
        self.oval(.049,5.315,2.404,.245,.245,TEAL,13)
        self.sign('INN',3.515,2.113,1.881,.837,WOOD,GOLD)
        self.awning(0,2.452,1.995,'913746',5,d=.749,rise=.541,alt='D56D47')

    def bakery(self):
        self.shell(3.937,'FFD888','B55E41',MILK)
        self.roof(3.937,1.613,PLUM,0,walls=CREAM)
        self.chimney(2.37,6.083,'D78654',-.153)
        self.door('903952',CREAM,solid=True)
        for s in (-1,1):
            x=s*1.945
            self.bay(x,1.512,1.798,1.86,WOOD,warm=True,split=0,transom=False,arch=.557)
            for i in range(2):
                for k in (-1,0,1):
                    u=x+k*.488
                    y=1.058+i*.462
                    self.oval(u,y,2.094,.229,.148,'C5682E',9)
                    self.oval(u-.02,y+.031,2.102,.184,.121,'EF983E',8)
                    self.oval(u-.03,y+.079,2.112,.033,.088,CREAM,6,-34)
                self.b(x,.916+i*.462,2.094,1.549,.068,.132,OAK)
            self.awning(x,2.474,2.209,'D74760')
            self.planter(x,.404,1.673,bloom=ROSE,material='914750')
            self.lantern(2.992*s,1.937)
        self.sign('BAKERY',3.426,2.082,4.029,.868,'8D3544',CREAM)
        self.b(0,4.061,1.957,.297,.64,.257,WOOD)
        self.oval(0,4.314,2.184,1.202,.49,'884133',18,12)
        self.oval(0,4.346,2.202,1.114,.429,'F9972C',18,12)
        self.oval(0,4.393,2.219,1.047,.362,'FFBF50',18,12)
        for i in range(-2,3):
            self.oval(i*.329,4.484+i*.068,2.227,.074,.217 if abs(i)<2 else .163,MILK,7,31)

    def topiary(self,x,y=.0,z=2.29,pot=OAK):
        self.post(x,y+.213,z,.202,.422,pot,8,.305)
        self.post(x,y+.396,z,.329,.101,tint(pot,1.28),8)
        self.post(x,y+.621,z,.059,.416,WOOD,5)
        self.m.ball((x,y+1.027,z),(.324,.459,.318),LEAF,sides=7,rings=4)
        self.m.ball((x,y+1.176,z),(.302,.35,.309),'77BB44',sides=7,rings=4)

    def flat(self,h,col,base,lip=MILK,w=3.42):
        self.b(0,h-.092,-.111,w*2-.13,.182,4.532,base)
        self.b(0,h+.079,-.111,w*2,.179,4.659,col)
        self.b(0,h+.189,-.111,w*2-.103,.111,4.567,lip)
        self.b(0,h+.254,-.111,w*2-.472,.069,4.243,tint(base,.879))

    def clinic(self):
        self.shell(3.607,'AAE5D6',TEAL,MILK)
        self.flat(3.607,TEAL,PINE)
        self.roof(4.103,.713,SEA,1.564,w=2.405,z=1.588,mid=-.519,ribs=7)
        self.b(0,3.93,-.476,4.494,.557,2.99,MILK)
        self.b(0,3.832,2.106,2.478,1.317,.288,MILK)
        self.dot(0,4.185,2.096,.928,MILK,.333,22)
        self.dot(0,4.243,2.27,.684,PINE,.106,16)
        self.dot(0,4.243,2.344,.625,TEAL,.064,16)
        self.rect(0,4.243,2.388,.876,.301,MILK,.035)
        self.rect(0,4.243,2.397,.306,.899,MILK,.035)
        self.sign('CLINIC',3.086,2.21,3.584,.829,TEAL,MILK)
        self.b(0,2.613,2.368,3.74,.157,.846,PINE)
        self.b(0,2.688,2.368,3.843,.127,.902,MINT)
        self.door(TEAL)
        for s in (-1,1):
            x=2.151*s
            self.bay(x,1.578,1.534,1.625,MILK)
            self.b(x,2.492,2.064,1.823,.138,.417,TEAL)
            self.post(1.147*s,1.298,2.583,.105,2.577,MILK,8)
            self.post(1.147*s,.235,2.583,.147,.462,TEAL,8)
            self.topiary(s*2.747,pot=TEAL)
            self.rect(x,3.125,1.971,1.652,.095,TEAL)
            self.rect(x,3.27,1.971,1.652,.047,MILK)
            self.planter(x-.227*s,.589,1.08,bloom='FA5997',material=MINT)

    def school(self):
        self.shell(4.687,'D77850','92513D',CREAM,windows=(1.463,3.524))
        self.roof(4.687,1.06,SLATE,1.295,ribs=10)
        self.b(0,2.482,-.115,6.507,.147,4.322,CREAM)
        self.b(0,3.016,1.349,2.301,6.03,1.646,'FFE3A8')
        self.b(0,5.901,1.352,2.421,.19,1.827,MILK)
        self.roof(6.142,1.064,SLATE,.924,w=1.334,z=1.003,mid=1.351)
        self.door(RED,MILK,2.177)
        self.clock(0,4.819,2.266,.819,NAVY)
        self.sign('SCHOOL',3.254,2.272,2.67,.859,NAVY,CREAM)
        self.b(0,2.623,2.443,2.671,.218,.845,BLUE)
        self.b(0,2.737,2.443,2.767,.092,.879,SKY)
        for s in (-1,1):
            self.b(s*1.039,3.015,2.204,.152,5.871,.147,MILK)
            for y in (1.469,3.482):
                x=2.143*s
                self.bay(x,y,1.51,1.488,MILK,split=2)
                self.b(x,y+.789,2.023,1.674,.151,.233,CREAM)
                self.rect(x,y+.944,2.017,.252,.173,CREAM)
            self.planter(s*2.146,.553,1.57,bloom=RED)
            self.lantern(s*.979,2.062,2.484)
        self.post(-2.238,5.884,.02,.041,2.079,MILK,6)
        self.m.quad((-2.257,6.366,.02),(-1.198,6.271,.103),(-1.198,6.791,.103),(-2.257,6.889,.02),RED)
        self.m.quad((-2.257,6.889,.02),(-1.198,6.791,.103),(-1.198,6.271,.103),(-2.257,6.366,.02),RED)

    def garage(self):
        self.shell(3.722,'FFB93D',NAVY,NAVY,side_trim=CREAM)
        self.flat(3.722,RED,NAVY,'FF784D')
        self.door(RED,MILK)
        self.b(0,2.741,2.022,6.593,.421,.167,INK)
        for i in range(28):
            self.rect(-3.148+i*.233,2.628+.211*(i%2),2.117,.234,.212,MILK)
        self.sign('GARAGE',3.329,2.127,3.655,.833,'BB3E2C',GOLD)
        self.bay(-1.986,1.566,1.797,1.626,NAVY,split=2)
        self.awning(-2.007,2.531,2.393,RED,7,rise=.386,alt='FFB52C')
        self.b(2.005,1.25,2.044,2.151,2.499,.223,NAVY)
        self.b(2.005,1.186,2.175,1.94,2.306,.088,'57718A')
        for i in range(9):
            self.rect(2.005,.162+.245*i,2.231,1.94,.21,'ADC8CE')
        for x in (1.447,2.005,2.563):
            self.rect(x,1.637,2.244,.453,.191,INK,.046)
            self.rect(x,1.666,2.25,.356,.089,SKY)
        self.b(2.005,2.463,2.247,2.286,.239,.278,RED)
        for i in range(3):
            self.post(-2.653,.158+i*.306,2.38,.379,.284,INK,12)
            self.post(-2.653,.154+i*.306,2.38,.382,.052,NAVY,12)
        for x in (-2.624,2.624):
            self.rect(x,3.341,2.061,.825,.317,NAVY,.023)
            for d in (-.31,0,.31):
                self.oval(x+d,3.341,2.074,.079,.109,SUN,6,-18)
        self.b(-1.687,4.295,-.633,2.269,.731,1.712,'507B8A')
        self.b(-1.687,4.66,-.633,2.466,.141,1.895,NAVY)
        for j in range(6):
            self.rect(-2.488+j*.319,4.304,.243,.177,.432,INK)
        self.b(0,4.035,1.994,.308,.426,.154,NAVY)
        self.dot(0,4.635,2.064,.79,INK,.321,16)
        self.dot(0,4.635,2.209,.537,CREAM,.081,16)
        self.oval(0,4.635,2.274,.464,.464,NAVY,16)
        for j in range(6):
            a=j*pi/3
            self.oval(.344*cos(a),4.635+.344*sin(a),2.288,.174,.07,MILK,6,60*j)
        self.oval(0,4.635,2.301,.166,.166,RED,8)

    def column(self,x,h,z,c,base,thin=False):
        r=.136 if thin else .197
        self.post(x,h*.5,z,r,h-.22,c,8,r*.891)
        self.b(x,.134,z,r*2.79,.268,r*2.79,base)
        self.post(x,.321,z,r*1.196,.132,c,8)
        self.b(x,h-.12,z,r*2.761,.237,r*2.761,c)
        self.post(x,h-.246,z,r*1.178,.128,base,8)

    def bank(self):
        self.shell(4.079,'E7B980','9F7359',CREAM,corner=False)
        self.gable(0,4.274,2.489,-2.269,3.473,1.689,'FFE1A8',SLATE)
        self.b(0,4.142,-.101,6.925,.294,4.669,MILK)
        self.b(0,3.739,.023,6.786,.734,4.747,CREAM)
        self.b(0,3.318,.042,6.919,.144,4.79,'C2885F')
        self.b(0,3.224,.061,6.881,.118,4.819,MILK)
        self.door(NAVY,CREAM,arch=True)
        for x in (-2.974,-1.108,1.108,2.974):
            self.column(x,3.243,2.437,MILK,'C99563')
        for s in (-1,1):
            self.bay(s*2.054,1.76,1.336,2.285,MILK,arch=.635)
            self.b(s*2.04,.444,2.083,1.28,.245,.221,CREAM)
            self.rod((s*2.462,4.405,2.518),(0,5.584,2.518),.042,'CC8852',5)
            for i in range(4):
                self.rect(s*(1.921+.363*i),3.759,2.42,.128,.468,'DEA975')
        self.sign('BANK',3.726,2.459,3.498,.813,NAVY,GOLD)
        self.dot(0,4.863,2.569,.558,'C68933',.104,16)
        self.oval(0,4.863,2.636,.503,.503,SUN,16)
        self.oval(0,4.863,2.655,.409,.409,'EB9530',14)
        for i in range(5):
            p=i*2*pi/5
            self.m.tri((.366*sin(p),4.863+.366*cos(p),2.677),
                       (.161*sin(p-.63),4.863+.161*cos(p-.63),2.677),
                       (.161*sin(p+.63),4.863+.161*cos(p+.63),2.677),SUN)
        self.oval(0,4.863,2.689,.168,.168,SUN,10)

    def library(self):
        self.shell(4.487,'A94B40',WOOD,CREAM,windows=(1.83,))
        self.roof(4.487,1.637,COPPER,1.531,ribs=9)
        self.door(PINE,CREAM,arch=True)
        for s in (-1,1):
            x=2.018*s
            self.bay(x,2.138,1.618,2.86,CREAM,split=0,transom=False,arch=.722,warm=True)
            for j in range(2):
                y=.874+.551*j
                self.b(x,y,2.113,1.355,.091,.201,WOOD)
                for i in range(8):
                    ht=.257+.041*((i+j+3)*3%5)
                    u=x-.568+.161*i
                    self.rect(u,y+.049+ht*.5,2.105,.139,ht,
                              (TEAL,RED,NAVY,LEAF,WOOD)[(i+j+3)%5])
                    self.rect(u,y+.144,2.117,.134,.033,GOLD)
            self.b(x,2.609,2.083,1.375,.069,.121,WOOD)
            self.b(x,2.935,2.084,.062,.767,.094,WOOD)
            self.lantern(s*.917,2.036,2.242)
            for i in range(8):
                self.rect(s*(2.934+i%2*.051),.74+i*.415,1.993,.217,.167,'CF7753')
        self.sign('LIBRARY',3.972,2.185,4.193,.829,PINE,GOLD)
        self.b(0,4.555,2.014,.367,.711,.242,WOOD)
        for s in (-1,1):
            self.b(.512*s,4.891,2.237,1.149,.863,.209,WOOD,14*s)
            self.b(.512*s,4.929,2.359,1.035,.789,.094,CREAM,14*s)
            self.b(.512*s,4.979,2.433,.914,.731,.069,MILK,14*s)
            for i in range(3):
                self.b(.536*s,4.817+.172*i,2.486,.616,.034,.034,OAK,14*s)
        self.b(0,4.868,2.482,.089,.873,.066,RED)

    def flower(self,x,y,z,r,hue):
        self.oval(x,y,z,r*.535,r*.55,hue,8)
        for i in range(5):
            a=2*pi*i/5
            self.oval(x+r*.566*sin(a),y+r*.566*cos(a),z+.015+i*.002,
                      r*.399,r*.463,hue,8,-i*72)
        self.oval(x,y,z+.035,r*.35,r*.35,GOLD,9)
        self.oval(x-.062*r,y+.073*r,z+.046,r*.224,r*.224,SUN,8)

    def florist(self):
        self.shell(3.647,'FFDAD5','9C485D',PINE,side_trim=MILK)
        # Arched conservatory roof, glass strips clamped between the green ribs.
        def arc(a,z):
            return (3.431*cos(a),3.644+1.798*sin(a),z)
        f,b=2.153,-2.302
        for i in range(10):
            a,c=pi*i/10,pi*(i+1)/10
            self.m.quad(arc(a,f),arc(a,b),arc(c,b),arc(c,f),('4D9B98','7DCFC6')[i%2])
            self.m.tri((0,3.644,f),arc(a,f),arc(c,f),'ACDECB')
            self.m.tri((0,3.644,b),arc(c,b),arc(a,b),'6DAFA3')
            self.rod(arc(a,f),arc(c,f),.089,PINE,5)
            self.rod((0,3.658,f+.032),arc(a,f+.032),.043,TEAL,4)
            self.rod(arc(a,f),arc(a,b),.044,PINE,5)
        self.b(0,3.648,-.104,6.873,.179,4.599,TEAL)
        self.door('B73E65',MILK)
        self.sign('FLORIST',3.218,2.116,4.165,.82,'9C3858',CREAM)
        for s in (-1,1):
            x=1.978*s
            self.bay(x,1.526,1.859,1.858,MILK,split=2)
            self.awning(x,2.47,2.363,'F48695',7)
            self.planter(x,.539,1.708,bloom='FF79C3',material='B1485C')
            for j in range(3):
                u=x-.598+.581*j
                y=1.04+.227*(j%2)
                self.post(u,.314,2.452,.153,.615,OAK,7,.261)
                self.post(u,.594,2.452,.28,.118,'EF865B',7)
                self.b(u,(y+.541)/2,2.488,.067,y-.571,.07,LEAF)
                self.oval(u-.115,y-.219,2.528,.082,.173,LIME,7,48)
                self.oval(u+.111,y-.198,2.531,.075,.152,LEAF,7,-44)
                self.flower(u,y,2.542,.264,('FC669B','FFAB3F','FFF1DD')[j])
            self.oval(.632*s,4.092,2.25,.228,.497,LEAF,8,-61*s)
            self.oval(.719*s,4.167,2.263,.083,.325,LIME,6,-61*s)
        self.flower(0,4.331,2.301,.693,'F64974')

    def diner(self):
        self.shell(3.748,'FFEBA9','B63836',RED,side_trim=TEAL)
        self.flat(3.748,RED,MILK,'E94437')
        self.b(0,3.17,-.089,6.567,.835,4.298,'BA3935')
        self.b(0,2.796,-.089,6.751,.133,4.517,MILK)
        self.b(0,2.627,2.344,6.729,.28,.907,TEAL)
        self.b(0,2.719,2.348,6.822,.134,.95,MINT)
        self.b(0,2.601,2.812,6.735,.067,.045,SUN)
        for k in range(30):
            self.rect((k-14.5)*.212,.165+.208*(k%2),2.009,.212,.208,CREAM)
        self.door(RED)
        self.sign('DINER',3.337,2.253,3.635,.871,'A42D32',MILK,SUN)
        for s in (-1,1):
            self.bay(s*1.999,1.512,2.054,1.745,TEAL,split=1,transom=False)
            for j in range(3):
                self.rect(2.448*s,3.192+.162*j,2.109,1.189-j*.179,.069,MILK)
            self.b(s*1.986,.951,2.105,1.893,.341,.153,'AC333B')
            self.b(s*1.986,1.273,2.125,1.153,.108,.174,CREAM)
            self.b(s*1.986,1.077,2.145,.106,.357,.139,MILK)
            self.b(s*1.767,1.471,2.126,.164,.344,.162,RED)
            self.b(s*1.989,1.447,2.126,.172,.245,.162,GOLD)
        for x in (-2.361,2.361):
            self.post(x,4.24,-1.002,.246,.426,NAVY,10)
            self.post(x,4.43,-1.002,.367,.161,BLUE,10,.158)
            self.post(x,4.194,-1.002,.303,.067,SKY,10)
        self.post(0,4.096,1.243,.097,.487,NAVY)
        self.m.ball((0,4.351,1.209),(1.183,.247,.823),'E8902C',sides=14,rings=5)
        self.m.ball((0,4.525,1.209),(1.229,.196,.912),'72332A',sides=14,rings=5)
        self.m.box((0,4.685,1.209),(1.874,.085,1.463),SUN,rot=(0,19,0))
        self.m.ball((0,4.809,1.209),(1.254,.158,.94),LEAF,sides=14,rings=4)
        self.m.ball((0,4.963,1.209),(1.176,.163,.896),RED,sides=14,rings=4)
        self.m.ball((0,5.149,1.209),(1.197,.453,.915),'FFAC42',sides=14,rings=6)
        for i in range(11):
            a=2*pi*i/11
            self.m.ball((.823*cos(a),5.461,1.209+.627*sin(a)),(.078,.043,.061),MILK,sides=5,rings=3)

    def postoffice(self):
        self.shell(4.128,'F2C575','B83D34',MILK)
        self.roof(4.128,1.309,TERRA,1.721,ribs=7)
        self.door(RED,CREAM,arch=True)
        self.chimney(2.042,5.957,'E5AC7F',-.204,'97453C')
        self.b(0,3.373,2.022,6.647,.932,.188,'B93434')
        self.b(0,3.858,2.022,6.714,.144,.241,MILK)
        self.sign('POST',3.376,2.178,2.705,.883,'BA3232',MILK)
        for s in (-1,1):
            self.bay(1.978*s,1.633,1.647,1.839,'973C39',arch=.715)
            for i in range(3):
                self.rect(s*(1.961+.259*(2-i)),3.169+i*.189,2.132,
                    .934+i*.183,.078,CREAM)
            self.lantern(s*.939,2.02)
        self.planter(-2.061,.529,1.656,bloom=RED,material='993427')
        self.post(2.494,.833,2.441,.306,1.664,'CB2E2E',10)
        self.post(2.494,.135,2.441,.339,.263,INK,10)
        self.post(2.494,1.623,2.441,.379,.189,RED,10,.307)
        self.post(2.494,1.743,2.441,.313,.108,'D13836',10,.086)
        self.rect(2.494,1.366,2.757,.363,.118,INK)
        self.rect(2.494,.983,2.759,.273,.4,MILK)
        self.rect(2.494,1.093,2.774,.228,.071,RED)
        self.b(0,4.309,1.785,1.49,.664,.32,OAK)
        self.b(0,4.555,2.047,2.008,1.166,.165,'C24131')
        self.rect(0,4.555,2.145,1.884,1.039,MILK)
        z=2.182
        for s in (-1,1):
            self.rod((s*.919,5.014,z),(0,4.421,z),.047,RED,5)
            self.rod((s*.91,4.056,z),(.346*s,4.617,z),.032,OAK,5)
        self.oval(0,4.484,z+.053,.165,.165,RED,10)
        self.oval(0,4.484,z+.066,.082,.082,SUN,8)

    def museum(self):
        self.shell(3.927,'F8CA8A','BD8364',MILK,corner=False)
        self.flat(3.928,'ECA366','DFA063',CREAM)
        self.post(0,4.379,-.101,1.893,.596,CREAM,16)
        self.post(0,4.69,-.101,2.053,.126,PINE,16)
        self.m.ball((0,4.703,-.101),(1.976,1.725,1.976),TEAL,sides=16,rings=10)
        for i in range(8):
            a=pi*i/4
            def point(t):
                return (1.98*cos(a)*cos(t),4.703+1.729*sin(t),-.101+1.98*sin(a)*cos(t))
            for j in range(5):
                self.rod(point(j*pi/10),point((j+1)*pi/10),.034,'77D7B6',4)
        self.post(0,6.52,-.101,.317,.415,CREAM,8)
        self.post(0,6.926,-.101,.404,.492,GOLD,8,.035)
        self.door(PINE,MILK,arch=True)
        self.b(0,3.49,2.066,6.559,.833,.463,'C58452')
        self.sign('MUSEUM',3.486,2.369,4.238,.833,PINE,SUN)
        for i in range(24):
            self.rect(-3.041+i*.265,3.924,2.332,.133,.21,CREAM)
        for s in (-1,1):
            x=2.006*s
            self.column(2.956*s,3.138,2.285,MILK,'E3A663')
            self.column(1.011*s,3.138,2.285,MILK,'E3A663')
            self.b(x,1.772,2.034,1.414,1.978,.18,WOOD)
            self.rect(x,1.772,2.139,1.304,1.846,GOLD)
            self.rect(x,1.772,2.15,1.156,1.678,MILK)
            self.rect(x,1.772,2.167,1.029,1.54,'74CABB' if s<0 else 'F4735D')
            self.oval(x-.178*s,2.128,2.184,.185,.185,SUN,12)
            self.face((x,1.431,2.194),[(-.514,-.422),(.514,-.422),(.159*s,.628)],TEAL if s<0 else '874562')
            self.face((x,1.431,2.206),[(-.514,-.422),(.514,-.422),(-.318*s,.297)],PINE if s<0 else WOOD)
            self.rect(x,.591,2.027,.746,.183,GOLD)

    def station(self):
        self.shell(3.67,'78B9BD',NAVY,MILK)
        self.roof(3.67,1.528,SLATE,.473,ribs=9)
        self.door(TEAL,MILK)
        for s in (-1,1):
            x=1.989*s
            self.bay(x,1.547,1.867,1.648,CREAM,arch=.378,split=2)
            self.post(3.021*s,1.364,2.696,.078,2.728,NAVY,8)
            self.post(3.021*s,.216,2.696,.115,.432,BLUE,8)
            self.rod((3.021*s,2.123,2.696),(2.42*s,2.634,2.696),.056,NAVY,5)
            self.lantern(s*1.037,2.119)
            self.rect(2.521*s,3.164,2.011,1.024,.086,CREAM)
        self.b(0,2.661,2.381,6.539,.173,.933,NAVY)
        self.b(0,2.784,2.363,6.648,.104,.998,GOLD)
        self.b(0,2.621,2.846,6.594,.063,.068,SUN)
        self.sign('STATION',3.234,2.079,4.174,.784,NAVY,CREAM)
        self.b(0,4.355,1.019,2.159,1.902,1.992,MILK)
        self.gable(0,5.275,2.202,-.182,1.31,.873,CREAM,SLATE)
        self.clock(0,4.502,2.104,.739)
        self.b(0,5.296,2.121,2.382,.145,.182,BLUE)
        for s in (-1,1):
            self.b(1.002*s,4.461,2.031,.149,1.675,.175,BLUE)
        self.b(-2.041,.471,2.342,1.454,.149,.472,OAK)
        self.b(-2.041,.853,2.155,1.454,.314,.082,'CE7640')
        for x in (-2.577,-1.504):
            self.b(x,.471,2.188,.082,.941,.094,INK)
            self.b(x,.194,2.493,.082,.387,.094,INK)
        self.post(2.21,.792,2.476,.054,1.584,INK,6)
        self.dot(2.21,1.765,2.476,.391,BLUE,.121)
        self.rect(2.21,1.799,2.558,.424,.402,MILK,.053)
        self.rect(2.21,1.829,2.576,.339,.189,BLUE,.018)
        for x in (2.068,2.351):
            self.oval(x,1.61,2.572,.052,.072,NAVY,8)


def build(name):
    if name not in NAMES:
        raise ValueError('Unknown town building ' + name)
    house=House()
    getattr(house,'postoffice' if name=='post' else name)()
    return house.m


if __name__ == '__main__':
    for name in NAMES:
        model=build(name)
        print(name,model.save(name))

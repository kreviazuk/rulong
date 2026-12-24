"""Interactive breakfast kitchen for Maple Bay. Run python3 -B art/kitchen.py.
The fridge door is a separate left-hinged model facing +Z. Place it at HINGE
and turn it around Y by -90 degrees to open. MEAL is the plate's base point.
"""
from math import pi, cos, sin
from interiors import (Interior, PAPER, HONEY, CORAL, RUBY, IRON, LAGOON, COCOA, SAND,
                       MILK, CREAM, WOOD, OAK, GOLD, SUN, RED, NAVY, INK, SKY, PINE,
                       TEAL, MINT, LEAF, LIME, tint)

HINGE=(-4.84,0,-1.78)
BOARD=(-.50,1.12,-1.96)
PAN=(2.77,1.27,-2.05)
SINK=(3.91,1.04,1.46)
MEAL=(-3.55,.846,1.93)
CHERRY='D53F38'
APRON='479B89'
WALNUT='864238'
STEEL='BCCDD0'
GLASS='C6ECE3'
BERRY='994057'
SALMON='F57C57'


class Kitchen(Interior):
    def box(self,x,y,z,w,h,d,c,k=.03,rot=0):
        self.m.box((x,y,z),(w,h,d),c,bevel=k,rot=(0,rot,0))

    def fruit(self,x,y,z,r,c):
        self.m.ball((x,y+r*.81,z),(r,r*.9,r),c,8,4)
        self.rod((x,y+r*1.56,z),(x+.03,y+r*2.07,z),.014,WOOD,5)
        self.m.ball((x-.048,y+r*1.8,z),(.077,.021,.039),LIME,5,3,(0,-10,-31))

    def bottle(self,x,y,z,r,h,body,band,cap):
        self.post(x,y+h*.307,z,r,h*.614,body,9)
        self.post(x,y+h*.692,z,r,h*.158,body,9,r*.455)
        self.post(x,y+h*.854,z,r*.455,h*.173,body,9)
        self.post(x,y+h*.948,z,r*.58,h*.104,cap,9)
        self.post(x,y+h*.332,z,r*1.031,h*.261,band,9)

    def cabinet(self,x,front,w,d,n,c=APRON):
        z=front-d/2
        self.b(x,.435,z,w,.868,d,tint(c,.73))
        self.b(x,.089,z+.012,w+.04,.174,d+.06,tint(PINE,.92))
        size=w/n
        for k in range(n):
            u=x+(k-(n-1)*.5)*size
            self.b(u,.51,front+.032,size-.027,.701,.062,c)
            self.rect(u,.504,front+.07,size-.199,.528,tint(c,.785),.042)
            self.rect(u,.509,front+.081,size-.213,.483,tint(c,1.061),.031)
            self.dot(u,.687,front+.103,.057,GOLD,.072,8)
        self.b(x,.907,z,w+.05,.112,d+.134,WALNUT)

    def fridge(self):
        x=-3.76
        self.b(x,.108,-2.68,2.019,.215,1.599,WALNUT)
        self.box(x,1.64,-3.417,2.146,2.994,.319,CHERRY,.097)
        self.b(x,1.62,-3.221,1.986,2.833,.127,'89BCC6')
        for s in (-1,1):
            self.box(x+1.006*s,1.653,-2.584,.142,2.961,1.583,CHERRY,.048)
            self.b(x+.932*s,1.62,-2.57,.038,2.716,1.454,GLASS)
        for y in (.201,3.077):
            self.box(x,y,-2.653,2.154,.17,1.702,CHERRY,.044)
            self.b(x,y,-1.813,1.971,.073,.036,MILK)
        for y in (.342,1.055,1.786,2.491):
            self.b(x,y-.046,-2.546,1.91,.084,1.167,'D9F8F2')
            self.b(x,y-.042,-1.968,1.911,.105,.065,LAGOON)
        # Stock near the front, so the food stays visible from a high camera.
        for j in range(6):
            self.fruit(x-.72+j*.285,.342,-2.154+(j%2)*.024,.16,(RED,LIME,GOLD)[j%3])
        self.box(x,.427,-1.945,1.801,.184,.081,TEAL)
        self.rect(x,.426,-1.899,.55,.071,GLASS,.02)
        for j in range(4):
            self.bottle(x-.705+j*.358,1.055,-2.163,.151,.573 if j<2 else .47,
                        MILK if j<2 else GOLD,('427BB5',SKY,CREAM,RED)[j],CHERRY)
        self.bottle(x+.687,1.055,-2.174,.117,.557,MINT,MILK,LEAF)
        self.b(x-.348,1.841,-2.166,.991,.11,.365,HONEY)
        for j in range(4):
            self.m.ball((x-.707+j*.236,1.952,-2.131),(.105,.163,.113),PAPER,7,4)
        for k in range(2):
            u=x+.377+k*.342
            self.post(u,1.952,-2.155,.144,.332,(BERRY,SALMON)[k],9)
            self.post(u,1.996,-2.155,.148,.124,CREAM,9)
            self.post(u,2.137,-2.155,.158,.071,SUN,9)
        for j in range(3):
            u=x-.583+.571*j
            self.box(u,2.594,-2.182,.496,.209,.436,(LEAF,'CC654E','F1A748')[j])
            self.b(u,2.722,-2.182,.509,.052,.458,PAPER)
            self.rect(u,2.599,-1.96,.322,.086,MILK,.015)
        for y in (.40,2.82):self.post(HINGE[0],y,HINGE[2],.066,.224,STEEL,8)

    def door(self):
        # All parts are local to the hinge. The inside liner clears the front of the wire shelves.
        self.box(1.08,1.651,.072,2.16,3.008,.168,RUBY,.046)
        self.box(1.08,1.222,.137,2.136,2.126,.243,CHERRY,.088)
        self.box(1.08,2.737,.137,2.136,.831,.243,'EB513C',.086)
        self.box(1.08,1.647,-.018,1.903,2.789,.032,GLASS,.013)
        self.box(1.08,1.647,-.041,1.797,2.697,.022,PAPER,.009)
        for y in (.426,1.277,2.176):
            self.box(1.08,y,-.089,1.69,.144,.106,LAGOON,.021)
            self.b(1.08,y+.074,-.098,1.699,.048,.108,GLASS)
            for n in range(4):
                u=.468+.402*n
                c=(RED,GOLD,LEAF,'437895')[n]
                self.box(u,y+.319,-.088,.289,.396,.067,c,.028)
                self.b(u,y+.525,-.088,.177,.043,.065,PINE)
                self.b(u,y+.334,-.122,.233,.131,.018,CREAM)
        self.b(1.08,2.302,.206,2.045,.04,.042,STEEL)
        for y in (1.544,2.66):
            self.box(1.653,y,.349,.592,.098,.115,STEEL,.032)
            self.b(1.876,y,.273,.206,.136,.122,IRON)
            self.b(1.645,y+.047,.374,.53,.022,.059,PAPER)
        # Chrome badge and a child's drawing pinned under a button magnet.
        self.oval(.498,2.765,.269,.248,.16,CREAM,12)
        self.oval(.498,2.765,.279,.217,.131,TEAL,12)
        for ang in (0,60,120):self.b(.498,2.765,.291,.033,.199,.017,CREAM,ang)
        self.rect(.738,1.516,.266,.827,.90,CREAM,.021)
        self.rect(.739,1.559,.275,.723,.694,'8CE1E8')
        self.rect(.739,1.325,.283,.723,.222,'A4C757')
        self.rect(.719,1.474,.292,.373,.327,MILK)
        self.face((.72,1.588,.299),[(-.264,0),(.264,0),(0,.231)],RED)
        self.rect(.737,1.42,.31,.114,.207,TEAL)
        self.oval(.958,1.772,.294,.084,.084,SUN,8)
        self.dot(.742,1.959,.317,.103,MINT,.09,8)
        self.b(1.576,.886,.268,.587,.63,.031,SUN,-7)
        for j in range(3):
            self.b(1.573-j*.017,.999-.114*j,.288,.399-.054*j,.035,.023,OAK,-7)
        self.dot(1.612,1.168,.308,.079,PINE,.071,8)
        self.oval(.434,.664,.266,.114,.114,SUN,8)
        self.oval(.434,.664,.272,.052,.052,OAK,8)

    def cutting_station(self):
        self.cabinet(-.583,-1.247,3.76,2.153,4)
        self.box(-.582,.994,-2.32,3.88,.098,2.272,CREAM,.031)
        x,y,z=BOARD
        self.box(x,y-.039,z,1.545,.078,.881,HONEY,.03)
        self.box(x-.855,y-.039,z,.318,.078,.294,HONEY,.027)
        self.post(x-.941,y+.004,z,.05,.011,WOOD,8)
        for side in (-1,1):self.patch(x+side*.641,y+.004,z,.027,.856,OAK)
        # Knife parked to the right of the board.
        self.b(x+.962,1.068,z-.116,.176,.041,.512,STEEL)
        self.b(x+1.035,1.084,z+.273,.061,.052,.427,NAVY)
        self.b(x+1.041,1.063,z-.131,.025,.05,.539,IRON)
        self.post(-1.941,1.142,-2.687,.318,.198,TEAL,10,.412)
        self.post(-1.941,1.248,-2.687,.419,.048,MILK,10)
        for j in range(3):self.fruit(-2.129+.191*j,1.253,-2.672+(.087 if j==1 else -.049),.144,(RED,GOLD,LIME)[j])
        self.bottle(.627,1.043,-2.96,.135,.56,LEAF,CREAM,GOLD)
        self.bottle(.974,1.043,-2.789,.122,.432,CHERRY,MILK,RED)
        self.plant(-1.961,-1.737,.741,1.048,TEAL)
        self.window(-.533,2.927)
        # Scalloped harvest-coloured curtain, with a sunny windowsill.
        self.b(-.533,3.317,-3.597,3.496,.09,.151,WALNUT)
        for i in range(9):
            u=-.533+.345*(i-4)
            c=(CORAL,MILK)[i%2]
            self.b(u,3.137,-3.471,.347,.284,.118,c)
            self.oval(u,2.99,-3.408,.175,.144,c,10)
        self.b(-.533,1.232,-3.558,3.282,.122,.384,OAK)
        for u,c in ((-1.801,'D65D49'),(.639,'288E70')):
            self.plant(u,-3.475,.726,1.278,c,(SUN,MILK,GOLD))
        self.rug(-.49,-.599,2.953,.938,TEAL,SAND,False)
        for i in range(-3,4):self.patch(-.49+.363*i,.032,-.599,.106,.705,tint(TEAL,1.177))

    def cooker(self):
        x,y,z=PAN
        self.cabinet(3.158,-1.247,3.679,2.153,4)
        self.box(3.158,.994,-2.32,3.769,.098,2.272,CREAM,.031)
        self.b(x,.617,-1.189,2.076,.843,.228,INK)
        self.box(x,.494,-1.03,1.729,.499,.104,'38556B',.043)
        self.rect(x,.502,-.965,1.572,.367,'233445',.053)
        self.rect(x,.51,-.957,1.266,.045,'445D65')
        self.b(x,.826,-1.038,1.765,.062,.162,STEEL)
        self.b(x,.974,-1.031,2.009,.215,.13,CHERRY)
        for i in range(4):
            self.dot(x-.723+.481*i,.974,-.945,.076,CREAM,.082,8)
            self.rect(x-.723+.481*i,.996,-.896,.029,.065,INK)
        self.box(x,1.062,z,2.147,.081,1.558,INK,.034)
        for i in (-1,1):
            self.post(x+.652*i,1.122,z-.41,.251,.036,IRON,10)
            self.post(x+.652*i,1.144,z-.41,.192,.016,NAVY,10)
        self.post(x,1.119,z,.558,.049,GOLD,14)
        self.post(x,1.196,z,.394,.114,CHERRY,16,.511)
        self.post(x,1.259,z,.515,.014,INK,16)
        self.post(x,1.265,z,.453,.010,'594641',16)
        for i in range(16):
            a=i*pi/8
            self.rod((x+.51*cos(a),1.265,z+.51*sin(a)),(x+.51*cos(a+pi/8),1.265,z+.51*sin(a+pi/8)),.031,STEEL,5)
        self.rod((x+.457,1.216,z+.056),(x+.986,1.377,z+.277),.079,WOOD,7)
        self.rod((x+.461,1.217,z+.056),(x+.632,1.269,z+.13),.088,STEEL,7)
        self.post(4.486,1.288,-2.352,.226,.479,GOLD,10,.263)
        self.post(4.486,1.514,-2.352,.27,.066,CREAM,10)
        for j in (-1,0,1):
            u=4.484+j*.198
            self.rod((4.486+.054*j,1.373,-2.352),(u,1.93-.11*abs(j),-2.352),.037,OAK)
            self.oval(u,1.94-.11*abs(j),-2.353,.083,.137,HONEY,8,-21*j)
        # Backsplash and enamel extractor hood.
        self.b(x,1.753,-3.664,2.77,1.49,.08,PINE)
        for i in range(7):
            for j in range(4):
                self.rect(x+(i-3)*.393,1.238+j*.344,-3.614,.375,.328,('77C9B4','A2D5BC')[(i+j)%2],.015)
        self.b(x,3.151,-3.448,1.103,1.023,.595,APRON)
        self.box(x,2.793,-3.242,1.767,.471,.838,TEAL,.078)
        self.box(x,2.579,-3.21,2.407,.255,1.115,PINE,.075)
        self.b(x,2.489,-2.659,2.218,.069,.143,GOLD)
        for i in range(3):self.dot(x+.548+.15*i,2.636,-2.647,.046,(RED,CREAM,MINT)[i],.044,7)
        # Kitchen clock.
        self.dot(4.616,2.773,-3.536,.527,OAK,.152,16)
        self.dot(4.616,2.773,-3.449,.452,CREAM,.059,16)
        for i in range(4):
            a=i*pi*.5
            self.oval(4.616+.353*cos(a),2.773+.353*sin(a),-3.409,.038,.038,TEAL,6)
        self.rod((4.616,2.773,-3.387),(4.616,3.05,-3.387),.026,NAVY)
        self.rod((4.616,2.773,-3.387),(4.441,2.649,-3.387),.033,CHERRY)

    def washbasin(self):
        x,y,z=SINK
        self.cabinet(x,z+.639,2.004,1.278,2,LAGOON)
        self.box(x,.981,z,2.12,.118,1.44,MILK,.048)
        self.b(x,.773,z+.714,1.511,.468,.157,MILK)
        self.box(x,1.054,z+.047,1.617,.061,.949,STEEL)
        self.box(x,1.081,z+.047,1.425,.031,.812,'438799')
        self.patch(x,1.099,z+.053,1.31,.678,'62C8D0')
        self.patch(x-.353,1.103,z-.122,.346,.044,GLASS)
        self.patch(x+.283,1.103,z+.238,.458,.048,GLASS)
        self.post(x,1.088,z-.555,.136,.095,IRON,10)
        pts=[(x,1.12,z-.555),(x,1.557,z-.555),(x,1.665,z-.453),(x,1.694,z-.263),
             (x,1.663,z-.098),(x,1.552,z-.028),(x,1.462,z-.028)]
        for a,b in zip(pts,pts[1:]):self.rod(a,b,.062,STEEL,8)
        self.post(x,1.457,z-.028,.076,.073,IRON,8)
        for j in (-1,1):
            self.post(x+j*.293,1.142,z-.571,.074,.187,STEEL,8)
            self.post(x+j*.293,1.237,z-.571,.087,.042,CHERRY if j==-1 else SKY,8)
        self.bottle(x+.877,y,z-.35,.113,.426,TEAL,CREAM,INK)
        self.b(x+.814,y+.451,z-.35,.224,.042,.072,INK)
        self.box(x-.889,y+.067,z+.243,.237,.127,.421,GOLD)
        self.b(x-.889,y+.138,z+.243,.219,.029,.399,LEAF)
        self.rug(3.897,2.803,2.122,.877,CORAL,CREAM,False)
        self.plant(4.756,-.382,1.357,c=CREAM)

    def table(self):
        x,y,z=MEAL
        y-=.006  # top of tabletop, with allowance for the cloth.
        self.rug(x,z,2.797,2.488,'D0644A',SAND)
        self.desk(x,z,2.3,1.72,y,WALNUT,HONEY)
        self.patch(x,y+.003,z,1.031,1.721,'ED8968')
        self.b(x,.645,z+.87,1.031,.398,.026,'EC7F54')
        for sign in (-1,1):
            self.b(x+.429*sign,.645,z+.886,.044,.398,.008,CREAM)
            self.patch(x+.429*sign,y+.005,z,.044,1.721,CREAM)
            # Two woven place settings and mugs at opposite corners.
            u=x+sign*.829
            self.patch(u,y+.005,z,.39,1.041,CREAM)
            self.patch(u,y+.007,z,.329,.969,'EAAD64')
            self.rod((u,y+.033,z+.389*sign),(u,y+.033,z-.243*sign),.024,STEEL,6)
            self.m.ball((u,y+.041,z-.258*sign),(.081,.027,.132),STEEL,8,3)
            u=x+.75*sign
            v=z+.623*sign
            self.post(u,y+.129,v,.113,.258,(TEAL if sign>0 else CHERRY),10,.142)
            self.post(u,y+.258,v,.143,.018,MILK,10)
            self.post(u,y+.269,v,.111,.009,WOOD,10)
            self.b(u+sign*.164,y+.132,v,.059,.146,.057,CREAM)
            for h in (.069,.195):self.b(u+sign*.142,y+h,v,.099,.038,.049,CREAM)
        # Low bench, kept clear of the swinging door and actor path.
        self.bench(x,.485,1.664,APRON,WALNUT)
        self.plant(-4.988,3.242,1.033,c=TEAL,blooms=(MILK,SUN,MILK))

    def plate(self):
        self.post(0,.034,0,.438,.063,TEAL,20,.521)
        self.post(0,.091,0,.519,.058,CREAM,20,.641)
        self.post(0,.126,0,.646,.023,TEAL,20)
        self.post(0,.138,0,.601,.024,MILK,20)
        self.post(0,.153,0,.508,.012,SAND,20)
        self.post(0,.16,0,.489,.008,'FFF1D8',20)

    def breakfast(self):
        self.plate()
        # Egg-soaked toast, two browned edges, butter and warm maple syrup.
        for x,y,z,rot in [(-.066,.216,.031,19),(-.081,.315,-.043,-8)]:
            self.box(x,y,z,.590,.105,.536,'B15D2E',.041,rot)
            self.box(x,y+.052,z,.523,.018,.468,'DC8732',.008,rot)
            self.box(x,y+.062,z,.438,.009,.399,'F9AE43',.004,rot)
        for x,z,r in ((-.10,-.09,.142),(-.020,-.021,.123),(-.154,.045,.074),
                      (-.23,.079,.05),(-.034,.106,.077),(.053,.055,.066)):
            self.post(x,.385,z,r,.012,'B8551F',10)
        self.box(-.084,.414,-.044,.189,.071,.177,SUN,.017,19)
        self.box(-.081,.451,-.038,.128,.013,.117,CREAM,.005,19)
        # Red strawberries with pointed ends, and a handful of blueberries.
        for i in range(2):
            x,z=(.325,-.141) if i else (.302,.075)
            self.post(x,.285,z,.037,.167,CHERRY,8,.111)
            self.m.ball((x,.362,z),(.113,.049,.115),RED,8,4)
            for j in range(3):
                a=j*2*pi/3
                self.m.ball((x+.036*cos(a),.409,z+.036*sin(a)),
                            (.072,.016,.022),LIME if j==0 else LEAF,6,3,(0,-120*j,0))
            for j in (-1,0,1):
                self.m.ball((x+.058*j,.323+.023*abs(j),z+.091-.012*abs(j)),.011,SUN,5,3)
        for i,(x,z) in enumerate([(.149,.338),(.266,.276),(.352,.232),(.233,.357)]):
            self.m.ball((x,.222,z),(.066,.062,.069),'4F5381' if i%2 else '374165',7,4)
            self.post(x,.282,z,.022,.009,NAVY,5)
        for ang in (-24,33):
            self.m.ball((.119,.226,.302),(.1,.019,.044),LIME if ang>0 else LEAF,6,3,(0,ang,0))

    def build(self):
        self.room('FFE4AD',OAK,SAND,'F5CD8F','E9AF6E')
        self.fridge()
        self.cutting_station()
        self.cooker()
        self.table()
        self.washbasin()


if __name__=='__main__':
    for name,method in [('kitchen','build'),('fridge_door','door'),('plate','plate'),('meal','breakfast')]:
        room=Kitchen()
        getattr(room,method)()
        print(name,room.m.save(name))

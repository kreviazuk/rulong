"""Expanded indoor walks. Keep the original northern furnishings and counter
coordinates so that an errand still looks familiar after a visit. Units: m."""
from math import sin, cos, pi
from interiors import (Interior, NAMES, tint, WOOD, OAK, GOLD, SUN, MILK, CREAM,
                       RED, RUBY, BLUE, SKY, PINE, TEAL, MINT, LEAF, LIME,
                       INK, NAVY, IRON, COCOA, PAPER, LAGOON, HONEY, GOODS, CORAL, SAND)


class Hall(Interior):
    def __init__(self, number):
        super().__init__()
        self.number = number
        self.stops = []

    def stop(self, box, stand, en, zh, line, cn):
        self.stops.append(dict(box=list(box), stand=list(stand), en=en, zh=zh,
                               line=line, cn=cn))

    def room(self, wall, wood, accent, floor, tile=None, cap=CREAM):
        self.wood = wood
        self.accent = accent
        self.floor = floor
        self.b(0,-.205,2,17.4,.28,12,tint(wood,.74))
        self.b(0,-.063,2,17.4,.113,12,tint(floor,.77))
        # Painted inlay borders around the parquet or checkerboard field.
        for row in range(12 if tile else 24):
            depth = 1 if tile else .5
            width = .96 if tile else 2.42
            z = -4+(row+.5)*depth
            for col in range(-11,12):
                x = (col + (.5 if tile else (.32*row)%1))*width
                left,right=max(-8.68,x-width*.5),min(8.68,x+width*.5-.012)
                if right<=left:continue
                tone = (tile, floor)[(row+col)%2] if tile else tint(floor,(.94,1,.925,.982)[(row+3*col)%4])
                self.patch((left+right)*.5,0,z,right-left,depth-.011,tone)
        for s in (-1,1):
            self.patch(s*8.28,.006,2,.092,11.9,wood)
            self.patch(s*8.12,.006,2,.052,11.9,accent)
        # Continue the original wall mouldings across the two additional bays.
        self.b(0,1.89,-3.925,17.4,3.78,.15,wall)
        self.b(0,.55,-3.825,17.31,1.09,.10,wood)
        for y,h,c in [(.105,.21,tint(wood,.72)),(1.128,.11,accent),(3.53,.13,cap),(3.72,.17,wood)]:
            self.b(0,y,-3.806,17.36,h,.21,c)
        for j in range(-13,14):
            self.b(.638*j,.598,-3.756,.061,.935,.051,tint(wood,1.11))
        for s in (-1,1):
            self.b(s*8.60,1.9,-1.88,.17,3.80,4.22,wall)
            self.b(s*8.6,3.75,-1.88,.20,.17,4.22,wood)
            self.b(s*8.55,.54,-1.88,.18,1.08,4.22,wood)
            self.b(s*8.57,.25,4.10,.18,.5,7.8,wall)
            self.b(s*8.56,.533,4.10,.216,.091,7.8,wood)
            self.pane(s*8.50,2.27,-1.94,2.57,1.93,cap,side=1 if s<0 else 3,split=2)
            self.b(s*8.38,1.25,-1.94,.34,.14,2.7,wood)
            for z in (.18,3.92,7.84):
                self.b(s*8.55,.357,z,.253,.714,.26,wood)
                self.b(s*8.55,.717,z,.288,.083,.28,accent)
            self.b(s*5.39,1.85,-3.697,.124,3.65,.156,wood)
            # Warm brass sconces, glass diffusers and picture rail.
            self.b(s*5.39,2.97,-3.48,.126,.108,.398,WOOD)
            self.post(s*5.39,2.74,-3.28,.143,.392,'ffdb82',9,.126)
            for y in (2.53,2.96):
                self.post(s*5.39,y,-3.28,.166,.062,GOLD,9)
            self.plant(s*7.89,-1.30,1.66,c=cap)
        self.window(-6.91,2.26,wood)
        self.bench(-6.85,-2.86,2.22,wood,INK)
        name = {1:'BAYVIEW',3:'HARBOR INN',5:'CLINIC',6:'OAK SCHOOL',
                7:'GARAGE',8:'BAY BANK',9:'LIBRARY',11:'PANTRY',12:'POST',13:'GALLERY',14:'BAY STATION'}[self.number]
        self.board(6.91,2.911,2.68,.91,INK,accent)
        self.type(name,6.91,2.91,-3.611,min(.39,2.84/len(name)),MILK)
        kind={1:'books',3:'mail',5:'medicine',6:'books',7:'food',8:'books',9:'books',
              11:'food',12:'mail',13:'books',14:'food'}[self.number]
        self.shelf(6.91,0,-3.17,2.45,3,kind,wood,.58)
        self.bouquet(6.91,1.88,-3.16,.52,cap,(GOLD,CORAL,MILK))
        self.rug(0,6.76,3.49,1.78,wood,cap)
        for s in (-1,1):
            for j in range(4):
                self.patch(s*(.24+j*.29),.032,6.76,.13,.23,accent)
        self.patch(0,.013,7.927,17.32,.131,tint(wood,.85))

    def island(self,x,z,w,d,h=.77):
        self.patch(x,.006,z,w+.14,d+.12,tint(self.floor,.77))
        self.b(x,h*.47,z,w-.23,h*.92,d-.16,self.wood)
        self.b(x,.122,z,w-.124,.14,d-.1,INK)
        self.b(x,h-.142,z,w-.08,.073,d-.068,self.accent)
        self.m.box((x,h-.043,z),(w,.086,d),SAND,bevel=.019)
        for k in (-1,1):
            self.rect(x+k*w*.23,h*.52,z+d*.5-.064,w*.39,h*.41,tint(self.wood,1.18),.043)
            self.oval(x+k*w*.23,h*.62,z+d*.5-.05,.068,.033,GOLD,7)

    def globe(self,x,y,z):
        self.post(x,y+.052,z,.31,.104,WOOD)
        self.post(x,y+.28,z,.051,.54,GOLD)
        ctr=y+.73
        self.m.ball((x,ctr,z),.48,'3d99bd',16,9)
        for u,v,a,b in [(-.21,.13,.164,.141),(-.13,-.07,.102,.146),(.15,.23,.154,.102),(.16,-.17,.086,.062)]:
            self.m.ball((x+u,ctr+v,z+.383),(a,b,.092),LIME,7,4)
        for i in range(20):
            def arc(t):
                return (x+.56*cos(t),ctr+.56*sin(t),z)
            self.rod(arc(i*pi/10),arc((i+1)*pi/10),.024,GOLD)

    def home_walk(self):
        self.island(-4.64,5.61,3.42,1.25)
        for i,shade in enumerate((MILK,TEAL,CORAL,INK)):
            self.plant(-5.81+i*.78,5.60,.86+.19*((i+1)%3),.77,shade,(CORAL,SUN,MILK) if i%2 else None)
        self.stop((-4.64,5.61,3.52,1.32,2.05),(-4.64,6.99),'Window garden','Window garden',
                  'The pots get plenty of morning light.','Pots · plenty · light')
        x,z=4.05,5.24
        self.island(x,z,3.58,1.13)
        for side in (-1,1):
            px=x+1.29*side
            self.b(px,1.235,z,.77,.93,.74,WOOD)
            self.rect(px,1.235,z+.38,.67,.83,INK)
            for y,r in ((1.09,.218),(1.489,.115)):
                self.dot(px,y,z+.40,r,GOLD,.038)
                self.dot(px,y,z+.425,r*.65,NAVY,.028)
        self.b(x,.85,z,1.54,.16,.94,INK)
        self.post(x-.182,.947,z,.444,.043,NAVY,22)
        self.post(x-.182,.979,z,.167,.022,CORAL,16)
        self.rod((x+.56,.998,z-.29),(x+.214,1.002,z+.138),.033,GOLD)
        self.stop((x,z,3.60,1.18,1.72),(x,6.62),'Record player','Record player',
                  'Could you put on a record?','Put · record')

    def inn_walk(self):
        x,z=-4.56,5.29
        self.b(x,.284,z,2.71,.185,1.09,GOLD)
        self.b(x,.387,z,2.65,.059,1.04,RUBY)
        for side in (-1,1):
            for depth in (-.37,.37):
                self.dot(x+side*1.078,.153,z+depth,.149,INK,.129)
            self.post(x+side*1.22,1.084,z,.058,1.463,GOLD)
            self.rod((x+side*1.22,1.816,z),(x+side*.817,2.153,z),.061,GOLD,8)
            u=x+side*.57
            h=.86 if side==1 else 1.23
            self.m.box((u,.42+h/2,z),(1.,h,.723),BLUE if side<0 else TEAL,bevel=.089)
            for dx in (-.32,.32):self.b(u+dx,.42+h/2,z,.067,h+.013,.734,HONEY)
            self.b(u,.495+h,z,.351,.148,.106,INK)
            self.rect(u,.67+h*.5,z+.374,.271,.16,PAPER)
        self.b(x,2.153,z,1.69,.109,.109,GOLD)
        self.stop((x,z,2.76,1.15,2.24),(x,6.65),'Luggage cart','Luggage cart',
                  'Can I leave my bags here after checkout?','Leave · bags · checkout')
        x,z=5.47,5.13
        self.island(x,z,3.17,1.19)
        for j in range(2):
            u=x-.91+j*.69
            self.post(u,1.16,z,.297,.78,IRON if j else WOOD)
            self.post(u,1.55,z,.307,.072,GOLD)
            self.post(u,1.447,z+.281,.064,.203,INK)
        for k in range(6):
            u=x+.42+.30*(k%3)
            self.post(u,.9,z-.19+.379*(k//3),.10,.251,MILK,9,.135)
            self.post(u,1.024,z-.19+.379*(k//3),.106,.01,COCOA,9)
        self.stop((x,z,3.24,1.24,1.63),(x,6.49),'Tea station','Tea station',
                  'Is there any tea left in this pot?','Any · tea · pot')
        self.game_lounge(6.73,1.65)

    def game_lounge(self,x,z):
        # Tuck the board behind the tea station, leaving the side aisle open.
        self.rug(x,z,3.04,3.03,TEAL,CREAM)
        rear=z-1.33
        self.b(x,.417,rear,2.66,.82,.102,WOOD)
        for j in range(-7,8):
            self.b(x+j*.17,.424,rear+.066,.127,.68,.047,OAK)
        self.m.box((x,.856,rear),(2.75,.091,.14),HONEY,bevel=.022)
        for side in (-1,1):
            u=x+side*1.19
            self.post(u,1.06,rear,.054,.36,WOOD)
            self.post(u,1.39,rear,.135,.359,'FFE284',12,.098)
            for y,r in ((1.215,.148),(1.578,.107)):
                self.post(u,y,rear,r,.055,GOLD)
        self.board(x,1.31,2.04,.89,PINE,HONEY,rear+.064)
        self.type('GAMES',x,1.32,rear+.13,.308,CREAM)
        for side,stone in ((-1,INK),(1,MILK)):
            self.dot(x+side*.785,1.32,rear+.118,.102,stone)

        # Room for four, with two colours of stitched cushions.
        for dx,dz,shade in [(-1.098,0,RUBY),(1.098,0,RUBY),(0,-.963,PINE),(0,.963,PINE)]:
            u,v=x+dx,z+dz
            self.post(u,.055,v,.204,.054,WOOD)
            self.post(u,.211,v,.122,.288,OAK,10,.089)
            self.post(u,.338,v,.154,.056,HONEY)
            self.post(u,.394,v,.257,.087,WOOD,14)
            self.post(u,.463,v,.26,.078,shade,14)
            self.post(u,.509,v,.247,.026,CREAM,14)
            self.post(u,.531,v,.222,.041,shade,14,.196)
            self.post(u,.553,v,.037,.009,GOLD)
        for side in (-1,1):
            for end in (-1,1):
                u,v=x+side*.667,z+end*.467
                self.post(u,.394,v,.06,.734,WOOD,8,.093)
                self.post(u,.115,v,.073,.053,GOLD,8)
        self.b(x,.702,z,1.498,.144,1.124,OAK)
        self.m.box((x,.796,z),(1.706,.121,1.318),HONEY,bevel=.029)
        self.patch(x,.86,z,1.616,1.239,PINE)
        self.b(x,.898,z,1.159,.073,1.159,SAND)
        for i in range(-7,8):
            self.patch(x+i*.075,.936,z,.009,1.058,WOOD)
            self.patch(x,.936,z+i*.075,1.058,.009,WOOD)
        for dx,dz in [(0,0),(-4,-4),(4,-4),(-4,4),(4,4)]:
            self.post(x+dx*.075,.938,z+dz*.075,.016,.004,WOOD,8)
        # A game in progress, with bowls of spare stones and ivory dice.
        moves=[(0,0),(1,1),(-1,-1),(-1,1),(-2,-2),(-3,-3),(1,-1),(0,-1),
               (2,-2),(1,0),(2,1),(2,0),(-2,1),(3,0),(4,0),(3,2),(2,3),(-1,2),(-1,3)]
        for i,(dx,dz) in enumerate(moves):
            self.m.ball((x+dx*.075,.948,z+dz*.075),(.036,.019,.036),
                        (INK,MILK)[i%2],sides=8,rings=3)
        for side,stone in ((-1,INK),(1,MILK)):
            u,v=x+side*.693,z+side*.24
            self.post(u,.912,v,.079,.115,WOOD,10,.115)
            self.post(u,.963,v,.118,.022,HONEY)
            self.post(u,.975,v,.098,.006,WOOD)
            for j in range(5):
                a=j*2*pi/5
                self.post(u+.061*cos(a),.987,v+.061*sin(a),.034,.026,stone,8)
            self.post(u,1.003,v,.036,.035,stone,8)
            self.m.box((u,.931,z-side*.24),(.14,.14,.14),MILK,bevel=.01)
            for j in range(-1,2):
                self.post(u+.036*j,1.004,z-side*.24+.036*j,.011,.006,RED,7)
            self.dot(u,.931,z-side*.24+.071,.021,RED,.007)
        self.stop((x,z,2.78,2.8,1.76),(6.5,3.73),'Game lounge','Game lounge',
                  'Would you like to play a game?','Play · game')
        self.stops[-1]['activity']='bay_games'

    def clinic_walk(self):
        x,z=-6.48,3.36
        self.b(x,1.12,z,1.42,2.24,.24,TEAL)
        self.rect(x,1.12,z+.131,1.32,2.13,PAPER)
        for i in range(21):
            self.rect(x-.46,i*.096+.165,z+.139,.326 if i%5==0 else .183,.022,TEAL)
        self.type("CM",x+.228,1.922,z+.15,.21,TEAL)
        for k in range(4):
            self.oval(x+.16,1.51-k*.34,z+.142,.114,.114,(GOLD,MINT,CORAL,TEAL)[k])
        self.m.box((x,.065,z+.543),(1.37,.13,.91),IRON,bevel=.047)
        self.stop((x,z+.43,1.46,1.21,2.27),(x,5.12),'Height chart','Height chart',
                  'How tall am I without my shoes?','Tall · without · shoes')
        x,z=4.74,5.15
        self.island(x,z,3.16,1.22)
        self.b(x-.714,1.155,z,.748,.769,.786,MILK)
        self.rect(x-.714,1.165,z+.399,.592,.516,NAVY)
        self.post(x-.714,1.85,z,.322,.67,SKY,12)
        for y in (1.636,2.043):
            self.post(x-.714,y,z,.34,.081,BLUE,12)
        for side in (-1,1):
            self.post(x-.71+side*.119,1.322,z+.473,.052,.164,RED if side<0 else BLUE)
        for i in range(4):
            self.post(x+.038,.887+i*.075,z,.108,.217,MILK,9,.14)
        self.plant(x+.89,z,.991,.77,TEAL)
        self.stop((x,z,3.25,1.29,2.24),(x,6.59),'Water cooler','Water cooler',
                  'Where can I refill my bottle?','Refill · bottle')

    def school_walk(self):
        x,z=-4.23,5.399
        self.desk(x,z,3.42,1.28)
        self.globe(x-.75,.802,z)
        self.book(x+.57,.803,z+.179,BLUE,True)
        self.book(x+1.23,.803,z-.249,TEAL)
        self.stop((x,z,3.47,1.33,2.12),(x,6.82),'Geography table','Geography table',
                  'Can you find Japan on the globe?','Find · japan · globe')
        x,z=6.66,3.74
        self.painting(x,1.41,2.26,1.46,2,z)
        for side in (-1,1):
            self.rod((x+.83*side,0,z-.16),(x+.36*side,2.29,z-.16),.064,OAK)
        self.b(x,.628,z,2.33,.12,.35,WOOD)
        self.desk(x,z+.634,2.14,.741,.57)
        for k in range(6):
            self.post(x+(k-2.5)*.304,.686,z+.612,.12,.232,GOODS[k])
            self.post(x+(k-2.5)*.304,.808,z+.612,.117,.039,MILK)
        self.stop((x,z+.367,2.4,1.39,2.34),(x,5.55),'Art supplies','Art supplies',
                  'Can I borrow your yellow paint?','Borrow · yellow · paint')

    def garage_walk(self):
        import bicycle
        x,z=-4.48,5.27
        self.island(x,z,3.44,1.47,.43)
        for model,origin in [(bicycle.frame(),(0,0,0)),(bicycle.wheel(),bicycle.REAR),(bicycle.wheel(),bicycle.FRONT)]:
            base=len(self.m.verts)
            self.m.verts.extend((x+1.46*(w+origin[2]),.43+1.46*(v+origin[1]),z-1.46*(u+origin[0]),
                                 nz,ny,-nx,r,g,b)
                                for u,v,w,nx,ny,nz,r,g,b in model.verts)
            self.m.indices.extend(base+i for i in model.indices)
        self.stop((x,z,3.52,1.52,1.97),(x,6.80),'City bike','City bike',
                  'Does the bike come with a basket?','Does · bike · basket')
        x,z=5.53,5.18
        for side in (-1,1):
            self.patch(x+.75*side,.006,z,1.412,1.466,GOLD)
            for j in range(2 if side<0 else 4):
                self.post(x+.75*side,.193+.373*j,z,.61,.363,INK,16)
                self.post(x+.75*side,.197+.373*j,z,.616,.112,NAVY,16)
                self.post(x+.75*side,.376+.373*j,z,.442,.018,IRON,12)
                self.post(x+.75*side,.389+.373*j,z,.28,.023,NAVY,9)
        self.stop((x,z,2.85,1.29,1.55),(x,6.62),'Spare tires','Spare tires',
                  'Do you have a spare tire that fits my car?','Spare · tire · car')

    def bank_walk(self):
        x,z=-6.69,3.48
        self.m.box((x,1.14,z),(1.64,2.28,1.13),NAVY,bevel=.084)
        self.rect(x,1.09,z+.569,1.48,2.08,IRON,.055)
        self.rect(x,1.93,z+.576,1.29,.374,TEAL)
        self.type("ATM",x,1.93,z+.58,.239,MILK)
        self.rect(x,1.413,z+.578,1.15,.581,INK)
        self.rect(x,1.413,z+.589,1.02,.463,SKY)
        for i in range(3):
            self.rect(x-.09,1.52-i*.11,z+.60,.65,.045,PAPER)
        self.b(x,1.014,z+.634,1.31,.119,.43,NAVY)
        for i in range(3):
            for j in range(4):
                self.patch(x+j*.108-.33,1.08,z+.66+i*.066,.087,.048,MILK)
        self.rect(x,.714,z+.58,.83,.106,INK)
        self.stop((x,z+.13,1.69,1.47,2.35),(x,5.11),'Cash machine','Cash machine',
                  'Can I get smaller bills here?','Smaller · bills · here')
        x,z=4.42,5.38
        self.island(x,z,3.52,1.16)
        self.book(x-.94,.773,z,NAVY,True)
        self.post(x-.241,.972,z,.13,.401,TEAL)
        for j in (-1,0,1):
            self.b(x-.24+j*.088,1.216,z,.042,.382,.044,INK,-j*14)
        for j in range(4):
            for k in range(3+j%3):
                self.post(x+.24+j*.36,.811+k*.083,z,.161,.076,GOLD if j%2 else IRON,11)
        self.stop((x,z,3.58,1.21,1.43),(x,6.75),'Deposit slips','Deposit slips',
                  'Could you show me how to fill this out?','Show · fill · out')

    def library_walk(self):
        x,z=-4.62,5.27
        self.shelf(x,0,z,3.42,2,"books",OAK,.65,.825)
        self.book(x-1.06,1.473,z,BLUE)
        self.book(x-1.06,1.622,z,RED)
        self.book(x+.194,1.477,z,TEAL,True)
        self.bouquet(x+1.24,1.477,z,.60,MILK,(SUN,CORAL,RED))
        self.stop((x,z,3.55,1.00,2.15),(x,6.74),'New arrivals','New arrivals',
                  'How long can I keep this book?','Long · keep · book')
        x,z=5.17,5.32
        self.rug(x,z,4.813,2.43,TEAL)
        self.bench(x-.74,z,2.64,TEAL)
        self.desk(x+1.35,z,1.18,1.15,.665)
        self.lamp(x+1.62,z-.165,.987,.674)
        self.book(x+1.05,.672,z+.071)
        self.stop((x-.04,z,4.12,1.26,1.78),(x,6.77),'Reading nook','Reading nook',
                  'Is anyone sitting here?','Anyone · sitting · here')

    def post_walk(self):
        x,z=-5.91,5.131
        self.post(x,.129,z,.657,.23,INK,14)
        self.post(x,1.02,z,.539,1.67,RED,16)
        self.post(x,1.816,z,.613,.151,RUBY,16)
        self.m.ball((x,1.856,z),(.608,.23,.608),RED,16,6)
        self.b(x,1.522,z+.51,.73,.198,.136,RUBY)
        self.rect(x,1.526,z+.582,.602,.103,INK)
        self.b(x,1.154,z+.51,.798,.406,.095,RED)
        self.type('POST',x,1.16,z+.563,.204,MILK)
        self.rect(x,.762,z+.55,.495,.296,MILK)
        for i in range(3):
            self.rect(x,.833-i*.066,z+.56,.32,.024,NAVY)
        self.stop((x,z,1.37,1.37,2.10),(x,6.59),'Street mailbox','Street mailbox',
                  'When is the last collection today?','Last · collection · today')
        x,z=4.51,5.09
        self.island(x,z,3.66,1.37)
        for j in range(3):
            for k in range(4):
                u=x+(k-1.5)*.82
                depth=z+.489-.466*j
                if j:self.b(u,.77+.176*j,depth,.802,.352*j,.26,OAK)
                self.painting(u,1.028+.351*j,.796,.526,j+k,depth)
        self.stop((x,z,3.71,1.44,2.02),(x,6.64),'Postcard stand','Postcard stand',
                  'I want to send this postcard overseas.','Send · postcard · overseas')

    def museum_walk(self):
        x,z=-4.72,5.24
        self.island(x,z,3.17,1.47)
        self.patch(x,.779,z,3.06,1.31,LAGOON)
        for i in range(3):
            self.b(x,.82+i*.082,z,1.67+i*.333,.087,.442+i*.096,(NAVY,RED,MILK)[i])
        self.post(x-.23,1.784,z,.036,1.50,WOOD)
        for side,c in ((-1,MILK),(1,SUN)):
            points=[(x-.23+side*.083,1.23,z),(x-.23+side*(.78 if side<0 else 1.25),1.23,z),
                    (x-.23+side*.083,2.397,z)]
            self.m.tri(*points,c)
            self.m.tri(*points[::-1],c)
        self.m.tri((x-.23,2.518,z),(x-.23,2.29,z),(x+.19,2.45,z),RED)
        self.stop((x,z,3.22,1.49,2.55),(x,6.83),'Model sailboat','Model sailboat',
                  'Look at the tiny flag on the mast.','Look · tiny · mast')
        x,z=5.58,4.58
        self.rug(x,z,3.86,1.49,RUBY,GOLD)
        for side in (-1,1):
            self.b(x+side*1.22,.937,z,.11,1.874,.14,WOOD)
            self.b(x+side*1.22,.105,z,.313,.158,1.037,WOOD)
        self.painting(x,1.54,3.179,1.958,3,z+.244)
        self.stop((x,z,3.22,1.10,2.59),(x,6.08),'Moonlit harbor','Moonlit harbor',
                  'The purple sky makes the water look darker.','Purple · sky · darker')

    def station_walk(self):
        x,z=-6.41,3.417
        self.b(x,1.267,z,2.472,2.534,.956,NAVY)
        for j in range(3):
            for i in range(3):
                u=x+(i-1)*.807
                y=1.255+(j-1)*.828
                self.rect(u,y,z+.487,.76,.772,TEAL if j==1 else LAGOON)
                self.type(str(7-3*j+i),u-.174,y+.121,z+.50,.25,CREAM)
                self.rect(u+.212,y,z+.503,.073,.252,NAVY)
        self.stop((x,z,2.52,1.01,2.56),(x,4.78),'Luggage lockers','Luggage lockers',
                  'Will my suitcase fit in this locker?','Suitcase · fit · locker')
        x,z=4.77,5.30
        self.island(x,z,3.79,1.36)
        for i in range(16):
            self.patch(x+(i-7.5)*.22,.776,z,.106,.976,WOOD)
        for s in (-1,1):
            self.b(x,.802,z+s*.22,3.627,.045,.061,IRON)
            u=x+s*.878
            self.m.box((u,1.274,z),(1.656,.713,.689),MILK,bevel=.097)
            self.b(u,1.113,z,1.667,.124,.703,RED)
            for k in range(4):
                self.rect(u+(k-1.5)*.357,1.385,z+.354,.292,.252,NAVY,.035)
            for k in (-1,1):
                self.dot(u+k*.52,.939,z+.187,.131,INK,.28,9)
        self.stop((x,z,3.83,1.41,1.67),(x,6.95),'Model train','Model train',
                  'Which train goes along the coast?','Train · goes · coast')
        self.stops[-1]['activity']='midnight'

# The three original exhibits per room. The last list, if present, holds
# collision-only furnishings such as pots and queue rails.
NORTH = {
    1: (
        'Lease desk|Lease desk|Is this apartment still available?|Apartment · still · available',
        [(-4.04,.60,2.2,3.11,1.55),(-4.03,3.13),'Bedroom|Bedroom|The blanket is folded at the foot of the bed.|Blanket · folded · bed'],
        [(4.03,.78,2.15,2.58,1.31),(2.06,1.45),'Coffee table|Coffee table|I left my book on the coffee table.|Left · book · table'],
        [(4.58,2.97,1.02,1.03,1.71)]),
    3: (
        'Front desk|Front desk|Do you have a room for tonight?|Room · tonight',
        [(-3.93,.61,2.23,.87,1.25),(-4.87,1.96),'Lobby bench|Lobby bench|Can we wait here until our room is ready?|Wait · here · ready'],
        [(3.51,2.67,1.06,1.06,1.81),(3.51,4.03),'Lobby plants|Lobby plants|Who takes care of all these plants?|Who · takes · plants'],
        [(3.94,.61,2.23,.87,1.25),(-3.51,2.67,1.06,1.06,1.81)]),
    5: (
        'Reception|Reception|I have an appointment at ten.|Appointment · ten',
        [(-3.96,.91,1.89,3.15,1.18),(-3.96,3.44),'Exam table|Exam table|Should I sit on the edge of the table?|Sit · edge · table'],
        [(4.03,1.84,2.26,.86,1.25),(4.03,3.10),'Waiting area|Waiting area|Will someone call my name?|Someone · call · name'],
        [(4.03,-.16,2.26,.86,1.25)]),
    6: (
        "Teacher's desk|Teacher\'s desk|Where should I hand in my homework?|Hand · homework",
        [(-3.97,1.83,1.73,1.54,1.33),(-3.97,3.40),'Open textbook|Open textbook|Which page are we on?|Page'],
        [(3.97,1.83,1.73,1.54,1.33),(3.97,3.40),'Classroom desk|Classroom desk|May I sit next to you?|Sit · next'],
        [(-3.97,-.38,1.73,1.54,1.33),(3.97,-.38,1.73,1.54,1.33)]),
    7: (
        'Repair desk|Repair desk|How long will the repairs take?|Long · repairs',
        [(-4.01,.72,1.94,3.55,1.64),(-4.01,3.48),'Compact car|Compact car|Can I take this car for a test drive?|Car · test · drive'],
        [(4.07,1.50,2.17,1.57,1.63),(4.07,3.29),'Toolbox|Toolbox|Do you have a smaller wrench?|Smaller · wrench'],[]),
    8: (
        'Teller window|Teller window|I would like to make a deposit.|Deposit',
        [(-3.64,-2.84,2.82,2.11,3.05),(-4.04,.46),'Vault door|Vault door|That door looks incredibly heavy.|Door · looks · heavy'],
        [(3.99,-.71,2.26,.86,1.25),(4.06,.58),'Waiting seats|Waiting seats|What number are they calling now?|Number · calling'],
        [(s*x,z,w,d,h) for s in (-1,1) for x,z,w,d,h in [(3.04,1.45,.44,3.16,1.18),(4.24,1.82,1.14,1.14,1.99)]]),
    9: (
        'Loan desk|Loan desk|Can I renew these books?|Renew · these · books',
        [(-4.02,1.12,2.01,3.08,1.63),(-4.02,3.54),'Reading lamp|Reading lamp|Could you turn on the reading lamp?|Turn · reading · lamp'],
        [(4.02,1.12,2.01,3.08,1.63),(4.02,3.54),'Study desk|Study desk|Do I need to reserve this desk?|Reserve · desk'],[]),
    12: (
        'Service counter|Service counter|How much is it to mail this package?|Much · mail · package',
        [(-4.05,1.39,2.16,.95,1.32),(-4.05,2.84),'Parcel stack|Parcel stack|Is my package ready for pickup?|Package · ready · pickup'],
        [(4.02,.29,2.17,1.43,1.63),(2.08,1.24),'Stamping desk|Stamping desk|Could you stamp this for me?|Stamp'],
        [(-4.05,-.65,2.28,1.18,2.50),(4.21,2.51,1.07,1.07,1.92)]),
    13: (
        'Guest book|Guest book|Can I leave a message for the artist?|Leave · message · artist',
        [(-3.98,.54,2.24,2.85,3.24),(-3.98,2.95),'Bronze cat|Bronze cat|The cat looks as if it might jump down.|Cat · looks · down'],
        [(3.98,.54,2.24,2.85,3.24),(3.98,2.95),'Ceramic vase|Ceramic vase|I love the shape of this vase.|Love · shape · vase'],[]),
    14: (
        'Ticket window|Ticket window|When does the next train leave?|Does · next · leave',
        [(-4.04,1.55,2.32,.89,1.51),(-4.04,2.98),'Waiting room|Waiting room|Is this the waiting room for platform two?|Waiting · room · platform'],
        [(4.04,1.55,2.32,.89,1.51),(4.04,2.98),'Suitcase|Suitcase|Whose suitcase is this?|Whose · suitcase'],[]),
}


def build(number):
    counter,left,right,extra=NORTH[number]
    hall=Hall(number)
    key='postoffice' if number==12 else NAMES[number]
    getattr(hall,key)()
    width={1:2.92,3:4.71,5:4.22,6:3.24,7:3.66,8:5.12,9:4.05,12:4.07,13:3.09,14:3.82}[number]
    hall.stop((0,-1.03,width,1.0,1.78),(0,.64),*counter.split('|'))
    for box,stand,text in (left,right):
        hall.stop(box,stand,*text.split('|'))
    getattr(hall,NAMES[number]+'_walk')()
    hall.stops.extend({'box':list(box)} for box in extra)
    return hall.m,hall.stops

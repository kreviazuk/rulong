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
        self.stop((-4.64,5.61,3.52,1.32,2.05),(-4.64,6.99),'Window garden','室内花园',
                  'The pots get plenty of morning light.','这些盆栽早上能晒到充足的阳光。')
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
        self.stop((x,z,3.60,1.18,1.72),(x,6.62),'Record player','黑胶唱机',
                  'Could you put on a record?','能放张唱片吗？')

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
        self.stop((x,z,2.76,1.15,2.24),(x,6.65),'Luggage cart','行李推车',
                  'Can I leave my bags here after checkout?','退房后可以把行李寄存在这里吗？')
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
        self.stop((x,z,3.24,1.24,1.63),(x,6.49),'Tea station','茶水台',
                  'Is there any tea left in this pot?','这壶里还有茶吗？')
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
        self.stop((x,z,2.78,2.8,1.76),(6.5,3.73),'Game lounge','棋牌室',
                  'Would you like to play a game?','要不要一起玩一局？')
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
        self.stop((x,z+.43,1.46,1.21,2.27),(x,5.12),'Height chart','身高尺',
                  'How tall am I without my shoes?','我脱了鞋有多高？')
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
        self.stop((x,z,3.25,1.29,2.24),(x,6.59),'Water cooler','饮水台',
                  'Where can I refill my bottle?','哪里可以给水杯加水？')

    def school_walk(self):
        x,z=-4.23,5.399
        self.desk(x,z,3.42,1.28)
        self.globe(x-.75,.802,z)
        self.book(x+.57,.803,z+.179,BLUE,True)
        self.book(x+1.23,.803,z-.249,TEAL)
        self.stop((x,z,3.47,1.33,2.12),(x,6.82),'Geography table','地理角',
                  'Can you find Japan on the globe?','你能在地球仪上找到日本吗？')
        x,z=6.66,3.74
        self.painting(x,1.41,2.26,1.46,2,z)
        for side in (-1,1):
            self.rod((x+.83*side,0,z-.16),(x+.36*side,2.29,z-.16),.064,OAK)
        self.b(x,.628,z,2.33,.12,.35,WOOD)
        self.desk(x,z+.634,2.14,.741,.57)
        for k in range(6):
            self.post(x+(k-2.5)*.304,.686,z+.612,.12,.232,GOODS[k])
            self.post(x+(k-2.5)*.304,.808,z+.612,.117,.039,MILK)
        self.stop((x,z+.367,2.4,1.39,2.34),(x,5.55),'Art supplies','绘画角',
                  'Can I borrow your yellow paint?','能借我用一下你的黄色颜料吗？')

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
        self.stop((x,z,3.52,1.52,1.97),(x,6.80),'City bike','城市自行车',
                  'Does the bike come with a basket?','这辆自行车自带车篮吗？')
        x,z=5.53,5.18
        for side in (-1,1):
            self.patch(x+.75*side,.006,z,1.412,1.466,GOLD)
            for j in range(2 if side<0 else 4):
                self.post(x+.75*side,.193+.373*j,z,.61,.363,INK,16)
                self.post(x+.75*side,.197+.373*j,z,.616,.112,NAVY,16)
                self.post(x+.75*side,.376+.373*j,z,.442,.018,IRON,12)
                self.post(x+.75*side,.389+.373*j,z,.28,.023,NAVY,9)
        self.stop((x,z,2.85,1.29,1.55),(x,6.62),'Spare tires','备用轮胎',
                  'Do you have a spare tire that fits my car?','店里有适合我这辆车的备胎吗？')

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
        self.stop((x,z+.13,1.69,1.47,2.35),(x,5.11),'Cash machine','自动取款机',
                  'Can I get smaller bills here?','这里能取小面额的纸币吗？')
        x,z=4.42,5.38
        self.island(x,z,3.52,1.16)
        self.book(x-.94,.773,z,NAVY,True)
        self.post(x-.241,.972,z,.13,.401,TEAL)
        for j in (-1,0,1):
            self.b(x-.24+j*.088,1.216,z,.042,.382,.044,INK,-j*14)
        for j in range(4):
            for k in range(3+j%3):
                self.post(x+.24+j*.36,.811+k*.083,z,.161,.076,GOLD if j%2 else IRON,11)
        self.stop((x,z,3.58,1.21,1.43),(x,6.75),'Deposit slips','填单台',
                  'Could you show me how to fill this out?','能教我怎么填这张表吗？')

    def library_walk(self):
        x,z=-4.62,5.27
        self.shelf(x,0,z,3.42,2,"books",OAK,.65,.825)
        self.book(x-1.06,1.473,z,BLUE)
        self.book(x-1.06,1.622,z,RED)
        self.book(x+.194,1.477,z,TEAL,True)
        self.bouquet(x+1.24,1.477,z,.60,MILK,(SUN,CORAL,RED))
        self.stop((x,z,3.55,1.00,2.15),(x,6.74),'New arrivals','新书架',
                  'How long can I keep this book?','这本书能借多久？')
        x,z=5.17,5.32
        self.rug(x,z,4.813,2.43,TEAL)
        self.bench(x-.74,z,2.64,TEAL)
        self.desk(x+1.35,z,1.18,1.15,.665)
        self.lamp(x+1.62,z-.165,.987,.674)
        self.book(x+1.05,.672,z+.071)
        self.stop((x-.04,z,4.12,1.26,1.78),(x,6.77),'Reading nook','阅读角',
                  'Is anyone sitting here?','这里有人坐吗？')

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
        self.stop((x,z,1.37,1.37,2.10),(x,6.59),'Street mailbox','红色邮筒',
                  'When is the last collection today?','今天最后一次收信是几点？')
        x,z=4.51,5.09
        self.island(x,z,3.66,1.37)
        for j in range(3):
            for k in range(4):
                u=x+(k-1.5)*.82
                depth=z+.489-.466*j
                if j:self.b(u,.77+.176*j,depth,.802,.352*j,.26,OAK)
                self.painting(u,1.028+.351*j,.796,.526,j+k,depth)
        self.stop((x,z,3.71,1.44,2.02),(x,6.64),'Postcard stand','明信片架',
                  'I want to send this postcard overseas.','我想把这张明信片寄到国外。')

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
        self.stop((x,z,3.22,1.49,2.55),(x,6.83),'Model sailboat','帆船模型',
                  'Look at the tiny flag on the mast.','看，桅杆上有一面小旗子。')
        x,z=5.58,4.58
        self.rug(x,z,3.86,1.49,RUBY,GOLD)
        for side in (-1,1):
            self.b(x+side*1.22,.937,z,.11,1.874,.14,WOOD)
            self.b(x+side*1.22,.105,z,.313,.158,1.037,WOOD)
        self.painting(x,1.54,3.179,1.958,3,z+.244)
        self.stop((x,z,3.22,1.10,2.59),(x,6.08),'Moonlit harbor','月下海港',
                  'The purple sky makes the water look darker.','紫色的天空让水面显得更深了。')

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
        self.stop((x,z,2.52,1.01,2.56),(x,4.78),'Luggage lockers','行李寄存柜',
                  'Will my suitcase fit in this locker?','这个寄存柜放得下我的行李箱吗？')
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
        self.stop((x,z,3.83,1.41,1.67),(x,6.95),'Model train','列车模型',
                  'Which train goes along the coast?','哪趟列车沿着海岸行驶？')
        self.stops[-1]['activity']='midnight'

# The three original exhibits per room. The last list, if present, holds
# collision-only furnishings such as pots and queue rails.
NORTH = {
    1: (
        'Lease desk|租房登记桌|Is this apartment still available?|这套公寓还能租吗？',
        [(-4.04,.60,2.2,3.11,1.55),(-4.03,3.13),'Bedroom|卧室|The blanket is folded at the foot of the bed.|毯子叠在床尾。'],
        [(4.03,.78,2.15,2.58,1.31),(2.06,1.45),'Coffee table|起居室茶几|I left my book on the coffee table.|我把书落在茶几上了。'],
        [(4.58,2.97,1.02,1.03,1.71)]),
    3: (
        'Front desk|旅舍前台|Do you have a room for tonight?|今晚还有空房吗？',
        [(-3.93,.61,2.23,.87,1.25),(-4.87,1.96),'Lobby bench|大堂长椅|Can we wait here until our room is ready?|房间收拾好之前，我们能在这里等吗？'],
        [(3.51,2.67,1.06,1.06,1.81),(3.51,4.03),'Lobby plants|大堂绿植|Who takes care of all these plants?|这些植物由谁照料？'],
        [(3.94,.61,2.23,.87,1.25),(-3.51,2.67,1.06,1.06,1.81)]),
    5: (
        'Reception|接待处|I have an appointment at ten.|我预约了十点。',
        [(-3.96,.91,1.89,3.15,1.18),(-3.96,3.44),'Exam table|检查床|Should I sit on the edge of the table?|我要坐在检查床边吗？'],
        [(4.03,1.84,2.26,.86,1.25),(4.03,3.10),'Waiting area|候诊区|Will someone call my name?|到我的时候会有人叫我吗？'],
        [(4.03,-.16,2.26,.86,1.25)]),
    6: (
        "Teacher's desk|讲台|Where should I hand in my homework?|我应该把作业交到哪里？",
        [(-3.97,1.83,1.73,1.54,1.33),(-3.97,3.40),'Open textbook|课本|Which page are we on?|我们讲到第几页了？'],
        [(3.97,1.83,1.73,1.54,1.33),(3.97,3.40),'Classroom desk|课桌|May I sit next to you?|我能坐在你旁边吗？'],
        [(-3.97,-.38,1.73,1.54,1.33),(3.97,-.38,1.73,1.54,1.33)]),
    7: (
        'Repair desk|维修柜台|How long will the repairs take?|修好要多久？',
        [(-4.01,.72,1.94,3.55,1.64),(-4.01,3.48),'Compact car|小型汽车|Can I take this car for a test drive?|我能试驾这辆车吗？'],
        [(4.07,1.50,2.17,1.57,1.63),(4.07,3.29),'Toolbox|工具箱|Do you have a smaller wrench?|你有小一点的扳手吗？'],[]),
    8: (
        'Teller window|银行柜台|I would like to make a deposit.|我想存一笔钱。',
        [(-3.64,-2.84,2.82,2.11,3.05),(-4.04,.46),'Vault door|金库门|That door looks incredibly heavy.|那扇门看起来特别重。'],
        [(3.99,-.71,2.26,.86,1.25),(4.06,.58),'Waiting seats|等候区|What number are they calling now?|现在叫到几号了？'],
        [(s*x,z,w,d,h) for s in (-1,1) for x,z,w,d,h in [(3.04,1.45,.44,3.16,1.18),(4.24,1.82,1.14,1.14,1.99)]]),
    9: (
        'Loan desk|借阅台|Can I renew these books?|这些书能续借吗？',
        [(-4.02,1.12,2.01,3.08,1.63),(-4.02,3.54),'Reading lamp|阅读灯|Could you turn on the reading lamp?|能帮我打开阅读灯吗？'],
        [(4.02,1.12,2.01,3.08,1.63),(4.02,3.54),'Study desk|自习桌|Do I need to reserve this desk?|这张桌子需要预约吗？'],[]),
    12: (
        'Service counter|邮政柜台|How much is it to mail this package?|寄这个包裹多少钱？',
        [(-4.05,1.39,2.16,.95,1.32),(-4.05,2.84),'Parcel stack|包裹堆|Is my package ready for pickup?|我的包裹可以取了吗？'],
        [(4.02,.29,2.17,1.43,1.63),(2.08,1.24),'Stamping desk|盖章台|Could you stamp this for me?|能帮我盖个章吗？'],
        [(-4.05,-.65,2.28,1.18,2.50),(4.21,2.51,1.07,1.07,1.92)]),
    13: (
        'Guest book|留言簿|Can I leave a message for the artist?|可以给艺术家留言吗？',
        [(-3.98,.54,2.24,2.85,3.24),(-3.98,2.95),'Bronze cat|铜猫雕塑|The cat looks as if it might jump down.|这只猫像是随时会跳下来。'],
        [(3.98,.54,2.24,2.85,3.24),(3.98,2.95),'Ceramic vase|陶瓷花瓶|I love the shape of this vase.|我喜欢这个花瓶的造型。'],[]),
    14: (
        'Ticket window|售票窗口|When does the next train leave?|下一趟列车什么时候开？',
        [(-4.04,1.55,2.32,.89,1.51),(-4.04,2.98),'Waiting room|候车室|Is this the waiting room for platform two?|这是二号站台的候车室吗？'],
        [(4.04,1.55,2.32,.89,1.51),(4.04,2.98),'Suitcase|旅行箱|Whose suitcase is this?|这个旅行箱是谁的？'],[]),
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

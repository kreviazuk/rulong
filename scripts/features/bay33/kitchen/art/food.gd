extends "res://scripts/features/bay33/kitchen/art/kitchen.gd"

const Sear=preload("res://scripts/features/bay33/kitchen/art/sear.gdshader")
const BERRY="ec272a"
const CRUST="c17233"
const DOUGH="f8ce88"

func slice(dish,i,pieces):
 var u=(i+.5)*2./pieces-1.
 var r=sqrt(1.-u*u)
 var w=.34/pieces
 var half=w*.5
 var y=0.
 # Each slice has two cut faces and its own seeds, chips or gills.
 match dish:
  "steak":
   y=.105
   tube(0,.116,0,r*.126,w,"ae6a32",90)
   tube(0,.063,0,r*.061,w,CREAM,90)
   b(0,.069,0,w,.136,.108*r,"dda66c")
   for s in [-1,1]:
    disk(s*half,.116,0,r*.113,.0017,"f7dfb8",90)
    disk(s*half,.087,0,r*.077,.003,"995333",90)
    b(s*half,.064,0,.005,.123,.078*r,CREAM)
   egg(0,.116+r*.12,0,w*.45,.013,.038,CREAM)
  "bake":
   y=.084
   var radius=.095*r*(.95-.29*u)
   disk(0,y,0,radius,w,BERRY,90)
   disk(0,y,0,radius*.68,w+.002,"ffa586",90)
   for j in 13:
    var a=j*TAU/13.
    oval(.009*sin(j*44.),y+radius*cos(a),radius*sin(a),.006,.003,.004,"fff5a0")
   if i==0:
    for j in 5:oval(-half,y,0,.023,.094,.019,BASIL,0,0,j*36)
  "breakfast":
   y=.137
   disk(0,y,0,.142*r,w,CHERRY,90)
   disk(0,y,0,.125*r,w+.002,"ff6b4d",90)
   for j in 5:
    var a=j*TAU/5.
    for s in [-1,1]:
     var h=y+.076*r*cos(a)
     var z=.076*r*sin(a)
     egg(s*half,h,z,.004,.042*r,.029*r,CHERRY,0,0,j*72)
     for k in 3:oval(s*(half+.004),h+.017*cos(k*2.),z+.013*sin(k*2.),.003,.008,.005,"ffd582")
   if not i:
    for j in 4:oval(-half-.016,y,0,.013,.108,.021,BASIL,0,0,j*45)
  "31":
   y=.086
   disk(0,y,0,.086,w,DOUGH,90)
   for j in 8:
    var a=j*TAU/8.
    oval(.008*sin(j*7.),y+.083*cos(a),.083*sin(a),.014,.011,.014,"643529")
    disk(0,y+.048*cos(a),.048*sin(a),.01,w+.003,"804124",90)
  _:
   var squash=dish=="party"
   y=.074 if squash else .059
   var radius=y*(1.-(.07 if squash else .38)*u)
   disk(0,y,0,radius,w,"4b8535" if squash else "ed6f19",90)
   disk(0,y,0,radius*.867,w+.002,"d4ec7b" if squash else "ffa92f",90)
   disk(0,y,0,radius*.421,w+.003,"f8eab9" if squash else "f9871c",90)
   if i==0:
    for j in 4:oval(-.091,y+.031*j,.018*(j-2),.117,.018,.018,BASIL,j*-19)
   for j in 9:
    var a=j*TAU/9.
    oval(0,y+.99*radius*cos(a),.99*radius*sin(a),.006,.0016,.004,"ffcf72")
 return _mesh()

func mushroom(x,y,z,angle):
 var theta=deg_to_rad(angle)
 egg(x,y,z,.047,.025,.039,"bf7543",0,angle)
 egg(x+.017*sin(theta),y+.017,z+.017*cos(theta),.046,.016,.02,"f4dbac",0,angle)
 egg(x+.033*sin(theta),y+.023,z+.033*cos(theta),.035,.012,.012,WALNUT,0,angle)
 egg(x+.053*sin(theta),y+.024,z+.053*cos(theta),.016,.014,.032,CREAM,0,angle)

func beef():
 lathe(0,0,0,[[0.,-.052],[.166,-.052],[.197,-.043],[.21,-.028,"f6aa82"],[.213,.014],
  [.207,.039,"ffe3ad"],[.187,.052],[0.,.052]],"ca352f",64,.672,.128)
 for s in [-1,1]:
  for j in 9:
   var x=(j-4)*.031
   var z=sin(j*5.)*.088
   oval(x,.051*s,z,.033,.002,.006,"f7927a",0,-43+j*3)
  for j in 31:
   var x=sin(j*5.76)*.134
   var z=cos(j*7.92)*.089
   oval(x,.053*s,z,.004,.002,.003,INK if j%2 else WHITE)

func sunny():
 lathe(-.086,0,.026,[[0.,-.013],[.131,-.014],[.146,.001,"e4a35d"],[.125,.015],[0.,.023]],"fff8db",48,.822,.11)
 egg(-.077,.023,.029,.064,.043,.062,"ffb51a")
 egg(-.098,.057,.046,.017,.005,.012,"fffad0")
 for j in 13:
  oval(-.084+.101*sin(j*8.),.019,.026+.078*cos(j*8.),.003,.002,.004,WALNUT if j%2 else BASIL)
 for j in 2:
  var z=-.132+j*.136
  b(.118,0,z,.132,.05,.156,CRUST,0,12)
  b(.118,.025,z,.114,.004,.136,DOUGH,0,12)
  for i in 9:
   oval(.118+.044*cos(i*6.91),.028,z+.045*sin(i*6.91),.004,.002,.003,CRUST)
  egg(.055,.002,z+.014,.036,.029,.081,CRUST,0,12)
  b(.116,.036,z,.058,.019,.051,"ffdd73",0,21)

func biscuit(x,y,z,index):
 lathe(x,y,z,[[0.,-.017],[.061,-.017],[.071,-.008],[.069,.013],[.063,.019],[0.,.021]],"efad57",24,1.,.044)
 for j in 8:
  var a=j*TAU/7.+index
  var r=.041 if j else .002
  oval(x+cos(a)*r,y+.021,z+sin(a)*r,.009,.005,.009,"743021" if j%3 else CREAM)

func sponge():
 lathe(0,0,0,[[0.,-.052],[.178,-.052],[.192,-.041],[.192,-.024],[.192,-.005,CREAM],[.192,.044],
  [.188,.055],[0.,.055]],DOUGH,48)
 for i in 21:
  var a=i*TAU/21.
  oval(.162*cos(a),.054,.162*sin(a),.007,.003,.005,CREAM)

func berry(x,y,z):
 egg(x,y,z,.031,.041,.028,BERRY,15)
 for i in 9:
  var a=i*TAU/9.
  oval(x+.027*cos(a),y+.014*sin(i*4),z+.027*sin(a),.003,.005,.003,"ffcf72")
 for i in 5:oval(x-.01,y+.037,z,.029,.004,.008,BASIL,0,36*i)

func vegetable(x,y,z,i,dish):
 match i%4:
  0:
   tube(x,y,z,.032,.029,"ea6a1e")
   tube(x,y+.014,z,.025,.006,"fea133")
   tube(x,y+.017,z,.012,.006,"ffe75c")
  1:
   tube(x,y,z,.037,.024,"37753c")
   tube(x,y+.012,z,.027,.004,"d7e87b")
   for j in 4:oval(x+.012*cos(j*1.57),y+.015,z+.013*sin(j*1.57),.004,.003,.007,CREAM)
  2:
   b(x,y,z,.054,.035,.052,"8f4025" if dish=="party" else CREAM,12,i*37)
   b(x,y+.014,z,.038,.009,.046,"c06034" if dish=="party" else WHITE,12,i*37)
  3:
   for j in 4:oval(x,y+.018,z,.043,.009,.015,"79ae30" if j%2 else BASIL,17,j*46)

func main_food(dish):
 match dish:
  "steak":beef()
  "breakfast":sunny()
  "31":
   for j in 6:biscuit(.175*cos(j*TAU/6.),0,.175*sin(j*TAU/6.),j)
   biscuit(0,0,0,6)
  "bake":sponge()
  _:
   lathe(0,0,0,[[0.,-.008],[.277,-.008],[.287,.01],[.266,.024],[0.,.025]],
    "cb5824" if dish=="party" else "ffb32e",40)
   for j in 36:
    var a=j*TAU/36.
    oval(.25*cos(a),.023,.25*sin(a),.013,.004,.008,"ffdf74")
 return _mesh()

func garnish(dish,index):
 match dish:
  "steak":
   if index<4:mushroom(0,0,0,index*32)
   elif index<7:cherry(0,0,0,.037)
   else:sprig(0,0,0,.067,index*36)
  "breakfast":
   if index<4:
    disk(0,0,0,.044,.022,CHERRY)
    disk(0,.012,0,.037,.004,"fd7951")
    for j in 6:oval(.021*cos(j*1.04),.016,.021*sin(j*1.04),.004,.002,.008,CREAM,0,53*j)
   else:egg(0,0,0,.047,.017,.018,BASIL,8,index*47)
  "31":
   for i in 4:oval(sin(i*11.)*.024,.004,cos(i*7.)*.021,.006,.004,.007,CREAM if i%2 else CRUST)
  "bake":berry(0,0,0)
  _:vegetable(0,0,0,index,dish)
 return _mesh()

func crockery(dish):
 var soup=dish in ["3","party"]
 lathe(0,0,0,[[0.,0.],[.229,0.],[.366,.041],[.37,.057,RIM],[.362,.062,CREAM],[.329,.058],
  [.316,.054,RIM],[.291,.042,CREAM],[.286,.041],[.268,.033,CREAM],[0.,.033,WHITE]],MINT,72)
 for j in 48:
  var a=j*TAU/48.
  oval(.344*cos(a),.061,.344*sin(a),.006,.003,.006,"9bd3b7")
 if soup:
  lathe(0,.031,0,[[0.,0.],[.162,0.],[.211,.024],[.278,.111],[.281,.135,CREAM],[.272,.139,RIM],
   [.268,.13,CREAM],[.241,.092,CREAM],[0.,.077,CREAM]],"327d7e",56)
 if dish=="steak":
  sprig(-.028,.149,.011,.096,47)
  sprig(-.021,.148,.029,.08,109)
  b(-.042,.16,0,.055,.022,.056,"ffdf75",0,16)
 if dish=="bake":
  disk(0,.147,0,.195,.02,CREAM)
  for j in 16:
   var a=j*TAU/16.
   egg(.163*cos(a),.166,.163*sin(a),.033,.029,.033,WHITE,0,j*61)
   egg(.109*cos(a),.172,.109*sin(a),.016,.015,.016,"453566")
  sprig(.011,.167,0,.079,135)
 if dish=="31":
  for i in 7:oval(.161+.043*cos(i),.044,.183+.046*sin(i),.009,.006,.006,"524064")
  sprig(.143,.05,.201,.049,114)
 return _mesh()

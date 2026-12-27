extends "res://scripts/features/bay33/kitchen/art/atelier.gd"

const TOP="ffc889"
const PANEL="6fa992"
const HOT="f17a26"
const HOB=.53
const BLOCK=-.46

func interior(theme,night):
 var accent=[MINT,"3d7b94","a65a77","548356"][theme]
 var wall="fee4ba" if not night else "fdb573"
 b(0,-.814,0,14.,.11,9.,"bd7543")
 for j in 14:
  b(0,-.767,-2.5+j*.4,14.,.04,.394,"e8a560" if j%2 else "d3905a")
 b(0,1.,-2.28,15.,4.,.114,wall)
 b(0,.12,-2.17,13.,1.71,.08,accent)
 for j in 4:
  for i in 24:
   b(-4.+.34*i+(j%2)*.17,.18+.18*j,-2.125,.331,.168,.034,"bee6d6" if (j+i)%3 else "fdf7cd")
 for i in 13:
  var x=(i-6)*.68
  b(x,-.363,-1.89,.67,.84,.7,accent)
  b(x,-.368,-1.526,.608,.71,.05,PANEL)
  b(x,-.365,-1.486,.516,.618,.035,accent)
  tube(x+.19,-.142,-1.46,.045,.068,RIM,0,90)
 b(0,.081,-1.883,10.,.105,.822,"b06132")
 b(0,.136,-1.88,10.,.078,.835,TOP)
 # Window, water and islands glimpsed between the café curtains.
 b(-.33,1.274,-2.019,2.91,2.11,.126,WALNUT)
 b(-.33,1.274,-1.923,2.81,2.,.075,"3f5b8c" if night else "92e5f8")
 var sun_x=.29
 disk(sun_x,1.69,-1.875,.191,.015,"fffaaf",0,90)
 for j in 10:
  egg(-1.55+j*.275,.73,-1.871,.38,.37+.18*cos(j*1.7),.035,("324477" if night else "69aa96"))
  b(-.31,.582,-1.81,2.794,.47,.043,("43709e" if night else "4cbbc2"))
  b(-1.421+j*.245,.46+fposmod(j*.12,.325),-1.769,.153,.018,.025,CREAM)
 for i in 4:b(-1.763+i*.95,1.32,-1.736,.061,2.08,.114,CREAM)
 for i in 3:b(-.342,.283+i*.991,-1.717,2.91,.058,.107,CREAM)
 b(-.34,.243,-1.705,3.18,.086,.464,WOOD)
 for s in [-1,1]:
  for i in 4:
   egg(-.34+s*(1.28+i*.11),1.54,-1.631,.085,1.182,.086,"f59c6f" if i%2 else "ee7953",-s*7)
  b(-.34+s*1.479,1.002,-1.521,.55,.133,.12,RIM)
 for i in [-1,1]:
  for j in 2:
   var y=.884+j*.74
   b(i*2.469,y,-1.953,1.745,.064,.452,WOOD)
   for n in 5:
    var x=i*2.469+(n-2)*.31
    var height=.329+.071*sin(n*7+j*3.)
    tube(x,y+height*.5,-1.937,.134,height,[CREAM,POT,RIM,MINT][(n+j)%4])
    tube(x,y+height,-1.937,.147,.077,WALNUT)
    b(x,y+height*.53,-1.807,.148,.094,.04,CREAM)
    disk(x,y+height*.53,-1.78,.033,.022,accent,0,90)
 for j in 5:
  var px=-.863+j*.163
  for segment in 3:
   egg(px,.365+segment*.063,-1.627,.081,.153,.05,"749945" if j%2 else "3e8653",segment*21-23)
 b(-.526,.325,-1.61,1.04,.144,.254,CLAY)
 vase(.72,.291,-1.673,.148,accent)
 for s in [-1,1]:
  vase(s*1.957,.174,-1.643,.145,RIM)
  tumbler(s*1.5,.18,-1.75,.127,accent)
 return pack(self,"Sunroom")

func wood_top(parent):
 b(0,-.099,0,3.62,.116,1.87,WALNUT)
 for j in 13:
  var z=(j-6)*.144
  var paint=["efac69","e9a460","e39757","e39b58"][j%4]
  b(0,-.024,z,3.609,.048,.143,paint)
  for i in 8:
   var p=fposmod(j*.531+i*.455,3.6)-1.82
   var width=.071+.147*fposmod(i*.74+j*.51,1.)
   oval(p,.0001,z+.049*sin(i*24+j*6.1),width,.0003,.0025,Color(paint).lightened(.13))
 # Linen with woven border and tiny checked corner.
 b(-1.13,.005,.17,.467,.008,.752,"ffdcb2")
 for i in 10:b(-1.333+i*.044,.01,.17,.016,.002,.75,"f5a466")
 for j in 14:b(-1.131,.011,.17+(j-6)*.05,.469,.002,.014,"db7353")
 vase(-1.177,.002,-.47,.138,MINT)
 tumbler(-1.087,.013,.084,.106,"fcf3d6")
 for i in 2:
  var x=-.745+i*.17
  var h=.245-i*.064
  shade(x,.002,-.529,.114,.085)
  lathe(x,0.,-.55,[[0.,0.],[.062,0.],[.079,.023],[.062,h-.083],[.097,h-.057],[.081,h],[0.,h+.027]],
   [MINT,CREAM][i],24)
  ring(x,h-.06,-.55,.096,.006,RIM)
  for j in 4:oval(x+.024*sin(j*1.58),h+.026,-.55+.024*cos(j*1.58),.007,.004,.007,INK)
 # Demi bowls of tomatoes and fresh herbs.
 for j in 2:
  var x=-.288+.329*j
  shade(x,.002,-.535,.156,.139)
  lathe(x,.004,-.56,[[0.,0.],[.081,0.],[.143,.107],[.145,.127,RIM],[.135,.132],[.108,.082,CREAM],[0.,.072,CREAM]],
   MINT if j else CREAM,32)
  for i in 5:
   var a=i*TAU/5.
   if not j:cherry(x+.081*sin(a),.126+.03*(i%2),-.56+.081*cos(a),.056)
   else:sprig(x+.052*sin(a),.133+.008*i,-.56+.072*cos(a),.086,i*49)
  if not j:cherry(x,.205,-.56,.066)
  else:oval(x,.119,-.56,.097,.066,.084,BASIL)
 # Olive oil and sprigs at the far end.
 for i in 2:
  var h=.23+i*.129
  var x=.997+i*.19
  shade(x,.001,-.486,.109,.092)
  lathe(x,0.,-.51,[[0.,0.],[.092,.005],[.096,h],[.041,h+.035],[.037,h+.155],[.045,h+.16,RIM],
    [.043,h+.188,WALNUT],[0.,h+.19]],"55723c" if i else "c35f36",24)
  disk(x,h*.51,-.51,.097,.088,CREAM)
  sprig(x,.004,.42,.127,61+i*19)
 return pack(parent,"ButcherBlock")

func board(parent):
 shade(0,.002,.016,.534,.355)
 b(0,.03,0,.946,.057,.608,WALNUT)
 for j in 11:b((j-5)*.085,.065,0,.085,.034,.604,["e9b26c","f0bd78","dba762","f4c982"][j%4])
 for s in [-1,1]:
  b(s*.445,.083,0,.004,.002,.561,"ab6238")
  b(0,.083,s*.281,.889,.002,.004,"ab6238")
  for t in [-1,1]:disk(s*.451,.085,.288*t,.012,.003,RIM)
 for j in 19:
  b(-.216+.041*j,.0826,-.142*cos(j*5.),.001,.001,.055+.032*sin(j),TOP,0,24*cos(j*7.))
 sprig(-.329,.092,-.172,.077,76)
 sprig(-.345,.089,-.192,.08,52)
 for j in 3:
  egg(-.387+.052*j,.098,.176+.036*(j%2),.028,.021,.016,CREAM,0,j*44)
 for j in 14:
  oval(.267+.108*sin(j*41.),.086,.191+.043*cos(j*4.5),.006,.004,.005,WALNUT if j%2 else CREAM)
 var node=pack(parent,"PrepBoard")
 node.position.x=BLOCK
 return node

func stove(parent):
 b(0,.031,0,.916,.055,.924,"3e575a")
 b(0,.066,0,.93,.026,.916,"9caea9")
 b(0,.084,0,.913,.026,.895,INK)
 disk(0,.098,0,.379,.01,"374653")
 for rad in [.273,.343,.386]:ring(0,.106,0,rad,.002,STEEL)
 for i in 4:
  var a=i*PI*.5
  b(cos(a)*.304,.124,sin(a)*.304,.192,.046,.043,"4b5965",0,i*90)
 for i in 3:
  var x=.277+i*.067
  disk(x,.119,.389,.028,.04,STEEL)
  disk(x,.142,.389,.024,.008,WALNUT)
  b(x,.147,.378,.005,.005,.019,CREAM)
 for i in 2:
  var x=-.386+i*.087
  ring(x,.102,.39,.033,.0023,STEEL,24)
  b(x,.104,.39,.028,.003,.006,CREAM)
  if i:b(x,.104,.39,.006,.003,.027,CREAM)
 var node=pack(parent,"Induction")
 node.position.x=HOB
 return node

func element(parent):
 for i in 3:ring(0,.133,0,.256+.038*i,.009,HOT)
 for j in 3:b(-.159+.06*j,.102,.393,.051,.006,.014,HOT)
 var node=pack(parent,"GlowingCoil")
 node.position.x=HOB
 var glow=mat.duplicate()
 glow.emission_enabled=true
 glow.emission=Color("fe4324")
 glow.emission_energy_multiplier=.77
 node.material_override=glow
 return node

func pan(parent):
 lathe(0,0,0,[[0.,0.],[.293,0.],[.307,.008],[.326,.016,POT],[.364,.099,POT],[.361,.117,RIM],
  [.352,.119,CREAM],[.346,.109,"465463"],[.311,.036,INK],[.297,.026],[0.,.026,"36434e"]],INK,64)
 ring(0,.027,0,.296,.002,"697878")
 for i in 36:
  var a=i*TAU/36
  var r=.252+.032*sin(i*4.)
  oval(r*cos(a),.027,r*sin(a),.008+.003*sin(i*11.),.001,.005,"ce9257" if i%5==0 else "92835e")
 b(.407,.091,0,.147,.043,.114,STEEL,11)
 for s in [-1,1]:
  egg(.349,.071,.034*s,.012,.011,.011,STEEL)
  b(-.376,.093,.064*s,.096,.033,.032,STEEL)
 egg(-.43,.105,0,.04,.028,.107,POT)
 egg(.624,.151,0,.218,.039,.062,"7e3f24",11)
 b(.456,.118,0,.057,.058,.11,"ad6734",11)
 for j in 2:disk(.507+j*.247,.166+j*.044,0,.012,.008,RIM,11)
 return pack(parent,"EnamelSkillet")

func table(parent,count):
 var radius=.69+maxi(0,count-2)*.108
 disk(0,-.398,0,.12,.718,WALNUT)
 disk(0,-.054,0,radius,.089,WALNUT)
 disk(0,-.018,0,radius,.04,TOP)
 ring(0,.003,0,radius-.013,.006,RIM)
 for j in 11:
  var z=(j-5)*radius/6.
  b(0,.002,z,2.*sqrt(radius*radius-z*z)-.044,.002,.006,"df9751")
 for i in 72:
  var a=i*TAU/72.
  oval(cos(a)*.294,.004,sin(a)*.294,.024,.005,.024,CREAM)
 disk(0,.006,0,.286,.013,CREAM)
 vase(radius*.76,.004,.238,.086,MINT)
 pack(parent,"BreakfastTable")
 return radius

func place_setting(parent,booster=false):
 chair(0,-.374,-.333)
 if booster:
  # The seat rests inside the chair pad and stops short of the table lip
  # at z=-.211. Keep the piping and padded back in the same draw call.
  lathe(0,-.331,-.366,[[0.,0.],[.181,0.],[.197,.016],[.202,.109],
   [.203,.119,CREAM],[.202,.145],[.194,.179],[.196,.19,RIM],
   [.187,.226,"f2a94a"],[.142,.245,"ffbd61"],[0.,.25,"ffbd61"]],MINT,32,.665)
  egg(0,-.025,-.488,.192,.194,.046,MINT)
  egg(0,.035,-.458,.161,.116,.023,"ffbd61")
 disk(0,.006,0,.149,.014,MINT)
 disk(0,.014,0,.134,.012,CREAM)
 ring(0,.023,0,.126,.003,RIM,36)
 tumbler(.198,.009,.047,.047,MINT)
 for j in 3:
  egg(-.046+j*.043,.047,0,.042,.017,.062,"f3a345" if j==0 else "b9572b",0,-23)
 for i in 3:oval(.034*i-.046,.07,-.043,.034,.012,.02,BASIL,0,-i*39)
 b(-.194,.019,0,.017,.012,.138,STEEL)
 oval(-.194,.023,.072,.037,.011,.047,STEEL)
 return pack(parent,"Setting")

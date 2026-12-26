extends "res://scripts/features/lights/live_stage.gd"

const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const CREAM="fff4de"
const RED="ef4952"
const INK="253552"
const GOLD="ffbc38"
const MINT="30be99"
const BLUE="4382eb"
const WOOD="ad563c"
const COLORS=[RED,MINT,BLUE,GOLD,CREAM]
var rig
var pair=[]
var glow

func release():
 pair.clear()
 rig=null
 glow=null
 super.release()

func terrace(p,night):
 p.b(0,.42,-4,6,.07,3,"345b76" if night else "51baca")
 for i in 28:p.oval(fposmod(i*1.377,4.)-2,.47,-3.5+sin(i),.12,.01,.04,"b5efef")
 p.oval(1.22,1.36,-5,.25,.25,.16,"fff391")
 for j in 5:p.oval((j-2)*.86,.47,-4.9,.7,.28+.15*cos(j*1.88),.56,"518884")
 for i in 14:p.b(0,-.06,-2.05+i*.305,5,.12,.296,"d48956" if i%2 else "efb270")
 for i in 10:p.b(i*.44-1.98,.38,-1.77,.067,.76,.067,CREAM)
 p.b(0,.78,-1.77,5,.1,.14,CREAM)
 for i in 15:
  var x=(i-7)*.25
  var y=2.11+.14*x*x
  p.b(x,y,-1.68,.276,.018,.018,INK,x*14.)
  p.b(x,y-.095,-1.67,.16,.183,.036,COLORS[i%5],x*14.)
 for side in [-1,1]:
  p.tapered(side*1.45,.21,-.48,.28,.42,WOOD)
  p.tube(side*1.45,.413,-.48,.29,.09,RED)
  for j in 6:
   var x=side*1.45+.15*cos(j*2.)
   p.oval(x,.57,-.48+.11*sin(j),.103,.235,.095,"57aa67",sin(j)*31)
   p.oval(x,.81+.12*sin(j),-.48+.11*sin(j),.087,.087,.087,COLORS[j%2*3])
 p.b(0,.095,1.,3.9,.16,1.84,"a6573c")
 p.b(0,.18,1.,3.88,.03,1.83,"f6bc8d")
 put("deck",p)

func birthday(p):
 p.tube(0,.23,1.,1.29,.071,CREAM)
 p.tube(0,.443,1.,1.104,.369,"e98242")
 p.tube(0,.437,1.,1.11,.064,"fff4cb")
 p.tube(0,.645,1.,1.127,.105,"ffcec9")
 for j in 27:
  var a=TAU*j/27.
  p.oval(1.07*sin(a),.626,1.+1.07*cos(a),.138,.122,.135,"ffcec9")
  if j%2==0:
   p.oval(.954*sin(a),.727,1.+.954*cos(a),.091,.097,.095,RED)
   p.oval(.954*sin(a),.817,1.+.954*cos(a),.067,.026,.053,MINT)
 for i in 3:
  var x=(i-1)*.71
  p.tube(x,.93,1.,.074,.47,COLORS[i])
  for j in 3:p.tube(x,.782+j*.123,1.,.075,.037,CREAM,-13)
  p.tube(x,1.193,1.,.013,.073,INK)
 put("cake",p)
 p.oval(0,.109,0,.088,.137,.08,"ff9a28")
 p.oval(0,.081,.057,.053,.09,.051,"fff89a")
 for i in 3:
  var at=Vector3((i-1)*.71,1.226,1.)
  if i==0:put(0,p,at)
  else:copy(i,0,at)
 glow=OmniLight3D.new()
 glow.position=Vector3(0,1.38,.8)
 glow.light_color=Color("ffad47")
 glow.omni_range=2.16
 room.add_child(glow)

func toy(p,key):
 match key:
  "socks","shoes":
   for side in [-.127,.127]:
    if key=="socks":
     p.tube(side,.232,0,.08,.35,RED)
     p.tube(side,.385,0,.092,.089,CREAM)
     p.oval(side-.051,.081,.014,.14,.078,.084,RED)
    else:
     p.oval(side,.08,0,.11,.072,.226,CREAM)
     p.oval(side,.145,0,.109,.11,.22,BLUE)
     p.oval(side,.226,-.104,.074,.047,.097,INK)
     for j in 3:p.b(side,.247-j*.01,j*.044,.121,.018,.02,CREAM)
  "book","bag","mail":
   if key=="bag":
    p.oval(0,.405,0,.095,.097,.042,WOOD)
    p.b(0,.222,0,.375,.377,.158,RED)
    p.b(0,.133,.107,.287,.15,.08,GOLD)
    p.oval(0,.30,.081,.041,.04,.017,CREAM)
   elif key=="book":
    p.b(0,.222,0,.359,.443,.118,MINT)
    p.b(.02,.219,0,.336,.417,.091,CREAM)
    p.b(-.136,.222,.063,.03,.436,.016,INK)
    p.b(.025,.308,.063,.183,.061,.014,CREAM)
   else:
    p.b(0,.173,0,.51,.341,.084,CREAM)
    for j in [-1,1]:p.b(.122*j,.235,.044,.287,.019,.019,WOOD,34*j)
    p.oval(0,.158,.054,.066,.066,.034,RED)
  "apple":
   for j in [-1,1]:p.oval(.055*j,.189,0,.146,.176,.163,RED)
   p.tube(0,.38,0,.021,.129,WOOD,-14)
   p.oval(.091,.402,0,.094,.04,.047,MINT,19)
  "milk":
   p.b(0,.195,0,.257,.381,.224,CREAM)
   p.b(0,.04,0,.271,.073,.236,BLUE)
   p.oval(0,.208,.111,.072,.092,.014,BLUE)
   for j in [-1,1]:p.b(.061*j,.429,0,.161,.044,.231,BLUE,-38*j)
  "hat":
   p.tube(0,.082,0,.312,.062,GOLD)
   p.oval(0,.146,0,.204,.192,.196,GOLD)
   p.tube(0,.148,0,.207,.063,RED)
  "pencil":
   p.tube(0,.269,0,.067,.511,GOLD,-32)
   p.tube(.128,.478,0,.074,.079,RED,-32)
   p.oval(-.144,.041,0,.036,.042,.042,INK)
  "ball":
   p.oval(0,.233,0,.229,.229,.229,CREAM)
   p.oval(0,.233,.215,.078,.078,.038,INK)
   for j in 5:p.oval(.175*sin(j*TAU/5.),.233+.175*cos(j*TAU/5.),.132,.061,.061,.048,INK)
  "teddy":
   p.oval(0,.16,0,.147,.157,.125,WOOD)
   p.oval(0,.347,0,.178,.145,.142,"c27b47")
   p.oval(0,.303,.123,.091,.056,.048,CREAM)
   p.oval(0,.329,.172,.039,.025,.02,INK)
   for j in [-1,1]:
    p.oval(.144*j,.455,0,.066,.065,.055,WOOD)
    p.oval(.067*j,.369,.132,.021,.023,.014,INK)
    p.oval(.124*j,.071,.077,.073,.067,.083,"de9a62")
    p.oval(.159*j,.194,0,.062,.091,.07,WOOD,-j*28)

func show(h,name,years,mode,items,order,lit,clue,blow,sparks):
 var night=mode=="post"
 var lift=clampf((10.-years)*.053,0.,.335) if mode=="cake" else 0.
 if begin(str([name,years,mode,items]),Rect2(20,18,349,334),"385a81" if night else "9ed9ee"):
  ortho(3.34,Vector3(0,3.5,12),Vector3(0,1.1,0))
  var p=painter()
  terrace(p,night)
  if mode=="cake":
   if lift>0:
    p.b(.38,lift*.5,-.78,.74,lift,.61,WOOD)
    p.b(.38,lift-.017,-.78,.78,.04,.66,GOLD)
    put("stool",p)
   birthday(p)
  for j in items.size():
   var x=(j-(items.size()-1)*.5)*1.06
   p.tube(0,0,0,.399,.046,CREAM)
   put("plate"+str(j),p,Vector3(x,.22,1.))
   toy(p,items[j])
   put("toy"+str(j),p,Vector3(x,.249,1.))
  for j in 21:
   p.b(0,0,0,.074,.043,.02,COLORS[j%5])
   put("paper"+str(j),p)
  finish(p)
  rig=Family.new()
  pair.clear()
  for j in 2:
   var person=rig._new_actor(room,{"id":16 if j else 0,"age":years if j else h.sim.Daily.age(h.s),"key":name if j else "parent"},Family.Wardrobe.read(h.s))
   person.yaw=PI+(.43 if not j else -.35)
   pair.append(person)
 var t=h.time
 rig.animation.clock=t
 for j in 2:
  var pose="talk" if (int(t*.65)+j)%2 else "listen"
  if mode=="find":pose="work" if not j else "listen"
  if sparks>0:pose="play"
  if blow and sparks>1.51:pose="eat" if j else "listen"
  var x=.38 if j and mode=="cake" else (-.54+j*1.08)
  rig._move(pair[j],{"x":4.+x*.5,"y":2.11,"pose":pose,"target":-1},{},19 if night else 12,.033)
  if j:
   var body=pair[j].actor.body
   body.position.y+=lift
   if blow and sparks>1.42:
    body.rotate_object_local(Vector3.RIGHT,-.19*sin(PI*(2.-sparks)/.58))
 if mode=="cake":
  var fade=clampf((sparks-1.57)*3.1,0.,1.) if blow else 1.
  for j in 3:
   nodes[j].visible=order.find(j)<lit and fade>0
   nodes[j].scale.y=maxf(.001,fade*(1.+.114*sin(t*9.+j)))
   nodes[j].rotation.z=.145*sin(t*7.+j)-.98*(1.-fade)
  glow.light_energy=.48*lit*fade
 for j in items.size():
  var obj=nodes["toy"+str(j)]
  obj.rotation.y=sin(t*1.72+j)*.31
  obj.rotation.x=.47 if items[j]=="shoes" else .0
  obj.position.y=.25+(.12*absf(sin(t*4.5)) if items[j]==clue else 0.)
  nodes["plate"+str(j)].scale=Vector3.ONE*(1.22 if items[j]==clue else 1.)
 for j in 21:
  var flake=nodes["paper"+str(j)]
  flake.visible=sparks>0
  if flake.visible:
   flake.position=Vector3((j*17%31-15)*.10+.09*sin(t*6.+j),.38+fposmod(j*.718+sparks*1.7,2.92),2.24)
   flake.rotation=Vector3(t*5.+j,.51,t*3.+j)
 paint(h)

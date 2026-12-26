extends "res://scripts/features/lights/live_stage.gd"

const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const SKY="afe2ea"
const TEAL="226c6d"
const RED="d8583e"
const SUN="ffc34b"
const DASH="f48255"
const WHITE="fff6de"
const TYRE="263d4c"
const BARK="6e4b47"
const WOOD="b97546"
const GOLD="ffc653"
const LEAF="60a36f"
var rig
var helper
var cargo=[-1,-1,-1]
var loaded_at=[-1.,-1.,-1.]

func neighbor(h,id,scale_factor):
 rig=Family.new()
 helper=rig._new_actor(room,{"key":"moving"+str(id),"id":int(id),"age":28},[])
 helper.scale=scale_factor
 helper.yaw=PI-.272

func animation(h,point,pose):
 rig.animation.clock=h.time
 rig._move(helper,{"x":4.+point.x*.5,"y":2.5+point.z*.5,"pose":pose,"target":-1},{},12,.033)
 helper.actor.body.position.y+=point.y

func building(p,f,k):
 var wall=f.TONES[k]
 var tint=f.COLORS[k]
 p.b(0,-.184,0,7.,.357,8.,"8ab978" if k!=1 else "50bbc5")
 p.b(0,-.04,0,3.04,.122,2.32,"ead294")
 p.b(0,.614,0,2.337,1.251,1.554,wall)
 if k<2:
  p.b(0,1.402,-.07,2.114,.658,1.376,wall)
  p.b(0,1.739,-.071,2.264,.138,1.475,tint)
  for j in 4:
   p.b((j-1.5)*.49,1.445,.634,.397,.345,.079,WHITE)
   p.b((j-1.5)*.49,1.445,.697,.333,.257,.095,TEAL)
  p.b(0,1.187,.122,2.611,.132,1.79,tint)
 else:
  for side in [-1,1]:p.b(side*.62,1.433,0,1.536,.152,1.99,tint,-side*28)
  for i in 7:p.b(0,1.245+i*.073,0,2.157-i*.283,.094,1.532,wall)
  p.tube(0,1.412,.811,.162,.111,WHITE,0,90)
  p.tube(0,1.412,.863,.118,.064,TEAL,0,90)
  p.b(.771,1.54,-.254,.183,.662,.279,BARK)
 p.b(0,.411,.798,.45,.854,.117,tint)
 p.oval(.156,.409,.88,.044,.044,.048,GOLD)
 for side in [-1,1]:
  p.b(.727*side,.661,.819,.525,.526,.084,WHITE)
  p.b(.727*side,.661,.882,.438,.442,.062,TEAL)
  p.b(.727*side,.661,.931,.046,.482,.035,WHITE)
  if k!=1:
   p.tube(side*1.814,.278,-.687,.071,.597,WOOD)
   p.oval(side*1.814,.806,-.687,.37,.591,.397,LEAF)
   p.oval(side*1.626,1.031,-.623,.287,.343,.217,"91be64")
  else:
   for i in 3:p.oval(side*(1.79+i*.14),.005,.97*i-.7,.242,.032,.047,WHITE)
  if k==3:
   p.b(side*.756,.366,.985,.659,.127,.243,WOOD)
   for j in 5:p.oval(.746*side+(j-2)*.123,.496,.985,.078,.091,.081,RED if j%2 else GOLD)

func house(h,f,k,field,id=0):
 if begin(str(["house",k,id,field]),field,SKY):
  ortho(2.523,Vector3(2.1,3.28,10),Vector3(0,.79,0))
  var p=painter()
  building(p,f,k)
  put("address",p)
  finish(p)
  if id:neighbor(h,id,.85)
 if id:animation(h,Vector3(-1.66,0,1.07),"talk")
 paint(h)

func truck(p):
 p.b(0,-.159,0,10,.289,13,"89918e")
 p.b(0,.009,-2.,10,.123,2.806,"9ac283")
 for i in 9:p.oval((i-4)*.856,.44,-2.74,.755,.673+.274*sin(i*4.),.521,LEAF)
 p.b(0,.035,-.996,9.,.105,.155,WHITE)
 p.b(0,.551,0,5.288,.242,1.246,TYRE)
 p.b(-1.776,1.016,-.181,1.354,.97,.975,DASH)
 p.b(-1.717,1.61,-.579,1.177,1.384,.192,"9ddbe5")
 p.b(-1.714,2.177,-.071,1.416,.137,1.17,RED)
 for side in [-1,1]:p.b(-1.709+side*.613,1.723,.253,.123,.826,.183,RED)
 p.b(-1.899,.978,.292,1.521,.709,.737,DASH)
 p.b(-1.881,1.375,.356,1.584,.142,.578,RED)
 p.b(-2.493,1.077,.679,.173,.128,.081,WHITE)
 p.b(-1.368,1.169,.667,.183,.048,.039,TYRE)
 p.b(-2.521,.654,.67,.332,.131,.156,TEAL)
 for x in [-1.801,1.832]:
  p.tube(x,.381,.379,.396,.443,TYRE,0,90)
  p.tube(x,.381,.607,.239,.06,CUP_COLOR,0,90)
  p.tube(x,.381,.648,.146,.081,WHITE,0,90)
  for j in 6:p.tube(x+.15*cos(TAU*j/6),.381+.15*sin(TAU*j/6),.692,.023,.031,TYRE,0,90)
 p.b(.751,1.85,-.181,3.695,2.252,.896,TEAL)
 for x in [-1.036,2.523]:
  p.b(x,1.853,.301,.104,2.19,.193,CUP_COLOR)
  for y in [.876,2.869]:p.tube(x,y,.402,.032,.036,WHITE,0,90)
 p.b(.743,3.015,0,3.702,.104,.917,TEAL)
 p.b(.743,.797,.271,3.698,.153,.456,TYRE)

const CUP_COLOR="92cebd"
func furniture(p,i):
 match i:
  0:
   p.b(0,-.064,0,2.421,.255,.327,"c96850")
   p.b(0,.126,-.112,2.248,.218,.176,"e98b60")
   for j in 3:
    p.b((j-1)*.688,.097,-.019,.657,.235,.147,"f3a471")
    p.b((j-1)*.688,-.061,.074,.665,.139,.287,"ffb17f")
    p.oval((j-1)*.688,.084,.089,.032,.029,.027,BARK)
   for side in [-1,1]:
    p.b(side*1.127,.031,.062,.188,.319,.338,"d77550")
    p.b(side*.987,-.246,.097,.089,.157,.134,BARK)
    p.b(side*.785,.063,.173,.239,.251,.125,SUN if side>0 else WHITE,side*12)
  1:
   p.b(0,0,0,1.519,1.091,.296,TEAL)
   for side in [-1,1]:
    p.b(side*.37,0,.154,.693,1.006,.069,CUP_COLOR)
    p.b(side*.371,.157,.204,.574,.557,.045,"62a994")
    p.b(side*.374,-.303,.203,.577,.246,.048,"62a994")
    p.oval(side*.101,-.074,.253,.052,.068,.06,SUN)
   p.b(0,.562,0,1.601,.083,.385,BARK)
  2:
   p.b(0,.125,0,1.479,.171,.19,"4b91a0")
   p.b(0,.209,0,1.586,.093,.43,WOOD)
   for side in [-1,1]:
    p.b(side*.641,-.11,0,.116,.365,.31,BARK)
    p.b(side*.34,.117,.123,.559,.137,.062,"9ed3e6")
    p.b(side*.34,.114,.177,.176,.028,.071,INK_COLOR)

const INK_COLOR="3b5e69"
func van(h,f,o):
 var spaces=f.spaces(o.van)
 if begin(str(["van",o.van,o.who]),Rect2(22,64,587,305),SKY):
  ortho(3.05,Vector3(0,3.38,10),Vector3(0,1.525,0))
  var p=painter()
  truck(p)
  put("van",p)
  for n in 12:
   var free=n in spaces
   p.b(0,0,0,.816,.614,.098,WHITE if free else "496e67")
   if not free:
    for j in 3:p.b((j-1)*.217,0,.063,.059,.414,.052,CUP_COLOR,-29)
   put(n,p,cell(n))
   p.b(0,0,0,.802,.601,.035,"ffdd76")
   put(n+12,p,cell(n)+Vector3(0,0,.072))
  for i in 3:
   furniture(p,i)
   put("load"+str(i),p)
  finish(p)
  neighbor(h,o.who,.54)
  cargo=[-1,-1,-1]
 animation(h,Vector3(-1.686,1.075,.059),"talk")
 var ready=-1 not in o.items
 var hint=f.LOADS[o.van][f.item]
 var guide=f.footprint(f.item,hint) if f.hint and not ready else []
 for n in 12:
  nodes[n+12].visible=n in guide
  if n in spaces:f.hot.append([Rect2(218+n%4*86,86+n/4*65,86,65),"cell",n])
 for i in 3:
  var code=int(o.items[i])
  var obj=nodes["load"+str(i)]
  if code!=cargo[i]:
   cargo[i]=code
   loaded_at[i]=h.time
  obj.visible=code>=0
  if not obj.visible:continue
  var size=f.dims(i,code)
  var fall=1.-smoothstep(0.,.28,h.time-loaded_at[i])
  obj.position=cell(code%12)+Vector3((size.x-1)*.43,-(size.y-1)*.331+.131*fall,.224+fall*.512)
  obj.rotation.z=(PI*.5 if code>=12 else 0.)+.047*fall
  obj.scale=Vector3(.748,1.277,1.) if code>=12 and i!=1 else (Vector3(.729,1.302,1.) if code>=12 else Vector3.ONE)
 paint(h)
 if guide:h.dot(259+hint%4*86,116+hint%12/4*65,7,f.A.RUST)

func cell(n):
 return Vector3(-.565+n%4*.86,2.59-n/4*.661,.338)

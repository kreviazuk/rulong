extends RefCounted

const P = preload("enamel.gd")
const Run = preload("../rules/run.gd")
const X = -13.3
const R = 1.68
const H = 3.16
const STEEL = "3a5670"
const SILVER = "90b3c0"
const WOOD = "944728"
const CEDAR = "c77637"
const DUSK = "58322b"
var kiosk:MeshInstance3D
var chairs := []
var wheels := []
var span:float
var journey := 0.

func _point(down:float,side:float) -> Vector3:
 # At the terminals the seat is at boarding height. A shallow catenary
 # between each pair of towers keeps the hangers exactly on the rope.
 var u := clampf(down/span,0.,1.)
 var rise := minf(1.,minf(u,1.-u)*6.)
 var sag := .69*sin(fposmod(u*6.,1.)*PI)
 var y := Run.height_at("pine",down)+H+rise*5.6-sag
 return Vector3(X+R*side,y,-down)

func build(root:Node3D,p:P,quality:int):
 span = Run.length_of("pine")
 for i in 7:
  var d := i*span/6.
  var peak := _point(d,0.)
  var toe := Vector3(X,Run.height_at("pine",d)-.88,-d)
  p.pin(toe,peak,.201,STEEL)
  p.pin(toe,toe+Vector3.UP*1.83,.329,P.RED)
  p.pin(toe+Vector3.UP*1.47,toe+Vector3.UP*1.69,.338,P.CREAM)
  if i%6==0:
   _terminal(root,p,peak)
   continue
  for side in [-1.,1.]:
   var axle := peak+Vector3(R*side,-.21,0)
   p.pin(peak-Vector3.UP*.27,axle,.11,STEEL)
   p.pin(peak-Vector3.UP*1.32,axle,.079,STEEL)
   p.pin(axle-Vector3.RIGHT*.162,axle+Vector3.RIGHT*.162,.193,P.INK)
   p.pin(axle-Vector3.RIGHT*.179,axle+Vector3.RIGHT*.179,.109,P.SUN)
  p.box(peak,Vector3(1.23,.18,.77),P.RED)
  p.box(peak+Vector3.UP*.117,Vector3(1.28,.081,.8),P.ICE)
 for side in [-1.,1.]:
  for j in 120:
   p.pin(_point(span*j/120.,side),_point(span*(j+1)/120.,side),.034,P.INK)
 p.put(root)
 var chair := _chair(p)
 for i in (14 if quality>0 else 10):
  chairs.append(p.put(root,Vector3.ZERO,chair))
 var base := _point(span,1.)-Vector3.UP*H
 for i in 18:
  p.box(base+Vector3(.94,.078,-.27*i),Vector3(3.61,.161,.26),CEDAR if i%2 else "dc8c52")
 for side in [-.788,2.72]:
  for z in [0.,-2.28,-4.56]:
   var at := base+Vector3(side,.138,z)
   p.pin(at,at+Vector3.UP*.876,.052,WOOD)
   p.oval(at+Vector3.UP*.911,Vector3(.086,.062,.086),P.CREAM)
  for y in [.56,.98]:
   p.pin(base+Vector3(side,y,0),base+Vector3(side,y,-4.56),.043,P.RED)
 p.put(root)
 _waiting(root,p,base+Vector3(2.15,.15,-.56),P.PINE)
 _waiting(root,p,base+Vector3(2.07,.15,-1.82),"965189")
 kiosk = hut(root,p,base+Vector3(5.,0,.52),PI+.17,true)
 hut(root,p,Vector3(-17.9,.45,3.15),.19,true)

func _terminal(root,p,peak:Vector3):
 # A marked spoke and the gap between the spokes make the sheave's
 # rotation readable even at the reduced refresh rate.
 p.put(root)
 for i in 32:
  var a := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/32.)*R
  var b := Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/32.)*R
  p.slat(a,b,.167,.186,P.RED if i%8 else P.CREAM)
  if i%4==0:p.pin(Vector3.ZERO,a,.067,P.SUN if i==0 else STEEL)
 p.pin(Vector3.DOWN*.16,Vector3.UP*.16,.31,P.SUN)
 wheels.append(p.put(root,peak))
 p.box(peak+Vector3.UP*.46,Vector3(4.59,.358,2.56),P.PINE)
 p.box(peak+Vector3.UP*.633,Vector3(4.65,.058,2.594),P.SUN)
 p.box(peak+Vector3.UP*.769,Vector3(4.73,.224,2.68),P.ICE)
 for side in [-1.,1.]:
  for j in 9:
   p.oval(peak+Vector3((j-4)*.51,.287,side*1.244),Vector3.ONE*.083,P.SUN)

func _chair(p) -> Mesh:
 p.pin(Vector3(0,H+.108,0),Vector3(0,2.41,0),.049,STEEL)
 p.pin(Vector3(0,H-.037,-.13),Vector3(0,H-.037,.13),.077,P.INK)
 for side in [-1.,1.]:
  var shoulder := Vector3(.808*side,1.912,.28)
  p.pin(Vector3(0,2.52,0),shoulder,.042,STEEL)
  p.pin(shoulder,Vector3(.808*side,.376,.28),.045,STEEL)
  p.pin(Vector3(.808*side,1.1,.28),Vector3(.808*side,.762,-.433),.031,SILVER)
  p.oval(Vector3(.808*side,1.1,.28),Vector3.ONE*.063,P.SUN)
 p.pin(Vector3(-.813,.762,-.433),Vector3(.813,.762,-.433),.048,P.INK)
 p.box(Vector3(0,.363,0),Vector3(1.71,.134,.673),P.RED)
 p.box(Vector3(0,.447,0),Vector3(1.58,.082,.648),STEEL)
 p.box(Vector3(0,.688,.341),Vector3(1.71,.664,.144),P.RED)
 p.box(Vector3(0,.701,.435),Vector3(1.69,.111,.069),P.CREAM)
 for j in 7:
  p.box(Vector3((j-3)*.211,.719,.243),Vector3(.199,.434,.08),STEEL)
 return p.mesh()

func _waiting(root,p,at,hex):
 for side in [-1.,1.]:
  var foot := Vector3(.15*side,0,0)
  p.pin(foot,foot+Vector3.UP*.638,.106,P.INK)
  p.box(foot+Vector3.UP*.046,Vector3(.178,.072,1.41),hex)
  p.oval(foot+Vector3(0,.139,-.021),Vector3(.118,.137,.186),P.CREAM)
  p.pin(Vector3(.202*side,.949,0),Vector3(.37*side,.681,-.18),.101,hex)
  p.pin(Vector3(.379*side,.743,-.21),Vector3(.487*side,0,.51),.016,P.INK)
 p.oval(Vector3(0,.79,0),Vector3(.318,.412,.271),hex)
 p.oval(Vector3(0,1.255,0),Vector3(.331,.316,.311),"563b45")
 p.oval(Vector3(0,1.319,0),Vector3(.348,.314,.344),hex)
 p.oval(Vector3(0,1.279,0),Vector3(.367,.081,.357),P.CREAM)
 p.oval(Vector3(0,1.634,0),Vector3.ONE*.101,P.SUN)
 p.put(root,at).rotation.y = PI-.59

func hut(root,p,at:Vector3,yaw:float,shop:bool):
 p.box(Vector3(0,.82,0),Vector3(4.08,3.34,3.08),WOOD)
 for i in (9 if shop else 3):
  p.box(Vector3(0,.171+i*.255,1.55),Vector3(4.32,.233,.159),CEDAR if i%3 else "df9151")
 for side in [-1.,1.]:
  p.box(Vector3(1.018*side,3.,0),Vector3(2.98,.22,4.16),DUSK,-side*.56)
  p.box(Vector3(1.052*side,3.21,0),Vector3(3.,.261,4.19),P.ICE,-side*.56)
  p.box(Vector3(1.304*side,1.309,1.708),Vector3(.988,1.187,.118),DUSK)
  p.box(Vector3(1.304*side,1.319,1.779),Vector3(.84,1.02,.053),P.SUN)
  p.box(Vector3(1.304*side,1.319,1.823),Vector3(.851,.07,.053),WOOD)
  p.box(Vector3(1.304*side,1.319,1.823),Vector3(.067,1.018,.053),WOOD)
  p.box(Vector3(1.304*side,.711,1.893),Vector3(1.169,.144,.344),P.PINE)
  p.box(Vector3(1.304*side,.816,1.925),Vector3(1.17,.085,.346),P.ICE)
  p.box(Vector3(2.091*side,1.223,.125),Vector3(.166,1.169,1.387),DUSK)
  p.box(Vector3(2.171*side,1.223,.125),Vector3(.049,.916,1.121),P.SUN)
  p.box(Vector3(2.217*side,1.223,.125),Vector3(.053,.931,.087),WOOD)
 p.tri(Vector3(-2.119,2.375,1.594),Vector3(2.119,2.375,1.594),Vector3(0,3.693,1.594),WOOD,Vector3.BACK)
 p.box(Vector3(0,.61,1.687),Vector3(1.2,2.809,.168),P.PINE)
 p.box(Vector3(0,1.351,1.781),Vector3(.839,.837,.031),P.SUN)
 p.box(Vector3(-.888,3.351,-.53),Vector3(.517,1.928,.53),WOOD)
 p.box(Vector3(-.888,4.317,-.53),Vector3(.648,.211,.671),P.ICE)
 if shop:
  p.box(Vector3(0,2.529,1.766),Vector3(3.32,.69,.171),P.SUN)
  p.box(Vector3(0,2.529,1.788),Vector3(3.23,.593,.172),P.PINE)
  for i in 15:
   var x := (i-7.)*.292
   p.oval(Vector3(x,2.051,1.946),Vector3(.067,.096,.067),P.CREAM if i%2 else P.SUN)
  for side in [-1.,1.]:
   for i in 3:
    p.oval(Vector3(side*(1.+i*.43),.006,1.84),Vector3(.495,.254,.643),P.ICE)
 var cabin = p.put(root,at)
 cabin.rotation.y = yaw
 if shop:p.lettering(cabin,Vector3(0,2.53,1.89),"FROSTPINE",.44)
 return cabin

func step(lift:float,t:float,riding:bool):
 var loop := 2.*(span+PI*R)
 # The straight uphill section is traversed once from the valley.
 journey = span*lift if riding else fposmod(t*1.78,loop)
 for wheel in wheels:wheel.rotation.y = -journey/R
 for i in chairs.size():
  var u := fposmod(journey+i*loop/chairs.size(),loop)
  var seat:Node3D = chairs[i]
  var turn := .0
  if u<=span:
   seat.position = _point(span-u,1.)
  elif u<span+PI*R:
   turn = (u-span)/R
   seat.position = _point(0,0.)+Vector3.RIGHT.rotated(Vector3.UP,-turn)*R
  elif u<2.*span+PI*R:
   turn = PI
   seat.position = _point(u-span-PI*R,-1.)
  else:
   turn = PI+(u-2.*span-PI*R)/R
   seat.position = _point(span,0.)+Vector3.RIGHT.rotated(Vector3.UP,-turn)*R
  seat.position.y -= H
  seat.rotation.y = PI-turn

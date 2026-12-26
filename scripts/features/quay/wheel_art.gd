extends "res://scripts/features/quay/pier_art.gd"

# Suspension pins travel on the rim. Gondolas are siblings of the rotor
# so their floors stay level without per-frame counter-rotations.
const COUNT=16
const RADIUS=8.55
const HUB=Vector3(0,11.72,0)
const PERIOD=96.
const JADE="186466"
const PAINT=["e84c50","1aa4a1","f19635","4976be","cd467c","66ad62","ec6e3c","8167b6"]
var rotor:Node3D
var cabins=[]
var range_end=0.
var last_turn=-1.

func build(s,q):
 var base=_group(s,"SkyWheel",q.WHEEL)
 range_end=[98.,127.,164.][s.quality]
 _platform()
 _supports()
 _finish(s,base,range_end)
 _solid(s,base,6.3,20.7,2.18)
 rotor=Node3D.new()
 rotor.name="Rim"
 rotor.position=HUB
 base.add_child(rotor)
 _truss()
 _finish(s,rotor,range_end)
 _lights(s.quality)
 _finish(s,rotor,[68.,96.,128.][s.quality],true)
 for i in COUNT:
  _cabin(s,base,i)
 for side in SIDES:
  s.bulb(base.position+Vector3(side*4.2,1.93,-2.26),"ffbb79",5.,4.6)
 turn(0.)

func _platform():
 # The ticket gate opens onto a planked platform between the two frames.
 for part in [[.19,12.6,.38,4.36,JADE],[.405,12.61,.065,4.38,BRASS],[.502,12.53,.127,4.31,WOOD]]:
  boxes._box(0,part[0],0,part[1],part[2],part[3],part[4])
 for i in 28:
  boxes._box((i-13.5)*.445,.58,0,.43,.043,4.25,"da995e" if i%2==0 else "f2b572")
 for side in SIDES:
  for x in [-6.,-4.5,-3.,-1.5,0.,1.5,3.,4.5,6.]:
   if side<0. and absf(x)<3.:continue
   var p=Vector3(x,1.,side*2.04)
   _disk(p,.069,.87,JADE)
   _ball(p+Vector3.UP*.46,Vector3.ONE*.184,GLOW)
   if x<6. and (side>0. or x< -3. or x>=3.):
    for h in [-.18,.292]:_rod(p+Vector3.UP*h,p+Vector3(1.5,h,0),.044,BRASS)
  for h in [.82,1.292]:
   _rod(Vector3(6.*side,h,-2.04),Vector3(6.*side,h,2.04),.055,BRASS)

func _supports():
 _disk(HUB,.455,3.7,INK,Vector3.BACK)
 for side in SIDES:
  var front=Vector3.BACK*side
  var axle=HUB+front*1.65
  for leg in SIDES:
   var foot=Vector3(4.*leg,.642,side*1.81)
   var axis=foot.direction_to(axle)
   _rod(foot,axle,.236,JADE)
   _rod(foot+front*.206,axle+front*.206,.068,MILK)
   _disk(foot+Vector3.UP*.088,.39,.32,INK)
   for t in [.02,.21,.8]:_disk(foot.lerp(axle,t),.275,.155,BRASS,axis)
  # Enamel compass dial and eight pointed star on the fixed hub.
  for part in [[1.77,1.26,.34,JADE],[1.953,1.129,.08,BRASS],[2.029,1.025,.094,INK]]:
   _disk(HUB+front*part[0],part[1],part[2],part[3],front)
  var badge=HUB+front*2.118
  _disk(badge,.365,.127,GLOW,front)
  for j in 8:
   var tip=badge+_radial(j*PI*.25)*(.956 if j%2==0 else .737)
   for sign_side in SIDES:
    _rod(badge+_radial((j+.5*sign_side)*PI*.25)*.29,tip,.052,GLOW if j%2==0 else BRASS)

func _truss():
 for side in SIDES:
  var plane=Vector3.BACK*(1.114*side)
  _ring(plane,RADIUS,.124,JADE,Basis.IDENTITY,COUNT*4)
  _ring(plane,RADIUS-.54,.086,RED,Basis.IDENTITY,COUNT*4)
  _ring(plane,3.33,.083,BRASS,Basis.IDENTITY,COUNT*2)
  for i in COUNT:
   var a=TAU*i/COUNT
   var tip=plane+_radial(a)*RADIUS
   var petal=plane+_radial(a+PI/COUNT)*3.33
   _rod(plane,tip,.088,MILK)
   _rod(plane+_radial(a)*1.65,petal,.055,SEA)
   _rod(petal,plane+_radial(a+TAU/COUNT)*(RADIUS-.54),.055,SEA)
   var brace=plane+_radial(a+PI/COUNT)*(RADIUS-.54)
   _rod(tip,brace,.044,BRASS)
   _rod(brace,plane+_radial(a+TAU/COUNT)*RADIUS,.044,BRASS)
   _disk(tip,.213,.33,BRASS,Vector3.BACK)
   if side<0.:_rod(tip,tip-plane*2.,.086,INK)

func _lights(quality):
 # Match the spoke spacing at every detail level. The shore material
 # controls sunset, night emission and the town's blackout state.
 for side in SIDES:
  var plane=Vector3.BACK*side*1.241
  for i in COUNT:
   var a=TAU*i/COUNT
   var axis=_radial(a)
   var tint=[ROSE,ICE,GLOW,ICE][i%4]
   var steps=2 if quality==0 else 5
   for j in steps:
    var rim=plane+_radial(a+TAU*j/(steps*COUNT))*RADIUS
    _ball(rim,Vector3.ONE*(.285 if j==0 else .138),GLOW if j==0 else tint)
   for j in (3 if quality==0 else 6):
    _ball(plane+axis*(1.72+j*(2.25 if quality==0 else 1.14)),Vector3.ONE*.148,tint)

func _cabin(s,base,i):
 # A bell-shaped canopy, six glazing bars and a gold belt. One instanced
 # draw per moving carriage, including its suspension and underframe.
 var paint=PAINT[i%PAINT.size()]
 for part in [[-.123,.092,.246,INK],[-.283,.312,.124,BRASS],
    [-.433,.681,.191,paint],[-.554,.895,.122,paint],[-.644,.901,.065,GLOW],
    [-1.068,.741,.802,"f1b473"],[-1.495,.798,.103,MILK],
    [-1.753,.831,.428,paint],[-1.993,.722,.087,BRASS],
    [-2.083,.606,.117,INK]]:
  _disk(Vector3.UP*part[0],part[1],part[2],part[3])
 for j in 6:
  var p=Vector3(0,-1.068,.747).rotated(Vector3.UP,TAU*j/6.)
  _disk(p,.047,.835,MILK)
 var car=_batch(s,base,bars,cylinder,range_end)
 car.name="Gondola"+str(i)
 cabins.append(car)

func turn(seconds):
 var angle=fposmod(seconds,PERIOD)*TAU/PERIOD
 rotor.rotation.z=angle
 for i in cabins.size():
  cabins[i].position=HUB+_radial(angle+TAU*i/COUNT)*RADIUS
 last_turn=seconds

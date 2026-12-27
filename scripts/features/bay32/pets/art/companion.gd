extends RefCounted

const Pelt=preload("res://scripts/features/bay32/pets/art/pelt.gd")
const OFFSET=[.0,.5,.5,.0]
const PALM=Vector3(0,-.102,.284)

var rig:Skeleton3D
var skin:MeshInstance3D
var stage:Node
var cat:=false
var young:=false
var bond:=0.
var personality:=0
var elapsed:=.0
var phase:=.0
var moving:=.0
var tempo:=.0
var sit:=.0
var bow:=.0
var leap_time:=.0
var pleased:=.0
var attentive:=.0
var head:=Transform3D.IDENTITY
var body:=Transform3D.IDENTITY
var radius:=1.
var tail_points:=PackedVector3Array()
var lead_points:=PackedVector3Array()
var lead_side:=1.
var cache:Dictionary={}

func mount(parent:Node3D,profile:Dictionary,quality:int):
 release()
 stage=parent
 while stage!=null and not stage.has_method("ground_height"):stage=stage.get_parent()
 cat=profile.species=="cat"
 young=profile.young
 bond=clampf(profile.bond*.01,0.,1.)
 personality=int(profile.get("trait",0))
 radius=(.9 if cat else 1.)*(.71+.085*int(profile.get("growth",0)) if young else 1.)
 var key:=[cat,young,profile.name=="Cream",profile.get("coat",""),quality]
 if not cache.has(key):
  if cache.size()>=4:cache.erase(cache.keys()[0])
  cache[key]=Pelt.new().make(profile,quality)
 rig=Skeleton3D.new()
 rig.name="Companion"
 parent.add_child(rig)
 rig.scale=Vector3.ONE*radius
 for j in Pelt.JOINTS:
  rig.add_bone("Joint%d"%j)
 skin=MeshInstance3D.new()
 skin.name="Froth" if cat else "Pup"
 skin.mesh=cache[key]
 skin.layers=4
 skin.skin=rig.create_skin_from_rest_transforms()
 skin.skeleton=NodePath("..")
 # Include the rider's end of the lead even when the pet leaves the frame.
 skin.custom_aabb=AABB(Vector3(-3.,-.5,-3.),Vector3(6.,3.,6.))
 rig.add_child(skin)
 tail_points.resize(Pelt.TIP-Pelt.TAIL+1)
 lead_points.resize(Pelt.CLIP-Pelt.LEAD)
 lead_side=1.
 elapsed=0.
 phase=0.
 moving=0.
 tempo=0.
 sit=0.
 bow=0.
 leap_time=0.
 pleased=0.
 attentive=0.
 pose(0.,0.,"follow",Vector3.ZERO,false)

func release():
 if is_instance_valid(rig):rig.free()
 rig=null
 skin=null
 stage=null

func mouth()->Vector3:
 return rig.to_global(head*(Vector3(0,-.102,.242) if cat else PALM))

func crown()->Vector3:
 return rig.to_global(head*Vector3(0,.216,.02))

func pose(dt:float,speed:float,action:String,hand:Vector3,leashed:bool):
 if not is_instance_valid(rig):return
 var delta:=clampf(dt,0.,.1)
 var quick:=1.-exp(-delta*13.)
 var gentle:=1.-exp(-delta*7.)
 var pace:=speed/radius
 elapsed+=delta
 moving=lerpf(moving,smoothstep(.025,.45,pace),quick)
 tempo=lerpf(tempo,smoothstep(.8,3.,pace),quick)
 # The planted arc is proportional to distance, not time spent walking in place.
 var stride:=lerpf(.42,1.22,smoothstep(.3,4.3,pace))
 phase=fposmod(phase+minf(5.4,pace/stride)*delta,1.)
 var still:=1.-moving
 sit=lerpf(sit,still if action in ["stay","wait"] else 0.,gentle)
 bow=lerpf(bow,1. if action in ["pickup","deliver"] else 0.,quick)
 leap_time=leap_time+delta if action=="pounce" else 0.
 pleased=lerpf(pleased,1. if action=="pet" else 0.,gentle)
 attentive=lerpf(attentive,1. if action in ["come","return","pet"] else 0.,gentle)
 var t:=elapsed*(1.25 if young else 1.)
 var cycle:=phase*TAU
 var breath:=sin(t*(3.2 if cat else 3.9))
 var bounce:=-cos(2.*cycle)*moving
 var playful:=sin(clampf(leap_time/.56,0.,1.)*PI)
 var swing:=sin(cycle)*moving
 var pitch:=-.51*sit+.39*bow-.37*playful+.08*bounce*tempo
 var height:=.286+.007*breath+(.012+.012*tempo)*bounce-.063*sit-.043*bow+.066*playful
 body=Transform3D(Basis.from_euler(Vector3(pitch,.067*swing,.063*swing)),
  Vector3(.014*swing,height,-.068-.025*sit))
 rig.set_bone_pose(Pelt.BODY,body)
 _look(t,breath,bounce,swing,playful,action)
 for i in 4:_paw(i,stride,playful)
 _tail(t,action)
 _leash(hand,leashed)

func _look(t:float,breath:float,bounce:float,swing:float,jump:float,action:String):
 var inspect:=(1.-moving)*(1.-bow)*(1.-pleased)
 var curious:=sin(t*1.42)*smoothstep(.43,.9,sin(t*1.67))*inspect
 var tilt:=.12*curious+.21*sin(t*4.)*pleased+.083*sit
 var yaw:=.34*curious-.042*swing
 var pitch:=-.12-.2*attentive+.82*bow+.06*bounce-.2*jump+.034*breath
 var neck:=body*Vector3(0,.114,.202)
 var size:=1.09 if young else 1.
 head=Transform3D(Basis.from_euler(Vector3(pitch,yaw,tilt)).scaled(Vector3.ONE*size),
  neck+Vector3(0,.105+.012*bounce-.036*bow-.018*pleased,.082))
 rig.set_bone_pose(Pelt.HEAD,head)
 var blink_period:=(3.63 if cat else 4.19)+personality*.28
 var blink:=smoothstep(.0,.1,absf(fposmod(t+.81,blink_period)-.13))
 var gaze:=maxf(.018,blink*(1.-smoothstep(.28,.72,pleased)))
 var origin:=Vector3(0,Pelt.EYE_Y,0)
 rig.set_bone_pose(Pelt.EYES,head*Transform3D(Basis.from_scale(Vector3(1,gaze,1)),origin))
 rig.set_bone_pose(Pelt.LIDS,head*Transform3D(Basis.IDENTITY,origin if gaze<.27 else Vector3(0,0,-.153)))
 var showing:=0.035 if action in ["return","pickup","deliver"] else .78+.19*breath
 rig.set_bone_pose(Pelt.TONGUE,head*Transform3D(Basis.from_scale(Vector3.ONE*showing),Vector3(0,-.111,.232)))
 for side in [-1,1]:
  var flick:=smoothstep(.81,1.,sin(3.7*t+side))*sin(14.*t+side)
  var roll:float=side*(.17*flick+.12*pleased-.12*attentive+.09*bounce)
  var flap:=(-.3*flick if cat else -.14*bounce+.14*tempo+.024*breath)
  var pin:=Vector3(Pelt.EAR_X*side,Pelt.EAR_Y,Pelt.EAR_Z)
  if cat:pin.x*=.83
  var ear:=Transform3D(Basis.from_euler(Vector3(flap,.08*swing,roll)),pin)
  rig.set_bone_pose(Pelt.LEFT if side<0 else Pelt.RIGHT,head*ear)

func _paw(i:int,stride:float,jump:float):
 var rear:=i>=2
 var side:=1. if i%2 else -1.
 var pin:=body*Vector3(.106*side,-.017,-.14 if rear else .148)
 # Lateral-sequence walk, diagonal trot, then a short suspended canter.
 var offset:float=OFFSET[i]
 if rear:offset+=lerpf(.18 if cat else .24,0.,tempo)
 var stride_phase:=fposmod(phase+offset,1.)
 var stance:=lerpf(.63,.36,tempo)
 var swing:=clampf((stride_phase-stance)/(1.-stance),0.,1.)
 var planted:=clampf(stride_phase/stance,0.,1.)
 var arc:=(.5-planted+smoothstep(0.,1.,swing))*stride*stance*moving
 var lift:=sin(PI*swing)*moving
 var z:=(-.219+.126*sit if rear else .101+.106*bow+.105*jump)+arc
 var foot:=Vector3(.113*side,0,z)
 if stage!=null:
  var world:=rig.to_global(foot)
  var ground:float=stage.ground_height(Vector2(world.x,world.z))
  foot.y=clampf((ground-world.y)/radius,-.147,.185)
 foot.y+=.046+(.067+.045*tempo)*lift+(0. if rear else jump*.22)
 # Solve the elbow backwards and the stifle forwards. The two paw contacts
 # remain level as the body pitches to sit or reach the ball.
 var span:=foot-pin
 var bend:=Vector3(0,span.z,-span.y).normalized()
 var fold:=sqrt(maxf(.0004,.137*.137-span.length_squared()*.25))
 var joint:=pin+span*.5+bend*fold*(1. if rear else -1.)
 var j:=Pelt.LEGS+i*3
 _limb(j,pin,joint)
 _limb(j+1,joint,foot)
 var roll:=-.41*sin(swing*TAU)*moving
 rig.set_bone_pose(j+2,Transform3D(Basis(Vector3.RIGHT,roll),foot))

func _limb(j:int,base:Vector3,end:Vector3):
 var v:=end-base
 var basis:=Basis(Quaternion(Vector3.DOWN,v.normalized()))*Basis.from_scale(Vector3(1,v.length()/.135,1))
 rig.set_bone_pose(j,Transform3D(basis,base))

func _tail(t:float,action:String):
 var energy:=maxf(pleased,attentive)
 if action in ["fetch","pounce"]:energy=1.
 var freq:=3.3 if cat else 7.3+personality*.72
 var wag:=.27+.48*energy+.22*tempo+.17*bond
 tail_points[0]=body*Vector3(0,.042,-.244)
 for i in range(1,tail_points.size()):
  var k:=i*.125
  var arc:=(.52+1.63*k if cat else .22+1.91*k)-sit*.79+.09*sin(t*2.5-k)
  var yaw:=sin(t*freq-k*1.4)*wag
  if cat:yaw+=.34*sin(t*1.61+k)
  var v:=Vector3(sin(yaw),sin(arc),-cos(arc)*cos(yaw)).normalized()
  tail_points[i]=tail_points[i-1]+v*(.083 if cat else .058)
 _curve(Pelt.TAIL,tail_points)

func _curve(first:int,path:PackedVector3Array):
 var across:=Vector3.RIGHT
 for k in path.size():
  var dir:=(path[mini(path.size()-1,k+1)]-path[maxi(0,k-1)]).normalized()
  if absf(dir.dot(across))>.998:across=Vector3.UP
  var depth:=across.cross(dir).normalized()
  across=dir.cross(depth)
  rig.set_bone_pose(first+k,Transform3D(Basis(across,dir,depth),path[k]))

func _leash(hand:Vector3,leashed:bool):
 var anchor:=body*Pelt.RING
 if not leashed:
  # Collapse the strap rings inside the chest while the pet plays off lead.
  for i in range(Pelt.LEAD,Pelt.JOINTS):rig.set_bone_pose(i,body)
  return
 var grip:=rig.to_local(hand)
 var delta:=grip-anchor
 var slack:=lerpf(.22,.022,smoothstep(.61,1.8,delta.length()*radius))/radius
 # Guide a slack lead around one shoulder. Keep that side through small
 # head turns so the lead doesn't flip when looking straight up at Alex.
 if absf(delta.x)>.16:lead_side=signf(delta.x)
 var line=Vector2(delta.x,delta.z)
 var face=Vector2(head.origin.x-anchor.x,head.origin.z-anchor.z)
 var across=Geometry2D.get_closest_point_to_segment(face,Vector2.ZERO,line)
 var bend=(1.-smoothstep(.08,.33,across.distance_to(face)))*smoothstep(.04,.33,delta.z)
 var around=Vector3(lead_side,0.,0.)
 var first=anchor+around*.55-Vector3.BACK*.09
 var second=grip+around*.40-Vector3.BACK*.23
 for i in lead_points.size():
  var a:=float(i)/(lead_points.size()-1)
  var p:=anchor.lerp(grip,a).lerp(anchor.bezier_interpolate(first,second,grip,a),bend)
  p.y-=4.*a*(1.-a)*slack
  p.y=maxf(.091,p.y)
  lead_points[i]=p
 _curve(Pelt.LEAD,lead_points)
 var dir:=(lead_points[1]-anchor).normalized()
 rig.set_bone_pose(Pelt.CLIP,Transform3D(Basis(Quaternion(Vector3.UP,dir)),anchor))

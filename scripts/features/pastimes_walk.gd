extends RefCounted

# The puppy and every mesh belong to the current street's SubViewport.
var pup
var tail
var legs=[]
var last=Vector2.INF
var pos=Vector2.ZERO
var pace=0.
var rolling=0.
var unit

func oval(stage,parent,p,scale,color):
 var m=MeshInstance3D.new()
 m.mesh=unit
 m.material_override=stage.pigment(color)
 m.layers=4
 m.position=p
 m.scale=scale
 parent.add_child(m)
 return m

func build(stage,id):
 unit=SphereMesh.new()
 unit.radial_segments=12
 unit.rings=6
 pup=Node3D.new()
 pup.name="WalkingPuppy"
 stage.add_child(pup)
 var coat=["c87735","ffdf9e"][id]
 var ear=["7a4129","d19756"][id]
 var white="fff2d8"
 var black="302627"
 oval(stage,pup,Vector3(0,.285,-.05),Vector3(.347,.36,.58),coat)
 oval(stage,pup,Vector3(0,.344,.14),Vector3(.36,.14,.34),"209a97")
 oval(stage,pup,Vector3(0,.488,.212),Vector3(.464,.445,.4),coat)
 oval(stage,pup,Vector3(0,.444,.381),Vector3(.247,.15,.142),white)
 oval(stage,pup,Vector3(0,.471,.447),Vector3(.078,.059,.044),black)
 oval(stage,pup,Vector3(0,.39,.417),Vector3(.061,.08,.032),"e06662")
 legs=[]
 for sign_x in [-1.,1.]:
  oval(stage,pup,Vector3(.201*sign_x,.523,.226),Vector3(.144,.28,.183),ear).rotation.z=sign_x*.34
  oval(stage,pup,Vector3(.093*sign_x,.528,.394),Vector3(.052,.065,.039),black)
  oval(stage,pup,Vector3(.093*sign_x,.539,.414),Vector3(.016,.016,.015),white)
  for sign_z in [-1.,1.]:
   var leg=Node3D.new()
   leg.position=Vector3(.097*sign_x,.206,-.05+.158*sign_z)
   pup.add_child(leg)
   legs.append(leg)
   oval(stage,leg,Vector3(0,-.079,0),Vector3(.111,.182,.111),coat)
   oval(stage,leg,Vector3(0,-.147,.016),Vector3(.119,.11,.138),white)
 tail=Node3D.new()
 tail.position=Vector3(0,.34,-.27)
 pup.add_child(tail)
 oval(stage,tail,Vector3(0,.076,-.094),Vector3(.118,.115,.251),coat).rotation.x=.87
 oval(stage,tail,Vector3(0,.16,-.171),Vector3(.119,.12,.123),white)
 last=Vector2.INF

func indoors(home,p,dt):
 var room=home.stage
 if p.is_empty() or not is_instance_valid(room) or room.furniture==null or home.editor.trial:return
 if not is_instance_valid(pup) or pup.get_parent()!=room:
  build(room,p.id)
  pos=Vector2(-.31,.75)
 pup.visible=not room.editing
 if not pup.visible:return
 var hero=room.spots[0]
 if not available(home,pos):
  pup.visible=false
  for i in 12:
   var option=hero+Vector2.from_angle(i*PI/6.)*.94
   if available(home,option):
    pos=option
    pup.visible=true
    break
 pace+=dt*8.
 tail.rotation.y=.52*sin(pace)
 pup.rotation.y=lerp_angle(pup.rotation.y,atan2(hero.x-pos.x,hero.y-pos.y),minf(1.,dt*9.))
 pup.position=Vector3(pos.x,.022,pos.y)

func available(home,point):
 if not home.nav.allowed(point) or home.stage.spots[0].distance_to(point)<.56:return false
 for guest in home.stage.visitors:
  if guest.pos.distance_to(point)<.63:return false
 return true

func update(c,p,dt):
 if p.is_empty() or not p.follow or c.stage.travel=="bike" or c.stage.swim.wet(c.point) or c.stage.district.forest.riding:
  if is_instance_valid(pup):pup.visible=false
  last=Vector2.INF
  return 0.
 if not is_instance_valid(pup) or pup.get_parent()!=c.stage:build(c.stage,p.id)
 # Only actual per-frame steps count. Ignore a teleport or a freshly rebuilt street.
 var d=0. if last==Vector2.INF else c.point.distance_to(last)
 var forward=Vector2(-sin(c.heading),-cos(c.heading))
 var right=Vector2(forward.y,-forward.x)
 var goal=c.point-forward*.53+right*.68
 if c.stage._blocked(goal):
  goal=c.point-forward*.53-right*.68
  if c.stage._blocked(goal):goal=c.point-forward*.67
  if c.stage._blocked(goal):goal=c.point
 if last==Vector2.INF or d>.70:
  pos=goal
  pup.rotation.y=c.heading
  d=0.
 last=c.point
 var old=pos
 pos=pos.move_toward(goal,dt*(6. if goal.distance_to(pos)>1.4 else 4.))
 if c.stage._blocked(pos):pos=goal
 var moving=old.distance_squared_to(pos)>.00001
 pace+=dt*16.
 rolling=lerpf(rolling,1. if moving else 0.,minf(1.,dt*10))
 var dir=pos-old if moving else c.point-pos
 pup.rotation.y=lerp_angle(pup.rotation.y,atan2(dir.x,dir.y),minf(1.,dt*12))
 for i in legs.size():
  legs[i].rotation.x=(.57 if i in [0,3] else -.57)*sin(pace)*rolling
 tail.rotation.y=.57*sin(pace*.61)
 pup.visible=pos.distance_to(c.point)>.35
 pup.position=Vector3(pos.x,c.stage.ground_height(pos)+.044*absf(sin(pace))*rolling,pos.y)
 return d

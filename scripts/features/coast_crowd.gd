extends RefCounted

# Unnamed visitors only. The timetable, friendship and story actors stay in
# coast_neighbors. Simulate the whole town but borrow rigs just around Alex.
const Bay=preload("res://scripts/features/coast_bay.gd")
const Chat=preload("res://scripts/features/coast_crowd_chat.gd")
const CAP=[6,10,14]
const RANGE=[18.,25.,32.]
const REACH=2.35
# Opposite corners on the *unbent* pedestrian grid, count and signed speed.
# Offset the two directions on shared streets. No loop goes through traffic.
const LOOPS=[
 [Vector2(8.36,-18.95),Vector2(31.05,11.05),12,1.23],
 [Vector2(9.57,-47.13),Vector2(32.88,-17.16),10,-1.48],
 [Vector2(8.36,-78.92),Vector2(31.05,-48.94),8,1.07],
 [Vector2(32.94,-17.07),Vector2(68.94,12.94),10,-1.12],
 [Vector2(31.10,-48.91),Vector2(67.09,-18.91),11,1.51],
 [Vector2(32.94,-77.07),Vector2(68.94,-47.07),7,-1.19],
 [Vector2(67.07,-18.93),Vector2(103.07,11.07),8,1.05],
 [Vector2(68.93,-47.07),Vector2(104.93,-17.07),10,-1.32],
 [Vector2(67.07,-78.93),Vector2(103.07,-48.93),7,1.15],
 [Vector2(104.93,-17.07),Vector2(140.93,12.93),7,-1.09],
 [Vector2(103.07,-48.93),Vector2(139.07,-18.93),10,1.35],
 [Vector2(104.93,-77.07),Vector2(140.93,-47.07),8,-1.55],
 # Keep all existing identities and the same rig budget. Two more loops
 # cross South Harbor Street and share the centre approach in opposite lanes.
 [Vector2(32.91,12.39),Vector2(68.84,40.54),8,1.04],
 [Vector2(67.16,11.61),Vector2(103.09,41.28),8,1.13]
]
const COATS=["e48245","329596","9b7dc6","5276b3","7aaf68","ecad30","d55e71",
 "68abc3","c26248","6962a2","419369","e499a6","43608b","bb813e"]
const HAIR=["583331","292433","9f5539","433330","b37d4c","403438","7d4930"]

class Visitor:
 var loop:int
 var metres:float
 var rank:int
 var pos:Vector2
 var aside=Vector2.ZERO
 var yaw=0.
 var walking=true
 var gesture="walk"
 var wave=0.
 var noticed=false
 var elapsed=0.
 var last=0.
 var jogger=false

var people=[]
var pool=[]
var active={}
var density=-1
var dialogue=Chat.new()
var scan=0.
var clock=0.
var running_hour=false

func _init():
 for i in LOOPS.size():
  var loop=LOOPS[i]
  var gap=perimeter(loop)/loop[2]
  for j in loop[2]:
   var p=Visitor.new()
   p.loop=i
   # Irregular spacing and a low-discrepancy order keep each district busy
   # at lunch and leave a few isolated walkers after the last train.
   p.metres=gap*(j+fposmod(.48+i*.347,1.)+.14*sin(j*4.9+i))
   p.rank=(j*37+i*67)%100
   p.jogger=(j+i*2)%5==1
   people.append(p)

static func perimeter(loop):
 var size=loop[1]-loop[0]
 return 2.*(size.x+size.y)

static func _pavement(p):
 # The three approaches flatten out before they touch the timber deck.
 if p.y<=16.:return Bay.along(p)
 return Vector2(p.x,p.y+Bay.bend(p.x)*(1.-smoothstep(16.,28.,p.y)))

static func sample(loop,metres):
 var start=loop[0]
 var end=loop[1]
 var size=end-start
 var d=fposmod(metres,perimeter(loop))
 if d<size.x:return _pavement(start+Vector2(d,0))
 d-=size.x
 if d<size.y:return _pavement(Vector2(end.x,start.y+d))
 d-=size.y
 if d<size.x:return _pavement(end-Vector2(d,0))
 return _pavement(Vector2(start.x,end.y-(d-size.x)))

static func traffic(minutes,wet):
 var count=74
 if minutes<360 or minutes>=1320:count=17
 elif minutes<420 or minutes>=1170:count=36
 elif minutes<540 or (minutes>=690 and minutes<810) or (minutes>=1020 and minutes<1140):count=100
 return roundi(count*(.62 if wet else 1.))

func detach():
 active.clear()
 pool.clear()
 dialogue.clear()
 scan=0.

func _actor(stage,slot):
 var paint=stage.mat(7,6.+slot*.21)
 paint.set_shader_parameter("hour",stage.hours)
 paint.set_shader_parameter("street_coat",Color(COATS[slot]))
 paint.set_shader_parameter("street_hair",Color(HAIR[slot%HAIR.size()]))
 var scene=load("res://assets/coast/actors/mini_walker_"+("a" if slot%2==0 else "b")+".glb")
 var actor=stage.family._spawn(stage,scene,"walker_street_"+str(slot),paint)
 actor.lane=slot
 actor.body.scale=Vector3.ONE*(.928+.022*((slot*5)%8))
 for mesh in actor.body.find_children("*","MeshInstance3D",true,false):
  mesh.layers=4
  if stage.quality<2:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 pool.append(actor)
 return actor

func _speed(p):
 var base=LOOPS[p.loop][3]
 return signf(base)*2.41 if p.jogger and running_hour else base

func _select(c,in_motion):
 var stage=c.stage
 var cap=CAP[stage.quality]
 var radius=RANGE[stage.quality]
 var ranked=[]
 for id in people.size():
  var p=people[id]
  # Outside the active pool, integrate once per visibility scan, never
  # once per render frame. The distance still advances at the same speed.
  if not active.has(id):
   p.metres+=(clock-p.last)*_speed(p)
   p.last=clock
  # A timetable change shouldn't remove someone in the middle of a wave.
  if p.rank>=density and not (in_motion and active.has(id) and p.pos.distance_squared_to(c.point)<25.):continue
  var spot=sample(LOOPS[p.loop],p.metres)
  var dist=spot.distance_squared_to(c.point)
  if dist>radius*radius:continue
  # Keep the nearest people ready when turning. Other streets only get
  # skeletons when they are actually in the camera's field of view.
  if dist>49. and not stage.cam.is_position_in_frustum(Vector3(spot.x,.95,spot.y)):continue
  ranked.append([dist*(.78 if active.has(id) else 1.),id])
 ranked.sort_custom(func(a,b):return a[0]<b[0])
 var keep=[]
 for i in mini(cap,ranked.size()):keep.append(ranked[i][1])
 for id in active.keys():
  if id in keep:continue
  active[id].body.visible=false
  active.erase(id)
 var busy=active.values()
 for id in keep:
  if active.has(id):continue
  var slot=0
  while slot<pool.size() and pool[slot] in busy:slot+=1
  var actor=pool[slot] if slot<pool.size() else _actor(stage,slot)
  active[id]=actor
  busy.append(actor)
  var p=people[id]
  var loop=LOOPS[p.loop]
  p.pos=sample(loop,p.metres)
  p.aside=Vector2.ZERO
  p.elapsed=0.
  p.noticed=false
  p.wave=0.
  var dir=sample(loop,p.metres+loop[3]*.15)-p.pos
  p.yaw=atan2(-dir.x,-dir.y)
  actor.phase=fposmod(id*.37,1.)
  actor.delay=0.

func _advance(c,p,dt,occupied):
 var loop=LOOPS[p.loop]
 var pos=sample(loop,p.metres)
 var delta=c.point-pos
 var near=delta.length_squared()<5.29
 if near and not p.noticed and c.mode=="walk" and c.guide.destination<0 and c.stage.travel=="walk":
  p.wave=2.8
 if not near:p.wave=0.
 p.noticed=near
 p.wave=maxf(0.,p.wave-dt)
 if p.wave<=0.:
  p.metres+=dt*_speed(p)
  pos=sample(loop,p.metres)
  delta=sample(loop,p.metres+.12*loop[3])-pos
 if delta.length_squared()>.0001:
  var turn=atan2(-delta.x,-delta.y)
  p.yaw=lerp_angle(p.yaw,turn,1.-exp(-dt*9.))
 # Yield to the player, named characters and anyone already using this
 # crossing. The detour never changes a visitor's actual loop or direction.
 var side=Vector2.ZERO
 for spot in occupied:
  var gap=pos-spot
  if gap.length_squared()>=1.44:continue
  var right=Vector2(cos(p.yaw),-sin(p.yaw))
  if gap.dot(right)<0.:right=-right
  side=right*maxf(0.,1.06-gap.dot(right))
  if pos.x+side.x<8. or c.stage._blocked(pos+side):side=-side
  break
 var move=p.aside.move_toward(side,dt*3.7)
 if move!=Vector2.ZERO and (pos.x+move.x<8. or c.stage._blocked(pos+move)):move=Vector2.ZERO
 p.aside=move
 p.pos=pos+move
 p.walking=p.wave<=0.
 p.gesture="walk" if p.walking else ("wave" if p.wave>1.4 else "look")
 for spot in occupied:
  if p.pos.distance_squared_to(spot)<.52:return false
 return true

func _pose(motion,actor,p):
 if p.jogger and running_hour and p.walking:
  var at=Vector3(p.pos.x,.15,p.pos.y)
  var step=at.distance_to(actor.body.position)
  if step<.65:actor.phase=fposmod(actor.phase+step/motion.RUN_STRIDE,1.)
  actor.body.position=at
  actor.body.rotation.y=p.yaw
  motion._pose(actor,1.,true,true,0.,0.,true)
 else:
  actor.rig.set_bone_pose_rotation(actor.bone[motion.ROOT],Quaternion.IDENTITY)
  motion.resident(actor,p,p.elapsed,false,0.)
  motion._swing_arm(actor,motion.R_ARM,cos(TAU*(actor.phase-.03)) if p.walking else 0.,1.)

func update(g,c,dt):
 var stage=c.stage
 if c.mode not in ["walk","photo","wait","cross"]:
  if c.mode in ["meet","heard","detail"]:
   for actor in active.values():actor.body.visible=false
  return
 var amount=traffic(g.s.time,stage.rain)
 running_hour=not stage.rain and ((g.s.time>=360 and g.s.time<540) or (g.s.time>=1020 and g.s.time<1170))
 scan-=dt
 if amount!=density or dt==0. or scan<=0.:
  density=amount
  scan=.18
  _select(c,dt>0.)
 clock+=dt
 if active.is_empty():return
 var lens=Vector2(stage.cam.position.x,stage.cam.position.z)
 var occupied=[c.point,stage.welcome.pos]
 for path in c.neighbors.paths.values():occupied.append(path.pos)
 for path in c.town.paths:occupied.append(path.pos)
 for old in stage.family.crowd:
  if old.body.visible:occupied.append(Vector2(old.body.position.x,old.body.position.z))
 for id in active:
  var actor=active[id]
  var p=people[id]
  p.last=clock
  var clear=_advance(c,p,dt,occupied)
  var gap=lens.distance_squared_to(p.pos)
  if not clear or gap<1. or Geometry2D.get_closest_point_to_segment(p.pos,lens,c.point).distance_squared_to(p.pos)<.36:
   actor.body.visible=false
   continue
  occupied.append(p.pos)
  p.elapsed+=dt
  if actor.body.visible and dt>0. and p.elapsed<(.14 if gap>324. else (.075 if gap>100. else .0)):continue
  actor.body.visible=true
  _pose(stage.family,actor,p)
  p.elapsed=0.

func nearby(c):
 if c.mode!="walk" or c.guide.destination>=0 or c.stage.travel!="walk":return ""
 var closest=REACH*REACH
 var result=""
 for id in active:
  var pos=people[id].pos
  var gap=c.point.distance_squared_to(pos)
  if gap>=closest or not active[id].body.visible:continue
  # Nearby rigs are cached even outside the lens. Greet only someone
  # still in view, especially after zooming in or turning at a corner.
  if c.stage.cam.is_position_in_frustum(Vector3(pos.x,1.1,pos.y)):
   result="passer:"+str(id)
   closest=gap
 return result

func chat(g,c,op):
 if not g.sim.is_solo() or g.page!=c.PAGE or op=="" or op!=nearby(c):return
 c.next_point=null
 if not g.venues.screens.has("coast_passer"):g.venues.install(dialogue)
 var id=int(op.get_slice(":",1))
 var p=people[id]
 var loop=LOOPS[p.loop]
 # Look along the same open pavement, even if Alex approached from a shop.
 var toward=sample(loop,p.metres+signf(loop[3])*2.56)-p.pos
 dialogue.open(g,id,atan2(-toward.x,-toward.y))

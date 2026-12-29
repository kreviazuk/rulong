extends RefCounted

# One street actor at a time, on the same coast viewport as the walker.
# The clock follows actual pavements. A route cancelled by steering never
# starts a conversation from another street or during a later outing.
const Story=preload("res://scripts/features/breakwater/story.gd")
const Cast=preload("res://scripts/features/breakwater/cast.gd")
const UI=preload("res://scripts/features/breakwater/ui.gd")
const PAGE="screen/breakwater"
const C=PAGE+"/"
const DOORS=[0,12,3,0]
const OFFSET=[Vector2(1.16,-1.51),Vector2(-1.52,-.36),Vector2(-1.54,-.26),Vector2.ZERO]
const NAMES=[["Rook","铁哨"],["Vera","薇拉"],["Holt","霍尔特"],["Mia","米娅"]]
const PIER="harbor:foodtruck"
const ROUTE="breakwater"
var cast=Cast.new()
var route=-1
var scene=-1
var mode=""
var hints=false
var hidden=[]
var facing=0.
var mia
var gained=0
var moment=0.
var lines=[]

func register(v):
 v.breakwater=self
 v.add_screen("breakwater",draw,back,command)

func title(g)->String:
 return "南港夜市" if g.language.chinese else "Night Market"

func label(g)->String:
 var zh=int(g.language.chinese)
 match Story.step(g.s):
  0:return ["Rook at Maple Café","咖啡馆外找铁哨"][zh]
  1:return ["Vera at the post office","去邮局找薇拉"][zh]
  2:return ["Holt at South Pier","南港栈桥找霍尔特"][zh]
 if Story.revisited(g.s):return ["Mia's keepsake","米娅的回忆"][zh]
 if Story.due(g.s):return ["Meet Mia at the café","回咖啡馆找米娅"][zh]
 return ["Mia · Tomorrow","明天去找米娅"][zh]

func _street(g)->bool:
 var f=g.venues.coast
 return f!=null and f.active and g.sim.is_solo() and g.room<0 and g.page==f.PAGE \
  and f.mode in ["walk","menu"] and is_instance_valid(f.stage) and not f.stroll.active() \
  and not f.commons.on_site and not f.companions.aiming and not f.companions.lens.portrait

func _goal(f,step):
 var d=f.stage.district
 return d.harbor.doors["foodtruck"] if step==2 else f.guide.goal(d,DOORS[step])

func _at(f,step):
 if step==3:return f.stage.welcome.pos
 return _goal(f,step)+OFFSET[step]

func near(g)->bool:
 if not _street(g):return false
 var f=g.venues.coast
 var step=Story.step(g.s)
 return f.point.distance_squared_to(_goal(f,step))<6.25 or f.point.distance_squared_to(_at(f,step))<4.

func anchor()->Vector3:
 if is_instance_valid(mia) and mia.visible:return mia.global_position+Vector3.UP*2.03
 return cast.anchor()

func speaker(g)->String:
 if not near(g) or g.venues.coast.guide.destination>=0 or anchor()==Vector3.ZERO:return ""
 var index=Story.step(g.s)
 if index==3 and not Story.due(g.s):return ""
 return NAMES[index][int(g.language.chinese)]

# Keep the doorway and stall usable. A name above an actor is a sign,
# while walking up to that actor selects the single nearby action.
func offer(g,f)->Dictionary:
 if f.guide.destination>=0 or not _street(g):return {}
 var step=Story.step(g.s)
 if step==3 and not Story.due(g.s):return {}
 var distance=f.point.distance_squared_to(_at(f,step))
 if distance>1.69 or distance>=f.point.distance_squared_to(_goal(f,step)):return {}
 var person=NAMES[step][int(g.language.chinese)]
 return {"id":"breakwater","label":("和"+person+"交谈" if g.language.chinese else "Talk to "+person),"icon":"chat"}

func open(g):
 if not _street(g):
  g.notice("请先结束当前活动。" if g.language.chinese else "Finish your outing first.")
  return
 var f=g.venues.coast
 var step=Story.step(g.s)
 f.guide.clear()
 f.show(g,"walk")
 route=-1
 # A closed case is a journal entry. Only a due invitation starts a new walk.
 if step==3 and not Story.due(g.s):
  scene=3
  hints=g.language.chinese
  _show(g,"memory")
  return
 if near(g):
  _meet(g,step)
  return
 f.guide.start(g,f,DOORS[step],false,PIER if step==2 else ROUTE)
 if f.guide.destination>=0:route=step

func _sync_actor(f,step,dt):
 mia=null
 if step==3:
  cast.release()
  if f.stage.mia.body.visible:mia=f.stage.mia.body
  return
 var at=_at(f,step)
 # Give the player space on the shared pavement without adding a barrier.
 var gap=at-f.point
 if gap.length_squared()<.53:
  at=f.point+(gap.normalized() if gap.length_squared()>.001 else Vector2.LEFT)*.73
 cast.sync(f,step,at,dt,false)

func tick(g,dt):
 var f=g.venues.coast
 if g.page==PAGE:
  if is_instance_valid(f.stage) and scene>=0:
   if mode=="memory":f.stage.resize(g.view)
   else:_portrait(g,f,dt)
  return
 if scene>=0:_restore(g)
 if route>=0:
  if not f.active or g.page!=f.PAGE or f.mode not in ["walk","cross","wait"]:
   route=-1
  elif f.guide.destination<0:
   var arrived=route
   route=-1
   if Story.step(g.s)==arrived and near(g) and f.point.distance_to(_goal(f,arrived))<.45:
    _meet(g,arrived)
    return
  elif f.guide.story!=(PIER if route==2 else ROUTE):route=-1
 if _street(g):_sync_actor(f,Story.step(g.s),dt)

func _meet(g,index):
 var f=g.venues.coast
 scene=index
 moment=0.
 hints=g.language.chinese
 gained=0
 f.guide.clear()
 f.next_point=null
 f.stage.family.set_visible(false)
 if scene==3:
  cast.release()
  mia=f.stage.mia.body
  mia.visible=true
 else:mia=null
 # Keep the shop behind the actor even if approached from the rear.
 facing=-1.47 if scene in [0,3] else .12
 _portrait(g,f,0.)
 for group in [f.neighbors.crowd.active.values(),f.stage.family.crowd,f.town.actors,f.neighbors.actors.values(),[f.stage.mia]]:
  for other in group:
   if other.body==mia or not other.body.visible:continue
   if other.body.position.distance_squared_to(f.stage.cam.position)<17.:
    hidden.append(other.body)
    other.body.visible=false
 _show(g,"talk" if scene<3 else "visit")

func _portrait(g,f,dt):
 var stage=f.stage
 stage.resize(g.view)
 var at=_at(f,scene)
 moment+=dt if not f.reduced_motion else 0.
 var body
 if scene<3:
  cast.sync(f,scene,at,dt,true)
  body=cast.actor
  body.rotation.y=facing+.15
  cast.head.rotation.y=.14+cast.head.rotation.y
 else:
  stage.family.resident(stage.mia,stage.welcome,dt,true,facing+PI+.2)
  body=mia
  stage.family._pose(stage.mia,0.,true,true,.04*sin(moment*1.2),-.075+.032*sin(moment*2.8))
 var cam=stage.cam
 cam.fov=41.
 var distance=2.87
 var normal=Vector3(sin(facing),0.,cos(facing))
 var right=Vector3(normal.z,0.,-normal.x)
 var shift=(UI.WIDTH+g.margin+10.)/g.view.y
 var target=body.global_position+Vector3.UP*1.04+right*distance*tan(deg_to_rad(cam.fov*.5))*shift
 cam.position=target+normal*distance+Vector3.UP*.21
 cam.look_at(target)
 if stage.lens_filter:stage.lens_filter.set_shader_parameter("focus_m",distance-.15)
 if stage.reflection:
  stage.mirror.position=cam.position*Vector3(1,-1,1)
  stage.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  stage.mirror.fov=cam.fov

func _restore(g):
 var f=g.venues.coast
 if mode=="memory":
  scene=-1
  mode=""
  return
 for body in hidden:
  if is_instance_valid(body):body.visible=true
 hidden.clear()
 scene=-1
 mode=""
 mia=null
 if not is_instance_valid(f.stage):return
 f.stage.family.set_visible(true)
 f.stage.update(0.,f.point,f.heading,false,true)
 if not g.sim.with_ruby():f.neighbors.update(g,f,0.)
 _sync_actor(f,Story.step(g.s),0.)

func back(g):
 if g.page!=PAGE:return
 _restore(g)
 g.venues.coast.show(g,"walk")

func _show(g,state):
 mode=state
 # Layout each line once. The actor's animation redraws this page every frame.
 var speech=line(g)
 lines=[UI._rows(g,speech[0],20,478,false),UI._rows(g,speech[1],16,478,true) if hints else []]
 g.display(PAGE)

func line(g):
 match mode:
  "talk":return Story.intro(g.s)
  "answer":return Story.reaction(g.s)
  "visit","thanks":return Story.memory(g.s)
  "memory":
   if Story.revisited(g.s):return Story.memory(g.s)
 return Story.ending(g.s)

func command(g,op):
 if g.page!=PAGE or scene<0:return
 if op=="back":return back(g)
 if op=="listen":return g.say_english(line(g)[0])
 if op=="hints":
  hints=not hints
  return _show(g,mode)
 if mode=="talk" and op in ["choose:0","choose:1"]:
  if Story.choose(g.sim,scene,int(op.right(1))):_show(g,"answer")
 elif mode=="answer":
  if scene<2 and op=="route":
   back(g)
   open(g)
  elif scene==2 and op=="ending":_show(g,"ending")
 elif mode=="visit" and op=="visit":
  var before=g.sim.greet(Story.MIA)
  if Story.visit(g.sim):
   gained=g.sim.greet(Story.MIA)-before
   _show(g,"thanks")

func draw(g):
 UI.draw(g,self)

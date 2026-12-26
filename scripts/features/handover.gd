extends RefCounted

# A shift change in Donki. All three encounters use the real aisle, player
# position and camera. No separate room, street stop or resident number.
const Staff=preload("res://scripts/features/handover_staff.gd")
const Book=preload("res://scripts/features/handover_book.gd")
const Lines=preload("res://scripts/features/handover_lines.gd")
const UI=preload("res://scripts/features/handover_ui.gd")
const NAMES=["Reed","Tess","Finn"]
const POINTS=[Vector2(-3.08,7.78),Vector2(-1.96,5.36),Vector2(1.91,-5.98)]
const VISITS=[Vector2(-1.88,8.02),Vector2(-.83,5.74),Vector2(.79,-5.57)]
const TURN=[.46,.45,-.91]
const WALK=["to_reed","to_tess","to_finn"]
var staff=[]
var who=-1
var greeted_at=0.
var scene=""
var note=[]
var choices=[]
var translated=false
var message=""

func attach(g,hall):
 if not g.sim.is_solo():return
 for id in POINTS.size():
  var person=Staff.build(id)
  hall.add_child(person)
  person.position=g.at(POINTS[id],.082)
  person.rotation.y=TURN[id]
  staff.append(person)

func release():
 staff.clear()
 who=-1
 scene=""
 translated=false

func blocked(p):
 for id in staff.size():
  if p.distance_squared_to(POINTS[id])<.75*.75:return true
 return false

func nearby(g):
 var closest=-1
 var best=1.48
 for id in staff.size():
  var gap=g.pos.distance_to(POINTS[id])
  if gap<best:
   best=gap
   closest=id
 return closest

func counter_label(g):
 var p=Book.read(g.s)
 if p.thanks:return "Checkout  ·  Paper boat"
 if p.ending>=0 and p.day<g.s.day:return "Checkout  ·  Crew mail"
 return "Checkout  ·  Reed's handover"

func target(g):
 if staff.is_empty():return -1
 var p=Book.read(g.s)
 if p.thanks or (p.ending>=0 and p.day==g.s.day):return -1
 if p.started and not p.deli:return 1
 if p.started and not p.travel:return 2
 return 0

func bubble_box(g,id):
 if id<0 or g.pos.distance_to(POINTS[id])>5.2:return Rect2()
 var crown=staff[id].global_position+Vector3.UP*2.08
 if not g.cam.is_position_in_frustum(crown):return Rect2()
 var p=g.cam.unproject_position(crown)
 if p.x<g.margin+88 or p.x>g.view.x-g.margin-88 or p.y<110 or p.y>g.view.y-90:return Rect2()
 return Rect2(p-Vector2(84,42),Vector2(168,39))

func bubble(g):
 var id=target(g)
 var box=bubble_box(g,id)
 if not box.has_area():return
 var text=["Shift change","Six boxes?","Last ferry"][id]
 if id==0 and Book.read(g.s).ending>=0:text="A note for you!"
 g.card(box,g.PAPER,19,3)
 var p=box.get_center()
 g.txt(text,p.x,p.y-1,17,g.TEAL,1,149)

func picked(g,pixel):
 var id=target(g)
 if bubble_box(g,id).has_point(pixel):return id
 var eye=g.cam.project_ray_origin(pixel)
 var ray=g.cam.project_ray_normal(pixel)
 for i in staff.size():
  if g.pos.distance_to(POINTS[i])>5.2:continue
  var center=staff[i].global_position
  for height in [.52,1.03,1.55]:
   if not Geometry3D.segment_intersects_sphere(eye,eye+ray*20.,center+Vector3.UP*height,.43).is_empty():return i
 return -1

func approach(g,store,id):
 if not store.free_roam(g) or id not in range(staff.size()):return
 if nearby(g)==id:
  meet(g,store,id)
  return
 g.stop_walk()
 g.path=store.route(g.pos,VISITS[id])
 store.dest=store.sections.size()+id if not g.path.is_empty() else -1
 if store.dest<0:g.notice("Crowded here. Try another spot.")

func meet(g,store,id):
 if not store.free_roam(g) or id<0 or nearby(g)!=id or not g.sim.is_solo():return
 who=id
 greeted_at=g.time
 store._show(g,"handover")
 g.hero.node.visible=false
 Staff.close_up(staff[who],true)
 focus(g)
 show(g,Lines.entry(Book.read(g.s),who,g.s.day))

func focus(g):
 if who not in range(staff.size()):return
 var person=staff[who]
 # Aim beside the speaker so the other half of the frame holds the dialogue.
 var center=person.global_position+Vector3.UP*1.04
 var depth=2.98
 var offset=(UI.WIDTH+g.margin-16.)/g.view.y*depth*tan(deg_to_rad(g.cam.fov*.5))
 var look=center+person.global_basis.x*offset
 g.cam.position=look+person.global_basis.z*depth+Vector3.UP*.25
 g.cam.look_at(look)
 var head=person.get_node("Head")
 person.material_override.set_shader_parameter("blink",smoothstep(.988,1.,-cos((g.time-greeted_at)*1.78)))
 head.rotation.x=-.052+.025*sin(g.time*2.8)
 head.rotation.y=atan(offset/depth)*.72+.05*sin(g.time*1.73)

func close(g,store):
 if who not in range(staff.size()):return
 staff[who].get_node("Head").rotation=Vector3.ZERO
 Staff.close_up(staff[who],false)
 who=-1
 scene=""
 g.hero.node.visible=true
 store._show(g,"walk")
 store._camera(g,1.)

func show(g,key):
 scene=key
 message=""
 var p=Book.read(g.s)
 note=Lines.speech(scene,p)
 choices=Lines.options(scene,p)
 g.display(g.page)

func command(g,store,op):
 if g.page!=store.PAGE or store.mode!="handover" or who<0 or nearby(g)!=who:return
 if op=="listen":
  g.say_english(note[0])
  return
 if op=="translate":
  translated=not translated
  return
 if not choices.any(func(choice):return choice[0]==op):return
 if op=="close":
  close(g,store)
 elif op in WALK:
  close(g,store)
  approach(g,store,WALK.find(op))
 elif op.begins_with("miss"):
  message="retry"
 elif op in Book.ANSWERS:
  if not Book.act(g.sim,op):
   message="save"
   return
  show(g,Lines.AFTER[op])
 else:show(g,op)

func draw(g):
 UI.draw(g,self,Book.read(g.s))

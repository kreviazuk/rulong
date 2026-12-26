extends RefCounted

const PAGE="screen/dawn"
const Book=preload("res://scripts/features/dawn_book.gd")
const People=preload("res://scripts/features/dawn_people.gd")
const Flock=preload("res://scripts/features/dawn_flock.gd")
const UI=preload("res://scripts/features/dawn_ui.gd")
const PLACES=[1,16,Book.LIGHTHOUSE]
# Keep the map's entrance, fishing spot and lighthouse viewpoint clear.
const OFFSET=[Vector2(3.35,1.12),Vector2(-1.5,-3.89),Vector2(-1.32,-2.91)]
const YAW=[-.34,1.24,1.48]
const REACH=1.43
const SPEAKER=[0,1,1,2,2,2]
const BLOCK=.6*.6
const LINES={
 "nell":Book.LINES[0],
 "pin":["This fell off his bag. Gus saw him at the beach.","Fell · off · beach"],
 "beach_route":["Look for Gus in a sun hat at White Sand Beach.","Look · gus · beach"],
 "gus":Book.LINES[1],
 "puzzle":["Turn the sketch upright. Where was he headed?","Turn · sketch · headed"],
 "island_route":Book.LINES[2],
 "rowan":["My gull pin! My sister made it for my field bag.","Gull · pin · bag"],
 "dawn":Book.LINES[3],
 "count":["How many gulls can you see?","Many · gulls · see"],
 "choice":["I keep a record every morning. Can you help?","Keep · record · help"]}
const THANKS=[
 ["You got the shape of their wings just right!","Got · shape · right"],
 ["Thanks! Now I can compare today's count with yesterday's.","Compare · today's · yesterday's"]]
var actor
var point:Vector2
var person=-1
var mode=""
var cn=false
var progress
var turns=0
var hint=false
var error=[]
var count=0
var flock=Flock.new()

func register(v):
 v.dawn=self
 v.add_screen("dawn",draw,back,command)

func destination(g):
 var step=Book.read(g.s).stage
 if step in [1,2]:return PLACES[1]
 if step in [3,4]:return PLACES[2]
 return -1

func attach(g,c):
 actor=null
 if not g.sim.is_solo():return
 progress=Book.read(g.s)
 person=SPEAKER[progress.stage]
 point=c.guide.goal(c.stage.district,PLACES[person])+OFFSET[person]
 # A handover can happen while the player is standing on Nell's usual spot.
 if person==0 and c.point.distance_squared_to(point)<BLOCK:point.x-=OFFSET[0].x*2.
 actor=People.build(person,progress.stage>=4)
 c.stage.add_child(actor)
 actor.position=Vector3(point.x,c.stage.ground_height(point),point.y)
 actor.rotation.y=YAW[person]
 c.stage.obstacles.append([point,BLOCK])
 c.guide.grid=null

func refresh(g,c):
 var next=Book.read(g.s)
 if person==SPEAKER[next.stage]:return
 c.stage.obstacles.erase([point,BLOCK])
 actor.visible=false
 actor.queue_free()
 attach(g,c)

func present(g,c):
 return g.page==c.PAGE and c.active and c.mode=="walk" and c.guide.destination<0 and g.sim.is_solo() and is_instance_valid(actor) and actor.get_parent()==c.stage

func near(g,c):
 return present(g,c) and c.point.distance_squared_to(point)<REACH*REACH

func label():
 return ["Ask Nell about the new neighbor","Ask Gus about the green bag","Talk to Rowan"][person]

func bubble_box(g,c):
 if not present(g,c) or near(g,c) or c.point.distance_to(point)>5.65:return Rect2()
 var pos=actor.global_position+Vector3.UP*2.02
 if not c.stage.cam.is_position_in_frustum(pos):return Rect2()
 var center=c.stage.cam.unproject_position(pos)*g.view/Vector2(c.stage.viewport.size)
 if center.y<91. or center.y>g.view.y-92.:return Rect2()
 center.x=clampf(center.x,g.margin+87,g.view.x-g.margin-87)
 return Rect2(center-Vector2(86,39),Vector2(172,38))

func bubble(g,c):
 var box=bubble_box(g,c)
 if box.has_area():
  var p=box.get_center()
  g.card(box,g.PAPER,19,3)
  g.txt(["A lost pin…","A green bag?","Morning watch"][person],p.x,p.y-1,16,g.NAVY,1,156)

func pick(g,c,pixel):
 if not present(g,c) or c.point.distance_to(point)>5.65:return false
 var cam=c.stage.cam
 var eye=cam.project_ray_origin(pixel)
 var ray=cam.project_ray_normal(pixel)
 var hit=bubble_box(g,c).has_point(pixel*g.view/Vector2(c.stage.viewport.size))
 for height in [.41,1.,1.49]:
  if not Geometry3D.segment_intersects_sphere(eye,eye+ray*17.,actor.global_position+Vector3.UP*height,.45).is_empty():hit=true
 if not hit:return false
 if near(g,c):meet(g)
 else:c.next_point=point+point.direction_to(c.point)*.93
 return true

func meet(g):
 var c=g.venues.coast
 if not near(g,c):return
 c.next_point=null
 c.stage.family.set_visible(false)
 People.close_up(actor,true)
 progress=Book.read(g.s)
 cn=false
 turns=0
 count=0
 show(g,["nell","gus","puzzle","rowan","dawn","card"][progress.stage])

func line():
 if mode=="card":return THANKS[progress.choice]
 return LINES[mode]

func show(g,next):
 mode=next
 hint=false
 error=[]
 g.display(PAGE)
 if mode in ["count","choice","card"] and not is_instance_valid(flock.viewport):
  flock.build(g,progress.birds)
 focus(g)
 g.say_english(line()[0])

func focus(g):
 var stage=g.venues.coast.stage
 var camera=stage.cam
 camera.fov=44.6
 var shift=(UI.WIDTH+g.margin+8.)/g.view.y
 var offset=actor.global_basis.x*(2.95*tan(deg_to_rad(camera.fov*.5))*shift)
 var target=actor.global_position+Vector3.UP*1.01+offset
 camera.position=target+actor.global_basis.z*2.95+Vector3.UP*.22
 camera.look_at(target)
 if stage.lens_filter:stage.lens_filter.set_shader_parameter("focus_m",2.73)
 var head=actor.get_node("Head")
 head.rotation.y=atan(offset.length()/2.95)+.036*sin(g.time*1.2)
 head.rotation.x=-.04+.038*cos(g.time*1.8)
 var blink=1.-smoothstep(.01,.094,absf(fposmod(g.time+person,3.8)-2.6))
 actor.material_override.set_shader_parameter("blink",blink)

func back(g):
 if g.page!=PAGE:return
 var c=g.venues.coast
 mode=""
 flock.release()
 People.close_up(actor,false)
 actor.get_node("Head").rotation=Vector3.ZERO
 refresh(g,c)
 c.show(g,"walk")
 c.stage.update(0.,c.point,c.heading,false,true)

func tick(g,dt):
 if g.page!=PAGE:return
 g.venues.coast.stage.resize(g.view)
 if is_instance_valid(flock.viewport):flock.update(dt)
 else:focus(g)

func advance(g,next):
 progress=Book.read(g.s)
 show(g,next)

func command(g,op):
 var c=g.venues.coast
 if g.page!=PAGE or not g.sim.is_solo() or not c.active or not is_instance_valid(actor) or c.point.distance_to(point)>=REACH:return
 if op=="listen":
  g.say_english(line()[0])
  return
 if op=="cn":
  cn=not cn
  return
 match mode:
  "nell":
   if op=="ask":show(g,"pin")
  "pin":
   if op=="take" and Book.start(g.sim):advance(g,"beach_route")
  "beach_route","island_route":
   if op=="go":
    var id=destination(g)
    back(g)
    c.guide.start(g,c,id)
  "gus":
   if op=="sketch" and Book.beach(g.sim):advance(g,"puzzle")
  "puzzle":
   if op=="turn":
    turns=(turns+1)%4
    error=[]
   elif op in ["guess:17","guess:18","guess:19"]:
    var place=int(op.get_slice(":",1))
    if turns!=2:error=["Put the sky at the top first.","Put · sky · first"]
    elif place==17:error=["Look at the light on top of the tower.","Look · light · tower"]
    elif place==19:error=["Look for a beam of light over the sea.","Look · beam · sea"]
    elif Book.guess(g.sim,place):advance(g,"island_route")
  "rowan":
   if op=="return_pin" and Book.meet(g.sim):
    People.return_pin(actor)
    advance(g,"dawn")
  "dawn","card":
   if op=="watch":show(g,"count")
  "count":
   if op=="hint":hint=not hint
   elif op in ["count:3","count:4","count:5"]:
    count=int(op.right(1))
    if count!=progress.birds:
     error=["Look again, from left to right.","Look · again · right"]
    else:show(g,"card" if progress.stage==5 else "choice")
  "choice":
   if op in ["choice:0","choice:1"] and Book.finish(g.sim,count,int(op.right(1))):advance(g,"card")

func draw(g):
 UI.draw(g,self)

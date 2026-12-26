extends RefCounted

const Stage=preload("res://scripts/features/arcade_stage.gd")
const Round=preload("res://scripts/features/claw_round.gd")
const Prize=preload("res://scripts/features/claw_prize.gd")
const UI=preload("res://scripts/features/arcade_ui.gd")
const PAGE="screen/arcade"
const C=PAGE+"/"
const LIMITS=Rect2(-5.61,1.84,11.22,3.95)
const SEAT=Vector2(0,2.32)
const POOL_CENTER=Stage.Pool.CENTER
const POOL_SEAT=Vector2(1.45,3.48)
# Include the player's radius. Only the left end has room to walk around.
const POOL_BOX=Rect2(1.71,2.07,4.44,2.82)
const DIR={"left":Vector2.LEFT,"right":Vector2.RIGHT,"far":Vector2.UP,"near":Vector2.DOWN}
var hall
var pool_box=POOL_BOX
var mode=""
var street_pos
var old_orbit
var zoom=9.7
var play
var translated=false
var first=false
var reply=-1

func register(v):
 v.arcade=self
 v.add_screen("arcade",draw,back,command)

func enter(g):
 var coast=g.venues.coast
 if is_instance_valid(hall) or g.room>=0 or not g.sim.is_solo() or coast==null:return
 if not coast.active or coast.mode!="walk" or coast.stage.district.entrance(coast.point)!=coast.guide.ARCADE:return
 coast.close(g)
 street_pos=g.pos
 old_orbit=g.orbit
 g.auto_scene=-1
 g.display(PAGE)
 hall=Stage.new()
 g.inside.add_child(hall)
 hall.compose()
 # The narrow gap behind the table is occupied when Walter is here.
 pool_box=POOL_BOX
 if g.venues.legend.arcade(g,hall):pool_box=POOL_BOX.grow_side(SIDE_TOP,.25)
 g.inside.visible=true
 g.mount.visible=false
 mode="walk"
 g.pos=Vector2(0,4.85)
 g.hero.node.visible=true
 g.hero.node.position=g.at(g.pos,.09)
 g.hero.aim=PI
 g.hero.node.rotation.y=PI
 g.orbit=0.
 g.yaw=0.
 zoom=9.7
 g.lighting()
 camera(g,1.)

func leave(g):
 if not is_instance_valid(hall):return
 hall.queue_free()
 hall=null
 play=null
 mode=""
 g.inside.visible=false
 g.hero.node.visible=false
 g.pos=street_pos
 g.hero.node.position=g.at(g.pos)
 g.orbit=old_orbit
 g.yaw=g.orbit
 g.display("")

func free_roam(g):
 return g.page==PAGE and mode=="walk" and is_instance_valid(hall)

func nearby(g):
 return free_roam(g) and absf(g.pos.x)<1.96 and g.pos.y<2.96

func at_pool(g):
 if not free_roam(g) or nearby(g) or pool_box.has_point(g.pos):return false
 if g.pos!=g.pos.clamp(LIMITS.position,LIMITS.end):return false
 var table=Stage.Pool.FOOTPRINT
 return g.pos.distance_to(g.pos.clamp(table.position,table.end))<=1.12

func zoom_by(amount):
 zoom=clampf(zoom+amount,8.,11.3)

func camera(g,fade):
 if mode!="walk":
  var radius=maxf(7.19,1.32+5.85*g.view.y/maxf(1.,g.view.x-2.*(g.margin+224.)))
  g.cam.position=Vector3(0,2.6,radius)
  g.cam.look_at(Vector3(0,2.04,0))
  return
 g.yaw=lerp_angle(g.yaw,g.orbit,fade)
 var look=Vector3(g.pos.x*.52,1.34,g.pos.y*.52-.47)
 # Leave the rack in view at the entrance on narrower tablet screens.
 var aspect=g.view.x/g.view.y
 look.x+=.72*clampf((2.-aspect)*5.,0.,1.)
 var distance=zoom*maxf(1.,1.8/aspect)
 g.cam.position=look+Vector3(sin(g.yaw)*.865,.501,cos(g.yaw)*.865)*distance
 g.cam.look_at(look)

func tap(g,p):
 if not free_roam(g):return
 var eye=g.cam.project_ray_origin(p)
 var dir=g.cam.project_ray_normal(p)
 if Stage.Pool.PICK.intersects_ray(eye,dir)!=null or g.venues.legend.hit(eye,dir):
  route(g,POOL_SEAT)
  return
 if Stage.CABINET.intersects_ray(eye,dir)!=null:
  route(g,SEAT)
  return
 var floor_point=Plane(Vector3.UP,.08).intersects_ray(eye,dir)
 if floor_point!=null:
  var dest=g.two(floor_point).clamp(LIMITS.position,LIMITS.end)
  route(g,POOL_SEAT if pool_box.has_point(dest) else dest)

func route(g,dest):
 var path=PackedVector2Array()
 var a=pool_box.position-Vector2(.02,.02)
 var b=Vector2(a.x,pool_box.end.y+.02)
 # A direct segment is safe within either aisle. Otherwise use the open end.
 if maxf(g.pos.y,dest.y)>=pool_box.position.y and minf(g.pos.y,dest.y)<pool_box.end.y:
  if g.pos.x>=pool_box.position.x:path.append(a if g.pos.y<pool_box.position.y else b)
  if dest.x>=pool_box.position.x:path.append(a if dest.y<pool_box.position.y else b)
 path.append(dest)
 g.path=path

func slide(pos,step):
 var next=(pos+step).clamp(LIMITS.position,LIMITS.end)
 if pos.y>=pool_box.position.y and pos.y<pool_box.end.y:
  next.x=minf(next.x,pool_box.position.x-.001)
 elif maxf(pos.x,next.x)>=pool_box.position.x:
  if pos.y<pool_box.position.y:next.y=minf(next.y,pool_box.position.y-.001)
  else:next.y=maxf(next.y,pool_box.end.y)
 return next

func walk(g,dt):
 g.sim.passive(dt)
 var dir=Vector2(g.held.get("right",0)-g.held.get("left",0),g.held.get("down",0)-g.held.get("up",0))+g.finger_axis
 g.orbit+=(g.held.get("q",0)-g.held.get("e",0))*dt*1.9
 var pads=Input.get_connected_joypads()
 if not pads.is_empty():
  var stick=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
  if stick.length()>.2:dir+=stick
 g.orbit=clampf(g.orbit,-.36,.36)
 var old=g.pos
 if dir.length()>.08:
  g.path.clear()
  g.pos=slide(g.pos,dir.limit_length().rotated(-g.yaw)*dt*3.7)
 elif not g.path.is_empty():
  g.pos=g.pos.move_toward(g.path[0],dt*4.1)
  if g.pos.is_equal_approx(g.path[0]):g.path.remove_at(0)
 g.hero.node.position=g.at(g.pos,.09)
 g.animate(g.hero,(g.pos-old)/dt,dt)
 camera(g,1.-exp(-12.*dt))

func show(g,state):
 mode=state
 g.display(PAGE)
 g.hero.node.visible=mode=="walk"
 hall.table.visible=mode=="walk"
 g.venues.legend.hall_visible(mode=="walk")
 camera(g,1.)

func start(g):
 play=Round.new()
 translated=false
 first=false
 reply=-1
 hall.reset()
 show(g,"play")

func back(g):
 if mode=="walk":
  leave(g)
  return
 hall.reset()
 play=null
 show(g,"walk")

func capture_input(g,e):
 if g.page!=PAGE or mode!="play":return false
 var key=""
 if e is InputEventKey and e.pressed and not e.echo:
  key={KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"far",KEY_DOWN:"near",KEY_A:"left",KEY_D:"right",KEY_W:"far",KEY_S:"near",KEY_SPACE:"drop",KEY_ENTER:"drop"}.get(e.keycode,"")
 elif e is InputEventJoypadButton and e.pressed:
  key={JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"far",JOY_BUTTON_DPAD_DOWN:"near",JOY_BUTTON_A:"drop"}.get(e.button_index,"")
 if key=="":return false
 command(g,key)
 return true

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(hall):return
 if op=="exit" and mode=="walk":leave(g)
 elif op=="lanes" and mode=="walk":g.venues.lights.from_arcade(g)
 elif op in ["pool","use"] and at_pool(g):g.venues.pool.open(g)
 elif op=="use" and nearby(g):start(g)
 elif op=="translate" and mode!="walk":translated=not translated
 elif mode=="play" and play.phase=="aim":
  if op in DIR:
   play.adjust(DIR[op])
   hall.pose(play)
  elif op=="drop":
   play.drop()
   g.hitboxes.clear()
 elif op=="again" and mode in ["result","done"]:start(g)
 elif op=="take" and mode=="won":
  hall.toys[play.toy].visible=false
  show(g,"chat")
  g.say_english(Prize.QUESTION[0])
 elif mode=="chat" and op in ["bed","shelf"]:
  reply=0 if op=="shelf" else 1
  Prize.answer(g.sim,reply)
  show(g,"done")
  g.say_english(Prize.LINES[reply][0])
 elif op=="listen" and mode in ["chat","done"]:
  g.say_english(Prize.QUESTION[0] if mode=="chat" else Prize.LINES[reply][0])

func tick(g,dt):
 if g.page!=PAGE or not is_instance_valid(hall):return
 if mode=="walk":
  walk(g,dt)
  return
 if mode!="play" or (play.phase=="aim" and play.carriage==play.aim):return
 play.advance(dt)
 hall.pose(play)
 if play.phase=="landed":
  first=Prize.award(g.sim)
  show(g,"won")
 elif play.phase in ["miss","lost"]:show(g,"result")

func draw(g):
 if is_instance_valid(hall):UI.draw(g,self)

extends "res://tools/coast_test.gd"

# Run with -- --smoke --coast --play to keep playing. Omitting --play
# exercises the touch controls and exits. Never load the player's slots.
# The lawn east of the rose arch, between the flowerbed and bench.
const LAWN=Vector2(88.84,-27.65)
const Family=preload("res://scripts/features/lights/pets_book.gd")
const ACTIONS={
 KEY_1:"adult",KEY_2:"young",KEY_3:"stay",KEY_4:"come",KEY_5:"pet",
 KEY_6:"toy",KEY_7:"follow",KEY_8:"end",KEY_9:"family",KEY_0:"park",
 KEY_F:"lens",KEY_L:"language",KEY_T:"aim",KEY_TAB:"panel"
}
# Only the sandbox controls need these labels. All pet commands and
# spoken cues are supplied by the module and use the game's locale.
const DEMO={
 "panel":["Pets","宠物"],"park":["Maple Park","回到枫叶公园"],
 "family":["Switch family","切换体验家庭"],"lens":["Pet camera","宠物镜头"],
 "wide":["Street camera","街景镜头"],"aim":["Aim a throw","定点抛球"],
 "target":["Tap the ground to throw  ·  Esc to cancel","点地面抛球  ·  按 Esc 取消"],
 "try":["Open the clock or press Tab to play","点时钟或按 Tab 打开宠物互动"],
 "close":["Close","关闭"],"play":["Pet walk","宠物散步"]
}

class Relay extends Node:
 var host
 func _process(dt):
  if host:host.advance(clampf(dt,.0001,.067))
 func _input(event):
  if host:host.handle(event)
 func _notification(what):
  if not host:return
  if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
   host.suspend_walk()
  elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
   host.suspended=false
  elif what==NOTIFICATION_WM_CLOSE_REQUEST:
   host.finish.call_deferred()

var pets=load("res://scripts/features/bay32/pets/main.gd").new()
var panel=false
var aiming=false
var suspended=false
var close_up=false
var follow_angle=0.
var previous_orbit=0.
var help_time=0.
var press_id=-1
var press_action=""
var press_point=Vector2.ZERO
var relay
var stage_id=0
var ending=false

func run():
 if not flags_ok():return
 start_game(2)
 if "--play" in OS.get_cmdline_user_args():
  help_time=6.
  relay=Relay.new()
  relay.host=self
  root.add_child(relay)
  print("Pet walk: Tab / clock → Pets. WASD • 1 adult • 2 young • 3 stay • 4 come • 5 pet • 6 toy • 7 follow • 8 end • 9 family • 0 park • T aim • F camera • L language")
  return
 await smoke()
 await finish()

func flags_ok():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" in args and "--coast" in args and (not visual or DisplayServer.get_name()!="headless"):
  return true
 printerr("Pet walk requires -- --smoke --coast [--play] and a display for --visual")
 quit(2)
 return false

func start_game(kind=0,zh=false):
 seed(32010)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 g.sim.s.bike=true
 g.sim.s.ride_on=false
 if kind:
  Family.act(g.sim,"adopt",kind)
  Family.act(g.sim,"pair",kind-1)
  g.sim.sleep_at(3)
  g.sim.sleep_at(3)
  Family.act(g.sim,"name",6 if kind==1 else 1)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 f.town.rng.seed=32010
 if zh:g.toggle_language()
 g.ui.draw.connect(overlay)
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="","isolated game and preferences")
 check(g.sim.valid(g.s),"fixture is a valid solo life")
 park()
 advance(.04)
 if kind==1:command("cat")
 step_many(10)

func shutdown():
 if visual:RenderingServer.force_draw(false)
 detach()
 g.ui.draw.disconnect(overlay)
 if f.active:f.close(g)
 g.queue_free()
 panel=false
 aiming=false
 close_up=false
 press_id=-1

func finish():
 if ending:return
 ending=true
 if relay:
  relay.host=null
  relay.queue_free()
 shutdown()
 # SceneTree is the last owner of the sandbox's presenters. Dispose of
 # them before stopping OpenGL, then allow queued SubViewports to drain.
 f=null
 g=null
 pets=null
 for i in 5:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Pet walk ",get_script().resource_path.get_file(),": ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

func detach():
 if visual:RenderingServer.force_draw(false)
 pets.release()
 stage_id=0

func sync_stage():
 var current=f.stage.get_instance_id() if is_instance_valid(f.stage) else 0
 if current==stage_id:return
 if stage_id:detach()
 if current:
  pets.attach(g,f)
  stage_id=current

func place(p,heading=0.):
 f.guide.clear()
 f.next_point=null
 g.clear_inputs()
 f.point=p
 f.heading=heading
 f.stage.orbit=heading+.33
 f.stage.elevation=.32
 f.stage.zoom=4.
 f.stage.update(0.,p,heading,false,true)
 check(f.stage.can_stand(p,heading),"walkable fixture "+str(p))

func park():
 pets.cancel()
 f.preview=0
 f.sync_light(g)
 place(LAWN)
 close_up=false

func street():
 return f.active and is_instance_valid(f.stage) and g.page==f.PAGE and f.mode=="walk"

func advance(dt):
 if suspended or ending:return
 sync_stage()
 if panel and street():
  g.view=root.get_visible_rect().size
  if pets.snapshot().visible:panel_camera()
  g.ui.queue_redraw()
  return
 g._process(dt)
 sync_stage()
 if stage_id:pets.tick(g,f,dt)
 if street() and pets.snapshot().visible:
  if close_up:
   # Preserve the coast drag, pinch and Q/E controls in the closer view.
   follow_angle+=angle_difference(previous_orbit,f.stage.orbit)
   previous_orbit=f.stage.orbit
   portrait(follow_angle,clampf(f.stage.zoom*.41,1.28,3.4))

 if not street():
  aiming=false
  panel=false
  close_up=false
 help_time=maxf(0.,help_time-dt)

func step_many(n,dt=.04):
 for i in n:advance(dt)

# The walker has already collected the nearby people and physical obstacles.
# Try a clear three-quarter view, then fall back to the walking camera if
# there is no close pass. No people or stage props are hidden for the lens.
func clear_view(at,eye,include_owner):
 var a=Vector2(at.x,at.z)
 var b=Vector2(eye.x,eye.z)
 if not include_owner and Geometry2D.get_closest_point_to_segment(f.point,a,b).distance_to(f.point)<.48:return false
 var route=pets.route
 for other in route.people:
  if Geometry2D.get_closest_point_to_segment(other,a,b).distance_to(other)<.58:return false
 for item in route.circles:
  var near=Geometry2D.get_closest_point_to_segment(item[0],a,b)
  if near.distance_squared_to(item[0])<item[1]+.08:return false
 for box in route.boxes:
  for i in range(1,13):
   if box.has_point(a.lerp(b,i/12.)):return false
 return true

func compose(at,angle,distance,slope,include_owner=false):
 var s=f.stage
 for turn in [0.,.24,-.24,.48,-.48,.82,-.82,1.22,-1.22,PI]:
  var yaw=angle+turn
  var eye=at+Vector3(sin(yaw),slope,cos(yaw))*distance
  if not clear_view(at,eye,include_owner):continue
  s.cam.position=eye
  s.cam.look_at(at)
  if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",s.cam.position.distance_to(at))
  return true
 return false

func portrait(angle,distance=1.72):
 var d=pets.snapshot()
 var s=f.stage
 var height=.29 if d.young else .43
 var at=Vector3(d.pos.x,s.ground_height(d.pos)+height,d.pos.y)
 compose(at,angle,distance,clampf(s.elevation*.7,.12,.75))

func panel_camera():
 var d=pets.snapshot()
 var center=d.pos.lerp(f.point,.5)
 var at=Vector3(center.x,f.stage.ground_height(center)+.91,center.y)
 var yaw=f.heading+PI-.24
 if compose(at,yaw,3.12,.19,true):
  # Reserve the rightmost column for the actual buttons on both aspect ratios.
  var cam=f.stage.cam
  var margin=cam.basis.x*.97*g.view.x/g.view.y
  cam.look_at(at+margin*.51)

func face_angle():
 var state=pets.snapshot()
 var owner=f.point-state.pos
 var side=signf(sin(state.yaw-atan2(owner.x,owner.y)))
 return state.yaw+(.84 if side>=0 else -.84)

func word(key):
 return DEMO[key][int(g.language.chinese)]

func cue_box(w):
 # Leave the original story bubbles and neighbour greetings readable.
 var box=g.rect((g.view.x-w)*.5,16,w,44)
 if (f.neighbors.hello!="" and g.time<f.neighbors.hello_until
  or box.grow(6).intersects(g.venues.legend.bubble_box(g,f))
  or box.grow(6).intersects(g.venues.dawn.bubble_box(g,f))):
  box.position.y=g.view.y-71.
 return box

func overlay():
 if ending or not is_instance_valid(g) or g.page!=f.PAGE:return
 var before=g.origin
 g.origin=Vector2.ZERO
 if f.mode=="menu":
  g.button(g.view.x-111,23,93,46,word("panel"),"demo:panel",g.GOLD,"",17,true)
 elif street():
  if panel:
   # Modal panel owns the input surface, including the area outside the
   # buttons. Leave room for the player and pet without duplicate street UI.
   g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
   g.hitboxes.clear()
   draw_panel()
  else:
   var d=pets.snapshot()
   var note=word("target") if aiming else d.hint
   if note=="" and help_time>0.:note=word("try")
   if note!="":
    var w=minf(g.view.x-350.,maxf(195.,g.FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+38.))
    var box=cue_box(w)
    g.card(box,Color("173c44ed"),22,2,Color("fff4d956"))
    g.raw_txt(note,g.view.x*.5,box.position.y+21,18,g.CREAM,1,w-24.)
   if f.primary(g)=="" and not aiming:
    var item=pets.nearby(g,f)
    if not item.is_empty():g.quiet.action_button(g,item.label,item.id)
 g.origin=before

func draw_panel():
 var choices=pets.options(g,f)
 var any_ball=choices.any(func(i):return i.id=="pets:fetch")
 var w=398
 var rows=ceili(choices.size()*.5)
 var h=180+rows*48
 g.origin=Vector2(g.view.x-g.margin-w,(g.view.y-h)*.5).round()
 g.card(g.rect(0,0,w,h),g.quiet.SHEET,23,4)
 var title=word("play")
 if pets.snapshot().visible:title+="  ·  "+pets.snapshot().name
 g.raw_txt(title,19,29,21,g.INK,0,w-80)
 g.close_btn(w-54,9,"demo:panel")
 for i in choices.size():
  var item=choices[i]
  var color=g.GOLD if item.id in ["pets:fetch","pets:wand"] else g.MINT
  g.button(14+(i%2)*189,61+(i/2)*48,181,42,item.label,item.id,color,"",16,true)
 var y=66+rows*48
 g.button(14,y,181,43,word("wide" if close_up else "lens"),"demo:lens",g.TEAL,"",16,true)
 g.button(203,y,181,43,word("family"),"demo:family",g.PALE,"",16,true)
 g.button(14,y+49,117,43,word("park"),"demo:park",g.PAPER,"",15,true)
 g.button(139,y+49,117,43,g.language.next_label(),"demo:language",g.PAPER,"",15,true)
 if any_ball:g.button(264,y+49,120,43,word("aim"),"demo:aim",g.GOLD,"",15,true)
 else:g.button(264,y+49,120,43,word("close"),"demo:panel",g.PALE,"",15,true)

func command(op):
 return pets.activate(g,f,"pets:"+op)

func do_action(op):
 if op=="panel" and f.mode=="menu":
  f.show(g,"walk")
  pets.tick(g,f,0.)
 if not street():return
 help_time=0.
 g.clear_inputs()
 aiming=false
 panel=not panel if op=="panel" else false
 var dog=Family.current(g.s)==2
 match op:
  "panel":pass
  "language":g.toggle_language()
  "family":
   var zh=g.language.chinese
   shutdown()
   start_game(1 if dog else 2,zh)
  "park":park()
  "aim":
   aiming=pets.options(g,f).any(func(i):return i.id=="pets:fetch")
   close_up=false
  "lens":
   close_up=not close_up and pets.snapshot().visible
   if close_up:
    previous_orbit=f.stage.orbit
    follow_angle=face_angle()
  "adult":command("dog" if dog else "cat")
  "toy":command("fetch" if pets.snapshot().species=="dog" else "wand")
  _:command(op)
 g.ui.queue_redraw()

func suspend_walk():
 suspended=true
 g.clear_inputs()
 press_id=-1
 panel=false
 aiming=false
 pets.cancel()

func handle(e):
 if suspended or ending:return
 if e is InputEventKey and not e.echo and e.pressed:
  if e.keycode==KEY_ESCAPE and (panel or aiming):
   panel=false
   aiming=false
   pets.cancel()
   return
  if street() and ACTIONS.has(e.keycode):
   do_action(ACTIONS[e.keycode])
   return
  if street() and e.keycode in [KEY_SPACE,KEY_ENTER] and f.primary(g)=="":
   var entry=pets.nearby(g,f)
   if not entry.is_empty():
    pets.activate(g,f,entry.id)
    return
 if e is InputEventScreenTouch:
  if pointer(e.index,e.position,e.pressed,e.canceled):return
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  if pointer(99,e.position,e.pressed,false):return
 if panel or aiming:return
 # A real integration detaches in coast.release(). Observe stage identity
 # around host input too, since menu actions may rebuild it immediately.
 g._input(e)
 sync_stage()

func pointer(index,pos,down,canceled):
 if canceled:
  if index==press_id:
   press_id=-1
   aiming=false
   pets.cancel()
   return true
  return false
 if down:
  if press_id>=0:return panel or aiming
  var hit=g.get_hit(pos)
  if hit=="" and street() and not panel and not aiming:hit=pets.pick(g,f,pos)
  if not (panel or aiming or hit.begins_with("pets:") or hit.begins_with("demo:")):return false
  press_id=index
  press_point=pos
  press_action=hit
  return true
 if index!=press_id:return false
 press_id=-1
 if press_point.distance_to(pos)>20.:return true
 if aiming:
  aiming=false
  var ground=f.stage.pick_ground(pos*Vector2(f.stage.viewport.size)/g.view,f.point)
  if ground!=null:pets.throw_to(g,f,Vector2(ground.x,ground.z))
 else:
  var hit=g.get_hit(pos)
  if hit=="" and street() and not panel:hit=pets.pick(g,f,pos)
  if press_action!=hit:return true
  if press_action.begins_with("pets:") or press_action.begins_with("demo:"):
   do_action(press_action.get_slice(":",1))
  elif panel:panel=false
 return true

func draw_frame():
 advance(.04)
 await process_frame
 RenderingServer.force_draw(false)

func press_button(id,canceled=false):
 await draw_frame()
 for b in g.hitboxes:
  if b[1]!=id:continue
  check(Rect2(Vector2.ZERO,g.view).encloses(b[0]) and g.get_hit(b[0].get_center())==id,"reachable "+id)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=3
   e.position=b[0].get_center()
   e.pressed=down
   e.canceled=canceled and not down
   handle(e)
  return
 check(false,"missing "+id+" / "+str(g.hitboxes.map(func(b):return b[1])))

func key(k,down=true):
 var e=InputEventKey.new()
 e.keycode=k
 e.pressed=down
 handle(e)

func smoke():
 check(pets.snapshot().visible,"walk from a fresh launch")
 await press_button(C+"menu")
 await press_button("demo:panel")
 await press_button("pets:fetch",true)
 check(panel and not pets.snapshot().ball,"cancel touch before release")
 await press_button("pets:fetch")
 var carried=false
 for i in 250:
  advance(.04)
  carried=carried or pets.snapshot().action=="return"
 check(carried and not pets.snapshot().ball,"touch fetch and return")
 key(KEY_3)
 step_many(6)
 await press_button(C+"menu")
 step_many(15)
 await press_button("demo:panel")
 var held=pets.snapshot()
 step_many(20)
 check(panel and held.visible and held.action=="stay" and pets.snapshot()==held,"clock preserves the waiting pet")
 await press_button("pets:follow")
 step_many(8)
 key(KEY_T)
 await draw_frame()
 var target=LAWN+Vector2(0.,-2.75)
 var screen=f.stage.cam.unproject_position(Vector3(target.x,.15,target.y))*g.view/Vector2(f.stage.viewport.size)
 check(aiming and Rect2(Vector2.ZERO,g.view).has_point(screen),"aim point visible")
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=1
  e.pressed=down
  e.position=screen
  handle(e)
 check(not aiming and pets.snapshot().ball and pets.snapshot().target.distance_to(target)<.1,"tap ground to choose landing point")
 step_many(26)
 await press_button(C+"menu")
 await press_button("demo:panel")
 await press_button("pets:come")
 check(pets.snapshot().action=="come" and not pets.snapshot().ball,"recall interrupts play")
 step_many(65)
 check(pets.snapshot().pos.distance_to(f.point)<1.12,"return after interruption")
 key(KEY_TAB)
 await press_button("pets:young")
 check(pets.snapshot().id=="young","young dog selected by touch")
 key(KEY_9)
 check(pets.snapshot().id=="cat","new cat family")
 key(KEY_6)
 step_many(8)
 check(pets.snapshot().action in ["wand","pounce"],"wand by key")
 key(KEY_L)
 check(g.language.chinese,"session language switched")
 key(KEY_W)
 var before=f.point
 step_many(8)
 key(KEY_W,false)
 check(f.point.distance_to(before)>.15,"normal coast keyboard movement")
 key(KEY_8)
 step_many(2)
 check(not pets.snapshot().visible,"finish the walk")
 key(KEY_1)
 step_many(2)
 check(pets.snapshot().visible,"restart from keyboard")

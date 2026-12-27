extends "res://tools/coast_test.gd"

const Trial=preload("res://tools/bay32/street/trial.gd")
const Rules=preload("res://scripts/features/bay32/street/rules/routine.gd")
const OUT="res://docs/screenshots/bay32/street/"
const DT=.05
var street
var crowd
var rules=Rules.new()
var prefix=""
var peaks=[0,0,0]
var captures=[]

func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 seed(3205)
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 # Render the initial sky once before releasing the stock Coast viewport.
 if visual:await flush()
 f=Trial.new()
 f.mount(g)
 street=f.street
 crowd=f.neighbors.crowd
 if visual:
  var size=DisplayServer.window_get_size()
  prefix=OUT+"%dx%d-"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))==OK,"capture directory")
 await flush()
 check(g.testing and not g.sim.local and g.slots==null and g.language.path=="","memory only")
 check(f.active and g.page==f.PAGE and f.primary(g)=="cafe" and f.guide.NAMES.size()==33,"coast registration")
 check(street.root.get_parent()==f.stage and crowd.people.size()==108,"shared stage and nameless walkers")
 var legacy=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(legacy) and not legacy.extensions.get("lights",{}).has("bay32_street"),"pre-feature JSON")
 route_checks()
 await crowd_limit(1)
 for kind in f.TOUR:await episode(kind)
 await disruption()
 await crowd_limit(0)
 await episode("chess","low")
 await crowd_limit(2)
 await greetings()
 await lifecycle()
 input_tour()
 check(g.sim.valid(legacy) and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"existing saves remain valid")
 check(not g.s.extensions.get("lights",{}).has("bay32_street"),"no persistent street data")
 f.close(g)
 check(crowd.pool.is_empty() and crowd.active.is_empty(),"release original pool")
 g.queue_free()
 for i in 3:await process_frame
 print("Street peaks ",peaks," · captures ",captures.size())
 print("Bay32 street: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func flush():
 g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func advance():
 f.tick(g,DT)
 peaks[f.quality]=maxi(peaks[f.quality],crowd.pool.size())

func route_checks():
 # Probe a fully occupied meeting point separately so a flaky arrival
 # cannot silently skip the wait/exit path in the live street.
 for site in street.sites(f):
  var starts=site.starts.duplicate()
  for invalid in [f.STOPS[0][1],Vector2.ZERO,Vector2(-80.,25.),f.stage.district.door(4)]:
   starts[0]=invalid
   check(rules.start(f,site,starts).is_empty(),site.key+" rejects blocked start")
  var event=rules.start(f,site)
  check(not event.is_empty(),"valid departure "+site.key)
  if event.is_empty():continue
  var normal=rules.start(f,site)
  var trail=[]
  var safe=true
  for i in 620:
   if normal.phase not in trail:trail.append(normal.phase)
   if rules.advance(f,normal,DT,[]):break
   for p in normal.actors:safe=safe and rules.safe(f,p.pos)
  for i in normal.actors.size():safe=safe and normal.actors[i].pos.is_equal_approx(site.exits[i])
  check(safe and trail==["approach","live","finish","leave"],"clear route to exit "+site.key)
  var done=false
  var clear=true
  var waited=false
  for i in 160:
   done=rules.advance(f,event,.22,site.targets,false)
   for p in event.actors:
    waited=waited or p.wait>.2
    clear=clear and rules.safe(f,p.pos)
    for point in site.targets:clear=clear and p.pos.distance_to(point)>=.77
   if done:break
  check(clear and waited and done,"crowded destination times out without clipping "+site.key)

func occupancy_ok():
 var used=crowd.active.values()
 if used.size()+street.actors.size()>crowd.CAP[f.quality] or crowd.pool.size()>crowd.CAP[f.quality]:return false
 if street.actors.size()!=street.ids.size():return false
 for i in street.ids.size():
  var id=street.ids[i]
  var actor=street.actors[i]
  if id<0 or id>=crowd.people.size() or crowd.active.has(id) or street.ids.count(id)>1:return false
  if crowd.people[id].jogger:return false
  if actor in used or actor not in crowd.pool or actor in f.neighbors.actors.values():return false
  used.append(actor)
  var p=street.event.actors[i]
  if not rules.safe(f,p.pos) or not is_finite(p.yaw):return false
  if i>0 and street.event.actors[0].pos.distance_to(p.pos)<.77:return false
 return true

func crowd_limit(level):
 if level!=f.quality:
  var old=street.root
  f.show(g,"options")
  g.activate(C+"level:"+str(level))
  f.show(g,"walk")
  await flush()
  check(not is_instance_valid(old) and f.stage.quality==level,"released old stage at quality "+str(level))
 g.s.time=720.
 f.preview=0
 f.sync_light(g)
 var valid=true
 var active=0
 for at in [Vector2(32.,-16.5),Vector2(68.,-18.),Vector2(104.,-48.)]:
  f.look(g,at,at+Vector2.RIGHT)
  for i in 24:
   advance()
   valid=valid and occupancy_ok()
   active=maxi(active,crowd.active.size())
 check(valid and active>0 and crowd.density==100,"rush hour at junctions "+str(level))
 print("Street quality=",level," peak pool=",peaks[level]," active=",active," cap=",crowd.CAP[level])

func seek(kind):
 var site=f.visit(g,kind)
 check(not site.is_empty() and f.stage.can_stand(f.point,f.heading),"reachable "+kind)
 for i in 480:
  advance()
  if street.event.get("kind")==kind and street.event.phase=="live" and street.event.elapsed>=1.45:return true
 printerr("No live ",kind," at ",f.point," phase=",street.event.get("phase","-")," actors=",street.ids)
 check(false,"reached "+kind)
 return false

func episode(kind,tag=""):
 if not seek(kind):return
 var ids=street.ids.duplicate()
 var participants=street.actors.duplicate()
 var label=kind if tag=="" else tag
 var names=f.neighbors.paths.duplicate()
 check(ids.size()==(1 if kind in ["sketch","rain"] else 2),"party size "+label)
 check(f.stage.rain==(kind=="rain"),"matching weather "+label)
 check(occupancy_ok(),"exclusive rigs "+label)
 var obstacle=street.event.center
 if kind=="sketch":obstacle-=Vector2(sin(1.34),cos(1.34))*.62
 if kind in ["sketch","chess"]:check(f.stage._blocked(obstacle),"prop occupies pavement "+label)
 var contacts=street.art.contacts()
 check(not contacts.is_empty(),"measured attachment "+label)
 for key in contacts:
  check(contacts[key]<(.015 if key in ["foot","seat"] else .01),"contact "+label+" "+key)
 print("Street episode ",label," ids=",ids," contact metres=",contacts)
 if visual:
  # Show the actual sip and the rook in mid-move, after both hands settle.
  var moment = {"chat":4.7,"chess":2.70}.get(kind,1.45)
  while not street.event.is_empty() and street.event.phase=="live" and street.event.elapsed<moment:
   advance()
  if street.event.is_empty() or street.event.phase!="live":
   check(false,"kept cast through "+label)
   return
  await detail(label)
 var phases=[]
 var good=true
 var moved=false
 var pose=participants[0].rig
 var rook_error=0.
 var lifts=[false,false]
 var smooth=true
 var starting=pose.get_bone_pose_rotation(participants[0].bone[f.stage.family.R_ARM])
 for i in 660:
  var last=participants[0].phase
  var pos=street.event.actors[0].pos
  advance()
  if street.event.is_empty():break
  var rig=participants[0]
  var step=pos.distance_to(street.event.actors[0].pos)/(rig.stride*rig.body.scale.y)
  smooth=smooth and absf(wrapf(rig.phase-last-step,-.5,.5))<.001
  if kind=="chess" and street.event.phase=="live":
   for seat in 2:
    var rook=street.art.props[2+seat*2]
    if rook.position.y>street.art.props[0].position.y+.57:
     lifts[seat]=true
     var palm=street.art.puppets[seat].hand(f.stage.family.R_ARM)
     rook_error=maxf(rook_error,palm.distance_to(rook.position+Vector3.UP*.134))
  if street.event.phase not in phases:phases.append(street.event.phase)
  good=good and occupancy_ok() and street.ids==ids and street.actors==participants
  if not moved:moved=starting.angle_to(pose.get_bone_pose_rotation(participants[0].bone[f.stage.family.R_ARM]))>.01
 check(moved,"animated rig "+label)
 check(smooth,"stride continuity during pool reuse "+label)
 if kind=="chess":
  print("Street rook ",label," max contact error in metres ",rook_error)
  check(lifts==[true,true] and rook_error<.01,"both players lift a rook "+label)
 check(good and "finish" in phases and "leave" in phases,"one cast through natural departure "+label)
 check(street.event.is_empty() and street.ids.is_empty() and street.actors.is_empty(),"returned people "+label)
 check(participants.all(func(a):return a in crowd.pool),"returned pool "+label)
 if kind in ["sketch","chess"]:check(not f.stage._blocked(obstacle),"cleared pavement "+label)
 check(f.neighbors.paths==names,"same named residents "+label)

func disruption():
 if not seek("sketch"):return
 f.preview=2
 f.sync_light(g)
 var saw_exit=false
 var rain=false
 for i in 620:
  advance()
  if street.event.get("kind")=="sketch" and street.event.phase=="leave":saw_exit=true
  if street.event.get("kind")=="rain" and street.event.phase=="live":
   rain=true
   break
 check(saw_exit and rain,"artist packs up and shelter routine begins")
 g.s.time=1320.
 for i in 310:advance()
 check(street.event.is_empty() and street.ids.is_empty() and crowd.density<20,"22:00 dispersal")
 if not seek("walk"):return
 f.look(g,f.STOPS[0][1],Vector2(11.,0.))
 for i in 15:advance()
 check(street.event.get("kind")!="walk","distance culling")

func han(text):
 for i in text.length():
  if text.unicode_at(i)>=0x3400 and text.unicode_at(i)<=0x9fff:return true
 return false

func greetings():
 var prior=""
 for chinese in [false,true]:
  if not seek("chess"):return
  var before=street.event.duplicate(true)
  f.menu(g)
  if g.language.chinese!=chinese:g.activate(C+"language")
  for i in 10:advance()
  check(street.event==before and street.nearby(g,f).is_empty(),"menu pause")
  f.back(g)
  var item=f.approach(g)
  check(not item.is_empty(),"walk-up prompt")
  if item.is_empty():return
  var id=item.id
  check(id.begins_with("street") and item.distance>0 and not item.label.is_empty(),"street command")
  check(g.language.chinese==chinese and han(g.language.display(item.label))==chinese,"button language")
  var lens=f.stage.cam.transform
  f.stage.cam.rotate_y(PI)
  check(street.nearby(g,f).is_empty() and not street.activate(g,f,id),"turning away cancels the action")
  f.stage.cam.transform=lens
  if prior!="":
   var stale="street:"+prior.get_slice(":",1)+":"+id.get_slice(":",2)
   check(stale!=id and not street.activate(g,f,stale) and not street.activate(g,f,prior),"previous round, even if visitor id is reused")
  prior=id
  var original=g.s.duplicate(true)
  f.guide.destination=1
  check(f.primary(g)=="stop" and street.nearby(g,f).is_empty() and not street.activate(g,f,id),"guide priority")
  var position_before=f.point
  check(f.approach(g).is_empty() and f.point==position_before and f.stage.cam.transform==lens,"guided camera and position")
  f.guide.clear()
  await flush()
  var boxes=g.hitboxes.filter(func(pair):return pair[1]==C+id)
  check(boxes.size()==1,"one street button")
  if boxes.size()!=1:return
  var px=boxes[0][0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(boxes[0][0]) and g.get_hit(px)==C+id,"tap target")
  if visual:
   await shot("button_zh" if chinese else "button_en")
   if not chinese:await cost("high")
  var count=f.greeted
  touch(5,px,true)
  var cancel=InputEventScreenTouch.new()
  cancel.index=5
  cancel.position=px
  cancel.canceled=true
  g._input(cancel)
  touch(5,px,false)
  check(f.greeted==count and g.tap_id<0,"cancel touch")
  touch(6,px,true)
  touch(6,px,false)
  check(f.greeted==count+1 and g.message!="","one greeting")
  check(not street.activate(g,f,id) and g.s==original,"repeat blocked, save unchanged")
  check(han(g.language.display(g.message))==chinese,"reply language")
  for i in 8:advance()
  check(not street.event.is_empty() and street.event.actors.any(func(p):return p.get("wave",0.)>0.),"visible reply")
  if visual:await shot("zh" if chinese else "en")
  for point in [f.STOPS[0][1],Vector2(8.35,-29.),f.stage.district.door(4),f.neighbors.paths[20].pos]:
   f.look(g,point,point+Vector2.RIGHT)
   check(f.primary(g)!="" and street.nearby(g,f).is_empty() and not street.activate(g,f,id),"original priority "+str(point))
  check(g.s==original,"stale command leaves state untouched")

func lifecycle():
 if not seek("sketch"):return
 touch(1,g.joy_origin(),true)
 drag(1,g.joy_origin()-Vector2(0,42))
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 for i in 12:advance()
 check(g.joystick_id<0 and g.finger_axis==Vector2.ZERO and street.event.is_empty() and street.ids.is_empty(),"suspend cancels")
 g.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 if not seek("chess"):return
 var old=street.root
 var p=street.event.center
 var old_stage=f.stage
 f.close(g)
 check(not old_stage._blocked(p),"release removes active props")
 street.release()
 await process_frame
 check(not is_instance_valid(old) and street.event.is_empty() and street.actors.is_empty(),"idempotent release")
 f.open(g)
 await flush()
 check(street.root.get_parent()==f.stage and seek("chat"),"live re-entry")

func key(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._input(e)
 e.pressed=false
 g._input(e)

func input_tour():
 f.interactive=true
 var was_chinese=g.language.chinese
 key(KEY_L)
 check(g.language.chinese!=was_chinese,"toggle from trial")
 key(KEY_L)
 for n in f.TOUR.size():
  var kind=f.TOUR[n]
  key(KEY_1+n)
  var done=false
  # The flower delivery can reserve the whole terrace for one meeting.
  # Wait for the original action to leave rather than superseding it.
  for j in 1800:
   advance()
   if street.event.get("kind")!=kind or street.event.phase!="live" or street.event.elapsed<1.:continue
   if j%10!=0:continue
   key(KEY_F)
   var item=f.candidate(g)
   if item.is_empty():continue
   var count=f.greeted
   var save=g.s.duplicate(true)
   if n%2==0:key(KEY_ENTER)
   else:
    var e=InputEventJoypadButton.new()
    e.button_index=JOY_BUTTON_A
    e.pressed=true
    g._input(e)
   done=f.greeted==count+1 and g.s==save and not street.activate(g,f,item.id)
   break
  check(done,"keyboard or gamepad greeting "+kind)
 f.interactive=false

func metrics():
 var viewport=f.stage.viewport
 return [viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]

func shot(label):
 for i in 3:await flush()
 var image=root.get_texture().get_image()
 var path=prefix+label+".jpg"
 check(image.get_size()==DisplayServer.window_get_size() and image.save_jpg(path,.95)==OK,"real render "+label)
 captures.append(path)

func detail(label):
 # A temporary inspection lens on the real coast, analogous to the existing
 # café close-up. Normal controls and UI are captured separately in en/zh.
 var s=f.stage
 var kind=street.event.kind
 var center=Vector2.ZERO
 for p in street.event.actors:center+=p.pos
 center/=street.actors.size()
 var focus=Vector3(center.x,1.03,center.y)
 var offset=Vector3(-2.93,.72,-1.26)
 match kind:
  "walk":offset=Vector3(3.72,.54,.86)
  "chess":
   focus.y=.87
   offset=Vector3(1.,1.72,3.2)
  "sketch":
   focus+=Vector3(-.32,.04,-.08)
   offset=Vector3(1.39,1.18,-2.24)
  "rain":
   focus.y=1.23
   offset=Vector3(-3.23,.52,-1.75)
 f.show(g,"photo")
 s.cam.position=focus+offset
 s.cam.look_at(focus)
 if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",offset.length())
 if s.reflection:
  s.mirror.position=s.cam.position*Vector3(1,-1,1)
  s.mirror.rotation=Vector3(-s.cam.rotation.x,s.cam.rotation.y,-s.cam.rotation.z)
 await shot(label)
 await cost(label)
 f.show(g,"walk")
 s.update(0.,f.point,f.heading,false,true)

func cost(label):
 var active=metrics()
 var visible=[]
 for actor in street.actors:
  visible.append(actor.body.visible)
  actor.body.visible=false
 street.root.visible=false
 for i in 2:await flush()
 var bare=metrics()
 street.root.visible=true
 for i in street.actors.size():street.actors[i].body.visible=visible[i]
 print("Street view ",label," quality=",f.quality," size=",f.stage.viewport.size," draws/primitives=",active," hidden=",bare)
 check(active[0]>bare[0] and active[1]>bare[1] and bare[0]>0,"renderer statistics "+label)
 # Rebuild the real touch targets after the comparison without ticking time.
 await flush()

extends "res://tools/visit_test.gd"

const Prize=preload("res://scripts/features/claw_prize.gd")
const Round=preload("res://scripts/features/claw_round.gd")
const Layout=preload("res://scripts/features/coast_home_layout.gd")
const C="screen/arcade/"
const SHOTS="res://output/arcade/"
var f
var street

func photo(label):
 if not visual:return
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+label+".png")==OK,"capture "+label)

func sequence(steps):
 for op in steps:
  if not await tap(C+op):return false
 return true

func step_until(phase):
 for i in 160:
  if f.play.phase==phase:return true
  if f.mode!="play":break
  g._process(.041)
 return check(false,"expected "+phase+", got "+f.play.phase)

func enter_arcade():
 var coast=g.venues.coast
 f=g.venues.arcade
 f.enter(g)
 check(coast.active and f.hall==null,"distant cabinet inaccessible")
 var id=coast.guide.ARCADE
 if not await walk_to_door(id,"door:"+str(id)):return false
 street=coast.point
 if not check(g.arcade_free() and not coast.active and g.room<0,"independent arcade room"):return false
 await photo("hall")
 var pos=g.pos
 if not await tap(C+"lanes") or not check(g.venues.lights.desk.key=="lanes","walk into Pier Arcade"):return false
 if not await tap("screen/lights/back") or not check(g.arcade_free() and g.pos==pos,"return to the hall"):return false
 g.activate(C+"use")
 check(g.arcade_free() and not f.nearby(g),"must approach first")
 var stick=g.joy_origin()+Vector2(0,-36)
 touch_at(stick,true)
 for i in 5:g._process(.047)
 touch_at(stick,false)
 check(g.pos.y<4.4 and not g.cycling(),"walk indoors")
 var pixel=g.cam.unproject_position(Vector3(0,2.17,.6))
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(not g.path.is_empty(),"tap the visible machine"):return false
 for i in 35:g._process(.051)
 await photo("near")
 if not check(f.nearby(g) and g.pos==f.SEAT,"ready at the controls"):return false
 return await tap(C+"use")

func play_rounds():
 var old=g.s.duplicate(true)
 var key=InputEventKey.new()
 key.pressed=true
 key.keycode=KEY_RIGHT
 g._input(key)
 var pad=InputEventJoypadButton.new()
 pad.pressed=true
 pad.button_index=JOY_BUTTON_DPAD_LEFT
 check(f.play.aim.x>0,"keyboard movement")
 g._input(pad)
 check(f.play.aim.is_zero_approx(),"controller movement")
 if not await sequence(["translate","translate","drop"]):return false
 if not step_until("miss"):return false
 check(f.mode=="result" and g.s==old,"empty claw")
 if not await sequence(["again","right","far","drop"]):return false
 if not step_until("slip"):return false
 await photo("slip")
 if not step_until("lost"):return false
 check(is_equal_approx(f.play.feet.y,Round.DECK) and g.s==old,"dropped on the deck")
 if not await sequence(["again","right","far","far","drop"]):return false
 if not step_until("fall"):return false
 if not await tap("back"):return false
 for i in 90:g._process(.051)
 g.activate(C+"take")
 check(f.nearby(g) and g.s==old and not Prize.owned(g.s),"no reward on early exit")
 if not await sequence(["use"]):return false
 await photo("aim")
 if not await sequence(["right","far","far","drop"]):return false
 for op in ["left","drop","again","take","shelf"]:g.activate(C+op)
 if not step_until("carry"):return false
 for i in 10:g._process(.052)
 await photo("carry")
 if not step_until("fall"):return false
 for i in 10:g._process(.041)
 await photo("fall")
 check(g.s==old and f.play.feet.y>Round.TRAY,"not awarded in the air")
 if not step_until("landed"):return false
 var item=f.hall.toys[f.play.toy]
 check(item.position==f.play.feet and is_equal_approx(item.position.y,Round.TRAY),"visible prize in the bin")
 check(f.mode=="won" and f.first and Prize.owned(g.s) and g.sim.valid(g.s),"one prize at landing")
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and Prize.owned(disk.s),"award survives a quit before Take")
 await photo("prize")
 if not await sequence(["take","listen"]):return false
 await photo("chat")
 if not await sequence(["translate","translate","shelf"]):return false
 await photo("home_hint")
 check(not item.visible and g.Life.LearningBook.has(g.s,"arcade-fox-0"),"collect and speak")
 var saved=g.s.duplicate(true)
 for op in ["take","bed","shelf","drop"]:g.activate(C+op)
 check(g.s==saved,"stale commands ignored")
 if not await tap(C+"again"):return false
 check(f.hall.toys.all(func(t):return t.visible),"restock all practice toys")
 if not await sequence(["near","near","near","left","left","drop"]):return false
 if not step_until("landed"):return false
 check(not f.first and g.s==saved,"practice cannot duplicate reward")
 if not await tap("back") or not await tap(C+"exit"):return false
 var coast=g.venues.coast
 if not check(coast.active and coast.point==street and f.hall==null and not g.inside.visible,"same door after playing"):return false
 if not await tap(H+"door:"+str(coast.guide.ARCADE)):return false
 check(g.arcade_free() and g.s==saved and f.hall.toys.size()==5,"re-enter with one trophy")
 return await tap(C+"exit")

func bring_home():
 var cash=g.s.cash
 g.sign_lease()
 if not check(g.sim.housed() and g.s.cash<cash,"rent after first win"):return false
 for op in ["menu","lodging","home","furnish","tab:3","piece:maple_fox","put","finish","back"]:
  if not await tap(H+op):return false
 if visual:await frame() # Draw the rebuilt street before tearing it down.
 # Leaving the apartment and backgrounding must replace the checkpoint
 # made while placing the trophy, without moving it or replaying the win.
 var outside=g.venues.coast.point
 g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var stored=Layout.read(g.s)
 if not check("maple_fox" in stored,"home placement"):return false
 await unload()
 if visual:RenderingServer.force_draw(false)
 launch()
 await frame()
 if not check(g.venues.coast.mode=="walk" and g.venues.coast.point.is_equal_approx(outside),"background outside after furnishing"):return false
 check(Prize.owned(g.s) and Layout.read(g.s)==stored and g.sim.source=="primary","reopen with position")
 for op in ["menu","lodging","home"]:
  if not await tap(H+op):return false
 await frame()
 var home=g.venues.coast.home
 var toy=home.stage.furniture.pieces["maple_fox"]
 return check(toy.visible and g.two(toy.position).is_equal_approx(Layout.center("maple_fox",stored.maple_fox)),"fox visible at saved spot")

func constraints():
 for bad in [null,1,[],{},{"fox":1},{"fox":false},{"fox":true,"cash":500}]:
  var state=g.s.duplicate(true)
  state.extensions.claw_prize=bad
  check(not g.sim.valid(state),"invalid trophy "+str(bad))
 check(Prize.valid({}),"old saves without extensions")
 var legacy=Life.new(false)
 check(not Prize.award(legacy) and not Prize.owned(legacy.s),"legacy save")
 for dt in [.016,.04,.067]:
  for target in Round.TOYS:
   var r=Round.new()
   r.aim=target
   r.carriage=target
   r.drop()
   for i in 400:
    if r.phase=="landed":break
    r.advance(dt)
   check(r.phase=="landed" and r.toy==Round.TOYS.find(target),"win with each toy")
 var edge=Round.new()
 for i in 20:edge.adjust(Vector2(1,1))
 check(edge.aim==Round.LIMIT,"limit diagonal input")
 var miss=Round.new()
 miss.phase="fall"
 miss.fall_from=2.
 miss.feet=Vector3(1.,2.,0.)
 miss.advance(1.)
 check(miss.phase=="lost","fall outside the bin never wins")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 launch()
 g.s.pace=false
 await frame()
 constraints()
 if check(await enter_arcade(),"enter") and check(await play_rounds(),"claw machine"):
  check(await bring_home(),"home")
 await unload()
 f=null
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Maple arcade: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

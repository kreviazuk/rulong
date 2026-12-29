extends "res://tools/store_door_test.gd"

# Exercise the release input and draw path on the same solo life. Only
# walking distances are skipped; every menu and activity uses real taps.
const P="screen/pastimes/"
var coast
var outdoor
var visited=[]

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("wheels"),3)
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("ocean"),3)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 coast=g.venues.coast
 outdoor=g.experiences.outdoor
 if "--zh" in args and not g.language.chinese:g.toggle_language()
 await frame()
 for op in ["bus:board","baggage:open","climb:enter","beacon:island","beacon:enter"]:
  g.activate(H+op)
  check(not outdoor.busy() and coast.mode=="walk","no remote "+op)
 g.activate(P+"rov:station")
 check(not outdoor.busy(),"no remote ROV")
 for row in [[14,"door:14","bus:board"],[19,"airport","baggage:open"],[20,"sun","climb:enter"],[16,"pastime","rov:station"],[18,"beacon:island","beacon:enter"]]:
  if not await visit(row[0],row[1],row[2]):break
 check(visited.size()==5,"all outdoor activities "+str(visited))
 outdoor.release(g)
 await unload()
 print("Bay 35 outdoors: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

func visit(id,door,op):
 var key=op.get_slice(":",0)
 coast.point=coast.guide.goal(coast.stage.district,id)
 coast.guide.frame_stop(coast,id)
 coast.stage.update(0.,coast.point,coast.heading,false,true)
 await frame()
 if not check(coast.action(g)==door,"at "+door+" got "+coast.action(g)):return false
 if not await tap(H+door):return false
 if key=="rov":
  if not await tap(P+"cast"):return false
  g.activate(P+op)
  check(not outdoor.busy() and g.venues.pastimes.fishing,"deployed fishing line blocks launch")
  if not await tap(P+"pull"):return false
 var point=coast.point
 var state=g.s.duplicate(true)
 var old=coast.stage.viewport.render_target_update_mode
 var target=(P if key=="rov" else H)+op
 await frame()
 for b in g.hitboxes:
  if b[1]!=target:continue
  for down in [true,false]:
   var cancel=InputEventScreenTouch.new()
   cancel.index=4
   cancel.position=b[0].get_center()
   cancel.pressed=down
   cancel.canceled=not down
   g._input(cancel)
  break
 if not check(not outdoor.busy() and g.tap_id<0,"cancel "+target):return false
 if not await tap(target):return false
 await frame()
 if not check(outdoor.busy() and outdoor.key==key,"opened "+key):return false
 var a=outdoor.game
 check(g.hitboxes.is_empty() and g.joystick_id<0,"no street hits in "+key)
 check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street frozen during "+key)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(a.paused,"stay paused until foreground in "+key)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(not a.paused and coast.outdoors._paused,"resume only "+key)
 g.held.right=1
 for i in 6:g._process(.05)
 check(coast.point==point and g.s.time==state.time,"freeze walking and time in "+key)
 if key=="climb":g.back()
 await frame()
 var box=Rect2()
 match key:
  "beacon":
   box=a.hot.get("exit",Rect2())
   box.position+=((g.view-Vector2(1000,500))*.5).round()
  "rov":box=a.panel.rectangles.get("rov:exit",Rect2())
  "climb":box=a.rect("climb:exit")
  _:box=a.hot.get(key+":exit",Rect2())
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).encloses(box),"reachable "+key+" exit"):return false
 for pressed in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=2
  e.position=box.get_center()
  e.pressed=pressed
  g._input(e)
 if not check(not outdoor.busy() and g.held.is_empty() and a.leaving,"exit "+key):return false
 check(coast.stage.viewport.render_target_update_mode==old,"restore street after "+key)
 check(g.s==state,"no life changes from "+key)
 if key in ["baggage","rov"]:g.back()
 await frame()
 if not check(coast.point==point and g.page==coast.PAGE and coast.mode=="walk" and coast.action(g)==door,"same door after "+key):return false
 visited.append(key)
 return true

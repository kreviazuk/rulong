extends SceneTree
var g
var errors=0
var checks=0
var taps=0
var visual=false
var slot=""

func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page)
 errors+=1
 if errors>=6:quit(1)
func draw_frame():
 g._process(.05)
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func touch(p,pressed):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.position=p
 e.pressed=pressed
 g._input(e)
func tap(cmd):
 await draw_frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  touch(p,true)
  touch(p,false)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 3:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/v010_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func edges():
 await draw_frame()
 var clear_zone=Rect2(0,80,g.view.x,g.view.y-198)
 for entry in g.hitboxes:
  var box=entry[0]
  check(not box.intersects(clear_zone),"clear center "+entry[1])
  check(box.size.y>=44 and Rect2(Vector2.ZERO,g.view).encloses(box),"size "+entry[1])
  check(g.get_hit(box.get_center())==entry[1],"reachable "+entry[1])
func no_hud(label):
 var before=g.page
 var pos=g.pos
 var clock=g.s.time
 g.s.pace=true
 await tap("scenic")
 var frozen=g.s.time
 await snap(label)
 await draw_frame()
 check(g.scenic and g.hitboxes.is_empty() and g.page==before,"no controls")
 check(g.pos==pos and g.s.time==frozen and frozen>=clock,"paused")
 var center=g.view*.5
 var yaw=g.orbit
 touch(center,true)
 g.handle_drag(1,center+Vector2(47,0))
 touch(center+Vector2(47,0),false)
 check(g.scenic and yaw!=g.orbit,"drag in scenic")
 touch(g.joy_origin(),true)
 touch(g.joy_origin(),false)
 check(not g.scenic and g.joystick_id<0 and g.page==before,"single tap restores")
 g.pad("scenic",true)
 g.pad("back",true)
 check(not g.scenic and g.page==before,"keyboard and system back")
 g.s.pace=false
func tour():
 check(g.s.compact and g.room==-1,"minimal by default")
 await snap("town")
 await edges()
 check(buttons().size()<=5 and "use" in buttons() and "map" in buttons(),"street actions")
 var p=g.joy_origin()
 touch(p+Vector2(36,0),true)
 check(g.finger_axis.x>.5 and g.joystick_id==1,"stick")
 touch(p,false)
 await no_hud("scenic")
 await tap("camera")
 await tap("phone")
 await snap("phone")
 await draw_frame()
 for item in g.venues.phone_apps(g):check(item[2] in buttons(),"app "+item[2])
 for id in ["guide","logbook","ruby","playhouse","go:"+str(g.sim.quest()[0])]:check(id in buttons(),"pinned "+id)
 for entry in g.hitboxes:check(g.get_hit(entry[0].get_center())==entry[1],"phone "+entry[1])
 await tap("settings")
 await snap("settings")
 await tap("compact")
 check(not g.s.compact and not g.Life.new(true,slot).s.compact,"saved full mode")
 await tap("save")
 await snap("full")
 await draw_frame()
 check("quick:jobs" in buttons() and "guide" in buttons() and "ruby" in buttons(),"full shortcuts")
 await tap("settings")
 await tap("compact")
 check(g.s.compact and g.Life.new(true,slot).s.compact,"saved minimal mode")
 await tap("save")
 await tap("use")
 await snap("site")
 await edges()
 await tap("intro")
 check(g.hello_until>g.time,"greeting on request")
 await snap("intro")
 await tap("site_more")
 await snap("more")
 check(g.site_expanded and g.page=="site","complete list")
 await tap("site_more")
 check(not g.site_expanded and g.page=="site","collapse menu")
 await no_hud("room")
 await tap("site_more")
 g.back()
 check(not g.site_expanded and g.page=="site","back from full list")
 await tap("talk")
 check(g.page=="talk","English conversation")
 await snap("talk")
 await tap("listen")
 await tap("cn")
 await tap("hide")
 check(g.hidden and not g.s.cn,"self recall")
 await snap("recall")
 await tap("hide")
 await tap("cn")
 await tap("answer:"+str(g.options.find(4)))
 check(g.wrong>=0 and not g.answer_ok,"try again")
 await tap("answer:"+str(g.options.find(3)))
 check(g.answer_ok,"answered")
 await snap("answered")
 await tap("repeat")
 await tap("next")
 await tap("back")
 check(g.page=="site","resume venue")
 await tap("mission")
 check(g.page=="explore","mission")
 await tap("back")
 await tap("leave")
 await tap("map")
 await tap("go:6")
 await snap("travel")
 check(g.auto_id==6,"route")
 await tap("scenic")
 var here=g.pos
 for n in 20:g._process(.05)
 check(g.auto_id==6 and g.pos==here,"pause route")
 g.back()
 await tap("stop")
 check(g.auto_id<0 and g.page=="","cancel route")
 for i in g.Life.KEY.size():
  g.enter(i)
  await edges()
  check("mission" in buttons() and "site_more" in buttons() and g.site_first() in buttons(),"venue "+str(i))
  await tap("site_more")
  check(g.site_expanded,"menu "+str(i))
  await tap("close")
  check(g.room==i and g.page=="","roam "+str(i))
  await tap("leave")
  check(g.room<0,"exit "+str(i))
 g.pos=g.doorstep(0)
 g.orbit=.6
 g.s.bike=true
 g.s.extensions.motors={"active":"auto1","owned":["auto1"],"parked":0}
 await edges()
 for id in ["quick:motors","bicycle","camera","use"]:check(id in buttons(),"context action "+id)
 await tap("quick:motors")
 check(g.page=="screen/motors","nearby car")
 await process_frame
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-quiet-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.sim.path=slot
 g.sim.local=true
 g._process(.033)
 await tour()
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Interface tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

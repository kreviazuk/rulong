extends SceneTree
# Run with -- --smoke --coast. Add --visual on a graphics device for captures.
const C="screen/coast/"
const OUT="res://output/coast_018/game/"
const Book=preload("res://scripts/features/coast_home_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const SUFFIXES=["",".bak",".writing"]
var g
var f
var h
var visual=false
var slot=""
var checks=0
var failed=0
var steps=0

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label," / ",g.page," / ",f.mode," / ",h.mode if h!=null else "-")
 return ok

func frame():
 g._process(.05)
 await process_frame
 RenderingServer.force_draw(false)

func snap(label):
 if not visual:return
 # Let lens and actor interpolation settle without rendering intermediate steps.
 for i in 9:g._process(.05)
 for i in 2:await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(OUT+label+".png")==OK,"capture "+label)

func touch(id,p,down):
 var event=InputEventScreenTouch.new()
 event.index=id
 event.position=p
 event.pressed=down
 g._input(event)

func drag(id,p):
 var event=InputEventScreenDrag.new()
 event.index=id
 event.position=p
 g._input(event)

func tap(cmd):
 await frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  if not check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),cmd+" on screen"):return false
  touch(1,p,true)
  touch(1,p,false)
  return true
 return check(false,cmd+" missing")

func rewards():
 return [Book.total(g.s),Learning.count_all(g.s),g.s.cash,g.s.xp,g.s.kid]

func roam():
 return f.active and f.mode=="home" and h.mode=="roam"

func leave_activity(label):
 g.back()
 return check(roam() and h.selected==-1,label+" returns to free movement")

func controls():
 var joy=g.joy_origin()
 var origin=h.stage.spots[0]
 var direction=Vector2.RIGHT
 for candidate in [Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2.LEFT]:
  if h.nav.allowed(origin+candidate*.63):
   direction=candidate
   break
 touch(2,joy,true)
 drag(2,joy+direction*43.)
 for i in 4:g._process(.05)
 touch(2,joy,false)
 check(h.stage.spots[0].distance_to(origin)>.05 and g.joystick_id<0,"indoor joystick and release")
 for i in 2:
  check(h.nav.allowed(h.stage.spots[i]) and is_finite(h.stage.yaws[i]),"actor on walkable floor "+str(i))
 var center=g.view*.5
 var z=h.stage.zoom
 var a=center-Vector2(55,0)
 var b=center+Vector2(55,0)
 touch(3,a,true)
 touch(4,b,true)
 drag(4,b+Vector2(65,0))
 check(not is_equal_approx(z,h.stage.zoom),"indoor pinch zoom")
 drag(4,b)
 touch(4,b,false)
 touch(3,a,false)
 check(roam() and g.tap_id<0 and g.pinch_id<0,"pinch released without accidental action")

func approach(index):
 if not (await tap(C+"list")):return false
 if not check(h.mode=="list","task list"):return false
 if not (await tap(C+"act:"+str(index))):return false
 var safe=true
 # Keep this loop synchronous: the engine frame limit should cover only UI
 # redraws, not every 50 ms of navigation across the apartment.
 for i in 260:
  if h.mode=="ask" or f.mode!="home":break
  g._process(.05)
  steps+=1
  for p in h.stage.spots:
   if not p.is_finite() or not h.nav.allowed(p):safe=false
 check(safe,"navigation stays clear of furniture "+str(index))
 if not check(f.mode=="home" and h.mode=="ask" and h.selected==index,"arrived at "+str(index)):return false
 var options=h.options.duplicate()
 options.sort()
 return check(options==[2,4,5],"one matching and two distractor lines")

func drop_at(correct):
 var p=h.start(g)
 var q=h.target(g)
 var bounds=Rect2(Vector2.ZERO,g.view)
 if not check(bounds.has_point(p) and bounds.has_point(q),"drag endpoints visible"):return false
 if not correct:
  q=Vector2(g.view.x*(.16 if q.x>g.view.x*.5 else .84),g.view.y*.34)
 touch(5,p,true)
 drag(5,p.lerp(q,.28))
 drag(5,q)
 touch(5,q,false)
 return true

func complete(index,replay=false):
 var label=Book.ACTS[index].id
 var before=rewards()
 if not (await approach(index)):return false
 if index==0 and not replay:await snap("ask")
 var right=h.options.find(2)
 if not replay:
  var wrong=(right+1)%3
  if not (await tap(C+"answer:"+str(wrong))):return false
  check(h.mode=="ask" and h.wrong==wrong and rewards()==before,"wrong reply gives no reward "+label)
 if not (await tap(C+"answer:"+str(right))):return false
 if not check(h.mode=="place" and rewards()==before,"correct reply waits for drop "+label):return false
 if index==0 and not replay:await snap("place")
 await frame()
 if not replay:
  if not drop_at(false):return false
  check(h.mode=="place" and rewards()==before,"missed target gives no reward "+label)
  await frame()
 if not drop_at(true):return false
 if not check(h.mode=="done" and Book.done(g.s,index),"finished "+label):return false
 var after=rewards()
 if replay:
  check(after==before,"replaying a finished chore gives no rewards")
 else:
  check(after[0]==before[0]+1 and after[1]==before[1]+1,"one chore and one expression "+label)
 # A second release from the same pointer must be harmless.
 touch(5,Vector2.ZERO,false)
 check(rewards()==after and h.mode=="done","stale release "+label)
 if not replay and index in [0,1,4]:
  await snap("done" if index==0 else "done_"+label)
 var objects=h.stage.LAYERS[index]
 for j in 2:
  if objects[j]!="":
   check(h.stage.props[objects[j]].visible==(j==1),"updated prop "+objects[j])
 if index==3:
  if not (await tap(C+"read")):return false
  if not check(h.mode=="story","storybook opened"):return false
  await snap("story")
  for page in range(2,5):
   if not (await tap(C+"next")):return false
   check(h.mode=="story" and rewards()==after,"storybook page "+str(page))
  await snap("story_end")
 return leave_activity(label)

func tour():
 var town=g.pos
 var original=g.s.home.duplicate()
 var base=rewards()
 if not (await tap("quick:coast")):return false
 if not check(f.active and f.mode=="walk","entered coast"):return false
 var start=f.point
 # A non-default return point catches accidental resets to the café spawn.
 var joy=g.joy_origin()
 touch(2,joy,true)
 drag(2,joy+Vector2(0,-43))
 for i in 5:g._process(.05)
 touch(2,joy,false)
 var shore=f.point
 var yaw=f.heading
 check(shore.distance_to(start)>.1,"non-default coast position")
 if not (await tap(C+"home")):return false
 if not check(f.mode=="home","entered home"):return false
 h=f.home
 if not check(roam() and Book.total(g.s)==0,"first visit starts free"):return false
 await snap("home")
 if not (await tap(C+"list")):return false
 await snap("list")
 if not leave_activity("list"):return false
 controls()
 if not (await approach(0)):return false
 if not leave_activity("question"):return false
 if not (await approach(0)):return false
 if not (await tap(C+"answer:"+str(h.options.find(2)))):return false
 if not check(h.mode=="place","can cancel placement"):return false
 if not leave_activity("placement"):return false
 check(rewards()==base,"cancelled chores untouched")
 for i in 6:
  if not (await complete(i)):return false
 check(Book.total(g.s)==6 and Learning.count_all(g.s)==base[1]+6,"six different expressions")
 var saved=g.Life.new(true,slot)
 check(not saved.fallback and saved.valid(saved.s) and Book.total(saved.s)==6,"autosave reload")
 check(Learning.count_all(saved.s)==base[1]+6 and saved.s.home==original,"learning and outdoor spawn restored")
 var tomorrow=saved.s.duplicate(true)
 tomorrow.day+=1
 check(Book.total(tomorrow)==0 and Book.row(tomorrow,0)!=Book.row(saved.s,0),"new day rotates household prompts")
 if not (await complete(0,true)):return false
 await snap("tidy")
 g.back()
 if not check(f.active and f.mode=="walk" and is_instance_valid(f.stage),"return to promenade"):return false
 check(f.point.is_equal_approx(shore) and absf(angle_difference(f.heading,yaw))<.001,"position and heading restored")
 if not (await tap(C+"home")):return false
 h=f.home
 check(roam() and Book.total(g.s)==6,"visit again on same day")
 for i in 6:
  check(h.stage.props[h.stage.LAYERS[i][1]].visible,"finished prop survives re-entry "+str(i))
 # A new day resets the room, not the learning ledger or past housing data.
 g.s.day+=1
 g._process(.05)
 for i in h.SPOTS.size():
  check(not h.stage.props[h.stage.LAYERS[i][1]].visible,"new day resets room "+str(i))
  check(Book.finish(g,i) and not Book.finish(g,i),"second set awarded once")
 check(Learning.count_all(g.s)==base[1]+12,"all 12 distinct expressions")
 g.s.day+=1
 for i in h.SPOTS.size():Book.finish(g,i)
 check(Learning.count_all(g.s)==base[1]+12,"no duplicate phrases on third day")
 var third=g.Life.new(true,slot)
 check(not third.fallback and third.s.day==g.s.day and Book.total(third.s)==6,"third day saves without new words")
 for actor in 2:
  var ok=true
  for a in h.SPOTS:
   for b in h.SPOTS:
    var src=a[actor+1]
    var dst=b[actor+1]
    var result=h.nav.route(src,dst)
    if result.is_empty() or result[-1]!=dst:ok=false
    for waypoint in result:
     if not h.nav.clear_line(src,waypoint):ok=false
     src=waypoint
  check(ok,"all pairs clear of furniture for actor "+str(actor))
 g.back()
 g.back()
 check(not f.active and g.page=="" and not root.disable_3d and g.pos==town,"town camera and player restored")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or ("--coast" not in args and not OS.has_feature("coast")):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 slot="user://qa-home-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in SUFFIXES:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 if not g.testing or g.sim.local or f==null:
  quit(2)
  return
 g.s.pace=false
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 var old=g.Life.new(true,slot)
 check(not old.fallback and old.valid(old.s) and Book.total(old.s)==0,"old save without home progress")
 var finished=await tour()
 check(finished,"tour completed")
 if f.active:f.close(g)
 g.sim.local=false
 g.queue_free()
 for i in 2:await process_frame
 var dir=DirAccess.open("user://")
 for suffix in SUFFIXES:
  if FileAccess.file_exists(slot+suffix):dir.remove(slot+suffix)
 print("Coast home tests: ",checks," checks, ",steps," navigation ticks, failures=",failed)
 quit(mini(1,failed))

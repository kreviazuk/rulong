extends "res://tools/visit_test.gd"

# -s tools/coast_midnight_test.gd -- --smoke --coast [--visual]
const Book=preload("res://scripts/features/midnight_book.gd")
const C="screen/midnight/"
const SHOTS="res://output/midnight/"
var f

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SHOTS+label+".png")==OK,"shot "+label)

func actions(ids):
 for id in ids:
  if not await tap(C+id):return false
 return true

func saved(label):
 var disk=Life.new(true,slot,true)
 var p=Book.read(g.s)
 return check(disk.source=="primary" and Book.read(disk.s)==p and p[label],"saved "+label)

func enter_model(expected):
 var v=g.venues.visit
 if not await tap("visit_map") or not await tap("screen/visit/go:4") or not inspect_stop(v,4):return false
 if expected=="ticket":await photo("entry")
 if not await tap("screen/visit/midnight"):return false
 await frame()
 return check(g.page=="screen/midnight" and f.mode==expected,"open model at "+expected)

func station(expected):
 launch()
 g.s.pace=false
 await frame()
 f=g.venues.midnight
 f.open(g)
 if not check(g.page==g.venues.coast.PAGE and f.mode=="","cannot board from the street"):return false
 if expected=="ticket":g.s.extensions.seasons.seed=23
 if not await walk_to_door(14,"door:14") or not await tap(H+"bus:hall"):return false
 if not check(g.visit_free() and g.room==14,"enter the station"):return false
 return await enter_model(expected)

func close_model():
 if not await tap("back"):return false
 await frame()
 return check(g.visit_free() and g.room==14 and g.hero.node.visible and not is_instance_valid(f.stage.viewport),"return to station and release town")

func restart():
 var trip=Book.read(g.s)
 if not await close_model() or not await leave_store(14):return false
 f=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 if not await station("walk"):return false
 return check(g.sim.source=="primary" and Book.read(g.s)==trip and trip.post and not trip.cafe,"resume with one clue")

func departure():
 if not await actions(["listen","cn"]):return false
 await photo("ticket")
 var before=g.s.duplicate(true)
 for pair in [["platform:1","time:1"],["platform:3","time:2"]]:
  if not await actions(pair+["board"]):return false
  if not check(f.mode=="ticket" and f.hint!="" and g.s==before,"wrong platform or time is free"):return false
 if not await actions(["platform:3","time:1","board"]):return false
 if not check(f.mode=="arrival" and is_instance_valid(f.stage.viewport),"train arriving") or not saved("boarded"):return false
 for i in 11:g._process(.05)
 await photo("arrival")
 if not await tap(C+"skip"):return false
 if not check(g.midnight_free(),"step off the train"):return false
 await photo("town")
 g.activate(C+"use")
 if not check(f.mode=="walk" and f.nearby()=="","no remote inspection from the tracks"):return false
 var edge=f.stage.project(g,Vector3(0,0,2.25))
 if not check(g.get_hit(edge)=="","plaza unobstructed up to the platform edge"):return false
 return true

func walk():
 var before=g.s.time
 g.s.pace=true
 for i in 50:g._process(.05)
 g.s.pace=false
 if not check(g.s.time==before,"model clock pauses passive time"):return false
 var start=f.pos
 var station_pos=g.pos
 var stick=g.joy_origin()+Vector2(0,-40)
 touch_at(stick,true)
 for i in 5:g._process(.05)
 touch_at(stick,false)
 if not check(f.pos.y<start.y-.25 and g.joystick_id<0 and station_pos==g.pos,"joystick moves only the miniature"):return false
 await frame()
 var goal=Vector2(-2,1.4)
 var pixel=f.stage.project(g,Vector3(goal.x,0,goal.y))
 if not check(Rect2(Vector2.ZERO,g.view).has_point(pixel) and g.get_hit(pixel)=="","free plaza floor"):return false
 touch_at(pixel,true)
 touch_at(pixel,false)
 if not check(f.target!=null,"touch floor to walk"):return false
 for i in 100:
  if f.target==null:break
  g._process(.05)
 return check(f.target==null and f.pos.distance_to(goal)<.15 and g.pos==station_pos,"reach selected point")

func approach(id):
 if not await tap(C+"go:"+id):return false
 for i in 150:
  if f.target==null:break
  g._process(.05)
 if not check(g.midnight_free() and f.target==null and f.nearby()==id,"walk up to "+id):return false
 if not await tap(C+"use"):return false
 return check(f.mode==id,"inspect "+id)

func collect(id):
 if not await approach(id) or not await actions(["listen","cn"]):return false
 if not check(f.cn,"translated "+id):return false
 await photo(id)
 if not await tap(C+"keep"):return false
 return check(g.midnight_free(),"leave "+id) and saved(id)

func ring(stamp,count):
 if not await tap(C+"stamp:"+str(stamp)):return false
 for i in count:
  if not await tap(C+"ring"):return false
 return true

func return_train():
 if not await approach("clock") or not await actions(["listen","listen_cafe","cn"]):return false
 var p=Book.read(g.s)
 var before=g.s.duplicate(true)
 if not await ring(1-p.stamp,p.rings) or not await tap(C+"call"):return false
 if not check(f.mode=="clock" and f.hint!="" and g.s==before,"wrong stamp does not call a train"):return false
 if not await tap(C+"reset") or not await ring(p.stamp,5-p.rings) or not await tap(C+"call"):return false
 if not check(f.mode=="clock" and f.hint!="" and g.s==before,"wrong ring count does not call a train"):return false
 if not await tap(C+"reset") or not await ring(p.stamp,p.rings):return false
 await photo("clock")
 if not await tap(C+"call"):return false
 if not check(f.mode=="returning","train on its way") or not saved("called"):return false
 for i in 90:
  if f.mode!="returning":break
  g._process(.05)
 if not check(f.mode=="train","return train stops without skipping"):return false
 if not await close_model() or not await enter_model("train"):return false
 if not await actions(["listen","cn"]):return false
 await photo("train")
 return true

func souvenir():
 if not await tap(C+"home") or not saved("home"):return false
 if not check(f.mode=="souvenir","keep the ticket"):return false
 if not await actions(["listen","cn"]):return false
 await photo("souvenir")
 var ticket=g.s.duplicate(true)
 if not await tap(C+"revisit") or not check(g.midnight_free(),"revisit the town"):return false
 if not await approach("post") or not await tap(C+"keep"):return false
 var p=Book.read(ticket)
 if not await approach("clock") or not await ring(p.stamp,p.rings):return false
 if not await actions(["call","skip","home","revisit"]):return false
 g.activate(C+"call")
 g.activate(C+"home")
 if not check(g.s==ticket and g.midnight_free(),"no duplicate reward"):return false
 if not await close_model() or not await enter_model("souvenir"):return false
 if not check(g.s==ticket and g.sim.valid(g.s),"reopen the same ticket"):return false
 return await close_model() and await leave_store(14)

func story():
 if not await station("ticket") or not await departure() or not await walk():return false
 if not await approach("clock"):return false
 var trip=Book.read(g.s)
 g.activate(C+"call")
 if not check(f.mode=="clock" and trip==Book.read(g.s),"no train without clues"):return false
 if not await tap("back") or not await collect("post"):return false
 if not await restart() or not await collect("cafe"):return false
 if not await return_train() or not await souvenir():return false
 return check(g.s.time==480 and g.s.day==1 and g.s.cash==500 and not g.s.employed and g.s.shift==0,"model leaves everyday life unchanged")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 check(await story(),"complete midnight trip")
 f=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast midnight: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

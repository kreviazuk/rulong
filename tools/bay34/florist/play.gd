extends SceneTree

# Without both flags the retail scene might read a real save. Start only an
# in-memory solo life. The automatic tour also uses the real game input path.
const Host=preload("res://tools/bay34/florist/host.gd")
const Book=Host.Book
var args=OS.get_cmdline_user_args()
var g
var f
var host
var m
var checks=0
var failures=0
var suite=false
var shots=0
var baseline
var previous
var logger=Errors.new()

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

func _init():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL florist ",label)
 return ok

func boot():
 seed(3426)
 g=load("res://main.tscn").instantiate()
 g.set_meta("workshop_preview",true)
 g.sim=g.Life.new(false)
 if not g.sim.choose_start("solo"):return false
 g.sim.s.pace=false
 g.sim.s.time=660
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 if "--zh" in args:g.toggle_language()
 if not g.testing or g.slots!=null or g.sim.local or g.language.path!="":return false
 f=g.venues.coast
 host=Host.new()
 if not host.install(g,suite or "--auto" in args):return false
 # Place the player at the existing building. Everything from the street
 # door onwards (including the shop menu's page changes) is tapped.
 f.point=f.guide.goal(f.stage.district,10)
 f.guide.frame_stop(f,10)
 f.stage.update(0.,f.point,f.heading,false,true)
 return g.sim.valid(g.s) and f.primary(g)=="door:10"

func frame():
 if host.desk!=null:host._process(1./30.)
 else:g.ui.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func touch(p,kind,index=7):
 var e
 if kind=="move":e=InputEventScreenDrag.new()
 else:
  e=InputEventScreenTouch.new()
  e.pressed=kind=="down"
  e.canceled=kind=="cancel"
 e.index=index
 e.position=p
 g._input(e)

func click(p):
 touch(p,"down")
 touch(p,"up")

func drag(a,b):
 touch(a,"down")
 touch(a.lerp(b,.5),"move")
 touch(b,"move")
 touch(b,"up")

func target(key):
 for row in g.hitboxes:
  if row[1]==key:return row[0]
 return Rect2()

func hit(key):
 await frame()
 var box=target(key)
 var p=box.get_center()
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).encloses(box) and g.get_hit(p)==key,"reachable "+key+" / "+g.page):return false
 click(p)
 return true

func pose():
 return [f.point,f.heading,f.lens_state.duplicate(),g.room,g.pos,g.orbit,g.yaw,g.target,g.cam.transform,
  g.venues.visit.zoom,g.venues.visit.tilt,g.site_expanded,g.site_page,g.get_viewport().disable_3d]

func usage(label):
 var result=[get_node_count(),g.find_children("*","SubViewport",true,false).size()]
 print("FLORIST_NODES ",label," nodes=",result[0]," views=",result[1])
 return result

func shop():
 if not await hit(f.CMD+"door:10"):return false
 if not check(g.room==10 and g.visit_free() and g.page=="site","enter original florist"):return false
 if not await hit("site_more"):return false
 await frame()
 for i in g.site_pages(g.choices_for(10)):
  if target(host.ENTRY).has_area():break
  if not await hit("page_site:1"):return false
  await frame()
 return check(g.site_expanded and target(host.ENTRY).has_area(),"workbench on More page "+str(g.site_page+1))

func enter(quality):
 f.quality=quality
 previous=pose()
 baseline=usage("shop")
 if not await hit(host.ENTRY):return false
 if not check(host.desk!=null and g.page==host.PAGE and not g.roam_controls(),"workbench owns input"):return false
 m=host.desk.game
 await frame()
 var counts=usage("q"+str(quality))
 if not check(counts[1]==baseline[1]+1 and m.stage.viewport.own_world_3d,"one dedicated view"):return false
 return check(m.phase=="home" and not m.paused and not g.is_processing() and g.get_viewport().disable_3d,"home ready / shop paused")

func tap(key):
 await frame()
 if not check(host.desk!=null and m.hot.has(key),"missing "+key+" in "+m.phase+" "+str(m.hot.keys())):return false
 var box=m.hot[key]
 if not check(box.has_area() and Rect2(Vector2.ZERO,g.view).encloses(box),"visible "+key+" "+str(box)):return false
 click(box.get_center())
 return true

func taps(keys):
 for key in keys:
  if not await tap(key):return false
 return true

func leave():
 var old=weakref(m.stage.viewport)
 if not await tap("exit"):return false
 await frame()
 await frame()
 if not check(host.desk==null and g.page=="site" and pose()==previous,"restore position, lens and menu"):return false
 check(g.tap_id<0 and g.joystick_id<0 and g.held.is_empty(),"no player gesture leaked")
 check(old.get_ref()==null and usage("returned")==baseline,"release stage and all nodes")
 return check(target(host.ENTRY).has_area(),"Menu entry still reachable")

func length_point(length):
 return g.view*Vector2(.5,.39+(length-20.)/80.*.44)

func trim_to(length):
 await frame()
 drag(length_point(m.preview),length_point(length))
 return check(absf(m.preview-length)<=1,"drag scissors to "+str(length)+" got "+str(m.preview))

func photo(_name):
 pass

func arrange(second=false):
 if not await tap("order0"):return false
 if m.phase=="confirm" and not await tap("confirm"):return false
 if not await taps(["budget","avoid"]):return false
 if not check(m.phase=="brief" and m.w.asked==3,"ask about budget and forbidden color in English"):return false
 await photo("request")
 if not await tap("begin"):return false
 if second and not await tap("vase"):return false
 var ids=[7,0,2,5] if second else [1,2,5,6]
 for i in ids.size():
  if not await tap("flower"+str(ids[i])):return false
  if not check(m.phase=="trim" and m.loose.id==ids[i],"pick flower "+str(ids[i])):return false
  if i==0:
   if not await trim_to(92 if second else 84):return false
   if not second:await photo("scissors")
  if not await tap("cut"):return false
  if not check(m.phase=="place","freshly cut stem"):return false
  if second and i==1:
   # Nudge this flower a little towards the center, changing the arrangement.
   await frame()
   var offset=Vector2(m.loose.x,m.loose.z)
   drag(g.view*.5,g.view*.5-offset*g.view.y*.024)
   check(offset.distance_to(Vector2(m.loose.x,m.loose.z))>.02,"manual placement")
  if not await tap("insert"):return false
  if not check(m.phase=="bench" and m.w.stems.size()==i+1,"insert in mouth "+str(i)):return false
  if i==1:
   var angle=m.angle
   if not await tap("right"):return false
   check(angle!=m.angle,"turn arrangement")
 var result=Book.judge(m.w)
 if not check(result.ok and Book.cost(m.w)<=22,"valid arrangement "+str(result)):return false
 print("FLORIST_ORDER #0 variant=",int(second)+1," ids=",ids," cost=",Book.cost(m.w)," score=",result.score)
 if not second:await photo("arrange")
 return true

func pack():
 if not await taps(["pack","fold1","fold2","tie"]):return false
 return check(m.phase=="wrap" and m.w.wrap==3,"both folds and bow")

func deliver(count):
 if not await tap("deliver"):return false
 if not check(m.phase=="done" and m.data.album.size()==count and m.data.draft.is_empty(),"single delivery "+str(count)):return false
 return check(JSON.parse_string(host.saved).album.size()==count,"saved copy matches delivery")

func automatic():
 if not await enter(0 if "--low" in args else 1):return false
 if not await arrange() or not await pack() or not await deliver(1):return false
 if not await leave() or not await enter(f.quality):return false
 if not await arrange(true) or not await pack() or not await deliver(2):return false
 if not await taps(["home","album","next"]):return false
 if not check(m.phase=="album" and m.w.vase==0 and m.w.stems[0].id==1,"reconstruct first bouquet"):return false
 return await leave()

func shutdown():
 if is_instance_valid(host) and host.desk!=null:host.leave(g)
 if g!=null:
  if f!=null and f.active:f.close(g)
  g.queue_free()
 for i in 3:await process_frame
 check(not logger.found,"no script, shader, load or runtime errors")
 OS.remove_logger(logger)
 print("Florist ","test" if suite else "play"," checks=",checks," shots=",shots," failures=",failures)
 quit(mini(1,failures))

func run():
 if "--smoke" not in args or "--coast" not in args:
  printerr("Use -- --smoke --coast for an isolated life")
  quit(2)
  return
 OS.add_logger(logger)
 if not check(boot(),"isolated solo life") or not await shop():
  await shutdown()
  return
 if not suite and "--auto" not in args:
  # Launch in the studio, then restore a live, interactive shop on exit.
  g.set_process(true)
  g.set_process_input(true)
  if "--low" in args:f.quality=0
  if not await hit(host.ENTRY) or host.desk==null:
   check(false,"manual trial entry")
   await shutdown()
   return
  print("Florist ready. Leave to return to More > Flower studio. Temporary life only.")
  return
 var before=g.s.duplicate(true)
 check(await automatic(),"full input tour")
 check(g.s==before and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"old life, study, shop and family progress unchanged")
 await shutdown()

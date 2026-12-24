extends SceneTree
var g
var feature
var book
var visual=false
var checks=0
var taps=0
var errors=0
var events=[]
const P="screen/story/"
const H="screen/stories/"
const T="screen/story_table/"
const K="screen/keepsakes/"
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if ok:return
 if errors<12:printerr("FAIL ",label," ",g.page," room=",g.room," mode=",feature.mode)
 errors+=1
 if errors>=12:quit(1)
func tap(op):
 if not visual:
  g.activate(op)
  return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for hit in g.hitboxes:
  if hit[1]!=op:continue
  var point=hit[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(hit[0]) and g.get_hit(point)==op,"hit "+op)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=point
   e.pressed=down
   g._input(e)
  taps+=1
  return
 check(false,"missing "+op)
func snap(key):
 if not visual:return
 for i in 4:
  feature.tick(g,.04)
  feature.table.tick(g,.04)
  g.ui.queue_redraw()
  await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png("res://output/v05_"+key+".png")==OK,"snapshot")
func walk(place):
 var num=g.Life.KEY.find(place)
 for i in 1400:
  if g.room==num:break
  g._process(.066)
 check(g.room==num,"arrived at "+place)
 await process_frame
func reload_slot():
 var path="user://stories-test-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix):
   quit(2)
   return
 var previous=g.s.extensions.stories
 g.sim.path=path
 g.sim.local=true
 g.sim.save()
 g.sim.local=false
 var loaded=g.Life.new(true,path)
 loaded.local=false
 check(loaded.valid(loaded.s) and not loaded.fallback,"safe reload")
 check(loaded.s.extensions.get("stories")==JSON.parse_string(JSON.stringify(previous)),"all choices and memories restored")
 g.sim=loaded
 g.s=loaded.s
 DirAccess.open("user://").remove(path)
func answer(wrong):
 if feature.hidden:await tap(P+"show")
 var order=range(feature.tiles.size())
 check(feature.tiles!=order,"shuffled")
 if wrong:
  await tap(P+"tile:0")
  await tap(P+"undo")
  check(feature.chosen.is_empty(),"undo")
  for i in order:await tap(P+"tile:"+str((i+1)%order.size()))
  await tap(P+"submit")
  check(feature.mode=="speak" and feature.mistake and feature.chosen.is_empty(),"mistake retry")
  await tap(P+"hint")
  check(feature.hint and not feature.clean,"hint")
 for i in order:await tap(P+"tile:"+str(i))
 await tap(P+"submit")
 g.activate(P+"submit")
 check(feature.mode=="result","answer accepted")
func story(key,first_run,brand_new):
 var ids=book.routes[key]
 var s=book.stories[ids[0]]
 var r=s.routes[ids[1]]
 var xp=g.s.xp
 var count=book.count(g)
 if feature.id!=ids[0]:await tap(H+"select:"+ids[0])
 await tap(H+"go")
 await walk(s.start)
 check(feature.mode=="choice" and g.page==feature.PAGE,"opening")
 if first_run:
  await snap("story")
  await tap(P+"audio")
  await tap(P+"cn")
  await tap(P+"hear:"+ids[1])
 await tap(P+"choose:"+ids[1])
 check(feature.mode=="travel" and book.target(g,ids[0])==r.find,"chose branch")
 if first_run:
  await snap("travel")
  await tap(P+"hub")
  reload_slot()
  await tap(H+"go")
 else:await tap(P+"go")
 await walk(r.find)
 check(feature.mode=="table" and feature.table.correct==r.items[0],"right clue")
 if first_run:
  await tap("back")
  check(feature.table.viewport==null and g.page==feature.HUB,"released table")
  await tap(H+"go")
  await snap("counter")
 var right=feature.table.options.find(r.items[0])
 await tap(T+"pick"+str((right+1)%3))
 g.activate(T+"done")
 check(feature.mode=="table" and not book.pending(g,ids[0]).found,"no wrong pickup")
 await tap(T+"pick"+str(right))
 await tap(T+"done")
 check(book.target(g,ids[0])==r.end and feature.table.viewport==null,"picked up and closed")
 if first_run:
  await tap("back")
  reload_slot()
  await tap(H+"go")
 else:await tap(P+"go")
 await walk(r.end)
 check(feature.mode=="speak" and g.page==feature.PAGE,"actual destination")
 if first_run:
  await snap("reply")
  await tap(P+"audio")
  check(feature.mute_text,"English audio only")
  await tap(P+"cn")
  check(feature.cn and not feature.mute_text,"one tap restores translation")
  await tap(P+"audio")
 await answer(first_run)
 check(book.count(g)==count+int(brand_new) and feature.fresh==brand_new,"collection")
 check(g.s.xp==xp+20*int(brand_new) and g.s.cash==500,"reward once")
 check(book.greeting(g,r.end)==r.after and r.diary in g.s.today,"greeting and diary")
 if first_run:
  check(not feature.cn and not feature.mute_text,"audio to result")
  await tap(P+"cn")
  await snap("ending")
  await tap(P+"shelf")
  await snap("shelf")
  reload_slot()
  var time=g.s.time
  await tap(K+"item")
  await tap(K+"listen")
  await tap(K+"review")
  check(feature.hidden and feature.shelf.viewport==null,"recall hides the answer")
  await snap("recall")
  await answer(false)
  check(g.s.time==time and g.s.xp==xp+20 and book.saved(g,key).clean and book.saved(g,key).reviews==1,"independent practice")
  await tap("back")
  await tap("back")
 else:await tap("back")
 check(g.page==feature.HUB,"ready to continue")

func observe(_g,place,event,details):
 if event.begins_with("story_"):events.append([event,place,details])
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # This route exercises the full HUD shortcuts.
 g.s.compact=false
 g.set_process_input(false)
 g.set_process(false)
 g.s.pace=false
 feature=g.venues.apps.stories.run.get_object()
 book=feature.book
 g.venues.occurred.connect(observe)
 g._process(.016)
 await snap("town")
 await tap("phone")
 await snap("phone")
 await tap("app/stories")
 await tap(H+"browse:1")
 await tap(H+"browse:-1")
 await tap("back")
 check(g.page=="phone","phone return")
 await tap("back")
 await tap("quick:stories")
 await snap("hub")
 await tap(H+"shelf")
 await snap("empty")
 await tap(K+"chapter")
 check(g.page==feature.HUB,"from locked collectible")
 var total=book.routes.size()
 var keys=book.routes.keys()
 var limit=2 if visual and "--all" not in OS.get_cmdline_user_args() else total
 for i in limit:
  if visual and i>0 and book.stories.keys().find(book.routes[keys[i]][0])/3!=book.stories.keys().find(feature.id)/3:
   await tap(H+"browse:1")
  if visual:print("Route ",i+1," / ",limit,"  ",keys[i])
  await story(keys[i],i==0,true)
  if errors>0:break
 check(book.count(g)==limit and events.size()==3*limit+1,"every ending + review events")
 if errors==0:
  await tap(H+"shelf")
  reload_slot()
  await snap("collection")
  await tap("back")
  if limit==total and visual:await tap(H+"browse:1")
  await story(keys[0],false,false)
  await tap("back")
  check(g.page=="site" and g.greeting()==book.stories.newfriend.routes.share.after,"recurring greeting")
  check(feature.stage.viewport==null and feature.table.viewport==null and feature.shelf.viewport==null,"released all views")
  check(root.get_camera_3d()==g.cam,"restored camera")
  var bad=g.s.duplicate(true)
  bad.extensions.stories.pending={"newfriend":null}
  check(not g.sim.valid(bad),"malformed save rejected")
  g.enter(1)
  g.activate("ext/home/keepsakes")
  await tap("back")
  check(g.page=="site" and g.room==1,"direct cabinet return")
  if not visual:check_interruptions()
 print("Stories tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func check_interruptions():
 for key in ["newfriend","homecoming"]:
  var s=book.stories[key]
  g.enter(g.Life.KEY.find(s.start))
  g.activate("ext/"+s.start+"/stories")
  g.activate(P+"choose:"+s.routes.keys().front())
  check(feature.mode=="travel","new branch from room")
  g.back()
  g.back()
  g.activate("leave")
 check(book.active(g)=="homecoming","two in flight")
 g.activate("quick:stories")
 g.activate(H+"select:newfriend")
 g.activate(H+"go")
 check(feature.walking>=0 and g.auto_id>=0,"route in progress")
 g.activate("stop")
 g._process(.05)
 reload_slot()
 check(book.active(g)=="newfriend" and feature.walking<0 and book.state(g).pending.size()==2,"interrupt and relaunch")
 g.enter(g.Life.KEY.find("bakery"))
 check(g.page=="site","cancelled navigation does not hijack entry")
 g.activate("ext/bakery/stories")
 check(g.page=="screen/story_table","continue on foot")
 g.back()
 g.back()
 check(g.page=="site","returned from resumed chapter")

extends SceneTree

# -- --smoke --coast for the interactive tour. --auto uses the same UI and
# routes every pointer, key and gesture through the root window.
const Host=preload("res://tools/bay34/wordhunt/preview.gd")
const P="screen/word_park/"
const GATE="screen/coast/word_park"
const TEA="055-016"
const SPELL="004-022"
const OLD="retired-word"
const FIRST="004-021"
var g
var coast
var park
var book
var host=Host.new()
var flags=OS.get_cmdline_user_args()
var checks=0
var failures=0
var slot=""
var headless=DisplayServer.get_name()=="headless"
var visual=false
var baseline
var pose
var errors=Errors.new()

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

func _init():run.call_deferred()

func run():
 var auto="--auto" in flags
 if not await setup(auto):return
 if not auto:
  root.title="Maple Bay  |  Word Park  ·  Mistakes  ·  Word Hunt"
  print("At station 23, enter Word Park, open Mistakes or a lesson and tap Word Hunt. Drag to turn, scroll to zoom and click an object. Esc goes back. Demo progress is temporary.")
  print("English voice requested." if host.voice else "Silent tour. Add --voice to manual play to enable English speech when available.")
  return
 var complete=await tour()
 check(complete==true,"finished one round, returned, reopened and exited")
 await finish("Word Hunt play")

func setup(auto):
 if "--coast" not in flags or "--smoke" not in flags or (headless and (not auto or visual)):
  printerr("Use -- --smoke --coast. Headless play requires --auto and no --visual.")
  quit(2)
  return false
 OS.add_logger(errors)
 seed(3430)
 g=load("res://main.tscn").instantiate()
 # Manual play stays in RAM. The automated tour uses a unique throwaway slot
 # so assertions can independently load a fresh Life after each transaction.
 if auto:
  slot="user://qa-wordhunt-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
  for ext in ["",".bak",".writing"]:
   if FileAccess.file_exists(slot+ext):
    quit(2)
    return false
  g.sim=g.Life.new(true,slot,true)
 else:g.sim=g.Life.new(false)
 check(g.sim.choose_start("solo"),"fresh solo life")
 g.sim.s.pace=false
 root.add_child(g)
 coast=g.venues.coast
 park=g.venues.word_park
 book=park.book
 check(g.testing and g.slots==null and g.language.path=="" and g.sim.is_solo(),"no player slots or language preferences")
 check(book.load_catalog(),"original word catalog")
 var known={OLD:true}
 for word in book.levels[book.owner[TEA]].words:
  if word[0]!=TEA:known[word[0]]=true
 g.s.extensions.word_park={"known":known,"missed":{TEA:true,SPELL:true,OLD:true},"last":FIRST}
 g.sim.save()
 check(g.sim.saved and g.sim.valid(g.s),"existing progress including an unrecognized legacy ID")
 if "--zh" in flags:g.toggle_language()
 host.attach(g,auto)
 # Start at the gate, using the published station and its normal action.
 coast.point=coast.guide.goal(coast.stage.district,coast.guide.WORD_PARK)
 coast.guide.frame_stop(coast,coast.guide.WORD_PARK)
 coast.stage.update(0.,coast.point,coast.heading,false,true)
 await frames(3)
 check(coast.guide.WORD_PARK==23 and coast.primary(g)=="word_park" and g.page==coast.PAGE,"real station 23 action")
 return true

func finish(label):
 host.detach()
 g.sim.local=false
 coast.close(g)
 g.queue_free()
 await frames(3)
 if slot!="":
  for ext in ["",".bak",".writing"]:
   if FileAccess.file_exists(slot+ext):check(DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+ext))==OK,"remove own test slot")
 check(not errors.found,"no script, shader or resource errors")
 OS.remove_logger(errors)
 print(label,": ",checks," checks, failures=",failures)
 quit(mini(1,failures))

func check(ok,label):
 checks+=1
 if ok:return true
 failures+=1
 printerr("FAIL ",label," / ",host.hunt.phase if is_instance_valid(host) and host.hunt else "Word Park")
 return false

func frames(n=2):
 for i in n:
  await process_frame
  if headless:RenderingServer.force_draw(false)

func touch(p,down,index=3,cancel=false):
 var event=InputEventScreenTouch.new()
 event.index=index
 event.position=p
 event.pressed=down
 event.canceled=cancel
 root.push_input(event,true)

func tap(p):
 touch(p,true)
 touch(p,false)

func drag(p,index=3):
 var event=InputEventScreenDrag.new()
 event.index=index
 event.position=p
 root.push_input(event,true)

func key(code):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 root.push_input(event,true)
 event.pressed=false
 root.push_input(event,true)

func route(cmd):
 for pair in g.hitboxes:
  if pair[1]!=cmd:continue
  var p=pair[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(pair[0]) and g.get_hit(p)==cmd,"usable "+cmd)
  tap(p)
  await frames()
  return true
 return check(false,"missing game action "+cmd+" on "+g.page+" / "+park.mode)

func press(id):
 var hunt=host.hunt
 if hunt==null or not hunt.hot.has(id):return check(false,"missing hunt button "+id)
 var box=hunt.hot[id]
 check(box.has_area() and Rect2(Vector2.ZERO,g.view).grow(.5).encloses(box),"on screen "+id)
 tap(box.get_center())
 await frames()
 return true

func load_stats():
 return [g.find_children("*","Node",true,false).size(),g.find_children("*","SubViewport",true,false).size()]

func position():
 return [coast.point,coast.heading,coast.stage.orbit,coast.stage.elevation,coast.stage.zoom,g.pos,g.room]

func object_point(slot_index):
 var h=host.hunt
 return h.field.position+h.scene.point(slot_index)*h.field.size/Vector2(h.scene.viewport.size)

func valid_pick(i):
 var h=host.hunt
 var p=h.scene.point(i)
 return Rect2(Vector2.ZERO,Vector2(h.scene.viewport.size)).has_point(p) and h.scene.pick(p)==i

func orbit(dx):
 var p=host.hunt.field.get_center()
 touch(p,true)
 drag(p+Vector2(dx,0))
 touch(p+Vector2(dx,0),false)
 await frames()

func enter():
 if not await route(Host.OPEN):return false
 if not check(host.hunt!=null and host.hunt.phase=="menu","hunt menu"):return false
 return check(g.testing and not host.voice and not g.is_processing() and not g.is_processing_input() and coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"world suspended")

func restored():
 await frames(2)
 check(position()==pose and g.is_processing_input() and g.is_processing() and g.tap_id<0,"camera, walking and input restored")
 check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street rendering restored")
 check(load_stats()==baseline,"scene and viewport count restored "+str(load_stats())+" expected "+str(baseline))
 return check(host.hunt==null and g.page==park.PAGE and park.mode=="preview","back to card preview")

func begin_review():
 if not await route(GATE):return false
 if not check(g.page==park.PAGE and park.mode=="home","original Word Park entrance"):return false
 if not await route(P+"review"):return false
 check(park.review and park.cards==[book.words[TEA],book.words[SPELL]],"mixed mistake list, old unknown ID filtered")
 pose=position()
 baseline=load_stats()
 print("Word Hunt baseline [nodes, views] ",baseline)
 if park.pictures.is_empty():await snap("entry")
 return await enter()

func snap(_name):
 pass

func injected_failure(_point):
 pass

func tour():
 if not await begin_review():return false
 var h=host.hunt
 var before=g.s.duplicate(true)
 check(h.review and book.missed_count==2,"review context")
 if not await press("cafe") or not await press("scored"):return false
 if not check(h.phase=="find" and h.room=="cafe" and not h.practice and h.word[0]==TEA,"first real mistake"):return false
 check(load_stats()[1]==baseline[1]+1,"single extra viewport")
 print("Word Hunt active [nodes, views] ",load_stats())
 var first=h.target
 var angle=h.scene.yaw
 if not await press("listen"):return false
 check(h.last_spoken.to_lower().contains("teapot"),"listen sends target to speech path")
 await orbit(35.)
 check(not is_equal_approx(h.scene.yaw,angle) and h.phase=="find" and g.s==before,"turning does not guess")
 await snap("cafe")
 var wrong=(first+1)%15
 for i in 15:
  if i!=first and valid_pick(i):
   wrong=i
   break
 var p=object_point(wrong)
 tap(p)
 tap(p)
 await frames()
 if not check(h.phase=="miss" and h.history.size()==1 and h.errors==1 and g.s==before,"one deliberate miss, no double answer"):return false
 await snap("miss")
 if not await press("card"):return false
 if not check(h.phase=="card" and h.word[0]==TEA,"explanation for original word"):return false
 var picture=park.visual(park.regions[TEA])
 check((picture==null and h.image==null) or (picture!=null and h.image!=null),"same picture availability as Word Park")
 if not await press("sample"):return false
 check(h.last_spoken.contains("teapot") and h.last_spoken.length()>10,"example sentence for target")
 if picture==null:
  check(h.portrait is Texture2D and h.portrait.get_width()>0 and h.portrait.get_height()>0,"3D close-up when scan is absent")
  await snap("card")
 else:check(h.portrait==null,"original picture takes priority")
 key(KEY_RIGHT)
 await frames()
 check(h.card_index==1 and h.card_words[1]==h.picked,"compare the selected object")
 key(KEY_LEFT)
 await frames()
 check(h.card_index==0 and h.card_words[0]==h.word,"return to the requested object")
 if not await press("back"):return false
 check(h.portrait==null and load_stats()[1]==baseline[1]+1,"close-up released after paging")
 if not await press("next"):return false
 await orbit(-35.)
 var expected=0
 var retry=-1
 for n in 8:
  if h.phase=="result":break
  if not check(h.phase=="find" and valid_pick(h.target),"answerable target "+str(n)):return false
  var id=h.word[0]
  if n==0:check(id!=TEA,"interleaved question before retry")
  if id==TEA:
   retry=h.target
   check(n>0 and h.target!=first,"return in another position")
  p=object_point(h.target)
  if n==0:await injected_failure(p)
  var level=book.levels[book.owner[id]]
  var reward=0
  if not book.progress.known.has(id):
   reward=book.WORD_REWARD
   if level.done==level.words.size()-1:reward+=book.BONUS
  expected+=reward
  tap(p)
  tap(p)
  await frames()
  if not check(h.phase=="hit" and h.history.size()==n+2,"one response per item "+id):return false
  check(h.earned==expected and before.cash+expected==g.s.cash and before.pay+expected==g.s.pay,"exact original payout "+id)
  check(book.progress.known.has(id) and not book.progress.missed.has(id),"learned and cleared "+id)
  if not await press("next"):return false
 if not check(retry>=0 and h.phase=="result" and h.earned>=book.BONUS+1 and h.errors==1,"completed retry and first clear bonus"):return false
 print("Word Hunt review attempts=",h.history.size()," errors=",h.errors," earned=",h.earned," retry slot=",first," -> ",retry)
 check(h.scene.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"recap freezes the room")
 await snap("results")
 var corrected=0
 for i in h.history.size():
  if h.history[i].word[0]==TEA:corrected=i
 if not await press("recap:"+str(corrected)):return false
 check(h.phase=="card" and h.card_words[h.card_index][0]==TEA,"revisit a mistaken item from results")
 if not await press("back"):return false
 check(h.phase=="result" and h.scene.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"results stay frozen after reviewing a word")
 if not await press("exit") or not await restored():return false
 check(park.review and park.cards==[book.words[SPELL]] and book.missed_count==1,"unmatched abstract card stays in list")
 check(book.progress.missed.has(OLD) and book.progress.known.has(OLD) and book.progress.last==FIRST,"unrelated IDs and old bookmark untouched")
 var disk=g.Life.new(true,slot)
 check(disk.source=="primary" and disk.s.extensions.word_park==book.progress and disk.s.cash==g.s.cash and disk.s.pay==g.s.pay,"cold reload matches current study record")
 if not await enter() or not await press("exit") or not await restored():return false
 print("Word Hunt released [nodes, views] ",load_stats())
 return check(g.s.cash==before.cash+expected and position()==pose,"reopened and left without extra reward")

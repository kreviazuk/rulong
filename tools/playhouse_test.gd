extends SceneTree
const C="screen/playhouse/"
const R="screen/ruby/"
var t
var g
var f
var b
var errors=0
var checks=0
var taps=0
var visual=false
var events=[]
var slot=""
var count=1
func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page," / ",f.mode," ",f.id)
 errors+=1
 if errors>=6:quit(1)
func record(_game,place,name,data):
 if name.begins_with("play_"):events.append([name,place,data.duplicate(true)])
func draw_frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func tap(cmd):
 if not visual:
  g.activate(cmd)
  return
 await draw_frame()
 g.time+=.32
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  for press in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=press
   g._input(e)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 4:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/v010_stage_"+key+".png")==OK,"capture "+key)
func walk(dest):
 for n in 1800:
  if g.room==dest:break
  g._process(.066)
 check(g.room==dest,"reach "+str(dest))
 await process_frame

func reload_data():
 var before=JSON.parse_string(JSON.stringify(g.s.extensions))
 g.sim.local=false
 var after=g.Life.new(true,slot)
 check(not after.fallback and after.valid(after.s),"valid save")
 check(after.s.extensions.get("playhouse")==before.playhouse,"automatic family save")
 g.sim=after
 g.s=after.s

func point(cmd):
 for box in g.hitboxes:
  if box[1]==cmd:return box[0].get_center()
 check(false,"missing target "+cmd)
 return Vector2.ZERO
func drag(item,n):
 if not visual:
  g.activate(C+"take:"+item)
  g.activate(C+"put:"+str(n))
  return
 await draw_frame()
 g.time+=.42
 var start=point(C+"take:"+item)
 var end=point(C+"put:"+str(n))
 for press in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=7
  e.position=start if press else end
  e.pressed=press
  g._input(e)
  if press:
   var move=InputEventScreenDrag.new()
   move.index=7
   move.position=end
   g._input(move)
   await draw_frame()
   check(f.dragging and f.selected==item,"drag item")
 check(not f.dragging and f.pointer==-1 and f.spot==n,"drop location")
 taps+=1
func enter():
 await tap("phone")
 await snap("phone")
 await tap("playhouse")
 check(f.mode=="lobby" and f.id=="meadow" and not g.s.extensions.has("playhouse"),"free lobby")
 await snap("lobby")
 await tap(C+"select:stars")
 g.activate(C+"go")
 check(f.mode=="lobby" and not b.unlock(g.sim,"stars"),"locked")
 await tap(C+"daily")
 check(g.page==t.ruby.PAGE,"find a daily routine")
 await snap("hub")
 await tap(R+"playhouse")
 await tap("back")
 check(g.page==t.ruby.PAGE and t.ruby.stage.viewport!=null,"return to daily")
 await tap(R+"album")
 await tap(R+"playhouse")
 check(t.ruby.ui.shelf==null,"release album")
 await tap("back")
 check(t.ruby.mode=="album" and t.ruby.ui.shelf!=null,"return to album")
 await tap("back")
 await tap("back")
 check(g.page=="phone","back to phone")
 await tap("playhouse")
 await tap(C+"go")
 check(g.auto_id==13,"navigate to museum")
 await tap("stop")
 g._process(.05)
 check(f.walking=="" and g.auto_id<0,"interrupt journey")
 await tap("phone")
 await tap("playhouse")
 await tap(C+"go")
 await walk(13)
 check(f.mode=="opening" and f.p.debut,"opening")
 await snap("opening")
func act(show,n,repeat):
 var first=show==0 and n==0 and not repeat
 check(f.mode=="prop" and f.index()==n,"prop "+str(n))
 var q=f.row().cues[n]
 var key=q.item
 var spot=int(q.spot)
 if first:
  await snap("prop")
  await tap(C+"full")
  check(f.stage_only,"full stage")
  await snap("full")
  if not visual:await draw_frame()
  check(g.hitboxes.size()==1 and g.hitboxes[0][1]==C+"full","single restore action")
  await tap(C+"full")
  check(not f.stage_only and f.mode=="prop","restore via tap")
  await tap(C+"full")
  g.back()
  check(not f.stage_only and f.mode=="prop","restore via back")
  for op in ["audio","listen","en","cn"]:await tap(C+op)
  await tap(C+"take:shoes")
  await tap(C+"put:1")
  await tap(C+"submit")
  check(f.p.stars==6 and f.error!="","wrong item")
  await tap(C+"hint")
  await snap("hint")
  await tap(C+"take:"+key)
  await tap(C+"put:2")
  await tap(C+"submit")
  check(f.mode=="prop" and f.error!="","wrong pad")
 if n==0:await drag(key,spot)
 else:
  await tap(C+"take:"+key)
  await tap(C+"put:"+str(spot))
 check(f.selected==key and f.spot==spot,"placed")
 if first:await snap("placed")
 await tap(C+"submit")
 check(f.mode=="say" and f.p.phase=="say" and f.index()==n,"stage confirmation")
 if first:
  await tap("back")
  check(f.stage.viewport==null and f.ui.strip==null,"no stale scene")
  reload_data()
  await tap(C+"go")
  check(f.mode=="say" and f.p.stars==6,"resume saved reply")
  for op in ["tile:1","tile:0","tile:2","submit","hint"]:await tap(C+op)
  check(f.hint and f.picks.is_empty(),"recover after mistake")
  await tap(C+"tile:0")
  await tap(C+"undo")
  await snap("say")
 if f.hidden:
  g.activate(C+"tile:0")
  check(f.picks.is_empty(),"recall before reveal")
  await tap(C+"show")
 for value in 3:await tap(C+"tile:"+str(value))
 await tap(C+"submit")
 g.activate(C+"submit")
 check(f.mode=="ready" and f.index()==n+1,"advance once")
 if first:
  await tap(C+"ask")
  await tap(C+"listen")
  await snap("ready")
 if n==2 and not repeat:await snap(f.id)
 await tap(C+"next")
func perform(show,repeat):
 var key=b.PLAYS[show]
 if show>0 or repeat:
  await tap(C+"select:"+key)
  await tap(C+"go")
 check(f.id==key and f.mode=="opening" and f.encore==repeat,"show "+key)
 var before=[g.s.time,g.s.xp,g.sim.greet(16)]
 await tap(C+"next")
 for n in 3:
  await act(show,n,repeat)
  if errors:return
 check(f.mode=="end","choose ending")
 if f.hidden:await tap(C+"show")
 if show==0 and not repeat:
  await snap("ending")
  await tap(C+"hear:0")
  await tap(C+"hear:1")
 var ending=1 if repeat else 0
 await tap(C+"choose:"+str(ending))
 g.activate(C+"choose:0")
 check(f.mode=="done" and f.receipt.ending==ending,"result")
 check(f.record(g).ending==0 and f.record(g).seen==(3 if repeat else 1),"permanent premiere")
 var delta=[g.s.time-before[0],g.s.xp-before[1],g.sim.greet(16)-before[2]]
 check(delta==([0.0,0,0] if repeat else [20.0,18,3]),"reward only once "+str(delta)+" before "+str(before))
 if show==0 and not repeat:
  await snap("done")
  await tap(C+"mine")
  await tap(C+"watch")
  check(f.dialogue.size()==11 and f.playing,"no early peek")
  await tap(C+"pause")
  await tap(C+"next")
  await tap(C+"prev")
  await tap(C+"pause")
  await tap(C+"full")
  check(f.stage_only and f.playing,"autoplay without buttons")
  for j in 1700:
   if not f.playing:break
   f.tick(g,.05)
  check(f.cursor==10 and not f.playing,"autoplay to end")
  await tap(C+"full")
  check(not f.stage_only and not f.playing,"restore after autoplay")
  await snap("watch")
  await tap(C+"role:1")
  check(f.my_turn() and not f.revealed and not f.playing,"Ruby's turn")
  await tap(C+"pause")
  check(f.cursor==0 and not f.revealed,"restart as Ruby")
  await tap(C+"role:2")
  await tap(C+"full")
  check(f.stage_only and f.playing,"dad waiting for turn")
  for j in 600:
   if not f.playing:break
   f.tick(g,.05)
  check(f.my_turn() and f.cursor==3 and not f.revealed and not f.playing,"wait for dad")
  check(not f.stage_only,"restore for dad")
  await snap("my_turn")
  await tap(C+"listen")
  check(f.revealed and not f.playing,"listen without continuing")
  await tap(C+"pause")
  check(f.cursor==4 and f.playing,"resume after spoken turn")
  await tap(C+"role:0")
  check(f.role==0 and f.playing,"return to watch")
  await tap("back")
  check(f.mode=="done","back to result")
 await tap(C+"next")
 check(f.mode=="lobby" and f.stage.viewport==null,"return to programme")

func aftermath():
 reload_data()
 check(b.stats(g.sim)=={"tickets":count,"stars":count*3,"endings":count*2,"weak":0},"full collection")
 check(not g.s.extensions.has("ruby"),"does not forge daily memories")
 await tap("back")
 check(g.page=="site" and g.room==13,"arrived at museum")
 await snap("museum")
 await tap("playhouse")
 check(f.origin=="site","museum programme")
 await tap("back")
 check(g.sim.sleep_at(3),"new day")
 g.venues.update_clock(g)
 await tap("leave")
 await tap("phone")
 await tap("diary")
 await tap("playhouse")
 check(f.memories.size()==count and f.echo_index>=0,"yesterday in diary")
 await tap(C+"echo")
 check(f.id=="meadow" and f.poster_line(g)==f.row().endings[0].later,"original ending recalled")
 await snap("later")
 await tap(C+"watch")
 check(f.dialogue.size()==12,"next-day line")
 await tap(C+"pause")
 for i in 11:await tap(C+"next")
 check(f.cursor==11 and f.dialogue.back()[0]=="Next day","ending unlocked")
 await tap(C+"switch")
 check(f.ending==1 and f.dialogue.size()==11 and f.playing,"other ending doesn't rewrite memory")
 await tap("back")
 await tap("back")
 check(g.page=="diary" and not f.playing and f.stage.viewport==null and f.ui.strip==null and root.get_camera_3d()==g.cam,"world restored")
 for pair in [["started",count],["cue",3*count],["completed",count],["replayed",count]]:
  check(events.filter(func(e):return e[0]=="play_"+pair[0] and e[1]=="museum").size()==pair[1],"event "+pair[0])
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 visual="--visual" in args
 slot="user://qa-plays-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
 g.venues.occurred.connect(record)
 t=g.venues.people
 f=t.playhouse
 b=f.book
 if "--all" in args:count=7
 await enter()
 for i in count:
  if errors>0:break
  await perform(i,false)
  if errors>0:break
  g.s.recall=i==0
  await perform(i,true)
  g.s.recall=false
  if visual:print("Performed ",i+1," / ",count," twice, frame ",Engine.get_process_frames())
 if errors==0:
  await snap("tickets")
  await aftermath()
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Playhouse tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

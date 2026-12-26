extends RefCounted
const Book=preload("res://scripts/features/playhouse_book.gd")
const PAGE="screen/playhouse"
const C=PAGE+"/"
const VENUE=13
const SPOTS=["Left","Middle","Right"]
var book=Book.new()
var stage=preload("res://scripts/features/playhouse_stage.gd").new()
var ui=preload("res://scripts/features/playhouse_ui.gd").new()
var origin=""
var mode=""
var id=""
var p={}
var items=[]
var order=[]
var language="cn"
var encore=false
var walking=""
var selected=""
var spot=-1
var hint=false
var error=""
var hidden=false
var tiles=[]
var picks=[]
var receipt={}
var memories=[]
var echo_index=-1
var pointer=-1
var dragging=false
var anchor=Vector2.ZERO
var finger=Vector2.ZERO
var guard_until=0.
var guard_at=Vector2.ZERO
var dialogue=[]
var cursor=0
var ending=0
var timer=0.
var playing=false
var return_result=false
var role=0
var revealed=false
var stage_only=false

func register(v):
 v.add_screen("playhouse",draw,back,command)
 v.occurred.connect(observe)
func draw(g):ui.draw(g,self)
func row():return Book.shows[id]
func index():return int(p.i)
func cue():return row().cues[mini(2,index())]
func count():return index()+int(p.phase=="say")
func response(n):
 var q=row().cues[n]
 return [" ".join(q.reply),q.zh]
func cast_name(cast):return "Ruby directs" if cast=="solo" else "Co-direct"
func prop_order():
 var a=items.duplicate()
 a.shuffle()
 if a==items:a.reverse()
 return a
func paint_stage(g):
 var n=dialogue[cursor][2] if mode=="watch" else count()
 var pads={}
 for i in n:pads[items[i]]=int(row().cues[i].spot)
 var holding=""
 if mode=="prop" and selected!="":
  if spot>=0:pads[selected]=spot
  else:holding=selected
 stage.compose(g,id,items,pads,holding,mode=="done" or (mode=="watch" and cursor>=10))
func display(g,next):
 pointer=-1
 dragging=false
 stage_only=false
 mode=next
 guard_until=g.time+.24
 guard_at=g.pressed_at
 if mode=="lobby":
  ui.release()
  stage.release()
 else:paint_stage(g)
 g.display(PAGE)
func record(g):return book.record(g.sim,id)
func open(g):
 origin=g.page
 walking=""
 language="cn" if g.s.cn else "en"
 if origin=="screen/ruby":
  g.venues.people.ruby.stage.release()
  g.venues.people.ruby.ui.release()
 lobby(g,book.next_show(g.sim),true)
func lobby(g,key,echo=false):
 playing=false
 p={}
 id=key
 memories=book.yesterday(g.sim)
 echo_index=memories.size()-1 if echo else -1
 if echo_index>=0:id=memories[echo_index]
 display(g,"lobby")
func poster_line(g):
 if echo_index>=0:return row().endings[int(record(g).ending)].later
 return row().intro
func back(g):
 if stage_only:
  stage_only=false
  g.display(PAGE)
  return
 if mode=="watch":
  stop(g)
  if return_result:
   display(g,"done")
   return
 if mode!="lobby":
  lobby(g,id)
  return
 mode=""
 if origin=="screen/ruby":
  var ruby=g.venues.people.ruby
  if ruby.mode=="album":ruby.album(g)
  else:ruby.hub(g,ruby.index)
 else:g.display(origin)
func tick(g,dt):
 if walking!="" and g.auto_id!=VENUE:walking=""
 if g.page!=PAGE or mode=="lobby":return
 stage.tick(g,dt)
 if mode=="watch" and playing:
  timer-=dt
  if timer<=0. and (g.testing or not DisplayServer.tts_is_speaking() or timer< -4.):
   if cursor+1<dialogue.size():watch_at(g,cursor+1)
   else:playing=false
func observe(g,_place,event,_details):
 if event!="entered" or walking=="":return
 var expected=walking
 walking=""
 if g.room==VENUE and expected==id:
  origin="site"
  start(g)
func save(g):
 if not encore:g.sim.save()
func go(g):
 if not book.unlock(g.sim,id):return
 if record(g).is_empty():
  if g.s.time>1439-Book.MINUTES:
   g.notice("Too late. Sleep and come back tomorrow.")
   return
  if g.room!=VENUE:
   walking=id
   mode=""
   g.navigate(VENUE)
   return
 start(g)
func emit(g,event,details):
 g.venues.emit_event(g,"play_"+event,details,VENUE)
 g.sim.save()
func prepare():
 items=[]
 for q in row().cues:items.append(q.item)
 order=prop_order()
func start(g):
 encore=not record(g).is_empty()
 if not encore and g.room!=VENUE:return
 var fresh=not book.pending(g.sim).has(id)
 p=book.begin(g.sim,id,language)
 if p.is_empty():
  lobby(g,id)
  return
 language=p.language
 prepare()
 ui.rack(g,self)
 if fresh:
  if not encore:emit(g,"started",{"id":id,"cast":p.cast})
  display(g,"opening")
  listen(g)
 else:resume(g)
func resume(g):
 hint=false
 error=""
 selected=""
 spot=-1
 hidden=false
 match p.phase:
  "prop":
   display(g,"prop")
   listen(g)
  "say":
   tiles=range(cue().reply.size())
   tiles.shuffle()
   if tiles==range(cue().reply.size()):tiles.reverse()
   picks=[]
   hidden=g.s.recall or p.cast=="solo"
   display(g,"say")
  "end":
   hidden=g.s.recall
   display(g,"end")
   listen(g)
func select(g,key):
 if key not in items or key in items.slice(0,index()):return
 selected=key
 spot=-1
 error=""
 paint_stage(g)
func drop(g,n):
 if n not in [0,1,2]:return
 if selected=="":
  error="Pick a prop below."
  return
 for i in index():
  if row().cues[i].spot==n:
   error="Spot taken. Try another."
   return
 spot=n
 error=""
 paint_stage(g)
func help(g):
 book.miss(p)
 hint=true
 error=""
 save(g)
 if mode=="prop":listen(g)
 else:
  shorten()
  if picks.size()<tiles.size():g.speak(cue().reply[picks.size()])
func submit(g):
 if selected=="" or spot<0:return
 if not book.place(id,p,selected,spot):
  error="Try another prop." if selected!=cue().item else "Right prop! Listen for the spot."
  save(g)
  listen(g)
  return
 save(g)
 resume(g)
func shorten():
 for i in picks.size():
  if picks[i]!=i:
   picks.resize(i)
   break
func assemble(g,op):
 if op.begins_with("tile:"):
  var n=op.trim_prefix("tile:")
  if n.is_valid_int() and int(n) in tiles and int(n) not in picks:
   picks.append(int(n))
   error=""
   hint=false
 elif op=="undo":
  if not picks.is_empty():picks.pop_back()
  hint=false
  error=""
 elif op=="hint":help(g)
 elif op=="submit" and picks.size()==tiles.size():
  if not book.speak_line(id,p,picks):
   shorten()
   error="Rethink the opening." if picks.is_empty() else "Kept the correct start."
   save(g)
   return
  if not encore:emit(g,"cue",{"id":id,"act":index(),"clean":bool(int(p.stars)&(1<<(index()-1)))})
  display(g,"ready")
  listen(g)
func finish(g,n):
 if not encore and g.room!=VENUE:return
 var result=book.finish(g.sim,id,p,n,encore)
 if result.is_empty():
  g.notice("Too late. Progress saved.")
  return
 receipt=result
 emit(g,"completed" if not encore else "replayed",result.duplicate())
 if language=="audio":language="en"
 display(g,"done")
 listen(g)
func direction(info):
 if info.debut:return ["Daddy, let's put on a play! You and me, together!","Dad, let's put on a play!"]
 return row()[info.cast]
func listen(g):
 var line=[]
 match mode:
  "lobby":line=poster_line(g)
  "opening":line=direction(p)
  "prop","say":line=cue().ask
  "ready":line=response(index()-1)
  "end":line=row().question
  "done":line=row().endings[receipt.ending].reaction
  "watch":
   revealed=true
   line=dialogue[cursor][1]
   timer=clampf(line[0].length()*.078+1.15,2.5,6.5)
 if not line.is_empty():g.speak(line[0])
func stop(g):
 playing=false
 if not g.testing:DisplayServer.tts_stop()
func watch(g,route,from_result=false):
 var rec=record(g)
 if rec.is_empty() or not (int(rec.seen)&(1<<route)):return
 if mode!="watch":role=0
 return_result=from_result
 ending=route
 prepare()
 var r=row()
 var finale=r.endings[route]
 dialogue=[["Ruby",r.intro,0],["Ruby",direction(rec),0]]
 for i in 3:
  dialogue.append(["Ruby",r.cues[i].ask,i])
  dialogue.append(["Dad",response(i),i+1])
 dialogue.append_array([["Ruby",r.question,3],["Dad",finale.line,3],["Ruby",finale.reaction,3]])
 if rec.day<g.s.day and route==rec.ending:dialogue.append(["Next day",finale.later,3])
 cursor=0
 display(g,"watch")
 watch_at(g,0,true)
func my_turn():
 return (role==1 and dialogue[cursor][0] in ["Ruby","Next day"]) or (role==2 and dialogue[cursor][0]=="Dad")
func watch_at(g,n,auto=true):
 if n<0 or n>=dialogue.size():return
 cursor=n
 paint_stage(g)
 revealed=false
 if my_turn():
  if stage_only:
   stage_only=false
   g.display(PAGE)
  stop(g)
 else:
  playing=auto
  listen(g)
func command(g,op):
 if op=="full" and mode!="lobby" and g.s.get("compact",true):
  stage_only=not stage_only
  g.display(PAGE)
  return
 if op=="listen":
  listen(g)
  return
 if op in ["cn","en","audio"] and mode!="lobby":
  language=op
  if mode not in ["watch","done"]:
   p.language=op
   save(g)
  if op=="audio" and not (mode=="watch" and my_turn() and not revealed):listen(g)
  return
 match mode:
  "lobby":
   if op.begins_with("select:"):
    var key=op.trim_prefix("select:")
    if key in Book.PLAYS:
     id=key
     echo_index=-1
   elif op=="go":go(g)
   elif op=="watch" and not record(g).is_empty():watch(g,int(record(g).ending))
   elif op=="echo" and not memories.is_empty():
    echo_index=(echo_index+1)%memories.size()
    id=memories[echo_index]
    listen(g)
   elif op=="daily":
    mode=""
    var ruby=g.venues.people.ruby
    if origin=="screen/ruby":ruby.hub(g)
    else:
     g.display(origin)
     ruby.open(g)
  "opening":
   if op=="next":resume(g)
  "prop":
   if op.begins_with("take:"):select(g,op.trim_prefix("take:"))
   elif op in ["put:0","put:1","put:2"]:drop(g,int(op.right(1)))
   elif op=="hint":help(g)
   elif op=="submit":submit(g)
  "say","end":
   if hidden:
    if op=="show":
     hidden=false
     display(g,mode)
   elif mode=="say":assemble(g,op)
   elif op in ["hear:0","hear:1"]:g.speak(row().endings[int(op.right(1))].line[0])
   elif op in ["choose:0","choose:1"]:finish(g,int(op.right(1)))
  "ready":
   if op=="ask":g.speak(row().cues[index()-1].ask[0])
   elif op=="next":resume(g)
  "done":
   if op=="mine":g.speak(row().endings[receipt.ending].line[0])
   elif op=="watch":watch(g,receipt.ending,true)
   elif op=="next":lobby(g,book.next_show(g.sim))
  "watch":
   match op:
    "role:0","role:1","role:2":
     role=int(op.right(1))
     watch_at(g,cursor)
    "pause":
     if playing:stop(g)
     elif my_turn():watch_at(g,(cursor+1)%dialogue.size())
     else:
      watch_at(g,0 if cursor==dialogue.size()-1 else cursor)
    "prev","next":
     watch_at(g,cursor+(-1 if op=="prev" else 1),false)
    "switch":watch(g,1-ending,return_result)

func capture_input(g,e):
 if g.page!=PAGE:return false
 var mouse=e is InputEventMouseButton or e is InputEventMouseMotion
 if mouse and e.device==-1:return false
 if not mouse and not (e is InputEventScreenTouch or e is InputEventScreenDrag):return false
 var n=99 if mouse else e.index
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if pointer!=n:return false
  finger=e.position
  if finger.distance_to(anchor)>9:dragging=true
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if e.pressed and g.time<guard_until and e.position.distance_to(guard_at)<40:return true
 if mode!="prop":return false
 if pointer!=-1 and n!=pointer:return true
 var target=g.get_hit(e.position)
 if e.pressed:
  if not target.begins_with(C+"take:"):return false
  pointer=n
  g.focus=-1
  anchor=e.position
  finger=anchor
  dragging=false
  select(g,target.trim_prefix(C+"take:"))
  return true
 if pointer!=n:return false
 if not e.canceled and target.begins_with(C+"put:"):drop(g,int(target.right(1)))
 pointer=-1
 dragging=false
 return true

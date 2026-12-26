extends RefCounted
const Book=preload("res://scripts/features/ruby_book.gd")
const PAGE="screen/ruby"
var book=Book.new()
var room=preload("res://scripts/features/ruby_room.gd").new()
var stage=preload("res://scripts/features/story_stage.gd").new()
var ui=preload("res://scripts/features/ruby_ui.gd").new()
var origin=""
var mode=""
var index=0
var id=""
var branch=""
var pending_trip=-1
var trip_id=""
var practice=false
var trial={}
var language="cn"
var speech=[]
var receipt={}
var chosen=[]
var pieces=[]
var hidden=false
var wrong=false
var hint=false
var revision=0
var guard_until=0.
var guard_at=Vector2.ZERO
var memories=[]
var echo_index=-1
var visited=-1
var selection=""
var filter=false
var hud_stamp=""
var hud_pair=[]

func register(v):
 v.install(room)
 room.assisted.connect(assisted)
 v.add_screen("ruby",draw,back,command)
 v.occurred.connect(observe)
func row():return Book.stories[id]
func where(g):return g.venues.key_at(g.room)
func target(g):return book.place(g.sim,row().room)
func record(g):return book.records(g.sim).get(id,{})
func progress(g):return trial if practice else book.pending(g.sim,row().room)
func draw(g):ui.draw(g,self)
func world_draw(g):
 if not g.sim.has_child() or g.s.get("compact",true):return
 if g.auto_id>=0:return
 var stamp="%d.%d.%d.%d"%[g.s.day,book.period(g.sim),visited,revision]
 if stamp!=hud_stamp:
  hud_stamp=stamp
  var last=book.memories(g.sim)
  var n=book.preferred(g.sim)
  var item=Book.stories[book.current(g.sim,n)]
  if visited!=g.s.day and not last.is_empty():hud_pair=book.yesterday(g.sim,last.back())
  elif book.available(g.sim,n):hud_pair=item.ask
  elif book.finished(g.sim,n):hud_pair=["Thanks for today, Daddy!","Dad, I had so much fun today!"]
  else:hud_pair=["See you at %s!"%("noon" if n==1 else "six"),"Meet again   %02d:00"%Book.HOURS[n]]
 ui.bubble_hud(g,hud_pair)
func tick(g,dt):
 if pending_trip>=0 and g.auto_id!=pending_trip:pending_trip=-1
 if g.page==PAGE:stage.tick(g,dt)
func observe(g,place,event,_data):
 if event!="entered" or pending_trip<0:return
 var dest=pending_trip
 pending_trip=-1
 if g.Life.KEY[dest]!=place or id!=trip_id or id!=book.current(g.sim,index):return
 origin="site"
 start(g)
func guard(g):
 guard_until=g.time+.28
 guard_at=g.pressed_at
func capture_input(g,e):
 if g.time>=guard_until or g.page not in [PAGE,room.PAGE]:return false
 if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
  return e.pressed and e.position.distance_to(guard_at)<38
 return false
func show(g,next,item=false):
 mode=next
 guard(g)
 if next!="album":ui.release()
 if next in ["hub","wait","say","ready","choose","done","memory"]:
  var key=row().item if item else ""
  if key!="" and not stage.props.has(key):stage.props[key]=room.prop(key)
  stage.compose(g,target(g),16,key,next=="done")
 else:stage.release()
 g.display(PAGE)
func open(g):
 origin=g.page
 pending_trip=-1
 language="cn" if g.s.cn else "en"
 filter=false
 var first=visited!=g.s.day
 visited=g.s.day
 hub(g,book.preferred(g.sim),first)
func hub(g,n=-1,echo=false):
 practice=false
 index=book.preferred(g.sim) if n<0 else n
 id=book.current(g.sim,index)
 if not progress(g).is_empty():language=progress(g).language
 memories=book.memories(g.sim)
 echo_index=memories.size()-1 if echo else -1
 if echo_index>=0:speech=book.yesterday(g.sim,memories[echo_index])
 elif book.finished(g.sim,index):speech=row()[record(g).branch].reaction
 elif book.available(g.sim,index):speech=row().ask
 else:speech=["Let's meet at %s!"%("noon" if index==1 else "six"),"Come find me at %02d:00!"%Book.HOURS[index]]
 show(g,"hub",book.finished(g.sim,index))
func back(g):
 match mode:
  "hub":
   mode=""
   stage.release()
   g.display(origin)
  "album":hub(g)
  "memory":album(g)
  "say","ready","choose","done":
   if practice:memory(g,id)
   else:hub(g,index)
  _:hub(g,index)
func emit(g,event,data):
 revision+=1
 g.venues.emit_event(g,event,data,g.Life.KEY.find(target(g)))
 g.sim.save()
func go(g):
 if book.finished(g.sim,index):
  memory(g,id)
 elif not book.available(g.sim,index):
  show(g,"wait")
 elif g.s.time>1439-Book.MINUTES:
  g.notice("No time left today. Get some rest.")
 elif where(g)!=target(g):
  pending_trip=g.Life.KEY.find(target(g))
  trip_id=id
  stage.release()
  g.navigate(pending_trip)
 else:start(g)
func start(g):
 if not practice:
  var fresh=progress(g).is_empty()
  if not book.start(g.sim,id,where(g)):
   hub(g)
   return
  if fresh:
   progress(g).language=language
   emit(g,"ruby_started",{"id":id})
  language=progress(g).language
 match progress(g).phase:
  "find":
   stage.release()
   mode="find"
   revision+=1
   guard(g)
   room.start(g,row(),found.bind(revision),language)
  "say":say(g)
  "choose":choose(g)
func assisted(g):
 if mode not in ["find","say"]:return
 var p=progress(g)
 if p.get("id")==id and p.clean:
  p.clean=false
  if not practice:g.sim.save()
func remember_language(g,value):
 language=value
 if mode in ["find","say","choose","hub"]:
  var p=progress(g)
  if p.get("id")==id and p.language!=language:
   p.language=language
   if not practice:g.sim.save()
func found(g,ok,clean,issue):
 if mode!="find" or revision!=issue:return
 remember_language(g,room.mode)
 if not ok:
  if practice:memory(g,id)
  else:hub(g,index)
  return
 if not clean:assisted(g)
 if practice:trial.phase="say"
 elif book.advance_step(g.sim,id,where(g),"find"):
  emit(g,"ruby_found",{"id":id,"item":row().item})
 else:
  hub(g)
  return
 say(g)
func say(g):
 pieces=range(row().say.size())
 pieces.shuffle()
 if pieces==range(row().say.size()):pieces.reverse()
 chosen=[]
 hidden=g.s.recall or practice
 hint=false
 wrong=false
 speech=row().ask
 show(g,"say",true)
func choose(g):
 hidden=g.s.recall
 speech=row().question
 show(g,"choose",true)
 g.speak(speech[0])
func arrange(g,op):
 if op.begins_with("tile:"):
  var arg=op.get_slice(":",1)
  if not arg.is_valid_int() or int(arg) not in pieces or int(arg) in chosen:return
  chosen.append(int(arg))
  wrong=false
  hint=false
 elif op=="undo":
  if not chosen.is_empty():chosen.pop_back()
  wrong=false
  hint=false
 elif op=="hint" or (op=="submit" and chosen.size()==pieces.size()):
  for i in chosen.size():
   if chosen[i]!=i:
    chosen.resize(i)
    break
  if op=="hint" or chosen.size()!=pieces.size():
   assisted(g)
   hint=op=="hint"
   wrong=not hint
   if hint and chosen.size()<pieces.size():g.speak(row().say[chosen.size()])
   return
  if practice:trial.phase="choose"
  elif book.advance_step(g.sim,id,where(g),"say"):emit(g,"ruby_answered",{"id":id})
  else:
   hub(g)
   return
  g.speak(" ".join(row().say))
  show(g,"ready",true)
func commit(g,key):
 if key not in Book.BRANCHES:return
 if practice:
  if not book.review(g.sim,id,trial.clean):
   album(g)
   return
  receipt={"id":id,"branch":key,"clean":trial.clean}
  emit(g,"ruby_reviewed",receipt.duplicate())
 else:
  if g.s.time>1439-Book.MINUTES:
   g.notice("Too late now. Continue tomorrow.")
   return
  receipt=book.finish(g.sim,id,where(g),key)
  if receipt.is_empty():
   hub(g)
   return
  emit(g,"ruby_completed",receipt.duplicate())
 branch=key
 if language=="audio":language="en"
 speech=row()[branch].reaction
 show(g,"done",true)
 g.speak(speech[0])
func album(g):
 practice=false
 show(g,"album")
 ui.collection(g,self)
func memory(g,key):
 if not book.records(g.sim).has(key):return
 practice=false
 id=key
 index=Book.ROOMS.find(row().room)
 branch=record(g).branch
 speech=row()[branch].reaction if record(g).day==g.s.day else row()[branch].later
 if language=="audio":language="en"
 show(g,"memory",true)
func message(g):
 if mode=="album":return
 if mode=="ready":g.speak(" ".join(row().say))
 elif not speech.is_empty():g.speak(speech[0])

func command(g,op):
 if op=="grow" and mode in ["album","hub"]:
  g.venues.growing.open(g)
  return
 if op=="playhouse" and mode in ["album","hub"]:
  g.venues.people.playhouse.open(g)
  return
 if op=="listen":
  message(g)
  return
 if op in ["cn","audio"] and mode!="album":
  var next="cn" if language!="cn" else "en"
  if op=="audio":next="audio" if language!="audio" else "en"
  remember_language(g,next)
  if next=="audio":message(g)
  return
 match mode:
  "hub":
   if op=="go":go(g)
   elif op=="album":
    filter=false
    album(g)
   elif op=="echo" and not memories.is_empty():
    echo_index+=1
    if echo_index>=memories.size():hub(g,index)
    else:
     speech=book.yesterday(g.sim,memories[echo_index])
     g.speak(speech[0])
   elif op in ["slot:0","slot:1","slot:2"]:hub(g,int(op.right(1)))
  "wait":
   if op=="wait" and book.wait_for(g.sim,index):
    g.venues.update_clock(g)
    g.lighting()
    revision+=1
    g.sim.save()
    hub(g,index)
   elif op=="cancel":hub(g,index)
  "say","choose":
   if hidden:
    if op=="show":
     hidden=false
     guard(g)
     g.display(PAGE)
   elif mode=="say":arrange(g,op)
   elif op in ["together","solo"]:commit(g,op)
   elif op in ["hear:together","hear:solo"]:g.speak(row()[op.get_slice(":",1)].line[0])
  "ready":
   if op=="continue":choose(g)
   elif op=="ask":g.speak(row().ask[0])
  "done":
   if op=="mine":g.speak(row()[branch].line[0])
   elif op=="next":
    if practice:memory(g,id)
    else:hub(g)
   elif op=="album":
    filter=false
    album(g)
  "album":
   if op=="filter":
    filter=not filter
    ui.collection(g,self)
   elif op.begins_with("view:"):memory(g,op.get_slice(":",1))
  "memory":
   if op=="again":
    practice=true
    trial={"id":id,"phase":"find","clean":true,"language":language}
    start(g)
   elif op=="mine":g.speak(" ".join(row().say))
   elif op in ["question","ask"]:g.speak(row()[op][0])
   elif op in ["line","reaction"] or (op=="later" and record(g).day<g.s.day):g.speak(row()[branch][op][0])

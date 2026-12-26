extends RefCounted

const Book=preload("res://scripts/features/delivery_book.gd")
const PAGE="screen/delivery"
const CMD=PAGE+"/"
const INBOX="screen/messages"
const STALL="screen/stall"
var ui=preload("res://scripts/features/delivery_ui.gd").new()
var stage=preload("res://scripts/features/story_stage.gd").new()
var table=preload("res://scripts/features/drop_table.gd").new()
var packing
var book
var mode=""
var origin=""
var walking=-1
var id=""
var serial=0
var plan={}
var receipt={}
var practice=false
var clean=true
var cn=true
var audio_only=false
var hidden=false
var chosen=[]
var pieces=[]
var hint=false
var wrong=false
var issue=0
var page_index=0
var filter=false
var keys=[]
var guard_at=Vector2.ZERO
var guard_until=0.
var carrier

func _init(ledger,packer):
 book=Book.new(ledger)
 packing=packer

func register(v):
 v.install(table)
 table.assisted.connect(assisted)
 packing.assisted.connect(assisted)
 v.add_screen("delivery",draw,back,command)
 v.add_badge("stall",unread)
 if v.apps.has("messages"):
  v.apps.messages.run.get_object().link_orders(open,label,unread)
 for place in v.keys:
  v.add_action(place,"delivery","Bay Delivery  ·  Resume",open,available.bind(place))
 v.occurred.connect(observe)

func available(g,place):return g.sim.has_child() and book.active(g.sim) and place==book.target(g.sim)
func unread(g):return int(book.unread(g.sim)) if g.sim.has_child() else 0
func label(g):
 if not g.sim.has_child() or not book.unlocked(g.sim):return ""
 var key=book.next(g.sim)
 if key=="":return "Stamp book"
 if book.active(g.sim):
  return "Pack" if book.target(g.sim)=="station" else "Deliver to "+g.Life.ZH[g.Life.KEY.find(book.target(g.sim))]
 return "Delivery  ·  "+g.Life.PEOPLE[int(book.rows[key].who)]
func row():return book.rows[id]
func tick(g,dt):
 if walking>=0 and g.auto_id!=walking:walking=-1
 if g.page==PAGE:stage.tick(g,dt)
 carry(g)

# The hand and the bicycle basket are in the player's local coordinates.
# Suspend the bag from its handle so it can swing independently of the arm.
func carry(g):
 if not g.sim.has_child():return
 var arm=g.hero.parts[1]
 if book.pending(g.sim).get("phase")!="travel":
  if is_instance_valid(carrier):
   arm.rotation.z=0.
   carrier.free()
   carrier=null
  return
 if not is_instance_valid(carrier):
  carrier=MeshInstance3D.new()
  carrier.mesh=table.paper_bag()
  g.hero.node.add_child(carrier)
 if g.cycling():
  arm.rotation.z=0.
  carrier.scale=Vector3.ONE*.44
  carrier.rotation=Vector3.ZERO
  carrier.position=Vector3(0,.995,.60)
 else:
  arm.rotation.z=-.34
  carrier.scale=Vector3.ONE*.49
  carrier.rotation=Vector3(.17*sin(g.hero.phase-.6)*g.hero.amount,-.39,-.04)
  var hand=arm.transform*Vector3(-.05,-.359,.009)
  carrier.position=hand-carrier.basis*Vector3(0,.885,-.04)
func observe(g,place,event,_details):
 if event!="entered" or walking<0:return
 var dest=walking
 walking=-1
 if g.Life.KEY[dest]!=place or id!=book.next(g.sim):return
 origin="site"
 if place=="station":board(g)
 elif available(g,place):arrive(g)
func emit(g,name,payload,place):
 g.venues.emit_event(g,name,payload,g.Life.KEY.find(place))
 g.sim.save()
func open(g):
 if not g.sim.has_child() or not book.unlocked(g.sim):return
 origin=g.page
 if origin==STALL:g.venues.apps.stall.run.get_object().stage.release()
 page_index=0
 filter=false
 board(g)
func close(g):
 mode=""
 stage.release()
 if origin==STALL:g.venues.apps.stall.run.get_object().hub(g)
 else:g.display(origin)
func back(g):
 match mode:
  "board":close(g)
  "album":board(g)
  "memory":album(g)
  "reply","done":
   if practice:memory(g,id)
   else:board(g)
func draw(g):ui.draw(g,self)
func show(g,next,keep_stage=false):
 mode=next
 guard(g)
 if not keep_stage:stage.release()
 g.display(PAGE)
func guard(g):
 guard_until=g.time+.28
 guard_at=g.pressed_at
func capture_input(g,e):
 if g.time>=guard_until:return false
 if g.page!=PAGE and not (mode=="pack" and g.page==packing.PAGE or mode=="drop" and g.page==table.PAGE):return false
 if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
  return e.pressed and e.position.distance_to(guard_at)<38
 return false
func language():return "audio" if audio_only else ("cn" if cn else "en")
func set_language(value):
 audio_only=value=="audio"
 cn=value=="cn"
func remember(g):
 if practice:return
 var p=book.pending(g.sim)
 if not p.is_empty() and p.get("language")!=language():
  p.language=language()
  g.sim.save()
func board(g):
 var same=mode in ["pack","drop","reply","board"] and id==book.next(g.sim) and not practice
 practice=false
 id=book.next(g.sim)
 serial=int(book.read(g.sim).get("total",0))
 plan=book.quote(g.sim,id)
 if not same:set_language(book.pending(g.sim).get("language","cn" if g.s.cn else "en"))
 if id!="":
  if not stage.props.has("delivery_bag"):stage.props.delivery_bag=table.paper_bag()
  book.view(g.sim)
  stage.compose(g,row().place,int(row().who),"delivery_bag" if plan.is_empty() else "")
 show(g,"board",id!="")
func forward(g):
 if id=="" or id!=book.next(g.sim):return
 var dest=g.Life.KEY.find(book.target(g.sim))
 if g.room!=dest:
  stage.release()
  walking=dest
  g.navigate(dest)
 elif not plan.is_empty():
  var active=book.active(g.sim)
  if not book.start(g.sim,plan):
   board(g)
   return
  remember(g)
  if not active:emit(g,"delivery_accepted",{"id":id},"station")
  start_pack(g)
 else:arrive(g)
func start_pack(g):
 mode="pack"
 issue+=1
 stage.release()
 # Every product is available through the wholesaler. Don't reveal the solution.
 var stock={}
 for k in Book.Ledger.GOODS:stock[k]=2
 guard(g)
 packing.start(g,row(),stock,packed.bind(issue))
 packing.mode=language()
func assisted(g):
 if mode not in ["pack","drop","reply"]:return
 if practice:
  clean=false
  return
 var p=book.pending(g.sim)
 if p.get("id")==id and p.clean:
  p.clean=false
  g.sim.save()
func leave_task(g):
 if practice:memory(g,id)
 else:board(g)
func packed(g,ok,perfect,stamp):
 if mode!="pack" or stamp!=issue:return
 set_language(packing.mode)
 remember(g)
 if not ok:
  leave_task(g)
  return
 if not perfect:assisted(g)
 if practice:
  start_drop(g)
  return
 if g.room==Book.Ledger.PLACE and book.seal(g.sim,plan):
  emit(g,"delivery_packed",{"id":id,"cost":plan.cost,"spent":plan.spent},"station")
 board(g)
func arrive(g):
 if not available(g,g.venues.key_at(g.room)):return
 match book.pending(g.sim).phase:
  "travel":start_drop(g)
  "reply":answer(g)
func start_drop(g):
 issue+=1
 mode="drop"
 stage.release()
 guard(g)
 table.start(g,row(),placed.bind(issue))
 table.mode=language()
func placed(g,ok,perfect,stamp):
 if mode!="drop" or stamp!=issue:return
 set_language(table.mode)
 remember(g)
 if not ok:
  leave_task(g)
  return
 if not perfect:assisted(g)
 if not practice:
  if not book.drop(g.sim,id,g.venues.key_at(g.room)):
   board(g)
   return
  emit(g,"delivery_placed",{"id":id,"spot":row().spot},row().place)
 answer(g)

func answer(g):
 chosen=[]
 pieces=range(row().say.size())
 pieces.shuffle()
 if pieces==range(pieces.size()):pieces.reverse()
 hidden=g.s.recall or practice
 hint=false
 wrong=false
 stage.compose(g,row().place,int(row().who),"delivery_bag")
 show(g,"reply",true)
 g.speak(row().ask[0])
func arrange(g,op):
 if hidden:
  if op=="show":
   hidden=false
   show(g,"reply",true)
  return
 if op.begins_with("tile:"):
  var key=op.trim_prefix("tile:")
  if key.is_valid_int() and int(key) in pieces and int(key) not in chosen:
   chosen.append(int(key))
   wrong=false
   hint=false
 elif op=="undo":
  if not chosen.is_empty():chosen.pop_back()
  hint=false
  wrong=false
 elif op=="hint" or (op=="submit" and chosen.size()==pieces.size()):
  if op=="hint":assisted(g)
  for i in chosen.size():
   if chosen[i]!=i:
    chosen.resize(i)
    break
  if chosen.size()<pieces.size():
   assisted(g)
   hint=op=="hint"
   wrong=not hint
  elif op=="submit":
   complete(g)
   return
 if g.focus>=0:g.focus=0

func complete(g):
 var place=row().place
 if practice:
  if not book.review(g.sim,id,clean):
   album(g)
   return
  receipt={"id":id,"clean":clean}
  emit(g,"delivery_reviewed",receipt.duplicate(),place)
 else:
  receipt=book.deliver(g.sim,id,g.venues.key_at(g.room),serial)
  if receipt.is_empty():
   board(g)
   return
  emit(g,"delivery_completed",receipt.duplicate(),place)
 if audio_only:cn=false
 audio_only=false
 stage.compose(g,place,int(row().who),"delivery_bag",true)
 show(g,"done",true)
 g.speak(" ".join(row().say))

func album(g):
 practice=false
 keys=[]
 var records=book.records(g.sim)
 for key in book.rows:
  if not filter or records.get(key,{}).get("retry",false):keys.append(key)
 page_index=clampi(page_index,0,pages()-1)
 show(g,"album")
func pages():return maxi(1,ceili(keys.size()/10.))
func memory(g,key):
 practice=false
 if not book.records(g.sim).has(key) or not book.rows.has(key):
  album(g)
  return
 id=key
 cn=g.s.cn
 audio_only=false
 show(g,"memory")
func listen(g):
 if mode=="reply":g.speak(row().ask[0])
 elif mode=="done":g.speak(row().thanks[0])
 elif mode in ["board","memory"] and id!="":g.speak(row().line[0])
func command(g,op):
 if op=="listen":
  listen(g)
  return
 if op=="cn":
  cn=not cn or audio_only
  audio_only=false
  if mode in ["board","reply"]:remember(g)
  return
 if op=="audio" and mode in ["board","reply"]:
  audio_only=not audio_only
  remember(g)
  if audio_only:listen(g)
  return
 match mode:
  "board":
   if op=="go":forward(g)
   elif op=="album":
    page_index=0
    filter=false
    album(g)
  "reply":arrange(g,op)
  "done":
   if op=="mine":g.speak(" ".join(row().say))
   elif op=="next":back(g)
   elif op=="album":
    filter=false
    page_index=int(book.rows.keys().find(id)/10)
    album(g)
  "album":
   if op in ["prev","next"]:
    page_index=posmod(page_index+(-1 if op=="prev" else 1),pages())
    g.display(PAGE)
   elif op=="filter":
    filter=not filter
    page_index=0
    album(g)
   elif op.begins_with("view:") and op.trim_prefix("view:") in keys:memory(g,op.trim_prefix("view:"))
  "memory":
   if op=="again":
    practice=true
    clean=true
    start_pack(g)
   elif op=="mine":g.speak(" ".join(row().say))
   elif op in ["ask","drop","thanks"]:g.speak(row()[op][0])

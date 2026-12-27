extends RefCounted

# A close-up of one real Home Life job. Only the session (cuts, pan heat
# and variant) is ephemeral. All lasting changes go through the old books.
const Session=preload("res://scripts/features/bay33/kitchen/rules/session.gd")
const Stage=preload("res://scripts/features/bay33/kitchen/art/stage.gd")
const Hud=preload("res://scripts/features/bay33/kitchen/feedback/panel.gd")
const Transaction=preload("res://scripts/features/bay33/kitchen/transaction.gd")
const Hearth=preload("res://scripts/features/lights/hearth_book.gd")
const Visits=Hearth.Visits
const A=Hearth.A
const FAVORITES=["3","party","steak","bake","breakfast"]
var field=Rect2(0,0,700,450)
var hot={}
var stage=Stage.new()
var panel=Hud.new()
var session=Session.new()
var state={}
var paused=false
var leaving=false
var served=false
var chef=""
var at=-1
var dish="3"
var guest=-1
var diners=[]
var guests=[]
var active=false
var error=""
var total=0
var clock=0.
var _job
var _quality=-1
var _speed=0
var _last=""
var _stamp=-10.
var _expires=0.
var _draft={}
var _resume_job=false
var _root
var _dishes=[]

func configure(tile,recipe,from_queue=false,draft={}):
 at=tile
 dish=recipe
 _resume_job=from_queue
 _draft=draft

func start(h):
 var home=h.game
 chef=h.data.selected
 _speed=int(h.data.speed)
 if at<0:at=home.pick
 if at>=0 and at<home.world.plan.cells.size():
  var item=int(home.world.plan.cells[at][1])
  for key in Session.RECIPES:
   if item in A.info(Session.RECIPES[key].base)[0]:_dishes.append(key)
 if dish not in _dishes and not _dishes.is_empty():dish=_dishes.front()
 guest=int(Visits.visitor(h.s))
 _preview(h,dish)
 if _resume_job:
  if not _draft.is_empty():_speed=_draft.speed
  _begin(h)
 _draft={}
 _read(h)

func mount(h,g):
 _root=g
 _quality=clampi(int(g.venues.coast.quality),0,2)
 stage.start(g,_quality)
 stage.resize(field,_quality)
 _read(h)
 stage.update(state,0.)
 if paused:suspend()

func _preview(h,id):
 dish=id
 total=A.cost(Session.RECIPES[dish].base,int(h.data.actors[chef].trait))
 session.begin(dish)

func _read(h):
 var world=h.game.world
 state=session.view()
 if not active:state.phase="menu"
 elif served:state.phase="served"
 var taste=Visits.personality(h.s,guest) if guest>0 else -1
 var favorite=FAVORITES[taste] if taste>=0 else ""
 var drag=Vector2.ZERO
 if panel.pressed=="field" and panel.phase==state.phase:
  drag=(panel.end-panel.start).limit_length(100.)
 state.merge({"at":at,"facing":int(h.data.turns.get(str(at),0)),"theme":int(h.data.theme),
  "night":h.sim.night() or h.s.time<360,"members":world.members,
  "style":h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0]),"chef":chef,
  "diners":diners if served else [chef],"guest":guest,"guests":guests,
  "guest_name":h.sim.PEOPLE[guest] if guest>0 else "","taste":taste,
  "preferred":favorite,"matched":dish==favorite or (taste==3 and dish=="31"),
  "zh":is_instance_valid(_root) and _root.language.chinese,
  "dishes":_dishes,"food":int(h.s.meals),"required":session.recipe.food,
  "total":total,"minutes":total if served else int(h.data.actors[chef].progress) if active else 0,
  "error":error,"clock":clock,"action":_last,"age":clock-_stamp,"drag":drag})

func _fail(h,code):
 error=code
 _expires=clock+3.
 _read(h)
 return false

func _matches(h):
 var actor=h.data.actors.get(chef,{})
 return not actor.get("queue",[]).is_empty() and is_same(actor.queue[0],_job) and \
  int(_job[0])==at and _job[1]==session.recipe.base and h.data.selected==chef

func _begin(h):
 if active:return false
 var why=Session.check(h,h.game,chef,at,dish)
 if why!="":return _fail(h,why)
 var r=h.data.actors[chef]
 var w=h.game.world
 if not _resume_job and not r.queue.is_empty():return _fail(h,"busy")
 var outcome=Transaction.run(h,func():
  h.data.selected=chef
  if r.queue.is_empty() and not w.queue(h,chef,at,session.recipe.base):return "busy"
  w.served.erase(chef)
  h.data.speed=0
  return "")
 if outcome!="":return _fail(h,outcome)
 _job=r.queue.front()
 if not _draft.is_empty() and _draft.progress==r.progress and _draft.session.dish==dish:
  session=_draft.session
  guest=_draft.guest
 else:session.begin(dish,float(r.progress)/float(total))
 active=true
 if session.phase=="ready":_choices(h)
 h.until=0.
 return true

# Advance the entire family together up to an action checkpoint. Reserve
# the very last minute for serving. A failed or displaced job never earns a
# meal, and neither a hot pan nor a replay can run the clock backwards.
func _advance(h,target):
 var w=h.game.world
 var r=h.data.actors[chef]
 var steps=0
 while r.progress<target:
  if steps>=550 or h.s.time>=1439:return "late"
  steps+=1
  w.step(h,.118,1)
  if w.served.has(chef):
   if target!=total or w.served[chef].op!=session.recipe.base:return "busy"
   return ""
  if not _matches(h):return "busy"
 if target==total:return "busy"
 return ""

func _persist(h,target,finish=false,speed=0):
 if not _matches(h):return _fail(h,"busy")
 var why=Session.check(h,h.game,chef,at,dish)
 if why!="":return _fail(h,why)
 var result=Transaction.run(h,func():
  var r=h.data.actors[chef]
  if finish and r.progress>0:r.watched=true
  var status=_advance(h,target)
  if status!="":return status
  if not finish and r.progress>0 and session.phase in ["plate","ready"]:r.watched=true
  if finish and guest>0:
   if Visits.visitor(h.s)!=guest:return "gone"
   Visits.remember(h.sim,guest,session.recipe.name)
  h.data.speed=speed
  return "")
 if result!="":
  if result=="gone":guest=-1
  return _fail(h,result)
 h.until=0.
 return true

func _minutes():
 return mini(total-1,floori(session.progress*total+.0001))

func _move(h,op,value):
 if not _matches(h):return _fail(h,"busy")
 var old_phase=session.phase
 var previous=[session.cuts,session.side,session.sides.duplicate(),session.turns,session.heat,session.progress]
 if not session.act(op,value):return _fail(h,"turn")
 if _minutes()>h.data.actors[chef].progress and not _persist(h,_minutes()):
  session.phase=old_phase
  session.cuts=previous[0]
  session.side=previous[1]
  session.sides=previous[2]
  session.turns=previous[3]
  session.heat=previous[4]
  session.progress=previous[5]
  _read(h)
  return false
 if session.phase=="ready":_choices(h)
 return true

func _choices(h):
 guests=[]
 if Visits.visitor(h.s)>0:return
 for id in Visits.IDS:
  if Visits.check_action(h.sim,id,"invite")!="":continue
  var taste=Visits.personality(h.s,id)
  # interact() also checks familiarity after checking the visit schedule.
  var required=[6,2,4,3,3][taste]
  if maxi(h.sim.greet(id),Visits.profile(h.s,id).trust)<required:continue
  guests.append({"id":id,"name":h.sim.PEOPLE[id],"taste":taste})

func _invite(h,id):
 if guest>0 or Visits.visitor(h.s)>0 or not _matches(h):return false
 _choices(h)
 if not guests.any(func(row):return row.id==id):return _fail(h,"invite")
 var result=Transaction.run(h,func():
  Visits.interact(h.sim,id,"invite")
  return "" if Visits.visitor(h.s)==id else "invite")
 if result!="":return _fail(h,result)
 guest=id
 guests=[]
 return true

func _serve(h):
 if guest>0 and Visits.visitor(h.s)!=guest:
  guest=-1
  _choices(h)
  return _fail(h,"gone")
 if not _persist(h,total,true,_speed):return false
 served=true
 diners=[chef]
 for who in Hearth.roster(h.sim):
  if who!=chef and h.game.world.members.has(who):diners.append(who)
 if guest>0 and not diners.has("p"+str(guest)):diners.append(str(guest))
 return true

func checkpoint(h):
 if not active or served or not _matches(h):return {}
 return {"job":_job,"session":session,"speed":_speed,
  "progress":int(h.data.actors[chef].progress),"guest":guest}

func _exit(h,automatic):
 if automatic and (not active or served):return false
 if active and not served and _matches(h):
  var speed=maxi(1,_speed) if automatic else 0
  if not _persist(h,_minutes(),false,speed):
   # A changed plan, supply shortage or full disk must not trap the player.
   # A plain Back can still leave the last saved checkpoint in the queue.
   if automatic:return false
 h.game.close_kitchen(h,"home" if served or not active else "queue")
 return true

func command(h,id:String,value=0):
 if leaving or paused or h.game.kitchen!=self:return false
 var op=id.get_slice(":",0)
 var arg=id.get_slice(":",1)
 if op=="back" or op=="auto":return _exit(h,op=="auto")
 if op=="language":
  _root.toggle_language()
  _read(h)
  return true
 if served:return false
 error=""
 var ok=false
 if not active:
  match op:
   "dish":
    if arg not in _dishes:return _fail(h,"stove")
    _preview(h,arg)
    ok=true
   "chef":
    if not h.game.world.members.has(arg):return _fail(h,"chef")
    if h.game.world.members[arg].age<12:return _fail(h,"age")
    chef=arg
    _preview(h,dish)
    ok=true
   "start":ok=_begin(h)
 elif session.phase=="ready":
  if op=="invite":ok=_invite(h,int(arg) if arg.is_valid_int() else int(value))
  elif op=="serve":ok=_serve(h)
 elif op in ["cut","flip","toss","heat","plate","retry"]:
  ok=_move(h,op,int(arg) if arg.is_valid_int() else value)
 if ok:
  _last=op
  _stamp=clock
 _read(h)
 return ok

func tick(h,dt):
 if paused or leaving or dt<0. or not is_finite(dt):return
 clock+=dt
 if clock>=_expires:error=""
 if active and not served:session.tick(dt)
 _read(h)
 var quality=clampi(int(_root.venues.coast.quality),0,2)
 if quality!=_quality:
  _quality=quality
  panel.cancel()
  stage.clear()
  stage.start(_root,_quality)
  stage.resize(field,_quality)
 stage.update(state,dt)

func draw(h):
 if leaving:return
 hot.clear()
 h.box(0,0,1000,450,"193d44")
 if is_instance_valid(stage.viewport) and DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(stage.viewport.get_texture(),field,false)
 panel.draw(h,self)

func input(h,kind,p):
 if not leaving and not paused:panel.input(h,self,kind,p)

func key(h,code):
 if not leaving and not paused:panel.key(h,self,code)

func suspend():
 paused=true
 panel.cancel()
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume():
 if leaving:return
 paused=false
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func release():
 if leaving:return
 leaving=true
 suspend()
 stage.clear()
 hot.clear()
 _job=null
 _root=null

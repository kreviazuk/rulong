extends "res://tools/bay33/kitchen/play.gd"

const Session=preload("res://scripts/features/bay33/kitchen/rules/session.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const N=House.N
const Date=N.Date
const Story=Date.Stories
const MOVED=3
const PARTNER=20

func run():
 expanded=true
 await super.run()

func _reject_write(cmd):
 var old=_json()
 var bytes=FileAccess.get_file_as_bytes(slot)
 var phase=k.state.phase
 # The save itself is a file. An attempted write below it must fail.
 g.sim.path=slot+"/denied.json"
 k.command(h,cmd)
 g.sim.path=slot
 check(not g.sim.saved and k.state.error=="save" and k.state.phase==phase,"retryable I/O failure "+cmd)
 check(_json()==old and FileAccess.get_file_as_bytes(slot)==bytes,"no partial payment or rewrite "+cmd)
 check(is_same(h.data,g.s.extensions.lights.hearth) and is_same(home.world.plan,g.s.extensions.lights.build),"live references "+cmd)

func _begin(id):
 if id=="steak":
  if not await _press("dish:steak"):return false
  var food=g.s.meals
  g.s.meals=0
  var old=_json()
  k.command(h,"start")
  check(k.state.phase=="menu" and k.state.error=="food" and _json()==old,"no food")
  g.s.meals=food
  _reject_write("start")
  old=_json()
  g.sim.source="blocked"
  k.command(h,"start")
  check(k.state.phase=="menu" and _json()==old,"protected slot")
  g.sim.source="primary"
 if not await super._begin(id):return false
 if id=="steak":
  var center=_point(k.field.get_center())
  _touch(center,true)
  _drag(center+Vector2(0,90),9)
  _touch(center,false,true)
  _touch(center+Vector2(0,90),false)
  check(k.state.cuts==0 and lights.finger<0,"ignore other pointer and canceled cut")
 return true

func _key(code):
 for down in [true,false]:
  var event=InputEventKey.new()
  event.keycode=code
  event.pressed=down
  g._input(event)

func _mouse_slice():
 var center=_point(k.field.get_center())
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.device=0
  event.position=center+Vector2(0,-45 if down else 45)
  event.button_index=MOUSE_BUTTON_LEFT
  event.pressed=down
  g._input(event)
  if down:
   var motion=InputEventMouseMotion.new()
   motion.device=0
   motion.position=center
   motion.button_mask=MOUSE_BUTTON_MASK_LEFT
   g._input(motion)

func _prep(id):
 if id=="bake":
  _key(KEY_SPACE)
  check(k.state.cuts==1 and g.held.is_empty(),"keyboard slice")
  _mouse_slice()
  check(k.state.cuts==2 and lights.finger<0,"mouse slice")
 if not await super._prep(id):return false
 if id=="steak":
  var previous=weakref(k.stage.viewport)
  var quality=f.quality
  f.quality=2
  _advance(.05)
  await _frame()
  check(previous.get_ref()==null and is_instance_valid(k.stage.viewport) and _counts()[1]==baseline[1]+1,"rebuild at high quality")
  f.quality=quality
  _advance(.05)
  await _frame()
  var temp=k.state.sides.duplicate()
  var before=_json()
  var center=_point(k.field.get_center())
  _touch(center,true)
  g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
  _advance(10.)
  check(k.state.sides==temp and k.state.phase=="pan" and _json()==before,"background freezes heat and minutes")
  check(k.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED and lights.finger<0,"background cancels input and rendering")
  g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
  # Headless windows do not report focus. Invoke the same focus callback.
  home.refocus()
  _touch(center,false)
  check(k.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS and k.state.turns==0,"resume without accidental flip")
  k.command(h,"plate")
  check(k.state.phase=="pan" and k.state.doneness=="raw","undercooked plate rejected")
  if not await _press("heat:0"):return false
  _advance(1.)
  check(k.state.heat==0 and k.state.sides==temp,"heat off stops browning")
 return true

func _invite():
 _reject_write("invite:"+str(GUEST))
 return await super._invite()

func _serve(id,food,wear):
 if id=="steak":_reject_write("serve")
 if not await super._serve(id,food,wear):return false
 var saved=g.Life.new(true,slot)
 return check(saved.source=="primary" and saved.s.meals==g.s.meals and saved.s.time==g.s.time and saved.valid(saved.s),"cold reload after "+id)

func _drain():
 for i in 600:
  if home.current(h).queue.is_empty():return true
  h.step(.05)
 return check(false,"queue stalled")

func _resume(at):
 if not await _home_button("kitchen33",""):return false
 return await _mounted(at)

func _handoff():
 if not await _enter() or not await _begin("breakfast"):return false
 var food=g.s.meals
 var wear=home.world.plan.wear[1]
 _swipe()
 _advance(.6)
 if not await _leave():return false
 var actor=h.data.actors.me
 var minutes=actor.progress
 var t=g.s.time
 if not check(minutes>0 and actor.queue.size()==1 and actor.queue[0]==[STOVE,"3",""] and h.data.speed==0,"one paused base job"):return false
 var saved=g.Life.new(true,slot)
 check(saved.source=="primary" and saved.s.extensions.lights.hearth.actors.me.progress==minutes,"checkpoint on disk")
 _advance(3.)
 check(g.s.time==t and g.s.meals==food,"no spending in paused queue")
 if not await _resume(STOVE):return false
 check(k.state.dish=="breakfast" and k.state.cuts==1 and actor.progress==minutes,"manual checkpoint resumed")
 if not await _leave("auto"):return false
 _advance(1.)
 if not check(actor.progress>minutes and g.s.meals==food and actor.queue.size()==1,"hand control to automatic"):return false
 if not await _resume(STOVE):return false
 check(actor.progress>minutes and actor.queue.size()==1,"take over automatic work")
 if not await _leave("auto") or not _drain():return false
 home.command(h,"speed",0)
 var cost=House.A.cost("3",actor.trait)
 check(g.s.time-t==cost-minutes and g.s.meals==food-1 and home.world.plan.wear[1]==wear+1,"exact remaining minutes, food and wear")
 check(g.sim.valid(_json()) and not g.s.extensions.lights.has("bay33_kitchen"),"no new save keys")
 return true

func _layout():
 # Exercise Home Life's existing Decor operations, not a made-up floor plan.
 home.change("edit")
 home.target(h,STOVE)
 home.command(h,"erase")
 var old=_json()
 for id in Session.RECIPES:
  check(Session.check(h,home,"me",STOVE,id)=="stove","missing appliance "+id)
 check(_json()==old and g.sim.valid(old),"no debit without an appliance")
 home.command(h,"undo")
 home.change("edit")
 home.target(h,STOVE)
 home.command(h,"turn")
 home.command(h,"move")
 home.target(h,MOVED)
 home.change("home")
 return check(home.world.plan.cells[MOVED][1]==3 and home.world.plan.cells[STOVE][1]==0 and h.data.turns.get(str(MOVED))==1 and g.sim.valid(_json()),"moved and rotated kitchen")

func _recipes():
 if not _layout():return false
 f.quality=2
 for id in ["3","bake","31","party"]:
  if home.world.plan.wear[1]>=4:
   check(Session.check(h,home,"me",MOVED,"3")=="broken","respect appliance wear")
   if not check(home.world.queue(h,"me",MOVED,"repair"),"repair worn stove"):return false
   home.command(h,"speed",4)
   if not _drain():return false
   home.command(h,"speed",0)
  if id=="31":
   home.place(h,STOVE,31)
   check(home.world.plan.cells[STOVE][1]==31,"oven installed")
   home.change("home")
  var at=STOVE if id=="31" else MOVED
  if not await _enter(at):return false
  if id=="3":
   check(k.state.facing==1,"cooking at rotated stove")
   if g.language.chinese:await _press("language")
   check(not g.language.chinese and not k.state.zh,"return to English")
  var food=g.s.meals
  var wear=home.world.plan.wear[1]
  if not await _begin(id) or not await _prep(id) or not await _cook(id):return false
  if id=="bake":
   if not await _invite():return false
   if not check(Visits.leave(g.sim,GUEST),"neighbor leaves before serving"):return false
   var old=_json()
   k.command(h,"serve")
   check(k.state.phase=="ready" and k.state.error=="gone" and old==_json(),"absent guest receives no meal")
  if not await _serve(id,food,wear):return false
  if not await _leave():return false
 return true

func _family():
 # Build a legal old household with the ordinary relationship milestones.
 var sim=h.sim
 sim.s.cash+=1000
 for kind in [1,2]:
  if not Friends.plan(sim,PARTNER,kind,sim.s.day):return false
  if Friends.finish(sim,PARTNER,kind,Friends.PLACES[kind],true).is_empty() or not sim.sleep_at(4):return false
 if not Story.mark_read(sim,PARTNER) or Story.respond(sim,PARTNER,1).is_empty():return false
 if not sim.sleep_at(4) or not sim.sleep_at(4):return false
 if not Story.mark_read(sim,PARTNER) or Story.collect(sim,PARTNER,Story.Lines.get_story(PARTNER).place).is_empty():return false
 sim.reward(PARTNER,15)
 if not Date.express(sim,PARTNER,true) or not Date.book(sim,PARTNER,sim.s.day):return false
 if not Date.wait_until(sim,PARTNER) or not Date.finish(sim,PARTNER,0,true) or not Date.decide(sim,PARTNER,true):return false
 sim.rent()
 for op in ["live","ask","wed","baby"]:
  if not N.finish(sim,PARTNER,op,"Sky") or not sim.sleep_at(4):return false
 if not sim.sleep_at(4) or not N.finish(sim,PARTNER,"birth"):return false
 home.resume(h)
 for a in h.data.actors.values():a.free=false
 home.command(h,"speed",0)
 return home.world.members.has_all(["me","p20","cSky"]) and sim.valid(_json())

func _chef():
 if not check(_family(),"married household with child"):return false
 if not check(home.world.queue(h,"me",7,"supply"),"buy more food at fridge"):return false
 home.command(h,"speed",4)
 if not _drain():return false
 home.command(h,"speed",0)
 if not await _enter(MOVED):return false
 var old=_json()
 for id in Session.RECIPES:
  check(Session.check(h,home,"cSky",MOVED,id)=="age","age guard "+id)
 if not await _press("chef:cSky"):return false
 if k.state.chef=="cSky":k.command(h,"start")
 check(k.state.phase=="menu" and _json()==old,"child cannot take over stove")
 if not await _press("chef:p20"):return false
 if not check(k.state.chef=="p20","switch to partner"):return false
 if not await _press("chef:me"):return false
 check(k.state.chef=="me","switch back")
 if not await _press("chef:p20"):return false
 var food=g.s.meals
 var wear=home.world.plan.wear[1]
 # A second household task must progress in the very same minutes.
 if not check(home.world.queue(h,"me",5,"2"),"parallel sofa task"):return false
 if not await _begin("party"):return false
 check(h.data.selected=="p20" and home.current(h).queue[0][1]=="party","partner owns the cooking job")
 if not await _prep("party"):return false
 _advance(3.15)
 await _frame()
 await _snap("stew-pot")
 # The next stir checkpoints additional minutes for both existing jobs.
 var pair=h.data.actors
 var chef_minutes=pair.p20.progress
 var sofa_minutes=pair.me.progress
 if not check(not pair.me.queue.is_empty() and sofa_minutes>0 and floori(k.state.progress*k.state.total)>chef_minutes,"both jobs in progress before failed stir"):return false
 var meal=pair.p20.queue.front()
 var sofa=pair.me.queue.front()
 var carry=home.world.minutes
 var heat_before=k.session.checkpoint()
 _reject_write("stir")
 check(k.session.checkpoint()==heat_before,"restore simmer, foam and spoon after write failure")
 check(is_same(meal,pair.p20.queue.front()) and is_same(sofa,pair.me.queue.front()),"both original queue entries retained")
 check(pair.me.progress==sofa_minutes and pair.p20.progress==chef_minutes and home.world.minutes==carry and k.state.turns==0,"restore stove, sofa and shared clock")
 if not await _cook("party") or not await _serve("party",food,wear):return false
 check(h.data.actors.me.queue.is_empty() and k.state.diners.size()==3,"sofa task finished and family seated")
 await _snap("family-dinner")
 return await _leave()

func _checkpoint(id,heat,fraction):
 var job=Session.new()
 if not job.begin(id,fraction):return false
 if job.act("retry"):return false
 for i in job.recipe.cuts-job.cuts:
  if not job.act("cut"):return false
 if job.phase=="pan":
  if job.act("plate") or job.act("heat",4) or not job.act("heat",heat):return false
  for step in 600:
   if job.phase!="pan":break
   var previous=job.progress
   var left=job.recipe.turns-job.turns
   if job.pot():
    if job.temperature>=job.SIMMER and job.heat!=1:job.act("heat",1)
    if job.can_stir() and not job.act("stir"):return false
   elif job.oven():
    if job.cooked>=job.TARGET and not job.act("remove"):return false
   elif left>0 and job.sides[job.side]>=.64/left:
    if not job.act(job.turn_action()):return false
   job.tick(.05)
   if job.progress<previous:return false
 return job.act("plate") and job.phase=="ready" and job.progress==1. and not job.act("plate")

func _matrix():
 var old=_json()
 var cases=0
 for id in Session.RECIPES:
  for heat in [1,2,3]:
   for fraction in [0.,.14,.32,.34,.47,.63,.81,.855,.88,.94]:
    cases+=1
    check(_checkpoint(id,heat,fraction),"checkpoint %s heat %d at %.3f"%[id,heat,fraction])
  var job=Session.new()
  job.begin(id)
  for i in job.recipe.cuts:job.act("cut")
  if job.pot() or job.oven():
   check(not job.act("flip") and not job.act("toss") and not job.act(job.turn_action()),"reject pan and early actions "+id)
   job.act("heat",3)
   job.tick(2.2)
   var heated=job.view()
   check(heated.temp>heated.simmer and heated.phase=="pan" and (heated.boil>0. if job.pot() else heated.cooked>0.),"heat changes vessel "+id)
   job.tick(15.)
   check(job.phase=="burnt" and not job.act("plate"),"boil-over or burnt tray "+id)
   check(job.act("retry") and job.temperature==20. and job.boil==0. and job.cooked==0. and job.progress>=heated.progress,"retry preserves time "+id)
   if job.pot():
    job.tick(3.3)
    check(job.act("stir") and not job.act("stir"),"no stir spam "+id)
    job.act("heat",1)
    job.tick(2.)
    check(job.boil==0. and job.temperature==90.,"low heat recovers "+id)
   else:
    job.act("heat",job.ideal())
    job.tick(3.)
    var color=job.cooked
    job.act("heat",0)
    job.tick(.3)
    check(job.cooked>color,"residual baking "+id)
   continue
  job.tick(job.recipe.seconds*1.5+job.recipe.grace*.5)
  var warning=job.view()
  check(warning.phase=="pan" and warning.sides[0]>.9 and warning.sides[0]<1. and is_equal_approx(warning.grace,job.recipe.grace*.5),"rescue window "+id)
  job.tick(job.recipe.grace*.51)
  check(job.phase=="burnt" and not job.act("plate"),"burn boundary "+id)
  check(job.act("retry") and job.phase=="pan" and job.sides==[0.,0.] and job.progress>=warning.progress,"retry preserves time "+id)
 # Isolate the threshold check from the actual child's age in the family run.
 var age=home.world.members.me.age
 home.world.members.me.age=11
 check(Session.check(h,home,"me",STOVE,"3")=="age","11 cannot cook")
 home.world.members.me.age=12
 check(Session.check(h,home,"me",STOVE,"3")=="","12 can cook")
 home.world.members.me.age=age
 check(cases==180 and _json()==old,"all isolated checkpoints without spending")

func _suite():
 _matrix()
 if not await _tour() or not await _handoff():return false
 home.command(h,"sleep")
 home.command(h,"speed",0)
 if not await _recipes() or not await _chef():return false
 var bad=_json()
 bad.extensions.lights.hearth.actors.me.queue=[[MOVED,"steak",""]]
 check(not g.sim.valid(bad),"variant is never a new queue opcode")
 return true

extends "res://tools/bay33/visitors/play.gd"

const Cases=preload("res://tools/bay33/visitors/cases.gd")
const OUTPUT="res://docs/screenshots/bay33/visitors"
var pictures=0

func run():
 if not allowed():return
 visual="--visual" in args
 if visual and DisplayServer.get_name()=="headless":
  printerr("Visitors --visual requires a graphics device")
  quit(2)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 var cases=Cases.new()
 cases.run()
 checks+=cases.checks
 failed+=cases.failed
 h=Host.new()
 await h.boot(self,false,false)
 await street()
 await reminders()
 await desks()
 await lifecycle()
 h.m.release()
 h.f.quality=1
 h.f.enter_home(h.g)
 h.mount()
 h.saves=0
 if h.g.language.chinese:h.g.toggle_language()
 await journey()
 check(h.g.s.day==6,"journey reached final reply")
 if not failed:await tea()
 if visual:check(pictures>=14,"all scenes rendered")
 await finish("Visitors suite",errors)

func photo(label):
 if not visual:return
 for i in 3:await frame()
 var image=root.get_texture().get_image()
 if not check(image!=null and not image.is_empty(),"image "+label):return
 var size=image.get_size()
 var folder=OUTPUT.path_join("%dx%d"%[size.x,size.y])
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 var file=folder.path_join(label+("-zh" if h.g.language.chinese else "-en")+".jpg")
 check(image.save_jpg(file,.96)==OK,"write "+file)
 print("VISITORS PHOTO ",file," quality=",h.f.quality," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," ",stats())
 pictures+=1

func stats():
 return {"nodes":get_node_count(),"viewports":root.find_children("*","SubViewport",true,false).size()}

func street():
 var f=h.f
 var g=h.g
 var m=h.m
 check(f.active and f.integrated and f.mode=="walk","0.32 street")
 check(f.motor.start(g,f),"real motor start")
 var before=g.s.duplicate(true)
 check(not m.open(g,f,{"source":"phone","story":"help","id":1}),"queue during drive")
 step(1.2)
 check(f.motor.driving and f.mode=="motor" and m.panel=="" and not m.busy(),"drive uninterrupted")
 check(m.data.is_empty() and g.s.cash==before.cash and g.s.friends==before.friends and Calls.active(g.s)<0,"queued driver receives no rewards or guests")
 f.motor.park(g,f)
 step(1.2)
 check(m.panel=="notice" and m.event.get("story")=="help" and m.event.get("id")==1,"queued call")
 if not await tap("later"):return
 step(1.2)
 check(m.panel=="" and not m.busy(),"later is quiet")
 var point_before=f.point
 var lens=[f.stage.orbit,f.stage.elevation,f.stage.zoom]
 check(m.open(g,f,{"source":"phone"}) and m.event.get("id")==1,"same missed call")
 check(m.panel=="offer" and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"freeze street")
 var elapsed=m.elapsed
 h.focus_lost()
 step(1.5)
 check(m.elapsed==elapsed and f.point==point_before,"application pause")
 h.focus_restored()
 step(.3)
 check(m.elapsed>elapsed,"resume")
 check(m.back(g,f) and point_before==f.point and lens==[f.stage.orbit,f.stage.elevation,f.stage.zoom],"same location and camera")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"street resumed")
 # Original outbound address pages retain their own routing and action.
 f.companions.address.contacts(g,f)
 check(f.mode=="address" and not m.open(g,f,{"source":"home","story":"visit"}),"original address is exclusive")
 step(.3)
 check(m.panel=="" and f.companions.address.panel=="contacts","no focus theft")
 f.back(g)
 step(1.1)
 check(f.mode=="walk" and m.panel=="notice","notify after task")
 m.back(g,f)
 var old=g.s.time
 g.s.time=1260.
 check(not m.open(g,f,{"source":"home"}) and m.panel=="","no late interruption")
 g.s.time=old

func reminders():
 var g=h.g
 var f=h.f
 var m=h.m
 var original=g.s.duplicate(true)
 check(m.open(g,f,{"story":"visit","id":1,"notice":true}),"named doorbell")
 var caller=m.event.duplicate()
 m.tick(g,f,11.75)
 check(m.panel=="notice" and m.event==caller,"visible before timeout")
 m.tick(g,f,.25)
 check(m.panel=="" and m.event.is_empty() and g.s==original,"12 second auto-dismiss costs nothing")
 g.s.time+=59.
 m.tick(g,f,2.)
 check(m.panel=="","quiet for 59 game minutes")
 check(m.open(g,f,{"story":"visit"}) and m.event==caller,"manual reopen keeps the caller during quiet time")
 g.s.friends["1"]=0
 await stale_offer("friendship lost")
 g.s.friends["1"]=original.friends["1"]
 g.s.time+=60.
 m.tick(g,f,1.1)
 check(m.panel=="notice" and m.event==caller,"same reminder after an hour")
 g.s.day+=1
 g.s.time=480.
 m.tick(g,f,1.1)
 check(m.panel=="notice" and m.event==Host.Book.next_event(g.sim,m.data) and m.event!=caller,"new day clears the previous caller")
 check(m.open(g,f,{"story":"visit","id":2}) and m.event.get("home")==0,"fresh apartment offer")
 Cases.new().villa(g.sim,1)
 await stale_offer("moved to a villa")
 m.release()
 g.s.assign(original)
 m.attach(g,f)
 m.persist=h.store_snapshot

func stale_offer(label):
 var before=h.g.s.duplicate(true)
 var saves=h.saves
 if not await tap("accept"):return
 check(h.m.panel=="offer" and h.m.error==Host.Book.STALE,label+" explains changed plans")
 check(h.g.s==before and h.m.data.is_empty() and h.saves==saves,label+" no cost or guest")
 check(h.m.back(h.g,h.f) and not h.m.busy(),label+" back available")

func desks():
 var g=h.g
 var f=h.f
 var lights=g.venues.lights
 for key in ["hearth","phone"]:
  g.venues.daily.open(g)
  lights.open(g)
  lights.push_page(g,key)
  check(g.page==lights.PAGE and lights.desk.key==key,"real "+key)
  var source="family" if key=="hearth" else "phone"
  var story="wedding" if key=="hearth" else "help"
  if key=="phone":
   lights.desk.game.tip=true
   check(not h.m.open(g,f,{"source":source,"story":story}),"phone busy")
   lights.desk.game.tip=false
  var target=lights.desk.game.stage.viewport if key=="hearth" else f.stage.viewport
  var mode=target.render_target_update_mode
  if check(h.m.open(g,f,{"source":source,"story":story}),"open from "+key):
   await frame()
   check(target.render_target_update_mode==SubViewport.UPDATE_DISABLED,"old camera off "+key)
   h.m.back(g,f)
   check(target.render_target_update_mode==mode and g.page==lights.PAGE and lights.desk.key==key,"resume "+key)
  lights.release(g)
  f.show(g,"walk")

func key_press(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 h._input(e)
 e.pressed=false
 h._input(e)

func leave_guest(who):
 var lights=h.g.venues.lights
 var start=h.g.s.time
 if not await tap("inside"):return false
 check(lights.opened and lights.desk.key=="calls" and lights.desk.game.who==who,"original visit holds guest")
 await photo("tea")
 for i in 3:
  key_press(KEY_ESCAPE)
  await frame()
 return check(h.g.page==h.f.PAGE and not lights.opened and h.g.s.time==start,"free re-entry to home")

func tea():
 # A separate visit after the last reply. Let House Visit, not the door,
 # charge for a shared activity when the pair actually finish their tea.
 if not await tap(0):return
 var id=h.m.event.get("id",-1)
 var time=h.g.s.time
 if not await tap("accept"):return
 step(5.4)
 if not await tap("inside"):return
 var lights=h.g.venues.lights
 if not check(lights.desk.key=="calls" and Calls.active(h.g.s)==id,"guest for tea"):return
 for op in ["start","pick"]:
  await frame()
  var found=false
  for item in lights.desk.game.hot:
   if item[1]!=op or item[2]!=0:continue
   var p=lights.origin(h.g)+Vector2(0,50)+item[0].get_center()
   point(p,true)
   point(p,false)
   found=true
   break
  if not check(found,"choose tea "+op):return
 check(h.g.s.time==time+15 and lights.desk.data.bits==0,"tea uncharged before serving")
 for i in 340:
  h._process(.05)
  if lights.desk.game.pick<0:break
 step(.3)
 check(h.g.s.time==time+30 and lights.desk.data.bits==1,"15 min welcome plus exactly 15 min tea")
 check(h.store_snapshot(h.g.sim,h.m.data),"serialize after tea")
 for i in 3:
  key_press(KEY_ESCAPE)
  await frame()
 check(h.reload_snapshot() and Calls.read(h.g.s).bits==1 and h.g.s.time==time+30,"tea survives restart")

func lifecycle():
 var g=h.g
 var f=h.f
 var m=h.m
 var before=g.s.duplicate(true)
 for quality in [0,2]:
  f.quality=quality
  if quality==2:
   Cases.new().villa(g.sim,1)
   g.s.time=1170.
  f.rebuild(g)
  for i in 4:await frame()
  var prior=g.s.duplicate(true)
  var base=stats()
  if not check(m.open(g,f,{"story":"wedding","id":18}),"quality "+str(quality)):return
  step(3.)
  await frame()
  var active=stats()
  check(active.viewports==base.viewports+1,"one new visitor viewport")
  check(m.door.dwelling==("villa" if quality==2 else "apartment"),"address from current life")
  var english=not g.language.chinese
  var hint=m.hint
  key_press(KEY_H)
  check(m.hint!=hint,"English help")
  key_press(KEY_L)
  check(g.language.chinese==english,"live language")
  await frame()
  await photo("low" if quality==0 else "high")
  if not check(m.targets.has("accept"),"responsive accept"):return
  var p=m.targets.accept.get_center()
  point(p,true)
  point(p,false,false,true)
  check(g.s==prior and m.panel=="offer","cancelled touch")
  point(p,true)
  h.focus_lost()
  h.focus_restored()
  point(p,false)
  check(g.s==prior and m.panel=="offer","no stale touch after resume")
  m.persist=func(_sim,_data):return false
  await tap("accept")
  check(g.s==prior and m.panel=="offer" and m.error!="" and m.data.is_empty(),"write failure leaves retry available")
  m.persist=h.store_snapshot
  if quality==0:
   key_press(KEY_ESCAPE)
   check(not m.busy(),"keyboard escape")
  else:
   if not await tap("accept"):return
   step(2.74)
   check(m.panel=="result" and g.s.time==1180. and m.door.finished(),"evening retry settles once")
   await photo("toast")
  m.release()
  m.release()
  for i in 4:await frame()
  var after=stats()
  print("VISITORS RELEASE quality=",quality," before=",base," active=",active," after=",after)
  check(after==base and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"no viewport or node leak")
  if quality==2:
   g.s.assign(before.duplicate(true))
   m.data={}
  m.attach(g,f)
  m.persist=h.store_snapshot
 # Mid-offer rebuild: stale callbacks must not settle anything.
 if check(m.open(g,f,{"story":"visit","id":9}),"before rebuild"):
  var old=f.stage.viewport
  f.quality=1
  f.rebuild(g)
  m.tick(g,f,.01)
  check(not m.busy() and not m.command(g,f,"visitors:accept") and before==g.s,"rebuild cancels stale offer")
  await frame()
  check(not is_instance_valid(old) and is_instance_valid(f.stage.viewport),"new camera only")

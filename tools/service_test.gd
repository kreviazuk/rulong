extends SceneTree

# --headless --audio-driver Dummy -s tools/service_test.gd -- --smoke
# With a display, append --visual for a full tap-through of both service jobs.
const Cashier=preload("res://scripts/features/cashier.gd")
const Hotel=preload("res://scripts/features/hotel.gd")
var g
var calls=[]
var checks=0
var failures=0
var visual=false
func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<10:printerr("FAIL ",label)

func completed(game,correct,total):
 check(game==g,"completion has correct game")
 calls.append([correct,total])
 game.display("site")

func module_for(script):
 var screen=g.venues.screen_for(script.PAGE)
 if screen.is_empty():g.venues.install(script.new())
 return g.venues.screen_for(script.PAGE).run.get_object()

func stub_screen(_game):pass
func stub_command(_game,_op):pass

func tap(op):
 var id=g.page+"/"+op
 if not visual:
  g.activate(id)
  return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for hit in g.hitboxes:
  if hit[1]!=id:continue
  var p=hit[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(hit[0]) and g.get_hit(p)==id,"touch area for "+id)
  g.handle_press(0,p,true)
  g.handle_press(0,p,false)
  return
 check(false,"missing button "+id)

func exit_test(job):
 var n=calls.size()
 job.start(g,2,completed)
 check(g.page==job.PAGE,"job started")
 g.activate(job.CMD+"audio")
 check(job.audio_only,"listen first enabled")
 g.activate(job.CMD+"zh")
 check(job.translated,"translation enabled")
 g.back()
 g.activate(job.CMD+"next")
 check(calls.size()==n and g.page=="screen/jobs" and job.finish.is_null() and job.stage=="","no payout on quit")

func test_cashier(job,rank,bad):
 var n=calls.size()
 job.start(g,rank,completed)
 for i in 3:
  check(job.stage=="scan" and job.guest==i,"scan phase")
  check(job.items.size()==[4,5,6,6][rank] and job.order.size()==[2,3,3,4][rank],"stock by rank")
  g.activate(job.CMD+"scan:900")
  g.activate(job.CMD+"charge")
  check(job.scanned.is_empty(),"invalid item and early payment rejected")
  await tap("listen")
  for item in job.order:await tap("scan:"+str(job.items.find(item)))
  if bad and i==0:
   var extra=job.items.filter(func(k):return k not in job.order)[0]
   var extra_id="scan:"+str(job.items.find(extra))
   await tap(extra_id)
   await tap("confirm")
   check(job.stage=="scan" and not job.clean,"extra product rejected")
   await tap(extra_id)
  await tap("confirm")
  check(job.stage=="pay","validated basket")
  check(job.tender>job.due() and job.due()>0,"cash tender fits order")
  await tap("note:1")
  await tap("undo")
  check(job.change()==0,"take back one note")
  if job.coupon:
   if bad and i==1:
    await tap("charge")
    check(job.stage=="pay" and not job.clean,"coupon mandatory")
   await tap("coupon")
   g.activate(job.CMD+"coupon")
   check(job.applied,"coupon accepted")
  if bad and i==1:
   await tap("charge")
   check(job.stage=="pay" and not job.clean,"wrong change rejected")
  var left=job.tender-job.due()
  for note in [10,5,2,1]:
   for j in left/note:await tap("note:"+str(note))
   left%=note
  await tap("charge")
  check(job.stage=="review","receipt complete")
  await tap("listen")
  await tap("next")
 g.activate(job.CMD+"next")
 check(calls.size()==n+1 and calls.back()==[1 if bad else 3,3],"cashier settled once")

func test_hotel(job,rank,bad):
 var n=calls.size()
 job.start(g,rank,completed)
 for i in 3:
  var target=job.best_room()
  check(job.stage=="book" and target>=0 and job.guest==i,"guest has a bookable room")
  var matches=0
  for j in job.rooms.size():
   var room=job.rooms[j]
   if room.occupied:
    g.activate(job.CMD+"room:"+str(j))
    check(job.selected==-1,"occupied room blocked")
    continue
   if room.bed==job.wanted.bed and room.view==job.wanted.view:
    matches+=1
    if j!=target:check(room.rate>job.rooms[target].rate,"unique cheapest room")
  check(matches==(2 if rank==3 else 1),"number of available rooms")
  if bad and i==0:
   for j in job.rooms.size():
    if job.rooms[j].occupied or j==target:continue
    await tap("room:"+str(j))
    break
   await tap("checkin")
   check(job.stage=="book" and not job.clean,"mismatch rejected")
  await tap("room:"+str(target))
  if rank>=1:
   for step in job.wanted.nights-1:await tap("night+")
  if rank>=2 and job.wanted.keys==2:await tap("key+")
  if rank==3 and job.wanted.breakfast:await tap("meal")
  if bad and i==1 and rank==3:
   await tap("meal")
   await tap("checkin")
   check(job.stage=="book" and not job.clean,"mismatched breakfast")
   await tap("meal")
  await tap("checkin")
  check(job.stage=="review" and job.selected==target,"issued key cards")
  await tap("listen")
  await tap("next")
 g.activate(job.CMD+"next")
 var expected=3 if not bad else (1 if rank==3 else 2)
 check(calls.size()==n+1 and calls.back()==[expected,3],"hotel settled once")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(3157)
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.set_process(false)
 await process_frame
 check(g.testing and not g.sim.local,"isolated save")
 if g.venues.screen_for("screen/jobs").is_empty():
  g.venues.add_screen("jobs",stub_screen,stub_screen,stub_command)
 var cashier=module_for(Cashier)
 var hotel=module_for(Hotel)
 var initial=g.s.duplicate(true)
 for job in [cashier,hotel]:exit_test(job)
 for rank in 4:
  for i in 12:
   await test_cashier(cashier,rank,i%2==1)
   await test_hotel(hotel,rank,i%2==1)
 check(g.s==initial,"service modules leave inventory, time and balance to caller")
 if "--visual" in OS.get_cmdline_user_args():
  visual=true
  g.enter(2)
  await test_cashier(cashier,3,true)
  g.enter(3)
  await test_hotel(hotel,3,true)
 print("Service shifts: ",calls.size()," shifts, ",checks," checks, failures=",failures)
 quit(mini(1,failures))

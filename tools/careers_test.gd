extends SceneTree
const Life=preload("res://scripts/life.gd")
var g
var c
var checks=0
var errors=0
var visual=false
func _init():run.call_deferred()
func check(ok,info):
 checks+=1
 if not ok:
  printerr("FAIL ",info)
  errors+=1
  if errors>6:quit(1)
func tap(id):
 if not visual:
  g.activate(id)
  return
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 for b in g.hitboxes:
  if b[1]!=id:continue
  var p=b[0].get_center()
  check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(b[0]),"hitbox "+id)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=0
   e.position=p
   e.pressed=down
   g._input(e)
  return
 check(false,"missing "+id+" on "+g.page)

func snap(name):
 if not visual:return
 for i in 2:
  g.ui.queue_redraw()
  await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 check(image.save_png("res://output/v03_"+name+".png")==OK,"save "+name)

func classic_save():
 var old=Life.new(false)
 old.s.orders=12
 old.s.employed=true
 var job=old.careers
 check(old.valid(old.s),"legacy with no career record")
 var damaged=old.s.duplicate(true)
 damaged.extensions.careers={"barista":{"points":5,"shifts":1,"perfect":1}}
 check(not old.valid(damaged),"corrupt promotion record rejected")
 check(job.hired("barista") and job.record("barista").shifts==4 and job.level("barista")==1,"prior orders")
 check(old.shift(3,3)==66 and old.s.orders==15 and job.record("barista").points==6,"legacy raised wage")
 check(old.shift(2,3)==63 and old.s.shift==2 and job.record("barista").points==7,"partial shift")
 check(old.shift(3,3)==0 and old.s.shift==2 and old.s.orders==18,"daily cap")
 for key in c.jobs:
  var sim=Life.new(false)
  var work=sim.careers
  check(work.finish(sim,key,3,3).is_empty(),"unhired "+key)
  check(sim.hire(key) and not sim.hire(key),"single hire "+key)
  var base=work.base(key)
  var progression=[]
  for i in 9:
   if sim.s.shift==2:sim.sleep_at(3)
   var expected=work.base(key)+9
   var prior=sim.s.cash
   var pay=work.finish(sim,key,3,3)
   check(sim.s.cash==prior+expected and pay.wage==expected and pay.bonus==9,"right pay "+key)
   if pay.promoted:progression.append(i+1)
  check(progression==[2,4,8] and work.base(key)==base+55,"promotions "+key)
  sim.s.energy=17
  check(work.finish(sim,key,1,1).is_empty(),"rest "+key)
  sim.s.energy=50
  sim.s.time=1201
  check(work.finish(sim,key,1,1).is_empty(),"closing "+key)
  sim.s.time=1200
  check(not work.finish(sim,key,1,1).is_empty(),"last shift "+key)
func roundtrip():
 var slot="user://qa-careers-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id())+".json"
 check(not FileAccess.file_exists(slot),"unused temp slot")
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 g.sim.local=false
 var restored=Life.new(true,slot)
 restored.local=false
 check(restored.s.cash==g.s.cash and restored.s.time==g.s.time and restored.s.day==g.s.day,"load inventory")
 for key in c.jobs:
  check(restored.careers.hired(key) and restored.careers.level(key)==c.level(key),"career reloaded "+key)
  check(restored.careers.base(key)==c.base(key) and restored.careers.record(key).points==c.record(key).points,"wage and stars "+key)
 check(restored.careers.record("developer").perfect==7 and restored.careers.current()=="developer","perfect shifts persist")
 check(restored.extension_state("social").inbox.size()==g.sim.extension_state("social").inbox.size(),"mail persisted")
 DirAccess.open("user://").remove(slot)

func phone():
 await snap("town")
 await tap("quick:messages")
 check(g.venues.unread(g,"messages")==2,"two morning invitations")
 await snap("inbox")
 await tap("screen/messages/open:1")
 await snap("thread")
 await tap("screen/thread/later")
 await tap("screen/thread/calendar")
 await tap("screen/calendar/day:1")
 await snap("calendar")
 await tap("back")
 check(g.page=="","shortcut returns directly to town")
 await tap("phone")
 await snap("phone")
 await tap("app/bank")
 await tap("screen/services/deposit")
 check(g.s.bank==50 and g.s.cash==450,"bank")
 await tap("screen/services/withdraw")
 await tap("back")
 await tap("app/shop")
 await snap("delivery")
 var price=g.sim.tasks.total()
 check(price==0,"empty cart")
 g.sim.tasks.take("milk")
 g.activate("screen/services/order")
 check(g.s.cash==500 and g.s.food.is_empty(),"in-cart duplicates blocked")
 g.s.cart.clear()
 await tap("screen/services/order")
 g.activate("screen/services/order")
 check(g.s.cash==488 and g.s.food.size()==3 and g.sim.tasks.missing().is_empty(),"delivery billed once")
 await tap("back")
 await tap("app/rent")
 await tap("screen/services/lease")
 g.activate("screen/services/lease")
 check(g.sim.housed() and g.s.cash==328 and g.s.rent==7,"lease and deposit once")
 await tap("back")
 await tap("back")
 check(g.page=="","closed phone")
func board(key):
 await tap("quick:jobs")
 await tap("screen/jobs/role:"+key)
 if key=="cashier":await snap("board")
 await tap("screen/jobs/go")
 var destination=g.Life.KEY.find(c.jobs[key].place)
 for i in 700:
  if g.room>=0:break
  g._process(.06)
 check(g.room==destination and g.page=="screen/jobs","arrive from board "+key)
 await tap("screen/jobs/go")
 check(g.page=="talk" and g.applicant==key,"interview "+key)
 for j in c.jobs[key].interview.size():
  if j==0:
   await tap("answer:"+str(g.options.find(4)))
   check(not g.answer_ok,"retry")
  await tap("answer:"+str(g.options.find(3)))
  await tap("next")
 check(c.hired(key) and g.page=="result","hired "+key)
 await tap("resultback")
 check(g.page=="screen/jobs","return to job "+key)
 if key=="cashier":await snap("career")
 var before=g.s.time
 await tap("screen/jobs/practice")
 for j in c.jobs[key].interview.size():
  g.respond(g.options.find(3))
  g.next_row()
 await tap("resultback")
 check(before==g.s.time and g.page=="screen/jobs","free replay")
func next_day():
 var old=g.s.day
 check(g.sim.sleep_at(3),"sleep")
 g.venues.emit_event(g,"day_started",{"day":g.s.day})
 check(g.s.day==old+1 and g.s.pay==0 and g.s.shift==0,"shift reset")
func ticket(worker,wrong):
 var prefix=worker.CMD
 await tap(prefix+"answer:"+str(worker.answers.find(2)))
 await tap(prefix+"next")
 if wrong:
  await tap(prefix+"run")
  check(not worker.passed and not worker.clean,"wrong patch")
  await snap("ticket")
 await tap(prefix+"op:"+str(worker.SIGNS.find(worker.ticket.op)))
 await tap(prefix+"limit:"+str(worker.choices.find(int(worker.ticket.value))))
 await tap(prefix+"run")
 check(worker.passed,"all tests green "+str(worker.index))
 await tap(prefix+"run")
 await tap(prefix+"answer:"+str(worker.answers.find(2)))
 await tap(prefix+"next")
 check(g.page=="screen/payslip","developer paid")
 var balance=g.s.cash
 g.activate(prefix+"next")
 check(balance==g.s.cash and worker.callback.is_null(),"single payout")
 await tap("back")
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
 c=g.sim.careers
 g._process(.01)
 classic_save()
 await phone()
 for key in ["barista","cashier","taxi","hotel","developer"]:
  if g.room>=0:
   await tap("back")
   await tap("leave")
  await board(key)
  if key=="barista":continue
  var before=g.s.cash
  await tap("screen/jobs/go")
  check(g.page=="screen/shift."+key,"open "+key)
  await snap(key)
  g.back()
  check(g.page=="screen/jobs" and g.s.cash==before and g.s.shift==0,"cancel "+key)
  if key=="cashier":
   await tap("screen/jobs/go")
   var j=g.venues.screens["shift.cashier"].run.get_object()
   for i in 3:
    for item in j.order:await tap(j.CMD+"scan:"+str(j.items.find(item)))
    await tap(j.CMD+"confirm")
    for note in [10,5,2,1]:
     for _n in (j.tender-j.due()-j.change())/note:await tap(j.CMD+"note:"+str(note))
    await tap(j.CMD+"charge")
    await tap(j.CMD+"next")
   check(g.s.cash==before+55 and g.page=="screen/payslip","full cashier shift")
   await snap("paid")
   await tap("back")
   next_day()
  if key=="hotel":
   await tap("screen/jobs/go")
   var h=g.venues.screens["shift.hotel"].run.get_object()
   for i in 3:
    await tap(h.CMD+"room:"+str(h.best_room()))
    await tap(h.CMD+"checkin")
    await tap(h.CMD+"next")
   check(g.s.cash==before+58 and g.page=="screen/payslip","full hotel shift")
   await tap("back")
   next_day()
 var worker=g.venues.screens["shift.developer"].run.get_object()
 for n in worker.tickets.size():
  if g.s.shift==2:
   await tap("screen/jobs/go")
   check(g.page=="screen/jobs","third shift blocked")
   next_day()
  await tap("screen/jobs/go")
  var before=g.s.cash
  var salary=c.base("developer")
  await ticket(worker,n==0)
  check(g.s.cash==before+salary+(6 if n==0 else 9),"correct bonus")
  if n==0:
   var msg=g.sim.extension_state("social").inbox.front()
   check(msg.has("exercise"),"review after mistake")
   await tap("back")
   await tap("close")
   await tap("quick:messages")
   await tap("screen/messages/open:"+str(msg.id))
   await snap("followup")
   await tap("screen/thread/later")
   await tap("back")
   await tap("back")
   await tap("quick:jobs")
 check(c.level("developer")==2 and c.record("developer").points==15,"seven perfect and one partial")
 roundtrip()
 print("Career tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

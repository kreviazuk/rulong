extends "res://tools/coast_test.gd"

# Isolated solo life. Use release entry points and real activity commands.
# Run with --headless --script res://tools/activity_rewards_test.gd -- --smoke --coast
const P="screen/passport/"
const Book=preload("res://scripts/features/passport/book.gd")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 g.sim.s.time=660
 g.sim.s.extensions.bay_passport={"day":1,"passes":3,"trial":[],"paid":[]}
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 3:await frame()
 check(g.testing and not g.sim.local and g.slots==null and g.venues.passport.enforced(g),"isolated solo life with credentials")
 g.experiences.resume(0)
 await bakery()
 await lighthouse()
 await rescue()
 await garage()
 check(Book.read_state(g.s).passes==0,"three activities used one pass each")
 check(not g.s.met.get("16",false) and g.sim.greet(16)==0,"no relationship with an absent child")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"rewards ledger survives serialization")
 if g.room>=0:g.leave_room()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Activity rewards: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func jump_to(id):
 if g.room>=0:
  g.leave_room()
  g.display("")
 f.point=f.guide.goal(f.stage.district,id)
 f.guide.frame_stop(f,id)
 f.stage.update(0.,f.point,f.heading,false,true)
 await frame()

func use_pass(key):
 for i in 3:await frame()
 var p=g.venues.passport
 check(g.page==p.PAGE and p.gate_key==key,"gate at "+key)
 if g.page!=p.PAGE:return
 await tap(P+"gate_pass")
 await frame()
 check(key in Book.read_state(g.s).trial,"pass redeemed for "+key)

func wallet():
 return [g.s.cash,g.s.pay,g.s.time,g.s.energy,Book.read_state(g.s).paid]

func bake(m):
 if m.phase=="order":m.act("patisserie:accept")
 m.act("patisserie:answer:"+m.book.order.fills[0])
 for fill in m.book.order.fills:m.act("patisserie:fill:"+fill)
 m.act("patisserie:next")
 for i in 5:m.act("patisserie:assist")
 m.act("patisserie:next")
 for i in m.book.targets().size():m.act("patisserie:assist")
 if m.book.order.change!="":
  m.act("patisserie:next")
  m.act("patisserie:agree")
 var top=m.book.order.change if m.changed else m.book.order.top
 m.act("patisserie:tool:"+top)
 m.act("patisserie:assist")
 m.act("patisserie:next")
 m.act("patisserie:submit")
 check(m.phase=="result" and m.result.ok,"customer order fulfilled")

func bakery():
 await jump_to(4)
 await tap(C+"door:4")
 await tap("site_more")
 for pg in g.site_pages(g.choices_for(4)):
  await frame()
  if g.hitboxes.any(func(h):return h[1]=="ext/bakery/patisserie"):break
  await tap("page_site:1")
 var host=g.experiences.indoor
 for step in ["idle","bad","partial","ok","repeat"]:
  await tap("ext/bakery/patisserie")
  await frame()
  check(host.kind=="patisserie","cake mounted without credentials")
  if host.kind!="patisserie":return
  var before=wallet()
  var m=host.game
  match step:
   "idle":
    for i in 230:g._process(.04)
   "bad":
    for cmd in ["accept","answer:honey","next","next","next","agree","next","submit"]:
     m.act("patisserie:"+cmd)
    check(m.phase=="result" and not m.result.ok,"failed order")
   "partial":
    check(m.act("patisserie:challenge"),"start three-order challenge")
    bake(m)
    check(m.scores==[100],"only one of three orders delivered")
   _:bake(m)
  await frame()
  if step=="ok":m.act("patisserie:home")
  host.close()
  await frame()
  if step=="ok":
   check(g.s.cash>before[0] and "patisserie" in Book.read_state(g.s).paid,"first successful cake")
  else:check(wallet()==before,"unchanged cake balance: "+step)

func guide_boat(m,partial):
 m.command("shift2" if partial else "shift0")
 m.command("skip")
 m.command("boat0")
 var state=m.s
 var boat=state.boats[state.target]
 m.adjust(boat.bearing-state.bearing,boat.distance-state.focus)
 m.watch.step(1.5)
 for beat in state.pattern:
  m.command("signal")
  m.watch.step(.6 if beat=="short" else 1.6)
  m.command("send")
 check(state.phase=="return","boat returning")
 m.watch.step(8.)
 m.command("confirm")
 if partial:
  check(state.proof.size()==1 and state.phase=="find" and m.completed.max()==0,"second boat still at sea")
  m.command("pause")
 else:check(m.completed[0]==1,"signed watch")

func lighthouse():
 await jump_to(18)
 for step in ["idle","partial","ok","repeat"]:
  g.experiences.resume(0)
  await tap(C+"beacon:island")
  await tap(C+"beacon:enter")
  if step=="idle":await use_pass("beacon")
  await frame()
  var host=g.experiences.outdoor
  check(host.key=="beacon","lighthouse mounted")
  if host.key!="beacon":return
  var before=wallet()
  var m=host.game
  if step=="idle":
   for i in 230:g._process(.04)
  else:guide_boat(m,step=="partial")
  await frame()
  m.command("exit")
  await frame()
  if step=="ok":
   check(g.s.cash>before[0] and "beacon" in Book.read_state(g.s).paid,"first successful shift")
  else:check(wallet()==before,"unchanged lighthouse balance: "+step)

func rescue():
 await jump_to(27)
 await tap(C+"quay:27")
 await frame()
 var l=g.venues.lights
 await tap(l.C+"rescue:desk")
 await use_pass("rescue")
 check(l.quay_id==27 and l.outings.berth.game!=null,"pass restores rescue pier")
 if l.outings.berth.game:
  var before=wallet()
  for i in 230:g._process(.04)
  g.back()
  await frame()
  check(not l.outings.berth.game and before==wallet(),"no payment at rescue desk")
 if l.opened:l.street(g)
 await frame()

func garage():
 await jump_to(7)
 await tap(C+"door:7")
 await tap("visit_map")
 var host=g.experiences.indoor
 for repair in [false,true]:
  await tap("screen/visit/pitstop:open")
  if not repair:await use_pass("pitstop")
  await frame()
  check(host.kind=="pitstop" and g.room==7,"pass restores garage")
  if host.kind!="pitstop":return
  var before=wallet()
  var m=host.game
  var steps=["accept","wheel:0","wheel:1","wheel:2","mark","wheel:3","raise"]
  if repair:steps.append_array(["loosen","remove","fit:"+m.view.target,"tighten"])
  steps.append_array(["lower","run"])
  for op in steps:
   check(m.act("pitstop:"+op),"garage "+op)
   for i in 90:
    if not m.busy:break
    g._process(.06)
  check(m.view.phase=="result" and m.view.passed==repair,"roller inspection")
  g.back()
  await frame()
  if repair:check(g.s.cash>before[0] and "pitstop" in Book.read_state(g.s).paid,"successful repair")
  else:check(wallet()==before,"failed repair does not pay")

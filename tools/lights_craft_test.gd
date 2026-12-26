extends "res://tools/lights_roots_test.gd"

const Workshop=preload("res://scripts/features/lights/craft.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")

func show_page():
 h.open(sim,"craft",Workshop)
 h.game.draw(h)
 check(sim.valid(h.s),"workshop valid")

func reload_page():
 var s=JSON.parse_string(JSON.stringify(h.s))
 check(sim.valid(s),"real JSON save")
 sim.s=s
 show_page()

func choose(op,v=null):
 if not press(op,v):return false
 for b in h.game.hot:check(Desk.FIELD.encloses(b[0]),"on screen")
 return check(sim.valid(JSON.parse_string(JSON.stringify(h.s))),"after "+op)

func drag_to(x,y):
 h.event("down",Vector2(301,y))
 h.event("move",Vector2(x,y))
 h.event("up",Vector2(x,y))
 h.game.draw(h)
 check(sim.valid(h.s),"drag")

func ceramic():
 fresh()
 check(Workshop.valid({},sim.s),"old save")
 show_page()
 for i in 3:
  var cash=h.s.cash
  var clock=h.s.time
  choose("shape",i)
  choose("begin")
  h.game.act(h,"begin")
  check(h.s.cash==cash-3 and h.s.time==clock+25,"one payment")
  choose("trim")
  check(not h.data.active.stage,"cannot trim blank clay")
  for j in 5:
   drag_to(304+Workshop.RADII[i][j],153+j*44)
   check(Workshop.precision(h.data.active)>=j+1,"mold clay")
  choose("trim")
  choose("glaze",i)
  choose("reshape")
  check(h.data.active.glaze==-1,"clear old glaze")
  choose("trim")
  choose("fire")
  check(h.data.active.stage==1,"needs glaze")
  choose("glaze",i)
  choose("fire")
  for f in 4:h.step(.05)
  reload_page()
  var temp=h.data.active.heat
  for f in 19:h.step(.05)
  check(h.data.active.heat==temp,"frozen kiln")
  choose("resume")
  choose("lift")
  h.game.act(h,"lift")
  check(h.data.clay[i]==1 and h.data.earned==3*(i+1) and h.data.last[1]==i,"ceramic award")
  reload_page()
 choose("shape",1)
 choose("begin")
 for j in 3:drag_to(304-Workshop.RADII[1][j],153+j*44)
 choose("trim")
 choose("glaze",2)
 choose("fire")
 choose("lift")
 check(h.data.tickets==10,"uneven heat gets fewer tickets")

func rail():
 fresh()
 show_page()
 choose("tab",1)
 choose("begin")
 check(h.s.time==510 and h.data.active.stop==1,"train starts")
 choose("doors")
 choose("gear",1)
 for i in 83:h.step(.05)
 check(h.data.active.speed==33.,"cruising")
 h.game.suspend()
 var x=h.data.active.x
 for i in 8:h.step(.05)
 check(x==h.data.active.x,"suspend")
 h.game.draw(h)
 choose("resume")
 choose("tab",3)
 choose("tab",1)
 choose("resume")
 reload_page()
 check(is_equal_approx(h.data.active.x,x),"resume journey")
 choose("resume")
 for j in 3:
  var a=h.data.active
  if j:choose("gear",1)
  for i in 260:
   if Workshop.DIST[a.stop]-a.x<=a.speed*a.speed/52.+.8:break
   h.step(.05)
  choose("gear",0)
  for i in 36:h.step(.05)
  check(Workshop.in_zone(a),"at platform")
  choose("doors")
  if j<2:
   h.game.act(h,"doors")
   check(h.data.active.stop==j+2,"transfer once")
 check(h.data.rail==1 and h.data.best==3 and h.data.earned==3,"all stops")
 choose("begin")
 choose("gear",1)
 for i in 220:h.step(.05)
 var a=h.data.active
 check(a.speed==0. and not Workshop.in_zone(a),"missed stop")
 choose("gear",-1)
 for i in 87:h.step(.05)
 choose("gear",0)
 for i in 20:h.step(.05)
 choose("doors")
 check(a.stop==2,"reverse back into station")
 check(h.game.back(h) and h.game.paused,"pause")
 h.game.draw(h)
 choose("quit")
 check(h.data.rail==1 and not h.data.active,"quit no reward")

func dig():
 choose("tab",3)
 choose("begin")
 choose("nudge",0)
 for i in 3:
  drag_to(Workshop.PILES[i],319)
  choose("scoop",false)
  check(h.data.active.full,"filled")
  if i==0:
   reload_page()
   choose("resume")
  drag_to(504,189)
  choose("scoop",true)
  h.game.act(h,"scoop",true)
 check(not h.data.active,"three loads")

func toys():
 fresh()
 show_page()
 choose("tab",2)
 choose("spin")
 check(h.data.turns==0,"need tickets")
 for i in 12:
  if h.data.tickets<2:dig()
  choose("tab",2)
  var before=h.data.tickets
  choose("spin")
  check(h.data.turns==1 and h.data.tickets==before-2,"spend two tickets")
  reload_page()
  choose("tab",2)
  choose("spin")
  choose("spin")
  var prize=int(h.data.prize)
  check(prize>=0 and h.data.shelf.size()==i+1,"unique figurine")
  h.game.act(h,"spin")
  check(h.data.tickets==before-2,"prize shown once")
  reload_page()
  check(h.data.prize==prize,"resume unopened capsule")
  choose("shelf")
  choose("inspect",prize)
  check(h.game.toy==prize,"shelf detail")
  choose("shelf")
 check(h.data.shelf.size()==12 and h.data.tickets==0 and h.data.earned==24,"complete set")
 N.Daily.state(sim)
 sim.s.day+=120
 check(Legacy.inherit_home(sim),"new generation")
 reload_page()
 choose("tab",2)
 for i in 12:choose("inspect",i)
 check(h.data.shelf.size()==12,"family shelf")

func guards():
 fresh()
 show_page()
 sim.s.cash=0
 choose("begin")
 check(not h.data.active,"insufficient cash")
 sim.s.cash=100
 sim.s.time=1430
 choose("begin")
 check(h.s.time==1430 and h.s.cash==100,"too late")
 sim.s.time=480
 check(Walk.begin(sim,1,17,""),"active walk")
 choose("begin")
 check(not h.data.active,"cannot abandon outing")
 Walk.cancel(sim)
 for key in h.data:
  var b=h.data.duplicate(true)
  b[key]=null
  check(not Workshop.valid(b,h.s),"invalid field "+key)
 for i in [0,1,3]:
  choose("tab",i)
  choose("begin")
  for key in h.data.active:
   var b=h.data.duplicate(true)
   b.active[key]=null
   check(not Workshop.valid(b,h.s),"invalid active field "+key)
  check(h.game.back(h),"pause")
  h.game.draw(h)
  choose("quit")
 var b=h.data.duplicate(true)
 b.tickets=4
 check(not Workshop.valid(b,h.s),"unearned tickets")
 b=h.data.duplicate(true)
 b.shelf=[1,1]
 b.earned=4
 b.rail=2
 check(not Workshop.valid(b,h.s),"duplicate figurines")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 ceramic()
 rail()
 toys()
 guards()
 print("Pier Workshop: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

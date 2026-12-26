extends "res://tools/lights_vitality_test.gd"

var w

func start(k,hired=false):
 fresh()
 if hired:sim.hire(k)
 tap(UI.tab_at(4))
 tap(UI.job_at(Work.KEYS.find(k)))
 w=h.game.on_duty
 check(w.mode=="lobby" and h.game.key==k,"job picker "+k)

func drag(from,via,to):
 h.event("down",from)
 h.event("move",via)
 h.game.draw(h)
 h.event("up",to)

func pour():
 var p=w.ACTION.get_center()
 h.event("down",p)
 for i in 120:
  if w.fill>=w.target-2:break
  h.step(.04)
 h.game.draw(h)
 h.event("up",p)

func ride():
 var start_cell=w.car
 var seen={}
 seen[start_cell]=[start_cell]
 var cells=[start_cell]
 while not cells.is_empty():
  var i=cells.pop_front()
  if i==w.dest:break
  for j in 12:
   if not w.neighbor(i,j) or seen.has(j):continue
   seen[j]=seen[i]+[j]
   cells.append(j)
 if not check(seen.has(w.dest) and seen[w.dest].size()==w.par+1,"possible route"):return
 h.event("down",w.node(start_cell))
 var end=w.node(w.dest)
 for i in seen[w.dest]:
  h.event("move",w.node(i))
 h.event("up",end)

func key_card():
 for i in 2:
  var p=w.dial(i).get_center()
  var target=p+Vector2(0,53*(int(w.room[i])-w.goal[i]))
  if p!=target:drag(p,target,target)
 check(w.room==w.goal,"dial code")
 tap(w.ACTION)

func wire():
 var list=w.circuit
 var old=w.stage
 for j in list.size():
  var cell=list[j]
  var prev=3 if not j else w.DELTA.find(list[j-1]-cell)
  var next=1 if j==list.size()-1 else w.DELTA.find(list[j+1]-cell)
  var answer=(1<<prev)|(1<<next)
  for i in 4:
   if w.tiles[cell]==answer:break
   var point=w.node(cell)
   h.event("down",point)
   h.event("up",point)
   if w.stage!=old:return

func solve():
 for i in 3:
  h.game.draw(h)
  match w.job:
   "barista":pour()
   "cashier":drag(w.ITEM,Vector2(w.BEAM,237),w.bag(w.product%2).get_center())
   "taxi":ride()
   "hotel":key_card()
   "developer":wire()
  if not check(w.stage==i+1,"completed round "+str([w.job,w.variant,i])):return false
  check(sim.valid(sim.s),"valid state")
 h.game.draw(h)
 return check(w.mode=="done" and w.stars.size()==3,"all three tasks")

func practice():
 for k in Work.KEYS:
  start(k)
  for n in 6:
   sim.s.day=n+1
   var before=sim.s.duplicate(true)
   tap(UI.LEFT)
   if not check(w.mode=="play" and not w.paid,"practice open"):return
   if not solve():return
   check(sim.s==before and w.receipt.is_empty() and w.stars.count(true)==3,"perfect rehearsal for "+k)
   tap(w.RETURN)
  tap(UI.RIGHT)
  check(h.game.tab==1,"cannot earn before hired")

func shifts():
 for k in Work.KEYS:
  start(k,true)
  tap(UI.tab_at(2))
  tap(UI.LEFT)
  tap(UI.tab_at(4))
  var o=Work.read(sim.s,k)
  var base=sim.careers.base(k)
  for n in 2:
   var cash=sim.s.cash
   var energy=sim.s.energy
   var before=sim.s.time
   var points=o.score
   tap(UI.RIGHT)
   if not check(w.paid and w.mode=="play","start paid"):return
   if not solve():return
   check(w.receipt.get("wage",0)==base+9 and sim.s.cash==cash+base+9,"payroll")
   check(w.progress>0 and o.score==points+w.progress and o.shifts==n+1,"real project shift")
   check(sim.s.energy==energy-18 and sim.s.time==before+180 and sim.s.shift==n+1,"shared clock and shift cap")
   check(w.receipt.promoted==(n==1) and sim.careers.level(k)==n,"promotion")
   check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"json round trip")
   var snapshot=sim.s.duplicate(true)
   w.complete(h)
   tap(w.EXIT)
   check(snapshot==sim.s,"no repeated pay")
   tap(w.RETURN)
   if not n:
    tap(UI.tab_at(2))
    tap(UI.LEFT)
    tap(UI.tab_at(4))
  tap(UI.RIGHT)
  check(w.mode=="lobby" and sim.s.shift==2,"shared daily cap")
  tap(UI.tab_at(2))
  tap(UI.LEFT)
  check(o.rank==1 and o.wins==1,"project raise earned")
  day()
  tap(UI.tab_at(4))
  tap(UI.RIGHT)
  tap(w.EXIT)
  check(w.mode=="leave","confirm exit")
  tap(w.STAY)
  check(w.mode=="play","continue after back")
  check(h.game.back(h) and w.mode=="leave","hardware back")
  tap(w.QUIT)
  check(w.mode=="lobby" and sim.s.shift==0,"abandon without changing payroll")

func mistakes():
 start("barista",true)
 var o=Work.read(sim.s,"barista")
 o.team=50
 tap(UI.RIGHT)
 for i in 2:
  h.event("down",w.ACTION.get_center())
  for t in 79:h.step(.05)
  h.event("up",Vector2.ZERO)
  check(w.assisted and not w.fill and w.first==(i==0),"teammate covers one spill")
 if not solve():return
 check(w.receipt.correct==2 and w.receipt.bonus==6 and sim.greet(Work.PEOPLE[w.job][1])>0,"missed pour")
 start("cashier",true)
 tap(UI.RIGHT)
 var end=w.bag(0).get_center()
 drag(w.ITEM,Vector2(320,135),end)
 check(not w.scanned and w.stage==0 and not w.first,"move through scanner")
 drag(w.ITEM,Vector2(318,237),w.bag(1-w.product%2).get_center())
 check(w.stage==0,"wrong bag")
 h.event("down",w.ITEM)
 h.event("move",Vector2(345,237))
 h.event("cancel",Vector2.ZERO)
 check(not w.held and not w.scanned and w.pos==w.ITEM,"lost pointer")
 start("hotel",true)
 tap(UI.RIGHT)
 var code=w.room.duplicate()
 var p=w.dial(0).get_center()
 h.event("down",p)
 h.event("move",p+Vector2(0,66))
 h.event("cancel",Vector2.ZERO)
 check(code==w.room,"canceled swipe")
 tap(w.ACTION)
 check(w.stage==0 and not w.first,"wrong card")
 start("taxi",true)
 tap(UI.RIGHT)
 var at=w.car
 h.event("down",w.node(w.dest))
 h.event("up",w.node(w.dest))
 check(w.car==at,"no jumping blocks")
 start("developer",true)
 tap(UI.RIGHT)
 for j in 4:
  var tile=w.node(w.circuit[0])
  h.event("down",tile)
  h.event("up",tile)
 if not solve():return
 check(w.receipt.correct==2,"turn budget affects quality")

func restrictions():
 start("developer",true)
 sim.s.time=1201
 tap(UI.RIGHT)
 check(w.mode=="lobby","late start")
 tap(UI.LEFT)
 check(w.mode=="play" and not w.paid,"practice after hours")
 tap(w.EXIT)
 tap(w.QUIT)
 sim.s.time=620
 sim.s.energy=17
 tap(UI.RIGHT)
 check(w.mode=="lobby","too tired")
 sim.s.energy=90
 tap(UI.RIGHT)
 sim.careers.finish(sim,"developer",3,3)
 var s=sim.s.duplicate(true)
 if not solve():return
 check(w.receipt.is_empty() and sim.s==s,"stale shift rejected")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 practice()
 shifts()
 mistakes()
 restrictions()
 print("On Shift: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

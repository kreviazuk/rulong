extends "res://tools/lights_visits_test.gd"

const M=preload("res://scripts/features/lights/moving.gd")
const OpenHouse=preload("res://scripts/features/lights/open_house.gd")

func show_page(sim):
 h.open(sim,"moving",M)
 h.action=func(kind,id):jump.append([kind,id])
 h.ui=NullCanvas.new()
 h.game.draw(h)

func press(op,v=null):
 for b in h.game.hot:
  if b[1]==op and v==b[2]:
   check(Rect2(0,0,1000,450).encloses(b[0]),"button bounds")
   click(b[0].get_center().x,b[0].get_center().y)
   return true
 return check(false,"missing "+str([op,v]))

func load_van():
 var o=h.data.offer
 for i in 3:
  var pos=M.LOADS[o.van][i]
  press("take",i)
  if pos>=12:press("turn")
  press("cell",pos%12)
  check(o.items[i]==pos,"cargo packed")

func hands_on():
 for board_id in M.LOADS.size():
  var sim=fresh()
  var s=sim.s
  check(M.read(s).is_empty(),"opt in")
  show_page(sim)
  var d=h.data
  var o=d.offer
  o.van=board_id
  var who=int(o.who)
  check(M.spaces(board_id).size()==9 and M.fits(board_id,M.LOADS[board_id]),"every van solvable")
  valid(sim,"open")
  press("pick",0)
  press("hint")
  press("move")
  check(d.log.is_empty(),"cannot move before loading")
  var time=s.time
  var cash=s.cash
  var r=M.person(s,who)
  var money=r.money
  var friend=sim.greet(who)
  load_van()
  press("cell",M.LOADS[board_id][0]%12)
  check(o.items[0]==-1 and o.items[1]>=0,"unload one piece")
  press("reset")
  check(o.items==[-1,-1,-1],"start again")
  press("today")
  press("pick",board_id%2)
  load_van()
  valid(sim,"packed")
  show_page(sim)
  check(h.game.tab==1,"resume packing")
  var next=M.target(o)
  press("move")
  var gained=6 if o.pick==0 else 4
  check(s.time==time+35 and s.cash==cash and sim.greet(who)==friend+gained,"time and friendship")
  check(r.home==next and r.money==money-M.RATE[next]+10,"new address and moving costs")
  check(d.log.size()==1 and d.offer.is_empty() and d.log[0][5],"keys handed over once")
  check(not M.settle(sim,d,true) and r.home==next and s.time==time+35,"no duplicate reward")
  valid(sim,"moved")
  press("visit")
  check(jump.back()==["visits",who],"open social page")
  var reason=Visits.check_action(sim,who,"visit")
  if reason=="":
   Visits.interact(sim,who,"visit")
   h.open(sim,"calls",OpenHouse)
   check(M.R.HOMES[next] in h.game.place,"visit the new home")
   valid(sim,"visit")

func autonomous():
 var sim=fresh()
 show_page(sim)
 var d=h.data
 var s=sim.s
 var r=M.R.world(s)
 var o=d.offer
 var id=int(o.who)
 var cash=s.cash
 var before=sim.greet(id)
 sim.sleep_at(3)
 check(M.person(s,id).home==o.want and d.log.size()==1 and not d.log[0][5],"overnight relocation")
 check(sim.greet(id)==before and s.cash<=cash,"no unsolicited friendship or pay")
 var frozen=d.duplicate(true)
 M.overnight(sim)
 check(frozen==d,"one proposal per day")
 r.on=false
 sim.sleep_at(3)
 check(frozen==d and M.notice(s)=="","schedules paused")
 r.on=true
 M.resume(sim)
 check(d.day==s.day and d.log==frozen.log,"no backlog")
 for day in 32:
  sim.sleep_at(3)
  valid(sim,"day "+str(day))
  check(d.log.size()<=M.LIMIT,"bounded records")
 show_page(sim)
 press("log")
 if d.log.size()>4:
  press("select",4)
  check(h.game.page==1,"second page")
  press("select",3)
  check(h.game.page==0,"last page")

func reservations():
 var sim=fresh()
 show_page(sim)
 var d=h.data
 var o=d.offer
 var s=sim.s
 var id=int(o.who)
 press("pick",0)
 load_van()
 var r=M.person(s,id)
 var snapshot=r.duplicate()
 s.extensions.first_date={"active":{"who":id,"step":"booked","day":s.day}}
 check(not M.settle(sim,d,true) and not M.settle(sim,d,false),"date protected")
 s.extensions.erase("first_date")
 var family=sim.extension_state("neighborhood")
 family.family={"who":id}
 check(not M.settle(sim,d,true),"family protected")
 family.erase("family")
 r.money=0
 check(not M.settle(sim,d,true),"falling budget")
 r.money=snapshot.money
 sim.Lights.Calls.begin(sim,id,false)
 check(not M.settle(sim,d,true) and snapshot==r,"no moving while hosting")
 s.extensions.lights.erase("calls")
 sim.advance(1410-int(s.time))
 check(not M.settle(sim,d,true),"too late to help")
 check(M.settle(sim,d,false),"hire movers instead")

func corrupt():
 var sim=fresh()
 show_page(sim)
 var d=h.data
 for key in d:
  var j=d.duplicate(true)
  j.erase(key)
  check(not M.valid(j,sim.s),"missing "+key)
 for key in d.offer:
  for v in [null,[],{},-9,777,2.5,true]:
   var j=d.duplicate(true)
   j.offer[key]=v
   check(not M.valid(j,sim.s),"invalid "+str([key,v]))
 for row in [[1,16,0,3,41,false],[1,2,0,0,18,false],[1,2,0,3,41,true],[1,2,0]]:
  var j=d.duplicate(true)
  j.log=[row]
  check(not M.valid(j,sim.s),"bad log")
 var j=d.duplicate(true)
 j.offer.pick=1
 j.offer.items=[0,0,0]
 check(not M.valid(j,sim.s),"overlap")

func resume_van():
 var sim=fresh()
 show_page(sim)
 press("pick",0)
 var pos=M.LOADS[h.data.offer.van][0]
 if pos>=12:press("turn")
 press("cell",pos%12)
 sim.s=JSON.parse_string(JSON.stringify(sim.s))
 show_page(sim)
 check(h.game.item==1,"resume at the next unpacked piece after loading JSON")
 var d=h.data
 check(not M.settle(sim,d,true),"partial load cannot earn a reward")
 if d.offer.is_empty():return
 for i in [1,2]:
  var dest=M.LOADS[d.offer.van][i]
  if dest>=12:press("turn")
  press("cell",dest%12)
 check(M.settle(sim,d,true) and sim.valid(sim.s),"pack and finish after reload")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 hands_on()
 resume_van()
 autonomous()
 reservations()
 corrupt()
 print("Moving day: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

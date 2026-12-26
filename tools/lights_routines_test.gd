extends "res://tools/lights_together_test.gd"
const Schedule=preload("res://scripts/features/lights/routines.gd")
const Town=Life.Lights.Town
var page=Desk.new()
var opened=""

func open_book():
 page=Desk.new()
 page.open(sim,"routines",Schedule)
 page.ui=Canvas.new()
 page.action=func(action,k):opened=action+" "+k

func hit(op,v=null):
 page.game.draw(page)
 for b in page.game.hot:
  if b[1]!=op or b[2]!=v:continue
  check(Rect2(0,0,1000,450).encloses(b[0]),"button fits "+op)
  page.event("down",b[0].get_center())
  page.event("up",b[0].get_center())
  return true
 return check(false,"button present "+op+" "+str(v))

func agenda(k):
 return Schedule.row_for(sim.s,k).agenda

func register(k,focus):
 page.game.who=k
 var row=page.game.ensure(page)
 row.agenda.fill(focus)
 return row

func configure():
 reset_house()
 command("select",KID)
 open_book()
 check(page.game.who==KID and page.data.is_empty(),"selected child and optional data")
 hit("journal")
 hit("journal")
 hit("suggest")
 hit("apply")
 check(agenda(KID).size()==12,"two separate calendars")
 hit("day",false)
 for index in 6:
  hit("slot",index)
  hit("focus",index)
  check(agenda(KID)[index]==index,"weekday choice")
 var before=agenda(KID).duplicate()
 hit("day",true)
 hit("suggest")
 hit("suggest")
 check(agenda(KID)==before,"cancel leaves schedule untouched")
 hit("slot",5)
 hit("focus",8)
 check(agenda(KID)[11]==8 and agenda(KID)[5]==5,"weekend only")
 hit("auto")
 check(h.data.actors[KID].free,"direct auto control")
 hit("follow")
 check(opened=="routine_follow "+KID,"camera shortcut")
 hit("member",PARTNER)
 hit("day",false)
 hit("suggest")
 hit("apply")
 check(agenda(PARTNER)!=agenda(KID),"individual presets")
 var data=page.data.duplicate(true)
 restart()
 check(Schedule.read(sim.s)==JSON.parse_string(JSON.stringify(data)),"agenda survives reload")

func home_time():
 reset_house()
 open_book()
 var r=h.data.actors[KID]
 h.data.actors[PARTNER].free=false
 h.data.actors[PARTNER].needs=House.DEFAULTS.duplicate()
 r.free=true
 r.needs=[97,96,92,95,95,45]
 var row=register(KID,2)
 var time=Schedule.period(sim)
 world.auto(h,KID)
 if not check(not r.queue.is_empty(),"child makes a choice"):return
 check(r.queue.front()[1] in Schedule.OPS[2],"age appropriate activity")
 check(world.motive[KID].contains("Create"),"visible motive")
 check(drain(KID),"uninterrupted scheduled task")
 check(row.wins==1 and Schedule.due(sim.s,KID,time)==0,"finished plan once")
 if not page.data.log.is_empty():check(not page.data.log[0][4],"at home")
 var before=r.needs.duplicate()
 Schedule.finished(h,KID,"13")
 check(before==r.needs and row.wins==1,"same slot cannot be farmed")
 check(sim.valid(sim.s),"saved after live task")
 reset_house()
 open_book()
 register(KID,3)
 var x=h.data.actors[KID]
 x.free=true
 x.needs[1]=5
 world.auto(h,KID)
 check(not x.queue.is_empty() and x.queue.front()[1] in world.PRIORITIES[1],"urgent energy comes first")
 var keep=x.queue.duplicate(true)
 world.auto(h,KID)
 check(x.queue==keep,"no double queue")

func away_time():
 reset_house()
 open_book()
 var r=h.data.actors[KID]
 r.free=true
 var row=register(KID,2)
 var p=register(PARTNER,7)
 register("me",3)
 var funds=[sim.s.cash,sim.s.bank,sim.s.meals,sim.s.shift]
 var initial=sim.s.duplicate(true)
 sim.advance(1140-int(sim.s.time))
 var other=Life.new(false)
 other.s.merge(initial,true)
 for minutes in [600,780,900,1020,1140]:
  if minutes>other.s.time:other.advance(minutes-int(other.s.time))
 check(Schedule.read(other.s)==page.data,"large and small advances agree")
 check(row.wins>=3 and row.stamp==int(sim.s.day)*6,"child followed afternoon agenda")
 check(p.stamp==int(sim.s.day)*6,"partner made independent decisions")
 check(page.data.people.me.stamp==0,"no autonomous away player")
 check(funds==[sim.s.cash,sim.s.bank,sim.s.meals,sim.s.shift],"no expenses or wages")
 check(page.data.log.size()==10 and page.data.log.all(func(entry):return entry[4]),"two people five slots")
 var before=page.data.duplicate(true)
 var needs=r.needs.duplicate()
 Town.household(sim,Town.read(sim.s),5)
 check(page.data==before and needs==r.needs,"no duplicate time block")
 hit("journal")
 hit("page",1)
 hit("page",2)
 hit("page",1)
 hit("journal")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"away journal reload")
 reset_house()
 open_book()
 register(KID,7)
 register(PARTNER,8)
 check(world.queue(h,PARTNER,1,"1"),"manual order first")
 var keep=h.data.actors[PARTNER].queue.duplicate(true)
 sim.advance(660)
 check(page.data.log.is_empty() and h.data.actors[PARTNER].queue==keep,"manual or queued members skipped")
 reset_house()
 open_book()
 register(PARTNER,4)
 var team=h.data.actors[PARTNER]
 team.needs[1]=8
 Town.person(Town.read(sim.s),20).action=0
 Town.household(sim,Town.read(sim.s),2)
 check(team.needs[1]>8 and page.data.log[0][3]==0,"rest first")
 team.needs[1]=95
 Town.person(Town.read(sim.s),20).action=1
 Town.household(sim,Town.read(sim.s),3)
 check(page.data.log[0][5]=="went to work","work first")

func calendar():
 reset_house()
 open_book()
 var row=register(KID,1)
 for n in 6:row.agenda[6+n]=3
 var a=sim.s.duplicate(true)
 for d in range(1,22):
  a.day=d
  for slot in 6:
   check(Schedule.due(a,KID,slot)==(1 if (d-1)%7<5 else 3),"weekday selection")
   check(Schedule.stamp(a,slot)==6*(d-1)+slot+1,"unique period")
 var member=world.members[KID]
 for n in range(1,9):
  for years in [4,6,12,18,25]:
   member.age=years
   var effects=Schedule.away(sim,KID,member,h.data.actors[KID],n)
   if years<Schedule.MIN_AGE[n]:check(effects.is_empty(),"age restriction")
   else:check(effects.size()==4 and effects[0].length()<76,"activity and effects")
 for n in 48:
  sim.s.day+=1
  Schedule.save_note(sim,KID,1,"drawing a map",true,2)
 check(page.data.log.size()==Schedule.LIMIT and Schedule.valid(page.data,sim.s),"bounded journal")

func invalid_schedule():
 reset_house()
 open_book()
 register(KID,2)
 Schedule.save_note(sim,KID,1,"day at school",true,0)
 for field in ["agenda","wins","stamp"]:
  for bad in [null,-1,1000000000,2.5,"1",{},false]:
   var copy=page.data.duplicate(true)
   copy.people[KID][field]=bad
   check(not Schedule.valid(copy,sim.s),"reject invalid "+field)
 for i in 12:
  for value in [9,-1,2.5,"3",null]:
   var copy=page.data.duplicate(true)
   copy.people[KID].agenda[i]=value
   check(not Schedule.valid(copy,sim.s),"bad activity")
 for i in 6:
  var copy=page.data.duplicate(true)
  copy.log[0][i]=null
  check(not Schedule.valid(copy,sim.s),"bad journal cell")
 check(not Schedule.valid({"people":{},"log":[],"id":6},sim.s),"closed shape")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 if party():
  configure()
  home_time()
  away_time()
  calendar()
  invalid_schedule()
 print("Daily routines: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

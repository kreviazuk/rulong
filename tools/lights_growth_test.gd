extends "res://tools/lights_family_test.gd"

# No disk or network. The inherited fixture actually dates, rents and marries.
const Business=preload("res://scripts/features/lights/business.gd")

class Surface extends NullCanvas:
 func draw_texture_rect_region(_a,_b,_c):pass

func press(pos):
 if pos is Rect2:pos=pos.get_center()
 tap(pos.x,pos.y)

func new_life():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo profile")
 h.ui=Surface.new()

func after_json():
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"full state roundtrip")
 sim.s.extensions=copy.extensions
 h.open(sim,h.key,Kids if h.key=="kids" else Business)
 h.game.draw(h)

func family_time():
 new_life()
 solo()
 if not couple():return
 h.open(sim,"kids",Kids)
 tap(790,42)
 tap(700,196)
 confirm(700,267)
 day()
 day()
 confirm(700,305)
 var born=N.family(sim.s).born
 check(N.finish(sim,20,"play"),"play at apartment")
 var invalid=Kids.initial()
 invalid.first=Kids.record("Sky",born)
 invalid.first.away=true
 check(not Kids.valid(invalid,sim.s),"infant cannot move away")
 check(N.child_bond(sim.s)==5 and Kids.bond(sim.s,"Sky")==5,"care reflected")
 check(Kids.add_bond(sim.s,"Imaginary",5)==0,"unknown child rejected")
 var sequences=[]
 for i in 8:
  var expected=[0,1,3,6,12,15,18,22][i]
  sim.s.day=born+expected*2
  sim.s.time=480
  check(N.child_age(sim.s)==expected,"uncapped age "+str(i))
  if expected==18:
   confirm(847,304)
   check(h.data.first.away and N.child_at_home(sim.s)==N.Climate.weekend(sim.s.day),"moves away")
   var day_copy=sim.s.duplicate(true)
   for j in 7:
    day_copy.day+=1
    var home=N.Climate.weekend(day_copy.day)
    check(Kids.at_home(day_copy,Kids.profiles(day_copy)[0])==home and N.child_at_home(day_copy)==home,"weekend "+str(j))
   after_json()
   confirm(839,306)
   check(N.child_at_home(sim.s) and not h.data.first.away,"moved back")
  after_json()
  var prev=Kids.bond(sim.s,"Sky")
  tap(609,368)
  var a=h.game.outing
  if not check(a!=null and a.stage==i,"start activity "+str(i)):return
  if i<4:
   press(a.option((a.sequence[0]+1)%3))
   check(a.phase==0,"mistake does not advance")
   for next in a.sequence:press(a.option(next))
  else:
   press(a.option(i%2))
  check(a.result!="" and sim.s.time==500,"activity cost")
  check(Kids.bond(sim.s,"Sky")==prev+5 and N.child_bond(sim.s)==prev+5,"shared bond")
  tap(884,122)
  tap(585,369)
  check(h.game.outing.journal_only,"no repeat reward")
  tap(884,122)
  lesson(i%3)
  check(N.child_bond(sim.s)==prev+10 and Kids.bond(sim.s,"Sky")==prev+10,"lesson + care")
  check(h.data.first.diary.turns.size()==i+1,"journal entries")
  for j in 3:
   var task=Kids.Days.TASKS[i][j]
   check(task.size()==3 and not task in sequences,"age specific sequence")
   sequences.append(task)
 var diary=h.data.first.diary
 check(Kids.Days.score(h.data.first)>55 and diary.courage>0,"progress")
 check(Kids.pay_for(h.data.first,22,0)>8,"professional growth")
 var bad=h.data.duplicate(true)
 bad.first.diary.care=101
 check(not Kids.valid(bad,sim.s),"invalid extra care")
 bad=h.data.duplicate(true)
 bad.first.diary.turns[1][0]=bad.first.diary.turns[0][0]
 check(not Kids.valid(bad,sim.s),"invalid story chronology")
 bad=h.data.duplicate(true)
 bad.heir="Other kid"
 check(not Kids.valid(bad,sim.s),"unknown heir")
 check(Kids.add_bond(sim.s,"Sky",77)==15 and Kids.bond(sim.s,"Sky")==100,"bond limit")
 check(Kids.add_bond(sim.s,"Sky",1)==0,"full")
 tap(790,42)
 confirm(700,351)
 day()
 day()
 tap(790,42)
 confirm(700,305)
 var next=Kids.profiles(sim.s)[2].name
 check(Kids.add_bond(sim.s,next,9)==9 and Kids.bond(sim.s,next)==9,"twins")
 check(Legacy.blocked(sim.s)!="","all children must mature")
 sim.s.day+=130
 after_json()
 tap(393,376)
 tap(642,305)
 check(h.game.ask=="heir","nominate new child")
 tap(351,294)
 check(Legacy.heir(sim.s)=="Sky","cancel")
 confirm(653,306)
 check(Legacy.heir(sim.s)==next,"younger heir")
 tap(609,368)
 tap(620,255)
 tap(884,122)
 after_json()
 h.open(sim,"business",Business)
 sim.s.cash=1000
 tap(555,35)
 tap(658,382)
 tap(633,294)
 tap(240,32)
 tap(101,151)
 tap(748,369)
 var before=sim.s.cash
 check(Legacy.inherit_home(sim),"inherited")
 var old=N.Daily.read(sim.s).archive.back()
 check(N.Daily.name_of(sim.s)==next,"new name")
 check(old.heir==next and next in old.memories.estate.story,"last story")
 check(old.memories.lights.kids.first.diary.turns.size()==8,"childhood saved")
 var data=sim.s.extensions.lights.business
 check(data.stores.size()==1 and data.rentals.size()==1 and sim.s.cash==before,"estate passed on")
 h.open(sim,"kids",Kids)
 tap(913,42)
 tap(695,216)
 check(h.game.ancestor==0,"inspect legacy")
 tap(732,379)
 check(h.game.ancestor<0,"close legacy")
 after_json()

func jobs():
 new_life()
 h.open(sim,"business",Business)
 for i in 3:
  var j=Business.Craft.JOBS[i]
  tap(80,35)
  tap(86+157*(j/6),101)
  press(Business.UI.card(j%6).get_center())
  check(h.game.job==j,"choose career")
  tap(612,273)
  if not check(h.game.mode=="craft","field work"):return
  var a=h.game.craft
  var pay=h.game.wage(h)
  var cash=sim.s.cash
  var t=sim.s.time
  if i==0:
   for k in 3:
    for frame in 120:
     h.step(.016)
     if absf(a.heat()-a.OVEN[k])<.05:break
    tap(822,356)
  if i==1:
   tap(40,121)
   tap(822,356)
   check(a.round_index==0,"photo not framed")
   for k in 3:
    h.step(.05)
    h.event("down",Vector2(159,175))
    h.event("move",a.focus)
    h.event("up",a.focus)
    tap(822,356)
  if i==2:
   tap(822,356)
   check(a.wrong==1,"bad gears")
   h.event("down",a.socket(2))
   h.event("cancel",a.socket(0))
   check(a.selected<0,"cancelled gear drag")
   for k in 3:
    var from=a.arr.find(k)
    if from==k:continue
    h.event("down",a.socket(from))
    h.event("move",a.socket(k))
    h.event("up",a.socket(k))
   tap(822,356)
  check(a.done and a.bonus()>=11,"hands-on grade "+str(i))
  check(h.game.mode=="result" and sim.s.cash==cash+pay+a.bonus(),"once only wages")
  check(sim.s.time==t+75 and h.data.xp[j]==1,"shared job limit")
  tap(822,356)
  check(sim.s.cash==cash+pay+a.bonus() and h.game.blocked(h)!="","no double pay")
  after_json()
  day()

func properties():
 new_life()
 sim.s.cash=6000
 day()
 check(sim.s.extensions.get("lights",{}).get("business",{}).is_empty(),"no automatic enrollment")
 h.open(sim,"business",Business)
 tap(558,34)
 for i in 3:
  tap(148,124+i*116)
  var cost=Business.Flats.ROOMS[i][1]
  var cash=sim.s.cash
  tap(676,366)
  tap(311,294)
  check(sim.s.cash==cash,"cancel investment")
  tap(676,366)
  tap(610,297)
  check(sim.s.cash==cash-cost,"invest")
  tap(522,372)
  tap(633,297)
  check(sim.s.cash==cash-cost-80,"upgrade")
  tap(419+i*213,261)
  check(h.data.rentals[str(i)].rate==i,"set room price")
 after_json()
 var before=sim.s.bank
 var target=0
 for key in h.data.rentals:
  target+=Business.Flats.quote(h.data.rentals[key],int(key),sim.s.day+1)
 day()
 check(sim.s.bank==before+target and target>=17,"rents")
 Business.overnight(sim)
 check(sim.s.bank==before+target,"no duplicate income")
 tap(555,32)
 tap(820,365)
 tap(619,293)
 check(h.data.rentals.size()==2,"sell")
 var broken=h.data.duplicate(true)
 broken.rentals["1"].paid=9000
 check(not Business.valid(broken,sim.s),"rent sanity")
 tap(240,32)
 tap(101,151)
 tap(748,369)
 tap(541,364)
 var a=h.game.current(h)
 check(not a.get("delegate",false),"employee required")
 press(Business.UI.action(2).get_center())
 press(Business.UI.option(2,1).get_center())
 tap(537,367)
 check(a.delegate,"delegate on")
 day()
 check(a.day==sim.s.day and a.sold>0 and sim.s.time==480 and sim.s.energy==100,"shop automation")
 var cash=sim.s.cash
 var stock=a.stock
 Business.overnight(sim)
 tap(820,362)
 check(cash==sim.s.cash and stock==a.stock,"same day blocked")
 a.stock=1
 day()
 check(a.stock==1 and a.day<sim.s.day,"protect losses")
 press(Business.UI.action(2).get_center())
 press(Business.UI.option(2,0).get_center())
 check(not a.get("delegate",false),"worker leaves")
 broken=h.data.duplicate(true)
 broken.stores["0"].delegate=true
 check(not Business.valid(broken,sim.s),"bad worker")
 after_json()

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 family_time()
 jobs()
 properties()
 print("Lights growth: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

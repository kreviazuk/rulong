extends "res://tools/lights_family_test.gd"

const F=preload("res://scripts/features/lights/forecast.gd")
const House=preload("res://scripts/features/lights/hearth_book.gd")
const Bounds=Rect2(0,0,1000,450)

func fresh():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo game")
 check(F.read(sim.s).is_empty() and F.count(sim.s)==0,"old saves start with an empty journal")
 h.ui=NullCanvas.new()
 h.open(sim,F.KEY,F)
 h.game.draw(h)

func press(op,v=null):
 for btn in h.game.hot:
  if btn[1]==op and btn[2]==v:
   check(Bounds.encloses(btn[0]),"all forecast controls fit the playfield")
   var p=btn[0].get_center()
   tap(p.x,p.y)
   return true
 return check(false,"missing weather action "+op)

func timeline():
 fresh()
 var seen={}
 # Cover all seasons and all four rotations of the 28-day calendar.
 for n in range(1,113):
  var events=F.changes(n)
  var exact=[]
  var last=""
  for minute in 1440:
   var sky=F.C.at_time(n,minute)
   if last!=sky:
    exact.append([minute,F.SKY.find(sky)])
    last=sky
    seen[sky]=true
  check(exact==events and events.size()<=4,"complete minute-by-minute timeline on day %d"%n)
  for i in events.size():
   var row=events[i]
   check(row[1]>=0 and row[1]<5,"known weather symbol")
   if row[0]>0:check(F.after({"day":n,"time":row[0]-1})==row[0],"minute before change")
   var following=events[i+1][0] if i+1<events.size() else -1
   check(F.after({"day":n,"time":row[0]})==following,"wait never targets the present")
 check(seen.size()==5,"five distinct kinds of weather")
 var original=sim.s.duplicate(true)
 for i in 7:
  press("day",i)
  check(h.game.offset==i and sim.s==original,"preview is free and cannot alter the clock")
 press("journal")
 check(h.game.journal,"open journal")
 press("journal")
 press("wait")
 var next=F.after(sim.s)
 check(next>0 and h.game.wait_for==next and sim.s==original,"wait requires confirmation")
 press("day",0)
 check(h.game.wait_for==-1,"day selection cancels confirmation")
 press("wait")
 press("wait")
 check(sim.s.time==next and sim.weather()==F.C.at_time(1,next),"advance to next event")
 while F.after(sim.s)>0:
  var target=F.after(sim.s)
  press("wait")
  press("wait")
  if not check(sim.s.time==target,"exact target minute"):break
 var time=sim.s.time
 press("wait")
 check(sim.s.time==time and h.game.wait_for==-1,"no accidental overnight skip")
 persist()

func reject(kind,score):
 var old=sim.s.duplicate(true)
 check(F.finish(sim,kind,score)=="" and old==sim.s,"no invalid reward or clock change")

func collect(kind,score,expected,amount):
 var s=sim.s
 var money=s.cash
 var time=s.time
 var xp=F.Daily.points(s,"painting")
 var text=F.finish(sim,kind,score)
 check(text!="" and s.time==time+15,"each observation costs fifteen minutes")
 check(s.cash-money==amount and s.pay==0,"exact income outside payroll")
 check((F.Daily.points(s,"painting")>xp)==(amount>0),"practice cannot farm skill")
 check(F.count(s)==expected and F.read(s).days[kind]==s.day,"one stamp per type")
 check(text.contains("Full collection")==(amount>40),"completion paid only once")
 persist()
 s.extensions.lights=JSON.parse_string(JSON.stringify(s.extensions.lights))
 check(F.count(s)==expected,"journal survives numeric JSON conversion")
 h.open(sim,F.KEY,F)
 h.game.draw(h)

func journal():
 fresh()
 for k in [-1,5,1,2,3,4,"0",1.5,null]:reject(k,2)
 for score in [0,-1,4,2.2,[],true,null]:reject(0,score)
 check(sim.Lights.Walk.begin(sim,2,14,""),"start a walk")
 reject(0,3)
 sim.Lights.Walk.cancel(sim)
 collect(0,1,1,6)
 collect(0,3,1,0)
 collect(0,1,1,0)
 check(F.read(sim.s).best[0]==3,"a better practice score survives a worse one")
 sim.advance(810-int(sim.s.time))
 collect(1,2,2,8)
 day()
 collect(1,3,2,10)
 day()
 collect(2,2,3,8)
 sim.advance(720-int(sim.s.time))
 collect(3,1,4,6)
 sim.advance(960-int(sim.s.time))
 collect(2,3,4,0)
 while sim.s.day<24:day()
 collect(4,3,5,50)
 collect(4,2,5,0)
 press("journal")
 check(h.game.journal and F.read(sim.s).best[4]==3,"show complete collection")
 day()
 collect(0,3,5,10)
 sim.s.time=1425
 reject(0,3)
 sim.s.time=1424
 collect(0,2,5,0)
 check(sim.s.time==1439,"last full session fits")

func garden():
 fresh()
 var s=sim.s
 var field=House.initial(s)
 s.extensions.lights.hearth=field
 if not press("barrel"):return
 check(h.data.barrel and not F.water(sim),"empty soil never consumes a watering")
 field.plant=1
 day()
 check(field.water==0 and h.data.watered==0,"no watering on dry days")
 day()
 check(field.water==3 and h.data.watered==3,"rainy morning waters at wake-up")
 field.water=0
 field.plant=3
 sim.advance(500)
 check(not F.water(sim) and field.water==0,"only once even when replanted")
 press("barrel")
 check(not h.data.barrel,"barrel off")
 while s.day<10:day()
 check(s.time==480 and field.water==0,"disabled barrel remains dry")
 sim.advance(240)
 check(sim.weather()=="Cloudy","midday break")
 press("barrel")
 check(h.data.barrel and field.water==0,"no retroactive rain on activation")
 sim.advance(239)
 check(field.water==0,"one minute before shower")
 sim.advance(1)
 check(field.water==10 and h.data.watered==10,"water at exact shower start")
 while s.day<17:day()
 check(field.water==10 and h.data.watered==10,"already watered plots preserve the growth date")
 sim.advance(300)
 field.plant=17
 field.water=0
 sim.advance(500)
 check(sim.weather()=="Breezy" and field.water==17 and h.data.watered==17,"a whole shower during a long shift counts")
 field.plant=0
 field.water=0
 while s.day<24:day()
 field.plant=24
 sim.advance(500)
 check(sim.weather()=="Light snow" and field.water==0,"snow is not rainfall")
 while s.day<30:day()
 press("barrel")
 day()
 check(sim.weather()=="Light rain" and field.water==0,"disabled before sunrise")
 press("barrel")
 check(field.water==31 and h.data.watered==31,"enable during rain")
 persist()

func malformed():
 fresh()
 var d=F.ensure(sim)
 check(F.valid({},sim.s) and F.valid(d,sim.s),"empty and initialized journals")
 for k in d:
  var missing=d.duplicate(true)
  missing.erase(k)
  check(not F.valid(missing,sim.s),"missing "+k)
  for v in [null,-1,1.3,999,"bad",[],{},[0,0,0,0],[0,0,0,0,0,0]]:
   var bad=d.duplicate(true)
   bad[k]=v
   check(not F.valid(bad,sim.s),"invalid "+k)
 for k in ["days","best"]:
  for i in 5:
   for v in [1,-1,4,.2,99,false,null,{},[]]:
    var bad=d.duplicate(true)
    bad[k][i]=v
    check(not F.valid(bad,sim.s),"mismatched or corrupt weather record")
 var broken=sim.s.duplicate(true)
 broken.extensions.lights.forecast.days[0]=1
 check(not sim.valid(broken),"main validator rejects unearned stamp")
 check(F.count(sim.s)==0,"bad copies never change the real journal")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 timeline()
 journal()
 garden()
 malformed()
 print("Bay Weather: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

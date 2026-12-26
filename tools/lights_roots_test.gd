extends "res://tools/lights_family_test.gd"

const Roots=preload("res://scripts/features/lights/roots.gd")
const Hearth=preload("res://scripts/features/lights/hearth.gd")

class Surface extends NullCanvas:
 func draw_texture_rect_region(_a,_b,_c):pass

func fresh():
 sim=Life.new(false)
 h.ui=Surface.new()
 check(sim.choose_start("solo"),"new solo life")

func open_roots():
 h.open(sim,"roots",Roots)
 h.game.draw(h)
 check(sim.valid(sim.s),"roots save valid")

func press(action,value):
 for b in h.game.hot:
  if b[1]==action and b[2]==value:
   check(Rect2(0,0,1000,450).encloses(b[0]),"touch stays on page")
   var c=b[0].get_center()
   tap(c.x,c.y)
   return true
 return check(false,"missing "+str([action,value]))

func decisions():
 fresh()
 check(Roots.read(sim.s).is_empty() and Roots.preference(sim.s,"me").is_empty(),"old save unchanged until opening page")
 open_roots()
 var seen={}
 var inherited=h.data.me.base.duplicate()
 for i in 12:
  var p=h.data.me
  var id=Roots.scenario(sim.s,"me",22)
  var n=i/6
  var axis=id%3
  var skill=Roots.ROWS[id][2+n][1]
  var xp=N.Daily.points(sim.s,Roots.SKILLS[skill])
  var value=int(p.now[axis])
  var start=sim.s.time
  seen[id]=true
  press("tab",1)
  press("choose",n)
  check(p.now[axis]==clampi(value+(-1 if n==0 else 1),-3,3) and p.base[0]==inherited[0] and p.base[1]==inherited[1] and p.base[2]==inherited[2],"choices grow without rewriting the initial scores")
  check(p.log.size()==mini(i+1,6) and p.log.back()==[sim.s.day,id,n],"journal entry")
  check(sim.s.time==start+20 and N.Daily.points(sim.s,Roots.SKILLS[skill])>xp,"twenty minutes and skill gain")
  var before=JSON.stringify(sim.s)
  check(Roots.choose(sim,"me",1-n)=="" and before==JSON.stringify(sim.s),"daily cap")
  if i:
   press("earlier",null)
   press("later",null)
  press("tab",2)
  press("focus",skill)
  check(p.focus==skill and Roots.preference(sim.s,"me")[1][0]==Roots.PURSUITS[skill][0],"autonomous interest")
  press("tab",0)
  persist()
  sim.s.extensions=JSON.parse_string(JSON.stringify(sim.s.extensions))
  open_roots()
  check(h.data.me.log.back()[1]==id and Roots.daily_done(sim.s,h.data.me),"choice survives reload")
  day()
 check(seen.size()==6,"all adult stories")
 sim.s.time=1420
 var before=JSON.stringify(sim.s)
 check(Roots.choose(sim,"me",0)=="" and before==JSON.stringify(sim.s),"late decision blocked")

func practice():
 fresh()
 open_roots()
 press("tab",2)
 press("focus",0)
 var p=h.data.me
 var gift=int(p.gift)
 var initial=Roots.passed(p)
 check(initial==gift,"natural gift")
 h.open(sim,"hearth",Hearth)
 h.game.command(h,"buy")
 var world=h.game.world
 check(world.plan.owned and world.queue(h,"me",2,"edit"),"paint at the lamp")
 world.finish(h,"me")
 check(p.practice[0]==1 and p.last==sim.s.day,"home practice recorded")
 check(Roots.home(sim,"me","13")=="" and p.practice[0]==1,"one home practice")
 day()
 check(Roots.home(sim,"me","7")=="","mismatch")
 for i in 2:
  check(Roots.home(sim,"me","edit")!="","practice again")
  day()
 check(p.practice[0]==3 and Roots.passed(p)==0,"pass on a learned skill")
 check(Roots.home(sim,"me","edit")!="" and p.practice[0]==3,"progress cap")
 persist()

func children_and_heir():
 fresh()
 solo()
 if not couple():return
 open_roots()
 check(h.data.has("p20") and h.data.size()==2,"partner")
 press("person","p20")
 press("tab",1)
 press("choose",0)
 check(h.data.p20.log.size()==1,"partner moment")
 check(N.finish(sim,20,"baby","Sky"),"expecting")
 day()
 day()
 if not check(N.finish(sim,20,"birth"),"first baby"):return
 if not check(h.data.has("cSky"),"inherit on birth"):return
 open_roots()
 var p=h.data.cSky
 var origin=int(p.source)
 for i in 3:check(p.base[i]==[h.data.me,h.data.p20][(origin>>i)&1].now[i],"one parent's temperament")
 check(p.gift==Roots.passed([h.data.me,h.data.p20][origin&1]),"inherited gift")
 var frozen=p.base.duplicate()
 var old=p.gift
 press("person","cSky")
 press("tab",1)
 press("choose",1)
 check(Kids.bond(sim.s,"Sky")>=3 and p.log.back()[1] in range(6,12),"toddler story and bond")
 check(Roots.choose(sim,"me",0)!="","each family member acts independently")
 h.open(sim,"kids",Kids)
 var k=Kids.profiles(sim.s)[0]
 var marks=int(k.marks[old])
 lesson(old)
 check(Kids.profiles(sim.s)[0].marks[old]==marks+2+int(old==Kids.talent(sim.s,k)),"class bonus stacks with old talent")
 tap(790,42)
 confirm(700,351)
 day()
 day()
 h.open(sim,"kids",Kids)
 tap(790,42)
 confirm(700,305)
 if not check(Kids.profiles(sim.s).size()==3,"twins"):return
 open_roots()
 var twins=Kids.profiles(sim.s)
 check(h.data.size()==5 and p.base==frozen and p.gift==old,"siblings preserve firstborn's gift")
 check(h.data["c"+twins[1].name].source!=h.data["c"+twins[2].name].source,"twins take different combinations")
 for i in 12:day()
 open_roots()
 for k2 in h.game.members:
  press("person",k2)
  press("tab",1)
  press("choose",1)
  press("tab",2)
  press("focus",1)
  press("tab",0)
 check(p.log.back()[1] in range(12,18),"school age story")
 persist()
 sim.s.day+=120
 var heir_key="c"+twins[2].name
 var before=h.data[heir_key].duplicate(true)
 sim.s.extensions.lights.kids.heir=twins[2].name
 check(sim.valid(sim.s),"named a successor")
 if not check(Legacy.inherit_home(sim),"new generation"):return
 open_roots()
 check(h.data.size()==1 and h.data.me==before,"chosen heir keeps learned and inherited traits")
 var saved=N.Daily.read(sim.s).archive.back().memories.lights.roots
 check(saved.size()==5 and saved[heir_key]==before,"archive")
 check(Roots.choose(sim,"me",1)!="" and saved[heir_key]==before,"new decisions never mutate ancestors")
 persist()

func invalid():
 fresh()
 open_roots()
 Roots.choose(sim,"me",0)
 for field in h.data.me:
  var missing=h.data.duplicate(true)
  missing.me.erase(field)
  check(not Roots.valid(missing,sim.s),"missing "+field)
  for bad in [null,"",1.1,-1,9999,{},[]]:
   if field=="log" and bad is Array:continue
   var broken=h.data.duplicate(true)
   broken.me[field]=bad
   check(not Roots.valid(broken,sim.s),"invalid "+field)
 for bad in [[0,0,1],[1,0,2],[1,18,0],[1,0.25,0],["1",2,1],[1,2],[1,2,null]]:
  var broken=h.data.duplicate(true)
  broken.me.log=[bad]
  check(not Roots.valid(broken,sim.s),"bad daily record")
 for axis in ["base","now","practice"]:
  var broken=h.data.duplicate(true)
  broken.me[axis][1]=-4
  check(not Roots.valid(broken,sim.s),"scores bounded")
 check(not Roots.valid({"me":h.data.me,"missing":h.data.me},sim.s),"unknown member")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 decisions()
 practice()
 children_and_heir()
 invalid()
 print("Family Roots: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

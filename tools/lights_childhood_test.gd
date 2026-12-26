extends "res://tools/lights_family_test.gd"
const Childhood=preload("res://scripts/features/lights/childhood.gd")

func open_book():
 h.open(sim,"childhood",Childhood)
 h.game.draw(h)
 check(Childhood.valid(h.data,sim.s),"valid on open")
 check(sim.valid(sim.s),"save with childhood")

func press(action,value):
 for b in h.game.hot:
  if b[1]==action and b[2]==value:
   check(Rect2(0,0,1000,450).encloses(b[0]),"touch inside stage")
   var pos=b[0].get_center()
   tap(pos.x,pos.y)
   return true
 return check(false,"missing "+str([action,value,h.game.tab,h.game.page,h.game.active]))

func restart_book():
 var state=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(state),"JSON load")
 sim.s=state
 open_book()

func begin_entry(id):
 h.game._locate(id)
 h.game.draw(h)
 if not press("open",id):return false
 return check(h.game.active==id,"open chapter "+str(id))

func finish_entry(id,choice=0,restore=false):
 if not begin_entry(id):return false
 var game=h.game
 var k=game.children[game.selected]
 var before=Kids.bond(sim.s,k.name)
 var t=sim.s.time
 if Childhood.birthday(id):
  if not press("wish",choice):return false
  var order=Childhood.ORDERS[Childhood.age_for(id)-4]
  if not press("light",order[1]):return false
  check(game._work(h)[0]==1,"wrong candle ignored")
  for j in 3:
   if not press("light",order[j]):return false
   if restore and j==1:
    restart_book()
    game=h.game
    if not begin_entry(id):return false
    check(game._work(h)[0]==3 and game._work(h)[1]==choice,"birthday resumes with original wish")
 else:
  if id<Childhood.FIRST:
   var item=Childhood.row(id).item
   for key in game.finds:
    if key!=item:
     press("find",key)
     break
   check(game._work(h)[0]==0,"wrong object")
   if not press("find",item):return false
  var parts=Childhood.pieces(id)
  if not press("word",1):return false
  check(game._work(h)[0]==int(id<Childhood.FIRST),"wrong phrase")
  for j in parts.size():
   if not press("word",j):return false
   if restore and not j:
    restart_book()
    game=h.game
    if not begin_entry(id):return false
    check(game._work(h)[0]==1+int(id<Childhood.FIRST),"sentence resumes")
 var finish=choice if id<Childhood.FIRST or id>=Childhood.SCHOOL else 0
 if restore:
  sim.s.time=1435
  press("finish",finish)
  check(sim.s.time==1435 and Childhood.index_of(game.profile(h),id)<0,"late completion refused")
  sim.s.time=t
 if not press("finish",finish):return false
 check(sim.s.time==t+Childhood.cost(id) and Kids.bond(sim.s,k.name)==mini(100,before+3),"time and shared bond")
 var p=game.profile(h)
 if not check(Childhood.index_of(p,id)==p.log.size()-1,"completed "+str(id)):return false
 var i=p.log.size()-1
 check(p.log[i][2]==choice,"saved choice")
 check(not Childhood.reply(p,i,false).is_empty() and not Childhood.reply(p,i,true).is_empty(),"reply and next day")
 check(not p.work.has(str(id)) and Childhood.valid(h.data,sim.s),"valid after completion")
 var after=JSON.stringify(sim.s)
 game._play(h,"finish",choice)
 check(after==JSON.stringify(sim.s),"double tap ignored")
 press("album",0)
 if not begin_entry(id):return false
 check(after==JSON.stringify(sim.s),"read-only replay")
 press("close",0)
 return true

func prepare_family():
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"new solo")
 open_book()
 check(h.data.is_empty() and h.game.hot.is_empty() and not h.game.back(h),"empty guide")
 solo()
 if not couple():return false
 if not check(N.finish(sim,20,"baby","Sky"),"plan first"):return false
 day()
 day()
 if not check(N.finish(sim,20,"birth"),"first baby"):return false
 h.open(sim,"kids",Kids)
 tap(790,42)
 confirm(700,351)
 day()
 day()
 confirm(700,305)
 open_book()
 press("open",0)
 check(h.game.active<0 and h.data.is_empty(),"too young")
 if not check(h.game.children.size()==3,"twins and firstborn"):return false
 for j in 4:day()
 open_book()
 press("tab",1)
 press("open",21)
 check(h.game.active<0,"needs fourth birthday")
 press("tab",0)
 check(not sim.s.extensions.has("growth") and not sim.s.extensions.has("ruby"),"no legacy Ruby slot")
 return true

func tour():
 if not prepare_family():return
 check(Childhood.POST.size()+Childhood.SCHOOL==Childhood.TOTAL,"permanent post IDs")
 for i in 21:
  if i and i%3==0:day()
  if not finish_entry(i,i%2,i==0):return
  if i==0:
   press("page",1)
   press("open",3)
   check(h.game.active==-1,"one per room each day")
   press("child",1)
   press("open",0)
   check(h.game.active==-1,"younger sibling has own age gate")
   press("child",0)
  if i==3:
   press("tab",3)
   press("page",1)
   check(h.game.page==1,"next-day album")
 var first=JSON.stringify(h.data.Sky)
 press("child",1)
 if not finish_entry(0,1):return
 check(JSON.stringify(h.data.Sky)==first and h.data.size()==2,"separate siblings")
 press("child",0)
 for year in range(4,13):
  while N.child_age(sim.s)<year:day()
  for j in 3:
   var id=Childhood.FIRST+(year-4)*3+j
   if not finish_entry(id,0,id in [21,22]):return
   var r=Childhood.row(id)
   if j==0:r=r.wishes[0]
   var index=h.data.Sky.log.size()-1
   if r.has("memory"):
    check(Childhood.recall(h.data.Sky,index)>=0 and Childhood.reply(h.data.Sky,index,false)==r.memory.reply[0],"early choices echoed")
 restart_book()
 press("tab",2)
 for i in range(48,54):
  if not finish_entry(i,i%2,i==48):return
  if i==48:
   press("open",49)
   check(h.game.active<0,"one school story per day")
  day()
 press("page",1)
 press("open",54)
 check(h.game.active<0,"adult letters unavailable before 18")
 while N.child_age(sim.s)<18:day()
 h.open(sim,"kids",Kids)
 confirm(847,304)
 while N.child_at_home(sim.s):day()
 open_book()
 check(h.game.tab==2 and h.game.page==2,"mail tab opens for a child living away")
 for i in range(54,58):
  if not finish_entry(i,i%2,i==54):return
  day()
 restart_book()
 check(h.data.Sky.log.size()==Childhood.TOTAL,"58 complete")
 for id in Childhood.POST_ECHO:
  var index=Childhood.index_of(h.data.Sky,id)
  var event=Childhood.POST_ECHO[id]
  check(Childhood.recall(h.data.Sky,index)==event[0],"school and grown-up letters recall the right story")
  check(Childhood.reply(h.data.Sky,index,true)==event[1+id%2],"letter combines a childhood memory and a new choice")
 press("child",2)
 if not finish_entry(45,0):return
 if not finish_entry(21,1):return
 if not finish_entry(22):return
 check(Childhood.recall(h.game.profile(h),0)<0,"no retroactive change to old reply")
 check(not sim.s.extensions.has("growth") and not sim.s.extensions.has("ruby"),"no writes to legacy Ruby")
 invalid_data()
 sim.s.day+=140
 if not check(Legacy.inherit_home(sim),"successor accepted"):return
 check(not sim.s.extensions.lights.has("childhood"),"new generation starts fresh")
 var old=N.Daily.read(sim.s).archive.back()
 check(old.memories.lights.childhood.Sky.log.size()==Childhood.TOTAL,"childhood archived")
 check(sim.valid(sim.s),"successor valid")

func invalid_data():
 for entry in [[0,sim.s.day,0],[1.2,sim.s.day,0],[99,sim.s.day,0],[2,sim.s.day+1,1],[21,1,0],[22,sim.s.day,0],[54,sim.s.day,2]]:
  var d=h.data.duplicate(true)
  d.Sky.log.append(entry)
  check(not Childhood.valid(d,sim.s),"reject altered log")
 for step in [null,[],[5,0],[1,-1],[0,0],[1,2]]:
  var d=h.data.duplicate(true)
  d.Sky.log=[]
  d.Sky.work["21"]=step
  check(not Childhood.valid(d,sim.s),"reject damaged wish")
 var bad=h.data.duplicate(true)
 bad["fictional"]=bad.Sky
 check(not Childhood.valid(bad,sim.s),"unknown profile")
 bad=h.data.duplicate(true)
 bad.Sky.work["0"]=[1,0]
 check(not Childhood.valid(bad,sim.s),"cannot resume completed chapter")
 check(Childhood.valid({},sim.s) and not Childhood.valid(null,sim.s),"old saves")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 tour()
 print("Growing Together: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

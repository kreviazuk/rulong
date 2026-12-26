extends "res://tools/lights_family_test.gd"

# Exercise the actual household controller, scheduler, and save validator.
# Reuse the family's real dating and wedding fixture. No viewport or disk slot.
const Hearth=preload("res://scripts/features/lights/hearth.gd")
const House=Hearth.B
const P=Hearth.P
const Actions=Hearth.A
var home
var world

func fresh():
 sim=Life.new(false)
 h.ui=NullCanvas.new()
 check(sim.choose_start("solo"),"fresh solo")
 check(sim.valid(sim.s) and not sim.s.extensions.has("lights"),"old save still optional")

func open_house():
 h.open(sim,"hearth",Hearth)
 home=h.game
 world=home.world

func command(op,value=null):
 home.command(h,op,value)

func purchase():
 command("buy")
 check(world.plan.owned and home.mode=="home" and sim.valid(sim.s),"purchased")
 command("speed",4)

func restart():
 var s=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(s),"round trip")
 sim=Life.new(false)
 sim.s.merge(s,true)
 open_house()
 check(sim.valid(sim.s),"resume is valid")

func frames(n):
 for i in n:h.step(.05)

func drain(who="me",limit=550):
 for i in limit:
  if h.data.actors[who].queue.is_empty():break
  h.step(.05)
 return check(h.data.actors[who].queue.is_empty(),"finish "+who+" at "+str(sim.s.time))

func perform(id,op):
 home.target(h,id)
 command("queue",op)
 if not check(home.mode=="queue" and not home.current(h).queue.is_empty(),"accepted "+op):return false
 return drain(h.data.selected)

func setup_solo():
 fresh()
 open_house()
 purchase()

func valid_path(cells,route,dest,origin):
 if route.is_empty() or route[0]!=origin:return false
 var prev=int(route[0])
 for current in route:
  if cells[current][1]:return false
  if current==prev:continue
  if current/54!=prev/54:
   if current%54!=P.ENTRY or prev%54!=P.ENTRY:return false
  else:
   if abs(current-prev) not in [1,9] or P.closed(cells[prev],cells[current],prev%54,current%54):return false
  prev=current
 if not cells[dest][1]:return prev==dest
 return prev/54==dest/54 and abs(prev-dest) in [1,9] and not P.closed(cells[prev],cells[dest],prev%54,dest%54)

func paths():
 fresh()
 open_house()
 var start=sim.s.time
 frames(20)
 check(home.mode=="welcome" and sim.s.time==start,"house preview is paused")
 sim.s.cash=179
 command("buy")
 check(not world.plan.owned and sim.s.cash==179,"no debt")
 sim.s.cash=500
 purchase()
 command("buy")
 check(sim.s.cash==320,"no double charge")
 for id in P.STUFF.size():
  for op in Actions.available(id):
   var a=Actions.info(op)
   check(Actions.known(op) and id in a[0] and a[6]!="" and a[2]>0,"action "+op)
 for style in P.SITES.size():
  var plan=P.create(style)
  plan.owned=true
  plan.clean=sim.s.day
  sim.s.extensions.lights.build=plan
  open_house()
  for z in 3:
   var origin=z*54+P.ENTRY
   h.data.actors.me.cell=origin
   for dest in 162:
    if not plan.cells[dest][1] and dest%54!=P.ENTRY:continue
    var route=world.path(h,"me",dest)
    check(valid_path(plan.cells,route,dest,origin),"layout %d from %d to %d"%[style,origin,dest])

func scheduling():
 setup_solo()
 var r=h.data.actors.me
 var t=sim.s.time
 command("speed",0)
 home.target(h,40)
 frames(12)
 check(r.queue.size()==1 and sim.s.time==t and r.cell==P.ENTRY,"pause")
 command("speed",1)
 frames(15)
 check(r.cell==40 and r.queue.is_empty() and sim.s.time==t+3,"walk to tile")
 command("speed",2)
 frames(10)
 check(sim.s.time==t+7,"double speed")
 command("speed",4)
 home.target(h,113)
 command("queue","9")
 for i in 100:
  if r.progress>=7:break
  h.step(.05)
 check(r.progress>=7 and home.level==2 and world.visual.me.pose=="sit","basement cinema")
 var before=r.progress
 t=sim.s.time
 home.suspend(h)
 frames(5)
 check(sim.s.time==t and r.progress==before,"paused on suspend")
 restart()
 r=h.data.actors.me
 check(r.progress==before and world.visual.me.pose=="sit" and home.level==2,"restored ongoing action")
 drain()
 check(world.plan.wear[3]==1 and sim.s.time-t==70-before,"commit remaining minutes")
 home.target(h,59)
 command("queue","12")
 home.target(h,5)
 command("queue","cartoon")
 command("first")
 home.target(h,7)
 command("queue","juice")
 check(r.queue.map(func(v):return v[1])==["juice","12","cartoon"],"priority")
 command("up",2)
 check(r.queue[1][1]=="cartoon","reorder")
 command("cancel",1)
 check(r.queue.size()==2 and r.queue[1][1]=="12","cancel middle")
 for i in 4:check(world.queue(h,"me",1,"1"),"queue another action")
 check(not world.queue(h,"me",2,"8") and r.queue.size()==6,"six-action cap")
 frames(7)
 command("clear")
 check(r.progress==0 and r.queue.is_empty() and world.visual.me.pose=="idle","clear all")
 command("speed",1)
 home.target(h,1)
 command("queue","1")
 for i in 200:
  if r.progress:break
  h.step(.05)
 t=sim.s.time
 frames(5)
 check(sim.s.time==t+4,"selected sleeper speeds up")
 command("cancel",0)
 check(r.progress==0 and r.queue.is_empty(),"cancel active action")
 sim.s.time=1438
 command("speed",4)
 frames(6)
 check(h.data.speed==0 and sim.s.time==1439,"midnight stop")
 command("speed",1)
 check(h.data.speed==0,"cannot resume before sleep")
 command("sleep")
 check(sim.s.day==2 and sim.s.time==480 and h.data.speed==1,"new morning")

func needs_and_work():
 setup_solo()
 var r=h.data.actors.me
 command("trait",1)
 command("goal",1)
 check(Actions.cost("song",int(r.trait))==30 and Actions.cost("song",4)==35,"creative trait")
 check(House.needs(sim.s,r,"me")[1]==sim.s.energy,"same energy")
 var money=sim.s.cash
 for i in 6:
  perform(59,"song")
  check(r.counts[1]==mini(i+1,5) and h.data.works==i+1,"creative progress")
 check(sim.s.cash==money+30 and r.badges==2 and N.Daily.points(sim.s,"music")>0,"wish awarded once")
 check(not world.queue(h,"me",6,"3"),"ingredients required")
 money=sim.s.cash
 perform(7,"supply")
 check(sim.s.meals==3 and sim.s.cash==money-12,"provisions")
 perform(6,"3")
 check(sim.s.meals==2 and world.plan.wear[1]==1,"cooking")
 for i in 3:perform(7,"juice")
 check(world.plan.wear[2]==4 and not world.queue(h,"me",7,"supply"),"worn out")
 perform(7,"repair")
 check(world.plan.wear[2]==0 and not world.queue(h,"me",7,"repair"),"repair")
 sim.s.energy=3
 check(House.mood(sim.s,r,"me")==10 and not world.queue(h,"me",43,"train"),"exhaustion")
 command("trait",7)
 perform(1,"1")
 check(sim.s.energy>=39,"rest bonus")
 var daily=N.Daily.state(sim)
 daily.needs.social=10
 check(House.mood(sim.s,r,"me")==11,"loneliness")
 daily.needs.social=70
 daily.needs.hygiene=6
 check(House.mood(sim.s,r,"me")==5,"stress")
 command("auto")
 command("go","home")
 world.wait.me=0.
 frames(1)
 check(not r.queue.is_empty() and r.queue[0][1]=="4","autonomous bath")
 command("auto")
 drain()
 check(daily.needs.hygiene>=80 and not r.free,"hygiene recovered")
 check(sim.valid(sim.s),"work valid")

func groceries_and_guests():
 setup_solo()
 var cash=sim.s.cash
 check(not world.queue(h,"me",24,"party"),"no dinner without supplies")
 check(world.queue(h,"me",7,"supply") and world.queue(h,"me",24,"party"),"buy then cook")
 check(not world.queue(h,"me",6,"3","",true),"cannot cook ahead of supplies")
 check(world.queue(h,"me",6,"3") and not world.queue(h,"me",7,"6"),"no overbooking meals")
 drain()
 check(sim.s.cash==cash-12 and sim.s.meals==0 and world.plan.wear[1]==1,"shared supplies")
 check(world.queue(h,"me",7,"supply") and world.queue(h,"me",6,"bake"),"shopping plan")
 command("cancel",0)
 cash=sim.s.cash
 drain()
 check(sim.s.cash==cash and sim.s.meals==0 and world.plan.wear[1]==1,"cancelled supplies not consumed")
 world.plan.host=1
 world.plan.invite=sim.s.day
 world.plan.until=int(sim.s.time)+10
 var list=world.people(h,0)
 check(list.size()==2 and list[1].key=="guest" and list[1].id==1,"visitor on ground floor")
 check(world.people(h,1).is_empty() and world.people(h,2).is_empty(),"no visitor clones")
 command("sell")
 check(world.plan.owned and sim.s.cash==cash,"guests block sale")
 frames(15)
 check(world.people(h,0).size()==1 and sim.valid(sim.s),"guest left")
 for i in 3:
  command("floor",i)
  command("go","paint")
  command("brush",25)
  home.target(h,P.ENTRY+i*54)
  check(world.plan.cells[P.ENTRY+i*54][1]==0,"staircase protected "+str(i))
 for idx in range(25,33):
  var n=3
  command("floor",0)
  command("go","paint")
  command("brush",idx)
  home.target(h,n)
  check(world.plan.cells[n][1]==idx and sim.valid(sim.s),"paint item "+str(idx))
  command("undo")
  check(world.plan.cells[n][1]==0 and sim.valid(sim.s),"remove item "+str(idx))

func furnishing():
 setup_solo()
 command("go","edit")
 command("theme")
 check(world.decor(h).theme==1,"wall finish")
 home.target(h,1)
 command("turn")
 command("upgrade")
 command("upgrade")
 var cash=sim.s.cash
 command("upgrade")
 check(h.data.quality["1"]==2 and cash==275 and sim.s.cash==cash,"quality limit")
 command("lock")
 check(h.data.locks["1"]=="me","reserved bed")
 command("move")
 home.target(h,49)
 check(world.plan.cells[49][1]==0 and world.plan.cells[1][1]==1,"cannot fill landing")
 home.target(h,3)
 check(world.plan.cells[3][1]==1 and world.plan.cells[1][1]==0,"move bed")
 check(h.data.quality.get("3")==2 and h.data.turns.get("3")==1 and h.data.locks.get("3")=="me","metadata follows")
 command("undo")
 check(world.plan.cells[1][1]==1 and h.data.quality.get("1")==2 and h.data.turns.get("1")==1 and h.data.locks.get("1")=="me","undo metadata")
 var proposal=world.plan.cells.duplicate(true)
 proposal[49][2]=1
 proposal[49][3]=1
 proposal[50][3]=1
 check(not world.edit(h,0,proposal) and world.plan.cells[49][2]!=1,"reject closed landing")
 check(world.queue(h,"me",1,"1"),"old furniture queued")
 home.target(h,1)
 command("erase")
 check(world.plan.cells[1][1]==0 and not h.data.quality.has("1") and h.data.actors.me.queue.is_empty(),"forget removed bed")
 command("go","paint")
 command("brush",29)
 home.target(h,1)
 check(world.plan.cells[1][1]==29,"new double bed")
 restart()
 command("sell")
 check(not world.plan.owned and home.mode=="welcome" and sim.s.cash==cash+home.sale_value(),"resale")
 check(world.plan.cells[1][1]==29 and h.data.quality.is_empty() and sim.valid(sim.s),"floor plan retained")

func pets_and_crops():
 for cat in [true,false]:
  setup_solo()
  check(not world.queue(h,"me",46,"feed"),"adoption required")
  command("adopt",cat)
  command("adopt",not cat)
  check(world.decor(h).pet==(1 if cat else 2),"one companion")
  for op in Actions.PET:
   perform(46,op)
   check(not world.queue(h,"me",46,op),"daily pet limit "+op)
  restart()
  var bond=h.data.bond if cat else House.dog(sim.s).bond
  check(bond==13 and not world.queue(h,"me",46,"feed"),"pet record")
  if cat:
   sim.extension_state("pastimes").dog={"id":1,"day":sim.s.day,"follow":true,"feed":0,"pat":0,"walk":0,"log":0,"meters":0.,"bond":1}
   check(world.decor(h).pet==2,"existing dog returns")
   command("pet_swap")
   restart()
   check(world.decor(h).pet==1 and h.data.bond==13 and House.dog(sim.s).bond==1,"cat and dog both retained")
  command("sleep")
  command("speed",4)
  perform(46,"feed")
  check((h.data.bond if cat else House.dog(sim.s).bond)==17,"next feeding")
 setup_solo()
 for i in 3:
  if i:command("crop")
  check(h.data.crop==i and House.plants(sim.s,h.data)==0,"empty plot")
  check(not world.queue(h,"me",18,"water"),"water requires seeds")
  perform(18,"sow")
  command("crop")
  check(h.data.crop==i and House.plants(sim.s,h.data)==1,"cannot change seeds")
  perform(18,"water")
  for wait in i+1:
   check(House.plants(sim.s,h.data)==2 and not world.queue(h,"me",18,"sell"),"growing")
   command("sleep")
  check(House.plants(sim.s,h.data)==3 and "ready to harvest" in h.data.log.front(),"ripe notice")
  restart()
  var cash=sim.s.cash
  var food=sim.s.meals
  command("speed",4)
  perform(18,"pick" if i==1 else "sell")
  check(House.plants(sim.s,h.data)==0 and not world.queue(h,"me",18,"pick"),"one harvest")
  check(sim.s.meals==food+world.DELIVERY[i] if i==1 else sim.s.cash==cash+world.VALUE[i],"harvest yield")

func household():
 fresh()
 solo()
 if not couple():return
 h.open(sim,"kids",Kids)
 tap(790,42)
 tap(700,196)
 confirm(700,267)
 day()
 day()
 confirm(700,305)
 sim.s.cash+=500
 open_house()
 purchase()
 var d=h.data
 var child="cSky"
 var spouse="p20"
 check(world.members.size()==3 and world.people(h,0).size()==3,"family trio")
 var family_state=sim.s.extensions.lights.family
 var saved_profile=d.actors[spouse]
 saved_profile.trait=9
 family_state.apart=true
 world.prepare(h)
 check(not world.members.has(spouse) and d.actors.has(spouse),"partner keeps settings during temporary separation")
 family_state.apart=false
 world.prepare(h)
 check(world.members.has(spouse) and d.actors[spouse].trait==9,"partner returns")
 check(d.actors[spouse].free and d.actors[child].free and not d.actors.me.free,"initial autonomy")
 for k in world.members:
  command("select",k)
  if d.actors[k].free:command("auto")
  check(d.selected==k and is_same(home.current(h),d.actors[k]),"switch to "+k)
 check(not world.queue(h,child,6,"3") and not world.queue(h,child,43,"train"),"age restriction")
 var baby=d.actors[child]
 baby.needs[0]=5
 command("select","me")
 command("mate",child)
 command("friend","feedbaby")
 drain()
 check(baby.needs[0]>=58 and Kids.bond(sim.s,"Sky")==2,"feed and bond")
 command("mate",spouse)
 command("switch")
 command("trait",9)
 command("select","me")
 command("friend","tease")
 drain()
 check(d.actors[spouse].mood==3 and d.actors.me.mood==4,"prank reaction")
 var before=sim.greet(20)
 command("friend","makeup")
 drain()
 check(d.actors[spouse].mood==1 and sim.greet(20)==mini(100,before+3),"make up")
 sim.s.meals=2
 baby.needs[0]=20
 perform(24,"party")
 check(sim.s.meals==0 and baby.needs[0]>45 and Kids.bond(sim.s,"Sky")==4,"family dinner")
 command("go","edit")
 home.target(h,1)
 command("lock")
 check(not world.queue(h,spouse,1,"1") and world.queue(h,"me",1,"1"),"exclusive bed")
 command("clear")
 # The front door is the only passage into the living room in this layout.
 d.actors[spouse].cell=49
 home.target(h,40)
 command("lock")
 check(world.path(h,spouse,24).is_empty() and not world.path(h,"me",24).is_empty(),"locked front door")
 restart()
 d=h.data
 check(d.locks.get("40")=="me" and d.locks.get("1")=="me","serialized door and bed keys")
 check(world.path(h,spouse,24).is_empty() and not world.path(h,"me",24).is_empty(),"door permissions survive restart")
 check(not world.queue(h,spouse,1,"1"),"bed assignment survives restart")
 command("go","edit")
 home.target(h,40)
 command("lock")
 command("go","home")
 check(not world.path(h,spouse,24).is_empty(),"unlocked")
 check(world.queue(h,"me",5,"2") and world.queue(h,spouse,5,"2"),"same sofa")
 var conflict=false
 for i in 120:
  frames(1)
  if d.actors.me.progress and d.actors[spouse].progress:conflict=true
  if d.actors.me.queue.is_empty() and d.actors[spouse].queue.is_empty():break
 check(not conflict and d.actors.me.queue.is_empty() and d.actors[spouse].queue.is_empty(),"finish in turn")
 sim.s.meals=1
 var wear=world.plan.wear[1]+world.plan.wear[2]
 check(world.queue(h,"me",7,"6") and world.queue(h,spouse,6,"3"),"two family members want one portion")
 drain()
 drain(spouse)
 check(sim.s.meals==0 and world.plan.wear[1]+world.plan.wear[2]==wear+1,"last portion awarded once")
 # With the two landings directly above one another a hug must still require stairs.
 d.actors.me.cell=P.ENTRY
 d.actors[spouse].cell=P.SIZE+P.ENTRY
 world.prepare(h)
 command("select","me")
 command("mate",spouse)
 command("friend","hug")
 drain()
 check(int(d.actors.me.cell)/54==1 and d.actors.me.mood==7,"same floor hug")
 command("select",spouse)
 command("first")
 home.target(h,73)
 command("queue","novel")
 frames(4)
 restart()
 check(h.data.selected==spouse and h.data.actors[spouse].queue.size()==1,"individual plans restored")
 command("sleep")
 check(h.data.actors[spouse].queue.is_empty() and h.data.actors[spouse].needs[1]==100,"plans reset")
 command("select",child)
 command("go","edit")
 home.target(h,1)
 command("lock")
 check(h.data.locks["1"]==child,"assigned child's room")
 sim.s.day+=36
 h.open(sim,"kids",Kids)
 confirm(843,302)
 while N.Climate.weekend(sim.s.day):day()
 open_house()
 check(not world.members.has(child) and h.data.actors.has(child),"away child keeps settings")
 check(h.data.selected=="me" and h.data.locks.get("1")==child,"away child keeps room")
 check(not world.queue(h,"me",1,"1"),"away child's bed remains exclusive")
 while not N.Climate.weekend(sim.s.day):day()
 open_house()
 check(world.members.has(child) and not h.data.actors[child].free,"weekend reunion")
 sim.s.day+=120
 check(Legacy.inherit_home(sim),"legacy with active home")
 var archive=N.Daily.read(sim.s).archive.back()
 check(not archive.memories.lights.home.log.is_empty(),"home memories")
 open_house()
 check(world.members.size()==1 and h.data.selected=="me" and world.plan.owned,"successor in family house")

func shared_home():
 setup_solo()
 command("go","edit")
 home.target(h,1)
 command("upgrade")
 command("turn")
 command("lock")
 var editor=Desk.new()
 editor.open(sim,"build",Life.Lights.MODULES.build)
 var builder=editor.game
 builder.design=true
 builder.group=2
 builder.brush=1
 var p=builder.Art.pos(1)
 for kind in ["down","up"]:editor.event(kind,p)
 check(builder.plan.cells[1][1]==2 and h.data.turns.is_empty() and h.data.locks.is_empty() and h.data.quality.is_empty(),"blueprint replacement clears upgrades")
 editor.event("down",Vector2(333,420))
 check(builder.plan.cells[1][1]==1 and h.data.locks["1"]=="me" and h.data.quality["1"]==1 and h.data.turns["1"]==1,"undo in blueprint restores upgrades")
 check(sim.valid(sim.s),"blueprint state")
 command("go","home")
 var before=sim.s.time
 for i in 2:
  command("pairs","")
  var game=home.pairs
  for j in 6:
   var idx=game.claimed.find(-1)
   game.flip(idx)
   game.flip(game.deck.find(game.deck[idx],idx+1))
   game.tick(h,world,1.)
  check(game.done and sim.s.time==before+20,"one paid play per day")
  command("back")
 check(sim.valid(sim.s),"pair game saved")

func malformed():
 setup_solo()
 check(House.valid({},sim.s) and sim.valid(sim.s),"new and empty states")
 for bad in [null,[],{"day":1}]:
  check(not House.valid(bad,sim.s),"invalid state type")
 var keys={"day":2,"speed":3,"selected":"p16","theme":5,"turns":{"-1":2},"quality":{"1":3},
  "locks":{"162":"me"},"cat":1,"water":1,"plant":4,"log":["a".repeat(129)],"actors":{"me":null}}
 for key in keys:
  var bad=h.data.duplicate(true)
  bad[key]=keys[key]
  check(not House.valid(bad,sim.s),"reject field "+key)
 var actor={"cell":162,"trait":-1,"needs":[0,0,0,0,0,101],"goal":6,"counts":[0,0,0,0,0,6],
  "progress":1,"queue":[[0,"123",""]],"mood":Actions.MOODS.size(),"until":1440,"free":1}
 for key in actor:
  var bad=sim.s.duplicate(true)
  bad.extensions.lights.hearth.actors.me[key]=actor[key]
  check(not sim.valid(bad),"reject actor "+key)
 for task in [[0,"hug","me"],[0,"hug",""],[0,"1","p20"],[162,"0",""],[0,"01",""],null,{},[0,42,""]]:
  var bad=h.data.duplicate(true)
  bad.actors.me.queue=[task]
  check(not House.valid(bad,sim.s),"reject invalid job")
 var many=h.data.duplicate(true)
 for i in 7:many.actors.me.queue.append([49,"0",""])
 check(not House.valid(many,sim.s),"reject oversized queue")
 for i in 30:House.note(h,"Remember "+str(i))
 check(h.data.log.size()==24 and h.data.log.front().ends_with("29"),"bounded memories")
 check(world.queue(h,"me",5,"2"),"old sofa")
 world.plan.cells[5][1]=13
 restart()
 check(h.data.actors.me.queue.is_empty(),"missing sofa removed")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 paths()
 shared_home()
 scheduling()
 needs_and_work()
 furnishing()
 groceries_and_guests()
 pets_and_crops()
 household()
 malformed()
 print("Lights hearth: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

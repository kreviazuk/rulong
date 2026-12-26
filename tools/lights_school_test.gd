extends "res://tools/lights_childhood_test.gd"
const S=preload("res://scripts/features/lights/school_book.gd")
const House=preload("res://scripts/features/lights/hearth.gd")
var departure=""

class HomeCanvas extends NullCanvas:
 func draw_texture_rect_region(_tex,_rect,_src):pass

func on_depart(kind,id):
 if kind=="school":departure=id

func bag():
 if not prepare_family():return
 check(not S.eligible(sim.s,"Sky") and not S.pack(sim,"Sky",0),"too young")
 for i in 8:day()
 h.action=on_depart
 open_book()
 var children=Kids.profiles(sim.s)
 if not press("school",0):return
 var k=children[0]
 var topic=S.lesson(sim.s,k)
 press("pack",(topic+1)%3)
 check(S.stored(sim.s).is_empty(),"wrong clue has no cost")
 press("pack",topic)
 check(not S.today(sim.s,k.name).is_empty(),"packed")
 press("depart",0)
 check(departure=="Sky","delegate to coast")
 restart_book()
 check(S.today(sim.s,k.name)==normal([sim.s.day,0,0,0]),"packed on reload")
 check(S.finish(sim,k.name,0)=="" and not S.pack(sim,k.name,topic),"no short walk reward or repack")
 var invalid=S.stored(sim.s).duplicate(true)
 invalid.Sky.run[1]=2
 check(not S.valid(invalid,sim.s),"invalid leader")
 var old=Kids.bond(sim.s,k.name)
 for i in 3:
  var name=children[i].name
  if i:check(S.pack(sim,name,S.lesson(sim.s,children[i])),"siblings can walk")
  var r=S.today(sim.s,name)
  r[2]=12
  r[3]=12 if i!=1 else 4
  var gain=Kids.bond(sim.s,name)
  var now=sim.s.time
  check(S.finish(sim,name,i%2)!="" and Kids.bond(sim.s,name)==gain+(4 if i!=1 else 2),"bond and relay")
  check(sim.s.time==now+10 and S.finish(sim,name,0)=="" and not S.pack(sim,name,S.lesson(sim.s,children[i])),"once per day")
 check(Kids.bond(sim.s,k.name)==old+4,"no shared sibling credit")
 for row in [[1,0,0,12,0],[sim.s.day,topic,0,2,2],[sim.s.day+1,topic,0,12,0],[sim.s.day,topic,0,13,0],[sim.s.day,topic,3,3,3]]:
  invalid=S.stored(sim.s).duplicate(true)
  invalid.Sky.log=[row]
  check(not S.valid(invalid,sim.s),"reject changed history")
 day()
 restart_book()
 press("school",0)
 check(h.game.packing,"read reply")
 for j in 2:Kids.Years.switch_rate(sim)
 for j in 14:
  day()
  check(S.pack(sim,"Sky",S.lesson(sim.s,k)),"pack again")
  var r=S.today(sim.s,"Sky")
  r[2]=6
  check(S.finish(sim,"Sky",0)!="" and sim.valid(normal(sim.s)),"valid log on day "+str(j))
 check(S.profile(sim.s,"Sky").log.size()==S.MAX_LOG,"bounded log")
 Kids.Years.switch_rate(sim)
 sim.s.day+=145
 check(not S.eligible(sim.s,"Sky") and S.valid(S.stored(sim.s),sim.s),"can still read older notes")
 if check(Legacy.inherit_home(sim),"heir"):
  check(S.stored(sim.s).is_empty() and N.Daily.read(sim.s).archive.back().memories.lights.school.size()==3,"archive at handover")
 check(S.valid({},sim.s) and not S.valid([],sim.s),"legacy and rejects")

func normal(state):
 return JSON.parse_string(JSON.stringify(state))

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 bag()
 for op in ["3","31","bake","party"]:kitchen_job(op)
 print("School and kitchen checks=",tested," failures=",failures)
 quit(1 if failures else 0)

func wait_step(game,id):
 for i in 330:
  h.step(.06)
  if game.mode!="kitchen":return check(false,"left cooking at "+str(id))
  var pan=game.kitchen
  if id==4 and pan.served:return true
  if id!=4 and id==pan.action and not pan.until and game.world.visual.me.pose=="work":return true
 return check(false,"cooking stopped "+str(id))

func press_food(game,n):
 game.draw(h)
 for b in game.kitchen.hot:
  if b[1]==n:
   check(Rect2(0,0,1000,450).encloses(b[0]),"kitchen action visible")
   game.input(h,"down",b[0].get_center())
   return true
 return check(false,"food button "+str(n))

func kitchen_job(op):
 sim=Life.new(false)
 h.ui=HomeCanvas.new()
 sim.choose_start("solo")
 h.open(sim,"hearth",House)
 var game=h.game
 game.command(h,"buy")
 game.command(h,"speed",0)
 var w=game.world
 if op=="31":w.plan.cells[6][1]=31
 game.target(h,6)
 game.command(h,"cook",op)
 check(game.mode=="use" and game.current(h).queue.is_empty(),"no ingredients")
 sim.s.meals=4
 game.draw(h)
 var buttons=game.panel.hot.filter(func(b):return b[1]=="cook" and b[2]==op)
 if not check(buttons.size()==1,"direct kitchen button "+op):return
 var button=buttons[0][0]
 for b in game.panel.hot:
  if b[0]!=button:check(not b[0].intersects(button),"no overlap "+op)
 game.input(h,"down",button.get_center())
 for part in 4:
  if not wait_step(game,part):return
  if part in [1,3]:
   game.back(h)
   var old=game.current(h).progress
   if part==3:check(game.current(h).get("watched",false),"heat setting persisted")
   if part==3:
    var invalid=normal(sim.s)
    var actor=invalid.extensions.lights.hearth.actors.me
    actor.watched="true"
    check(not sim.valid(invalid),"malformed heat flag")
    actor.watched=true
    actor.queue[0][1]="0"
    check(not sim.valid(invalid),"heat cannot follow a walk")
   var data=normal(sim.s)
   check(sim.valid(data),"cooking snapshot")
   sim=Life.new(false)
   sim.s.merge(data,true)
   h.open(sim,"hearth",House)
   game=h.game
   check(game.current(h).progress==old and h.data.speed==0,"pause holds queue")
   game.change("queue")
   game.draw(h)
   var retry=game.panel.hot.filter(func(b):return b[1]=="cook")
   if not check(retry.size()==1,"continue from queue"):return
   game.input(h,"down",retry[0][0].get_center())
   if not wait_step(game,part):return
  if part==2:
   game.kitchen.clock=.6
   press_food(game,0)
   check(game.kitchen.failed and not game.kitchen.until,"heat timing")
   game.kitchen.clock=0.
  else:
   press_food(game,1)
   check(game.kitchen.failed and not game.kitchen.until,"wrong ingredient")
  press_food(game,0)
  if part==1:
   press_food(game,1)
   press_food(game,2)
  check(game.kitchen.until>0 and sim.s.meals==4,"pending step before settlement")
 if not wait_step(game,4):return
 var left=2 if op=="party" else 3
 check(sim.s.meals==left and game.world.served.me.op==op and not game.world.served.me.burnt,"served once")
 for j in 250:h.step(.05)
 check(sim.s.meals==left and game.current(h).queue.is_empty() and sim.valid(normal(sim.s)),"no extra food on replay")
 press_food(game,-1)
 check(game.mode=="home","close dish")

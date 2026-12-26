extends "res://tools/lights_visits_test.gd"

const Arcade=preload("res://scripts/features/lights/lanes.gd")
const Pins=Arcade.Bowl
const Shot=Arcade.Hoops

func release(start,delta,cancel=false):
 h.event("down",start)
 h.event("move",start+delta)
 h.event("cancel" if cancel else "up",start+delta)

func fresh_arcade():
 var sim=fresh()
 h.open(sim,"lanes",Arcade)
 return sim

func settle_roll(a):
 for i in 800:
  h.step(1./30)
  if a.finished or a.phase=="aim":return
 check(false,"turn timed out")

func reload_arcade(sim):
 var state=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(state),"full save round trip")
 sim.s=state
 h.open(sim,"lanes",Arcade)
 check(Arcade.valid(h.data,sim.s),"JSON records")

func run_bowl():
 var sim=fresh_arcade()
 var game=h.game
 check(game.mode=="lobby" and not game.back(h),"return to arcade")
 await image("lanes")
 click(135,200)
 check(game.mode=="guests","guest picker")
 for i in 20:
  click(90+i%5*190,98+i/5*78)
  check(game.opponent==(0 if i==0 else Arcade.Date.ADULTS[i-1]),"all guests")
 click(282,90)
 await image("lanes_invite")
 click(822,407)
 var a=game.cabinet
 check(a.opponent==1 and a.phase=="aim","invite Mia")
 click(938,275)
 check(a.spin==1,"right spin")
 release(Pins.BALL,Vector2(-65,-140),true)
 check(not a.dragging and a.phase=="aim","cancel")
 h.event("down",Pins.BALL)
 h.event("move",Pins.BALL+Vector2(-61,-158))
 await image("lanes_aim")
 h.event("up",Pins.BALL+Vector2(-61,-158))
 check(a.phase=="flight" and a.power>.7 and a.line<0,"swipe")
 for i in 25:h.step(.033)
 await image("lanes_roll")
 var ball=a.ball
 game.suspend()
 for i in 50:h.step(.05)
 check(game.mode=="paused" and ball==a.ball,"freeze mid-roll")
 await image("lanes_paused")
 click(630,324)
 settle_roll(a)
 check(a.score>0 and a.score<=10,"hit pins")
 for i in 6:
  if a.finished:break
  release(Pins.BALL,Vector2(8,-191))
  settle_roll(a)
 check(game.mode=="result" and a.finished and a.score==a.records[0].reduce(func(x,y):return x+y) and a.their_score>0,"alternating turns and score")
 await image("lanes_result")
 check(h.data.plays[0]==1 and sim.greet(1)==1 and h.data.best[0]==a.score,"solo daily friendship reward")
 game.complete(h)
 check(h.data.plays[0]==1,"award only once")
 click(631,324)
 a=game.cabinet
 for i in 6:
  if a.finished:break
  release(Pins.BALL,Vector2(220,-200))
  settle_roll(a)
 check(a.score==0 and a.finished and sim.greet(1)==1 and h.data.plays[0]==2 and h.data.best[0]>0,"gutters and daily cap")
 reload_arcade(sim)
 click(135,200)
 click(96,92)
 click(822,407)
 a=h.game.cabinet
 for i in 6:
  if a.finished:break
  release(Pins.BALL,Vector2(0,-190))
  settle_roll(a)
 check(a.finished and a.their_score==0 and h.data.plays[0]==3 and h.data.best[0]>=a.score,"solo bowling")
 reload_arcade(sim)

func pin_dynamics():
 var strikes=0
 var spares=0
 var totals=[]
 for aim in range(-160,161,4):
  var a=Pins.new()
  a.setup(0,"",42)
  a.line=aim
  a.power=1.
  a.launch()
  var center=false
  for step in 200:
   a.tick(.025)
   if a.phase=="aim":break
  check(a.phase=="aim" and a.score>=0 and a.score<=10,"pin physics")
  if a.score==10:strikes+=1
  if abs(aim)<25:totals.append(a.score)
  if a.roll!=1:continue
  var home=a.pins[0].home
  a.line=home.x*Pins.TARGET/home.y
  a.power=.85
  a.launch()
  for step in 200:
   a.tick(.025)
   if a.phase=="aim":break
  if a.score==10:spares+=1
  check(a.frame==1 and a.score<=10 and a.pins.size()==10,"new frame")
 print("Bowling test sweep: center=",totals," strikes=",strikes," spares=",spares)
 check(strikes>0 and spares>0,"reachable strike and spare")

func run_hoops():
 var sim=fresh_arcade()
 click(480,200)
 var game=h.game
 var a=game.cabinet
 release(Shot.START,Vector2(2,-210))
 check(a.phase=="aim","do not fire on a tap")
 var delta=Vector2(197,-173)
 h.event("down",Shot.START)
 h.event("move",Shot.START+delta)
 await image("lanes_hoops")
 h.event("up",Shot.START+delta)
 for i in 55:h.step(1./60)
 await image("lanes_flight")
 for i in 180:
  if a.phase=="aim":break
  h.step(1./60)
 check(a.nets==1 and a.score==3,"clean basket")
 for i in range(1,10):
  if i==4:await image("lanes_moving")
  if i==3:check(a.ring(1.)!=a.ring(2.),"moving target")
  release(Shot.START,Vector2(198,-173) if i<4 else Vector2(96,-84))
  for j in 150:
   h.step(.04)
   if a.phase=="aim" or a.finished:break
  check(a.shots==i+1,"ball counter")
 check(game.mode=="result" and a.nets>=3 and a.score<=30 and h.data.best[1]==a.score,"ten shots scored once")
 reload_arcade(sim)
 click(480,200)
 h.event("down",Shot.START)
 game=h.game
 game.back(h)
 check(game.mode=="paused" and not game.cabinet.drag,"pause cancels aim")
 click(351,312)
 check(game.mode=="lobby" and h.data.plays[1]==1,"abandon without score")

func run_moles():
 var sim=fresh_arcade()
 click(750,191)
 var game=h.game
 check(game.mode=="ready","wait for ready")
 await image("lanes_ready")
 click(573,306)
 var a=game.cabinet
 for i in 24:h.step(.05)
 await image("lanes_meadow")
 var before=a.clock
 game.suspend()
 for i in 30:h.step(.05)
 check(a.clock==before,"pause stops countdown")
 game.back(h)
 var hit_gold=false
 var hit_duck=false
 for i in 650:
  h.step(.05)
  if a.finished:break
  for id in a.holes.keys():
   var hole=a.holes[id]
   if hole.age<.23:continue
   var p=a.center(id)
   var score=a.score
   if visual and hole.kind==1 and not hit_gold:await image("lanes_gold")
   click(p.x,p.y)
   check(not a.holes.has(id),"hit once")
   if hole.kind==2:
    hit_duck=true
    check(a.score==maxi(score-3,0) and a.combo==0,"duck")
   elif hole.kind==1:
    hit_gold=true
    check(a.score>=score+5,"gold mole")
   else:check(a.score>=score+2,"regular mole")
 check(a.finished and game.mode=="result" and hit_duck and hit_gold,"timer ends round")
 check(a.best_run>=4 and a.hits>15 and h.data.best[2]==a.score,"increasing streak and record")
 reload_arcade(sim)
 await image("lanes_records")
 click(750,191)
 click(573,306)
 for i in 650:h.step(.05)
 check(h.data.best[2]==a.score and h.data.plays[2]==2 and h.game.cabinet.score==0,"empty round doesn't erase record")

func records():
 var s={"day":3}
 var a={"plays":[1,5,6],"best":[30,28,112],"outing":1}
 check(Arcade.valid(a,s) and Arcade.valid({},s),"empty and valid")
 for v in [-1,null,4,2.5,"2",[],{}]:
  var d=a.duplicate(true)
  d.outing=v
  check(not Arcade.valid(d,s),"bad reward day")
 for i in 3:
  for v in [-1,1.5,Arcade.LIMITS[i]+1,null,"3",{},[]]:
   var d=a.duplicate(true)
   d.best[i]=v
   check(not Arcade.valid(d,s),"bad points")
  var d=a.duplicate(true)
  d.plays[i]=0
  check(not Arcade.valid(d,s),"unearned record")
 for k in a:
  var d=a.duplicate(true)
  d.erase(k)
  check(not Arcade.valid(d,s),"missing key")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args()
 if visual:
  screen=SubViewport.new()
  screen.size=Vector2i(1500,675)
  screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(screen)
  board=Node2D.new()
  screen.add_child(board)
  board.draw.connect(draw)
  h.ui=board
 else:h.ui=NullCanvas.new()
 records()
 pin_dynamics()
 await run_bowl()
 await run_hoops()
 await run_moles()
 if visual:
  h.ui=null
  screen.queue_free()
  await process_frame
 print("Pier Arcade: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

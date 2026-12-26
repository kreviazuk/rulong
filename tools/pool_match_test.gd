extends SceneTree

# --headless --audio-driver Dummy -s tools/pool_match_test.gd -- --smoke
const Match=preload("res://scripts/features/pool_match.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<16:printerr("FAIL pool match ",label)
 return ok

# Supply ordered contacts for edge cases. Take the shot normally so that
# target eligibility is recorded before any of its balls have fallen.
func result(m,first,potted,rail=false):
 check(m.shoot(Vector2.RIGHT,.5),"start shot")
 m.table.vel.fill(Vector2.ZERO)
 m.table.first=first
 m.table.rail=rail
 m.table.potted=potted.duplicate()
 for id in potted:m.table.sunk[id]=true
 m.tick(.1)

func rules():
 var m=Match.new()
 check(m.ai_shot().dir!=Match.new(0,1).ai_shot().dir,"vary the break on rematch")
 check(m.opening and m.legal_targets().size()==14 and 8 not in m.legal_targets(),"break targets")
 check(not m.place(m.free_position()) and not m.shoot(Vector2.ZERO,.6) and m.shots==0,"invalid action")
 result(m,1,[8])
 check(m.reason=="rerack" and m.opening and m.winner==-1 and not m.table.sunk[8] and m.turn==0,"eight on break")
 result(m,1,[8,0])
 check(m.opening and m.turn==1 and not m.hand and not m.table.sunk[0],"eight and scratch on break")
 result(m,1,[2,11])
 check(not m.opening and m.groups==[0,0] and m.turn==1 and m.reason=="continue","open table after break")
 result(m,3,[10,4])
 check(m.groups==[1,2] and m.reason=="assigned" and m.turn==1,"first pot after break")
 check(m.legal_targets()==[9,12,13,14,15],"stripes left")
 result(m,9,[1])
 check(m.turn==0 and not m.hand and m.reason=="switch","only opponent's ball")
 result(m,3,[3,15])
 check(m.turn==0 and m.reason=="continue","both groups potted")
 result(m,5,[],true)
 check(m.turn==1 and not m.hand,"legal safety")
 m.tick(1.)
 check(m.turn==1 and m.shots==7,"settle once")
 result(m,5,[9])
 check(m.turn==0 and m.hand and m.reason=="wrong" and m.table.sunk[9],"wrong first while assigned")

func fouls():
 for shot in [[1,[4,0],"scratch"],[-1,[],"miss"],[8,[1],"wrong"],[1,[],"no_rail"]]:
  var m=Match.new()
  m.opening=false
  result(m,shot[0],shot[1])
  check(m.hand and m.turn==1 and m.reason==shot[2] and m.groups==[0,0],"foul "+shot[2])
  check(m.ai_shot().is_empty() and not m.shoot(Vector2.UP,.5),"must place")
  check(not m.place(m.table.pos[8]) and not m.place(Vector2.ZERO) and m.hand,"illegal placement")
  check(m.place(m.free_position()) and not m.table.sunk[0] and not m.hand,"legal placement")
  check(not m.place(m.free_position()) and m.shoot(Vector2.DOWN,.4),"place once")
  check(m.ai_shot().is_empty() and not m.shoot(Vector2.UP,.6) and m.shots==2,"shot already rolling")

func endgame():
 for shot in [[8,[8],"black"],[8,[8,0],"foul_black"],[9,[8],"foul_black"],[7,[7,8],"early_black"]]:
  var m=Match.new()
  m.opening=false
  m.groups=[1,2]
  for i in range(1,8):m.table.sunk[i]=i!=shot[0]
  result(m,shot[0],shot[1])
  check(m.winner==(0 if shot[2]=="black" else 1) and m.reason==shot[2],"decider "+shot[2])
  check(m.legal_targets().is_empty() and m.ai_shot().is_empty() and not m.shoot(Vector2.UP,.7),"closed")
 # A real straight-in eight, with the opponent at the table.
 var m=Match.new(2)
 m.turn=1
 m.groups=[1,2]
 m.opening=false
 for i in range(9,16):m.table.sunk[i]=true
 m.table.pos[0]=Vector2(500,310)
 m.table.pos[8]=Vector2(500,145)
 check(m.legal_targets()==[8],"on black")
 var ai=m.ai_shot()
 check(m.shoot(ai.dir,ai.power),"line up eight")
 m.tick(6.)
 check(m.winner==1 and m.reason=="black","real black pot")

func play(a,b):
 var m=Match.new(a)
 var fouls_taken=0
 while m.winner<0 and m.shots<100:
  m.level=[a,b][m.turn]
  if m.hand:
   fouls_taken+=1
   if not check(m.place(m.free_position()),"AI places cue"):break
  var ai=m.ai_shot()
  if not check(not ai.is_empty() and ai==m.ai_shot(),"stable preview"):break
  if not check(m.shoot(ai.dir,ai.power),"AI shoots"):break
  m.tick(6.)
  if not check(not m.table.moving and m.reason!="rolling","shot settles"):break
 check(m.winner in [0,1] and m.table.sunk[8],"complete match")
 print("Pool ",a,"/",b," shots=",m.shots," fouls=",fouls_taken," winner=",m.winner," ",m.reason)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 rules()
 fouls()
 endgame()
 for a in 3:
  for b in 3:play(a,b)
 print("Pool match: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

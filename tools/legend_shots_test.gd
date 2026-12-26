extends SceneTree

# --headless --audio-driver Dummy -s tools/legend_shots_test.gd -- --smoke
const Shots=preload("res://scripts/features/legend_shots.gd")
const Table=preload("res://scripts/features/pool_table.gd")
const FINE=PI/540.
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL legend ",label)
 return ok

func play(s,dir,power,frames=[.067,.03,.048]):
 if not check(s.shoot(dir,power),"accept first shot"):return
 check(s.shots==1 and s.reason=="rolling" and s.winner<0,"undecided while rolling")
 check(not s.shoot(dir,power),"no second stroke in motion")
 for n in 480:
  if not s.table.moving:break
  s.tick(frames[n%frames.size()])
 check(not s.table.moving and s.winner in [0,1] and s.legal_targets().is_empty(),"resolved once")
 var result=s.reason
 s.tick(2.)
 check(result==s.reason and s.note().size()==2 and not s.shoot(dir,power),"attempt stays closed")

func layouts():
 for i in 3:
  var s=Shots.new(i)
  var t=s.table
  check(s.target==[1,3,8][i] and s.pocket==[2,3,5][i],"called shot "+str(i))
  check(s.legal_targets()==[s.target] and s.turn==0 and not s.hand and not s.opening,"one legal ball")
  check(s.note()==s.instruction and s.hint.size()==2,"bilingual clues")
  check(not t.sunk[0] and not t.sunk[s.target] and t.can_place(t.pos[0]),"ready to aim")
  for a in range(1,16):
   if t.sunk[a]:continue
   check(t.pos[a].x>Table.R and t.pos[a].x<Table.SIZE.x-Table.R and t.pos[a].y>Table.R and t.pos[a].y<Table.SIZE.y-Table.R,"on cloth")
   for b in range(a):
    if not t.sunk[b]:check(t.pos[a].distance_to(t.pos[b])>Table.R*2.,"separate balls")
  check(not s.shoot(Vector2.ZERO,.6) and not s.shoot(Vector2.RIGHT,-.2) and s.shots==0,"invalid aim does not use attempt")
  var start=t.pos.duplicate()
  var best=s.recommended()
  check(s.recommended()==best and t.pos==start and t.trace(best.dir).ball==s.target,"stable preview")
  play(s,s.start_dir,s.start_power)
  check(s.winner==1,"default aim needs adjustment")
  if i==1:check(s.reason=="pocket" and s.table.sunk[3],"straight hit goes in a different pocket")
  check(Shots.new(i).table.pos==start and Shots.new(i).table.rails.is_empty(),"clean retry")
  var manual=Shots.new(i)
  var steps=roundi(manual.start_dir.angle_to(best.dir)/FINE)
  play(manual,manual.start_dir.rotated(steps*FINE),manual.start_power)
  check(manual.winner==0,"winnable with just the fine controls")
  var weak=Shots.new(i)
  play(weak,best.dir,.05)
  check(weak.reason=="miss" and weak.winner==1,"too soft")
  # The full range includes at least one UI adjustment either side of
  # the suggested angle and a range of realistic slider positions.
  for angle in [-FINE,0.,FINE]:
   for power in [best.power-.08,best.power,best.power+.08]:
    var shot=Shots.new(i)
    play(shot,best.dir.rotated(angle),power)
    check(shot.winner==0 and shot.reason=="win" and shot.table.sunk[s.target],"tolerance %d %f %f"%[i,angle,power])
    if i==2:check([8,Vector2.UP] in shot.table.rails,"the eight banked")
  var a=Shots.new(i)
  var b=Shots.new(i)
  play(a,best.dir,best.power,[1./30.])
  play(b,best.dir,best.power,[.016,.031,.018,.055])
  check(a.winner==0 and b.winner==0 and a.table.pos==b.table.pos and a.table.rails==b.table.rails,"fixed step")

func alternate_bank(origin,destination,expected):
 # Same ball and called pocket, but not the required cushion path.
 var shot=Shots.new(2)
 var t=shot.table
 t.sunk.fill(true)
 t.sunk[0]=false
 t.sunk[8]=false
 t.pos[8]=origin
 var axis=origin.direction_to(destination)
 t.pos[0]=origin-125.*axis
 play(shot,axis,.95)
 check(t.potted==[8] and t.pos[8].distance_to(Table.POCKETS[5])<=Table.POCKET_R+.1,"same pot")
 check(t.rails==expected and shot.winner==1 and shot.reason=="rail","reject "+str(t.rails))

func rail_history():
 var table=Table.new()
 check(table.shoot(Vector2.LEFT,.35),"bounce off left cushion")
 table.tick(5.)
 check(table.rails==[[0,Vector2.LEFT]] and not table.rail,"pre-contact history does not change the normal foul rule")
 check(table.shoot(Vector2.RIGHT,.05) and table.rails.is_empty(),"clear rail history on the next shot")
 table.tick(5.)
 check(table.shoot(Vector2.DOWN,.35),"bounce off bottom cushion")
 table.tick(5.)
 check(table.rails==[[0,Vector2.DOWN]],"record the bottom cushion")
 table.rack()
 check(table.rails.is_empty(),"clean rerack")

func mistakes():
 var wrong=Shots.new(0)
 play(wrong,wrong.table.pos[0].direction_to(wrong.table.pos[14]),.44)
 check(wrong.reason=="wrong" and wrong.winner==1,"incorrect first contact")
 var scratch=Shots.new(0)
 play(scratch,scratch.table.pos[0].direction_to(Table.POCKETS[4]),.5)
 check(scratch.reason=="scratch" and scratch.winner==1,"white goes down")
 # A successful pot must still wait for a later scratch.
 var late=Shots.new(0)
 var t=late.table
 t.sunk.fill(true)
 t.sunk[0]=false
 t.sunk[1]=false
 t.pos[0]=Vector2(750,400)
 t.pos[1]=Vector2(750,250)+Vector2(1,-1).normalized()*2.*Table.R
 play(late,Vector2.UP,.78)
 check(t.potted==[1,0] and late.winner==1 and late.reason=="scratch","scratch overrides called pot")
 var end=Table.SIZE-Vector2.ONE*Table.R
 var left=Table.R-(end.x-Table.R)/Table.CUSHION
 var top=Table.R-(end.y-Table.R)/Table.CUSHION
 alternate_bank(Vector2(670,245),end,[])
 alternate_bank(Vector2(267,155),Vector2(left,end.y),[[8,Vector2.LEFT]])
 alternate_bank(Vector2(646,150),Vector2(left,top),[[8,Vector2.UP],[8,Vector2.LEFT]])

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 layouts()
 rail_history()
 mistakes()
 print("Legend shots: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

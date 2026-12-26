extends SceneTree

# Pure physics. No scenes, save files or system audio are needed.
const Table=preload("res://scripts/features/pool_table.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<18:printerr("FAIL pool physics ",label)
 return ok

func isolated():
 var table=Table.new()
 for i in range(1,16):table.sunk[i]=true
 return table

func finish(t,frames=[1./60.]):
 for i in 600:
  if not t.moving:break
  t.tick(frames[i%frames.size()])
 check(not t.moving,"shot finishes")
 check(t.vel.count(Vector2.ZERO)==16,"all balls stop")

func valid(t):
 for i in 16:
  if not t.pos[i].is_finite() or not t.vel[i].is_finite():return false
  if t.sunk[i]:continue
  var p=t.pos[i]
  if minf(p.x,p.y)<Table.R-.01 or p.x>Table.SIZE.x-Table.R+.01 or p.y>Table.SIZE.y-Table.R+.01:return false
  for j in range(i+1,16):
   if not t.sunk[j] and p.distance_to(t.pos[j])<2.*Table.R-.02:return false
 return true

func setup():
 var t=Table.new()
 check(t.pos[0]==Vector2(250,250) and t.pos[1]==Vector2(700,250),"break line")
 check(t.pos[8].distance_to(Vector2(752,250))<.2,"eight at rack centre")
 check(t.sunk.count(false)==16 and valid(t),"tight rack")
 var aim=t.trace(Vector2.RIGHT)
 check(aim.ball==1 and aim.point.distance_to(Vector2(670,250))<.02,"first contact")
 var object_path=t.trace(Vector2.RIGHT,1)
 check(object_path.ball in [10,2] and object_path.point.distance_to(t.pos[1])<.2,"object path stops at second contact")
 var side=t.trace(Vector2.UP)
 check(side.ball==-1 and side.point==Vector2(250,15),"first cushion")
 check(not t.shoot(Vector2.ZERO,1.) and not t.shoot(Vector2(INF,1),1.),"reject invalid aim")
 for power in [NAN,-.2,0.,1.2,INF]:
  check(not t.shoot(Vector2.RIGHT,power),"invalid power")
 for p in [Vector2(9.,250.),Vector2(250.,486.),Vector2(250.,NAN),Vector2(15.,15.),Vector2(500.,18.),t.pos[5]]:
  check(not t.place(p) and not t.can_place(p),"invalid placement")
 check(t.place(Vector2(300.,250.)) and t.place(Vector2(250.,250.)),"ball in hand without scratch")
 check(t.shoot(Vector2.RIGHT,1.) and not t.shoot(Vector2.UP,.5) and not t.place(Vector2(320,310)),"no double shot or mid-shot placement")
 t.tick(NAN)
 t.tick(-.1)
 check(t.pos[0]==Vector2(250,250),"invalid clocks")
 finish(t)
 check(t.first==1 and t.rail and valid(t),"break and rail")
 check(t.pos[6].distance_to(t.pos[15])>180. or t.sunk[6] or t.sunk[15],"rack opens")
 var same=Table.new()
 same.shoot(Vector2.RIGHT,1.)
 finish(same,[.016,.018,.064,.024,.05])
 check(t.pos==same.pos and t.potted==same.potted and t.first==same.first and t.rail==same.rail,"fixed-step playback")
 t.rack()
 check(not t.moving and t.sunk.count(false)==16 and t.first==-1 and t.potted.is_empty() and not t.rail,"reset")

func shots():
 for pocket in Table.POCKETS:
  var t=isolated()
  var dir=(pocket-Table.SIZE*.5).normalized()
  t.place(pocket-dir*250.)
  t.pos[4]=pocket-dir*130.
  t.sunk[4]=false
  check(t.trace(dir).ball==4,"clear path")
  t.shoot(dir,.65)
  finish(t)
  check(t.first==4 and t.potted==[4] and t.sunk[4] and not t.rail,"pot without cushion")
  check(t.shoot(dir,.5) and t.first==-1 and t.potted.is_empty(),"clear shot record")
  finish(t)
  check(t.sunk[0] and t.potted==[0] and t.first==-1,"scratch")
  check(not t.shoot(dir,.8) and t.place(Vector2(200,250)) and not t.sunk[0],"recover scratch")
 var t=isolated()
 t.shoot(Vector2.LEFT,.36)
 finish(t)
 check(t.pos[0].x>80. and not t.rail and t.first==-1,"cushion before contact does not count")
 t.rack()
 t.shoot(Vector2.RIGHT,.23)
 finish(t)
 check(t.first==-1 and t.pos[0].x<670.,"weak hit")
 t.rack()
 t.shoot(Vector2.RIGHT,.328)
 finish(t)
 check(t.first==1 and not t.rail and t.potted.is_empty(),"touch without follow-through")
 t=isolated()
 t.pos[14]=Vector2(410,270)
 t.sunk[14]=false
 t.pos[2]=Vector2(480,250)
 t.sunk[2]=false
 check(t.trace(Vector2.RIGHT).ball==14,"closest object regardless of id")
 t.shoot(Vector2.RIGHT,1.)
 t.tick(.0889)
 check(t.vel[14].y>0. and t.vel[0].y<0. and t.first==14,"glancing hit deflects")
 finish(t)
 check(valid(t),"bounds after glancing hit")
 # A 45-degree cut leaves the cue heading for the corner just after the
 # target reaches the side pocket. Both drops matter to the referee.
 t=isolated()
 t.place(Vector2(250,450))
 t.pos[14]=Vector2(250,250)+Vector2(1,-1).normalized()*(2.*Table.R)
 t.sunk[14]=false
 t.shoot(Vector2.UP,.8)
 finish(t,[.2])
 check(t.first==14 and t.potted==[14,0] and not t.rail,"ordered object pot and scratch")

func stress():
 var rng=RandomNumberGenerator.new()
 rng.seed=32613
 var t=Table.new()
 for n in 24:
  if n%6==0:t.rack()
  if t.sunk[0]:
   for k in 16:
    if t.place(Vector2(200.,50.+25.*k)):break
  var direction=Vector2.RIGHT.rotated(rng.randf_range(-.06,.06) if n%6==0 else rng.randf_range(-PI,PI))
  check(t.shoot(direction,1.),"repeat play")
  var energy=Table.SPEED*Table.SPEED
  var bounded=true
  for i in 90:
   if not t.moving:break
   t.tick(.066)
   var after=0.
   for v in t.vel:after+=v.length_squared()
   if after>energy+1. or not valid(t):
    bounded=false
    break
   energy=after
  check(bounded and not t.moving,"no overlap, tunnelling or energy gain "+str(n))

func _init():
 setup()
 shots()
 stress()
 print("Pool physics: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

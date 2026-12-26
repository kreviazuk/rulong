extends "res://tools/lights_family_test.gd"

const Island=preload("res://scripts/features/lights/islet.gd")
const Travel=preload("res://scripts/features/lights/trips.gd")
const Path=preload("res://scripts/features/lights/destination_route.gd")
const Route=preload("res://scripts/features/lights/destination_scene.gd")

func reach(nav,p):
 if not check(nav.aim(p),"reachable "+str(p)):return
 var traversable=true
 for i in 350:
  if not nav.trail:break
  nav.walk(.036)
  traversable=traversable and nav.free_point(nav.point)
 check(traversable and nav.point.distance_to(p)<.01,"collision-free trail")

func routes():
 for n in 4:
  var r=Path.new()
  r.layout(n,[11,12,13,14,15,16,17,18,11,12,13,14])
  for i in r.marks.size()+int(n==3):
   reach(r,r.approach(i))
   check(r.nearest()==i,"correct door")
   r.stick=Vector2.UP
   for j in 200:r.walk(.05)
   check(r.free_point(r.point),"blocked at boundary")
  r.stop()
  check(not r.stick and not r.trail,"cancel movement")
  check(not r.aim(Vector2(150,150)),"outside map")
  if n==2:continue
  check(not r.aim(r.marks.front()),"solid landmarks")

func trips():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo travel")
 sim.s.cash=3000
 h.open(sim,"trips",Travel)
 var f=h.game
 for i in 3:
  for first in 3:
   var second=(first+1)%3
   var t=h.s.time
   var total=h.s.cash
   f.act(h,"go",i)
   f.act(h,"bag",1)
   f.act(h,"bag",2)
   f.act(h,"sec",0)
   f.act(h,"seat",first)
   f.act(h,"fly",0)
   f.world=Route.new()
   f.world.layout(i)
   f.strolling=true
   f.act(h,"s1",first)
   check(h.data.p==3,"no remote start")
   reach(f.world,f.world.approach(first))
   f.act(h,"s1",first)
   check(h.data.p==4,"open activity")
   for j in 3:
    f.act(h,"stop",j)
    check(h.data.step==j,"walk to the checkpoint before claiming")
    reach(f.world,f.checkpoint(h))
    f.act(h,"stop",j)
    check(h.data.step==j+1 and sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"checkpoint persists")
   f.act(h,"s2",second)
   check(h.data.p==4,"no remote stamp")
   reach(f.world,f.world.approach(3+second))
   f.world=null
   f.strolling=false
   f.act(h,"s2",second)
   f.act(h,"s2",second)
   check(h.data.tr==i*3+first+1 and h.s.cash==total-Travel.DEST[i].fee-Travel.S2[i][second][2] and h.s.time==t+50,"single settlement")
   f.act(h,"home",0)
  day()
 check(h.data.sp==[1,1,1] and h.data.m.size()==6,"original book")

func island():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"resort")
 sim.s.cash=3000
 h.open(sim,"islet",Island)
 var f=h.game
 f.act(h,"buy",null)
 var copy=h.data.duplicate(true)
 check(Island.valid(copy,h.s) and not copy.has("use"),"old layout")
 for i in 4:check(f.construct(h,6+i,5+i),"new amenities")
 f.world=Route.new()
 f.world.layout(3,h.data.lots)
 f.strolling=true
 var t=h.s.time
 for i in [2,5,6,7,8,9]:
  reach(f.world,f.world.approach(i))
  var before=sim.s.time
  f.take_break(h)
  f.take_break(h)
  check(h.s.time==before+10 and sim.valid(JSON.parse_string(JSON.stringify(h.s))),"daily cap across activities")
 check(h.s.time==t+60,"all six facilities")
 for v in [[1],null,[-1,1,1,1,1,1],[0,0,0,0,0,2]]:
  copy=h.data.duplicate(true)
  copy.use=v
  check(not Island.valid(copy,h.s),"corrupt daily use rejected")
 day()
 t=h.s.time
 f.take_break(h)
 check(h.s.time==t+10,"new day")
 f.strolling=false
 f.world=null
 N.Daily.state(sim)
 sim.s.day+=150
 copy=h.data.duplicate(true)
 check(Legacy.inherit_home(sim) and copy==sim.s.extensions.lights.islet,"inherited island")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 routes()
 trips()
 island()
 print("Destination walks: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

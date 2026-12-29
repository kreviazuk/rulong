extends "res://tools/coast_test.gd"
const Atlas=preload("res://tools/atlas_helper.gd")

const Book=preload("res://scripts/features/passport/book.gd")
const Position=preload("res://scripts/features/coast_position.gd")
var street

func route(key,target):
 await tap(C+"menu")
 await tap(C+"guide")
 var start=f.point
 await Atlas.choose(self,key)
 check(f.guide.destination>=0 and start==f.point and not f.guide.enter_on_arrival,"walk to "+key)
 var step=0.
 for i in 3300:
  if f.guide.destination<0:break
  var last=f.point
  g._process(.061)
  step=maxf(step,last.distance_to(f.point))
 await frame()
 check(f.guide.destination<0 and f.point.distance_to(target)<.35 and f.stage==street and step<.48,"continuous route %s ended at %s, max step %.2f"%[key,f.point,step])

func steer(at,power=1.,radius=.28):
 for i in 410:
  if f.point.distance_to(at)<radius:break
  g.finger_axis=(at-f.point).normalized().rotated(f.stage.angle)*power
  f.tick(g,.05)
 g.finger_axis=Vector2.ZERO
 for i in 17:f.tick(g,.05)
 check(f.point.distance_to(at)<radius+.55 and f.stage==street,"steer to %s, got %s"%[at,f.point])

func lap(wood):
 var jumps=0
 var tt=wood.LOOP.duplicate()
 for target in tt:
  for i in 380:
   var gap=f.point.distance_to(target)
   if gap<.65:break
   for log_at in wood.LOGS:
    if log_at.distance_to(f.point)<3.66 and f.point.direction_to(target).dot(f.point.direction_to(log_at))>.5 and wood.jump_height==0. and wood.speed>wood.TAKEOFF_SPEED:
     f.command(g,"woods:jump")
     jumps+=1
   g.finger_axis=f.point.direction_to(target).rotated(street.angle)*clampf(gap*.16,.28,1.)
   f.tick(g,.04)
  await frame()
  check(f.point.distance_to(target)<1.5,"forest loop %s actual %s"%[target,f.point])
  if f.point.distance_to(target)>2.:break
 g.finger_axis=Vector2.ZERO
 check(jumps==2 and wood.lap.FINISH in g.s.today and "trails" in Book.read_state(g.s).paid,"both logs and bridges for one riding reward")

func dive_time(dive,seconds):
 for i in roundi(seconds*30.):dive.tick(g,1./30.)

func dive_key(dive,code,seconds):
 for down in [true,false]:
  var e=InputEventKey.new()
  e.keycode=code
  e.pressed=down
  dive.capture_input(g,e)
  dive_time(dive,seconds if down else .6)

func recover(boat):
 var dive=g.experiences.outdoor
 await tap(C+"surf:rov")
 await frame()
 check(dive.busy(),"launch from east float")
 if not dive.busy():return
 var a=dive.game
 a.action("rov:launch")
 for i in 120:
  if a.s.phase=="dive":break
  dive.tick(g,1./30.)
 check(a.s.phase=="dive","ROV submerged")
 a.action("rov:hold")
 dive_key(dive,KEY_A,6./1.65)
 dive_key(dive,KEY_W,3.65/1.65)
 dive_key(dive,KEY_R,.23)
 a.action("rov:scan")
 check(a.s.focus=="radio" and a.s.ready=="ok","radio at western reef "+str(a.s.pos))
 a.action("rov:grab")
 dive_time(dive,2.4)
 a.action("rov:return")
 dive_time(dive,5.)
 check(a.s.phase=="report" and "radio" in a.s.cargo,"mechanical arm recovery")
 dive.back(g)
 await frame()
 check(boat.tracking(g) and "rov" in Book.read_state(g.s).paid and not dive.busy(),"dive enables red boat signal")
 if dive.busy():dive.release(g)

func glance():
 var previous=f.point
 await tap(C+"menu")
 await tap(C+"guide")
 await tap(C+"back")
 if f.mode=="menu":g.back()
 check(f.mode=="walk" and previous.distance_to(f.point)<.25,"check map in place")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 slot="user://qa-wilds-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 root.size=Vector2i(1024,768) if "--tablet" in args else Vector2i(1544,696)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 3:await frame()
 street=f.stage
 check(f.active and f.at_cafe() and g.sim.path==slot,"isolated solo coast")
 var wood=street.district.forest
 var boat=f.patrol
 var sea=street.swim
 for obstacle in [boat.PORT,boat.FLOAT,boat.SPAR,boat.target]:
  check(not street.can_stand(obstacle,0.),"solid hull / buoy "+str(obstacle))
 await route("woods",wood.STABLE)
 await tap(C+"woods:ride")
 check(wood.riding,"mount at stable")
 await glance()
 check(wood.riding,"map keeps horse")
 g.finger_axis=Vector2.UP.rotated(street.angle)
 for i in 13:f.tick(g,.05)
 await tap(C+"woods:jump")
 await frame()
 check(wood.jump_height>0 and g.finger_axis!=Vector2.ZERO,"jump while steering")
 f.command(g,"woods:down")
 check(wood.riding,"cannot dismount in air")
 g.finger_axis=Vector2.ZERO
 for i in 21:f.tick(g,.05)
 await tap(C+"woods:down")
 check(not wood.riding and wood.near(f.point),"horse stays with rider")
 if "--tablet" not in args:
  await tap(C+"woods:ride")
  if wood.riding:await lap(wood)
  await tap(C+"woods:down")
 await route("swim",sea.SHORE)
 steer(Vector2(sea.SHORE.x,boat.PORT.y))
 check(sea.deep(f.point),"walk directly into sea")
 g.sim.save()
 var saved=JSON.parse_string(FileAccess.get_file_as_string(slot)).state.extensions[Position.KEY].street
 check(Vector2(saved[0],saved[1])==sea.SHORE,"restart on beach")
 steer(boat.PORT,1.,1.85)
 await tap(C+"surf:board")
 var passbook=g.venues.passport
 check(g.page==passbook.PAGE and not boat.aboard,"license required at the boat")
 if g.page==passbook.PAGE:passbook.close(g)
 check(Book.certify_tier(g.sim,Book.track_by_id("ocean"),3),"earn sea license")
 if "--tablet" not in args:
  steer(boat.FLOAT,1.,1.74)
  await recover(boat)
  steer(boat.PORT,1.,1.85)
 await tap(C+"surf:board")
 await frame()
 check(boat.aboard and boat.launch==f.point,"at the helm")
 if boat.aboard:
  steer(boat.target,.74,4.65)
  await tap(C+"surf:tow")
  check(boat.towing,"secure red boat")
  await glance()
  check(boat.aboard and boat.towing and not street.family.show_pair,"map keeps tow and camera")
  steer(boat.PORT,.63,1.6)
  check(boat.towing and boat.target.distance_to(boat.PORT)<7.,"tow follows the launch")
  var cash=g.s.cash
  await tap(C+"surf:land")
  check(boat.safe and not boat.aboard and boat.RESCUED in g.s.today and g.s.cash>cash,"return to water and record handoff")
  cash=g.s.cash
  f.command(g,"surf:land")
  check(g.s.cash==cash,"handoff cannot repeat")
 await route("rov_post",boat.POST)
 var at=f.point
 await tap(C+"surf:rov")
 await frame()
 var dive=g.experiences.outdoor
 check(dive.busy() and dive.game.s.mission==("case" if boat.RADIO in g.s.today else "radio") and f.stage==street,"beach mission by recovery state")
 var before=g.s.today.duplicate()
 dive.release(g)
 await frame()
 check(before==g.s.today and g.page==f.PAGE and f.point==at and f.stage==street,"cancel dive in place without reward")
 steer(boat.FLOAT,1.,1.74)
 check(f.action(g)=="surf:rov","swim up to floating controls")
 await route("woods",wood.STABLE)
 # If the player opens a different activity while airborne,
 # resume on the last clear side of the obstacle.
 if wood.mount(f.point):
  var last_dry=f.point
  f.point=wood.LOGS[0]
  f.show(g,"options")
  check(not wood.riding and f.point==last_dry and street.can_stand(f.point,0.),"safe landing at menu exit")
  f.show(g,"walk")
 check(g.sim.valid(g.s),"live save valid")
 g.sim.local=false
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Coast wilds: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

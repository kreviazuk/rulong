extends SceneTree
# Long simulation. Actual junction, cars, signals and crossing logic with proxy meshes.
const Traffic=preload("res://scripts/features/coast_traffic.gd")
const Junction=preload("res://scripts/features/coast_junction.gd")
const Signals=preload("res://scripts/features/coast_signals.gd")
const Town=preload("res://scripts/features/coast_town.gd")
# Both phases ask the current party about crossing dialogue and separation.
class Party extends RefCounted:
 func active():return false
 func with_ruby():return true
 func companion_offset(heading):return Vector2(cos(heading),-sin(heading))*.9

class Stage extends Node3D:
 var family=Party.new()
 var trees=[]
 var traffic=Traffic.new()
 var orbit=0.
 var elevation=0.
 var zoom=6.
 func model(_key,pos,ry=0.,_sz=1.,_role=0,_variant=0.):
  var m=MeshInstance3D.new()
  m.position=pos
  m.rotation.y=ry
  add_child(m)
  return m
class Family extends RefCounted:
 var stage=Stage.new()
 var sim=stage.family
 var stroll=stage.family
 var heading=PI*.5
 var point=Vector2(Town.CURB,Town.STRIPES+.45)
 var mode="walk"
 func speak(_line):pass
 func show(_g,v):mode=v

var releases=0
var walk_steps=0
var unassisted_steps=0
var finish_hold=0
var min_travel=INF
var max_resume=0.
var moved=PackedFloat64Array()
var min_gap=INF
var min_clearance=INF
var clearing=0
var steps=0
var seconds=0.
var completed=0
var extended=0
var waits=[0,0,0,0,0]
var failures=0
var max_wait=0.
var now=0.
var sid=0

func fail(why):
 failures+=1
 print("ERROR ",why," case=",sid," t=",now)
 return false

func inspect(t,lights,point,was_phase:int):
 var j=t.junction
 var walk=j.phase==Junction.WALK or j.phase==Junction.FINISH
 var green=j.phase==Junction.GREEN
 var resumed=green and was_phase==Junction.FINISH
 lights.update(j.phase,j.remaining())
 if was_phase!=j.phase:
  if lights.vehicle.get_shader_parameter("active_lens")!=j.light() or lights.pedestrian.get_shader_parameter("walk")!=walk:return fail("lamp mismatch")
  if resumed:releases+=1
 var inside=absf(point.x)<6.88
 if inside and not walk:return fail("vehicle release while family in road")
 if j.may_start() and (not walk or j.remaining()<6.799):return fail("unsafe start")
 if walk:walk_steps+=1
 if inside and not t.assisted:unassisted_steps+=1
 if inside and j.phase==Junction.FINISH and j.elapsed>=Junction.FINISH_TIME-.0001:finish_hold+=1
 var occupied=false
 for i in t.cars.size():
  var a=t.cars[i]
  if a.direction==0.:continue
  moved[i]+=a.travel
  var z=a.body.position.z
  var front=t.cars[a.lead]
  var gap=fposmod((front.body.position.z-z)*a.direction,t.LENGTH)-a.half.y-front.half.y
  min_gap=minf(min_gap,gap)
  if gap<-.0001:return fail("queue overlap")
  if a.speed<0. or not is_finite(z):return fail("invalid motion")
  var free=absf(z+29.)-a.half.y-2.39
  if free<0.:occupied=true
  if walk:
   min_clearance=minf(min_clearance,free)
   if free<0.:return fail("car in pedestrian phase")
  if inside and absf(z+29.)<a.half.y+.76 and absf(a.body.position.x-point.x)<a.half.x+.31:return fail("collision")
 if resumed and occupied:return fail("green released onto occupied crossing")
 if occupied and j.phase==Junction.CLEAR:clearing+=1
 if inside and t.blocks(point):return fail("controller collision")
 return true

func simulate(f,lights,quality,hour,rush,wet):
 var t=f.stage.traffic
 t.setup(f.stage,quality)
 moved.resize(t.cars.size())
 moved.fill(0.)
 var left=-1.
 var in_x=false
 t.wet=wet
 t.rush=rush
 var town=Town.new()
 var j=t.junction
 var rng=RandomNumberGenerator.new()
 rng.seed=3491+sid
 var due=rng.randf_range(0.,22.)
 var started_at=0.
 var seq=0
 var freeze=0.
 var cycling=false
 var completed_before=completed
 now=0.
 while now<300. or cycling or f.mode!="walk" or freeze>0.:
  var dt=[.05,.033333,.016667,rng.randf_range(.008,.05)][sid%4]
  if now>340.:return fail("stuck")
  var before=j.phase
  if f.mode=="walk" and now>=due and now<276.:
   waits[before]+=1
   if not town.command(f,f,"cross") or f.mode!="wait":return fail("bad request")
   started_at=now
   cycling=true
  if f.mode=="wait":
   if now-started_at>25.:return fail("timeout waiting to cross")
   town.cross_tick(f,f,dt)
   if f.mode=="cross":
    if j.phase!=Junction.WALK or t.occupied():return fail("unsafe transfer")
    max_wait=maxf(max_wait,now-started_at)
  elif f.mode=="cross":
   if seq%6==3 and absf(f.point.x)<.075 and freeze==0.:
    # Pause mid-road for longer than WALK + FINISH. Drop automated protection
    # for some probes so the crossing must be held solely by the family bounds.
    freeze=12.
    if seq%12==3:t.assisted=false
    extended+=1
   if freeze>0.:
    freeze-=dt
   else:
    town.cross_tick(f,f,dt)
   if f.mode=="walk":
    if absf(f.point.x+town.side*Town.CURB)>.001 or t.assisted:return fail("wrong curb")
    freeze=0.
    completed+=1
    seq+=1
    due=now+[0.,1.8,4.66,8.15,12.55,17.1,rng.randf_range(0.,27.)][seq%7]
  t.offset=f.stage.family.companion_offset(f.heading)
  t.tick(dt,f.point,Vector3.ZERO,hour)
  steps+=1
  seconds+=dt
  now+=dt
  if hour==0:
   for b in t.beams:
    if b.visible:return fail("daylight beams")
  if not inspect(t,lights,f.point,before):return false
  var prior=in_x
  in_x=absf(f.point.x)<6.88
  if prior and not in_x:left=now
  if left>=0.:
   if now-left>Junction.WALK_TIME+Junction.FINISH_TIME+1.:return fail("late green")
   if j.phase==Junction.GREEN:
    max_resume=maxf(max_resume,now-left)
    left=-1.
  if f.mode=="walk" and before==Junction.FINISH and j.phase==Junction.GREEN:cycling=false
 for i in t.cars.size():
  if t.cars[i].direction!=0.:
   min_travel=minf(min_travel,moved[i])
   if moved[i]<t.LENGTH:return fail("car stalled")
 if completed-completed_before<7 or j.cycles<7:return fail("liveness")
 return true

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var start=Time.get_ticks_msec()
 var lights=Signals.new()
 for hour in 3:
  for rush in [false,true]:
   for wet in [false,true]:
    for quality in 3:
     var f=Family.new()
     lights.setup(f.stage)
     sid+=1
     simulate(f,lights,quality,hour,rush,wet)
     f.stage.free()
 if finish_hold==0 or unassisted_steps==0 or 0 in waits:fail("missing coverage")
 print("held_steps=",finish_hold," min_travel=",min_travel," max_green_resume=",max_resume)
 print("runs=",sid," sim_s=",seconds," steps=",steps," walk_steps=",walk_steps," requests_by_phase=",waits)
 print("safe_crossings=",completed," extended=",extended," unassisted_steps=",unassisted_steps," releases=",releases," clearing_steps=",clearing)
 print("max_wait=",max_wait," min_gap=",min_gap," min_stripe_gap=",min_clearance," elapsed_ms=",Time.get_ticks_msec()-start," failures=",failures)
 quit(1 if failures else 0)


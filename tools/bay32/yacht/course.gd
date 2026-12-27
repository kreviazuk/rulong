extends SceneTree

# Reproducible sea trial. Only the helm and throttle change here. The same
# course is also driven through the activity (including its own input gates).
const Boat=preload("res://scripts/features/bay32/yacht/rules/physics.gd")
const STEP=1./30.

static func pilot(b,returning):
 var delta=b.HOME+Vector2(.7,0.)-b.pos if returning else b.RESCUE-b.pos
 var gap=delta.length()-(0. if returning else 5.2)
 var sign_=-1. if returning else 1.
 var bearing=atan2(delta.x*sign_,-delta.y*sign_)
 if returning and gap < 7.:bearing=deg_to_rad(15.)
 var steer=clampf(2.5*angle_difference(b.heading,bearing)-b.yaw_rate*.65,-1.,1.)
 var speed=clampf(gap*.64,0.,4. if returning else 8.)
 var throttle=speed/(b.REVERSE_SPEED if returning else b.MAX_SPEED)
 return Vector2(throttle,steer)*sign_

static func arrived(b,returning):
 if returning:return b.can_dock() and b.velocity.length()<1.
 return b.pos.distance_to(b.RESCUE)<=6.3 and b.velocity.length()<.9

# Seconds, engine and helm. North out of the berth, port around the first
# marker, starboard into the wreck shallows. Coast before turning for home.
const SURVEY=[
 [3.2,.5,0.],[.75,.5,-1.],[4.8,.5,0.],[1.5,.44,1.],
 [.6,.3,0.],[.6,.1,0.],[4.5,0.,0.],
 [2.2,.5,1.],[5.1,.45,0.],[.45,.45,1.],[3.9,.4,0.],[5.,0.,0.]
]

static func wreck():
 var b=Boat.new()
 var result={"distance":0.,"speed_min":INF,"gap":INF,"peak":0.}
 for leg in SURVEY.size():
  var command=SURVEY[leg]
  for i in roundi(command[0]/Boat.STEP):
   var previous=b.pos
   b.step(Boat.STEP,command[1],command[2])
   result.distance+=previous.distance_to(b.pos)
   result.speed_min=minf(result.speed_min,b.speed)
   result.peak=maxf(result.peak,b.speed)
   for disc in Boat.HULL:
    var p=b.pos+b.forward()*disc.x
    for buoy in Boat.BUOYS:
     result.gap=minf(result.gap,p.distance_to(buoy)-Boat.BUOY_RADIUS-disc.y)
    for jetty in Boat.PIERS:
     result.gap=minf(result.gap,p.distance_to(p.clamp(jetty.position,jetty.end))-disc.y)
    result.gap=minf(result.gap,p.distance_to(Boat.WRECK)-Boat.WRECK_RADIUS-disc.y)
  if leg==6:
   result.range_m=b.pos.distance_to(Boat.WRECK)
   result.onsite=result.range_m<=12. and b.velocity.length()<=1.8
 result.docked=b.can_dock() and cos(b.heading)<0.
 result.hits=b.hits
 return result

func _init():
 var b=Boat.new()
 var failures=0
 for returning in [false,true]:
  for i in 1200:
   var axes=pilot(b,returning)
   b.step(STEP,axes.x,axes.y)
   if arrived(b,returning):break
  print("returning=",returning," at=",b.pos," course=",rad_to_deg(b.heading)," speed=",b.speed," hits=",b.hits)
  if not arrived(b,returning) or b.hits!=0:failures+=1
  for i in 66:b.step(STEP,0.,0.)
  b.guard_rescue=false
 var run=wreck()
 print("SURVEY ",run)
 if not run.onsite or not run.docked or run.hits!=0 or run.gap<=0. or run.speed_min<-.0001:failures+=1
 print("Yacht course: 3 checks, failures=",failures)
 quit(mini(1,failures))

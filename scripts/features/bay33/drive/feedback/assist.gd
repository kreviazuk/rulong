extends RefCounted

# Optional steering and stopping assistance on the northbound avenue.
# The driver still supplies power, changes gear and can steer away at any time.
const Rules=preload("../rules/drive.gd")
const LANE=1.86
const STAGING=Rules.BAY.y-4.5
var active=false
var _lane=LANE
var _reversing=false

func available(f,m):
 if m.rules.docked or m.rules.fuel<=0.:return false
 if m.rules.gear<0:return m.rules.aligned(f.point,f.heading)
 var z=f.point.y
 if z<STAGING-.3 or z>15. or absf(f.heading)>.32:return false
 if z> -17.:return absf(f.point.x-LANE)<.78
 if z> -41.:return f.point.x>1. and f.point.x<5.16
 # Leave enough distance to straighten before the two bollards.
 if z> -48.:return absf(f.point.x-Rules.BAY.x)<1.1 and absf(f.heading)<.19
 return absf(f.point.x-Rules.BAY.x)<.21 and absf(f.heading)<.07

func toggle(f,m):
 if active:active=false
 elif available(f,m):
  # A driver already in the outer lane should not cut back into traffic.
  _lane=clampf(f.point.x,LANE,Rules.BAY.x) if f.point.y< -17. else LANE
  _reversing=false
  active=true
 else:m._say("Head north on the avenue",2.)

func apply(f,m,dt):
 if not active:return
 var reverse=m.rules.gear<0
 if not is_zero_approx(m.controls.axis()) or m.rules.fuel<=0. or m.rules.docked:
  active=false
  return
 if reverse and not _reversing and not m.rules.aligned(f.point,f.heading):
  active=false
  m._say("Go past the bay first",2.)
  return
 _reversing=reverse
 # Follow the lane past the parked car, then move out after the crossing.
 var z=f.point.y
 var x=lerpf(_lane,Rules.BAY.x,smoothstep(31.,40.,-z))
 var aim=clampf(atan2(x-f.point.x,2.35),-.38,.38)
 m.steer=clampf(3.8*(aim+m.rules.gear*f.heading),-1.,1.)
 # Limit speed with lift-off, then reserve one frame of reaction distance.
 # All motion, wet braking and collision responses still pass through step().
 var speed=absf(m.speed)
 var limit=2.1 if reverse else lerpf(6.8,3.1,smoothstep(22.,43.,-z))
 if speed>=limit:m.throttle=false
 var remaining=Rules.BAY.y-z if reverse else z-STAGING
 var decel=11.8*(.82 if f.stage.rain else 1.)
 if remaining<=maxf(.12,speed*dt+.5*speed*speed/decel):
  m.throttle=false
  m.brake=true

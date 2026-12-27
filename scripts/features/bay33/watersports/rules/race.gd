extends RefCounted

# One local heat, with no reference to the host or the player's save. All
# distances are metres. Forward is -Z, so the same chart drives the camera,
# gate crossings, wake, instruments and the instructor.
enum { SURF, SAIL, JET, PARASAIL, VOLLEY }
const LIMITS = [22., 34., 25., 24., 0.]
const SAIL_MARKS = [
 Vector3(3,0,-14), Vector3(-3.5,0,-29), Vector3(3.5,0,-44), Vector3(-2,0,-59)]
const SLALOM = [
 Vector3(-3.2,0,-12), Vector3(3.6,0,-24), Vector3(-3.6,0,-36),
 Vector3(3.4,0,-48), Vector3(-2,0,-60)]
const RINGS = [
 Vector3(2.4,4.6,-14), Vector3(-2.7,7,-29), Vector3(2.9,4.2,-43), Vector3(-2,6,-56)]
const BALL_RADIUS = .18
const NET_HEIGHT = 2.1
const GRAVITY = 9.81
const COURT = Vector2(4,8)
const FINISH = -70.
const SHORE = -76.

var sport := SURF
var practice := false
var time := 0.
var limit := 0.
var done := false
var won := false
var reason := ""
var score := 0
var progress := 0
var gates := []
var radius := 0.
var pos := Vector3.ZERO
var speed := 0.
var lean := 0.
var wind := 0.
var trim := 0.
var target := 0.
var wave := 0.
var hint := ""
var riding := false
var crest_z := -36.
var danger := 0.
var recoveries := 0
var recovery := 0.

var ball := Vector3.ZERO
var rival := Vector3.ZERO
var landing := Vector3.ZERO
var rally := 0
var points := 0
var against := 0
var serving := false
var incoming := false
var swing := 0.
var rival_swing := 0.
var net_hits := 0
var returns := 0

var _held := false
var _side := 0.
var _rise := 0.
var _quality := 0.
var _caught := 0.
var _flight := 0.
var _duration := 0.
var _launch_pos := Vector3.ZERO
var _velocity := Vector3.ZERO
var _jump := 0.
var _break := 0.
var _reaction := 0.

func reset(which:int, training:bool):
 sport = clampi(which,SURF,VOLLEY)
 practice = training
 time = 0.
 limit = 0. if practice else LIMITS[sport]
 done = false
 won = false
 reason = ""
 score = 0
 progress = 0
 gates = [[],SAIL_MARKS,SLALOM,RINGS,[]][sport].duplicate()
 radius = [0.,2.35,2.2,2.,0.][sport] + (.45 if practice and not gates.is_empty() else 0.)
 pos = Vector3.ZERO
 speed = 0.
 lean = 0.
 wind = 0.
 trim = 0.
 target = 0.
 wave = 0.
 hint = ["crest","trim_up","throttle","lift","serve"][sport]
 riding = false
 crest_z = -36.
 danger = 0.
 recoveries = 0
 recovery = 0.
 ball = Vector3.ZERO
 rival = Vector3.ZERO
 landing = Vector3.ZERO
 rally = 0
 points = 0
 against = 0
 serving = false
 incoming = false
 swing = 0.
 rival_swing = 0.
 net_hits = 0
 returns = 0
 _held = false
 _side = 0.
 _rise = 0.
 _quality = 0.
 _caught = 0.
 _flight = 0.
 _duration = 0.
 _launch_pos = Vector3.ZERO
 _velocity = Vector3.ZERO
 _jump = 0.
 _break = 0.
 _reaction = 0.
 match sport:
  SURF: pos.z = -44.
  SAIL: _wind()
  JET: target = .63
  PARASAIL: target = gates[0].y*.1
  VOLLEY: _serve()
 if sport < PARASAIL: pos.y = water_height(pos.x,pos.z)

func step(dt:float, stick:Vector2, action:bool):
 if done or dt <= 0. or not is_finite(dt) or not stick.is_finite(): return
 var tap := action and not _held
 _held = action
 stick = stick.limit_length(1.)
 time += dt
 recovery = maxf(0.,recovery-dt)
 match sport:
  SURF: _surf(dt,stick.x,tap)
  VOLLEY: _volley(dt,stick,tap)
  _: _course(dt,stick,action)
 if limit > 0. and time >= limit and not done: _finish("timeout")

func _finish(why:String):
 done = true
 reason = why
 won = why == "win"
 if won and sport != VOLLEY:
  var pace := maxf(0.,1.-time/LIMITS[sport])
  score = mini(999,score+100+roundi(pace*250.))

func _rescue(why:String):
 if not practice:
  _finish(why)
  return
 # Practice starts at the last safe mark with no new time limit or
 # duplicate points. In particular, never credit a missed ring as a pass.
 recoveries += 1
 recovery = 1.
 _side = 0.
 _rise = 0.
 speed = 0.
 danger = 0.
 lean = 0.
 trim = 0.
 pos = gates[progress-1] if progress > 0 else Vector3.ZERO
 if sport == SURF:
  pos.z = -44.
  riding = false
  _quality = 0.
  score = 0
  hint = "crest"
 if sport < PARASAIL: pos.y = water_height(pos.x,pos.z)

# This is the same displacement sampled by the water shader.
func water_height(x:float,z:float) -> float:
 var d := z-crest_z-.32*sin(.55*x)
 var lift := 1.05*exp(-.48*d*d) if sport == SURF else 0.
 return (sin(x*.69+time*1.8+z*.31)*.06+sin(z*1.14+time*2.7)*.095+lift)*clampf((78.+z)/6.,0.,1.)

func _surf(dt:float,stick:float,tap:bool):
 if not riding:
  # A new swell approaches from behind every four seconds. Waiting for
  # the next set costs time but never forces the rider to stand.
  crest_z = -36.-fmod(time,4.)*4.
  wave = maxf(0.,1.-absf(crest_z-pos.z)*.13)
  trim = wave
  target = .84
  hint = "stand" if wave >= target else "crest"
  pos.y = water_height(pos.x,pos.z)
  if tap and (wave >= target or (practice and wave >= .74)):
   riding = true
   _caught = time
   score = roundi(100.*wave)
   trim = 0.
   target = 0.
   hint = "balance"
  return
 var t := time-_caught
 target = .67*sin(1.56*t)+.14*sin(2.8*t)
 trim = clampf(trim+stick*dt*1.94,-1.,1.)
 var error := trim-target
 var safe := .57 if practice else .41
 # A brief wobble is recoverable. Sustained imbalance tips the board.
 danger = clampf(danger+dt*((.95+absf(error)*.42) if absf(error)>safe else -1.5),0.,1.)
 hint = "balance" if absf(error)<.24 else ("left" if error>0. else "right")
 lean = clampf(trim+.37*error,-1.,1.)
 speed = move_toward(speed,4.2-.9*absf(error),dt*5.)
 pos.x += dt*(trim*1.65+wind*.4)
 pos.z = maxf(SHORE,pos.z-speed*dt)
 wind = .48*sin(t*1.3)
 wave = .78+.22*sin(t*3.8)
 crest_z = lerpf(crest_z,pos.z+.46+.18*sin(t*3.8),minf(1.,dt*7.))
 pos.y = water_height(pos.x,pos.z)
 _quality += maxf(0.,1.-absf(error))*speed*dt
 score = roundi(100.*maxf(0.,1.-absf(fmod(_caught,4.)-2.)*.52)+_quality*17.)
 if danger >= 1.: _rescue("fall")
 elif pos.z <= SHORE: _finish("win")

func _wind():
 wind = .75*sin(1.18+time*.87)+.21*sin(time*1.71)
 target = wind

func _course(dt:float,stick:Vector2,action:bool):
 var from := pos
 var lateral := 0.
 var dx:float = gates[progress].x-pos.x if progress < gates.size() else -pos.x
 hint = "steer" if absf(dx)<.8 else ("right" if dx>0. else "left")
 match sport:
  SAIL:
   _wind()
   # The sheet stays where the player left it. Sailing against the wind
   # spills power; the instructor's trim assist is slower than manual trim.
   if absf(stick.y)>.08: trim = clampf(trim-stick.y*1.8*dt,-1.,1.)
   elif action: trim = move_toward(trim,target,.68*dt)
   var error := trim-target
   var power := 1.-smoothstep(.16,.94,absf(error))
   if absf(error)>.34: hint = "trim_up" if error<0. else "trim_down"
   speed = move_toward(speed,power*(4.3+absf(wind)),dt*3.2)
   lateral = stick.x*minf(4.35,speed*1.55)+speed*.09*wind
  JET:
   # At full throttle the ski planes and steers less sharply. Coasting
   # between the poles tightens the turn and preserves the racing line.
   speed = move_toward(speed,10. if action else 0.,dt*(5.2 if action else 4.6))
   trim = speed*.1
   target = .63 if progress < gates.size() else 1.
   if trim < .38: hint = "throttle"
   elif trim > target+.11: hint = "ease"
   lateral = stick.x*minf(speed*1.45,6.)*(1.-.52*smoothstep(6.5,10.,speed))
  PARASAIL:
   wind = .67*sin(time*.78)
   lateral = stick.x*4.25+wind*.55
   speed = move_toward(speed,4.35,dt*3.6)
   var land := progress >= gates.size()
   target = 0. if land else gates[progress].y*.1
   # The tow rope filters winch input. After the final ring release
   # tension for a flared descent into the landing lane.
   _rise = move_toward(_rise,3. if action else -2.5,dt*8.)
   pos.y = clampf(pos.y+_rise*dt,0.,10.)
   trim = pos.y*.1
   if land: hint = "land"
   elif absf(target-trim)>.07: hint = "lift" if target>trim else "lower"
   if not land and pos.z < -6. and pos.y <= .1:
    _rescue("splash")
    return
 _side = move_toward(_side,lateral,dt*(17. if sport == JET else 12.))
 lean = clampf(_side/4.6,-1.,1.)
 pos.x += _side*dt
 pos.z = maxf(FINISH,pos.z-speed*dt)
 if sport != PARASAIL: pos.y = water_height(pos.x,pos.z)
 if absf(pos.x)>9.:
  _rescue("boundary")
  return
 if progress < gates.size():
  var gate:Vector3 = gates[progress]
  if pos.z <= gate.z:
   # Intersect the path with the mark plane, independent of step length.
   var cross := from.lerp(pos,clampf((from.z-gate.z)/maxf(.00001,from.z-pos.z),0.,1.))
   var miss := Vector2(cross.x-gate.x,cross.y-gate.y if sport==PARASAIL else 0.).length()
   if miss > radius:
    _rescue("gate")
    return
   progress += 1
   score += roundi((620.-225.*miss/radius)/gates.size())
 if pos.z <= FINISH:
  if sport == PARASAIL and pos.y > .8: _rescue("gate")
  else: _finish("win")

# Volleyball uses the same ballistic solution for the world position, floor
# marker, net test and jump cue. A held button cannot serve or hop repeatedly.
func _serve():
 pos = Vector3(0,0,5.)
 rival = Vector3(0,0,-4.)
 ball = pos+Vector3(-.27,1.28,-.32)
 landing = ball
 serving = true
 incoming = false
 hint = "serve"
 rally = 0
 speed = 0.
 lean = 0.
 swing = 0.
 rival_swing = 0.
 _flight = 0.
 _jump = 0.
 _break = 0.
 trim = 0.
 target = .7

func _launch(start:Vector3, end:Vector3, duration:float, to_player:bool):
 serving = false
 incoming = to_player
 ball = start
 _launch_pos = start
 landing = end
 _duration = duration
 _flight = 0.
 _velocity = (end-start)/duration+Vector3.UP*(.5*GRAVITY*duration)
 _reaction = .18+.24*float(rally)
 hint = "receive" if incoming else "aim"

func _point(ours:bool, message:String):
 if ours: points += 1
 else: against += 1
 score = mini(999,points*215+mini(200,returns*35)+maxi(0,points-against)*45)
 hint = message
 _break = .84
 incoming = false
 trim = 0.
 if points >= 3 or against >= 3: _finish("win" if ours else "defeat")

func _rival_return():
 rival_swing = 1.
 rally += 1
 var side := 1. if (points+against+(rally>>1))%2 == 0 else -1.
 var zone := Vector3(2.45*side,BALL_RADIUS,3.2+float((points+rally)%4))
 _launch(ball,zone,2.02 if practice else 1.77,true)

func _spike(stick:Vector2):
 swing = 1.
 returns += 1
 rally += 1
 # A soft touch goes cross court. Harder lateral aim flattens the arc;
 # at full stretch a late contact can sail outside the line.
 var dx := -signf(pos.x)*2.8 if absf(stick.x)<.3 else 3.45*stick.x
 var reach := absf(ball.x-pos.x)
 if not practice and reach>1. and absf(stick.x)>.83: dx = signf(stick.x)*4.55
 var zone := Vector3(dx,BALL_RADIUS,-5.5+stick.y*1.45)
 _launch(ball,zone,1.6-.32*absf(stick.x),false)

func _volley(dt:float,stick:Vector2,tap:bool):
 swing = move_toward(swing,0.,dt*3.4)
 rival_swing = move_toward(rival_swing,0.,dt*3.4)
 if _break > 0.:
  _break -= dt
  if _break <= 0.: _serve()
  return
 if serving:
  if tap:
   swing = 1.
   _launch(ball,Vector3(3.*stick.x,BALL_RADIUS,-5.3),1.9,false)
  return
 if tap and incoming and _jump<=0.: _jump = .84
 _jump = maxf(0.,_jump-dt)
 pos.y = maxf(0.,.5*GRAVITY*_jump*(.84-_jump))
 if pos.y > .05: hint = "aim"
 speed = stick.length()*(2.3 if _jump>0. else 5.65)
 lean = move_toward(lean,stick.x,dt*7.)
 var motion := stick.normalized()*speed*dt
 pos.x = clampf(pos.x+motion.x,-COURT.x,COURT.x)
 pos.z = clampf(pos.z+motion.y,.32,COURT.y)
 _flight = minf(_duration,_flight+dt)
 var old := ball
 ball = _launch_pos+(_velocity-Vector3.UP*(.5*GRAVITY*_flight))*_flight
 if old.z*ball.z<=0. and old.z!=0.:
  var crossing := old.lerp(ball,old.z/(old.z-ball.z))
  if absf(crossing.x) <= COURT.x+BALL_RADIUS and crossing.y <= NET_HEIGHT+BALL_RADIUS:
   net_hits += 1
   if crossing.y <= NET_HEIGHT:
    ball = crossing
    _point(incoming,"net")
    return
   # Clipping the tape kills horizontal velocity but the ball can still
   # drop over to the other side. Recompute the marker for that short lob.
   var side := 1. if incoming else -1.
   var tip := Vector3(crossing.x,NET_HEIGHT+BALL_RADIUS,side*.05)
   _launch(tip,Vector3(tip.x,BALL_RADIUS,1.7*side),.8,incoming)
 var left := _duration-_flight
 if incoming:
  trim = clampf(1.-left/1.45,0.,1.)
  if _jump <= 0.: hint = "jump" if left <= .9 and left >= .28 else "receive"
  var reach := 1.95 if practice else 1.6
  var dist := Vector2(ball.x-pos.x,ball.z-pos.z).length()
  if _jump>0. and ball.z>0. and dist<reach and absf(ball.y-pos.y-1.72)<.58 and left<.55:
   _spike(stick)
   return
 else:
  trim = 0.
  # The opponent reads the shot after a reaction delay. Lengthen a
  # rally or aim for the vacant side to get past their block.
  if _flight>=_reaction:
   var goal := landing.lerp(_launch_pos,.14)
   goal.y = 0.
   goal.z = clampf(goal.z,-COURT.y,-.32)
   goal.x = clampf(goal.x,-COURT.x,COURT.x)
   rival = rival.move_toward(goal,dt*maxf(1.3,3.25-float(rally)*.36))
  if ball.z < 0. and left < .4 and ball.distance_to(rival+Vector3.UP*1.68)<1.05:
   _rival_return()
   return
 if left <= 0.:
  var out := absf(ball.x)>COURT.x or absf(ball.z)>COURT.y
  _point(incoming if out else not incoming,"out" if out else ("missed" if incoming else "point"))

# The rental instructor observes the same state as the player. Return
# ordinary controls only; no state changes, snapped poses or free points.
func guide() -> Array:
 var stick := Vector2.ZERO
 var action := false
 if done: return [stick,action]
 if sport == SURF:
  if riding: stick.x = clampf((target-trim)*7.,-1.,1.)
  else: action = wave >= .97
 elif sport == VOLLEY:
  if serving: action = true
  elif incoming:
   var left := _duration-_flight
   var aim := landing.lerp(_launch_pos,.12)
   stick = Vector2(aim.x-pos.x,aim.z-pos.z).limit_length(1.)
   action = left<=.71 and _jump<=0. and left>.36
   if _jump>0.: stick = Vector2(-signf(aim.x)*.81,0.)
 else:
  var goal:Vector3 = gates[progress] if progress<gates.size() else Vector3(0,0,FINISH)
  stick.x = clampf((goal.x-pos.x-.15*_side)*.92,-1.,1.)
  match sport:
   SAIL: stick.y = clampf((trim-target)*8.,-1.,1.)
   # Separate the on/off thresholds to show a human throttle rhythm
   # instead of flickering the action button at the simulation rate.
   JET: action = progress >= gates.size() or speed < (7.2 if _held else 5.25)
   PARASAIL: action = progress < gates.size() and pos.y+.27*_rise < goal.y+(.35 if _held else -.35)
 return [stick.limit_length(1.),action]

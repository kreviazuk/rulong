extends SceneTree

# Input-only runs at two frame rates. Do not inject a position or create a save.
const Game=preload("res://scripts/features/bay33/trails/main.gd")
var failed=0

func _init():
 for dt in [1./60.,.093]:
  for route in [-1,1]:
   var best=_run("time",route,dt,false,true)
   var clean=_run("time",route,dt,true,false)
   var casual=_run("free",route,dt,false,true)
   var slow=_run("practice",route,dt,false,false)
   _check(best.hits==0 and best.passed==5,"straight run misses flags")
   _check(best.elapsed>Game.TARGETS.horse,"throttle alone misses the time target")
   _check(clean.hits==5 and clean.elapsed<=Game.TARGETS.horse,"starter pony can win")
   _check(casual.passed==0 and slow.passed==0,"flags disabled outside time trial")
   _check(absf(best.elapsed-casual.elapsed-5.*Game.Ride.FLAG_COST)<.0001,"penalties match")
   print("dt=",dt," side=",route," straight=",best.elapsed," five flags=",clean.elapsed)
 _run("time",-1,.043,true,false,true)
 var trial=Game.Ride.new()
 trial.begin(Game.Track.new(),"bike","time")
 _check(not trial.state.flags,"bike rules unchanged")
 print("Flag tests failures=",failed)
 quit(mini(1,failed))

func _check(ok,message):
 if not ok:
  failed+=1
  print("FAIL ",message)

func _run(mode,route,dt,steer_flags,trained,retry=false):
 var run=Game.Ride.new()
 var track=Game.Track.new()
 run.begin(track,"horse",mode,{"level":10,"bond":100} if trained else {})
 var st=run.state
 var repeated=false
 var jumped=false
 for i in 4500:
  if st.finished or st.fault!="":break
  var direction=run.flag_direction() if steer_flags else 0
  if st.s>=144. and st.branch==0:direction=route
  var takeoff=not jumped and st.can_jump and track.LOG-st.s<st.speed*.55
  run.step(dt,{"gas":true,"steer":direction,"action":takeoff})
  jumped=jumped or takeoff
  if retry and not repeated and st.s>68.:
   var elapsed=st.elapsed
   run.retry()
   repeated=true
   _check(st.passed==1 and st.hits==1 and st.elapsed==elapsed+run.RETRY_COST,"retry keeps first flag")
 if retry:_check(repeated and st.hits==5 and st.passed==5,"retry does not repeat a flag")
 _check(st.finished and st.branch==route,"finish %s at %s fault %s"%[mode,st.s,st.fault])
 return st

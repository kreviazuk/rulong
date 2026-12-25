extends SceneTree

# --headless --audio-driver Dummy -s tools/taxi_routes_test.gd -- --smoke
const City=preload("res://scripts/city.gd")
const Street=preload("res://scripts/features/taxi_street.gd")
const Dispatch=preload("res://scripts/features/taxi_dispatch.gd")
const STATION=14
var stops={}
var checks=0
var failures=0
var departures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<16:printerr("FAIL taxi routes ",label)
 return ok

# Count segments without using the suggested route. The same distances also
# decide which original destinations are far enough for a passenger update.
func distances(start):
 var queue=[start]
 var steps={}
 steps[start]=0
 var head=0
 while head<queue.size():
  var cell=queue[head]
  head+=1
  for d in Street.STEP.size():
   if not Street.open_road(cell,d):continue
   var neighbor=cell+Street.STEP[d]
   if steps.has(neighbor):continue
   steps[neighbor]=steps[cell]+1
   queue.append(neighbor)
 return steps

func drivable(path,start,goal):
 if path.is_empty() or path.front()!=start or path.back()!=goal:return false
 for i in range(1,path.size()):
  var d=Street.STEP.find(path[i]-path[i-1])
  if d<0 or not Street.open_road(path[i-1],d):return false
 return true

func station_routes():
 var goal=stops[STATION]
 for row in City.GRID.size():
  for x in Street.X.size():
   var start=Vector2i(x,row)
   var path=Street.route(start,goal)
   var shortest=distances(start).get(goal,-1)
   check(drivable(path,start,goal),"legal road to station from "+str(start))
   check(shortest>=0 and path.size()-1==shortest,"shortest station route from "+str(start))

func alternatives(cell,pickup,original,kind):
 var label="%s from %d at %s toward %d"%[kind,pickup,str(cell),original]
 var choices=Dispatch.candidates(stops,cell,pickup,original,kind)
 if not check(choices is Array and not choices.is_empty(),label+" has options"):return
 for id in choices:
  var option=label+" stop "+str(id)
  if not check(id is int and stops.has(id),option+" is a station ID"):continue
  var goal=stops[id]
  check(id!=pickup and id!=original and goal!=cell,option+" is a different stop")
  var path=Street.route(cell,goal)
  check(drivable(path,cell,goal),option+" reachable")
  if kind=="via":
   var end=stops[original]
   check(end not in path,option+" reached before original destination")
   check(drivable(Street.route(goal,end),goal,end),option+" continues to original destination")

func passenger_updates():
 for pickup in stops:
  var start=stops[pickup]
  var lengths=distances(start)
  var prior=departures
  for original in stops:
   if original==pickup or lengths.get(stops[original],-1)<3:continue
   # The driver can take either open road, including the wrong first turn.
   for d in Street.STEP.size():
    if not Street.open_road(start,d):continue
    var cell=start+Street.STEP[d]
    departures+=1
    for kind in ["change","via"]:alternatives(cell,pickup,original,kind)
  check(departures>prior,"eligible departures from "+str(pickup))

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 for row in City.GRID.size():
  for col in City.GRID[row].size():
   stops[City.GRID[row][col]]=Vector2i(2*col+1,row)
 if check(stops.size()==15 and stops.has(STATION),"full town stop map"):
  station_routes()
  passenger_updates()
 print("Taxi routes: ",departures," departures, ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends "res://scripts/features/lights/landmarks_art.gd"

# Decorative props stand beside the route goal. Only the new permanent
# structure changes the walking grid. A kiosk must never block a doorway.
const News=preload("res://scripts/features/lights/gazette.gd")
const TITLES={0:"Restore power",14:"Hear them out",15:"Lost pet",16:"Street show",17:"Join wedding"}
var booth
var marker
var clip
var installed=0
var current=-1

func clear(c):
 if is_instance_valid(booth):booth.free()
 if is_instance_valid(marker):marker.free()
 if clip!=null:
  c.stage.clip_boxes.erase(clip)
  c.guide.grid=null
  clip=null
 installed=0
 current=-1

func meeting(c,id):
 var pos=c.guide.goal(c.stage.district,id)
 # Leave the front door, garden and fishing spot usable during an event.
 var delta=Vector2(0,3.45) if id==0 else Vector2(-3.75,0.)
 for turn in [0.,PI*.5,-PI*.5,PI]:
  var spot=pos+delta.rotated(turn)
  if not c.stage._blocked(spot):return spot
 return pos+delta

func site(g,c):
 if c.guide.destination>=0 or not g.sim.is_solo():return -1
 if not is_instance_valid(marker) or c.point.distance_squared_to(Vector2(marker.position.x,marker.position.z))>6.:return -1
 var id=News.nearby(g.s)
 if id<0:return -1
 return id if c.point.distance_squared_to(meeting(c,id))<1.69 else -1

func plant(c,p,art,name):
 var node=Node3D.new()
 node.position=Vector3(p.x,c.stage.ground_height(p),p.y)
 node.name=name
 c.stage.add_child(node)
 art.commit(node)
 return node

func sync(g,c):
 var project=News.project(g.s)
 if project!=installed:
  clear(c)
  installed=project
  if project:
   var p=c.guide.goal(c.stage.district,15)+Vector2(4.,-.5)
   var art=get_script().new()
   art.start(c.stage,false)
   art.park(project)
   booth=plant(c,p,art,["","PawShelter","Bandstand","LanternGarden"][project])
   clip=Rect2(p-Vector2(1.52,.95),Vector2(3.04,1.9))
   c.stage.clip_boxes.append(clip)
   if clip.has_point(c.point):c.point=p+Vector2(0,1.4)
   c.guide.grid=null
 var id=News.nearby(g.s)
 if current!=id:
  current=id
  if is_instance_valid(marker):marker.free()
  if id>=0:
   var p=meeting(c,id)+Vector2(-.68,-.48)
   var art=get_script().new()
   art.start(c.stage,id in [16,17])
   art.signpost(id)
   marker=plant(c,p,art,"BayBulletin")
 if is_instance_valid(marker):
  marker.rotation.y=c.stage.angle

func signpost(id):
 disk(Vector3(0,.09,0),.32,.16,WALNUT)
 disk(Vector3(0,.84,0),.053,1.56,OAK)
 box(Vector3(0,1.43,0),.89,.84,.12,MILK)
 box(Vector3(0,1.43,.07),.79,.74,.05,JADE if id!=0 else "854d75")
 box(Vector3(0,1.91,0),1.04,.12,.24,RED)
 if id==15:
  oval(Vector3(0,1.32,.14),.39,.3,.12,GLOW)
  for i in 4:oval(Vector3((i-1.5)*.155,1.6-.07*absf(i-1.5),.14),.125,.157,.1,GLOW)
 elif id==16:
  for i in 2:
   disk(Vector3(-.21+i*.34,1.27+i*.05,.136),.094,.088,GLOW,true)
   box(Vector3(-.14+i*.34,1.46,.14),.048,.38,.05,GLOW)
  box(Vector3(.03,1.65,.14),.39,.083,.05,GLOW)
 elif id==17:
  for side in SIDES:blossom(Vector3(side*.14,1.4,.15),.175,1 if side>0 else 0)
 else:
  box(Vector3(0,1.54,.14),.105,.31,.08,GLOW)
  disk(Vector3(0,1.25,.14),.068,.082,GLOW,true)

func park(project):
 box(Vector3(0,.13,0),2.83,.25,1.61,OAK)
 for n in 11:box(Vector3((n-5)*.25,.261,0),.233,.036,1.56,"d9a064")
 for side in SIDES:
  var x=side*1.24
  disk(Vector3(x,1.22,-.37),.078,2.,WALNUT)
  disk(Vector3(x,2.22,-.37),.13,.16,GOLD)
  disk(Vector3(x,.46,.55),.19,.35,JADE)
  blossom(Vector3(x,.76,.55),.205,project)
 if project==1:
  box(Vector3(0,.83,0),1.8,1.1,1.2,"f1c483")
  for side in SIDES:box(Vector3(side*.49,1.56,0),1.26,.16,1.51,RED,-side*.5)
  disk(Vector3(0,.92,.636),.37,.08,WALNUT,true)
  box(Vector3(0,.63,.63),.74,.7,.09,WALNUT)
  oval(Vector3(0,.61,.78),.62,.56,.54,MILK)
  for side in SIDES:
   oval(Vector3(side*.293,.68,.82),.16,.41,.19,COPPER)
   oval(Vector3(side*.113,.67,1.006),.084,.1,.1,NAVY)
  oval(Vector3(0,.54,1.035),.114,.078,.071,NAVY)
 elif project==2:
  box(Vector3(0,2.19,-.05),2.86,.16,1.66,JADE)
  for i in 11:box(Vector3((i-5)*.249,2.04,.72),.245,.21,.095,RED if i%2 else MILK)
  disk(Vector3(0,.31,.24),.23,.06,NAVY)
  disk(Vector3(0,.96,.24),.032,1.35,NAVY)
  oval(Vector3(0,1.65,.24),.18,.26,.24,"957b62")
  for side in SIDES:
   box(Vector3(side*.85,.63,0),.43,.69,.44,NAVY)
   for y in [.51,.775]:disk(Vector3(side*.85,y,.23),.126,.052,GOLD,true)
 else:
  for i in 9:
   var p=Vector3((i-4)*.277,1.88+.015*(i-4)*(i-4),-.31)
   if i>0:rod(p,Vector3((i-5)*.277,1.88+.015*(i-5)*(i-5),-.31),.024,WALNUT)
   oval(p-Vector3.UP*.24,.26,.42,.26,GLOW if i%2 else RED)
   disk(p-Vector3.UP*.49,.065,.08,GOLD)
   blossom(Vector3(p.x,.59+.12*sin(i),.14),.185,i%5)

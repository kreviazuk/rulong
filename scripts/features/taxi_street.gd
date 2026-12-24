extends Node3D

# Use the town's own layout, without moving the player, NPCs or the saved bicycle.
# Even columns are north-south junctions. Odd columns stop at the storefronts.
const X=[-30.75,-23.,-17.25,-11.5,-5.75,0.,5.75,11.5,17.25,23.,30.75]
const STEP=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var stops={}
var cab
var passenger
var camera=Camera3D.new()
var materials={}
var headlights
var beacon
var progress=1.
var start_at=Vector3.ZERO
var end_at=Vector3.ZERO
var initial_angle=0.
var angle=0.

static func point(cell):
 return Vector3(X[cell.x],.09,cell.y*16.-10.)
static func open_road(cell,d):
 return d in range(4) and (d%2==0 or cell.x%2==0) and Rect2i(0,0,X.size(),3).has_point(cell+STEP[d])
static func route(cell,goal):
 var path=[cell]
 if cell.y!=goal.y:
  if cell.x%2:
   cell.x+=1 if cell.x<goal.x or (cell.x==goal.x and cell.x==1) else -1
   path.append(cell)
  while cell.y!=goal.y:
   cell.y+=signi(goal.y-cell.y)
   path.append(cell)
 while cell.x!=goal.x:
  cell.x+=signi(goal.x-cell.x)
  path.append(cell)
 return path

func _box(parent,where,size,color):
 if not materials.has(color):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color)
  materials[color]=mat
 var node=MeshInstance3D.new()
 node.mesh=BoxMesh.new()
 node.mesh.size=size
 node.mesh.material=materials[color]
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(node)
 node.position=where
func _roads():
 # Connect the three waterfront streets through the four alleys between shops.
 for i in [2,4,6,8]:
  for z in [-2.,14.]:
   _box(self,Vector3(X[i],.045,z),Vector3(3.95,.05,12.2),"73859a")
   for side in [-1,1]:
    _box(self,Vector3(X[i]+side*1.86,.074,z),Vector3(.071,.008,12.),"fff2bf")
   for line in [-4.5,-1.5,1.5,4.5]:
    _box(self,Vector3(X[i],.075,z+line),Vector3(.094,.01,1.46),"ffebbc")

func build(g,cell):
 # Far beyond the main camera's clipping plane, even when starting indoors.
 position=Vector3(400,0,400)
 g.model("lagoon",self)
 g.model("island",self)
 _roads()
 for row in g.GRID.size():
  for col in g.GRID[row].size():
   var place=g.GRID[row][col]
   var stop=Vector2i(2*col+1,row)
   stops[place]=stop
   var p=point(stop)-Vector3(0,.03,8)
   g.model(g.Life.KEY[place],self,p)
   g.model("tree"+str(place%5),self,p+Vector3(-2.93,0,-3.94),.88)
   g.model("hedge",self,p+Vector3(2.38,0,3.61),.77)
   g.model("lamp",self,p+Vector3(-3.08,0,5.2),.93)
   if (col+row)%2==1:g.model("bench",self,p+Vector3(2.7,0,5.),.78,PI)
   else:g.model("tree"+str((place+2)%5),self,p+Vector3(2.92,0,-3.86),.97)
 for i in 6:g.model("sailboat",self,Vector3(-31+i*12,-1.29,32+i%3),1,.73*i)
 cab=g.model("auto0",self,point(cell))
 for side in [-1,1]:
  for i in range(-4,5):
   _box(cab,Vector3(i*.18,.66,side*.752),Vector3(.18,.16,.016),"193341" if i%2==0 else "fff6cd")
 headlights=OmniLight3D.new()
 headlights.omni_range=5.
 headlights.light_color=Color("ffedb6")
 headlights.light_energy=.62
 cab.add_child(headlights)
 headlights.position=Vector3(2.6,1,0)
 beacon=OmniLight3D.new()
 beacon.light_color=Color("ffe087")
 beacon.light_energy=1.
 beacon.omni_range=5.
 add_child(beacon)
 add_child(camera)
 camera.fov=49
 camera.far=77
 _follow()
 camera.make_current()
func wait_at(g,place):
 if passenger!=null:
  passenger.node.visible=false
  passenger.node.queue_free()
 passenger=g.person(place+1,self)
 passenger.node.position=point(stops[place])+Vector3(0,0,-2.85)
 passenger.node.scale*=1.09
 passenger.parts[2].rotation.z=2.55
 beacon.position=passenger.node.position+Vector3.UP*2.7
func board(place):
 passenger.node.visible=false
 beacon.position=point(stops[place])+Vector3(0,2.7,-2.85)
func alight():
 passenger.node.position=beacon.position-Vector3.UP*2.7
 passenger.node.visible=true
 passenger.parts[2].rotation.z=0.
func _follow():
 camera.position=cab.position+Vector3(0,11.2,8.7)
 camera.look_at(cab.global_position+Vector3(0,.55,-1))
func drive(cell,d):
 progress=0.
 start_at=cab.position
 end_at=point(cell)
 initial_angle=cab.rotation.y
 angle=-d*PI*.5
func advance(g,dt):
 if passenger.node.visible:g.animate(passenger,Vector2.ZERO,dt)
 if progress>=1.:return
 var duration=.25+start_at.distance_to(end_at)/11.
 progress=minf(1.,progress+dt/duration)
 cab.rotation.y=lerp_angle(initial_angle,angle,smoothstep(0.,.31,progress))
 cab.position=start_at.lerp(end_at,smoothstep(0.,1.,progress))
 _follow()

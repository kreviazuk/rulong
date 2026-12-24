extends "res://scripts/features/taxi_street.gd"

const CRUISE=10.5
const ACCELERATION=24.
var speed=0.

# The amber auto0 GLB has a roof sign baked into its mesh. Repaint only the
# teal panels on the matching civilian car. Never alter the shared GLB resource.
static func private_car(g,parent,model:String,point=Vector3.ZERO,scale_factor=1.,angle=0.):
 var car=g.model("auto1" if model=="auto0" else model,parent,point,scale_factor,angle)
 if model!="auto0":return car
 var parts=car.find_children("*","MeshInstance3D",true,false)
 if car is MeshInstance3D:parts.append(car)
 var amber=Color("f5ad32").srgb_to_linear()
 for part in parts:
  var data=part.mesh.surface_get_arrays(0)
  var colors=data[Mesh.ARRAY_COLOR]
  for i in colors.size():
   var c=colors[i]
   if c.g>c.b and c.b>c.r:colors[i]=amber
  data[Mesh.ARRAY_COLOR]=colors
  var painted=ArrayMesh.new()
  painted.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  painted.surface_set_material(0,part.mesh.surface_get_material(0))
  part.mesh=painted
 return car

func prepare(g,origin,destination,model):
 # Reuse the town geometry, road grid, lighting and follow camera only.
 super.build(g,Vector2i.ZERO)
 var old=cab
 cab=private_car(g,self,model,point(stops[origin]))
 headlights.reparent(cab,false)
 old.free()
 beacon.position=point(stops[destination])+Vector3(0,2.6,-2.85)
 _follow()

func roll(dt,through):
 var length=start_at.distance_to(end_at)
 var remaining=(1.-progress)*length
 var limit=CRUISE if through else minf(CRUISE,sqrt(2.*ACCELERATION*remaining))
 speed=move_toward(speed,limit,dt*ACCELERATION)
 progress=minf(1.,progress+speed*dt/length)
 cab.rotation.y=lerp_angle(initial_angle,angle,smoothstep(0.,2.3,progress*length))
 cab.position=start_at.lerp(end_at,progress)
 _follow()

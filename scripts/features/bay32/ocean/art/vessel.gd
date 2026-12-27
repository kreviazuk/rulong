extends Node3D

# Metres in the street's XZ plane. The keel points down local -Z.
const Routes=preload("../rules/routes.gd")
const MODELS={
 "fishing":preload("res://assets/coast/bay32/ocean/fishing.glb"),
 "cargo":preload("res://assets/coast/bay32/ocean/cargo.glb"),
 "ferry":preload("res://assets/coast/bay32/ocean/ferry.glb")
}
const PAINT=preload("res://assets/coast/bay32/ocean/marine.gdshader")
const WASH=preload("res://assets/coast/bay32/ocean/wash.gdshader")
const MAST={"fishing":-.65,"cargo":7.57,"ferry":-3.225}
const SEA=-.84
const SAMPLES=24
const INTERVAL=.17
var grids:Dictionary
var kind:String
var heading=Vector2.UP
var hull:MeshInstance3D
var wake:MeshInstance3D
var paint=ShaderMaterial.new()
var spray=ShaderMaterial.new()
var _half_size:Vector2
var _history=PackedVector4Array()
var _sample_clock=0.
var _heel=0.
var _lights=false
var _quality=-1
var trail:PackedVector2Array:
 get:
  var result=PackedVector2Array()
  for pt in _history:result.append(Vector2(pt.x,pt.y))
  return result

# One reusable ribbon for both bow curls, the foamy prop wash and the two
# spreading crests astern. Only the stern samples change while underway.
func _grid(simple:bool)->ArrayMesh:
 if grids.has(simple):return grids[simple]
 var steps=8 if simple else 16
 var verts=PackedVector3Array()
 var uv=PackedVector2Array()
 var indices=PackedInt32Array()
 for j in range(-16,SAMPLES+1,2 if simple else 1):
  for i in steps+1:
   var x=float(i)*2./steps-1.
   verts.append(Vector3(x,0.,j))
   uv.append(Vector2(x,j))
   if j>-16 and i>0:
    var k=verts.size()-1
    var p=k-steps-1
    indices.append_array(PackedInt32Array([p-1,p,k,k,k-1,p-1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=verts
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=indices
 var sheet=ArrayMesh.new()
 sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 grids[simple]=sheet
 return sheet

func _piece(label:String,mesh:Mesh,material:Material,layer:int)->MeshInstance3D:
 var piece=MeshInstance3D.new()
 piece.name=label
 piece.mesh=mesh
 piece.material_override=material
 piece.layers=layer
 piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 piece.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 add_child(piece)
 return piece

func setup(type:String,cache:Dictionary={}):
 grids=cache
 kind=type
 _half_size=Vector2(Routes.SIZE[kind].y,Routes.SIZE[kind].x)*.5
 paint.shader=PAINT
 paint.set_shader_parameter("flag_z",MAST[kind])
 var model=MODELS[kind].instantiate()
 var body=model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
 hull=_piece("Hull",body.mesh,paint,1)
 model.free()
 spray.shader=WASH
 # Draw above the main lens pass (126), keeping depth testing against hulls.
 spray.render_priority=127
 spray.set_shader_parameter("half_size",_half_size)
 spray.set_shader_parameter("grain",load("res://assets/coast/grain.res"))
 wake=_piece("Wake",_grid(false),spray,4)
 # The GPU bends the ribbon using history in world space. Include turns.
 wake.custom_aabb=AABB(Vector3(-42,-1,-42),Vector3(84,3,84))
 wake.visible=false

func set_fade(amount:float):
 paint.set_shader_parameter("visibility",clampf(amount,0.,1.))
 spray.set_shader_parameter("visibility",clampf(amount,0.,1.))

func _remember(pos:Vector2,speed:float,dt:float):
 var stern=pos-heading*(_half_size.y*.925)
 var current=Vector4(stern.x,stern.y,-heading.y,heading.x)
 if _history.is_empty() or dt<=0. or dt>1.:
  _sample_clock=0.
  _history.resize(SAMPLES+1)
  for i in SAMPLES+1:
   var p=stern-heading*(i*speed*INTERVAL*.56)
   _history[i]=Vector4(p.x,p.y,current.z,current.w)
 else:
  # Snapshot at a fixed cadence, independent of FPS. Interpolate a delayed
  # frame instead of depositing several identical marks at its end.
  var last=_history[0]
  _sample_clock+=dt
  while _sample_clock>=INTERVAL:
   _sample_clock-=INTERVAL
   for i in range(SAMPLES,1,-1):_history[i]=_history[i-1]
   _history[1]=last.lerp(current,1.-_sample_clock/dt)
  _history[0]=current
 spray.set_shader_parameter("history",_history)

func sail(pos:Vector2,dir:Vector2,speed:float,t:float,dt:float,quality:int,night:bool):
 var yaw=heading.angle_to(dir)
 heading=dir.normalized()
 rotation.y=atan2(-heading.x,-heading.y)
 position=Vector3(pos.x,SEA,pos.y)
 if quality!=_quality:
  _quality=quality
  wake.mesh=_grid(quality==0)
  hull.lod_bias=[.52,.9,1.32][quality]
 if night!=_lights:
  _lights=night
  paint.set_shader_parameter("night",night)
  spray.set_shader_parameter("night",night)
 # Short boats heave and roll more. Blend a shallow outward bank through
 # the turn, keeping the hull's waterline independent of the wake plane.
 var power=clampf(speed/Routes.CRUISE[kind],0.,1.)
 var response=5./_half_size.y
 var wave=t*1.875+pos.dot(Vector2(.106,.073))
 var swell=t*1.19-pos.dot(Vector2(.26,-.08))
 if dt<=0.:
  _heel=0.
 else:
  _heel=lerpf(_heel,clampf(yaw/dt,-.32,.32)*power*.155,1.-exp(-3.7*dt))
 hull.position.y=(.062*sin(wave)+.044*sin(swell))*(.6+.4*response)
 hull.rotation.x=(.014*cos(wave)-.008*sin(swell)+.007*power)*response
 hull.rotation.z=(.031*sin(swell)+.019*cos(wave*.71))*response+_heel
 paint.set_shader_parameter("seconds",t)
 wake.visible=speed>.08
 spray.set_shader_parameter("seconds",t)
 spray.set_shader_parameter("throttle",power)
 _remember(pos,speed,dt)

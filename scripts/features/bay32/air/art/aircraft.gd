extends RefCounted

# With +Y up and the nose facing -Z, the origin lies on the runway between
# the main wheels. Load the mesh once and keep all moving groups in one draw.
const PLANE=preload("res://assets/coast/bay32/air/skipper.glb")
const PAINT=preload("res://assets/coast/bay32/air/skipper.gdshader")
const WASH=preload("res://assets/coast/bay32/air/prop_wash.gdshader")
var material:ShaderMaterial
var _plane:MeshInstance3D
var _disc:MeshInstance3D
var _drive=Vector4.ZERO
var _speed=Vector2.ZERO
var _last_bank=0.
var _last_pitch=0.
var _controls=Vector4.ZERO

func sockets()->Dictionary:
 return {"left":Vector3(-2.79,.792,-.077),"right":Vector3(2.79,.792,-.077),
  "tail":Vector3(0,1.09,2.434),"beacon":Vector3(0,1.892,2.168),"nose":Vector3(0,.62,-1.563)}

func build(parent:Node3D,quality:int)->void:
 release()
 var model=PLANE.instantiate()
 var part=model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
 _plane=MeshInstance3D.new()
 _plane.mesh=part.mesh
 model.free()
 _plane.name="Skipper"
 material=ShaderMaterial.new()
 material.shader=PAINT
 material.set_shader_parameter("far_limit",[90.,235.,335.][quality])
 _plane.material_override=material
 _plane.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 _plane.extra_cull_margin=.22
 _plane.layers=1 if quality==2 else 4
 if quality==0:_plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(_plane)
 if quality>0:
  _disc=MeshInstance3D.new()
  _disc.name="PropellerSweep"
  var face=QuadMesh.new()
  face.size=Vector2(1.45,1.45)
  _disc.mesh=face
  _disc.position=Vector3(0,.857,-1.694)
  _disc.layers=4
  _disc.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
  _disc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  _disc.visibility_range_end=28. if quality==1 else 44.
  var wash=ShaderMaterial.new()
  wash.shader=WASH
  # Draw after the terrace lens (126) so it cannot overwrite the translucent sweep.
  wash.render_priority=127
  wash.set_shader_parameter("view_range",_disc.visibility_range_end)
  _disc.material_override=wash
  _disc.visible=false
  _plane.add_child(_disc)

func animate(state:Dictionary,dt:float)->void:
 if not is_instance_valid(_plane):return
 var power:float=state.power
 # Coast down after lift-off. The nose wheel leaves first and touches last.
 var main_speed:float=state.speed if state.grounded else move_toward(_speed.x,0.,dt*2.9)
 var nose_speed:float=state.speed if state.grounded and state.pitch<.012 else move_toward(_speed.y,0.,dt*3.6)
 _speed=Vector2(main_speed,nose_speed)
 # Three identical blades alias and appear to reverse at 5 rev/s on 30 Hz
 # screens. Compress the displayed speed and let the shutter arc take over.
 var revs=.68+3.02*(1.-exp(-4.6*power))
 _drive.x=fposmod(_drive.x+dt*TAU*revs,TAU)
 _drive.y=fposmod(_drive.y-dt*main_speed/.156,TAU)
 _drive.z=fposmod(_drive.z-dt*nose_speed/.122,TAU)
 _drive.w=state.steer
 # Lead a turn with opposite ailerons. Trim back to neutral as bank stabilises.
 if dt>0.:
  var roll=clampf((state.bank-_last_bank)/dt,-1.,1.)
  var pitch=clampf((state.pitch-_last_pitch)/dt,-.8,.8)
  var target=Vector4(.55*state.flap,.31*roll,-.5*pitch-.28*state.pitch,-.73*state.steer-.19*state.bank)
  _controls=_controls.lerp(target,1.-exp(-dt*10.))
 _last_pitch=state.pitch
 _last_bank=state.bank
 material.set_shader_parameter("drive",_drive)
 material.set_shader_parameter("surfaces",_controls)
 if _disc:
  var exposure=sqrt(smoothstep(.14,.83,power))
  _disc.visible=exposure>0.
  if _disc.visible:_disc.material_override.set_shader_parameter("rotor",Vector2(_drive.x,exposure))

func release()->void:
 if is_instance_valid(_plane):_plane.free()
 _plane=null
 _disc=null
 material=null
 _drive=Vector4.ZERO
 _speed=Vector2.ZERO
 _last_pitch=0.
 _last_bank=0.
 _controls=Vector4.ZERO

extends RefCounted

# A fixed grid, two camera-facing strips in a single draw. The shader
# advects samples in world space, never back into the aircraft's frame.
const SHADER=preload("res://assets/coast/bay32/air/feedback/vortices.gdshader")
const PAIRS=48
var count=0
var _step=.1
var _timer=0.
var _lifetime=0.
var _points=PackedVector4Array()
var _material:ShaderMaterial
var _mesh:MeshInstance3D
var _left:Vector3
var _right:Vector3

func build(parent,sockets,quality):
 _step=.105 if quality==1 else .12
 _left=sockets.left+Vector3.BACK*.25
 _right=sockets.right+Vector3.BACK*.25
 _points.resize(PAIRS*2)
 var grid=SurfaceTool.new()
 grid.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in 2:
  for i in PAIRS:
   for j in 2:
    grid.set_uv(Vector2(j,0))
    grid.add_vertex(Vector3(i,side,j*2-1))
   if i==0:continue
   var start=(side*PAIRS+i-1)*2
   for offset in [0,1,2,2,1,3]:grid.add_index(start+offset)
 _material=ShaderMaterial.new()
 _material.shader=SHADER
 # The street lens at 126 overwrites earlier transparent draws. Keep depth testing.
 _material.render_priority=127
 _material.set_shader_parameter("range_m",235. if quality==1 else 335.)
 _mesh=MeshInstance3D.new()
 _mesh.name="WingtipVortices"
 _mesh.mesh=grid.commit()
 _mesh.material_override=_material
 _mesh.layers=4
 _mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
 _mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _mesh.visible=false
 parent.add_child(_mesh)

func update(plane:Node3D,dt:float,dusk:float,mist:float,windy:bool):
 var strength=smoothstep(2.4,9.,plane.position.y)
 if strength>0.:_lifetime=_step*(PAIRS-1)
 else:_lifetime=maxf(0.,_lifetime-dt)
 if _lifetime<=0.:
  count=0
  _timer=0.
  _mesh.visible=false
  return
 var left=plane.transform*_left
 var right=plane.transform*_right
 var l=Vector4(left.x,left.y,left.z,strength)
 var r=Vector4(right.x,right.y,right.z,strength)
 _timer+=dt
 if _timer>=_step and count>0:
  _timer-=_step
  count=mini(count+1,PAIRS)
  for j in range(count*2-1,3,-1):_points[j]=_points[j-2]
  var weight=1.-_timer/dt if dt>0. else 1.
  _points[2]=_points[0].lerp(l,weight)
  _points[3]=_points[1].lerp(r,weight)
 _points[0]=l
 _points[1]=r
 count=maxi(count,1)
 _mesh.visible=count>2
 if not _mesh.visible:return
 var bounds=AABB(left,Vector3.ZERO)
 for i in range(1,count*2):
  var p=_points[i]
  bounds=bounds.expand(Vector3(p.x,p.y,p.z))
 _mesh.custom_aabb=bounds.grow(3.5)
 var dye=Color("fffdf2").lerp(Color("ffd899"),smoothstep(.0,.4,dusk))
 dye=dye.lerp(Color("abcbee"),smoothstep(.4,1.,dusk))
 dye.a=(.63-.18*dusk)*(1.-.49*mist)
 _material.set_shader_parameter("wake",_points)
 _material.set_shader_parameter("oldest",count-1)
 _material.set_shader_parameter("fraction",_timer/_step)
 _material.set_shader_parameter("drift",2.1 if windy else .61)
 _material.set_shader_parameter("tint",Vector4(dye.r,dye.g,dye.b,dye.a))

extends Node3D

# One instanced draw per primitive, including the window mullions, garden
# foliage and interior props. Moving assemblies get their own small batches.
const Finish=preload("res://assets/coast/bay32/villa/lacquer.gdshader")
const Glass=preload("res://assets/coast/bay32/villa/glass.gdshader")
const Water=preload("res://assets/coast/bay32/villa/water.gdshader")
const Glow=preload("res://assets/coast/garden_glow.gdshader")
const GRAIN=preload("res://assets/coast/grain.res")
enum {PAINT=1,WOOD,LEAF,LAMP,ROOM,GRASS,METAL}
const IVORY="fff2d7"
const GOLD="eab160"
const COPPER="ba643d"
const TIMBER="a66240"
const BEAM="6f4233"
const SHADE="3e3440"
const IRON="243c43"
const YELLOW="ffe8a1"
const GREEN=["31765b","559d51","8fbf55","c1d962"]
const PASTEL=["ff7871","fff4dc","f6bf4e","f997ab"]
var rng=RandomNumberGenerator.new()
var finish=ShaderMaterial.new()
var glass=ShaderMaterial.new()
var ocean=ShaderMaterial.new()
var water=ShaderMaterial.new()
var bins={}
var meshes={}
var halos=[]
var quality=1
var hour=0
var clock=0.

func _prepare(detail,period):
 rng.seed=7911531
 quality=detail
 hour=period
 finish.shader=Finish
 finish.set_shader_parameter("grain",GRAIN)
 glass.shader=Glass
 water.shader=Water
 water.set_shader_parameter("pool",true)
 ocean.shader=Water
 for mat in [finish,glass,ocean,water]:
  mat.set_shader_parameter("night",float(hour==2))
  mat.set_shader_parameter("dusk",float(hour==1))
 meshes.box=BoxMesh.new()
 meshes.glass=meshes.box
 var ball=SphereMesh.new()
 ball.radial_segments=6 if quality==0 else 7+2*quality
 ball.rings=2 if quality==0 else 3+quality
 meshes.ball=ball
 var petal=SphereMesh.new()
 petal.radial_segments=5
 petal.rings=2
 meshes.leaf=_folded_leaf() if quality==0 else petal
 var tube=CylinderMesh.new()
 tube.height=1.
 tube.radial_segments=6 if quality==0 else 8+quality*2
 tube.rings=0
 meshes.tube=tube
 var cone=tube.duplicate()
 cone.top_radius=.22
 meshes.taper=cone

# Six shared vertices on low detail. Keep the raised centre, pointed ends
# and smooth normals without the extra latitude rings of a sphere.
func _folded_leaf():
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 var axes=PackedVector3Array([Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT])
 var verts=PackedVector3Array()
 for axis in axes:verts.append(axis*.54)
 data[Mesh.ARRAY_VERTEX]=verts
 data[Mesh.ARRAY_NORMAL]=axes
 data[Mesh.ARRAY_INDEX]=PackedInt32Array([0,3,2,0,4,3,0,5,4,0,2,5,1,2,3,1,3,4,1,4,5,1,5,2])
 var shape=ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return shape

func _stamp(shape,x,y,z,w,h,d,color,kind,basis=Basis.IDENTITY):
 if not bins.has(shape):bins[shape]=[]
 var tint=Color(color)
 tint.a=kind*.1
 var xf=Transform3D(basis.scaled_local(Vector3(w,h,d)),Vector3(x,y,z))
 bins[shape].append([xf,tint])

func _box(x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 _stamp("box",x,y,z,w,h,d,color,kind,Basis.from_euler(Vector3(pitch,yaw,roll)))

func _ball(x,y,z,w,h,d,color,kind=PAINT,roll=0.,yaw=0.,pitch=0.):
 _stamp("ball",x,y,z,w,h,d,color,kind,Basis.from_euler(Vector3(pitch,yaw,roll)))

func _leaf(x,y,z,w,h,d,color,yaw,pitch=0.,roll=0.):
 _stamp("leaf",x,y,z,w,h,d,color,LEAF,Basis.from_euler(Vector3(pitch,yaw,roll)))

func _tube(x,y,z,width,height,color,kind=PAINT,roll=0.,pitch=0.,taper=false):
 _stamp("taper" if taper else "tube",x,y,z,width,height,width,color,kind,Basis.from_euler(Vector3(pitch,0.,roll)))

func _bar(a:Vector3,b:Vector3,width,color,kind=METAL):
 var p=(a+b)*.5
 var axis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 _stamp("tube",p.x,p.y,p.z,width,a.distance_to(b)+.008,width,color,kind,axis)

func _pane(x,y,z,w,h,d):
 _stamp("glass",x,y,z,w,h,d,"ffffff",PAINT)

func _flush(parent:Node3D,shadows=true):
 for shape in bins:
  var parts=bins[shape]
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_colors=true
  batch.mesh=meshes[shape]
  batch.instance_count=parts.size()
  for i in parts.size():
   batch.set_instance_transform(i,parts[i][0])
   batch.set_instance_color(i,parts[i][1])
  var node=MultiMeshInstance3D.new()
  node.name="Estate_"+shape
  node.multimesh=batch
  node.material_override=glass if shape=="glass" else finish
  if not shadows or shape=="glass" or (shape=="leaf" and quality<2):
   node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)
 bins.clear()

func _sheet(parent,x,y,z,w,d,material):
 var surface=MeshInstance3D.new()
 var sheet=PlaneMesh.new()
 sheet.size=Vector2(w,d)
 surface.mesh=sheet
 surface.position=Vector3(x,y,z)
 surface.material_override=material
 surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(surface)

func _halo(x,y,z,radius,intensity=.77,offset=.12):
 if hour>0:halos.append([Vector3(x,y,z),Color(radius,offset,intensity,1.)])

func _illuminate():
 if halos.is_empty():return
 var quad=QuadMesh.new()
 quad.size=Vector2(2.,2.)
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_custom_data=true
 batch.mesh=quad
 batch.instance_count=halos.size()
 for i in halos.size():
  batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,halos[i][0]))
  batch.set_instance_custom_data(i,halos[i][1])
 var sparks=MultiMeshInstance3D.new()
 sparks.name="Lanterns"
 sparks.multimesh=batch
 var material=ShaderMaterial.new()
 material.shader=Glow
 material.render_priority=3
 material.set_shader_parameter("warmth",.52 if hour==1 else .98)
 sparks.material_override=material
 sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sparks)
 halos.clear()

func _light(x,y,z,color,reach,energy):
 if hour==0 or quality==0:return
 var lamp=OmniLight3D.new()
 lamp.position=Vector3(x,y,z)
 lamp.light_color=Color(color)
 lamp.light_specular=.24
 lamp.omni_range=reach
 lamp.light_energy=energy*(.54 if hour==1 else 1.)
 add_child(lamp)

func _string(a:Vector3,b:Vector3,count:int,sag:float):
 var prev=a
 for i in range(1,count+1):
  var t=float(i)/count
  var p=a.lerp(b,t)-Vector3.UP*(4.*t*(1.-t)*sag)
  _bar(prev,p,.022,IRON)
  prev=p
  _tube(p.x,p.y-.043,p.z,.062,.091,IRON,METAL)
  _ball(p.x,p.y-.123,p.z,.117,.146,.117,YELLOW,LAMP)
  _halo(p.x,p.y-.123,p.z,.48,.65,.079)

func _flower(x,y,z,radius,color):
 _ball(x,y,z,radius*.64,radius*.57,radius*.64,"ffd750")
 for i in 5:
  var a=i*TAU/5.
  _leaf(x+sin(a)*radius*.52,y+.013,z+cos(a)*radius*.52,radius*.71,radius*.42,radius,color,a,-.45)

func _shrub(x,y,z,size,count):
 for i in count:
  var angle=i*2.4+x
  var r=rng.randf_range(.14,.62)*size
  var h=size*.79-r*.78
  var col=GREEN[clampi(int(4.1*h/size)+i%2-1,0,3)]
  _leaf(x+sin(angle)*r,y+h,z+cos(angle)*r,size*.54,size*.18,size*.79,col,angle,-h/size+.21,rng.randf_range(-.62,.62))

func _basket(x,y,z,w,flowers=true):
 _box(x,y+.16,z,w,.31,.51,COPPER)
 _box(x,y+.31,z,w+.058,.089,.58,"e79560")
 _box(x,y+.36,z,w-.067,.019,.46,BEAM)
 for i in ceili(w*2.62):
  var xx=x-w*.5+.15+i*.38
  _shrub(xx,y+.27,z,.32,5+quality)
  if flowers:_flower(xx,y+.574,z+.094,.131,PASTEL[i%4])

extends "res://scripts/features/decor_room.gd"

# One indexed, vertex-painted mesh per movable prop. Decoration, architecture
# and shelves are baked together, sharing the town's furniture primitives.
const AQUA="168a84"
const CREAM="fff6d6"
const INK="302936"
const CHERRY="dd313f"
const HONEY="ec9e42"
const BRASS="e2a54e"
const JADE="244f4a"
const PINE="36764d"
const MINT="85c788"
const CARAMEL="b76731"
const BEAN="572d2c"
const IVORY="fffaf1"
const PEACH="ffac7d"

func setup():
 _primitives()
 mat.roughness=.68
 mat.metallic_specular=.28
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=18
 ball.rings=10
 shapes.append(ball.surface_get_arrays(0))
 var cylinder=CylinderMesh.new()
 cylinder.radial_segments=24
 cylinder.rings=0
 cylinder.top_radius=1.
 cylinder.bottom_radius=1.
 cylinder.height=1.
 shapes.append(cylinder.surface_get_arrays(0))
 var torus=TorusMesh.new()
 torus.rings=28
 torus.ring_segments=6
 torus.inner_radius=.955
 torus.outer_radius=1.045
 shapes.append(torus.surface_get_arrays(0))
 var bevel=PrismMesh.new()
 bevel.left_to_right=.5
 bevel.size=Vector3.ONE
 shapes.append(bevel.surface_get_arrays(0))
 # Small garnish and produce grains are only a few pixels wide.
 var tiny=SphereMesh.new()
 tiny.radius=1.
 tiny.height=2.
 tiny.radial_segments=6
 tiny.rings=2
 shapes.append(tiny.surface_get_arrays(0))
 add_child(camera)

func ball(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(2 if maxf(w,maxf(h,d)) < .164 else 4,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func grain(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(8,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func disc(x,y,z,r,h,col,tilt=0,pitch=0):
 stamp(5,Vector3(x,y,z),Vector3(r,h,r),col,Vector3(pitch,0,tilt))

func hoop(x,y,z,w,h,d,col,tilt=0,pitch=0,yaw=0):
 stamp(6,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func prism(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(7,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func stick(a:Vector3,end:Vector3,r,col):
 var v=end-a
 stamp(1,a+v*.5,Vector3(r,v.length(),r),col,
  Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()*180./PI)

# Revolve a radial profile around Y. The optional third element is the
# colour of the band which ends at that ring. Bottom to top on the outside.
func turn(x,y,z,profile,col,depth=1.,segments=24):
 var center=Vector3(x,y,z)
 for k in range(1,profile.size()):
  var a=profile[k-1]
  var end=profile[k]
  var axis=Vector2(end[1]-a[1],a[0]-end[0]).normalized()
  var tint=Color(end[2] if end.size()>2 else col)
  tint=tint.lerp(tint.srgb_to_linear(),.54).darkened(.055)
  var start=vertices.size()
  for i in segments:
   var theta=TAU*i/segments
   var normal=Vector3(axis.x*cos(theta),axis.y,axis.x*sin(theta)/depth).normalized()
   for p in [a,end]:
    vertices.append(center+Vector3(p[0]*cos(theta),p[1],p[0]*sin(theta)*depth))
    normals.append(normal)
    colors.append(tint)
   var n=start+2*i
   var m=start+2*((i+1)%segments)
   indices.append_array(PackedInt32Array([n,m,n+1,n+1,m,m+1]))

func mesh_node(title):
 var item=MeshInstance3D.new()
 item.mesh=_mesh()
 item.name=title
 add_child(item)
 return item

func shadows(positions):
 var ramp=Gradient.new()
 ramp.offsets=PackedFloat32Array([0.,.28,.72,1.])
 ramp.colors=PackedColorArray([Color("33151abe"),Color("3c1a1eaa"),Color("5a301e49"),Color("5a301e00")])
 var tex=GradientTexture2D.new()
 tex.gradient=ramp
 tex.width=96
 tex.height=96
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(.99,.5)
 var shadow=StandardMaterial3D.new()
 shadow.albedo_texture=tex
 shadow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shadow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.11,.95)
 plane.material=shadow
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=plane
 batch.instance_count=positions.size()
 for i in positions.size():
  batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]+Vector3(.023,.006,-.02)))
 var patch=MultiMeshInstance3D.new()
 patch.multimesh=batch
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(patch)

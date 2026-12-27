extends "res://scripts/features/decor_room.gd"

# Bake stationary pieces into one surface per material, keep the hinge, food
# and small moving parts on separate pivots. Dimensions are metres.
const FACE=preload("res://assets/maple.ttf")
const VANILLA="fff0cc"
const JADE="13747a"
const AQUA="44b9ac"
const IRON="232937"
const ALU="c4d3d7"
const RED="d84436"
const AMBER="ffb848"
const BROWN="814331"
const INK="163843"
var lamps=[]
var shine=StandardMaterial3D.new()
var edges

func init():
 _primitives()
 mat.roughness=.52
 mat.metallic_specular=.29
 add_child(camera)
 shine.vertex_color_use_as_albedo=true
 shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var rounded=BoxMesh.new()
 rounded.size=Vector3.ONE
 rounded.subdivide_depth=2
 rounded.subdivide_height=2
 rounded.subdivide_width=2
 edges=rounded.surface_get_arrays(0)
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=18
 ball.rings=10
 shapes.append(ball.surface_get_arrays(0))
 var disc=CylinderMesh.new()
 disc.rings=0
 disc.radial_segments=32
 disc.height=1.
 disc.top_radius=1.
 disc.bottom_radius=1.
 shapes.append(disc.surface_get_arrays(0))

func pad(x,y,z,w,h,d,r,col,rot=Vector3.ZERO):
 var half=Vector3(w,h,d)*.5
 r=minf(r,minf(half.x,minf(half.y,half.z))*.995)
 var centre=Vector3(x,y,z)
 var paint=Color(col)
 paint=paint.lerp(paint.srgb_to_linear(),.54).darkened(.055)
 var turn=Basis.from_euler(rot)
 var offset=vertices.size()
 for v in edges[Mesh.ARRAY_VERTEX]:
  var n=(v.sign()*(v.abs()-Vector3.ONE*.25).max(Vector3.ZERO)).normalized()
  vertices.append(centre+turn*((half-Vector3.ONE*r)*v.sign()+n*r))
  normals.append(turn*n)
  colors.append(paint)
 for k in edges[Mesh.ARRAY_INDEX]:indices.append(offset+k)

func roundel(x,y,z,r,h,col,tilt=0,pitch=0):
 stamp(5,Vector3(x,y,z),Vector3(r,h,r),col,Vector3(pitch,0,tilt))

func bun(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(4,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func rod(a,b_end,r,col):
 var v=b_end-a
 stamp(1,(a+b_end)*.5,Vector3(r,v.length(),r),col,Basis(Quaternion(Vector3.UP,v.normalized())).get_euler()*180./PI)

func group(root,title):
 var node=Node3D.new()
 node.name=title
 root.add_child(node)
 return node

func pack(root,title,lit=false):
 var node=MeshInstance3D.new()
 node.mesh=_mesh()
 node.name=title
 root.add_child(node)
 if lit:
  node.material_override=shine
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return node

func caption(root,x,y,z,words,w,col=VANILLA,yaw=0.):
 var label=Label3D.new()
 label.font=FACE
 label.text=words
 label.font_size=84
 label.pixel_size=w/FACE.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,84).x
 label.position=Vector3(x,y,z)
 label.rotation.y=yaw
 label.outline_size=0
 label.modulate=Color(col)
 label.double_sided=false
 label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(label)
 return label

func bulbs(root,x,y,z,span,sag,count):
 var bulbs_at=[]
 var previous=Vector3.ZERO
 for i in count+1:
  var f=1.-2.*i/count
  var pos=Vector3(x+span*.5*f,y+sag*(f*f-1.),z)
  if i>0:rod(previous,pos,.013,IRON)
  previous=pos
  tube(pos.x,pos.y-.036,z,.034,.082,IRON)
  bulbs_at.append(pos-Vector3.UP*.114)
 pack(root,"Cable")
 for p in bulbs_at:
  oval(p.x,p.y,p.z,.056,.069,.056,"fff3c5")
  lamps.append([p,.52,Color("ff9c40")])
 pack(root,"Filament",true)

# Instanced camera-facing translucent disks give the filament lights a soft
# falloff on compatibility renderers without a second viewport or bloom.
func halos(root):
 var dots=MultiMeshInstance3D.new()
 var mesh=MultiMesh.new()
 var card=QuadMesh.new()
 card.size=Vector2.ONE
 var halo=StandardMaterial3D.new()
 halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.vertex_color_use_as_albedo=true
 halo.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 halo.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 halo.billboard_keep_scale=true
 var mask=GradientTexture2D.new()
 mask.gradient=Gradient.new()
 mask.gradient.offsets=PackedFloat32Array([0.,.23,.61,1.])
 mask.gradient.colors=PackedColorArray([Color(1,1,1,.74),Color(1,1,1,.33),Color(1,1,1,.067),Color(1,1,1,0)])
 mask.fill=GradientTexture2D.FILL_RADIAL
 mask.fill_from=Vector2(.5,.5)
 mask.fill_to=Vector2(1.,.5)
 halo.albedo_texture=mask
 card.material=halo
 mesh.mesh=card
 mesh.transform_format=MultiMesh.TRANSFORM_3D
 mesh.use_colors=true
 mesh.instance_count=lamps.size()
 for i in lamps.size():
  var lamp=lamps[i]
  mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*lamp[1]),lamp[0]))
  mesh.set_instance_color(i,lamp[2])
 dots.multimesh=mesh
 dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(dots)

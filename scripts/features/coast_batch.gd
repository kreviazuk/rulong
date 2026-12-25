extends RefCounted

# Collect local trim into one instanced draw per material.
const FONT=preload("res://assets/maple.ttf")
var glyphs={}
var pieces=[]
var cube=BoxMesh.new()

func _piece(p,size,tint,rotation=Basis.IDENTITY):
 pieces.append([Transform3D(rotation*Basis.from_scale(size),p),Color(tint).srgb_to_linear()])

func _mesh(mesh):
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=true
 batch.mesh=mesh
 batch.instance_count=pieces.size()
 for i in pieces.size():
  batch.set_instance_transform(i,pieces[i][0])
  batch.set_instance_color(i,pieces[i][1])
 pieces.clear()
 return batch

func _box(x,y,z,w,h,d,color,angle=0.):
 _piece(Vector3(x,y,z),Vector3(w,h,d),color,Basis(Vector3.RIGHT,angle))

func _layout(title,p,width,height,turn):
 if not glyphs.has(title):
  var text=TextMesh.new()
  text.font=FONT
  text.text=title
  text.font_size=48
  text.pixel_size=1./48.
  text.depth=.048
  glyphs[title]=text
 var geometry=glyphs[title]
 var bounds=geometry.get_aabb()
 if bounds.size.x<=0. or bounds.size.y<=0.:return []
 var fit=minf(width/bounds.size.x,height/bounds.size.y)
 var basis=Basis(Vector3.UP,turn).scaled(Vector3.ONE*fit)
 return [geometry,Transform3D(basis,p-basis*bounds.get_center())]

func _words(s,parent,title,p,width,height,turn=0.,color="fff1cd"):
 var data=_layout(title,p,width,height,turn)
 if data.is_empty():return
 var node=MeshInstance3D.new()
 node.mesh=data[0]
 node.transform=data[1]
 node.material_override=s.pigment(color,1.3)
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=parent.visibility_range_end
 node.layers=parent.layers
 parent.add_child(node)

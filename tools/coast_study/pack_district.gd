extends SceneTree

# Bake the hand-authored flower beds and beach furniture once. Store the
# collision, daylight and sightline hooks next to the same geometry.
class Dressing extends Node3D:
 var quality=1
 var props=[]
 var lights=[]
 var obstacles=[]
 var trees=[]
 var surface=StandardMaterial3D.new()
 func model(key,point,yaw,size,role):
  props.append([key,point,yaw,size,role])
 func bulb(point,tint,radius,strength):
  lights.append([point,tint,radius,strength])
 func pigment(key,power):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(key)
  mat.roughness=.76
  if power>0:
   mat.emission_enabled=true
   mat.emission=Color(key)
   mat.resource_local_to_scene=true
   mat.set_meta("strength",power)
  return mat
 func combine(node):
  # Collapse solid paints to one vertex-colour surface per object.
  var original=node.mesh
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var packed=ArrayMesh.new()
  for n in original.get_surface_count():
   var mat=original.surface_get_material(n)
   var a=original.surface_get_arrays(n)
   if mat.emission_enabled:
    packed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
    packed.surface_set_material(0,mat)
    continue
   var vertices=a[Mesh.ARRAY_VERTEX]
   var normals=a[Mesh.ARRAY_NORMAL]
   for i in vertices.size():
    st.set_color(mat.albedo_color)
    st.set_normal(normals[i])
    st.add_vertex(vertices[i])
  st.index()
  surface.vertex_color_use_as_albedo=true
  surface.roughness=.76
  st.set_material(surface)
  st.commit(packed)
  node.mesh=packed

func _init():
 var s=Dressing.new()
 s.name="Parks"
 preload("res://tools/coast_study/park.gd").new().build(s)
 preload("res://tools/coast_study/beach.gd").new().build(s)
 for pair in s.trees:pair[0].set_meta("occluder",pair[1])
 for node in s.get_children():
  if node is MeshInstance3D:s.combine(node)
  node.owner=s
 s.set_meta("lights",s.lights)
 s.set_meta("props",s.props)
 s.set_meta("obstacles",s.obstacles)
 var scene=PackedScene.new()
 var result=scene.pack(s)
 if result==OK:result=ResourceSaver.save(scene,"res://assets/coast/parks.scn",ResourceSaver.FLAG_COMPRESS)
 print(s.get_child_count()," objects, ",s.props.size()," props, ",s.obstacles.size()," obstacles, result=",result)
 s.free()
 quit(result)

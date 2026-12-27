extends "res://scripts/features/decor_room.gd"

# One vertex-colour surface per independently moving part.
func _init():
 _primitives()
 mat.specular_mode=BaseMaterial3D.SPECULAR_DISABLED

func put(parent:Node3D,at:=Vector3.ZERO,shape:Mesh=null)->MeshInstance3D:
 var node:=MeshInstance3D.new()
 node.mesh=_mesh() if shape==null else shape
 node.position=at
 parent.add_child(node)
 return node

func rod(start:Vector3,end:Vector3,radius:float,tint:String):
 var delta:=end-start
 var rot:=Basis(Quaternion(Vector3.UP,delta.normalized())).get_euler()
 stamp(1,(start+end)*.5,Vector3(radius,delta.length(),radius),tint,rot*180./PI)

func plank(start:Vector3,end:Vector3,width:float,depth:float,tint:String):
 var delta:=end-start
 var rot:=Basis.looking_at(delta.normalized()).get_euler()
 stamp(0,(start+end)*.5,Vector3(width,depth,delta.length()),tint,rot*180./PI)

func quad(a:Vector3,b1:Vector3,d:Vector3,e:Vector3,tint:Color,normal:Vector3=Vector3.UP):
 var base=vertices.size()
 vertices.append_array([a,b1,d,e])
 var tone=tint.lerp(tint.srgb_to_linear(),.56).darkened(.096)
 for i in 4:
  colors.append(tone)
  normals.append(normal)
 # Reverse the winding on the opposite bank, so the two verges
 # share a sun direction with the road and its painted markings.
 if (b1-a).cross(d-a).dot(normal)>0.:
  indices.append_array([base,base+2,base+1,base,base+3,base+2])
 else:
  indices.append_array([base,base+1,base+2,base,base+2,base+3])

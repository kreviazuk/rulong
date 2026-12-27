extends RefCounted

# The pack, straps, hood and jacket are part of Body's single skinned surface.
# Filter triangles in a private copy using the same fabric tag and paint IDs
# as actors.gdshader. Keep all original weights, hair, face and eye UVs.
static func _rash_guard(source):
 var arrays=source.surface_get_arrays(0)
 var points=arrays[Mesh.ARRAY_VERTEX]
 var uv=arrays[Mesh.ARRAY_TEX_UV]
 var colors=arrays[Mesh.ARRAY_COLOR]
 var bones=arrays[Mesh.ARRAY_BONES]
 var indices=arrays[Mesh.ARRAY_INDEX]
 var omit=PackedByteArray()
 omit.resize(points.size())
 var ocean=Color("1864a2").srgb_to_linear()
 var edge=Color("ff7551").srgb_to_linear()
 var foam=Color("f3fcff").srgb_to_linear()
 for i in points.size():
  var p=points[i]
  if floori(uv[i].x*16.)!=13 or p.y<.51:continue
  match colors[i].to_rgba32()>>8:
   0xff7404:
    # Contrast sleeves and a pale yoke on the original shirt.
    colors[i]=edge if bones[i*4]!=0 else (foam if p.y>.91 else ocean)
   0xfff4d8:colors[i]=foam
   0xaf5205:
    if p.y<.56 or is_equal_approx(p.y,.998) or is_equal_approx(p.y,1.053):colors[i]=edge
    else:omit[i]=1
   0x09182d:pass
   _:omit[i]=1
 var keep=PackedInt32Array()
 for i in range(0,indices.size(),3):
  var a=indices[i]
  var b=indices[i+1]
  var c=indices[i+2]
  if omit[a] or omit[b] or omit[c]:continue
  keep.append(a)
  keep.append(b)
  keep.append(c)
 arrays[Mesh.ARRAY_INDEX]=keep
 arrays[Mesh.ARRAY_COLOR]=colors
 var suit=ArrayMesh.new()
 suit.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return suit

static func outfit(entry,active:bool):
 if entry.id!=0 or entry.get("in_pool",false)==active:return
 var rig=entry.actor.rig
 var node=rig.get_node_or_null("Body")
 if not node is MeshInstance3D or node.skin==null:return
 if not entry.has("rash_guard"):
  entry.jacket=node.mesh
  entry.rash_guard=_rash_guard(node.mesh)
 var accessory=rig.get_node_or_null("Accessory")
 if accessory:
  if active:entry.wore_accessory=accessory.visible
  accessory.visible=not active and entry.wore_accessory
 node.mesh=entry.rash_guard if active else entry.jacket
 entry.in_pool=active

extends RefCounted

const CROWN = preload("res://assets/coast/bay32/seasons/crown.gdshader")
const DETAIL = [
 preload("res://assets/coast/bay32/seasons/spring.glb"),
 preload("res://assets/coast/bay32/seasons/summer.glb"),
 preload("res://assets/coast/bay32/seasons/autumn.glb"),
 preload("res://assets/coast/bay32/seasons/winter.glb")
]
# A wide camera at the café door is 12.5 metres from its flanking trees.
const RANGE = [13.1, 17.8, 19.5]

var trees: Array[MeshInstance3D] = []
var originals := {}
var materials: Array[ShaderMaterial] = []
var meshes: Array[Mesh] = []
var detail: MultiMeshInstance3D
var pines := 0
var nearby: Array[MeshInstance3D] = []
var slots: Array[MeshInstance3D] = []
var last_eye := Vector3.INF
var season := -1
var quality := -1
var wind := Vector2.INF
var damp := -1.0

func attach(parent: Node3D, stage) -> void:
 release()
 for role in 4:
  var mat := ShaderMaterial.new()
  mat.shader = CROWN
  mat.set_shader_parameter("role", role)
  mat.set_shader_parameter("grain", stage.textures.grain)
  materials.append(mat)
 # stage.trees only records camera blockers. The promenade, inner courtyards
 # and trees above the northern bend also use these same two mesh resources.
 var near_mesh: Mesh = stage.library.get("tree_a")
 var far_mesh: Mesh = stage.library.get("far_tree_a")
 for node in stage.get_children():
  if node is MeshInstance3D and node.mesh and node.mesh in [near_mesh, far_mesh]:
   trees.append(node)
   _dress(node, 0)
 var conifers = stage.get_node_or_null("PineRange/Pines")
 if conifers:
  pines = conifers.multimesh.instance_count / 3
  _dress(conifers, 2)
 var flowers = stage.get_node_or_null("PineRange/Flowers")
 if flowers:
  _dress(flowers, 3)
 for source in DETAIL:
  var art = source.instantiate()
  var piece = art if art is MeshInstance3D else art.find_children("*","MeshInstance3D",true,false)[0]
  meshes.append(piece.mesh)
  art.free()
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.instance_count = trees.size()
 batch.visible_instance_count = 0
 slots.resize(trees.size())
 detail = MultiMeshInstance3D.new()
 detail.name = "SeasonalShoots"
 detail.multimesh = batch
 detail.material_override = materials[1]
 detail.layers = 4
 detail.extra_cull_margin = .4
 parent.add_child(detail)

func _dress(node: GeometryInstance3D, role: int) -> void:
 originals[node] = node.material_override
 node.material_override = materials[role]

func tick(stage, state: Dictionary, clock: float) -> void:
 if not is_instance_valid(detail):
  return
 var breeze: Vector2 = Vector2.ZERO if state.reduced_motion else state.wind_dir * state.wind
 var moisture := smoothstep(.57, .99, float(state.humidity))
 if season != state.season or quality != state.quality:
  season = state.season
  quality = state.quality
  last_eye = Vector3.INF
  detail.multimesh.mesh = meshes[season]
  # The heavier summer sprays cast moving shade. At all other times use
  # just the original tree shadows (including the café's close cascade).
  detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if season == 1 and quality > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  for mat in materials:
   mat.set_shader_parameter("season", season)
 for role in 2:
  var mat := materials[role]
  if breeze != wind:
   mat.set_shader_parameter("wind", breeze)
  if breeze != Vector2.ZERO:
   mat.set_shader_parameter("clock", clock)
 if damp != moisture:
  for mat in materials:
   mat.set_shader_parameter("damp", moisture)
 wind = breeze
 damp = moisture
 _update_batch(stage.cam.position)

func _update_batch(eye: Vector3) -> void:
 # Rebuild the short list only after moving a metre. Recheck native
 # line-of-sight culling every frame, even when just orbiting in place.
 var radius: float = RANGE[quality]
 if eye.distance_squared_to(last_eye) >= 1.:
  last_eye = eye
  nearby.clear()
  var limit := (radius + 1.) * (radius + 1.)
  for tree in trees:
   if eye.distance_squared_to(tree.position) < limit:
    nearby.append(tree)
 var count := 0
 for tree in nearby:
  if not tree.visible or eye.distance_squared_to(tree.position) >= radius * radius:
   continue
  if slots[count] != tree:
   slots[count] = tree
   detail.multimesh.set_instance_transform(count, tree.transform)
  count += 1
 if detail.multimesh.visible_instance_count != count:
  detail.multimesh.visible_instance_count = count

func stats() -> Dictionary:
 var count := detail.multimesh.visible_instance_count if is_instance_valid(detail) else 0
 return {"trees": trees.size(), "visible": count, "pines": pines,
   "material_count": materials.size(), "season": season}

func release() -> void:
 if is_instance_valid(detail):
  detail.free()
 detail = null
 for node in originals:
  if is_instance_valid(node) and node.material_override in materials:
   node.material_override = originals[node]
 originals.clear()
 materials.clear()
 meshes.clear()
 nearby.clear()
 slots.clear()
 trees.clear()
 last_eye = Vector3.INF
 pines = 0
 season = -1
 quality = -1
 wind = Vector2.INF
 damp = -1.

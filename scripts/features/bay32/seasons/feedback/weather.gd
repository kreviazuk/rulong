extends RefCounted

# World-space only. The west storm lies beyond the village, the bow beyond
# the western ridges. The parent's transform is that of the coastal stage.
const BANK = preload("res://assets/coast/bay32/seasons/feedback/bank.gdshader")
const BOW = preload("res://assets/coast/bay32/seasons/feedback/bow.gdshader")
const FORK = preload("res://assets/coast/bay32/seasons/feedback/fork.gdshader")
const FLUTTER = preload("res://assets/coast/bay32/seasons/feedback/flutter.gdshader")

# Centres and ellipsoid radii. Keep the volumes offshore, away from paths
# and bridges. The smaller, overlapping wisps give the near shore parallax.
const SHOALS = [
 [Vector3(-175, 1.4, -30), Vector3(10, 6.6, 67)],
 [Vector3(-153, 0.35, -48), Vector3(8, 3.7, 30)],
 [Vector3(-146, 0.22, -13), Vector3(7, 2.6, 22)],
 [Vector3(-16, 0.35, -6), Vector3(5, 2.1, 22)],
 [Vector3(-27, 0.4, -78), Vector3(15, 3.6, 8)],
 [Vector3(-47, 1.1, 89), Vector3(88, 6.4, 17)],
 [Vector3(64, 0.7, 58), Vector3(58, 4.7, 12)],
 [Vector3(-106, 0.6, 18), Vector3(23, 4.8, 11)],
 [Vector3(-163, 0.5, -24), Vector3(8, 3.6, 15)],
 [Vector3(-138, -0.1, -36), Vector3(4, 1.6, 10)],
 [Vector3(-26, 0.2, -24), Vector3(8, 2.5, 7)],
 [Vector3(-19, 0.05, -71), Vector3(7, 1.8, 4)],
 [Vector3(-89, 0.4, 67), Vector3(18, 3.5, 6)],
 [Vector3(-70, 0.15, -36), Vector3(10, 2.1, 6)],
 [Vector3(178, 0.7, -38), Vector3(8, 4.6, 80)],
 [Vector3(-96, 0.3, -76), Vector3(18, 3.2, 5)],
]
const STORM = [
 [Vector3(-322, 79, -39), Vector3(27, 14, 96)],
 [Vector3(-321, 85, -66), Vector3(23, 17, 44)],
 [Vector3(-306, 75, -16), Vector3(14, 15, 28)],
 [Vector3(-313, 71, -54), Vector3(16, 11, 26)],
 [Vector3(-324, 77, 12), Vector3(14, 14, 31)],
 [Vector3(-313, 67, -60), Vector3(17, 7, 61)],
 [Vector3(-307, 69, 5), Vector3(13, 6, 48)],
]
const STROKES = [
 [Vector3(-287, 67, -56), Vector3(-290, 44, -27)],
 [Vector3(-283, 62, -15), Vector3(-289, 42, -43)],
 [Vector3(-289, 69, -36), Vector3(-292, 38, -50)],
]
const INTERVALS = [16.8, 22.3, 18.9]

var group: Node3D
var fog: MultiMeshInstance3D
var cloud: MultiMeshInstance3D
var bow: MeshInstance3D
var bolt: MeshInstance3D
var forks: Array[ArrayMesh] = []
var last_clock := -1.0
var drift := Vector2.ZERO
var storm_start := -1.0
var pulse := 0.0
var shower: MultiMeshInstance3D
var prior: Material
var flutter: ShaderMaterial

func attach(parent: Node3D, stage):
 release()
 group = Node3D.new()
 group.name = "SeaWeather"
 parent.add_child(group)
 shower = stage.shower
 flutter = ShaderMaterial.new()
 flutter.shader = FLUTTER
 flutter.render_priority = 127
 var sphere := SphereMesh.new()
 sphere.radius = 1.0
 sphere.height = 2.0
 sphere.radial_segments = 12 if stage.quality == 0 else 18
 sphere.rings = 8
 fog = _bank("SeaMist", SHOALS, sphere, stage.quality)
 cloud = _bank("CloudBank", STORM, sphere, stage.quality)
 cloud.material_override.set_shader_parameter("storm", true)
 bow = MeshInstance3D.new()
 bow.mesh = _arc()
 bow.position = Vector3(-440, -36, -34)
 _place(bow, "RainBow", BOW)
 bolt = MeshInstance3D.new()
 _place(bolt, "CloudFork", FORK)
 if stage.quality > 0:
  for i in STROKES.size():
   forks.append(_branch_mesh(i))

func _place(node: GeometryInstance3D, label: String, shader: Shader):
 var material := ShaderMaterial.new()
 material.shader = shader
 # The opaque coast lens samples the screen at priority 126. Keep normal
 # depth testing, but composite these translucent meshes alongside drizzle.
 material.render_priority = 127
 node.material_override = material
 node.name = label
 node.visible = false
 node.layers = 4
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
 group.add_child(node)

func _bank(label: String, cells: Array, sphere: SphereMesh, quality: int) -> MultiMeshInstance3D:
 var batch := MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.mesh = sphere
 batch.instance_count = mini(8, cells.size()) if quality == 0 else cells.size()
 for i in batch.instance_count:
  batch.set_instance_transform(i, Transform3D(Basis.from_scale(cells[i][1]), cells[i][0]))
 var node := MultiMeshInstance3D.new()
 node.multimesh = batch
 _place(node, label, BANK)
 node.material_override.set_shader_parameter("simple", quality == 0)
 return node

func _arc() -> ArrayMesh:
 # The ribbon curves in depth as well as altitude. Its legs descend below
 # the water line so actual cliffs and islands determine the visible ends.
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 const SEGMENTS = 96
 for i in SEGMENTS + 1:
  var t := float(i) / SEGMENTS
  var angle := lerpf(-PI * 0.5, PI * 0.5, t)
  for r in [117.0, 182.0]:
   mesh.set_uv(Vector2(t, r))
   mesh.add_vertex(Vector3(32.0 * sin(angle) * sin(angle), r * cos(angle), r * sin(angle)))
  if i > 0:
   for j in [0, 1, 2, 1, 3, 2]:
    mesh.add_index(2 * (i - 1) + j)
 return mesh.commit()

func _branch_mesh(index: int) -> ArrayMesh:
 var rng := RandomNumberGenerator.new()
 rng.seed = 1787 + index
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 _trace(mesh, rng, STROKES[index][0], STROKES[index][1], 1.0)
 return mesh.commit()

func _trace(mesh: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, b: Vector3, power: float, base: int = 0) -> int:
 # Midpoint displacement preserves the two endpoints. Short tributaries
 # follow a new bearing and taper into the surrounding vapour.
 var points := PackedVector3Array([a, b])
 for depth in (5 if power == 1.0 else 3):
  for j in range(points.size() - 1, 0, -1):
   var p := points[j - 1]
   var q := points[j]
   var lateral := Vector3.RIGHT.cross(q - p)
   points.insert(j, p.lerp(q, rng.randf_range(0.32, 0.68)) + lateral * rng.randf_range(-0.28, 0.28))
 for i in points.size():
  var t := float(i) / (points.size() - 1)
  var tangent := points[mini(points.size() - 1, i + 1)] - points[maxi(i - 1, 0)]
  var normal := Vector3.RIGHT.cross(tangent).normalized()
  for signum in [-1.0, 1.0]:
   mesh.set_uv(Vector2(signum, power * (1.0 - smoothstep(0.66, 1.0, t))))
   mesh.add_vertex(points[i] + normal * signum * (1.4 - 0.64 * t) * power)
  if i > 0:
   for j in [0, 1, 2, 1, 3, 2]:
    mesh.add_index(base + 2 * (i - 1) + j)
 base += points.size() * 2
 if power == 1.0:
  for i in [5, 11, 16, 20, 24]:
   var tip := points[i] + Vector3(-1, rng.randf_range(-9.5, -3), rng.randf_range(-12.0, 11.0))
   base = _trace(mesh, rng, points[i], tip, 0.51, base)
 return base

func tick(stage, state: Dictionary, clock: float):
 if not is_instance_valid(group):
  return
 var dt := maxf(0.0, clock - last_clock) if last_clock >= 0.0 else 0.0
 last_clock = clock
 if not state.reduced_motion:
  drift += state.wind_dir * state.wind * dt
 if state.weather == "Breezy" and is_instance_valid(shower):
  # Keep CoastStage's seeded field, native counts and instance transforms.
  # Its own material continues to receive weather_light updates underneath.
  if shower.material_override != flutter:
   prior = shower.material_override
   shower.material_override = flutter
  flutter.set_shader_parameter("clock", clock)
  flutter.set_shader_parameter("wind", state.wind_dir * state.wind)
  flutter.set_shader_parameter("season", state.season)
  flutter.set_shader_parameter("night", state.night)
 else:
  _restore_shower()
 fog.visible = state.fog > 0.001
 bow.visible = state.rainbow > 0.001
 cloud.visible = state.lightning > 0.0
 if fog.visible:
  _update_bank(fog, stage.hours, state.fog)
 if bow.visible:
  bow.material_override.set_shader_parameter("strength", state.rainbow)
  bow.material_override.set_shader_parameter("drift", drift)
 pulse = 0.0
 if cloud.visible and not state.reduced_motion and not forks.is_empty():
  if storm_start < 0.0:
   storm_start = clock
  # A single soft pulse per distant discharge. Never modulate the camera,
  # player lighting, exposure, sky or other world materials.
  var t := fposmod(clock - storm_start, 58.0) - 3.0
  for i in INTERVALS.size():
   if t >= 0.0 and t < 0.82:
    pulse = smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.15, 0.82, t))
    if bolt.mesh != forks[i]:
     bolt.mesh = forks[i]
     cloud.material_override.set_shader_parameter("origin", STROKES[i][0])
    break
   t -= INTERVALS[i]
 else:
  storm_start = -1.0
 bolt.visible = pulse > 0.001
 if bolt.visible:
  bolt.material_override.set_shader_parameter("strength", pulse * (0.66 + state.lightning * 0.34))
 if cloud.visible:
  _update_bank(cloud, stage.hours, state.lightning)
  cloud.material_override.set_shader_parameter("pulse", pulse)

func _update_bank(node: MultiMeshInstance3D, hour: int, strength: float):
 var mat := node.material_override as ShaderMaterial
 mat.set_shader_parameter("drift", drift)
 mat.set_shader_parameter("hour", hour)
 mat.set_shader_parameter("strength", strength)

func stats() -> Dictionary:
 return {
  "fog": is_instance_valid(fog) and fog.visible,
  "rainbow": is_instance_valid(bow) and bow.visible,
  "lightning": is_instance_valid(bolt) and bolt.visible and pulse >= 0.8,
  "pulse": pulse, "drift": drift,
 }

func _restore_shower():
 if is_instance_valid(shower) and shower.material_override == flutter:
  shower.material_override = prior
 prior = null

func release():
 _restore_shower()
 shower = null
 flutter = null
 if is_instance_valid(group):
  group.free()
 group = null
 fog = null
 cloud = null
 bow = null
 bolt = null
 forks.clear()
 drift = Vector2.ZERO
 storm_start = -1.0
 last_clock = -1.0
 pulse = 0.0

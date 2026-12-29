extends SceneTree

# Project the actual stage at the two landscape field sizes. Geometry counts
# are for meshes marked visible in the scene tree, before GPU culling.
const Stage = preload("res://scripts/features/bay35/sentences/art/stage.gd")
const Rules = preload("res://scripts/features/bay35/sentences/rules/round.gd")
const Book = preload("res://scripts/features/word_park_book.gd")
const SIZES = [Vector2i(834,696),Vector2i(526,768)]
const STEP = 1./30.
var scene = Stage.new()
var checks = 0
var failures = 0
var poses = 0
var grips = 0
var max_gap = 0.
var counts = {}
var peak_faces = 0
var peak_meshes = 0
var peak_id = ""
var peak_time = 0.
var errors = Errors.new()

class Errors extends Logger:
 var found = false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind == ERROR_TYPE_ERROR and fn != "get_system_ca_certificates"):
   found = true

func _initialize():
 run.call_deferred()

func check(valid,description):
 checks += 1
 if valid:return
 failures += 1
 if failures < 16:printerr("FAIL ",description)

func triangles(mesh):
 # ArrayMesh and PrimitiveMesh (including contact-shadow planes) both
 # implement surface_get_arrays. Non-indexed triangle lists use vertices.
 var key = mesh.get_instance_id()
 if counts.has(key):return counts[key]
 var total = 0
 for surface in mesh.get_surface_count():
  var arrays = mesh.surface_get_arrays(surface)
  var indices = arrays[Mesh.ARRAY_INDEX]
  var length = indices.size() if indices != null and not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()
  check(length > 0 and length % 3 == 0,"triangle surface "+mesh.get_class())
  total += int(length / 3)
 if mesh is PlaneMesh:check(total == 2,"contact plane has two triangles")
 counts[key] = total
 return total

func sample(meshes,id):
 var faces = 0
 var visible = 0
 for node in meshes:
  if node.is_visible_in_tree():
   visible += 1
   faces += triangles(node.mesh)
 if faces > peak_faces:
  peak_faces = faces
  peak_meshes = visible
  peak_id = id
  peak_time = scene._time

func in_shot(point):
 var camera = scene._studio.camera
 if camera.is_position_behind(point):return false
 return Rect2(Vector2.ZERO,Vector2(scene.viewport.size)).has_point(camera.unproject_position(point))

func pose(id,frame):
 var index = scene._current
 var job = scene._jobs[index]
 var item = scene.items[index]
 var wrist = scene._actor.arms[1][2]
 var caption = "%s %s frame %d" % [id,scene.viewport.size,frame]
 var beat = scene._time / Stage.BEAT - index
 check(in_shot(scene._actor.head.global_position + Vector3.UP*.64),caption+" head")
 check(in_shot(item.global_position),caption+" object")
 check(in_shot(wrist.global_position),caption+" wrist")
 if scene._giving:
  check(in_shot(scene._mia.head.global_position + Vector3.UP*.64),caption+" recipient")
  if beat > .78:
   for arm in scene._mia.arms:
    check(arm[2].global_position.distance_to(item.global_position) < .2,caption+" receiving palm")
 if beat > .2 and beat < .76:
  # The grip offset is in stage coordinates. Project both ends into world
  # space before measuring the actor's hold.
  var target = item.get_parent().to_global(item.position + job.grip)
  var gap = wrist.global_position.distance_to(target)
  max_gap = maxf(max_gap,gap)
  grips += 1
  check(gap < .01,caption+" hand contact")
 if job.cmd.prep == "in":
  var edge = scene._tray[1].to_global(Vector3(-1.3,0,0))
  check(edge.y > scene._tray[0].global_position.y+1.,caption+" open lid")
 poses += 1

func positions():
 return scene.items.map(func(item):return item.global_position)

func exercise(task):
 scene.prepare(task)
 if task.has("card_tiles"):
  var label = scene.items[0].get_child(0)
  var viewer = label.global_position.direction_to(scene._studio.camera.global_position)
  check(label.global_basis.z.dot(viewer)>.6,"label facing viewer "+task.id)
 var starts = positions()
 scene.play(task.steps)
 scene.tick(.87)
 var held = positions()
 scene.suspend()
 scene.tick(.8)
 check(positions() == held and scene.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,task.id+" pause")
 scene.resume()
 scene.prepare(task)
 check(positions() == starts and not scene.busy,task.id+" undo")
 for size in SIZES:
  scene.resize(size)
  scene.play(task.steps)
  var meshes = scene.viewport.find_children("*","MeshInstance3D",true,false)
  check(not meshes.is_empty() and scene._studio.camera.current,task.id+" live camera and props")
  var budget = ceili(Stage.BEAT * scene.items.size() / STEP) + 3
  for frame in budget:
   scene.tick(STEP)
   pose(task.id,frame)
   sample(meshes,task.id)
   if not scene.busy:break
  check(not scene.busy and scene.step_index == task.steps.size()-1,task.id+" ordered completion")
  for i in scene.items.size():
   var target = scene.items[i].get_parent().to_global(scene._jobs[i].end)
   check(scene.items[i].global_position.distance_to(target) < .02,task.id+" endpoint")
  if scene.items.size() == 2:
   check(scene.items[0].global_position.distance_to(scene.items[1].global_position) > .518,task.id+" prop spacing")
 scene.play(task.steps)
 scene.tick(6.)
 check(not scene.busy,task.id+" replay")

func run():
 OS.add_logger(errors)
 var book = Book.new()
 var rules = Rules.new()
 check(book.load_catalog(),"original catalog")
 var tasks = rules.catalog(book)
 var visited = {}
 for room in rules.ROOMS:
  var initial = root.get_child_count()
  scene.mount(root,room,SIZES[0],rules.ROOMS.find(room))
  for i in 3:await process_frame
  var viewport = scene.viewport
  for task in tasks:
   if task.room != room:continue
   exercise(task)
   visited[task.id] = true
  for turn in 5:
   var card = rules.build(book,room,["004-022"],turn)[0]
   check(card.has("card_tiles"),"word card in "+room)
   exercise(card)
   visited[room+card.id] = true
  scene.release()
  scene.release()
  for i in 3:await process_frame
  check(not is_instance_valid(viewport) and root.get_child_count() == initial,"release "+room)
 check(visited.size() == tasks.size()+5*rules.ROOMS.size() and tasks.size() >= 30,"every original sentence and all five card actions per room")
 check(peak_faces > 0 and grips > 0 and not errors.found,"geometry, grip and error monitors")
 OS.remove_logger(errors)
 print("Sentences geometry tasks=",visited.size()," sizes=",SIZES," poses=",poses," grips=",grips," max grip gap=",max_gap)
 print("Peak visible triangles=",peak_faces," meshes=",peak_meshes," task=",peak_id," time=",peak_time)
 print("Sentences geometry: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

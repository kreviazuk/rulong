extends SceneTree
# Check the isolated shop scene without loading a player save.
const STORE := "res://assets/venues/donki/"
const Merch = preload("res://assets/venues/donki/interior/merchandise.gd")
var failures := 0

func _init():
 verify.call_deferred()

func check(ok, message):
 if not ok:
  failures += 1
  printerr("FAIL: ", message)

func verify():
 var scene = load(STORE + "interior/hall.tscn").instantiate()
 root.add_child(scene)
 var groups = JSON.parse_string(FileAccess.get_file_as_string("res://data/donki.json"))
 var stock = scene.get_node("Merchandise")
 var poses = JSON.parse_string(FileAccess.get_file_as_string(Merch.PLACEMENT))
 var ids := {}
 var boxes: Array[AABB] = []
 var triangles := 0
 check(groups.size() == 8, "department count")
 for group in groups:
  check(group.items.size() == 8, group.id)
  for item in group.items:
   var id = item.id
   check(not ids.has(id), "duplicate " + id)
   ids[id] = true
   var display = stock.get_node_or_null(id)
   check(display != null, "missing " + id)
   if display == null:
    continue
   var batch: MultiMesh = display.multimesh
   var image: Texture2D = load(STORE + "products/" + group.id + "/" + id + ".png")
   check(image != null and image.get_size() == Vector2(256,256), "icon " + id)
   check(batch.instance_count >= 2 and batch.mesh.get_surface_count() == 1, "batch " + id)
   check(poses[id].size() == batch.instance_count, "quantity " + id)
   triangles += batch.mesh.surface_get_array_index_len(0) * batch.instance_count / 3
   var bounds := batch.mesh.get_aabb()
   check(abs(bounds.position.y) < .001 and abs(bounds.size[bounds.size.max_axis_index()] - .60) < .002, "bounds " + id)
   for k in batch.instance_count:
    # The headless dummy renderer returns identity for every MultiMesh read.
    var placement := Merch.instance_pose(poses[id][k])
    if DisplayServer.get_name() != "headless":
     check(batch.get_instance_transform(k).is_equal_approx(placement), "transform " + id)
    var box: AABB = placement * bounds
    check(box.position.x >= 1.5 or box.end.x <= -1.5, "main aisle " + id)
    check(box.position.y >= .29 and box.end.y < 2.14, "shelf height " + id)
    var inner = box.grow(-.003)
    for other in boxes:
     if inner.intersects(other):
      check(false, "overlap " + id + " at " + str(box.get_center()))
      break
    boxes.append(inner)
 check(ids.size() == poses.size(), "placement types")
 check(ids.size() == stock.get_child_count(), "batch count")
 for sign in ["Mural","Header","EntranceMat"]:
  var panel = scene.get_node(sign)
  var letters = panel.get_node("Name")
  check(letters.mesh.text == "DONKI" and letters.layers == panel.layers, sign+" name")
  var extent = letters.mesh.get_aabb().size * letters.scale
  check(extent.x < panel.mesh.size.x and extent.y < panel.mesh.size.y, sign+" bounds")
 var wall = scene.get_node("Mural")
 check(wall.get_node("Slogan").mesh.text=="DAILY DEALS","English banner")
 for side in ["Left","Right"]:
  var print_panel = wall.get_node(side)
  var mat = print_panel.material_override
  var ratio = mat.albedo_texture.get_size().aspect() * mat.uv1_scale.x / mat.uv1_scale.y
  check(abs(print_panel.mesh.size.aspect()-ratio) < .001, side+" illustration aspect")
  check(mat.uv1_scale.x==.25 and mat.uv1_offset.x==(0. if side=="Left" else .75),side+" artwork only")
 if "--visual" in OS.get_cmdline_user_args():
  var cam=Camera3D.new()
  root.add_child(cam)
  cam.fov=44
  cam.position=Vector3(0,3.8,-3.15)
  cam.make_current()
  var sun=DirectionalLight3D.new()
  root.add_child(sun)
  sun.rotation_degrees=Vector3(-35,-35,0)
  for i in 3:await process_frame
  RenderingServer.force_draw()
  var picture=root.get_texture().get_image()
  check(picture.save_png("user://shop_sign.png")==OK,"visual capture")
 print("Donki: ",ids.size()," models, ",boxes.size()," placements, ",triangles," product triangles, ",failures," failures")
 scene.free()
 quit(1 if failures else 0)

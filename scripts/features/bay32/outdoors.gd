extends RefCounted

# Coast owns one instance across stage rebuilds. All layers share the
# street viewport and game calendar. Animation state lasts one visit.
var seasons = preload("seasons/main.gd").new()
var ocean = preload("ocean/main.gd").new()
var air = preload("air/main.gd").new()
var traffic = preload("traffic/main.gd").new()
var street = preload("street/main.gd").new()
var _stage: Node3D
var _paused := false

func attach(g, f) -> void:
 if is_instance_valid(_stage) and _stage == f.stage:
  tick(g, f, 0.)
  return
 release()
 if not is_instance_valid(f.stage):
  return
 _stage = f.stage
 # Resolve seasonal lighting before ships, aircraft and harbour lights.
 seasons.attach(g, f)
 ocean.attach(g, f)
 air.attach(g, f)
 traffic.attach(g, f)
 street.attach(g, f)
 if _paused:
  suspend()

func tick(g, f, dt: float) -> void:
 if not is_instance_valid(_stage):
  return
 if _stage != f.stage or not f.active:
  release()
  return
 if _paused or g.get_tree().paused or not is_finite(dt) or dt < 0.:
  return
 if f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED:
  return
 # Retain the preview's lighting under menus, but freeze the weather clock.
 var live: bool = g.page == f.PAGE and f.mode in ["walk", "motor", "photo", "wait", "cross", "detail"]
 seasons.tick(g, f, dt if live or g.sky.preview else 0.)
 ocean.tick(g, f, dt)
 air.tick(g, f, dt)
 traffic.tick(g, f, dt)
 if is_instance_valid(street.root):
  street.tick(g, f, dt)

func set_reduced_motion(enabled: bool) -> void:
 seasons.set_reduced_motion(enabled)

func nearby(g, f) -> Dictionary:
 return {} if _paused else street.nearby(g, f)

func activate(g, f, id: String) -> bool:
 return not _paused and street.activate(g, f, id)

func suspend() -> void:
 _paused = true
 street.cancel()
 ocean.suspend()
 air.suspend()
 seasons.suspend()

func resume() -> void:
 _paused = false
 seasons.resume()
 ocean.resume()
 air.resume()

func release() -> void:
 # Return the borrowed walkers before their pool disappears. Restore the
 # East skyline and tree materials while the original meshes still exist.
 street.release()
 traffic.release()
 air.release()
 ocean.release()
 seasons.release()
 _stage = null

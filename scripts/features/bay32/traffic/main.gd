extends RefCounted

# One instance per coast stage. All geometry stays in the distant scenery.
const Flow = preload("rules/flow.gd")
const Fleet = preload("art/fleet.gd")
const Harbour = preload("feedback/harbour.gd")
const LIVE_MODES := ["walk", "motor", "photo", "detail"]
# Include the suspension lamps, the abutments, and the furthest beam of a car.
const BRIDGE_BOUNDS := AABB(Vector3(-148, 7, 161), Vector3(146, 27, 30))
const CITY_BOUNDS := AABB(Vector3(182, -1, -204), Vector3(95, 39, 312))

class TrafficLayer extends Node3D:
    var background := false
    var unfocused := false

    func _notification(what: int) -> void:
        match what:
            NOTIFICATION_APPLICATION_PAUSED: background = true
            NOTIFICATION_APPLICATION_RESUMED: background = false
            NOTIFICATION_WM_WINDOW_FOCUS_OUT: unfocused = true
            NOTIFICATION_WM_WINDOW_FOCUS_IN: unfocused = false

var root: TrafficLayer
var bridge: Node3D
var city: Node3D
var flow := Flow.new()
var fleet := Fleet.new()
var lights := Harbour.new()
var elapsed := 0.0
var dusk := 0.0
var weather := 0.0
var quality := 1
var powered := true
var _unseen := 0.0
var _eye := Transform3D.IDENTITY
var _projection := Projection.IDENTITY
var _port_in_view := false

func attach(g, f) -> void:
    release()
    if not is_instance_valid(f.stage):
        return
    root = TrafficLayer.new()
    root.name = "Bay32Traffic"
    f.stage.add_child(root)
    bridge = Node3D.new()
    bridge.name = "Strait"
    root.add_child(bridge)
    city = Node3D.new()
    city.name = "Harbour"
    root.add_child(city)
    flow.reset()
    fleet.build(bridge, flow.cars)
    lights.build(city, f.stage, bridge)
    _sync(f.stage, g.s.time, 0.0)

func tick(g, f, dt: float) -> void:
    if not is_instance_valid(root):
        return
    if not is_instance_valid(f.stage) or root.get_parent() != f.stage:
        release()
        return
    if not root.is_inside_tree() or root.background or root.unfocused or root.get_tree().paused:
        return
    if not f.active or g.page != f.PAGE or f.mode not in LIVE_MODES:
        return
    if f.stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED:
        return
    if dt >= 0.0 and is_finite(dt):
        _sync(f.stage, g.s.time, dt)

func _sync(stage, minutes: int, dt: float) -> void:
    elapsed += dt
    quality = stage.quality
    powered = not stage.blackout
    dusk = _twilight(stage.hours, minutes)
    match stage.front:
        1: weather = 1.0
        2: weather = 0.8
        3: weather = 0.35
        _: weather = 0.0
    _frame(stage.cam)
    city.visible = powered and dusk > 0.0 and _port_in_view
    # Advance analytically when the bridge comes back into view. Never simulate
    # hidden frames or upload their instance transforms to the renderer.
    _unseen += dt
    if bridge.visible:
        flow.advance(_unseen)
        _unseen = 0.0
        fleet.sync(flow.cars, dusk, weather, quality)
    # The local windows material also serves the existing water reflection.
    lights.sync(stage, elapsed, dusk, powered, quality)

# Coast.sync_light selects hour 1 for both dawn and sunset. A lighting preview
# can request that sky at any time, so use a representative midpoint there.
static func _twilight(hour: int, minutes: int) -> float:
    if hour != 1:
        return 1.0 if hour == 2 else 0.0
    if minutes >= 1020 and minutes <= 1170:
        return lerpf(0.12, 0.94, (minutes - 1020) / 150.0)
    if minutes >= 360 and minutes <= 405:
        return lerpf(0.94, 0.12, (minutes - 360) / 45.0)
    return 0.55

func _frame(cam: Camera3D) -> void:
    # Include zoom and viewport aspect changes even when standing still.
    var eye := cam.get_camera_transform()
    var projection := cam.get_camera_projection()
    if eye == _eye and projection == _projection:
        return
    _eye = eye
    _projection = projection
    var planes := cam.get_frustum()
    bridge.visible = _in_view(planes, BRIDGE_BOUNDS)
    _port_in_view = _in_view(planes, CITY_BOUNDS)

static func _in_view(planes: Array[Plane], bounds: AABB) -> bool:
    # A street view can contain just one end of the bridge. Frustum normals
    # point outwards, so reject only fully separated boxes.
    for plane in planes:
        if plane.is_point_over(bounds.get_support(-plane.normal)):
            return false
    return true

func release() -> void:
    lights.release()
    fleet.release()
    if is_instance_valid(root):
        root.free()
    root = null
    bridge = null
    city = null
    flow.cars.clear()
    elapsed = 0.0
    _unseen = 0.0
    _projection = Projection.IDENTITY
    _port_in_view = false

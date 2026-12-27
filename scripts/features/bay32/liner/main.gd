extends "course.gd"

const Ship = preload("art/ship.gd")
const Lens = preload("lens.gd")
const Passengers = preload("passengers.gd")
const Evening = preload("feedback/evening.gd")
const Chart = preload("chart.gd")
const STICK = Vector2(88,358)
var art = Ship.new()
var camera = Lens.new()
var cast = Passengers.new()
var evening = Evening.new()
var chart = Chart.new()
var view: SubViewport
var hot := {}
var clock := 0.0
var phase := 0.0
var paused := false
var leaving := false
var gesture := ""
var gesture_time := 0.0
var note := ""
var note_time := 0.0
var photograph: ImageTexture
var sightings := 0
var prints: Array[ImageTexture] = []
var missed := false
var language
var _prior := ""
var _down := Vector2.ZERO
var _last := Vector2.ZERO
var _held := ""
var _action := ""
var _ready := false

static func valid(d,s):
	return Voyage.valid(d,s)

func title():
	return chart.label("Ocean liner",language != null and language.chinese)

func start(h):
	if is_instance_valid(view): release()
	voyage = Voyage.new()
	_ready = voyage.begin(int(h.s.day),h.data)
	leaving = not _ready
	paused = false
	mode = "walk"
	clock = 0.
	phase = 0.
	floor_id = "deck"
	point = Layout.POINTS.deck.spawn
	gesture_time = 0.
	note_time = 0.
	photograph = null
	prints.clear()
	sightings = 0
	missed = false
	_clear_input()

func mount(h,g):
	if not _ready or is_instance_valid(view): return
	language = g.language
	var quality = clampi(g.venues.coast.quality,0,2)
	view = SubViewport.new()
	view.name = "LinerVoyage"
	view.own_world_3d = true
	view.size = [Vector2i(1000,450),Vector2i(1440,648),Vector2i(1800,810)][quality]
	if quality == 2: view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	g.add_child(view)
	var scene := Node3D.new()
	view.add_child(scene)
	art = Ship.new()
	art.build(scene,quality)
	art.show_floor(floor_id,0)
	camera = Lens.new()
	camera.mount(scene,art.ship,view.size)
	var style = h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0])
	cast = Passengers.new()
	cast.build(art.ship,style,self,quality)
	_frame(0.,false)

func release():
	_ready = false
	_clear_input()
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		cast.release()
		art.release()
		view.queue_free()
	view = null
	camera = null
	language = null
	photograph = null
	prints.clear()
	_grids.clear()

func _clear_input():
	_held = ""
	_action = ""
	hot.clear()
	stop()

func suspend():
	if paused or not _ready: return
	_prior = mode
	paused = true
	mode = "paused"
	_clear_input()
	if is_instance_valid(view): view.render_target_update_mode = SubViewport.UPDATE_DISABLED

func resume():
	if not paused or not _ready: return
	paused = false
	mode = _prior
	_clear_input()
	if is_instance_valid(view): view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _open(next: String):
	_clear_input()
	mode = next
	camera.reset()
	note_time = 0.
	gesture_time = 0.

func back(_h):
	if not _ready: return false
	if paused: resume()
	elif mode == "scope": _open("view")
	elif mode == "walk": _open("leave")
	else: _open("walk")
	return true

func _floor(id,spawn):
	_open("walk")
	floor_id = id
	point = Layout.POINTS[id][spawn]
	art.show_floor(id,voyage.cabin)
	camera.frame(self,0.,true)

func _notify(message,pose=""):
	note = message
	note_time = 2.75
	gesture = pose
	gesture_time = 2.7 if pose == "eat" else (1.34 if pose != "" else 0.)

func _interact(day):
	var spot = nearest()
	if spot == "" or _action != spot: return
	stop()
	match spot:
		"board":
			_open("ticket")
		"cabin","dining":
			if spot == "dining" and not voyage.packed:
				_notify("Leave your bag in your cabin first.")
				return
			_floor(spot,"exit")
		"view":
			if not voyage.viewed: voyage.act("view",day)
			_open("view")
		"bag":
			if voyage.act("bag",day):
				_notify("Bag put away. Dinner is ready.","work")
		"exit":
			_floor("deck",floor_id)
		"meal","dance":
			_open(spot)
			evening.start(spot,voyage.cabin+day)
		"return":
			_open("postcard" if voyage.danced else "leave")

# Take only a copy of this private viewport. The postcard lasts for the
# voyage, and is neither written to disk nor added to the street's album.
func _exposure() -> ImageTexture:
	if DisplayServer.get_name() != "headless":
		var shot := view.get_texture().get_image()
		if shot != null and not shot.is_empty():
			shot.resize(760,342,Image.INTERPOLATE_BILINEAR)
			return ImageTexture.create_from_image(shot)
	return null

func _photo():
	photograph = _exposure()
	_open("walk")
	_notify("Photo added to your postcard.")

func focus_offset() -> Vector2:
	var at = art.landmark() if sightings == 0 else art.yacht()
	return camera.offset_from_center(at)

func in_frame() -> bool:
	var offset := focus_offset().abs()
	return offset.x <= 72. and offset.y <= 68.

func _capture():
	missed = not in_frame()
	if missed: return
	var printout := _exposure()
	if printout != null: prints.append(printout)
	sightings += 1
	if sightings == 2:
		_open("walk")
		_notify("Two photos for your postcard!")

func _choose(h,id):
	var day := int(h.s.day)
	if id == "cancel" or id == "resume":
		back(h)
		return
	match mode:
		"walk":
			if id == "action": _interact(day)
			elif id == "leave": _open("leave")
			elif id == "goal":
				camera.reset()
				walk_to(goal())
			elif id.begins_with("to_"):
				walk_to(id.trim_prefix("to_"))
		"ticket":
			if id in ["601","602"] and voyage.act(id,day):
				_open("walk")
				art.show_floor("deck",voyage.cabin)
				_aim(Vector2(0,4.82))
				_notify("Welcome aboard. Your key is ready.")
		"view":
			if id == "photo": _photo()
			elif id == "scope" and floor_id == "deck" and sightings < 2:
				_open("scope")
				missed = false
				camera.frame(self,0.,true)
		"scope":
			if id == "capture": _capture()
		"meal","dance":
			if evening.choose(id) and voyage.act(mode,day):
				var dining = mode == "meal"
				_open("walk")
				if dining:
					art.order(evening.food,evening.drink)
					_notify("Enjoy your meal! The dance floor is open.","eat")
				else:
					_notify("What a duet! Head back to the pier.","play")
		"postcard","leave":
			if id == "confirm":
				leaving = voyage.act("return" if mode == "postcard" else "leave",day)
				if not leaving: _notify("Could not save. Tap again to retry.")
				_clear_input()

func _button(p):
	for key in hot:
		if hot[key].has_point(p): return key
	return ""

func _stick(p):
	var delta: Vector2 = (p-STICK)/43.
	move_axis = delta.limit_length() if delta.length() > .12 else Vector2.ZERO

func input(h,kind,p):
	if not is_instance_valid(view) or leaving: return
	if kind == "cancel":
		_held = ""
		_action = ""
		stop()
		return
	if kind == "down":
		_held = _button(p)
		_action = nearest() if _held == "action" else ""
		_down = p
		_last = p
		if _held == "" and mode == "walk" and p.distance_to(STICK) < 73.:
			_held = "stick"
			stop()
			_stick(p)
		if _held == "" and mode in ["walk","view","scope"]: _held = "surface"
		return
	if _held == "": return
	if kind == "move":
		if _held == "stick": _stick(p)
		elif _held in ["surface","pan"]:
			if _held == "pan" or p.distance_to(_down) > 9.:
				_held = "pan"
				gesture_time = 0.
				if mode == "scope": camera.aim_scope(p-_last)
				else: camera.pan(p-_last,mode == "view",floor_id == "deck")
		elif not hot.has(_held) or not hot[_held].has_point(p):
			_held = ""
		_last = p
	if kind != "up": return
	var held := _held
	_held = ""
	if held == "stick":
		move_axis = Vector2.ZERO
	elif held == "surface" and mode == "walk" and p.distance_to(_down) <= 9.:
		var dest = camera.floor_point(floor_id,p)
		if dest.is_finite(): _aim(dest)
	elif held == _button(p):
		_choose(h,held)

func _frame(dt,walking):
	art.tick(dt,phase,voyage.packed,voyage.served)
	cast.frame(self,walking,dt)
	camera.frame(self,dt)

func tick(_h,dt):
	if paused or leaving or not is_instance_valid(view): return
	dt = clampf(dt,0.,.05)
	clock += dt
	note_time = maxf(0.,note_time-dt)
	gesture_time = maxf(0.,gesture_time-dt)
	var dusk := 0.0
	if voyage.served: dusk = 2.
	elif voyage.packed or voyage.viewed: dusk = 1.
	phase = move_toward(phase,dusk,dt*.45)
	var walking = mode == "walk" and _walk(dt,camera.yaw)
	if walking: gesture_time = 0.
	if mode in ["meal","dance"]: evening.tick(dt)
	_frame(dt,walking)

func draw(h):
	hot.clear()
	if leaving or not is_instance_valid(view): return
	if DisplayServer.get_name() != "headless":
		h.ui.draw_texture_rect(view.get_texture(),h.FIELD,false)
	if mode in ["meal","dance"]:
		evening.draw(h,hot,language.chinese)
	else:
		chart.draw(h,self,language.chinese)

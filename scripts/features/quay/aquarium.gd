extends RefCounted

const Rules = preload("res://scripts/features/quay/aquarium_rules.gd")
const Art = preload("res://scripts/features/quay/aquarium_art.gd")
const UI = preload("res://scripts/features/quay/aquarium_ui.gd")
const FIELD = Rect2(0, 0, 1000, 450)
# Each two-round set visits all six species in a different order.
const DECKS = [[0, 3, 2], [4, 1, 5], [1, 2, 3], [5, 4, 0], [2, 4, 5], [3, 1, 0]]

var view: SubViewport
var camera: Camera3D
var room: Node3D
var rules
var art
var hud = UI.new()

var phase := "ready"
var score := 0
var done := false
var cards: Array = []
var index := 0
var target := 0
var tank := 0
var pan := 0.0
var tilt := 0.0
var zoom := 1.0
var last: Dictionary = {}
var best: Dictionary = {}
var _deck := 0
var _tanks := {}

func mount(_h, g):
	release()
	view = SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1250, 562)
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	g.add_child(view)
	camera = Camera3D.new()
	view.add_child(camera)
	camera.current = true
	rules = Rules.new()
	restart()

func _reset_round():
	phase = "ready"
	score = 0
	done = false
	index = 0
	cards = []
	target = 0
	last = {}
	best = {}

func restart():
	if not is_instance_valid(view):
		return
	_reset_round()
	cards = DECKS[_deck].duplicate()
	_deck = (_deck + 1) % DECKS.size()
	target = cards[index]
	rules.reset()
	for stage in _tanks.values():
		stage.elapsed = 0.0
	_open_tank(0 if target < 3 else 1)

# Build each reef only on its first visit. Hidden reefs have no active clock.
func _show_tank(zone: int, fish: Array, rocks: Array):
	if room:
		room.hide()
	tank = zone
	if not _tanks.has(tank):
		room = Node3D.new()
		view.add_child(room)
		art = Art.new()
		art.build(room, tank, fish, rocks)
		_tanks[tank] = {"room": room, "art": art, "elapsed": 0.0}
	else:
		room = _tanks[tank].room
		art = _tanks[tank].art
		room.show()

func _open_tank(zone: int):
	hud.reset()
	pan = 0.0
	tilt = 0.0
	zoom = 1.0
	rules.set_tank(zone)
	_show_tank(zone, rules.fish, rules.rocks)
	rules.tick(_tanks[tank].elapsed)
	art.sync(rules.fish, rules.elapsed)
	_lens()

func _lens():
	camera.position = Vector3(pan, tilt, 9)
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(16.5)) / zoom))
	view.render_target_update_mode = SubViewport.UPDATE_ONCE

func tick(_h, dt):
	if done or not is_instance_valid(view) or dt <= 0:
		return
	hud.tick(dt)
	if phase == "play":
		rules.tick(dt)
		art.sync(rules.fish, rules.elapsed)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE

func draw(h):
	if not is_instance_valid(view):
		return
	h.ui.draw_texture_rect(view.get_texture(), FIELD, false)
	hud.draw(h, self)

func input(_h, kind, p):
	if done or not is_instance_valid(view):
		return
	var action: String = hud.input(self, kind, p)
	match phase:
		"ready":
			if action == "start":
				hud.reset()
				phase = "play"
		"play":
			match action:
				"tank":
					_tanks[tank].elapsed = rules.elapsed
					_open_tank(1 - tank)
				"lens":
					_lens()
				"snap":
					_snap()
		"photo":
			if action == "next":
				hud.reset()
				if index + 1 < cards.size():
					index += 1
					target = cards[index]
					phase = "play"
				else:
					_review_best()
		"best":
			if action == "finish":
				hud.reset()
				done = true

func _snap():
	var result: Dictionary = rules.shoot(camera, target)
	hud.reset()
	hud.flash(result.ok, result.message)
	if not result.ok:
		return
	# Freeze the exact pose scored by the shutter. No GPU readback, files or
	# advancing animation clocks are needed to recreate a shot in either tank.
	last = {
		"id": target, "points": result.points, "tank": tank,
		"tip": result.get("tip", result.message),
		"pan": pan, "tilt": tilt, "zoom": zoom, "elapsed": rules.elapsed,
		"fish": rules.fish.duplicate(true), "rocks": rules.rocks.duplicate(true)
	}
	if best.is_empty() or last.points > best.points:
		best = last
	score += result.points
	phase = "photo"

func _review_best():
	phase = "best"
	target = best.id
	pan = best.pan
	tilt = best.tilt
	zoom = best.zoom
	_show_tank(best.tank, best.fish, best.rocks)
	art.sync(best.fish, best.elapsed)
	_lens()

func release():
	hud.reset()
	if is_instance_valid(view):
		for stage in _tanks.values():
			stage.art.clear()
		view.queue_free()
	_tanks.clear()
	view = null
	room = null
	camera = null
	art = null
	rules = null
	_reset_round()
	_deck = 0

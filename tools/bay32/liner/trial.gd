extends RefCounted

# In-memory trial only. Reuse the normal 32 door, Hall and Lights event loop.
# No Desk.open() for the ship: that would add an unregistered key to a save.
const ENTRY = "res://scripts/features/bay32/liner/main.gd"
const DIRECTIONS = {
	KEY_W: Vector2.UP, KEY_UP: Vector2.UP, KEY_S: Vector2.DOWN, KEY_DOWN: Vector2.DOWN,
	KEY_A: Vector2.LEFT, KEY_LEFT: Vector2.LEFT, KEY_D: Vector2.RIGHT, KEY_RIGHT: Vector2.RIGHT
}
var game

func create(root):
	var g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(false)
	g.sim.choose_start("solo")
	root.add_child(g)
	g.s.pace = false
	if "--zh" in OS.get_cmdline_user_args():
		g.toggle_language()
	var coast = g.venues.coast
	coast.point = coast.guide.goal(coast.stage.district, 32)
	coast.guide.frame_stop(coast, 32)
	coast.stage.update(0., coast.point, coast.heading, false, true)
	g.venues.inputs.push_front(self)
	g.venues.screens.lights.run = draw
	g.venues.screens.lights.command = command
	return g

func _in_hall(lights):
	return lights.opened and lights.quay_id == 32 and lights.desk.key == "quay" \
		and lights.desk.game != game and lights.desk.game.mode == "lobby"

func draw(g):
	var lights = g.venues.lights
	lights.draw(g)
	# Secondary action in the gap between the existing title and clock.
	if _in_hall(lights):
		var label = "豪华游轮" if g.language.chinese else "Ocean liner"
		g.button(346, 3, 162, 42, label, lights.C + "liner", g.GOLD, "", 17, true)
	elif game != null and lights.desk.game == game:
		g.button(346, 3, 114, 42, g.language.next_label(), lights.C + "liner_lang", g.MINT, "", 17, true)

func command(g, op):
	var lights = g.venues.lights
	if op == "liner":
		if _in_hall(lights):
			launch(g)
	elif op == "liner_lang":
		if game != null and lights.desk.game == game:
			g.toggle_language()
	else:
		lights.command(g, op)

func launch(g):
	var coast = g.venues.coast
	var lights = g.venues.lights
	if not g.testing or g.sim.local or not coast.active or g.room >= 0 or coast.mode != "walk":
		return false
	if not g.sim.is_solo() or coast.primary(g) != "quay:32":
		return false
	if lights.opened:
		if g.page != lights.PAGE or not _in_hall(lights):
			return false
		lights.close_page()
	elif g.page != coast.PAGE:
		return false
	var album = game.voyage.snapshot() if game != null else {}
	coast.guide.clear()
	coast.next_point = null
	g.dragged = false
	g.pressed_on = ""
	coast.stage.set_rendering(false)
	lights.opened = true
	lights.quay_id = 32
	var desk = lights.Desk.new()
	lights.desk = desk
	desk.key = "quay"
	desk.sim = g.sim
	desk.s = g.s
	desk.ui = g.ui
	desk.begin(load(ENTRY), album)
	game = desk.game
	game.mount(desk, g)
	g.display(lights.PAGE)
	return true

# Only desktop shortcuts are special. All pointers, back, focus and pause
# continue through the shipping game and its one-finger Desk dispatcher.
func capture_input(g, event):
	if not event is InputEventKey or event.echo or game == null or g.venues.lights.desk.game != game:
		return false
	if event.keycode == KEY_L:
		if event.pressed:
			g.toggle_language()
		return true
	if not DIRECTIONS.has(event.keycode):
		return false
	if event.pressed and game.mode == "walk":
		g.held[event.keycode] = DIRECTIONS[event.keycode]
	else:
		g.held.erase(event.keycode)
	var axis := Vector2.ZERO
	for key in g.held:
		if DIRECTIONS.has(key):
			axis += DIRECTIONS[key]
	game.move_axis = axis.limit_length()
	return true

func close(g):
	if g.venues.lights.opened:
		g.venues.lights.release(g)
	g.venues.coast.close(g)
	game = null
	g.queue_free()

extends "res://scripts/features/lights/lights.gd"

# Preview-only wiring. Reuse the original menu, paddock, horse race and
# Desk stack. No activity-specific keys are registered in the life save.
const TRAILS = "trails"
const ENTRY = preload("res://scripts/features/bay33/trails/main.gd")

func attach(g):
	var v = g.venues
	assert(g.testing and not g.sim.local and not v.lights.opened)
	for list in [v.modules, v.tickers, v.inputs]:
		list[list.find(v.lights)] = self
	v.screens.erase("lights")
	register(v)

func _at_gate():
	return opened and desk.key == "ranch" and desk.game.mode == "paddock"

func command(g, op):
	if op != TRAILS:
		return super.command(g, op)
	if not _at_gate() or g.page != PAGE or finger >= 0 or not g.sim.is_solo():
		return
	suspend()
	var view = desk.game.stage.view
	if is_instance_valid(view):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	trail.append(desk)
	desk = Desk.new()
	desk.sim = g.sim
	desk.s = g.s
	desk.key = TRAILS
	desk.game = ENTRY.new()
	desk.game.start(desk)
	desk.game.mount(desk, g)
	g.display(PAGE)

func draw(g):
	if desk.key != TRAILS:
		super.draw(g)
		if _at_gate():
			g.button(338, 3, 166, 42, ENTRY.entrance(g.language.chinese), C + TRAILS, g.GOLD, "", 17, true)
		return
	g.origin = origin(g)
	desk.ui = g.ui
	g.ui.draw_set_transform(g.origin)
	desk.game.draw(desk)
	g.ui.draw_set_transform(Vector2.ZERO)
	desk.ui = null

func capture_input(g, event):
	if g.page == PAGE and desk.key == TRAILS:
		desk.game.capture_input(g, g.venues.coast, event)
		return true
	return super.capture_input(g, event)

func back(g):
	if desk.key == TRAILS and not desk.game.leaving and desk.game.back(desk):
		return
	super.back(g)
	# The original Ranch.stage.paint wakes its demand-rendered view on draw.

func suspend(what=0):
	super.suspend(what)
	if desk.key == TRAILS:
		desk.game.suspend()

func tick(g, dt):
	super.tick(g, dt)
	if desk.key == TRAILS and desk.game.leaving:
		back(g)

extends Node

# Drive the shipping root in deterministic time using a unique disposable
# solo save. No alternate screen registration, street UI or case save file.
const Book = preload("res://scripts/features/bay34/mystery/rules/book.gd")
const ENTRY = "screen/lights/mystery:street"
var g
var f
var m
var slot = ""
var manual = false
var paused = {}
var fail_write = false
var writes = 0
var commit: Callable

func boot(tree, path, interactive):
	slot = path
	manual = interactive
	g = load("res://main.tscn").instantiate()
	g.sim = g.Life.new(true, slot, true)
	if g.sim.choosing:g.sim.choose_start("solo")
	g.sim.s.pace = false
	tree.root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	if "--zh" in OS.get_cmdline_user_args():g.toggle_language()
	f = g.venues.coast
	g.add_child(self)
	set_process(manual)
	set_process_input(manual)
	mount(g.quest.mystery)

func mount(service):
	m = service
	g.quest.mystery = m
	g.quest._sync(g, f)
	commit = m.persist
	m.persist = store
	g.ui.queue_redraw()

func read_copy():
	var sim = g.Life.new(true, slot, true)
	if sim.source != "primary":return null
	return sim.s.extensions.get("lights", {}).get(Book.KEY, {})

func store(data):
	var path = g.sim.path
	if fail_write:g.sim.path = path + "-missing/save.json"
	var saved = commit.call(data)
	g.sim.path = path
	if saved:writes += 1
	return saved

func _process(dt):
	if paused.is_empty():g._process(dt)

func at_desk():
	var lights = g.venues.lights
	return g.page == lights.PAGE and lights.desk.key == "cases" and lights.desk.game.index == -1

func _input(e):
	if paused.is_empty():g._input(e)

func focus_out(what):
	paused[what] = true
	g.notification(what)

func focus_in(what):
	paused.erase(what)
	g.notification(NOTIFICATION_APPLICATION_RESUMED if what == NOTIFICATION_APPLICATION_PAUSED else NOTIFICATION_WM_WINDOW_FOCUS_IN)

func shutdown():
	manual = false
	set_process(false)
	set_process_input(false)
	m.release()
	commit = Callable()
	if g.venues.lights.opened:g.venues.lights.release(g)
	f.close(g)
	g.queue_free()

extends RefCounted

# Run as a transient Desk (begin, never open). No life clock, extension or
# reward transactions. Only a successful challenge counts towards this visit.
const Race = preload("rules/race.gd")
const Stage = preload("art/stage.gd")
const Controls = preload("feedback/controls.gd")
const Hud = preload("feedback/panel.gd")
const STEP = 1.0 / 60.
const DESIGN = Vector2(1000,500)

var race = Race.new()
var stage = Stage.new()
var controls = Controls.new()
var panel = Hud.new()
var field = Rect2(Vector2.ZERO,DESIGN)
var hot = {}
var phase = "closed"
var previous = ""
var paused = false
var leaving = false
var elapsed = 0.
var sport = 0
var practice = false
var best = [0,0,0,0,0]
var record = false
var quality = 1
var view = 0
var orbit = Vector2.ZERO
var stick = Vector2.ZERO
var action = false
var tap = false
var flash = 0.
var swap = false
var _host:WeakRef
var _toggle = Callable()
var _carry = 0.

static func rental_label(chinese:bool):
	return Hud.label(chinese)

func start(h):
	release()
	_host = weakref(h)
	paused = false
	leaving = false
	elapsed = 0.
	swap = false
	view = 0
	sport = 0
	best = [0,0,0,0,0]
	_begin("rental",false)

func mount(_h,g):
	if leaving: return
	controls.clear(self)
	_toggle = g.toggle_language
	quality = clampi(int(g.venues.coast.quality),0,2)
	stage.mount(g,self)
	_resize(g.get_viewport().get_visible_rect().size)
	stage.update(self,0.)
	_render()

func _resize(size):
	var area = Rect2(-((size-DESIGN)*.5).round(),size)
	if field != area:
		field = area
		controls.clear(self)
		hot.clear()
	var scale_by = minf([1024.,1600.,2048.][quality]/size.x,[.95,1.42,1.85][quality])
	var pixels = Vector2i((size*scale_by).round()).maxi(2)
	if stage.viewport.size != pixels:
		stage.viewport.size = pixels
		_render()

func _render():
	if not is_instance_valid(stage.viewport): return
	var mode = SubViewport.UPDATE_ALWAYS
	if paused or leaving: mode = SubViewport.UPDATE_DISABLED
	elif phase in ["pause","result"]: mode = SubViewport.UPDATE_ONCE
	stage.viewport.render_target_update_mode = mode

func suspend():
	paused = true
	controls.clear(self)
	_render()

func resume():
	if leaving: return
	paused = false
	_render()

func release():
	leaving = true
	suspend()
	phase = "closed"
	stage.release()
	hot.clear()
	_host = null
	_toggle = Callable()

func _show(next):
	previous = phase
	phase = next
	hot.clear()
	controls.clear(self)
	_render()

func _begin(next,training):
	_carry = 0.
	orbit = Vector2.ZERO
	flash = 0.
	record = false
	practice = training
	race.reset(sport,practice)
	_show(next)
	stage.update(self,0.)

func _finish():
	if phase == "play" and race.won and not practice and race.score > best[sport]:
		best[sport] = race.score
		record = true
	_show("result")

func back(h):
	match phase:
		"rental": return command(h,"leave")
		"pause": return command(h,"resume")
		"result","demo": return command(h,"shore")
		"play": return command(h,"pause")
	return false

func command(_h,id:String):
	if paused or leaving: return false
	match id:
		"language":
			if not _toggle.is_valid(): return false
			_toggle.call()
		"leave":
			if phase not in ["rental","result","pause"]: return false
			leaving = true
			controls.clear(self)
			_render()
		"shore":
			if phase == "rental": return false
			_begin("rental",false)
		"pause":
			if phase not in ["play","demo"]: return false
			_show("pause")
		"resume":
			if phase != "pause": return false
			_show(previous)
		"view":
			if phase not in ["play","demo"]: return false
			view = 1-view
			orbit = Vector2.ZERO
			stage.update(self,0.)
		"swap":
			if phase not in ["rental","pause"]: return false
			swap = not swap
			controls.clear(self)
		"demo","practice","challenge","retry","skip":
			if id == "skip":
				if phase != "demo": return false
				_begin("play",true)
			elif id == "retry":
				if phase not in ["pause","result"]: return false
				_begin("demo" if previous == "demo" else "play",practice)
			elif phase in ["rental","result"]:
				_begin("demo" if id == "demo" else "play",id == "practice")
			else: return false
		_:
			if phase != "rental" or id not in ["sport0","sport1","sport2","sport3","sport4"]:
				return false
			sport = int(id.right(1))
			race.reset(sport,false)
	return true

func input(h,kind,p):
	if kind == "cancel": controls.clear(self)
	elif not leaving and not paused: controls.pointer(self,h,kind,p,-3)

func capture_input(_g,_f,e):
	if leaving or _host == null: return false
	if not paused: controls.capture(self,_host.get_ref(),e)
	return true

func tick(_h,dt):
	if paused or leaving or phase in ["pause","result"] or not is_finite(dt): return
	var delta = clampf(dt,0.,.1)
	elapsed += delta
	if phase in ["play","demo"]:
		_carry += delta
		while _carry >= STEP:
			_carry -= STEP
			if phase == "demo":
				var guide = race.guide()
				stick = guide[0]
				action = guide[1]
			flash = .14 if action or tap else maxf(0.,flash-STEP)
			race.step(STEP,stick,action or tap)
			tap = false
			if race.done:
				_finish()
				break
	stage.update(self,delta)

# The caller supplies the same centered 1000 x 500 transform as the yacht.
# Extend the stage behind the HUD into the tablet and wide-screen margins.
func draw(h):
	hot.clear()
	if leaving or not is_instance_valid(stage.viewport): return
	_resize(h.ui.get_viewport().get_visible_rect().size)
	h.ui.draw_texture_rect(stage.viewport.get_texture(),field,false)
	panel.draw(h,self)

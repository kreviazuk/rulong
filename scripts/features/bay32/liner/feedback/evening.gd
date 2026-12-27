extends RefCounted

# The host advances this clock only while the activity owns the desk.
# The final button is edge-triggered; the voyage remains the only ledger.
const Cards = preload("cards.gd")
const Steps = preload("steps.gd")
const DEMO = .94
const REPLY = 1.9
const DUET = .88
const ROUNDS = 4
const DISHES = ["dish0", "dish1", "dish2"]
const MOVES = ["move0", "move1", "move2"]

var kind := ""
var step := 0
var state := ""
var help := false
var wrong := 0
var rejected := -1
var food := 0
var drink := 0
var sequence := [0, 1, 2, 0]
var elapsed := 0.
var clock := 0.
var limit := REPLY
var _steps := Steps.new()

func start(activity: String, seed_value: int) -> void:
	kind = activity
	step = 0
	wrong = 0
	rejected = -1
	help = false
	clock = 0.
	limit = REPLY
	# Local permutations, independent of the world's RNG and frame rate.
	var first := posmod(seed_value, 3)
	var direction := 1 if posmod(seed_value, 2) else -1
	food = first
	drink = posmod(first + direction, 3)
	for i in ROUNDS:
		sequence[i] = posmod(first + i * direction, 3)
	_enter("order" if kind == "meal" else "ready")

func _enter(next: String) -> void:
	state = next
	elapsed = 0.

func answer_id() -> String:
	if kind == "meal":
		return DISHES[food if step == 0 else drink]
	return MOVES[sequence[step]]

func _miss() -> void:
	wrong += 1
	help = true
	_enter("miss")

func tick(dt: float) -> void:
	if dt <= 0. or state == "done":
		return
	clock += dt
	elapsed += dt
	match state:
		"watch":
			if elapsed >= DEMO:
				limit = 4. if help else REPLY
				_enter("echo")
		"echo":
			if elapsed >= limit:
				_miss()
		"together":
			if elapsed >= DUET:
				if step == ROUNDS - 1:
					_enter("finish")
				else:
					step += 1
					_enter("watch")

func choose(id: String) -> bool:
	if state == "done":
		return false
	if id == "help":
		help = not help
		if help and state == "echo":
			limit = 4.
		return false
	match state:
		"order":
			if id not in DISHES:
				return false
			if id != answer_id():
				rejected = DISHES.find(id)
				wrong += 1
				help = true
			elif step == 0:
				step += 1
				rejected = -1
				elapsed = 0.
			else:
				_enter("done")
				return true
		"ready", "miss":
			if (state == "ready" and id == "begin") or (state == "miss" and id == "retry"):
				rejected = -1
				_enter("watch")
		"echo":
			if id in MOVES:
				if id == answer_id():
					_enter("together")
				else:
					rejected = MOVES.find(id)
					_miss()
		"finish":
			if id == "finish":
				_enter("done")
				return true
	return false

func pose(hero, partner) -> void:
	if kind == "meal":
		_steps.wait_table(hero, partner, clock)
	else:
		_steps.dance(hero, partner, self)

func draw(h, hot: Dictionary, zh: bool) -> void:
	if kind == "meal":
		Cards.menu(h, hot, zh, self)
	else:
		Cards.ball(h, hot, zh, self)

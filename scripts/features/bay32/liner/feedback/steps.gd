extends RefCounted

# Paint absolute bone poses after Hearth has placed both actors. Nothing
# accumulates on the scene root, even if the player stops mid-turn.
const Motion = preload("res://scripts/features/coast_motion.gd")
var _ik := Motion.new()

func _pose(a, index: int, q: Quaternion) -> void:
	a.rig.set_bone_pose_rotation(a.bone[index], q)

func _arms(a, spread: float, lift: float, elbow: float) -> void:
	for side in [-1., 1.]:
		var index := Motion.L_ARM if side < 0 else Motion.R_ARM
		_pose(a, index, Quaternion(Vector3.RIGHT, lift) * Quaternion(Vector3.BACK, side * spread))
		_pose(a, index + 1, Quaternion(Vector3.RIGHT, elbow))

func wait_table(hero, partner, t: float) -> void:
	if hero:
		_pose(hero.actor, Motion.HEAD, Quaternion(Vector3.RIGHT, -.08 + .09 * sin(3.6 * t)))
	if partner:
		var a = partner.actor
		_pose(a, Motion.R_ARM, Quaternion(Vector3.RIGHT, .67) * Quaternion(Vector3.BACK, .46))
		_pose(a, Motion.R_ARM + 1, Quaternion(Vector3.RIGHT, .72 + .26 * sin(3.6 * t)))

func dance(hero, partner, round_data) -> void:
	var phase: float = round_data.elapsed
	var lead_only := false
	var move_id: int = round_data.sequence[round_data.step]
	match round_data.state:
		"watch":
			phase /= round_data.DEMO
			lead_only = true
		"echo":
			phase = fposmod(phase / round_data.DEMO, 1.)
			lead_only = true
		"together":
			phase /= round_data.DUET
		"finish":
			move_id = 2
			phase = minf(phase / 1.45, 1.)
		_:
			phase = 0.
	if hero:
		_step(hero.actor, move_id, 0. if lead_only else phase, 1., round_data.clock)
	if partner:
		_step(partner.actor, move_id, phase, -1., round_data.clock)

func _step(a, move_id: int, progress: float, side: float, t: float) -> void:
	# Shift weight, lead with the free knee and return to a flat sole.
	var lift := sin(PI * progress)
	var accent := smoothstep(.0, .82, lift)
	var sway := .5 - .5 * cos(t * TAU / .94)
	var knee := .025 * sway
	var lean := 0.
	var foot := Vector3.ZERO
	var turn := 0.
	match move_id:
		0: # Open both arms high and step forward.
			knee += .047 * pow(sin(TAU * progress), 2.)
			foot = Vector3(-.12 * accent, .052 * lift, -.115 * lift)
			_arms(a, .16 + 2.04 * accent, .12, .2 + .28 * accent)
		1: # Pivot on the ball of one foot with arms extended.
			turn = side * TAU * smoothstep(.0, 1., progress)
			knee += .018 * accent
			foot = Vector3(.078 * lift, .087 * accent, -.24 * lift)
			_arms(a, .16 + 1.25 * accent, .2, .2)
		2: # A bow around the hips, with the shoes planted.
			lean = -.71 * accent
			knee += .035 * accent
			_arms(a, .16 + .19 * lift, .16 + .59 * accent, .19 + .29 * accent)
	a.bob = -knee
	_ik._torso(a, lean)
	_ik._solve_leg(a, Motion.L_LEG, foot if side < 0 else Vector3.ZERO, lean)
	_ik._solve_leg(a, Motion.R_LEG, foot if side > 0 else Vector3.ZERO, lean)
	_pose(a, Motion.HEAD, Quaternion(Vector3.RIGHT, .07 - .16 * lean))
	var yaw := turn + side * .104 * sin(t * TAU / .94) * (1. - accent)
	var spin := Quaternion(Vector3.UP, yaw)
	_pose(a, Motion.ROOT, spin * Quaternion(Vector3.RIGHT, lean))
	if move_id == 1:
		# Keep the supporting shoe anchored while the lifted foot circles it.
		var leg := Motion.L_LEG if side > 0 else Motion.R_LEG
		var planted: Vector3 = Vector3.RIGHT * a.rig.get_bone_rest(a.bone[leg]).origin.x
		var shift: Vector3 = planted - spin * planted
		a.rig.set_bone_pose_position(a.bone[Motion.ROOT], Vector3.UP * a.bob + shift)

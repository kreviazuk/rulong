extends RefCounted

const Paint = preload("palette.gd")
const RUSSET = "ed5224"
const ORANGE = "ff8123"
const GOLD = "ffbf35"
const HAIR = "322039"
const SKIN = "ffbb8d"
const INK = "182938"
const CREAM = "fff1cb"
const JADE = "009f97"
const SEA = "166068"
const SLATE = "324964"
const UP = Vector3.UP

var rig := Node3D.new()
var trunk: MeshInstance3D
var head: MeshInstance3D
var limbs := []
var buckle: Vector3
var hip: Vector3
var contacts := []

func build(parent: Node3D, p: Paint):
	parent.add_child(rig)
	rig.name = "Summiteer"
	_coat(p)
	trunk = p.finish(rig, "Shell")
	_face(p)
	head = p.finish(trunk, "Helmet")
	head.position = Vector3(0, .657, .046)
	for i in 4:
		var arm := i < 2
		var side := -1. if i % 2 == 0 else 1.
		var upper := _link(p, .076 if arm else .091, JADE if arm else SLATE, CREAM if arm else INK)
		var lower := _link(p, .063 if arm else .069, JADE if arm else INK, SEA if arm else SLATE)
		if arm:
			_hand(p, side)
		else:
			_shoe(p, side)
		limbs.append([upper, lower, p.finish(rig, "Glove" if arm else "Boot")])
		contacts.append(Vector3.ZERO)

func _coat(p: Paint):
	p.ball(Vector3.ZERO, Vector3(.184,.118,.146), SLATE, 0,0,0,1)
	p.ball(Vector3(0,.258,0), Vector3(.201,.268,.145), JADE, 0,0,0,1)
	p.ball(Vector3(0,.107,0), Vector3(.182,.102,.15), SEA, 0,0,0,1)
	p.ball(Vector3(0,.416,0), Vector3(.222,.105,.137), "2acbb3", 0,0,0,1)
	p.rod(Vector3(0,.101,-.142), Vector3(0,.45,-.143), .009, CREAM)
	for side in [-1., 1.]:
		p.ball(Vector3(.136*side,.286,0), Vector3(.027,.212,.124), INK, -.126*side,0,0,1)
		p.box(Vector3(.141*side,.335,-.126), Vector3(.04,.041,.016), GOLD)
		p.rod(Vector3(.166*side,.338,.082), Vector3(.035*side,.084,.149), .019, INK)
		p.rod(Vector3(.126*side,.279,.107), Vector3(.088*side,.21,.136), .02, SEA)
		p.rod(Vector3(.076*side,.19,-.132), Vector3(.143*side,.267,-.102), .009, SEA)
	# Folded hood, harness and a little chalk bag at the waist.
	p.ball(Vector3(0,.464,.081), Vector3(.188,.069,.133), SEA, 0,0,0,1)
	p.ball(Vector3(0,.434,.134), Vector3(.159,.085,.082), "2acbb3", 0,0,0,1)
	p.ball(Vector3(0,.059,.009), Vector3(.194,.062,.162), INK, 0,0,0,1)
	p.ball(Vector3(0,.066,.009), Vector3(.198,.033,.166), RUSSET, 0,0,0,1)
	p.box(Vector3(0,.064,-.172), Vector3(.073,.054,.018), GOLD)
	p.box(Vector3(0,.064,-.183), Vector3(.04,.021,.013), INK)
	p.rod(Vector3(-.083,-.018,.172), Vector3(-.083,.086,.172), .062, ORANGE)
	p.ball(Vector3(-.083,-.015,.172), Vector3(.062,.038,.062), RUSSET)
	p.rod(Vector3(-.083,.052,.172), Vector3(-.083,.079,.172), .067, CREAM)
	p.box(Vector3(-.083,.017,.235), Vector3(.031,.031,.007), CREAM,.785)
	for i in 2:
		for j in 10:
			var a := j * TAU / 10.
			var b := (j + 1) * TAU / 10.
			var at := Vector3(.065 + .085*i, .025,.166 - .046*i)
			p.rod(at + Vector3(cos(a)*.032,sin(a)*.059,0), at + Vector3(cos(b)*.032,sin(b)*.059,0), .009,
				GOLD if i == 0 else "b9d7e0")

func _face(p: Paint):
	p.ball(Vector3(0,-.017,-.013), Vector3(.212,.195,.193), SKIN, 0,0,0,2)
	p.ball(Vector3(0,.027,.031), Vector3(.232,.209,.198), HAIR, 0,0,0,1)
	for i in 9:
		var a := (i - 4) * .356
		var pos := Vector3(.183*sin(a),-.043,.025+.159*cos(a))
		p.ball(pos, Vector3(.072,.103+.01*cos(a*4),.057), HAIR, .17, a,0,1)
		p.ball(pos + Vector3(.048*sin(a),-.041,.042*cos(a)), Vector3(.011,.023,.012),"55364a",.12,a)
	for side in [-1.,1.]:
		p.ball(Vector3(.1*side,.068,-.159), Vector3(.114,.056,.054), HAIR, -.51*side,0,0,1)
		p.ball(Vector3(.192*side,.024,-.092), Vector3(.036,.101,.047), HAIR, -.18*side,0,0,1)
		p.ball(Vector3(.205*side,-.047,-.009), Vector3(.036,.048,.023), SKIN)
		p.rod(Vector3(.216*side,.042,-.065), Vector3(.149*side,-.145,-.057), .014, INK)
		p.rod(Vector3(.217*side,.04,.041), Vector3(.186*side,-.067,-.06), .013, INK)
		var at := Vector3(.081*side,-.035,-.187)
		p.ball(at, Vector3(.041,.054,.016), CREAM,0,0,0,1)
		p.ball(at + Vector3(0,0,-.009), Vector3(.033,.047,.015),HAIR,0,0,0,1)
		p.ball(at + Vector3(0,-.017,-.018), Vector3(.026,.024,.006),SEA,0,0,0,1)
		p.ball(at + Vector3(0,.002,-.022), Vector3(.023,.031,.006), "15142b")
		p.ball(at + Vector3(.01,.017,-.028), Vector3(.011,.013,.006), "ffffff")
		p.ball(at + Vector3(-.01,-.016,-.028), Vector3.ONE*.005, CREAM)
		p.ball(Vector3(.131*side,-.09,-.151), Vector3(.034,.017,.009),"f77f62",0,-.63*side)
	p.ball(Vector3(0,-.065,-.204),Vector3(.015,.013,.011),"ee956e")
	for i in 6:
		var a := (i-3.)*.013
		var b := a+.013
		p.rod(Vector3(a,-.122+9*a*a,-.18), Vector3(b,-.122+9*b*b,-.18),.0045,"852b38")
	# Helmet with an overhanging brim, vents and a white summit chevron.
	p.ball(Vector3(0,.113,.008), Vector3(.26,.173,.249), RUSSET,0,0,0,2)
	p.ball(Vector3(0,.144,0), Vector3(.252,.161,.248), ORANGE,0,0,0,2)
	p.ball(Vector3(0,.088,-.035), Vector3(.262,.036,.269), RUSSET,0,0,0,2)
	p.ball(Vector3(0,.093,0), Vector3(.264,.022,.259), CREAM,0,0,0,2)
	for side in [-1.,1.]:
		for j in 3:
			var a: float = side * (.88 + j*.53)
			p.ball(Vector3(.227*sin(a), .209, .227*cos(a)), Vector3(.023,.04,.012), INK, .26*side,a,-.47,1)
		for j in 2:
			p.rod(_chevron(j,side),_chevron(j+1,side),.012,CREAM)
		p.ball(Vector3(.258*side,.119,.017),Vector3(.008,.016,.016),INK)
	p.box(Vector3(0,.106,-.26),Vector3(.113,.059,.043),INK)
	p.box(Vector3(0,.108,-.285),Vector3(.075,.038,.012),"fff7b3")

func _chevron(i: int, side: float) -> Vector3:
	var x := .036*i*side
	var y := .086-.033*i
	return Vector3(x,.144+y,.248*sqrt(1.-x*x/.0635-y*y/.026))

func _link(p: Paint, r: float, tint: String, band: String) -> MeshInstance3D:
	p.rod(Vector3.ZERO, Vector3(0,.89,0), r*.94, tint)
	p.ball(Vector3(0,.42,0),Vector3(r*1.035,.627,r*1.035),tint,0,0,0,1)
	p.ball(Vector3(0,.948,0),Vector3(r*.933,.197,r*.933),tint,0,0,0,1)
	p.rod(UP*.72, UP*.853, r*.975, band)
	return p.finish(rig, "Segment")

func _hand(p: Paint, side: float):
	p.ball(Vector3(0,0,.045), Vector3(.07,.076,.041), INK,0,0,0,1)
	p.ball(Vector3(0,.014,.069), Vector3(.055,.044,.023), RUSSET,0,0,0,1)
	for j in 4:
		p.ball(Vector3(.027*(j-1.5),.041,.002), Vector3(.017,.031,.032), SKIN,0,0,0,1)
	p.ball(Vector3(-.055*side,.004,.021),Vector3(.028,.049,.027),SKIN,.41*side)
	p.box(Vector3(0,.011,.092),Vector3(.025,.025,.005),GOLD,.785)

func _shoe(p: Paint, side: float):
	p.ball(Vector3(0,.078,.09),Vector3(.076,.061,.127),INK,0,0,0,1)
	p.ball(Vector3(0,.049,.092),Vector3(.079,.033,.134),GOLD,0,0,0,1)
	p.ball(Vector3(0,.028,.092),Vector3(.08,.026,.135),INK,0,0,0,1)
	p.ball(Vector3(0,.091,.171),Vector3(.067,.072,.059),RUSSET,0,0,0,1)
	p.ball(Vector3(0,.112,.052),Vector3(.077,.022,.035),CREAM)
	p.box(Vector3(.072*side,.094,.055),Vector3(.011,.02,.052),RUSSET,.13)

func _segment(node: Node3D, start: Vector3, end: Vector3):
	var axis := end - start
	node.transform = Transform3D(Basis(Quaternion(UP, axis.normalized())).scaled_local(Vector3(1,axis.length(),1)),start)

func _reach(i: int, position: Vector3, free: bool):
	# Two-bone IK in a plane whose pole points outwards. The distal pivot
	# follows the boot or palm, so rolling a foot never detaches its toe.
	var side := -1. if i % 2 == 0 else 1.
	var arm := i < 2
	var origin := trunk.transform * (Vector3(side*.179,.414,0) if arm else Vector3(side*.102,0,0))
	var end: Node3D = limbs[i][2]
	end.position = position
	end.rotation = Vector3(0,-.14*side,-.09*side) if arm else Vector3(-.04,.27*side,0)
	var joint := end.transform * (Vector3(0,-.018,.057) if arm else Vector3(0,.119,.12))
	var direction := origin.direction_to(joint)
	var aim := Vector3(side,-.68,.72) if arm else Vector3(side,.3,-.37)
	if free:
		aim = Vector3(side,-.2,.83) if arm else Vector3(side*.48,.2,-1)
	var pole := aim.slide(direction).normalized()
	var length := .35 if arm else .364
	var bend := sqrt(maxf(.00032,length*length - origin.distance_squared_to(joint)*.25))
	var hinge := origin.lerp(joint,.5) + pole*bend
	_segment(limbs[i][0], origin, hinge)
	_segment(limbs[i][1], hinge, joint)

func pose(m: Dictionary, summit: Vector3):
	var s: Dictionary = m.s
	var old: Dictionary = m.previous if not m.previous.is_empty() else s
	var crown: bool = m.phase == "summit"
	var t: float = 0. if m.calm else m.clock
	var progress: float = m.motion
	var weight := smoothstep(0.,1.,progress)
	var carry := smoothstep(.1,1.,progress)
	var arc := sin(weight*PI)
	var slip: bool = m.falling and progress < 1.
	var lift := arc * (.54 if slip else .082)
	var lean := lerpf(old.lean, s.lean, carry)
	var breath := .008*sin(t*(2.9 if s.stamina>35 else 4.6))
	rig.position = summit if crown else Vector3.ZERO
	var crest: float = m.crest if crown else .0
	var turn := smoothstep(.744, 1., crest)
	rig.rotation.y = (PI-.45)*turn
	hip = old.hip.lerp(s.hip,carry) + Vector3(0,breath-lift*.54,lift*.64)
	var lip: float = .72 + [.12,.19,.30][s.route]
	var fold := sin(PI*smoothstep(.12,.865,crest))
	if crown:
		# First pull up against the lip, then rock the pelvis above the
		# planted knee. Work in shelf coordinates until the turn.
		hip -= summit
		hip = hip.lerp(Vector3(.038,.04,lip+.29), smoothstep(.045,.476,crest))
		hip = hip.lerp(Vector3(.126,.421,lip-.084), smoothstep(.425,.658,crest))
		hip = hip.lerp(Vector3(0,.795+breath,0), smoothstep(.613,.853,crest))
		lean *= 1.-smoothstep(0.,.3,crest)
	trunk.position = hip
	trunk.rotation = Vector3(-.065+lift*.28-.593*fold+turn*.091, -.122*lean, -.128*lean)
	head.rotation = Vector3(.11+.029*cos(t*2.03), .38*sin(.85*t) if crown else -.32*lean+.096*sin(t),.081*lean)
	buckle = trunk.transform * Vector3(.067,.071,.182)
	for i in 4:
		var p: Vector3 = old.holds[old.grip[i]]
		var q: Vector3 = s.holds[s.grip[i]]
		var side := -1. if i%2 == 0 else 1.
		var at := p.lerp(q,weight)
		if slip:
			at += Vector3(side*.096*arc,-lift*.55,lift)
		elif p != q:
			at += Vector3(side*.047,.079,.177)*arc
		if crown:
			at = _mantle(at - summit, i, side, lip, crest, t)
		contacts[i] = at
		_reach(i,at,crown)


# Move hands onto the rim one after another. The leading foot clears
# the lip first, then carries the torso while the lower foot steps up.
func _mantle(at: Vector3, i: int, side: float, lip: float, u: float, t: float) -> Vector3:
	if i < 2:
		var reach := smoothstep(.05+.062*i,.167+.062*i,u)
		var release := smoothstep(.485+.046*i,.726+.114*i,u)
		var palm := Vector3(side*.307,.047,lip-.033)
		var cheer := Vector3(side*.496,.673,-.12) if i == 0 else Vector3(side*(.443+.058*sin(t*6)),1.629+.018*sin(t*4),-.01)
		at = at.lerp(palm,reach)+Vector3(0,.077,.153)*sin(PI*reach)
		return at.lerp(cheer,release)+Vector3(side*.118,0,.11)*sin(PI*release)
	var lag := .10 if i == 2 else 0.
	var push := smoothstep(.035+lag,.254+lag,u)
	var raise := smoothstep(.256+lag,.494+lag,u)
	var plant := smoothstep(.48+lag,.696+lag,u)
	var step_in := smoothstep(.633+lag,.773+lag,u)
	at = at.lerp(Vector3(.224*side,-.697,lip+.138),push)
	at = at.lerp(Vector3(.312*side,.101,lip+.202),raise)
	at = at.lerp(Vector3(.242*side,.012,lip-.327),plant)
	at = at.lerp(Vector3(.187*side,.012,-.112+side*.027),step_in)
	at.y += .076*sin(PI*plant) + .044*sin(PI*step_in)
	return at

extends RefCounted

const Family = preload("res://scripts/features/lights/hearth_3d_family.gd")
const Painter = preload("res://scripts/features/decor_room.gd")
const Layout = preload("art/layout.gd")
var family = Family.new()
var patch := PlaneMesh.new()
var hero
var partner
var bag: MeshInstance3D
var crew := []

func _person(parent,id,key,style=[]):
	var person = family._new_actor(parent,{"key":key,"id":id,"age":27},style)
	var shade := MeshInstance3D.new()
	shade.mesh = patch
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	person.actor.body.add_child(shade)
	person.shadow = shade
	return person

func _contacts():
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.31,.68,1.])
	ramp.colors = PackedColorArray([Color("22172a95"),Color("26142670"),Color("361e3029"),Color("32112a00")])
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.gradient = ramp
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1.,.5)
	texture.fill = GradientTexture2D.FILL_RADIAL
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	patch.material = material
	patch.size = Vector2(1.02,.77)

func _guest(parent,id,key,level,p,yaw,pose):
	var actor = _person(parent,id,key)
	actor.yaw = yaw
	crew.append([actor,level,p,yaw,pose])

func build(parent,style,m,quality):
	_contacts()
	hero = _person(parent,0,"liner_passenger",style)
	hero.yaw = 0.0
	partner = _person(parent,1,"liner_lead")
	_guest(parent,7,"liner_steward","deck",m.STEWARD,PI-.59,"talk")
	_guest(parent,11,"liner_waiter","dining",Vector2(-4.16,-1.66),PI+.67,"talk")
	_guest(parent,6,"liner_sailor","deck",m.LOOKOUT,.12,"idle")
	if quality > 0:
		_guest(parent,14,"liner_reader","deck",Vector2(-3.38,4),-1.49,"listen")
		_guest(parent,12,"liner_guest","dining",Vector2(4.35,1.45),.58,"idle")
	bag = _valise()
	hero.actor.body.add_child(bag)

# A strapped leather case travels with the player until the cabin rack is used.
func _valise() -> MeshInstance3D:
	var painter = Painter.new()
	painter._primitives()
	painter.b(0,.275,0,.187,.39,.36,"a54d2e")
	for side in [-1,1]:
		painter.b(0,.275,side*.105,.202,.402,.035,"612c21")
		painter.b(.104,.361,side*.105,.012,.049,.047,"ffd05d")
		painter.b(0,.515,side*.074,.024,.092,.025,"603a29")
		painter.tube(0,.085,side*.11,.051,.139,"4f3230",90)
		for y in [.1,.452]:
			painter.b(0,y,side*.165,.202,.048,.039,"e69142")
	painter.b(0,.56,0,.035,.027,.163,"e49438")
	painter.tube(.103,.25,0,.058,.011,"ffecbf",90)
	painter.tube(.11,.25,0,.041,.012,"178b87",90)
	var obj := MeshInstance3D.new()
	obj.mesh = painter._mesh()
	painter.camera.free()
	painter.free()
	obj.position = Vector3(.333,-.04,0)
	return obj

func _place(who,level,p,pose,hour,dt):
	family._move(who,{"x":p.x*.5+4.0,"y":p.y*.5+2.5,"target":-1,"pose":pose},{},hour,dt)
	who.actor.body.position.y += Layout.height(level,p)
	var slope = .129 if level == "deck" and p.y > 7.7 else 0.
	who.shadow.rotation = Vector3(slope,-who.yaw,0.)
	who.shadow.position.y = .022 if level == "deck" else .013
	if level == "deck":
		if absf(p.x) > 3.4 and p.y < 1.0 and p.y > -1.24:
			who.shadow.position.y += .105
		if p.distance_to(Vector2(0,3.519)) < .45: who.shadow.position.y += .017

func frame(m,walking,dt):
	var level = m.floor_id
	var dancing = m.mode == "dance"
	var hour = int(round(m.phase))
	var p = m.point
	var pose = "walk" if walking else "idle"
	family.animation.clock = m.clock
	var target = PI-.21
	if m.mode == "walk" and not m.voyage.boarded:
		target = 0.
	elif m.mode == "ticket":
		target = -.77
		pose = "listen"
	elif dancing:
		p = Vector2(1.68,-.87)
		target = PI
	elif m.mode == "meal":
		p = Vector2(-2.52,.05)
		target = .82
		pose = "talk"
	elif m.mode == "view":
		target = 0.0
	elif m.mode == "postcard":
		pose = "talk"
	elif m.gesture_time > 0.0:
		pose = m.gesture
		if pose == "work": target = -.61
		if pose == "eat": target = -1.55
	if not walking:
		hero.yaw = lerp_angle(hero.yaw,target,1.-exp(-dt*5.))
	if dancing: hero.yaw = PI
	_place(hero,level,p,pose,hour,dt)
	bag.visible = not m.voyage.packed
	if bag.visible:
		var a = hero.actor
		a.rig.set_bone_pose_rotation(a.bone[10],Quaternion(Vector3.BACK,.156))
		a.rig.set_bone_pose_rotation(a.bone[11],Quaternion.IDENTITY)
		bag.rotation.x = .14*sin(TAU*a.phase) if walking else 0.
	partner.actor.body.visible = level == "dining"
	if partner.actor.body.visible:
		partner.yaw = PI if dancing else 2.39
		_place(partner,level,Vector2(3.34,-.87) if dancing else m.PARTNER,"idle" if dancing else "listen",hour,dt)
		if dancing: m.evening.pose(hero,partner)
	for passenger in crew:
		var person = passenger[0]
		person.actor.body.visible = level == passenger[1] and not dancing and m.mode != "view"
		if person.id == 7 and m.voyage.boarded and p.y < 5.8:
			person.actor.body.visible = false
		if person.actor.body.visible:
			person.yaw = passenger[3]+.091*sin(1.24*m.clock+person.id)
			_place(person,level,passenger[2],passenger[4],hour,dt)
			if m.mode == "meal" and person.id == 11: m.evening.pose(hero,person)

func release():
	hero = null
	bag = null
	partner = null
	crew.clear()

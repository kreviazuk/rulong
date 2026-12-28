extends RefCounted

const Motion = preload("res://scripts/features/coast_motion.gd")
const MODELS = [preload("res://assets/coast/actors/mini_alex.glb"), preload("res://assets/coast/actors/mini_mia.glb")]
const SKIN = preload("res://assets/coast/bay35/dubbing/art/face.gdshader")
const GRAIN = preload("res://assets/coast/grain.res")

var rig = Motion.new()
var actors := []
var masks := []
var shapes := PackedVector3Array()
var seats := [Vector3(-.616,0.,0.), Vector3(.616,0.,0.)]
var smiles := [.9,.84]
var brows := [0.,0.]
var gestures := [0.,0.]
var hands := [Vector3.ZERO,Vector3.ZERO]
var gaze := [Vector2.ZERO,Vector2.ZERO]
var mouths := [Vector2.ZERO,Vector2.ZERO]
var head_angles := [Vector3.ZERO,Vector3.ZERO]

func mount(parent):
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = SKIN
		mat.set_shader_parameter("grain",GRAIN)
		masks.append(mat)
		var actor = rig._spawn(parent,MODELS[i],["alex","mia"][i],mat)
		for part in actor.body.find_children("*","MeshInstance3D",true,false):
			part.mesh = _face_copy(part.mesh)
		actors.append(actor)

# Use landmarks from make_mini_actors.py, before skinning. Never write into
# the imported mesh: café encounters share its surfaces with this cast.
func _face_copy(mesh:Mesh) -> ArrayMesh:
	var copy := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays = mesh.surface_get_arrays(surface)
		var uv:PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bind := PackedVector2Array()
		bind.resize(points.size())
		for j in points.size():
			var p = points[j]
			bind[j] = Vector2(p.x,p.y)
			var kind := floori(uv[j].x*16.)
			if kind == 15 and p.z < -.15 and (p.y>1.34 or (absf(p.x)<.07 and p.y<1.21)):
				uv[j] = Vector2(11.5/16.,0.)
			if kind == 12 and p.z < -.128:
				uv[j].y = 1.
		arrays[Mesh.ARRAY_TEX_UV2] = bind
		arrays[Mesh.ARRAY_TEX_UV] = uv
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return copy

# Broad mouth shapes, not phoneme recognition. A punctuation hold is longer
# than a consonant; stretch the whole timing map to the actual line duration.
func cue_line(text:String):
	shapes.clear()
	shapes.append(Vector3.ZERO)
	var at := 0.
	for ch in text.to_lower():
		var shape = Vector3(.33,.15,.56)
		if ch in "aei67": shape = Vector3(.98,.06,1.18)
		elif ch in "ouw": shape = Vector3(.78,.95,1.13)
		elif ch in "bmp": shape = Vector3(0.,.02,.72)
		elif ch in "fvsz": shape = Vector3(.22,.01,.8)
		elif ch in "?!.,": shape = Vector3(0.,.1,2.38)
		elif ch in " -": shape = Vector3(.075,.06,.83)
		at += shape.z
		shapes.append(Vector3(shape.x,shape.y,at))
	shapes.append(Vector3(0.,0.,at+.52))

func _mouth(progress:float) -> Vector2:
	var last := Vector3.ZERO
	var at := shapes[-1].z*progress
	for frame in shapes:
		if frame.z>at:
			var blend := smoothstep(last.z,frame.z,at)
			return Vector2(last.x,last.y).lerp(Vector2(frame.x,frame.y),blend)
		last = frame
	return Vector2.ZERO

# Two-bone reach from the coast skeleton. The local pole points out and
# down so a cupped hand can present a prop without clipping the jacket.
func _reach(actor,side:float,target:Vector3) -> Vector3:
	var arm = Motion.R_ARM if side > 0. else Motion.L_ARM
	var skeleton:Skeleton3D = actor.rig
	var joint = actor.bone[arm]
	var hinge = actor.bone[arm+1]
	var origin := skeleton.get_bone_rest(joint).origin
	var upper := skeleton.get_bone_rest(hinge).origin
	var lower:Vector3 = Motion.RIGHT_PALM*Vector3(side,1.,1.)-origin-upper
	var delta := target-origin
	var axis := delta.normalized()
	var d := clampf(delta.length(),.025,upper.length()+lower.length()-.0001)
	var t := (upper.length_squared()-lower.length_squared()+d*d)/(2.*d)
	var pole := Vector3(.56*side,-1.,.24).slide(axis).normalized()
	var elbow := axis*t + pole*sqrt(maxf(0.,upper.length_squared()-t*t))
	var lift := Quaternion(upper.normalized(),elbow.normalized())
	var bend := Quaternion(lower.normalized(),lift.inverse()*(axis*d-elbow).normalized())
	skeleton.set_bone_pose_rotation(joint,lift)
	skeleton.set_bone_pose_rotation(hinge,bend)
	return actor.body.transform * (skeleton.get_bone_global_pose(hinge)*lower)

func act(dt:float,clock:float,age:float,mode:String,film:int,cue:int,speaker:int,mood:String,duration:float):
	var time := clampf(age/maxf(.12,duration),0.,1.)
	var open := _mouth(time) if mode=="speak" else Vector2.ZERO
	var beat := sin(PI*clampf(age/.74,0.,1.))
	var rise := smoothstep(.0,.36,age)*(1.-smoothstep(.72,1.,time))
	var ease := 1.-exp(-dt*11.) if dt>0. else 1.
	var overview := mode in ["browse","finish"]
	for i in 2:
		var actor = actors[i]
		var mat = masks[i]
		var sign_x := 1. if i==0 else -1.
		var lead := i==speaker and not overview
		var speak := lead and mode=="speak"
		var emotion := mood if lead else "calm"
		if mode=="finish": emotion = "smile"
		if mode=="retry": emotion = "think" if lead else "ask"
		var phase := clock*2.06+i*2.71
		var smile:float = {"smile":1.,"ask":.39,"surprise":.04,"think":-.26,"calm":.63}.get(emotion,.6)
		if not lead and mode=="speak": smile += (.27 if mood=="smile" else -.23)*rise
		var brow:float = {"smile":.21,"ask":.74,"surprise":1.24,"think":-.1}.get(emotion,0.)
		smiles[i] = lerpf(smiles[i],smile,ease)
		brows[i] = lerpf(brows[i],brow+.14*beat,ease)
		var blink := 1.-smoothstep(.018,.099,absf(fposmod(clock+i*2.01,4.12+i*.24)-2.91))
		if emotion=="smile" and mode=="finish": blink = maxf(blink,1.-smoothstep(.16,.37,absf(age-.72-i*.23)))
		if emotion=="surprise" and speak: open = open.lerp(Vector2(.91,.85),.7*beat)
		mouths[i] = mouths[i].lerp(open if speak else Vector2.ZERO,1.-exp(-dt*32.))
		var looking_down := mode!="browse" and ((cue in [4,5] and film==0) or (film==1 and cue>1) or film==2)
		var glance := sin(clock*3.7+i)*.02
		var down := -.18*beat if looking_down else (.114*beat if emotion=="think" else .02)
		gaze[i] = gaze[i].lerp(Vector2(sign_x*(.149+glance),down),ease)
		mat.set_shader_parameter("glance",gaze[i])
		mat.set_shader_parameter("lips",mouths[i])
		mat.set_shader_parameter("brow",brows[i])
		mat.set_shader_parameter("tilt",.88 if emotion=="think" else -.16)
		mat.set_shader_parameter("shut",blink)
		mat.set_shader_parameter("smile",smiles[i])
		actor.body.position = seats[i]
		actor.body.rotation.y = PI+sign_x*.60
		actor.bob = -.007+.005*sin(phase)
		var lean := -.026-.023*sin(phase*.76)
		if speak: lean -= .031*beat
		rig._torso(actor,lean)
		rig._solve_leg(actor,Motion.L_LEG,Vector3.ZERO,lean)
		rig._solve_leg(actor,Motion.R_LEG,Vector3.ZERO,lean)
		var nod := .086*sin(age*8.5)*beat if not lead else .048*sin(age*7.24)*rise
		var pitch := .032*sin(phase)+down*.54+nod-lean
		var turn := sign_x*((-.18 if overview else (-.098 if lead else .119))+.052*sin(phase*.78))
		var roll := sign_x*((.157 if emotion in ["ask","think"] else .033)+.023*sin(phase))
		if mode=="finish": roll += sign_x*.09*beat
		head_angles[i] = head_angles[i].lerp(Vector3(pitch,turn,roll),ease)
		var angles:Vector3 = head_angles[i]
		actor.rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],Quaternion.from_euler(angles))
		var strength := (.83+.13*sin(age*7.1))*rise+.18*beat if speak else .085*beat
		if mode=="wait" and lead: strength = .39+.056*sin(phase)
		if mode=="finish":
			strength = .38+.19*beat
			if mood=="surprise": strength = .92+.079*sin(phase*3.7)
		gestures[i] = lerpf(gestures[i],strength,ease)
		var lift:float = gestures[i]
		var cheer := mode=="finish" and mood=="surprise"
		var target := Vector3(-sign_x*.28,.603+.012*sin(phase),-.06).lerp(Vector3(-sign_x*.35,.989,-.27),lift)
		if (i==0 and film==0) or (i==1 and film>0):
			var raise_prop := .09 if looking_down or mode=="finish" else 0.
			if cheer: raise_prop += .048+.027*sin(phase*3.)
			target = Vector3(-sign_x*(.31+.064*lift),.808+raise_prop+.046*lift+.01*sin(phase),-.228)
		hands[i] = _reach(actor,-sign_x,target)
		var other := Vector3(.29*sign_x,.615+.01*sin(phase),-.045)
		var wave := Vector3(.452*sign_x,1.087+.041*sin(phase*3.),-.191)
		if cheer: wave += Vector3(.077*sin(phase*3.),.076,.038)
		if emotion in ["think","surprise"]: wave = Vector3(.174*sign_x,1.027,-.245)
		_reach(actor,sign_x,other.lerp(wave,lift if mode=="finish" or emotion in ["think","surprise"] else lift*.51))

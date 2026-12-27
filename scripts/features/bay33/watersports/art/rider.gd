extends RefCounted

# Use the same miniature Alex and Finn, including eyes, hair and joint lengths
# as the promenade. Solve feet and elbows in the moving deck's local frame.
const Motion=preload("res://scripts/features/coast_motion.gd")
var motion=Motion.new()
var actor
var body:Node3D
var previous=Vector3.ZERO

func make(parent,rival=false):
 var coat=ShaderMaterial.new()
 coat.shader=preload("res://assets/coast/actors.gdshader")
 coat.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 coat.set_shader_parameter("role",7)
 var who="finn" if rival else "alex"
 actor=motion._spawn(parent,load(Motion.ACTORS+"mini_"+who+".glb"),who,coat)
 body=actor.body

func _arm(side,swing,spread,elbow):
 var i=Motion.L_ARM if side<0 else Motion.R_ARM
 actor.rig.set_bone_pose_rotation(actor.bone[i],Quaternion(Vector3.BACK,spread*side)*Quaternion(Vector3.RIGHT,swing))
 actor.rig.set_bone_pose_rotation(actor.bone[i+1],Quaternion(Vector3.RIGHT,elbow))

func _stance(bob,tilt,step,turn,lift=0.,head=0.):
 actor.bob=bob
 motion._torso(actor,tilt)
 motion._solve_leg(actor,Motion.L_LEG,Vector3(step,lift,.0),tilt)
 motion._solve_leg(actor,Motion.R_LEG,Vector3(-step,lift,.0),tilt)
 actor.rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],Quaternion(Vector3.UP,turn)*Quaternion(Vector3.RIGHT,-tilt+head))

func wave(t):
 body.position=Vector3(.0,.012,.0)
 body.rotation=Vector3(0,PI-.19,.025*sin(t*2.))
 _stance(-.015+.012*sin(t*2.),0.,.032,.12*sin(t))
 _arm(1,.03,2.11+.34*sin(5.*t),.14)
 _arm(-1,.04,.18,.23)

func water(r):
 var t=r.time
 var sway=.03*sin(t*5.2)
 var lean=r.lean
 body.position=Vector3(0,.152,.233)
 body.rotation=Vector3(0,0,-.13*lean)
 match r.sport:
  0:
   body.rotation.y=-.55
   if r.riding:
    _stance(-.108+sway,-.13,.189,.54)
    for side in [-1,1]:_arm(side,.31*side,1.23+side*(.23*lean+sway),.14)
   else:
    _stance(-.221+sway,-.33,.078,.55)
    for side in [-1,1]:_arm(side,.05,.32,.48+.33*sin(3.8*t+side*1.54))
  1:
   body.position+=Vector3(-.248,.0,.058)
   body.rotation.y=-.27
   _stance(-.079+sway,-.084,.14,.26)
   _arm(-1,1.64,.25,.28)
   _arm(1,.68,.05,.57)
  2:
   body.position=Vector3(0,.124,.189)
   _stance(-.081+.017*sin(9.*t),-.245,.0,.0,.182)
   for side in [-1,1]:_arm(side,1.21,.07,.499)
  3:
   body.position=Vector3(0,.04,0)
   _stance(-.032,.19,.094,.12*sin(t),.063)
   for side in [-1,1]:_arm(side,2.61,.0,.48)

func play(r,other):
 var p=r.rival if other else r.pos
 var running=clampf((p-previous).length()*18.,0.,1.)
 previous=p
 var swing=r.rival_swing if other else r.swing
 var ready=not other and r.serving
 var hop=smoothstep(.0,.58,p.y)
 var step=running*(1.-hop)*sin(15.*r.time)
 var angle=clampf((r.ball.x-p.x)*.16,-.49,.49)
 body.position=p
 body.rotation=Vector3(0,PI+angle if other else -angle,.0 if other else -.12*r.lean)
 _stance(-.061*absf(step)-.029,-.082,.221*step,0.,.069*hop,.17*clampf(r.ball.y-1.,0.,1.))
 _arm(-1,1.79 if ready else .42+step*.42+hop*.91,.11+hop*.43,1.03 if ready else .59)
 _arm(1,.39-step*.42+hop*1.82+swing*(2.39-hop*1.64),.24+.18*hop,.63-.44*swing)

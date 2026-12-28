extends RefCounted

const Motion = preload("res://scripts/features/coast_motion.gd")
const PEOPLE = [
 ["mia","neighbor_4","neighbor_11","neighbor_7"],
 ["neighbor_5","neighbor_10","neighbor_8","neighbor_12"],
 ["neighbor_19","neighbor_2","neighbor_3","neighbor_15"]
]
var motion = Motion.new()
var actors = {}
var counterfoil
var number
var slip
var grip := Vector3.ZERO

func build(m,quality,night):
 motion.quality = quality
 m.pad(0.,0.,0.,.399,.239,.016,.007,m.CREAM)
 m.b(-.14,0.,.012,.078,.226,.008,m.AQUA)
 for i in 6:
  m.b(-.051+.031*i,-.07,.013,.013,.037,.012,m.INK)
 counterfoil = m.bake(m,"ClaimCheck")
 number = m.caption(counterfoil,Vector3(.051,.032,.015),"000000",.246,m.INK)
 m.pad(0.,0.,0.,.356,.446,.014,.006,m.CREAM)
 m.b(0.,.164,.011,.307,.069,.008,m.AQUA)
 for i in 5:
  m.b(0.,.068-.04*i,.01,.265,.011,.011,m.INK)
 m.tube(.067,-.127,.014,.063,.009,"e46144",0,90.)
 slip = m.bake(m,"Report")
 for model in [PEOPLE[0][0],PEOPLE[0][3]]:
  _spawn(m,model,night)

func _spawn(m,model,night):
 if actors.has(model): return actors[model]
 var skin = ShaderMaterial.new()
 skin.shader = preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 skin.set_shader_parameter("hour",1 if night else 2)
 skin.set_shader_parameter("variant",actors.size()*.733)
 var actor = motion._spawn(m,load(Motion.ACTORS+"mini_"+model+".glb"),model,skin)
 actor.phase = actors.size()*.283
 m.contact(actor.body,0.,.009,0.,1.08,.65)
 actors[model] = actor
 return actor

func _arm(a,side,swing,bend,spread):
 var i = Motion.R_ARM if side>0 else Motion.L_ARM
 var r = a.rig
 r.set_bone_pose_rotation(a.bone[i],Quaternion(Vector3.RIGHT,swing)*Quaternion(Vector3.BACK,side*spread))
 r.set_bone_pose_rotation(a.bone[i+1],Quaternion(Vector3.RIGHT,bend))
 var forearm = a.bone[i+1]
 var relative = r.get_bone_global_pose(forearm)*r.get_bone_global_rest(forearm).affine_inverse()
 return r.to_global(relative*(Motion.RIGHT_PALM*Vector3(side,1.,1.)))

func pose(m,v,time,night,age,reduced):
 motion.clock = time
 for actor in actors.values():
  actor.body.visible = false
 var a = _spawn(m,PEOPLE[v.index][v.case_index],night)
 var showing = v.asked and not v.done
 var collecting = v.delivered!=""
 var refusing = v.event in ["wrong_tag","wrong_flight","other_owner"]
 var pulse = (1.-smoothstep(.45,1.56,age)) if not reduced else 0.
 var speaking = v.get("speaking",false) or (v.event in ["ask","intro","detail"] and age<1.8)
 var talk = (.5+.5*sin(5.4*time)) if speaking and not reduced else 0.
 var nod = .136*sin(8.*age)*pulse if v.event in ["verified","given","delayed"] else 0.
 var look = .272 if v.held!="" else -.084
 var shake = .367*sin(11.*age)*pulse if refusing else 0.
 var take = smoothstep(.03,.54,age) if collecting and not reduced else float(collecting)
 a.body.visible = true
 a.body.transform = Transform3D(Basis(Vector3.UP,PI+.186-.575*take).scaled(Vector3.ONE*1.193),Vector3(-1.116,.019,3.595))
 motion._pose(a,0.,true,true,look+shake+.049*sin(time*1.64),.168+nod+.054*talk)
 var present = 1. if showing or v.delayed else 0.
 var palm = _arm(a,1.,.173+.7*present+.135*talk,.436+.875*present+.173*talk,.25+.1*present)
 var concealed = v.get("quiz",false) or (not v.get("captions",true) and not v.verified)
 number.text = "------" if concealed else v.request.tag
 counterfoil.visible = showing
 counterfoil.position = palm+Vector3(.012,.094,.106)
 counterfoil.rotation = Vector3(-.48,-.084,-.108)
 slip.visible = v.delayed
 slip.position = palm+Vector3(.003,.171,.085)
 slip.rotation = Vector3(-.35,.096,-.17)
 var wave = .716*pulse if refusing else 0.
 grip = _arm(a,-1.,lerpf(.45+.374*talk+wave,1.048,take),lerpf(.51+.62*talk+wave,.789,take),.282-.185*take)
 if v.waiting!="":
  var other = _spawn(m,PEOPLE[v.index][3],night)
  var claim = (1.-smoothstep(.71,1.9,age)) if v.event=="other_owner" and not reduced else 0.
  other.body.visible = true
  other.body.transform = Transform3D(Basis(Vector3.UP,PI+.485).scaled(Vector3.ONE*1.087),Vector3(-2.228+.178*claim,.019,3.352))
  motion._pose(other,0.,true,true,.217+.096*sin(time*1.21),.133+.136*claim*sin(time*6.))
  _arm(other,-1.,.47+.89*claim,.73+.716*claim,.14+.284*claim)
  _arm(other,1.,.26,.69,.184)

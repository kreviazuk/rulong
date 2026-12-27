extends RefCounted
const Motion=preload("res://scripts/features/coast_motion.gd")
const MODELS=["mia","neighbor_4","neighbor_7","neighbor_11","neighbor_2","neighbor_5"]
var motion=Motion.new()
var crowd=[]
var host
var lanes=[0,0]

func _spawn(room,name:String,index:int):
 var skin=ShaderMaterial.new()
 skin.shader=preload("res://assets/coast/actors.gdshader")
 skin.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 skin.set_shader_parameter("hour",2)
 skin.set_shader_parameter("role",7)
 skin.set_shader_parameter("variant",.58*index)
 var actor=motion._spawn(room,load(Motion.ACTORS+"mini_"+name+".glb"),name,skin)
 actor.phase=index*.173
 actor.body.visible=false
 return actor

func start(room):
 host=_spawn(room,"alex",0)
 host.body.position=Vector3(0,.207,.043)
 host.body.rotation.y=PI
 for i in MODELS.size():
  var actor=_spawn(room,MODELS[i],i+1)
  var tray=MeshInstance3D.new()
  tray.name="Order"+str(i+1)
  room.add_child(tray)
  tray.visible=false
  crowd.append({"actor":actor,"tray":tray,"depart":-1.,"side":0.,"slot":-1,"arrived":0.})

func served(room,slot,order):
 var guest=crowd[order.id-1]
 guest.depart=0.
 guest.side=1.-slot*2.
 guest.tray.mesh=room.meal(order.dish,order.qty,order.onion,order.cheese,"served",order.bag)
 guest.tray.visible=true

func _arm(actor,side,angle,bend,spread):
 var arm=Motion.R_ARM if side>0 else Motion.L_ARM
 var rig=actor.rig
 rig.set_bone_pose_rotation(actor.bone[arm],Quaternion(Vector3.RIGHT,angle)*Quaternion(Vector3.BACK,side*spread))
 rig.set_bone_pose_rotation(actor.bone[arm+1],Quaternion(Vector3.RIGHT,bend))
 var elbow=actor.bone[arm+1]
 var to_hand=rig.get_bone_global_pose(elbow)*rig.get_bone_global_rest(elbow).affine_inverse()
 return rig.to_global(to_hand*(Motion.RIGHT_PALM*Vector3(side,1,1)))

func _walk(guest,target,dt,force=false):
 var actor=guest.actor
 var node=actor.body
 if not node.visible or force:
  node.position=target
  node.rotation.y=0.
 var start=node.position
 node.position=start.move_toward(target,1.67*dt)
 node.visible=true
 var v=node.position-start
 var stride=v.length()
 var pace=clampf(stride/maxf(.001,dt),0.,1.)
 actor.phase=fposmod(actor.phase+stride/actor.stride,1.)
 var yaw=atan2(-v.x,-v.z) if stride>.001 else 0.
 node.rotation.y=lerp_angle(node.rotation.y,yaw,minf(dt*9.,1.))
 motion._pose(actor,pace,true,true,.072*sin(motion.clock*2.3+actor.phase),.114)

func _leave(guest,dt):
 var t=guest.depart
 var side=guest.side
 var body=guest.actor.body
 var counter=Vector3(side*.536,1.074,.735)
 _walk(guest,Vector3(side*(.598+maxf(0.,t-.79)*1.57),0.,1.765+maxf(0.,t-.79)*.698),dt)
 if guest.tray.visible:
  # Raising both palms gives a stable cradle while the legs keep walking.
  var reach=smoothstep(.0,.476,t)
  var bend=.68+.12*reach
  var left=_arm(guest.actor,-1.,1.00,bend,-.179)
  var right=_arm(guest.actor,1.,1.00,bend,-.179)
  var grip=(left+right)*.5+Vector3.UP*.036+body.basis*Vector3(0.,0.,-.098)
  var f=smoothstep(.0,.61,t)
  guest.tray.position=counter.lerp(grip,f)+Vector3.UP*.158*sin(PI*f)
  guest.tray.scale=Vector3.ONE*(1.-.152*f)
  guest.tray.rotation.y=body.rotation.y
 guest.depart+=dt
 if guest.depart>=2.46:
  body.visible=false
  guest.tray.visible=false
  guest.depart=-1.

func update(shop,interior,chef,dt,clock):
 motion.clock=clock
 host.body.visible=chef
 if chef:
  motion._pose(host,0.,true,true,-.144,.098)
  _arm(host,1.,.62,1.926+.284*sin(clock*5.),.661)
 for slot in 2:
  var order=shop.orders[slot]
  var id=order.get("id",0)
  if id==lanes[slot]:continue
  if lanes[slot]>0:
   var old=crowd[lanes[slot]-1]
   if old.depart<0.:old.depart=0.
  lanes[slot]=id
  if id>0:
   var guest=crowd[id-1]
   guest.side=1.-slot*2.
   guest.arrived=0.
 for i in crowd.size():
  var guest=crowd[i]
  var actor=guest.actor
  var slot=lanes.find(i+1)
  var waiting=shop.queue.find(i+1)
  if not interior:
   actor.body.visible=false
   guest.tray.visible=false
   guest.depart=-1.
  elif guest.depart>=0.:
   _leave(guest,dt)
  elif slot>=0:
   var side=guest.side
   var order=shop.orders[slot]
   if not actor.body.visible:actor.body.position=Vector3(side*.695,0.,2.67)
   actor.body.visible=true
   _walk(guest,Vector3(side*.598,0.,1.765),dt)
   guest.arrived+=dt
   var t=guest.arrived
   if order.changed:t=order.wait-order.change_at+.554
   var point=smoothstep(.54,.91,t)*(1.-smoothstep(1.71,2.18,t))
   if point>.001:
    _arm(actor,side,1.442*point,.47*point,.62*point)
    actor.rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],Quaternion(Vector3.UP,-side*.45*point))
  elif waiting>=0 and waiting<3:
   var back=[Vector3(.037,0,3.11),Vector3(-1.223,0,3.57),Vector3(.987,0,4.13)]
   _walk(guest,back[waiting],dt)
  else:
   actor.body.visible=false
   guest.tray.visible=false

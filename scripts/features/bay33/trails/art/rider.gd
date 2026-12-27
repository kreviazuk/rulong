extends RefCounted

# The same pony, wardrobe and protagonist skeleton as Pony Club. All rider,
# bike and ankle targets below are in coast coordinates (nose toward -Z).
const Brush=preload("brush.gd")
const Ranch=preload("res://scripts/features/lights/ranch.gd")
const Pony=preload("res://scripts/features/lights/models/ranch.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const Motion=Family.Motion
const WHEEL=.317
const AXLES=[.47,-.62]
const CRANK=Vector3(0,.307,-.164)
const SADDLE_SCALE=.974
const PEDAL=.068
const GRIP=Vector3(.268,1.01,-.377)
const LEATHER="52362d"
const RUBBER="23313d"
const ALLOY="bbc9c9"
const PAINT="209c99"
const ACCENT="ff7838"

var rig:Node3D
var horse:Node3D
var bike:Node3D
var mount_body:Node3D
var frame:Node3D
var rider
var motion=Motion.new()
var legs=[]
var reins=[]
var hoops=[]
var cranks=[]
var pedals=[]
var shades=[]
var tire_roll:=0.
var crank_turn:=0.
var hoof_phase:=0.
var time:=0.

func build(root,g,coat):
 rig=Node3D.new()
 rig.name="Rider"
 root.add_child(rig)
 var brush=Brush.new()
 _build_horse(brush,clampi(coat,0,2))
 _build_bike(brush)
 _build_shadows()
 var hero=Family.new()._new_actor(rig,{"key":"trails","id":0,"age":g.sim.Daily.age(g.s)},Family.Wardrobe.read(g.s))
 hero.skin.set_shader_parameter("hour",12)
 rider=hero.actor
 brush.camera.free()
 brush.free()

func _build_horse(p,coat):
 horse=Node3D.new()
 rig.add_child(horse)
 Pony.pony(p,Ranch.COATS[coat],Ranch.MANES[coat])
 mount_body=p.put(horse)
 mount_body.rotation.y=PI*.5
 # A hinged knee and independent hoof replace the rigid leg swing.
 for i in 4:
  if i==0:
   p.oval(0,-.03,0,.108,.126,.12,Ranch.COATS[coat])
   p.tube(0,-.225,0,.075,.39,Ranch.COATS[coat])
   p.oval(0,-.393,0,.08,.087,.084,Ranch.COATS[coat])
  var thigh=p.put(horse,Vector3.ZERO,null if i==0 else legs[0][0].mesh)
  if i==0:
   p.tube(0,-.154,0,.054,.29,Ranch.COATS[coat])
   p.tube(0,-.334,0,.066,.16,"fff4dc")
   p.oval(0,-.401,.022,.061,.045,.061,"fff4dc")
  var shin=p.put(horse,Vector3.ZERO,null if i==0 else legs[0][1].mesh)
  if i==0:
   p.tube(0,.108,0,.075,.047,"6b554b")
   p.tube(0,.058,-.009,.085,.092,"4a3a35")
   p.tube(0,.014,-.009,.087,.023,"d9c598")
  var hoof=p.put(horse,Vector3.ZERO,null if i==0 else legs[0][2].mesh)
  legs.append([thigh,shin,hoof])
 for side in [-1.,1.]:
  # The last span from the existing bridle to the hand follows the torso.
  p.tube(0,0,0,.012,1.,LEATHER)
  reins.append(p.put(horse))
  p.b(side*.279,1.095,.005,.024,.267,.023,LEATHER)
  p.b(side*.279,.963,.005,.116,.022,.074,"f8c15a")
  p.put(horse)

func _build_bike(p):
 bike=Node3D.new()
 rig.add_child(bike)
 frame=Node3D.new()
 bike.add_child(frame)
 for i in 2:
  if i==0:_wheel(p)
  hoops.append(p.put(frame,Vector3(0,WHEEL,AXLES[i]),null if i==0 else hoops[0].mesh))
 var seat=Vector3(0,.64,.055)
 var neck=Vector3(0,.8,-.447)
 var stem=Vector3(0,.705,-.483)
 p.rod(CRANK,seat,.031,PAINT)
 p.rod(seat,neck,.03,PAINT)
 p.rod(CRANK,stem,.047,PAINT)
 p.rod(CRANK.lerp(stem,.62),stem,.048,ACCENT)
 p.rod(CRANK.lerp(stem,.4),CRANK.lerp(stem,.5),.048,"fef0be")
 p.rod(seat,seat+Vector3.UP*.042,.022,ALLOY)
 p.oval(0,.66,.024,.109,.036,.157,RUBBER)
 p.rod(stem,GRIP*Vector3(0,1,1),.036,RUBBER)
 p.rod(neck,stem,.043,PAINT)
 p.rod(GRIP*Vector3(-1,1,1),GRIP,.018,ALLOY)
 p.oval(0,.963,-.441,.047,.044,.032,"fff6b6")
 for side in [-1.,1.]:
  var offset=Vector3.RIGHT*side*.065
  var back=hoops[0].position+offset
  var front=hoops[1].position+offset
  p.rod(back,seat,.02,PAINT)
  p.rod(back,CRANK,.02,PAINT)
  p.rod(front,stem+offset,.016,ALLOY)
  p.rod(front,front.lerp(stem+offset,.65),.03,ACCENT)
  p.rod(stem,stem+offset,.027,RUBBER)
  var handle=GRIP*Vector3(side,1,1)
  p.rod(Vector3(.20*side,GRIP.y,GRIP.z),Vector3(.346*side,GRIP.y,GRIP.z),.025,RUBBER)
  p.rod(handle,handle+Vector3(.06*side,-.035,-.035),.009,ALLOY)
 # Chain, chainring, seat stays and a reflector for the following camera.
 p.rod(Vector3(-.083,.307,-.164),Vector3(.083,.307,-.164),.072,RUBBER)
 p.rod(Vector3(.085,.307,-.164),Vector3(.096,.307,-.164),.062,ALLOY)
 for v in [-1.,1.]:
  p.rod(CRANK+Vector3(.079,v*.063,0),hoops[0].position+Vector3(.079,v*.04,0),.009,RUBBER)
 p.b(0,.565,.2,.085,.049,.037,"ee413a")
 p.rod(Vector3(0,.565,.2),seat,.019,RUBBER)
 p.put(frame)
 for i in 2:
  p.b(0,0,0,.024,PEDAL,.024,"95b6c3")
  cranks.append(p.put(frame))
  p.b(0,0,0,.122,.033,.083,RUBBER)
  p.b(0,0,.044,.084,.017,.006,ACCENT)
  pedals.append(p.put(frame))

func _wheel(p):
 # Shared knobbly tyres, exposed spokes, bright rim and wheel reflectors.
 for i in 32:
  var a=TAU*i/32.
  var angle=rad_to_deg(a)
  var unit=Vector3.UP.rotated(Vector3.RIGHT,a)
  var rim=unit*(WHEEL-.035)
  p.b(0,rim.y,rim.z,.067,.065,.063,RUBBER,0,0,angle)
  p.b(0,rim.y*.86,rim.z*.86,.032,.019,.049,ALLOY,0,0,angle)
  p.b(0,unit.y*.312,unit.z*.312,.074,.01,.036,"374353",0,0,angle)
  if i%2==0:
   p.rod(Vector3.RIGHT*(.021 if i%4==0 else -.021),unit*.24,.004,ALLOY)
  if i%16==0:p.b(0,rim.y*.65,rim.z*.65,.021,.073,.026,ACCENT,0,0,angle)
 p.rod(Vector3.LEFT*.058,Vector3.RIGHT*.058,.042,RUBBER)

func _build_shadows():
 var ramp=Gradient.new()
 ramp.colors=PackedColorArray([Color(.13,.045,.029,.56),Color(.13,.045,.029,0.)])
 var tex=GradientTexture2D.new()
 tex.gradient=ramp
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
 var mat=StandardMaterial3D.new()
 mat.albedo_texture=tex
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 plane.material=mat
 for i in 5:
  var shade=MeshInstance3D.new()
  shade.mesh=plane
  shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  rig.add_child(shade)
  shades.append(shade)

func _span(node:Node3D,a:Vector3,b:Vector3,length:float=1.):
 var d:=b-a
 node.position=a
 node.basis=Basis(Quaternion(Vector3.DOWN,d.normalized())).scaled_local(Vector3(1,d.length()/length,1))

func _horse_pose(state,dt):
 var speed=absf(state.speed)
 var amount=smoothstep(0.,1.3,speed)
 var length=clampf(1.05+.285*speed,1.1,3.52)
 hoof_phase=fposmod(hoof_phase+dt*state.speed/length,1.)
 var airborne=smoothstep(0.,.53,state.jump)
 var gallop=state.gait=="gallop"
 var wave=sin(hoof_phase*TAU*(1. if gallop else 2.))
 var bounce=(.018+.031*wave)*amount+.009*sin(time*2.8)-state.land*.072
 var pitch=.028*wave*amount
 mount_body.position.y=.0+bounce
 mount_body.rotation.x=pitch
 horse.position.y=state.jump
 horse.rotation.z=-state.lean*.105
 var offsets=[.0,.5,.5,.0] if state.gait=="trot" else ([.0,.49,.13,.62] if gallop else [.0,.25,.5,.75])
 for i in 4:
  var front=i%2==1
  var step=fposmod(hoof_phase+offsets[i],1.)
  var contact=clampf(.66-.047*speed,.265,.63)
  var stride=length*contact*amount
  var reach=(step/contact-.5)*stride
  var high=0.
  if step>contact:
   var swing=(step-contact)/(1.-contact)
   reach=stride*(.5-smoothstep(0.,1.,swing))
   high=(.128+.011*speed)*amount*pow(sin(swing*PI),2)
  var anchor=Vector3(.154 if i<2 else -.154,.931+bounce,(-1. if front else 1.)*.43)
  var hoof=Vector3(anchor.x,high,anchor.z+reach)
  hoof=hoof.lerp(Vector3(anchor.x,.52 if front else .27,anchor.z+(.12 if front else .25)),airborne)
  # Counter roll at ground contact; bend front knees and rear hocks in opposite directions.
  hoof.y-=sin(horse.rotation.z)*hoof.x
  var end=hoof+Vector3.UP*.103
  var delta=end-anchor
  var bend=sqrt(maxf(.0,.424*.424-.25*delta.length_squared()))
  var knee=anchor.lerp(end,.5)+delta.normalized().cross(Vector3.RIGHT)*bend*(-1. if front else 1.)
  _span(legs[i][0],anchor,knee,.4)
  _span(legs[i][1],knee,end,.401)
  legs[i][2].position=hoof
  shades[i+1].position=Vector3(hoof.x,.022,hoof.z)
  shades[i+1].scale=Vector3(.358,1,.428)*maxf(.01,1.-(high+state.jump)*2.)
 var lean=-.1-.085*amount-.23*airborne-.14*state.land
 rider.body.transform=horse.transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*SADDLE_SCALE),Vector3(0,.931+bounce*.43+.01*airborne,.023))
 _pose(lean,0.,Vector3(.268,.75,-.285),state.lean,true)
 for i in 2:
  var side=1. if i else -1.
  var link=rider.bone[(Motion.L_ARM if i==0 else Motion.R_ARM)+1]
  var transform_to_hand=rider.rig.get_bone_global_pose(link)*rider.rig.get_bone_global_rest(link).affine_inverse()
  var palm=horse.to_local(rider.rig.to_global(transform_to_hand*(Motion.RIGHT_PALM*Vector3(side,1,1))))
  var bit=Vector3(side*.164,1.428+bounce,-.407)
  _span(reins[i],palm,bit)
  reins[i].position=palm.lerp(bit,.5)
 shades[0].scale=Vector3(1.42,1,2.73)*maxf(.32,1.-state.jump*.58)

func _bike_pose(state,dt,log_s):
 var travel=state.speed*dt
 tire_roll=fposmod(tire_roll-travel/WHEEL,TAU)
 if state.gait=="pedal":crank_turn=fposmod(crank_turn-travel/(WHEEL*3.),TAU)
 var heights=[]
 for i in 2:
  var side=-1. if i==0 else 1.
  var angle=crank_turn+i*PI
  var offset=Vector3.UP.rotated(Vector3.RIGHT,angle)*PEDAL
  cranks[i].rotation.x=angle
  cranks[i].position=CRANK+offset*.5+Vector3.RIGHT*(.101*side)
  pedals[i].position=CRANK+offset+Vector3.RIGHT*(.14*side)
  hoops[i].rotation.x=tire_roll
  var height=.491*maxf(0.,1.-absf(state.s-log_s-AXLES[i])/1.32)
  heights.append(height)
  shades[i+1].position=Vector3(0,.021+height,AXLES[i])
  shades[i+1].scale=Vector3(.26,1,.64)
 var pitch=atan2(heights[1]-heights[0],AXLES[0]-AXLES[1])
 bike.position.y=lerpf(heights[0],heights[1],AXLES[0]/(AXLES[0]-AXLES[1]))
 bike.rotation=Vector3(pitch,0,-state.lean*.39)
 var bob=.21-.03*state.land+.013*sin(2.*crank_turn)
 var lean=-.237-.088*absf(state.lean)+(.09 if state.gait=="brake" else 0.)
 rider.body.transform=bike.transform
 _pose(lean,bob,GRIP,state.lean,false)
 shades[0].scale=Vector3(.93,1,2.16)

func _pose(lean,bob,grip,turn,pony):
 rider.bob=bob
 motion._torso(rider,lean)
 var hip=rider.rig.get_bone_rest(rider.bone[Motion.R_LEG]).origin
 var shoulder=hip+(rider.shoulder-hip).rotated(Vector3.RIGHT,lean)+Vector3.UP*bob
 var reach=Vector2(shoulder.z-grip.z,shoulder.y-grip.y)
 var upper=-rider.rig.get_bone_rest(rider.bone[Motion.R_ARM+1]).origin.y
 var forearm=-rider.reach.y-upper
 var lower=Vector2(forearm,rider.reach.z).length()
 var angle=acos(clampf((reach.length_squared()-upper*upper-lower*lower)/(2.*upper*lower),-1.,1.))
 var swing=atan2(reach.x,reach.y)-atan2(lower*sin(angle),upper+lower*cos(angle))
 for i in 2:
  var leg=Motion.L_LEG if i==0 else Motion.R_LEG
  var arm=Motion.L_ARM if i==0 else Motion.R_ARM
  var origin=rider.rig.get_bone_rest(rider.bone[leg]).origin
  origin.x=(-1. if i==0 else 1.)*(.279/SADDLE_SCALE if pony else .14)
  rider.rig.set_bone_pose_position(rider.bone[leg],origin)
  var pedal=pedals[i].position
  var target=Vector3(pedal.z+.092,pedal.y+.017,0.)
  if pony:
   var foot=rider.body.to_local(horse.to_global(Vector3(0,.977,.005)))
   target=Vector3(foot.z+.092,foot.y,0.)
  motion._solve_leg(rider,leg,target,lean)
  rider.rig.set_bone_pose_rotation(rider.bone[arm],Quaternion(Vector3.RIGHT,swing-lean))
  rider.rig.set_bone_pose_rotation(rider.bone[arm+1],Quaternion(Vector3.RIGHT,angle+atan2(rider.reach.z,forearm)))
 var look=Quaternion(Vector3.UP,-.24*turn+.047*sin(time*1.7))
 rider.rig.set_bone_pose_rotation(rider.bone[Motion.HEAD],look*Quaternion(Vector3.RIGHT,-lean*.78+.021*sin(time*2.)))

func update(state,dt,sample,log_s):
 time+=dt
 rig.transform=Transform3D(Basis(sample.right,sample.right.cross(sample.forward),-sample.forward),sample.pos+sample.right*state.x)
 rig.rotate_object_local(Vector3.UP,-state.steer*.156)
 horse.visible=state.vehicle=="horse"
 bike.visible=not horse.visible
 shades[3].visible=horse.visible
 shades[4].visible=horse.visible
 shades[0].position=Vector3.UP*.019
 if horse.visible:_horse_pose(state,dt)
 else:_bike_pose(state,dt,log_s)

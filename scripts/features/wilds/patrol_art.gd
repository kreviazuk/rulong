extends RefCounted

# Reuse the offshore boathouse's hulls and crew in the street viewport.
# Rigid pieces are baked once. The only animated objects are the two
# hulls, crew, wake and the one continuous tow line.
const Forms=preload("res://scripts/features/bay34/rescue/art/forms.gd")
const Boats=preload("res://scripts/features/bay34/rescue/art/boats.gd")
var root
var craft
var pilot
var guest
var arm
var buoy
var line
var spray
var lamps=[]

func _at(parent,b,name_,p):
 var part=b.finish(parent,name_,false)
 part.position=p
 return part

func build(stage,site):
 root=Node3D.new()
 root.name="WhiteBeachPatrol"
 stage.add_child(root)
 var b=Forms.new()
 var yard=Boats.new()
 yard.launch(b)
 craft=_at(root,b,"Launch",Vector3.ZERO)
 craft.scale=Vector3.ONE*.86
 yard.body(b,false)
 pilot=_at(craft,b,"Pilot",Vector3(-.18,.85,.38))
 yard.head(b,false)
 _at(pilot,b,"RadioHeadset",Vector3(0,.421,-.045))
 yard.wheel(b)
 _at(craft,b,"Wheel",Vector3(-.18,1.127,-.16))
 yard.searchlight(b)
 _at(craft,b,"Searchlight",Vector3(.514,1.615,-.734))
 for side in [-1,1]:
  for i in 8:
   b.oval(side*(.6+i*.16),.08,.48*i,.23,.072,.37,"c5f5f1",Vector3(0,side*.36,0))
 spray=_at(craft,b,"Foam",Vector3(0,0,1.38))
 yard.skiff(b,"red",2)
 guest=_at(root,b,"TwoLights",Vector3.ZERO)
 guest.scale=Vector3.ONE*.76
 yard.body(b,true)
 var caller=_at(guest,b,"Caller",Vector3(0,.641,.381))
 yard.head(b,true)
 _at(caller,b,"Cap",Vector3(0,.416,-.017))
 yard.wave_arm(b)
 arm=_at(caller,b,"Wave",Vector3(.197,.335,0))
 for side in [-1,1]:
  b.oval(0,0,0,.22,.22,.22,"ffde6911")
  lamps.append(_at(guest,b,"Flare",Vector3(.335*side,2.594,1.208)))
 b.rod(Vector3.ZERO,Vector3.FORWARD,.045,"f7bd49")
 line=_at(root,b,"TowLine",Vector3.ZERO)
 # Floating cradle with two pontoons, a drop cage, camera and twin fans.
 for side in [-1,1]:
  b.oval(.85*side,0,0,.29,.29,1.44,"0c5865")
  b.box(0,.28,.67*side,2.05,.16,.22,"d0ece0")
  b.ring(Vector3(.48*side,.65,.39),Vector3.BACK,.27,.065,"213641")
  b.rod(Vector3(.48*side,.46,.39),Vector3(.48*side,.84,.39),.065,"f79223")
  b.rod(Vector3(.48*side-.19,.65,.39),Vector3(.48*side+.19,.65,.39),.063,"f79223")
 b.box(0,.68,-.19,1.22,.5,.88,"ffc124")
 b.oval(0,.66,.32,.24,.24,.17,"173542")
 b.oval(0,.66,.46,.13,.13,.06,"86dadb")
 b.rod(Vector3(.81,.05,-1),Vector3(.81,1.9,-1),.04,"153c54")
 b.box(1.15,1.68,-1,.67,.38,.04,"f49927")
 buoy=_at(root,b,"ROVFloat",Vector3(site.FLOAT.x,stage.swim.SEA,site.FLOAT.y))
 # Radio station on the sand. The open side faces the beach path.
 for x in [-.72,.72]:b.post(x,.77,0,.065,1.64,"814531")
 b.box(0,1.42,0,1.78,.68,.15,"16576a")
 b.box(0,1.88,0,2.04,.15,.85,"f17547",Vector3(.12,0,0))
 for i in 5:
  b.box(-.18+.14*i,1.45,.1,.065,.13+.22*sin(PI*i/4.),.08,"ffe5a5")
 b.ring(Vector3(-.62,.95,.18),Vector3.BACK,.32,.095,"ed5928","fff8db")
 b.box(.32,.67,.09,.6,.37,.41,"264450")
 b.box(.32,.71,.305,.47,.135,.025,"74d7ba")
 b.rod(Vector3(.54,.81,.1),Vector3(.54,1.36,.18),.023,"142c3d")
 _at(root,b,"RadioPost",Vector3(site.POST.x+1.14,.15,site.POST.y-.42))

func update(stage,site,point):
 if not is_instance_valid(root):return
 root.visible=point.distance_squared_to(site.PORT)<78.*78.
 if not root.visible:return
 var t=stage.seconds
 var h=stage.swim.SEA
 var motion=.035 if site.quiet else .075
 craft.position=Vector3(site.launch.x,h+motion*sin(t*2.7),site.launch.y)
 craft.rotation=Vector3(site.speed*.009+motion*.32*sin(2.*t),site.yaw,.04*sin(t*1.5))
 pilot.visible=site.aboard
 spray.visible=site.speed>.7 and site.aboard
 spray.scale=Vector3(1.,1.,clampf(site.speed/4.,.15,1.5))
 spray.position.y=sin(t*9.)*.04
 buoy.position.y=h+motion*cos(t*2.)
 buoy.rotation.z=motion*sin(t*1.72)
 guest.position=Vector3(site.target.x,h+motion*sin(t*2.1),site.target.y)
 guest.rotation=Vector3(motion*.6*cos(t*2.5),site.target_yaw,motion*sin(t*1.6))
 arm.rotation.z=.2 if site.towing or site.safe else .58+.46*sin(t*4.)
 for lamp in lamps:lamp.visible=not site.safe and (site.quiet or fmod(t,1.6)<1.22)
 line.visible=site.towing
 if line.visible:
  line.position=craft.transform*Vector3(0,.55,1.82)
  var end=guest.transform*Vector3(0,.69,-1.87)
  if Vector2(line.position.x-end.x,line.position.z-end.z).length()>.01:
   line.look_at(end,Vector3.UP)
   line.scale=Vector3(1,1,line.position.distance_to(end))

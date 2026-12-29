extends RefCounted

const Art=preload("res://scripts/features/bay33/kitchen/art/appliances.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const Motion=Family.Motion
const PAN=Vector3(Art.HOB,.148,0.)
const PLATE=Vector3(-.34,.008,0.)
const COUNTS={"steak":4,"breakfast":3,"3":4,"party":6,"31":5,"bake":3}
var viewport:SubViewport
var room
var lens
var sun
var fill
var backdrop
var counter
var board
var stove
var heating
var pan
var grip
var blade
var fingers
var serving
var thermal
var main
var pieces=[]
var trimmings=[]
var porcelain
var vapor=[]
var dining
var family
var table_people=[]
var roster=[]
var table_radius=0.
var state_key=[]
var dish=""
var phase=""
var quality=1
var direction=0.
var focus=Vector3.ZERO
var elevation=0.
var range_m=0.
var cache={}

func start(g,level:int):
 clear()
 viewport=SubViewport.new()
 viewport.name="KitchenView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 room=Art.new()
 viewport.add_child(room)
 room.init()
 lens=room.camera
 lens.current=true
 lens.set_perspective(35.,.035,14.)
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("ffedc3")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 lens.environment=env
 sun=DirectionalLight3D.new()
 sun.shadow_opacity=.53
 sun.shadow_bias=.041
 sun.shadow_normal_bias=1.05
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=5.9
 room.add_child(sun)
 fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-26.,99.,0.)
 room.add_child(fill)
 counter=room.group(room,"KitchenIsland")
 room.wood_top(counter)
 board=room.board(counter)
 stove=room.stove(counter)
 heating=room.element(counter)
 pan=room.group(counter,"Pan")
 room.pan(pan)
 grip=room.pan_hand(pan)
 blade=room.knife_hand(counter)
 fingers=room.left_hand(counter)
 serving=room.server(counter)
 thermal=ShaderMaterial.new()
 thermal.shader=Art.Sear
 main=MeshInstance3D.new()
 main.name="Entree"
 main.material_override=thermal
 room.add_child(main)
 porcelain=MeshInstance3D.new()
 porcelain.name="Porcelain"
 room.add_child(porcelain)
 _steam()
 resize(Rect2(0,0,700,450),level)

func resize(field:Rect2,level:int):
 if not is_instance_valid(viewport) or not field.has_area():return
 quality=clampi(level,0,2)
 var pixels=[700.*450.,1050.*675.,1400.*900.][quality]
 viewport.size=Vector2i((field.size*sqrt(pixels/field.get_area())).round())
 viewport.msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
 sun.shadow_enabled=quality!=0
 if family:family.animation.quality=quality

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 family=null
 room=null
 lens=null
 sun=null
 fill=null
 backdrop=null
 counter=null
 board=null
 stove=null
 heating=null
 pan=null
 grip=null
 blade=null
 fingers=null
 serving=null
 thermal=null
 main=null
 porcelain=null
 dining=null
 pieces.clear()
 trimmings.clear()
 table_people.clear()
 roster.clear()
 state_key.clear()
 vapor.clear()
 cache.clear()
 phase=""
 dish=""
 range_m=0.

func _atmosphere(s):
 var night=s.get("night",false)
 var theme=clampi(int(s.get("theme",0)),0,3)
 var key=[theme,night]
 if state_key==key:return
 state_key=key
 if is_instance_valid(backdrop):backdrop.free()
 backdrop=room.interior(theme,night)
 var env=lens.environment
 env.ambient_light_color=Color("d5d5ee" if night else "fff0e0")
 env.ambient_light_energy=.41 if night else .53
 sun.rotation_degrees=Vector3(-53.,-54.,0.)
 sun.light_color=Color("ffb562" if night else "ffdeb2")
 sun.light_energy=.84 if night else .67
 fill.light_color=Color("91afff" if night else "c3e0ff")
 fill.light_energy=.14 if night else .11

func _steam():
 var haze=StandardMaterial3D.new()
 haze.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 haze.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 haze.albedo_color=Color(1.,.97,.91,.19)
 for i in 9:
  for j in 3:
   room.oval(sin(i+j*1.4)*.021,j*.033,0,.019+.006*j,.054,.022,Art.WHITE,19*sin(i+j))
  var node=room.pack(room,"Steam"+str(i))
  node.material_override=haze
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  vapor.append(node)

func _change_dish(id):
 if dish==id:return
 dish=id
 if not cache.has(id):
  var slices=[]
  var bites=[]
  for i in COUNTS[id]+1:slices.append(room.slice(id,i,COUNTS[id]+1))
  for i in (14 if id in ["3","party"] else 8):bites.append(room.garnish(id,i))
  cache[id]={"main":room.main_food(id),"slices":slices,"topping":bites,"china":room.crockery(id)}
 var props=cache[id]
 main.mesh=props.main
 porcelain.mesh=props.china
 thermal.set_shader_parameter("steak",dish=="steak")
 for pair in [[pieces,props.slices],[trimmings,props.topping]]:
  var pool=pair[0]
  var shapes=pair[1]
  while pool.size()>shapes.size():pool.pop_back().free()
  while pool.size()<shapes.size():
   var node=MeshInstance3D.new()
   room.add_child(node)
   pool.append(node)
  for i in shapes.size():pool[i].mesh=shapes[i]

func _seats(s):
 var keys=s.get("diners",[]).duplicate()
 if keys.is_empty():keys.append(s.get("chef","me"))
 if roster==keys:return
 if is_instance_valid(dining):dining.free()
 dining=room.group(room,"DiningRoom")
 roster=keys
 family=Family.new()
 family.animation.quality=quality
 table_people.clear()
 var count=roster.size()
 table_radius=room.table(dining,count)
 var members=s.get("members",{})
 var style=s.get("style",[0,0,0,0])
 for i in count:
  var key=str(keys[i])
  var id=int(key.trim_prefix("p")) if key.trim_prefix("p").is_valid_int() else (16 if key.begins_with("c") else 0)
  var person=members.get(key,{"id":id,"age":28}).duplicate()
  person.key=key
  var entry=family._new_actor(dining,person,style)
  var a=entry.actor
  entry.skin.set_shader_parameter("hour",2 if s.get("night",false) else 0)
  var theta=(float(i)-(count-1)*.5)*minf(1.11,3.65/maxf(count-1,1.))
  var direction_to_seat=Vector3.FORWARD.rotated(Vector3.UP,theta)
  var seat=direction_to_seat*(table_radius+.122)
  var setting=room.place_setting(dining,entry.age<12)
  setting.position=seat-direction_to_seat*.333
  setting.rotation.y=theta
  var hip=a.rig.get_bone_rest(a.bone[Motion.L_LEG]).origin.y
  seat.y=-.235-hip*entry.scale
  if entry.age<12:seat.y+=.19
  a.body.transform=Transform3D(Basis(Vector3.UP,theta+PI).scaled(Vector3.ONE*entry.scale),seat)
  table_people.append(entry)

func _eat(t):
 family.animation.clock=t
 for i in table_people.size():
  var actor=table_people[i].actor
  var moment=t+i*1.32
  family._pose(actor,"sit",0.,moment)
  var nod=sin(moment*2.83)
  var lift=.5+.5*sin(moment*2.48)
  var rig=actor.rig
  rig.set_bone_pose_rotation(actor.bone[Motion.HEAD],
   Quaternion(Vector3.UP,.21*cos(moment*1.4))*Quaternion(Vector3.RIGHT,-.08+.078*nod))
  rig.set_bone_pose_rotation(actor.bone[Motion.R_ARM],Quaternion(Vector3.RIGHT,.7+.26*lift))
  rig.set_bone_pose_rotation(actor.bone[Motion.R_ARM+1],Quaternion(Vector3.RIGHT,.71+.95*lift))

func _cut(s,age):
 var done=clampi(int(s.get("cuts",0)),0,pieces.size()-1)
 var cutting=s.get("action","")=="cut" and done>0
 var press=clampf(age/.29,0.,1.) if cutting else 1.
 var slice_width=.34/pieces.size()
 var next_x=.17-done*slice_width
 var x=next_x-slice_width*smoothstep(.54,1.,press)
 if not cutting:x=next_x-slice_width
 var pull=clampf(s.get("drag",Vector2.ZERO).y/100.,0.,1.)
 var rise=maxf(sin(PI*press),pull*.77)
 var level={"3":.143,"party":.172,"steak":.245,"breakfast":.281,"31":.183,"bake":.199}[dish]
 blade.position=Vector3(Art.BLOCK+x,.085+level*(1.-rise),0.)
 blade.rotation=Vector3(.08-.1*rise,0.,.11*(1.-rise))
 fingers.position=Vector3(Art.BLOCK+minf(x-.069,-.113),.087+level,-.028)
 fingers.rotation=Vector3(0.,-.35,.09)
 for i in pieces.size():
  var part=pieces[i]
  var cut_index=pieces.size()-i
  var split=1. if cut_index<done else (smoothstep(.42,.96,press) if cut_index==done else 0.)
  var offset=.17-(cut_index-.5)*slice_width
  var lift=pow(sin(split*PI),2.)*.028
  part.position=Vector3(Art.BLOCK+offset+(.16-.021*cut_index)*split,.085+lift,.087*sin(i*5.65)*split)
  part.rotation=Vector3(.18*split*sin(i),(-.49+.19*sin(i*14.))*split,-.14*split)

func _camera(s,dt,table,prep,plating):
 var angle=.13
 var pitch=.94
 var center=Vector3(Art.HOB,.212,.015)
 var distance=1.84
 if table:
  center=Vector3(0,.314,-.172)
  distance=3.04+.4*maxi(0,roster.size()-2)
  pitch=.27
  angle=.05
 elif prep:
  center=Vector3(Art.BLOCK,.178,.021)
  distance=1.73
  pitch=.798
  angle=.59
 elif plating:
  center=PLATE+Vector3.UP*.128
  distance=1.69
  pitch=.766
  angle=-.142
  if phase=="menu":
   center.x=-.203
   distance=2.06
   pitch=.676
   angle=-.219
 elif s.get("turn")=="stir":
  center=Vector3(Art.HOB,.348,.044)
  pitch=.986
 elif s.get("turn")=="remove":
  var pulled=smoothstep(.16,.75,s.age) if phase=="plate" else 0.
  center=Vector3(Art.HOB,.307,.104+.34*pulled)
  distance=1.75
  pitch=.344+.43*pulled
  angle=-.082
 if not table:angle+=[0.,.066,-.092,-.042][int(s.get("facing",0))%4]
 var factor=1. if range_m==0. or table else (1.-exp(-dt*11.))
 range_m=lerpf(range_m,distance,factor)
 direction=lerpf(direction,angle+sin(s.get("clock",0.)*.44)*.017,factor)
 focus=focus.lerp(center,factor)
 elevation=lerpf(elevation,pitch,factor)
 lens.position=focus+Vector3.BACK.rotated(Vector3.RIGHT,-elevation).rotated(Vector3.UP,direction)*range_m
 lens.look_at(focus)

func update(s:Dictionary,dt:float):
 if not is_instance_valid(viewport):return
 _atmosphere(s)
 var id=s.get("dish","steak")
 _change_dish(id if COUNTS.has(id) else "steak")
 var t=s.get("clock",0.)
 var action=s.get("action","")
 var age=s.get("age",1.)
 phase=s.get("phase","menu")
 var table=phase=="served"
 var prep=phase=="prep" or (phase=="pan" and action=="cut" and age<.205)
 var plating=phase in ["menu","ready"] or table
 var heat=int(s.get("heat",0))
 var soup=dish in ["3","party"]
 var oven=dish in ["31","bake"]
 var cooking=not prep and not plating
 var vessel=room.appliance(counter,s,cooking,PAN)
 counter.visible=not table
 pan.visible=not table and not soup and not oven
 stove.visible=not (oven and cooking)
 board.visible=not plating
 grip.visible=cooking and pan.visible
 heating.visible=heat>0 and cooking and not oven
 if heating.visible:
  heating.material_override.emission_energy_multiplier=heat*(.43+.13*sin(t*8.))
 blade.visible=prep
 fingers.visible=prep
 for piece in pieces:piece.visible=prep
 for topping in trimmings:topping.visible=not prep and not (oven and cooking)
 main.visible=not prep
 porcelain.visible=plating
 serving.visible=phase=="ready" and action=="plate" and age<.86
 if table:
  _seats(s)
  _eat(t)
 if is_instance_valid(dining):dining.visible=table
 _camera(s,dt,table,prep,plating)
 pan.position=PAN
 pan.rotation=Vector3(0.,-.524,0.)
 if prep:
  _cut(s,age)
  for cloud in vapor:cloud.visible=false
  return
 var turn=action in ["toss","flip"] and not plating
 var fraction=clampf(age/.6,0.,1.) if turn else 1.
 var arc=4.*fraction*(1.-fraction)
 var bob=sin(fraction*TAU)
 var drag=s.get("drag",Vector2.ZERO)*.01 if phase=="pan" and pan.visible else Vector2.ZERO
 pan.position+=Vector3(.018*bob+.106*drag.x,.079*arc+.059*drag.length(),-.067*bob+.129*drag.y)
 pan.rotation+=Vector3(-.23*bob+.083*drag.y,.039*bob,.119*arc+.096*drag.x)
 var served=Vector3(0,.013,.17) if table else PLATE
 var tray_scale=.683 if table else 1.
 if serving.visible:
  var arrive=smoothstep(0.,.75,age)
  served+=Vector3(0.,.077+.075*sin(arrive*PI),.18*(1.-arrive))
  serving.position=served+Vector3(0.,0.,.69*smoothstep(.51,.86,age))
  served.y-=.077*smoothstep(.56,.79,age)
 porcelain.position=served
 porcelain.scale=Vector3.ONE*tray_scale
 var h={"steak":.052,"31":.017,"breakfast":.025,"3":.014,"bake":.052,"party":.014}[dish]
 var base=served.y+.034*tray_scale if plating else pan.position.y+.029
 if soup and plating:base+=.080*tray_scale
 var food_pos=Vector3(served.x,base,served.z) if plating else Vector3(pan.position.x,base,pan.position.z)
 if (oven or soup) and cooking:food_pos=vessel
 var flip=dish=="steak" and int(s.get("side",0))==1
 var sides=s.get("sides",[0.,0.])
 var temp=Vector2(.73,.71) if plating else Vector2(sides[0],sides[1])
 if cooking and (soup or oven):
  temp=Vector2.ONE*s.cooked*(.39 if soup else 1.)
 thermal.set_shader_parameter("heat",temp)
 thermal.set_shader_parameter("burnt",phase=="burnt" and not soup)
 thermal.set_shader_parameter("breakfast",dish=="breakfast")
 main.position=food_pos+Vector3.UP*(h*tray_scale+arc*.39)
 main.scale=Vector3(.895,1.,.895)*tray_scale if plating and soup else Vector3.ONE*tray_scale
 if oven and cooking:
  var rise=smoothstep(0.,s.target,s.cooked)
  main.scale.y=lerpf(.38 if dish=="bake" else .72,1.,rise)
  main.position.y=food_pos.y+h*main.scale.y
 main.rotation=Vector3((PI if flip else 0.)+(PI*(1.-fraction) if dish=="steak" else 0.),
  -.19+(.35*bob if not soup else 0.),.11*arc)
 main.rotation+=Vector3(.049*drag.y,0.,.064*drag.x)
 for i in trimmings.size():
  var part=trimmings[i]
  var a=i*TAU/trimmings.size()
  var y=.031
  var r=.237
  if soup:
   r=.086+.042*(i%4)
   a+=t*.132 if heat else 0.
   if cooking and action=="stir":
    a+=TAU*smoothstep(0.,1.14,age)
    r+=.012*sin(age*5.51)
   y=.041+.004*sin(i*7.+t*2.)
  if dish=="bake" and plating:
   y=.163
   r=.149
  if dish=="31":
   r=.242
   y=.014
  var leap=arc*(.19+fposmod(i*.181,.247))
  part.position=food_pos+tray_scale*Vector3(r*cos(a+.27*bob),y+leap,r*sin(a+.27*bob))
  part.rotation=Vector3(TAU*fraction*(i%2),a+TAU*fraction,arc*1.73)
 var hot=phase in ["burnt","plate","ready","served"] or heat>0
 if soup and cooking:hot=s.temp>=72.
 if oven:hot=phase in ["plate","burnt"]
 for i in vapor.size():
  var puff=vapor[i]
  puff.visible=hot and i<3+quality*3
  if not puff.visible:continue
  var u=fposmod(t*.686+i*.637,1.)
  puff.position=food_pos+Vector3(.187*sin(i*5.)+.029*sin(7.*u+i),.096+u*.347,.144*cos(i*9.)-.074*u)*tray_scale
  puff.scale=Vector3.ONE*maxf(.002,sin(u*PI)*tray_scale)
  puff.rotation.z=.2*sin(i+u*8.)

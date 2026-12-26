extends RefCounted

const Painter=preload("res://scripts/features/decor_room.gd")
const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const FONT=preload("res://assets/maple.ttf")
const PAINT=["257879","cf5443","29546a","af663d","695288"]
const SIGNS=["CLAY & CO.","STAR CINEMA","BAY LINE","BREAD & TEA","PIER GAMES"]
const GOLD="ffc950"
const WHITE="fff0d0"
const NAVY="24364d"
var rig=Party.new()
var viewport
var hall
var cam
var hero
var train
var people=[]
var target=Vector2(0,2.45)
var point=target

func start(h,g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(1500,546)
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 hall=Node3D.new()
 viewport.add_child(hall)
 cam=Camera3D.new()
 cam.set_orthogonal(6.42,.05,42.)
 hall.add_child(cam)
 cam.position=Vector3(0,7.75,14.5)
 cam.look_at(Vector3(0,1.34,.76))
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("183a49")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ffe7ce")
 env.ambient_light_energy=.36
 cam.environment=env
 var sun=DirectionalLight3D.new()
 hall.add_child(sun)
 sun.rotation_degrees=Vector3(-47,-26,0)
 sun.light_energy=.64
 sun.shadow_enabled=true
 sun.shadow_opacity=.49
 sun.shadow_normal_bias=1.2
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=27.
 var painter=Painter.new()
 painter._primitives()
 build(painter)
 var room=MeshInstance3D.new()
 room.mesh=painter._mesh()
 hall.add_child(room)
 build_train(painter)
 painter.camera.free()
 painter.free()
 hero=rig._new_actor(hall,{"key":"me","id":0,"age":h.sim.Daily.age(h.s)},Party.Wardrobe.read(h.s))
 for i in crew_count():
  var actor=rig._new_actor(hall,{"key":"shop"+str(i),"id":[4,13,1][i],"age":27},[])
  people.append(actor)
 step(0.,0.)

func crew_count():return 3

func sign_text(text,x,y,z,width,color):
 var label=Label3D.new()
 label.text=text
 label.position=Vector3(x,y,z)
 label.font=FONT
 label.font_size=78
 label.outline_size=0
 label.pixel_size=width/FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,78).x
 label.modulate=Color(color)
 hall.add_child(label)

func build(p):
 p.b(0,-.21,0,20.,.42,12.,NAVY)
 for x in 32:
  for z in 11:p.b((x-15.5)*.625,.001,z*.625-1.35,.619,.034,.619,["f3c996","ffdba9"][(x+z)%2])
 p.b(0,2.43,-3.82,21.,5.,.11,"204353")
 p.b(0,4.57,-.98,21.,.63,1.78,NAVY)
 for i in 5:
  var x=(i-2)*3.46
  var tone=PAINT[i]
  if i!=2:
   p.b(x,1.86,-1.48,3.48,3.86,.28,tone)
   p.b(x,1.65,-1.3,2.95,2.1,.12,"653e3a")
   p.b(x,1.55,-1.18,2.84,1.85,.11,"976242" if i in [0,3] else NAVY)
   p.b(x,.53,-.07,3.12,1.03,.65,tone)
   p.b(x,1.06,-.07,3.22,.125,.69,WHITE)
   for n in 15:p.b(x+(n-7)*.199,.5,.26,.156,.8,.08,"cf9262" if n%2 else "e7ab6c")
   for y in [1.29,1.89]:
    p.b(x,y,-1.05,2.87,.084,.44,"efb676")
    for k in 8:
     var a=x+(k-3.5)*.339
     var color=[WHITE,"e58e4c","8acaba",GOLD,"ff8872"][(k+i)%5]
     if i==0:
      p.oval(a,y+.22,-.87,.126,.15,.118,color)
      p.tube(a,y+.36,-.87,.077,.087,color)
     elif i==3:p.oval(a,y+.154,-.88,.122,.11,.153,color)
     else:p.b(a,y+.232,-.93,.262,.38,.16,color,(k-3.5)*2.)
   if i==1:
    for k in 3:
     p.b(x+(k-1)*.83,1.83,-.66,.766,1.55,.13,["2597b1","f1ae4f","7bb9ca"][k])
     p.oval(x+(k-1)*.83,2.05,-.544,.248,.248,.044,WHITE)
   if i==4:
    for side in [-1,1]:
     var cx=x+side*.74
     p.b(cx,1.47,-.15,1.2,1.83,.78,"ec935a")
     p.b(cx,1.77,.263,1.06,.87,.15,NAVY)
     p.b(cx,1.78,.356,.889,.665,.05,"52a7aa")
     p.b(cx,1.22,.448,1.12,.11,.44,PAINT[4])
     for j in 3:p.oval(cx+(j-1)*.29,1.3,.54,.082,.048,.082,WHITE if j==0 else GOLD)
  else:
   for k in 12:p.b((k-5.5)*.26,.035,.128,.226,.046,.314,GOLD)
  p.b(x,3.32,-.16,3.39,.889,.4,tone)
  sign_text(SIGNS[i],x,3.35,.07,2.41 if i!=2 else 1.82,WHITE)
  for j in 13:
   var col=WHITE if j%2 else tone
   var left=x+(j-6)*.25
   p.b(left,2.89,-.12,.252,.153,1.53,col,0,0,12)
   p.oval(left,2.69,.596,.129,.142,.117,col)
   p.oval(left,3.837,.052,.058,.061,.063,"ffe6a1")
  for n in [-1,1]:
   p.b(x+n*1.645,1.998,-.09,.139,4.,.3,NAVY)
   p.b(x+n*1.645,1.996,.093,.060,4.,.078,"e9b955")
   p.tube(x+n*1.45,2.243,.258,.111,.251,WHITE)
  if i in [0,3]:
   for j in 5:p.oval(x+.37+j*.196,1.257,.089,.116,.134,.123,"ffcc71" if i else "89cac1")
 for n in [-1,1]:
  var a=n*5.15
  p.tapered(a,.36,1.04,.327,.67,"bd6845")
  for j in 7:p.oval(a+.186*sin(j),.83+.108*cos(j),1.04+.14*cos(j),.105,.364,.131,["267866","69a65e"][j%2],j*27.)
 for i in 38:p.b((i-18.5)*.5,.04,3.73,.43,.045,.15,PAINT[0])

func build_train(p):
 carriage(p)
 train=MeshInstance3D.new()
 train.mesh=p._mesh()
 hall.add_child(train)

func carriage(p):
 p.b(0,1.49,-2.46,16.,2.93,1.52,"e2e3d5")
 p.b(0,1.63,-1.67,16.,1.182,.08,NAVY)
 p.b(0,.731,-1.64,16.,.34,.14,"189884")
 for i in 11:
  var x=(i-5)*1.453
  p.b(x,1.62,-1.604,1.28,.943,.072,"86cdd0")
  p.b(x,1.95,-1.54,1.239,.155,.027,"fff2c3")
  if i%3==2:
   for side in [-1,1]:
    p.b(x+side*.346,1.384,-1.494,.669,2.66,.114,"408483")
    p.b(x+side*.344,1.63,-1.415,.46,1.062,.094,"c2e5da")

func pick(p):
 var pixel=p*1.5
 var start=cam.project_ray_origin(pixel)
 var ray=cam.project_ray_normal(pixel)
 var hit=start-ray*start.y/ray.y
 target=Vector2(clampf(hit.x,-7.92,7.92),clampf(hit.z,1.46,3.75))

func walk_to(i):
 target=Vector2((i-2)*3.46,1.58)

func step(t,dt):
 var old=point
 point=point.move_toward(target,dt*5.2)
 rig.animation.clock=t
 rig._move(hero,{"x":point.x*.5+4.,"y":point.y*.5+2.5,"target":-1,"pose":"walk" if old!=point else "idle"},{},0,dt)
 if point==target:hero.yaw=lerp_angle(hero.yaw,PI,1.-exp(-dt*5.))
 for i in people.size():
  rig._move(people[i],{"x":[-7.42,-3.49,3.1][i]*.5+4.,"y":2.22,"target":-1,"pose":"talk"},{},0,dt)
  people[i].actor.body.position.y+=.18
 train.position.x=14.*clampf((fmod(t+3.,12.)-6.)/3.,-1.,1.)
 cam.position.x=point.x*.047

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null

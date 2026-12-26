extends RefCounted
const PAGE="screen/wardrobe"
const C=PAGE+"/"
const Style=preload("res://scripts/features/wardrobe_style.gd")
const Builder=preload("res://scripts/features/decor_room.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const DEFAULT=[0,0,0,0]
const Body=preload("res://scripts/features/lights/vitality_body.gd")
var picked=[]
var viewport
var model
var surface
var shirt
var age=0.
var timer=0.
var turn=0.
var walking=false
var from_daily=false

func register(v):
 v.wardrobe=self
 v.add_screen("wardrobe",paint,back,command)
static func valid(data,_day):
 if not data is Dictionary:return false
 var style=data.get("style",DEFAULT)
 if not style is Array or style.size()!=Style.CHOICES.size():return false
 for i in style.size():
  var n=style[i]
  if not (n is int or n is float) or not is_finite(n) or n!=int(n) or n<0 or n>=Style.CHOICES[i].size():return false
 return true
static func read(s):
 var style=s.extensions.get("wardrobe",{}).get("style",DEFAULT)
 return [int(style[0]),int(style[1]),int(style[2]),int(style[3])]
func apply(g,actor):
 if actor.id==0:Style.put(actor,read(g.s))

# Only Alex gets a private copy. The stage includes it in its normal daylight
# updates; the companion, visitors and crowd retain the original material.
func apply_coast(g,stage):
 if not is_instance_valid(stage) or not g.sim.is_solo() or stage.family.family.is_empty() or not stage.family.miniature:return
 var picked_style=read(g.s)
 var grey=clampf((g.Life.Daily.age(g.s)-59.)/21.,0.,1.)
 var skin=stage.mats.get("wardrobe")
 var actor=stage.family.family[0]
 Body.fit(actor,Body.body(g.s))
 if skin==null:
  if picked_style==DEFAULT and grey==0.:return
  skin=stage.mat(7).duplicate()
  stage.mats["wardrobe"]=skin
  for part in actor.body.find_children("*","MeshInstance3D",true,false):part.material_override=skin
 var palette=Style.PALETTES[picked_style[0]]
 skin.set_shader_parameter("dress_alex",picked_style[0]!=0)
 for i in palette.size():
  var tint=Color(palette[i]).srgb_to_linear()
  skin.set_shader_parameter(["alex_coat","alex_sleeves","alex_shorts","alex_pack","alex_shoes"][i],Vector3(tint.r,tint.g,tint.b))
 var hair=Color(Style.HAIR[picked_style[2]]).lerp(Color("d4d4da"),grey).srgb_to_linear()
 skin.set_shader_parameter("alex_locks",Vector4(hair.r,hair.g,hair.b,1. if picked_style[2]!=0 or grey>0. else 0.))
 var cut=picked_style[1]
 var accessory=picked_style[3]
 skin.set_shader_parameter("alex_cut",cut)
 var locks=null
 if cut in [2,3]:
  # Reuse the studio geometry. Its neutral locks take the same dye as the rig.
  var key=Vector2i(cut,0)
  if not Style.hairstyles.has(key):Style.hairstyles[key]=Style._locks(cut,0)
  locks=Style.hairstyles[key]
 if accessory!=0 and not Style.extras.has(accessory):Style.extras[accessory]=Style._accessory(accessory)
 _wear(actor,"Hair",locks,skin,1)
 _wear(actor,"Eyewear",Style.extras.get(accessory) if accessory!=3 else null,stage.mat(7),1)
 _wear(actor,"Scarf",Style.extras.get(3) if accessory==3 else null,stage.mat(7),0)

# The miniature faces -Z and the studio model faces +Z. Convert the studio's
# absolute coordinates to each bone's local space, so glasses follow the blink.
func _wear(actor,label,mesh,material,joint):
 var socket=actor.rig.get_node_or_null(label)
 if mesh==null:
  if socket:socket.visible=false
  return
 if socket==null:
  socket=BoneAttachment3D.new()
  socket.name=label
  actor.rig.add_child(socket)
  socket.bone_idx=actor.bone[joint]
  var part=MeshInstance3D.new()
  socket.add_child(part)
  part.transform=actor.rig.get_bone_global_rest(socket.bone_idx).affine_inverse()*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
  part.material_override=material
 socket.get_child(0).mesh=mesh
 socket.visible=true

func open(g):
 release()
 from_daily=g.page=="screen/daily"
 picked=read(g.s)
 turn=-.32
 walking=false
 age=0.
 timer=0.
 _studio(g)
 _animate(0.)
 g.display(PAGE)

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
 model=null
 surface=null
 shirt=null
func back(g):
 release()
 if from_daily:g.venues.daily.show(g,"profile")
 else:g.display("settings")

func command(g,op):
 if not is_instance_valid(viewport):return
 match op:
  "left":turn-=PI*.5
  "right":turn+=PI*.5
  "walk":walking=not walking
  "reset":
   picked=DEFAULT.duplicate()
   turn=-.32
   Style.put(model,picked)
  "save":
   if not valid({"style":picked},g.s.day):return
   if picked!=read(g.s):
    g.sim.extension_state("wardrobe").style=picked.duplicate()
    g.sim.dirty=true
    apply(g,g.hero)
    var coast=g.venues.coast
    if coast!=null and coast.active:
     apply_coast(g,coast.home.stage if coast.mode=="home" else coast.stage)
    g.sim.save()
   back(g)
  _:
   var parts=op.split(":")
   if parts.size()!=3 or parts[0]!="choose" or not parts[1].is_valid_int() or not parts[2].is_valid_int():return
   var k=int(parts[1])
   var index=int(parts[2])
   if k<0 or k>=Style.CHOICES.size() or index<0 or index>=Style.CHOICES[k].size():return
   picked[k]=index
   Style.put(model,picked)
   if k==1:turn=-1.24 if index==3 else -.33
   elif k==3:turn=-.47 if index==2 else -.11
func tick(g,dt):
 if g.page!=PAGE or not is_instance_valid(viewport):return
 timer+=dt
 if timer<1./30.:return
 _animate(timer)
 timer=0.
func _animate(dt):
 age+=dt
 var u=age*9.6
 var aim=turn+.045*sin(age*1.4)
 model.node.rotation.y=lerp_angle(model.node.rotation.y,aim,1.-exp(-11.*dt))
 model.amount=move_toward(model.amount,1. if walking else 0.,dt*6.5)
 var stride=sin(u)*model.amount
 for s in [-1,1]:
  model.parts[1 if s<0 else 2].rotation.x=s*stride*.53
  model.parts[1 if s<0 else 2].rotation.z=s*(.106+.049*sin(age*2.37))
  model.parts[3 if s<0 else 4].rotation.x=-s*stride*.76
 model.parts[0].position.y=.011*sin(age*2.13)+.036*absf(stride)
 shirt.set_shader_parameter("blink",clampf(1.-absf(fmod(age,3.2)-2.33)*13.,0.,1.))
 shirt.set_shader_parameter("turn",Vector3(.022*sin(age*1.43),.076*cos(age*1.27),.037*sin(age*1.16)))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _studio(g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(596,614)
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 var b=Builder.new()
 surface=b
 viewport.add_child(b)
 b._primitives()
 b.add_child(b.camera)
 b.camera.current=true
 b.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 b.camera.size=2.55
 b.camera.position=Vector3(0,1.942,8.64)
 b.camera.look_at(Vector3(0,1.037,0))
 var sky=WorldEnvironment.new()
 b.add_child(sky)
 sky.environment=Environment.new()
 sky.environment.background_mode=Environment.BG_COLOR
 sky.environment.background_color=Color("fff2c9")
 sky.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.environment.ambient_light_energy=.61
 sky.environment.ambient_light_color=Color("fff2e4")
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-46,-31,0)
 light.light_color=Color("ffe5bf")
 light.light_energy=.43
 light.shadow_enabled=true
 light.shadow_bias=.067
 light.shadow_normal_bias=1.
 light.shadow_opacity=.52
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 light.directional_shadow_max_distance=17.
 b.add_child(light)
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-20,141,0)
 fill.light_color=Color("b5dfe8")
 fill.light_energy=.21
 b.add_child(fill)
 _room(b)
 model=g.person(0,b)
 model.node.position.y=.103
 model.node.rotation.y=turn
 var shader=Shader.new()
 shader.code=Actors.ACTION_SHADER
 shirt=ShaderMaterial.new()
 shirt.shader=shader
 for mesh in model.parts[0].find_children("*","MeshInstance3D",true,false):mesh.material_override=shirt

func _room(b):
 # Sunlit tailor's shop, a curved dressing mirror and a walnut platform.
 var cream="ffe9c5"
 var oak="ad613e"
 var aqua="5cb5b3"
 var gold="f8b245"
 b.b(0,1.38,-1.22,4.6,3.42,.08,"ffbd96")
 for i in 12:b.b(-1.54+.266*i,1.51,-1.163,.023,3.05,.026,"e99c74")
 b.b(0,.44,-1.131,4.6,.836,.094,"8ec8bb")
 b.b(0,.856,-1.091,4.6,.044,.082,cream)
 b.b(0,.095,-1.091,4.6,.128,.082,"408b88")
 for i in 10:
  b.b(-1.566+i*.34,-.027,.36,.334,.07,3.65,"dd8f55" if i%3 else "e9a66a")
 b.tube(0,.048,0,.774,.077,oak)
 b.tube(0,.082,0,.764,.041,gold)
 b.tube(0,.097,0,.728,.014,cream)
 b.tube(0,.104,0,.665,.006,"72b4a9")
 for j in 3:
  var r=.618-.033*j
  var col=["c7753b","ffbe51","bbe0df"][j]
  var z=-1.+.029*j
  b.b(0,.794,z,2.*r,1.573,.039,col)
  b.tube(0,1.58,z,r,.038,col,0.,90.)
 # Balcony reflection painted on the mirror backing.
 for i in 2:b.b(.315+i*.111,1.508-i*.251,-.884,.038 if i==0 else .064,.528,.031,"d8f9eb",-30)
 b.b(.843,1.46,-.993,.489,.652,.074,oak)
 b.b(.843,1.46,-.946,.434,.609,.029,cream)
 b.b(.843,1.46,-.919,.374,.563,.039,"79cdd8")
 b.tube(.889,1.555,-.883,.091,.024,"fff79c",0.,90.)
 for i in 3:b.b(.843,1.231+i*.064,-.886,.39,.066,.033,["47a8ba","258596","0b727a"][i])
 b.b(.984,.101,-.57,.42,.16,.494,"7b422a")
 b.tapered(.984,.305,-.57,.211,.344,"dc8058")
 b.tube(.984,.461,-.57,.206,.053,cream)
 for i in range(7):
  var x=.984+.098*sin(2.17*i)
  b.oval(x,.628+.070*cos(i*2.63),-.57+.103*sin(i),.064,.241,.092,["19805a","2aa375","7ca943"][i%3],(i-3)*19)
 # Clothes rail and a few miniature jackets.
 for x in [-1.27,-.66]:
  b.tube(x,.739,-.51,.021,1.461,oak)
  b.oval(x,1.499,-.51,.051,.057,.049,gold)
 b.tube(-.975,1.454,-.522,.026,.643,gold,90)
 for j in 3:
  var x=-1.224+.181*j
  var z=-.741+.137*j
  var hue=["3788bb","ea6563","eabb46"][j]
  b.tube(x,1.38,z,.009,.169,oak)
  b.b(x,1.257,z,.368,.044,.077,cream,0,56)
  b.b(x,1.036,z,.342,.443,.115,hue,0,56)
  b.b(x+.094,1.128,z-.146,.171,.224,.136,hue,11,56)
  b.b(x-.099,1.144,z+.145,.152,.241,.134,hue,-11,56)
  b.b(x,1.068,z+.116,.151,.024,.06,cream,0,53)
 b.b(-.984,.193,-.523,.631,.328,.555,oak)
 b.b(-.984,.199,-.229,.556,.238,.053,"edaa71")
 b.oval(-.984,.199,-.172,.057,.042,.053,gold)
 for i in 3:b.b(-1.043,.412+i*.062,-.53,.282,.06,.264,[cream,aqua,"fa8889"][i])
 var panel=MeshInstance3D.new()
 panel.mesh=b._mesh()
 b.add_child(panel)

func paint(g):
 g.panel(926,466,"My Wardrobe" if from_daily else "Alex's Wardrobe","stand")
 g.card(g.rect(18,70,368,377),g.PAPER,16,2)
 g.ui.draw_texture_rect(viewport.get_texture(),g.rect(26,78,352,361),false)
 g.button(309,12,112,46,"Turn left",C+"left",g.PAPER,"",16)
 g.button(431,12,112,46,"Turn right",C+"right",g.PAPER,"",16)
 g.button(553,12,156,46,"Stop" if walking else "Walk",C+"walk",g.MINT,"",16)
 g.button(719,12,125,46,"Original look",C+"reset",g.PALE,"",16)
 for k in Style.LABELS.size():
  var y=77+k*77
  var items=Style.CHOICES[k]
  g.txt(Style.LABELS[k],406,y,17,g.TEAL)
  var w=509./items.size()-8.
  for i in items.size():
   var x=404+i*(w+8.)
   var on=picked[k]==i
   var box=g.rect(x,y+15,w,47)
   g.card(box,g.TEAL if on else g.PAPER,13,2)
   var pad=0
   if k in [0,2]:
    var color=Color(Style.PALETTES[i][0] if k==0 else Style.HAIR[i])
    g.ui.draw_circle(g.origin+Vector2(x+16,y+38),9.,g.CREAM,true,-1,true)
    g.ui.draw_circle(g.origin+Vector2(x+16,y+38),7.,color,true,-1,true)
    pad=10
   g.txt(items[i],x+w*.5+pad,y+38,16,g.WHITE if on else g.INK,1,w-11.-2.*pad)
   g.hit(box,C+"choose:%d:%d"%[k,i])
 g.button(404,390,184,57,"Discard","back",g.PAPER,"",18)
 g.button(601,390,304,57,"Wear this",C+"save",g.GOLD,"",20)

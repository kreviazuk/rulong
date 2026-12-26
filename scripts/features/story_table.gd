extends RefCounted

# The story owns progression. The counter only returns a confirmed choice or cancellation.
const PAGE="screen/story_table"
const CMD=PAGE+"/"
const GOODS=preload("res://scripts/household.gd").GOODS
const PROPS={
 "prop_bag":["Suitcase","Suitcase"],"prop_book":["Book","Book"],"prop_cake":["Cupcake","Cupcake"],
 "prop_camera":["Camera","Camera"],"prop_flowers":["Bouquet","Bouquet"],"prop_keys":["Keys","Key"],
 "prop_parcel":["Parcel","Parcel"],"prop_pencil":["Pencil","Pencil"],"prop_slip":["Receipt","Receipt"],
 "prop_teddy":["Teddy bear","Teddy bear"],"prop_umbrella":["Umbrella","Umbrella"],"prop_wrench":["Wrench","Wrench"]}
const MODES=["cn","en","audio"]
const LETTERS=["A","B","C"]
const HEADER=138.
const FOOT=68.
const TOP=.245
var options=[]
var correct=""
var clue=[]
var place=""
var mode="cn"
var result=-1
var solved=false
var finish=Callable()
var viewport
var camera
var set_root
var stage_box=Rect2()
var material_cache={}
var models=[]
var angles=[]
var trays=[]
var selection_age=0.
var elapsed=0.
var spinning=0.
var holder=-1
var slot=-1
var dragging=false
var anchor=Vector2.ZERO
var initial_angle=0.
var feedback_time=-1.

func register(v):
 v.add_screen("story_table",paint,close,command)

func label(key):
 if PROPS.has(key):return PROPS[key]
 if key.begins_with("food_") and GOODS.has(key.trim_prefix("food_")):
  return GOODS[key.trim_prefix("food_")].slice(0,2)
 return []

func _valid(route):
 if not route.get("clue") is Array or route.clue.size()<2:return false
 if not route.get("items") is Array or route.items.size()!=3:return false
 var seen={}
 for key in route.items:
  if not key is String or label(key).is_empty() or seen.has(key):return false
  if not ResourceLoader.exists("res://assets/models/"+key+".glb"):return false
  seen[key]=true
 return true

func start(g,route,on_finish:Callable):
 _release()
 if not _valid(route):
  if on_finish.is_valid():on_finish.call(g,false)
  return
 finish=on_finish
 clue=route.clue.duplicate()
 correct=route.items[0]
 place=route.get("find","")
 options=route.items.duplicate()
 options.shuffle()
 mode="cn" if g.s.cn else "en"
 result=-1
 solved=false
 elapsed=0.
 spinning=0.
 selection_age=0.
 _studio(g)
 g.display(PAGE)
 _listen(g)

func _release():
 holder=-1
 slot=-1
 dragging=false
 finish=Callable()
 models.clear()
 angles.clear()
 trays.clear()
 material_cache.clear()
 camera=null
 set_root=null
 if is_instance_valid(viewport):viewport.free()
 viewport=null
 stage_box=Rect2()

func _return(g,ok):
 if not is_instance_valid(viewport):return
 var callback=finish
 _release()
 if callback.is_valid():callback.call(g,ok)

func close(g):_return(g,false)

func _listen(g):
 g.say_english(clue[0])
 feedback_time=elapsed

func _pick(g,index):
 if solved or index not in range(3):return
 result=index
 solved=options[index]==correct
 selection_age=0.
 slot=-1
 holder=-1
 g.focus=-1
 g.hitboxes.clear()
 if solved:
  angles[index]=wrapf(angles[index],-PI,PI)
  g.say_english(label(options[index])[0])

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(viewport):return
 match op:
  "listen":_listen(g)
  "spin":
   if not solved:spinning=1.5
  "word":
   if result>=0:g.say_english(label(options[result])[0])
  "cn","en","audio":
   mode=op
   if mode=="audio":_listen(g)
  "pick0","pick1","pick2":_pick(g,int(op.right(1)))
  "done":
   if solved:_return(g,true)

# Keep the full object and its brass nameplate in the same touch target.
func _bounds(index):
 var width=stage_box.size.x/3.
 var x=stage_box.position.x+index*width
 return Rect2(x+5,stage_box.position.y+6,width-10,stage_box.size.y-11)

func _under(point):
 for i in 3:
  if _bounds(i).has_point(point):return i
 return -1

func capture_input(g,e):
 if g.page!=PAGE or not is_instance_valid(viewport):return false
 if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_1,KEY_2,KEY_3]:
  _pick(g,int(e.keycode-KEY_1))
  return true
 var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
 var mouse=(e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=-1
 if not touch and not mouse:return false
 var id=e.index if touch else 99
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if id!=holder or slot<0:return false
  var offset=e.position-anchor
  if offset.length_squared()>64:dragging=true
  if dragging:angles[slot]=initial_angle+offset.x*.018
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if e.pressed:
  var index=_under(e.position)
  if index<0:return false
  if holder>=0:return true
  holder=id
  slot=index
  dragging=false
  anchor=e.position
  initial_angle=angles[slot]
  g.focus=-1
  return true
 if id!=holder:return false
 var index=slot
 holder=-1
 slot=-1
 if not dragging and index==_under(e.position) and e.position.distance_to(anchor)<=10:
  if not solved:g.activate(CMD+"pick"+str(index))
  elif index==result:g.activate(CMD+"word")
 dragging=false
 return true

func tick(g,dt):
 if not is_instance_valid(viewport):return
 if g.page!=PAGE:
  _release()
  return
 if _frame(g)!=stage_box:_set_stage(g)
 elapsed+=dt
 selection_age+=dt
 spinning=maxf(0.,spinning-dt)
 for i in 3:
  var item=models[i]
  var chosen=result==i
  var correct_pick=chosen and solved
  var holding=slot==i
  var appear=clampf((elapsed-.075*i)*4.,0.,1.)
  var lift=.065*sin(appear*PI)
  var yaw=angles[i]
  var lean=0.
  var zoom=.91+.09*smoothstep(0.,1.,appear)
  if not holding:
   yaw+=sin(elapsed*.92+i*1.8)*.17
   if not solved and spinning>0.:yaw+=TAU*smoothstep(0.,1.5,1.5-spinning)
  if solved:
   if chosen:
    var part=smoothstep(0.,.74,selection_age)
    if not holding and selection_age<.74:yaw=lerpf(angles[i],TAU,part)
    if not holding and selection_age>=.74 and selection_age-dt<.74:
     angles[i]=0.
     yaw=0.
    lift+=.075+.043*sin(selection_age*3.6)
    zoom+=.055*smoothstep(0.,.45,selection_age)
   else:zoom-=.25*smoothstep(0.,.42,selection_age)
  elif chosen and selection_age<.56:
   lean=sin(selection_age*36.)*.14*(1.-selection_age/.56)
  if holding and not solved:lift+=.08
  var target=trays[i].color
  if correct_pick:target=Color("ffbf32")
  elif chosen and selection_age<.64:target=Color("eb7754")
  elif holding:target=Color("bdfbf1")
  trays[i].ring.albedo_color=trays[i].ring.albedo_color.lerp(target,1.-exp(-14.*dt))
  item.rotation=Vector3(0,yaw,lean)
  item.scale=Vector3.ONE*zoom
  item.position.y=TOP+lift

func _frame(g):
 return Rect2(0,HEADER,g.view.x,g.view.y-HEADER-FOOT)

func _studio(g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.disable_3d=false
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 var studio=WorldEnvironment.new()
 studio.environment=Environment.new()
 studio.environment.background_mode=Environment.BG_COLOR
 studio.environment.background_color=Color("7ac4bd")
 studio.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 studio.environment.ambient_light_color=Color("fffaff")
 studio.environment.ambient_light_energy=.47
 viewport.add_child(studio)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-46,-32,0)
 key.light_color=Color("fff3d9")
 key.light_energy=.54
 key.shadow_enabled=true
 key.shadow_opacity=.49
 key.shadow_normal_bias=.95
 key.directional_shadow_max_distance=18.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-28,145,0)
 rim.light_color=Color("b3e1ff")
 rim.light_energy=.22
 viewport.add_child(rim)
 camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.near=.15
 camera.far=26.
 viewport.add_child(camera)
 camera.current=true
 _set_stage(g)

func _part(parent,shape,where,color):
 if not material_cache.has(color):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color).darkened(.06)
  mat.roughness=.78
  material_cache[color]=mat
 var obj=MeshInstance3D.new()
 obj.mesh=shape
 obj.material_override=material_cache[color]
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)
 obj.position=where
 return obj

func _box(parent,where,size,color):
 var shape=BoxMesh.new()
 shape.size=size
 return _part(parent,shape,where,color)

func _circle(parent,where,radius,h,color):
 var shape=CylinderMesh.new()
 shape.top_radius=radius
 shape.bottom_radius=radius
 shape.height=h
 shape.radial_segments=48
 return _part(parent,shape,where,color)

func _roundel(parent,where,radius,h,color):
 var disk=_circle(parent,where,radius,h,color)
 disk.rotation.x=PI*.5
 return disk

func _arch(parent,x,z,r,color):
 _roundel(parent,Vector3(x,.78,z),r,.105,color)
 _box(parent,Vector3(x,.3,z+.004),Vector3(r*2,.96,.10),color)

func _palette():
 match place:
  "bakery","diner","cafe":return ["b95f45","dea678","924638","e89a55"]
  "clinic","station","inn","bank":return ["477798","9fc2d0","385879","689fd1"]
  "florist","home","school":return ["a7596d","e5b098","873e58","dc7596"]
  _:return ["377973","93b7a3","2c555d","41a19a"]

func _wood(span):
 # The counter extends behind the objects and wraps down into a paneled front.
 _box(set_root,Vector3(0,-.07,.18),Vector3(span+.3,.13,3.92),"ad613a")
 for i in 7:
  _box(set_root,Vector3(0,.001,-1.48+i*.545),Vector3(span+.25,.014,.534),"d99258" if i%2 else "ce814d")
 _box(set_root,Vector3(0,-1.55,2.),Vector3(span+.2,3.,.22),"88412d")
 for i in range(-18,19):
  _box(set_root,Vector3(i*.50,-1.55,2.1),Vector3(.47,2.97,.12),"a45939" if i%2 else "b06745")
 _box(set_root,Vector3(0,-.08,2.13),Vector3(span+.2,.15,.16),"683e35")
 _box(set_root,Vector3(0,-.015,2.15),Vector3(span+.2,.041,.14),"f4b577")
 _box(set_root,Vector3(0,-.18,2.14),Vector3(span+.2,.042,.15),"f2b465")

func _backdrop(span,pal):
 _box(set_root,Vector3(0,1.5,-1.93),Vector3(span+.5,5.,.16),pal[0])
 for i in range(-1,2):
  var x=i*span/3.
  var r=minf(span/6.-.13,1.6)
  _arch(set_root,x,-1.77,r,pal[2])
  _arch(set_root,x,-1.696,r-.06,"ffd07e")
  _arch(set_root,x,-1.62,r-.10,pal[1])
  for side in [-1,1]:
   for sign_ in [-1,1]:
    var p=Vector3(x+side*(r-.29),.92+sign_*.22,-1.51)
    var tile=_box(set_root,p,Vector3(.082,.082,.03),"fff1c5")
    tile.rotation.z=PI*.25
  var lamp=_circle(set_root,Vector3(x,2.145,-.89),.265,.155,"ffb63d")
  lamp.mesh.top_radius=.155
  _circle(set_root,Vector3(x,2.064,-.89),.212,.026,"fffac2")
  _circle(set_root,Vector3(x,2.49,-.89),.023,.61,"643c35")
  var glow=OmniLight3D.new()
  set_root.add_child(glow)
  glow.position=Vector3(x,1.93,-.9)
  glow.light_color=Color("ffe1a5")
  glow.light_energy=.22
  glow.omni_range=1.95
 for side in [-1,1]:
  var x=side*span/6.
  _box(set_root,Vector3(x,1.53,-1.45),Vector3(.22,3.2,.30),pal[2])
  _box(set_root,Vector3(x,1.2,-1.22),Vector3(.046,2.45,.18),"ebae66")
  for y in [.13,2.12]:
   _box(set_root,Vector3(x,y,-1.4),Vector3(.39,.2,.48),"f7b868")
 # Scalloped shop awning. Offsetting the counter in depth avoids a flat backdrop.
 var band=span/21.
 for i in range(-10,11):
  var color="fff0c9" if i%2 else pal[3]
  _box(set_root,Vector3(i*band,3.41,-1.20),Vector3(band,2.4,.19),color)
  _roundel(set_root,Vector3(i*band,2.27,-1.2),band*.5,.192,color)

func _plinth(parent,pal):
 _circle(parent,Vector3(0,.038,0),1.34,.056,"704333")
 _circle(parent,Vector3(0,.084,0),1.31,.08,"e5a158")
 var ring=_circle(parent,Vector3(0,.136,0),1.30,.083,pal[2])
 ring.material_override=ring.material_override.duplicate()
 _circle(parent,Vector3(0,.183,0),1.325,.036,"ffcc77")
 _circle(parent,Vector3(0,.205,0),1.263,.019,"6b3f2a")
 _circle(parent,Vector3(0,.218,0),1.205,.014,"cc893c")
 _circle(parent,Vector3(0,.23,0),1.148,.011,"c9aa80")
 var contact=_circle(parent,Vector3(0,.239,0),.79,.006,"aa845e")
 contact.scale.z=.63
 var shadow=_circle(parent,Vector3(0,.243,0),.65,.004,"8b6b50")
 shadow.scale.z=.57
 trays.append({"ring":ring.material_override,"color":Color(pal[2])})

func _set_stage(g):
 if is_instance_valid(set_root):set_root.free()
 stage_box=_frame(g)
 var sampling=clampf(1580./stage_box.size.x,1.,1.5)
 viewport.size=Vector2i((stage_box.size*sampling).round())
 camera.size=maxf(3.42,10.1*stage_box.size.y/stage_box.size.x)
 var span=camera.size*stage_box.size.x/stage_box.size.y
 var pitch=.216
 camera.position=Vector3(0,.94+8.*sin(pitch),8.*cos(pitch))
 camera.rotation.x=-pitch
 set_root=Node3D.new()
 viewport.add_child(set_root)
 var pal=_palette()
 _wood(span)
 _backdrop(span,pal)
 models.clear()
 trays.clear()
 angles.clear()
 for i in 3:
  var stand=Node3D.new()
  set_root.add_child(stand)
  stand.position.x=(i-1)*span/3.
  _plinth(stand,pal)
  var pivot=Node3D.new()
  stand.add_child(pivot)
  pivot.position.y=TOP
  # All current handheld props and food meshes are grounded at zero, front +Z.
  g.model(options[i],pivot,Vector3.ZERO,2.58)
  models.append(pivot)
  angles.append([.16,-.06,-.18][i])

func _header(g,left,right):
 var width=right-left
 var id=g.Life.KEY.find(place)
 var location=g.Life.ZH[id] if id>=0 else "Maple Bay"
 g.ui.draw_rect(g.rect(0,0,g.view.x,HEADER),g.CREAM)
 g.pic("compass",left+21,31,38)
 g.txt(location+"  ·  Listen & Find",left+49,30,21,g.INK,0,width-400)
 for i in 3:
  g.button(right-344+96*i,9,88,44,["Hints","Text","Audio"][i],CMD+MODES[i],g.TEAL if mode==MODES[i] else g.PAPER,"",16)
 g.close_btn(right-43,10)
 g.card(g.rect(left,61,width,65),g.NAVY,16,3)
 g.button(left+9,69,51,49,"",CMD+"listen",g.GOLD,"sound")
 if mode=="audio":
  var cx=(left+right)*.5
  for k in 17:
   var jump=elapsed-feedback_time
   var h=5.+(18. if jump<3. else 6.)*absf(sin(elapsed*(8. if jump<3. else 1.6)+k*.7))
   g.card(g.rect(cx-156+k*6,94-h*.5,3,h),g.GOLD,2,0)
  g.txt("Listen to the clue and find the object.",cx-35,93,18,g.CREAM)
 else:
  g.txt(clue[0],left+76,81 if mode=="cn" else 93,21,g.PAPER,0,width-94)
  if mode=="cn":g.txt(clue[1],left+76,108,16,g.MINT,0,width-94)

func _sparkles(g,center):
 for i in 7:
  var t=elapsed*2.3+i*2.1
  var a=TAU*i/7.-PI*.5
  var p=center+Vector2(103*cos(a),76*sin(a))+Vector2(4*cos(t),7*sin(t))
  var r=6.+3.5*sin(t)
  var outline=PackedVector2Array()
  for j in 8:
   var d=Vector2.from_angle(PI*.25*j)
   outline.append(p+d*(r if j%2==0 else r*.34))
  g.ui.draw_colored_polygon(outline,g.PAPER if i%2 else g.GOLD)

func _tags(g):
 for i in 3:
  var box=_bounds(i)
  var x=box.get_center().x
  var y=stage_box.end.y-25
  var chosen=i==result
  var bg=g.NAVY
  if chosen:bg=g.TEAL if solved else g.CORAL
  elif slot==i:bg=g.TEAL
  g.card(g.rect(x-42,y-18,84,36),bg,14,3,g.GOLD if chosen and solved else g.CREAM,2)
  var value=LETTERS[i]+("  ✓" if solved else "  ×") if chosen else LETTERS[i]
  g.txt(value,x,y-1,19,g.PAPER,1,74)
  if chosen and solved:_sparkles(g,Vector2(x,stage_box.get_center().y-15))
  if not solved:g.hit(box,CMD+"pick"+str(i))

func _footer(g,left,right):
 var y=stage_box.end.y
 g.ui.draw_rect(g.rect(0,y,g.view.x,FOOT),g.CREAM)
 if result<0:
  g.txt("Tap an item to answer. Drag sideways to rotate.",left+4,y+33,18,g.SLATE,0,right-left-240)
  g.button(right-188,y+10,188,48,"Rotate",CMD+"spin",g.PAPER,"compass",17)
  return
 var pair=label(options[result])
 g.button(left,y+10,52,48,"",CMD+"word",g.MINT,"sound")
 g.txt(pair[0]+"  ·  "+pair[1],left+67,y+33,21,g.INK,0,342)
 if solved:
  g.txt("Found it!",right-200,y+33,19,g.TEAL,2,178)
  g.button(right-179,y+9,179,50,"Keep item",CMD+"done",g.GOLD,"keyring")
 else:
  g.txt("Try again. Listen for key words.",right-179,y+33,17,g.CORAL,2,right-left-602)
  g.button(right-160,y+10,160,48,"Replay clue",CMD+"listen",g.PAPER,"sound",16)

func paint(g):
 if not is_instance_valid(viewport):return
 g.origin=Vector2.ZERO
 var left=g.margin
 var right=g.view.x-g.margin
 g.ui.draw_texture_rect(viewport.get_texture(),stage_box,false)
 _header(g,left,right)
 _tags(g)
 _footer(g,left,right)

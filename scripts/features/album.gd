extends RefCounted
# A postcard is reconstructed from its saved day, car and destination.
# Render one small scene at a time. No photos, camera access or encoded bitmaps in saves.
const Road=preload("res://scripts/features/drive_street.gd")
const PAGE="screen/album"
const CMD=PAGE+"/"
var stops
var models=[]
var pages=[]
var viewport
var page=0
var caption=true

func register(v):
 v.add_screen("album",draw,close,command)

func record(g,code):
 var s=g.sim.extension_state("outings")
 if not s.get("memories") is Dictionary:s.memories={}
 if not s.memories.has(code):
  var m=g.sim.extension_state("motors")
  s.memories[code]={"day":g.s.day,"car":m.active}
func open(g):
 var s=g.sim.extension_state("outings")
 pages=[]
 for code in s.completed:
  if stops.has(code) and code not in pages:pages.append(code)
 page=maxi(0,pages.size()-1)
 caption=g.s.cn
 if pages.size()>0:compose(g,pages[page])
 g.display(PAGE)
func close(g):
 release()
 g.display("screen/motors")
func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
func data(g,code):
 var value=g.sim.extension_state("outings").get("memories",{}).get(code,{})
 return value if value is Dictionary else {}

func compose(g,code):
 release()
 var m=data(g,code)
 var place=stops[code].place
 viewport=SubViewport.new()
 viewport.size=Vector2i(756,570)
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 var environment=WorldEnvironment.new()
 environment.environment=Environment.new()
 environment.environment.background_mode=Environment.BG_COLOR
 environment.environment.background_color=Color("8dd8f0")
 environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color=Color("fff6f1")
 environment.environment.ambient_light_energy=.68
 viewport.add_child(environment)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-48,28,0)
 light.light_color=Color("fff4e5")
 light.light_energy=.85
 light.shadow_enabled=true
 light.directional_shadow_max_distance=25
 viewport.add_child(light)
 var scene=Node3D.new()
 viewport.add_child(scene)
 var ground=MeshInstance3D.new()
 ground.mesh=BoxMesh.new()
 ground.mesh.size=Vector3(22,.2,16)
 var material=StandardMaterial3D.new()
 material.albedo_color=Color("efcca0")
 ground.mesh.material=material
 ground.position=Vector3(0,-.1,2)
 scene.add_child(ground)
 g.model(place,scene,Vector3(-.28,0,-1.1),.83)
 for sign_ in [-1,1]:
  g.model("tree"+str(posmod(g.Life.KEY.find(place)+sign_,5)),scene,Vector3(sign_*3.86,.02,.95),.96)
  g.model("hedge",scene,Vector3(sign_*3.35,.01,1.68),.73)
 var model=m.get("car","auto1")
 if model not in models:model=models.front()
 Road.private_car(g,scene,model,Vector3(1.44,.04,2.57),.87,-.22)
 var adult=g.person(0,scene)
 adult.node.position=Vector3(-1.04,.02,3.92)
 adult.node.rotation.y=.24
 var child=g.person(16,scene)
 child.node.position=Vector3(-.02,.02,4.12)
 child.node.rotation.y=-.12
 adult.parts[1].rotation.z=-2.38
 child.parts[2].rotation.z=2.45
 var camera=Camera3D.new()
 viewport.add_child(camera)
 camera.position=Vector3(.96,2.02,8.04)
 camera.fov=47
 camera.look_at(Vector3(-.13,1.69,3.4))
 camera.current=true
func command(g,op):
 if pages.is_empty():return
 var item=stops[pages[page]]
 match op:
  "next","prev":
   page=posmod(page+(1 if op=="next" else -1),pages.size())
   compose(g,pages[page])
  "listen":g.speak(item.diary)
  "ruby":g.speak(item.question[0])
  "alex":g.speak(item.reply[1])
  "cn":caption=not caption
func draw(g):
 if pages.is_empty():
  g.panel(608,300,"Family album","book")
  g.txt("Take your first photo with Ruby.",304,129,22,g.TEAL,1)
  g.txt("Choose Family Drive at the garage. Reply when you arrive.",304,175,16,g.SLATE,1)
  g.button(24,221,560,54,"Garage","back",g.GOLD)
  return
 g.panel(864,457,"Family album   ·   %d / %d"%[pages.size(),stops.size()],"book")
 g.button(654,14,122,44,"Hints "+("On" if caption else "Off"),CMD+"cn",g.PAPER,"",16)
 postcard(g,pages[page],CMD)
 g.button(22,381,190,54,"Previous",CMD+"prev" if pages.size()>1 else "",g.PAPER)
 g.txt("%d / %d"%[page+1,pages.size()],258,408,17,g.TEAL,1)
 g.button(307,381,190,54,"Next",CMD+"next" if pages.size()>1 else "",g.PAPER)
 g.button(511,381,331,54,"Garage","back",g.GOLD)
func postcard(g,code,cmd):
 var item=stops[code]
 var place=g.Life.KEY.find(item.place)
 var day=int(data(g,code).get("day",g.s.day))
 g.card(g.rect(21,72,351,290),g.PAPER,14,3)
 if is_instance_valid(viewport):g.ui.draw_texture_rect(viewport.get_texture(),g.rect(31,82,331,248),false)
 g.txt(g.Life.EN[place],197,345,16,g.INK,1,325)
 g.card(g.rect(388,72,454,290),g.PAPER,15,2)
 for j in 2:
  var y=95+j*89
  var line=item.question if j==0 else [item.reply[1],item.reply[0]]
  g.txt("RUBY" if j==0 else "ALEX",405,y,14,g.TEAL)
  g.raw_txt(line[0],405,y+27,19,g.INK,0,357)
  if caption:g.txt(line[1],405,y+56,15,g.SLATE,0,355)
  g.button(777,y+4,49,46,"",cmd+("ruby" if j==0 else "alex"),g.MINT,"sound")
 g.card(g.rect(400,269,430,81),g.NAVY,11,0)
 g.txt("DAY %d    /    MAPLE BAY"%day,414,290,14,g.GOLD)
 g.txt(item.diary,414,322,17,g.WHITE,0,350)
 g.button(774,286,47,46,"",cmd+"listen",g.GOLD,"sound")

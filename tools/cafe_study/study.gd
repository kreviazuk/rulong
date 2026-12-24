extends SceneTree
# Street look development. The study runs from the editor-only tools directory.
const HERE="res://tools/cafe_study/"
const OUT="res://output/cafe_study/"
const VIEWS=[
 ["front",Vector3(-.16,2.29,.38),.217,.223,11.97,38.5,1.],
 ["walk",Vector3(-.28,1.94,.55),-.598,.085,8.16,44.,.84],
 ["garden",Vector3(-1.85,1.01,1.13),-.61,.234,4.03,36.,1.1],
 ["town",Vector3(.45,2.21,1.43),.358,.51,13.6,42.,1.],
 ["east",Vector3(.66,1.75,.69),.655,.129,9.64,42.,.91],
 ["leaf",Vector3(-3.9,.425,.62),-.89,.089,1.95,41.,.83]
]
var g
var textures={}
var materials={}
var models={}
var sample=true
var focus
var yaw
var pitch
var distance
var fov
var iris
var preset=0
var gallery
var post
var cached=[]
var actors=[]
var tree_roots=[]
var use_lens=true
var sample_layer
var ready_for_input=false

class Controller extends Node:
 var study
 var pressed=false
 func _input(e):
  if not study.ready_for_input:return
  if e is InputEventKey and e.pressed and not e.echo:
   match e.keycode:
    KEY_ESCAPE:study.quit()
    KEY_SPACE:study.style(not study.sample)
    KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:study.choose(e.keycode-KEY_1)
    KEY_LEFT:study.choose(posmod(study.preset-1,study.VIEWS.size()))
    KEY_RIGHT:study.choose((study.preset+1)%study.VIEWS.size())
    KEY_R:study.choose(study.preset)
    KEY_F:
     study.use_lens=not study.use_lens
     study.view()
  if e is InputEventMouseButton:
   if e.button_index==MOUSE_BUTTON_LEFT:pressed=e.pressed
   if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    study.distance=clampf(study.distance*(.936 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.067),1.45,15.)
    study.view()
  if e is InputEventMouseMotion and pressed:
   study.yaw=clampf(study.yaw-e.relative.x*.004,-1.24,1.24)
   study.pitch=clampf(study.pitch+e.relative.y*.003,-.085,.8)
   study.view()
 func _process(delta):
  if study.ready_for_input:
   var travel=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
   if travel.length_squared()>0.:
    study.focus.x=clampf(study.focus.x+travel.x*delta*2.1,-4.,4.)
    study.focus.z=clampf(study.focus.z+travel.y*delta*2.1,-.6,3.65)
    study.view()
   study.g.horizon.follow(study.g.cam,study.pitch,delta)

func _init():run.call_deferred()

func material(key):
 if materials.has(key):return materials[key]
 var path=HERE+key+".gdshader"
 var m=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code=FileAccess.get_file_as_string(path)
 m.shader=shader
 if "sampler2D grain" in shader.code:m.set_shader_parameter("grain",textures.grain)
 materials[key]=m
 return m

func coat(obj,mat,remember=false):
 if obj is MeshInstance3D:
  if remember:cached.append([obj,obj.material_override,mat])
  obj.material_override=mat
 for mesh in obj.find_children("*","MeshInstance3D",true,false):
  if remember:cached.append([mesh,mesh.material_override,mat])
  mesh.material_override=mat

func add_model(key,kind,pos,angle=0.,size=1.):
 if not models.has(key):
  var doc=GLTFDocument.new()
  var state=GLTFState.new()
  var file=HERE+key+".glb"
  if not FileAccess.file_exists(file):
   printerr("Missing ",key)
   quit(1)
   return null
  var err=doc.append_from_file(ProjectSettings.globalize_path(file),state)
  if err!=OK:
   printerr("GLB import error ",key)
   quit(1)
   return null
  var template=doc.generate_scene(state)
  coat(template,material(kind))
  models[key]=template
 var item=models[key].duplicate()
 sample_layer.add_child(item)
 item.name=key+str(sample_layer.get_child_count())
 item.position=pos
 item.rotation.y=angle
 item.scale=Vector3.ONE*size
 return item

# Keep the original rig, clothing, colours and UV-independent face details.
# Blend adjacent normals on curves. Separate normals survive on hard creases.
func soften(actor):
 for mesh in actor.rig.find_children("*","MeshInstance3D",true,false):
  if not mesh.mesh is ArrayMesh:continue
  var src=mesh.mesh
  var updated=ArrayMesh.new()
  for i in src.get_surface_count():
   var arr=src.surface_get_arrays(i)
   var points=arr[Mesh.ARRAY_VERTEX]
   var normals=arr[Mesh.ARRAY_NORMAL]
   var groups={}
   for j in points.size():
    var key=Vector3i((points[j]*2000.).round())
    groups.get_or_add(key,[]).append(j)
   var smooth=normals.duplicate()
   for refs in groups.values():
    if refs.size()==1:continue
    for j in refs:
     var n=normals[j]
     var sum=Vector3.ZERO
     for k in refs:
      if n.dot(normals[k])>.47:sum+=normals[k]
     smooth[j]=n.lerp(sum.normalized(),.96).normalized()
   arr[Mesh.ARRAY_NORMAL]=smooth
   updated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
   updated.surface_set_material(i,src.surface_get_material(i))
  actors.append([mesh,src,updated])

func build():
 var img=Image.create_from_data(512,512,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(HERE+"grain.rgb"))
 img.generate_mipmaps()
 textures.grain=ImageTexture.create_from_image(img)
 sample_layer=Node3D.new()
 g.world.add_child(sample_layer)
 var historic=material("detail").duplicate()
 historic.set_shader_parameter("pastel",.94)
 var skin=material("detail").duplicate()
 skin.set_shader_parameter("person",1.)
 for person in [g.hero]+g.residents+g.visitors:
  coat(person.rig,skin,true)
  if person.id in [0,1,16]:soften(person)
 for candidate in g.occluders:
  if not g.signs.has(candidate):tree_roots.append(candidate[0])
 for i in g.signs.size():
  if i!=0:coat(g.signs[i][0],historic,true)
 add_model("lane","lane",Vector3.ZERO)
 material("lane").set_shader_parameter("alex",g.two(g.hero.node.position))
 material("lane").set_shader_parameter("ruby",g.two(g.visitors[0].node.position))
 add_model("border","detail",Vector3.ZERO)
 add_model("shop","shop",Vector3(0,.066,-2.))
 for s in [-1,1]:
  add_model("planter","flora",Vector3(s*1.86,.681,.235),0.,.985)
  for j in 3:
   var x=[4.23,7.32,15.69][j]*s
   add_model("verge","flora",Vector3(x,.205,-1.08),0. if s>0 else PI,.94)
   var z=[-.42,-1.7,-.41][j]
   add_model("tree_a" if (j==1)==(s==1) else "tree_b","flora",Vector3(x,.12,z),s*.72+j,.94+.166*j+.1*s)
  for k in 2:
   add_model("tree_b" if k else "tree_a","flora",Vector3(s*(3.15+k*5.54),.0,-5.65),s*1.87+k,1.26+.21*k)
  add_model("lamp","detail",Vector3(s*(4.52 if s==1 else 3.87),.076,3.38),s*.22,1.02)
  add_model("planter","flora",Vector3(s*4.45,.086,3.51),0.,.61)
  add_model("verge","flora",Vector3(s*7.27,.06,1.74),s*PI*.021,.84)
  add_model("tree_b" if s>0 else "tree_a","flora",Vector3(s*7.32,.055,2.14),s*.69,1.25)
  add_model("bistro","detail",Vector3(s*2.21,.076,1.15),s*.182,.97)
  add_model("lamp","detail",Vector3(s*12.78,.065,3.45))
 # Different scales and species break up the straight street grid.
 add_model("menu","detail",Vector3(-1.0,.076,1.2),.32,.95)
 var ride=g.model("bicycle",sample_layer,Vector3(3.43,.087,2.91),1.05,-1.71)
 for z in [-.46,.55]:g.model("wheel",ride,Vector3(0,.266,z))
 ride.rotation.z=-.12
 coat(ride,material("detail"))
 post=MeshInstance3D.new()
 post.mesh=QuadMesh.new()
 post.mesh.size=Vector2(2.,2.)
 post.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 post.extra_cull_margin=200.
 post.material_override=material("lens")
 post.material_override.render_priority=126
 sample_layer.add_child(post)
 post.position.z=-.25
 for key in models:models[key].free()
 models.clear()

func style(on):
 sample=on
 sample_layer.visible=on
 for actor in actors:actor[0].mesh=actor[2] if on else actor[1]
 for line in cached:line[0].material_override=line[2] if on else line[1]
 g.lighting()
 g.key_light.directional_shadow_max_distance=46.
 g.key_light.shadow_normal_bias=1.35
 g.key_light.shadow_bias=.18
 if on:
  g.key_light.rotation_degrees=Vector3(-41.5,48.,0.)
  g.key_light.light_color=Color("ffefd3")
  g.key_light.light_energy=.545
  g.key_light.shadow_opacity=.89
  g.key_light.directional_shadow_max_distance=26.
  g.key_light.shadow_normal_bias=1.54
  g.key_light.shadow_bias=.24
  g.env.ambient_light_color=Color("d0e1ff")
  g.env.ambient_light_energy=.452
 view()

func choose(i):
 preset=i
 var params=VIEWS[i]
 focus=params[1]
 yaw=params[2]
 pitch=params[3]
 distance=params[4]
 fov=params[5]
 iris=params[6]
 view()

func view():
 g.cam.position=focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
 g.cam.position.y=maxf(.27,g.cam.position.y)
 g.cam.position.z=maxf(focus.z+.06,maxf(.84,g.cam.position.z))
 g.cam.look_at(focus)
 g.cam.fov=fov
 g.horizon.follow(g.cam,pitch,0.)
 post.visible=use_lens
 post.material_override.set_shader_parameter("focus_m",g.cam.position.distance_to(focus)-smoothstep(2.2,5.,distance)*.61)
 post.material_override.set_shader_parameter("aperture",iris)
 var holder=g.cam.position
 for item in g.occluders:
  var node=item[0]
  node.visible=not item[1].intersects_segment(holder,focus)
  if sample and absf(node.position.z)<12. and node in tree_roots:node.visible=false
 g.signs[0][0].visible=not sample
 for node in g.foreground:
  var p=node.position
  node.visible=not (sample and p.z>-5.5 and p.z<3.8 and absf(p.x)<17.)
  if (node.transform*g.foreground[node]).grow(.17).intersects_segment(holder,focus):node.visible=false
 for n in g.traffic:
  n[0].visible=absf(n[0].position.z-6.)>1.5
 for node in sample_layer.get_children():
  if node==post:continue
  var reach=holder.distance_to(node.position)
  node.visible=reach>1.15
  if node.name.begins_with("lamp") and (reach<4.2 or node.position.distance_to(Vector3(holder.x,0.,holder.z))<3.5):node.visible=false
 if not gallery:
  root.title="枫叶湾   /   "+("街景样板" if sample else "原版街景")+"      "+str(preset+1)+" / "+str(VIEWS.size())+"     ·     拖动环视     滚轮缩放     ← → 机位     空格对比     R 复位"

func locate(actor,p,a):
 actor.node.position=p
 actor.aim=a
 actor.node.rotation.y=a
 actor.node.visible=true

func capture(label):
 for k in 3:
  await process_frame
  RenderingServer.force_draw(false)
 var img=root.get_texture().get_image()
 var path=OUT+label+".png"
 if img.save_png(path)!=OK or img.save_webp(OUT+label+".webp",true,.94)!=OK:
  printerr("Failed to save ",label)
  quit(1)
  return
 print("Captured ",path," ",img.get_size())

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags:
  quit(2)
  return
 gallery="--capture" in flags
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.ui.hide()
 g.s.pace=false
 g.s.time=570.
 if g.sim.local:
  quit(2)
  return
 root.msaa_3d=Viewport.MSAA_4X
 for actor in g.residents+g.visitors:
  if absf(actor.node.position.x)<5.7 and absf(actor.node.position.z)<5.:actor.node.visible=false
 locate(g.hero,Vector3(1.04,.079,2.76),-2.81)
 locate(g.visitors[0],Vector3(.065,.078,2.46),-3.02)
 locate(g.residents.filter(func(actor):return actor.id==1)[0],Vector3(-.19,.241,.243),.29)
 build()
 choose(0)
 style(true)
 print("Shaded actors / original meshes: ",actors.size()," foliage replaced ",tree_roots.size())
 var c=Controller.new()
 c.study=self
 root.add_child(c)
 if "--test-switch" in flags:
  ready_for_input=true
  var event=InputEventKey.new()
  event.pressed=true
  for code in [KEY_LEFT,KEY_F,KEY_SPACE,KEY_RIGHT,KEY_SPACE,KEY_F,KEY_R]:
   event.keycode=code
   c._input(event)
   await process_frame
  if not sample or not use_lens or preset!=0 or not sample_layer.visible or not post.visible or g.sim.local:
   printerr("Sample switch failed")
   quit(1)
   return
  print("Sample viewer controls passed")
  quit()
  return
 if gallery:
  for i in VIEWS.size():
   if "--quick" in flags and i>1:break
   if "--only" in flags and i!=int(flags[flags.find("--only")+1]):continue
   choose(i)
   for variant in [false,true]:
    if not variant and "--new" in flags:continue
    style(variant)
    await capture(VIEWS[i][0]+("_new" if variant else "_old"))
  print("Street study completed")
  quit()
 else:ready_for_input=true

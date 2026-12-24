extends Node3D
# A small independent stage, and a second, one-shot display of the same meshes
# for the catalog. One vertex-coloured mesh per movable item keeps draw calls low.
const Plan=preload("res://scripts/features/decor_layout.gd")
const WHITE="fff7e5"
const BUTTER="ffe9ae"
const WOOD="a45e37"
const BARK="693f35"
const OAK="db9853"
const NAVY="244458"
const LEAF="398657"
const GREEN="7fbc4b"
const SKY="8cd5df"
const CORAL="ee6b55"
const PINK="ffb286"
const GOLD="ffba3c"
const BLUE="2c7d94"
const PURPLE="a46ba5"
const PALETTES={
 "honey":["ffe2aa","d49054","da7148","28847b","e9ac68","a5543a","ffcf82"],
 "ocean":["d2ede6","8dbaa4","319693","4281ac","cab88f","5a8c90","f1dba1"],
 "plum":["f7dfee","b887b4","a35e95","615e9f","d2a185","7c5075","ffce9c"]}
var c=[]
var mesh_cache={}
var shapes=[]
var mat=StandardMaterial3D.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var camera=Camera3D.new()
var shell
var grid
var mark
var pieces={}
var palette=""
var atlas
var gallery
var side=1
var contact_mat
var surface
var grid_valid=false

func stamp(kind,pos,scale_value,color,rot):
 var src=shapes[kind]
 var basis=Basis.from_euler(rot*PI/180.0)
 var transform_node=Transform3D(basis.scaled_local(scale_value),pos)
 var offset=vertices.size()
 vertices.append_array(transform_node*src[Mesh.ARRAY_VERTEX])
 var tone=Color(color)
 var col=tone.lerp(tone.srgb_to_linear(),.54).darkened(.055)
 var normal_basis=basis.scaled_local(Vector3.ONE/scale_value)
 for n in src[Mesh.ARRAY_NORMAL]:
  normals.append((normal_basis*n).normalized())
  colors.append(col)
 for idx in src[Mesh.ARRAY_INDEX]:indices.append(idx+offset)
func b(x,y,z,w,h,d,color,tilt=0,yaw=0,pitch=0):
 stamp(0,Vector3(x,y,z),Vector3(w,h,d),color,Vector3(pitch,yaw,tilt))
func tube(x,y,z,r,h,color,tilt=0,pitch=0):
 stamp(1,Vector3(x,y,z),Vector3(r,h,r),color,Vector3(pitch,0,tilt))
func oval(x,y,z,w,h,d,color,tilt=0,yaw=0,pitch=0):
 stamp(2,Vector3(x,y,z),Vector3(w,h,d),color,Vector3(pitch,yaw,tilt))
func tapered(x,y,z,r,h,color):
 stamp(3,Vector3(x,y,z),Vector3(r,h,r),color,Vector3.ZERO)
func _mesh():
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 mesh.surface_set_material(0,mat)
 vertices.clear()
 normals.clear()
 colors.clear()
 indices.clear()
 return mesh
func _primitives():
 mat.vertex_color_use_as_albedo=true
 mat.roughness=.91
 var cube=BoxMesh.new()
 cube.size=Vector3.ONE
 var cyl=CylinderMesh.new()
 cyl.radial_segments=12
 cyl.rings=0
 cyl.top_radius=1.
 cyl.bottom_radius=1.
 cyl.height=1.
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=9
 ball.rings=4
 var taper=cyl.duplicate()
 taper.top_radius=.70
 shapes=[cube.surface_get_arrays(0),cyl.surface_get_arrays(0),ball.surface_get_arrays(0),taper.surface_get_arrays(0)]

func _world(view):
 var node=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f9f3ee")
 env.ambient_light_energy=.55
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 node.environment=env
 view.add_child(node)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-56,33,0)
 sun.light_color=Color("fff0d4")
 sun.light_energy=.57
 if view==surface:
  sun.shadow_enabled=true
  sun.shadow_bias=.052
  sun.shadow_normal_bias=1.24
  sun.shadow_opacity=.42
  sun.directional_shadow_max_distance=42
  sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 view.add_child(sun)

func _viewport(host,size_px):
 var v=SubViewport.new()
 v.own_world_3d=true
 v.transparent_bg=true
 v.size=size_px
 v.msaa_3d=Viewport.MSAA_2X
 v.render_target_update_mode=SubViewport.UPDATE_ONCE
 host.add_child(v)
 return v

func build(host,view_size,theme):
 surface=_viewport(host,view_size)
 surface.add_child(self)
 atlas=_viewport(self,Vector2i(Plan.PAGE_SIZE,Plan.page_count())*Plan.ICON_PX)
 _world(surface)
 _world(atlas)
 _primitives()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 add_child(camera)
 camera.current=true
 frame()
 var lens=Camera3D.new()
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=Plan.page_count()
 lens.position=Vector3(0,0,9)
 atlas.add_child(lens)
 lens.current=true
 shell=MeshInstance3D.new()
 add_child(shell)
 grid=MeshInstance3D.new()
 grid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(grid)
 for i in 13:b(i,.012,4.5,.018,.007,9.,"fff4c0")
 for j in 10:b(6,.012,j,12,.007,.018,"fff4c0")
 grid.mesh=_mesh()
 grid.visible=false
 mark=MeshInstance3D.new()
 mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mark)
 configure(theme)

func frame():
 camera.size=maxf(13.0,15.0*surface.size.y/surface.size.x)
 var target=Vector3(6,1.7,4.27)
 camera.position=target+Vector3(5.5*side,14.2,24)
 camera.look_at(target)
 surface.render_target_update_mode=SubViewport.UPDATE_ONCE

func _contact_shadow(item,id):
 if id=="rug":return
 if not contact_mat:
  var gradient=Gradient.new()
  gradient.offsets=PackedFloat32Array([0.,.38,.64,.95,1.])
  gradient.colors=PackedColorArray([Color(.21,.12,.08,.36),Color(.21,.12,.08,.29),Color(.22,.13,.08,.19),Color(.24,.17,.10,0.),Color.TRANSPARENT])
  var map=GradientTexture2D.new()
  map.gradient=gradient
  map.width=96
  map.height=96
  map.fill=GradientTexture2D.FILL_RADIAL
  map.fill_from=Vector2(.5,.5)
  map.fill_to=Vector2(.99,.5)
  contact_mat=StandardMaterial3D.new()
  contact_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  contact_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  contact_mat.albedo_texture=map
 var patch=MeshInstance3D.new()
 patch.mesh=PlaneMesh.new()
 patch.mesh.size=Vector2(Plan.size_for(id,0))*1.41
 patch.mesh.material=contact_mat
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 patch.position=Vector3(-.079,-.002,-.05)
 item.add_child(patch)
func configure(theme):
 if palette==theme:return
 palette=theme
 c=PALETTES[theme]
 _studio()
 shell.mesh=_mesh()
 if is_instance_valid(gallery):
  gallery.visible=false
  gallery.queue_free()
 gallery=Node3D.new()
 atlas.add_child(gallery)
 mesh_cache.clear()
 for i in Plan.FURNITURE.size():
  var id=Plan.FURNITURE.keys()[i]
  _furniture(id)
  var mesh=_mesh()
  mesh_cache[id]=mesh
  var stand=Node3D.new()
  gallery.add_child(stand)
  var center=Plan.icon_rect(i).get_center()-Vector2(atlas.size)*.5
  stand.position=Vector3(center.x,-center.y,0)/Plan.ICON_PX
  stand.rotation_degrees=Vector3(23,-22,0)
  var icon=MeshInstance3D.new()
  icon.mesh=mesh
  stand.add_child(icon)
  var bounds=mesh.get_aabb()
  var factor=.87/maxf(bounds.size.x+.38*bounds.size.z,bounds.size.y+.47*bounds.size.z)
  icon.scale=Vector3.ONE*factor
  icon.position=-bounds.get_center()*factor
  if id not in pieces:
   var inst=MeshInstance3D.new()
   add_child(inst)
   pieces[id]=inst
   _contact_shadow(inst,id)
  pieces[id].mesh=mesh
 atlas.render_target_update_mode=SubViewport.UPDATE_ONCE

func outline(id,p,valid):
 var dim=Plan.size_for(id,p[2])
 var color="2bd3a7" if valid else "f03634"
 var x=dim.x*.5
 var z=dim.y*.5
 var y=.085
 for s in [-1,1]:
  b(s*(x-.043),y,0,.084,.044,dim.y,color)
  b(0,y,s*(z-.043),dim.x,.044,.084,color)
  for t in [-1,1]:tube(s*(x-.055),y,t*(z-.055),.076,.09,color)
 mark.mesh=_mesh()
 mark.position=Vector3(p[0]+x,0,p[1]+z)
 grid_valid=valid

func refresh(d,id="",p=[]):
 configure(d.theme)
 grid.visible=id!=""
 mark.visible=grid.visible
 for key in pieces:
  var n=pieces[key]
  n.visible=key==id or d.placed.has(key)
  if not n.visible:continue
  var pos=p if key==id else d.placed[key]
  var size_xy=Plan.size_for(key,pos[2])
  n.rotation.y=-pos[2]*PI*.5
  var h=0.022 if key=="rug" else .064
  if key==id:
   outline(key,p,Plan.clear(d.placed,id,p))
   if key!="rug":h+=.17
  n.position=Vector3(pos[0]+size_xy.x*.5,h,pos[1]+size_xy.y*.5)
 surface.render_target_update_mode=SubViewport.UPDATE_ONCE

func on_floor(pixel):
 var ray=camera.project_ray_origin(pixel)
 var hit=Plane(Vector3.UP,0).intersects_ray(ray,camera.project_ray_normal(pixel))
 if hit!=null:return Vector2(hit.x,hit.z)
 return Vector2(-1,-1)

func pick(pixel):
 var origin=camera.project_ray_origin(pixel)
 var dir=camera.project_ray_normal(pixel)
 var best=1e8
 var found=""
 for id in pieces:
  var n=pieces[id]
  if not n.visible:continue
  var box=n.transform*n.mesh.get_aabb()
  var hit=box.grow(.04).intersects_ray(origin,dir)
  if hit==null:continue
  var dist=hit.distance_to(origin)
  if dist<best:
   best=dist
   found=id
 return found

func _studio():
 # Cross-cut wooden slab, staggered floor planks and a mint rear wall.
 b(6,-.32,4.5,12.5,.45,9.5,c[5])
 b(6,-.108,4.5,12.31,.184,9.31,BARK)
 for z in 18:
  for k in 5:
   var x=maxf(0,3.*k-(z%3)*.91)
   var end=minf(12.,3.*k+3.-(z%3)*.91)
   if end-x<.05:continue
   var shade=Color(c[4]).darkened(.038*((z*5+k*3)%4))
   b((x+end)*.5,-.032,z*.5+.25,end-x-.015,.064,.487,shade)
 b(6,2,-.135,12.45,4,.24,c[0])
 b(6,.53,.002,12.04,1.06,.064,c[1])
 b(6,.12,.037,12.08,.22,.085,c[5])
 b(6,1.09,.037,12.1,.106,.102,WHITE)
 b(6,3.99,-.12,12.52,.195,.314,c[5])
 b(6,3.811,-.002,12.09,.128,.064,WHITE)
 for i in 22:b(.245+i*.549,.6,.053,.051,.82,.044,c[5])
 for s in [-1,1]:
  var x=6+s*6.12
  b(x,2,.97,.228,4,2.37,c[0])
  b(x,2.014,2.16,.261,4.046,.152,c[5])
  b(x,4,.955,.331,.191,2.55,c[5])
  b(x,.23,5.56,.198,.46,6.86,c[1])
  b(x,.473,5.564,.235,.1,7.07,c[5])
  b(x,.391,8.94,.224,.79,.233,c[5])
  b(x+s*.038,.09,4.49,.102,.181,9.1,WHITE)
 # Sunlit bay through a tall window. Paper-cut waves and sailboats.
 b(6,2.393,.029,3.96,2.465,.129,c[5])
 b(6,2.412,.105,3.75,2.28,.054,SKY)
 b(6,1.713,.15,3.65,.811,.044,"4cabbf")
 tube(6.666,2.953,.159,.298,.043,"ffe87b",0,90)
 for u in [4.748,5.256,7.432]:
  oval(u,2.143,.198,.384,.24,.07,"759e8c")
 for j in range(7):b(4.6+j*.42,1.59+(j%3)*.155,.186,.255,.025,.027,WHITE)
 for x in [5.29,7.07]:
  b(x,2.096,.213,.044,.581,.028,BARK)
  b(x+.085,2.184,.231,.187,.249,.019,WHITE,15)
  b(x-.026,1.906,.241,.512,.107,.011,c[2])
 for i in 4:b(4.185+1.21*i,2.417,.255,.073,2.337,.071,WHITE)
 b(6,2.612,.254,3.694,.075,.08,WHITE)
 b(6,1.218,.137,4.538,.149,.471,c[5])
 tube(6,3.66,.231,.061,4.859,c[5],90)
 for s in [-1,1]:
  for k in range(3):
   b(6+s*(2.081+k*.156),2.537,.213+.052*(k%2),.203,2.216,.1,c[3] if k!=1 else c[2],s*4)
  b(6+s*2.281,2.008,.278,.54,.105,.121,GOLD)
 # Framed print, clock and a tiny floating shelf.
 _print(1.82,2.556,.082,1.0)
 tube(10.18,2.88,.095,.679,.143,c[5],0,90)
 tube(10.18,2.88,.184,.562,.058,WHITE,0,90)
 for j in 12:
  var a=j*PI/6.
  b(10.18+.472*sin(a),2.88+.472*cos(a),.218,.034,.078,.018,c[5],-j*30)
 b(10.09,2.946,.24,.24,.049,.021,NAVY,-33)
 b(10.26,3.014,.255,.061,.394,.02,NAVY,-29)
 tube(10.18,2.88,.279,.046,.03,CORAL,0,90)
 b(10.17,1.55,.123,2.625,.122,.332,c[5])
 for i in 4:b(9.264+i*.148,1.818,.183,.117,.412+(i%2)*.117,.158,[c[2],c[3],OAK,BLUE][i])
 _plant(11.064,1.612,.21,.381)

func _print(x,y,z,s):
 b(x,y,z,2.071*s,1.518*s,.12*s,BARK)
 b(x,y,z+.071*s,1.936*s,1.382*s,.052*s,WHITE)
 b(x,y,z+.105*s,1.745*s,1.182*s,.034*s,PINK)
 tube(x+.382*s,y+.241*s,z+.166*s,.225*s,.042*s,GOLD,0,90)
 b(x-.236*s,y-.112*s,z+.168*s,.667*s,.666*s,.031*s,c[3],45)
 b(x+.32*s,y-.256*s,z+.2*s,.571*s,.568*s,.031*s,BLUE,45)
 b(x,y-.415*s,z+.228*s,1.742*s,.336*s,.029*s,c[3])

func _plant(x,y,z,s):
 tube(x,y+.253*s,z,.277*s,.508*s,c[2])
 tube(x,y+.473*s,z,.312*s,.134*s,WHITE)
 tube(x,y+.539*s,z,.242*s,.034*s,BARK)
 for j in 7:
  var a=j*TAU/7.
  var h=.8+.092*(j%3)
  oval(x+.18*s*sin(a),y+h*s,z+.18*s*cos(a),.118*s,.343*s,.109*s,LEAF if j%2 else GREEN,-sin(a)*37,0,cos(a)*39)
 oval(x,y+1.13*s,z,.123*s,.326*s,.11*s,"6dbd63",-5)

func _legs(w,d,h):
 for i in [-1,1]:
  for j in [-1,1]:b(w*i,h*.5,d*j,.111,h,.111,BARK)
func _books(x,y,z,n):
 for i in n:
  var h=.454+.044*(i%4)
  b(x+i*.137,y+h*.5,z,.125,h,.336,[NAVY,c[2],GOLD,c[3],WHITE][i%5])
  b(x+i*.137,y+.135,z+.176,.095,.044,.012,WHITE)
func _drawers(x,y,z,w):
 b(x,y,z,w,.393,.12,c[1])
 tube(x,y,z+.107,.069,.068,GOLD,0,90)
func _furniture(id):
 match id:
  "plant":_plant(0,0,0,.974)
  "chair":
   _legs(.308,.297,.575)
   b(0,.54,0,.86,.12,.821,WOOD)
   b(0,.632,0,.77,.091,.752,c[3])
   for s in [-1,1]:b(s*.312,.837,-.359,.101,.836,.115,WOOD)
   b(0,1.132,-.358,.86,.3,.12,c[3])
  "desk":
   _legs(1.314,.728,1.087)
   b(0,1.11,0,2.887,.139,1.698,WOOD)
   b(0,1.198,0,2.92,.068,1.719,OAK)
   b(-.901,.648,-.091,.865,.853,1.471,c[5])
   for j in 2:_drawers(-.901,.459+.417*j,.679,.782)
   b(0,1.262,-.074,1.005,.139,.693,BLUE)
   for s in [-1,1]:b(.223*s,1.354,-.074,.451,.081,.636,WHITE,s*7)
   _books(-1.242,1.233,-.452,4)
   tube(1.034,1.28,-.39,.245,.089,c[3])
   tube(1.034,1.662,-.39,.041,.815,BARK)
   tapered(1.034,2.031,-.39,.292,.399,GOLD)
  "rug":
   b(0,.01,0,3.864,.018,2.827,c[5])
   b(0,.022,0,3.818,.01,2.784,c[3])
   b(0,.029,0,3.56,.006,2.502,BUTTER)
   b(0,.035,0,3.452,.006,2.394,c[3])
   for j in range(-1,2):
    b(j*.878,.041,0,.602,.004,.602,BUTTER,0,45)
    b(j*.878,.045,0,.401,.004,.401,c[2],0,45)
   for s in [-1,1]:
    for j in range(-5,6):b(j*.273,.041,.842*s,.102,.003,.102,BUTTER,0,45)
    for j in range(-7,8):b(1.935*s,.018,j*.176,.114,.021,.082,BUTTER)
  "sofa","armchair":
   var w=3.891 if id=="sofa" else 1.91
   _legs(w*.412,.634,.326)
   b(0,.381,0,w,.361,1.642,c[5])
   b(0,1.04,-.661,w-.152,1.213,.378,c[2],0,0,-7)
   var n=3 if w>2.0 else 1
   var stride=(w-.626)/n
   for j in n:
    var x=(j-(n-1)*.5)*stride
    b(x,.683,.203,stride-.044,.309,1.281,c[2])
    b(x,1.231,-.392,stride-.041,.875,.275,c[2],0,0,-13)
    tube(x,1.191,-.214,.046,.034,c[5],0,90)
   for s in [-1,1]:
    b((w*.5-.17)*s,.769,.021,.318,.794,1.739,c[2])
    if n==3:b(1.241*s,1.127,.004,.613,.613,.236,WHITE if s<0 else GOLD,-s*16,0,-14)
   if n==1:b(0,1.09,.022,.71,.491,.26,WHITE,6,0,-14)
  "bed":
   _legs(1.219,1.72,.403)
   b(0,.379,0,2.891,.32,3.897,c[5])
   b(0,.936,-1.837,2.901,1.222,.193,WOOD)
   b(0,.677,0,2.793,.349,3.65,WHITE)
   for s in [-1,1]:
    b(.611*s,.943,-1.146,1.082,.214,.768,WHITE,0,0,7)
    b(.611*s,.939,-1.356,1.109,.225,.072,BUTTER,0,0,7)
   b(0,.792,.591,2.86,.252,2.553,c[3])
   b(0,.939,-.459,2.874,.128,.441,c[2])
   for j in range(4):
    for k in range(3):b((j-1.5)*.656,.928,.122+k*.64,.203,.012,.203,BUTTER,0,45)
   b(0,.935,1.692,2.873,.035,.179,c[2])
  "lamp":
   tube(0,.066,0,.373,.131,NAVY)
   tube(0,1.332,0,.049,2.634,WOOD)
   tapered(0,2.403,0,.479,.624,GOLD)
   tube(0,2.097,0,.481,.053,WHITE)
   tube(0,2.714,0,.351,.035,WHITE)
   oval(0,2.787,0,.061,.09,.061,BARK)
  "bookshelf","wardrobe":
   var h=2.71
   b(0,h*.5,-.359,1.907,h,.113,c[5])
   for s in [-1,1]:b(s*.892,h*.5,0,.147,h,.884,WOOD)
   for j in [0,4]:b(0,.071+j*.651,0,1.965,.133,.939,OAK)
   if id=="bookshelf":
    for j in 4:
     if j:b(0,.066+j*.65,0,1.793,.093,.858,OAK)
     _books(-.733,.128+.653*j,.114,6+j)
     if j<2:_drawers(.479,.336+j*.63,.31,.513)
   else:
    for s in [-1,1]:
     b(s*.428,1.365,.401,.838,2.494,.133,c[1])
     b(s*.427,1.626,.481,.598,1.735,.061,OAK)
     tube(s*.135,1.255,.566,.071,.064,GOLD,0,90)
  "stand":
   _legs(.332,.338,.38)
   b(0,.569,0,.852,.683,.87,WOOD)
   b(0,.911,0,.956,.118,.937,OAK)
   _drawers(0,.564,.442,.697)
   tube(0,1.12,0,.071,.361,c[5])
   tapered(0,1.426,0,.294,.389,WHITE)
  "table":
   _legs(.776,.301,.542)
   b(0,.509,0,1.917,.145,.884,WOOD)
   b(0,.593,0,1.959,.069,.933,OAK)
   b(-.422,.673,0,.671,.092,.514,c[3],0,18)
   tube(.515,.749,-.038,.143,.25,WHITE)
   tube(.515,.876,-.038,.111,.01,BARK)
   tube(.661,.762,-.038,.07,.034,WHITE,0,90)
  "piano","tv":
   _legs(1.156,.312,.361)
   b(0,.576,0,2.87,.779,.835,c[5])
   b(0,.997,0,2.951,.114,.924,OAK)
   if id=="tv":
    for j in [-1,0,1]:_drawers(.912*j,.565,.427,.841)
    b(0,1.157,0,.18,.239,.105,NAVY)
    b(0,1.949,0,2.754,1.504,.126,NAVY)
    b(0,1.95,.072,2.586,1.346,.031,"376383")
    tube(.568,2.11,.107,.336,.011,GOLD,0,90)
    b(-.406,1.688,.122,.612,.611,.045,SKY,45)
    b(.113,1.658,.135,.452,.452,.042,c[3],45)
    b(0,1.433,.174,2.587,.336,.014,BLUE)
   else:
    b(0,1.401,-.177,2.861,.832,.527,BARK)
    b(0,1.815,-.169,2.962,.087,.622,WOOD)
    for i in 21:
     b((i-10)*.121,1.081,.269,.111,.083,.425,WHITE)
     if i%7 not in [2,6]:b((i-9.5)*.121,1.144,.169,.069,.07,.211,NAVY)
    for s in [-1,1]:b(s*.224,1.403,.107,.426,.488,.043,WHITE,0,0,-14)
  "tank":
   b(0,.488,0,1.792,.969,.848,c[5])
   for s in [-1,1]:_drawers(s*.446,.533,.429,.826)
   b(0,1.414,0,1.815,.971,.776,"44bfc6")
   for j in 2:b(0,1.003+j*.927,0,1.93,.138,.893,NAVY)
   for j in range(4):
    var x=-.594+j*.358
    var y=1.291+(j%2)*.271
    oval(x,y,.39,.172,.114,.075,GOLD if j%2 else CORAL)
    b(x+.181,y,.392,.113,.121,.043,PINK,45)
    tube(x-.081,y+.033,.454,.022,.021,NAVY,0,90)
   for j in 3:tube(.715,1.205+j*.223,.39,.052,.018,WHITE,0,90)
  "globe":
   tube(0,.058,0,.318,.116,NAVY)
   tube(0,.177,0,.093,.158,GOLD)
   tube(0,.647,0,.022,1.023,GOLD,-19)
   oval(0,.647,0,.412,.412,.412,BLUE)
   oval(-.127,.771,.303,.18,.122,.074,GREEN,-14,-25)
   oval(-.043,.579,.368,.093,.165,.047,LEAF,-12)
   oval(.22,.846,.244,.136,.079,.047,GREEN,-12,42,-25)
   oval(.258,.473,.233,.074,.057,.048,GREEN,-8,46,18)
   oval(0,1.012,0,.181,.044,.181,WHITE)
  "cart":
   for side in [-1,1]:
    for end in [-1,1]:
     tube(side*.616,.157,end*.336,.148,.089,NAVY,0,90)
     tube(side*.616,.157,end*.385,.061,.021,GOLD,0,90)
     b(side*.765,.758,end*.306,.071,1.027,.075,OAK)
    b(side*.765,1.254,0,.087,.088,.715,OAK)
   for shelf in 2:
    var y=.283+.676*shelf
    b(0,y,0,1.699,.097,.767,c[3])
    b(0,y+.095,.358,1.695,.122,.055,c[3])
    _books(-.662,y+.046,0,9-shelf*2)
    for side in [-1,1]:b(side*.804,y+.161,0,.067,.269,.729,c[3])
   b(.431,1.259,.004,.127,.541,.346,CORAL,19)
  "kitty":
   oval(0,.153,0,.461,.149,.403,c[3])
   oval(0,.438,0,.397,.316,.283,GOLD)
   for side in [-1,1]:
    b(side*.224,.681,0,.204,.21,.151,GOLD,45)
    b(side*.224,.688,.079,.123,.128,.022,PINK,45)
    b(side*.143,.484,.259,.109,.025,.04,NAVY,side*7)
    oval(side*.065,.404,.258,.097,.071,.047,BUTTER)
    oval(side*.214,.253,.184,.107,.083,.099,WHITE)
   oval(0,.434,.302,.044,.028,.027,CORAL)
   for stripe in [-1,0,1]:b(.078*stripe,.663,.205,.033,.103,.025,WOOD,stripe*9,0,-33)
  "bear":
   oval(0,.386,0,.241,.299,.214,WOOD)
   oval(0,.416,.131,.174,.221,.101,WHITE)
   oval(0,.759,0,.325,.295,.259,OAK)
   for s in [-1,1]:
    oval(.217*s,.941,0,.135,.137,.097,WOOD)
    oval(.193*s,.149,.129,.162,.152,.181,OAK)
    oval(.262*s,.417,.072,.108,.221,.121,OAK,28*s)
    oval(.121*s,.793,.238,.049,.047,.04,NAVY)
   oval(0,.692,.204,.178,.117,.098,WHITE)
   oval(0,.729,.312,.061,.045,.037,BARK)
   b(0,.506,.171,.289,.112,.111,CORAL)
  "canvas":
   for s in [-1,1]:b(.189*s,.784,0,.064,1.646,.124,WOOD,s*13)
   b(0,.72,-.16,.058,1.496,.073,BARK,0,0,11)
   _print(0,1.101,.106,.442)
   b(0,.716,.114,.937,.091,.277,OAK)
  "dresser":
   _legs(.704,.333,.329)
   b(0,.621,0,1.832,.823,.826,c[5])
   for i in 2:_drawers(0,.409+i*.389,.416,1.678)
   b(0,1.023,0,1.929,.101,.934,OAK)
   tube(0,1.769,-.282,.782,.131,WOOD,0,90)
   tube(0,1.769,-.197,.677,.045,SKY,0,90)
   b(.29,1.991,-.16,.076,.495,.018,WHITE,-29)
   _plant(-.612,1.068,.086,.367)

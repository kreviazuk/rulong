extends RefCounted

# A miniature room shared by the routines and their replays. The owner
# decides how to score a find; the room retains no progress between visits.
signal assisted(game)
const Builder=preload("res://scripts/features/decor_room.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const PAGE="screen/ruby_room"
const CMD=PAGE+"/"
const MODES=["cn","en","audio"]
const ITEMS={
 "bedroom":["socks","teddy","shoes","bag","pencil","book","hat"],
 "classroom":["pencil","book","bag","apple","ball","teddy","milk"],
 "lounge":["book","teddy","ball","apple","milk","shoes","hat"]}
const NAMES={
 "socks":["a pair of red socks","red socks"],"shoes":["a pair of shoes","a pair of shoes"],
 "teddy":["a teddy bear","a teddy bear"],"bag":["a backpack","a school bag"],
 "pencil":["a pencil","a pencil"],"book":["a book","a book"],
 "hat":["a yellow hat","a yellow cap"],"apple":["an apple","an apple"],
 "milk":["a carton of milk","a milk carton"],"ball":["a soccer ball","a soccer ball"]}
const TOP=86.
const BOTTOM=74.
const PITCH=.343
const WOOD="ce8047"
const DARK="834535"
const HONEY="ffbc67"
const WHITE="fff7dc"
const GOLD="ffb725"
const RED="ea3c39"
const INK="263951"
const TEAL="149283"
const BLUE="2779b6"
const MINT="89e6c0"
const PINK="ff8676"
var selected=""
var mode="cn"
var clean=true
var row={}
var finish=Callable()
var viewport
var stage
var ruby
var view=Vector2.ZERO
var inset=0.
var field=Rect2()
var width=10.
var scale_px=100.
var span=9.5
var clock=0.
var spoken_at=0.
var since=0.
var tip=false
var error=""
var objects={}
var props={}
var bounds={}
var soft_shadow
var face
var neon

func register(v):
 v.add_screen("ruby_room",paint,close,command)

func start(g,request,on_finish:Callable,language="cn"):
 _release()
 if not ITEMS.has(request.get("room")) or request.get("item") not in ITEMS[request.room]:
  if on_finish.is_valid():on_finish.call(g,false,false)
  return
 row=request.duplicate(true)
 finish=on_finish
 mode=language if language in MODES else "cn"
 clean=true
 selected=""
 clock=0.
 since=0.
 tip=false
 error=""
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 _build(g)
 g.display(PAGE)
 _listen(g,row.ask)

func _clear():
 objects.clear()
 bounds.clear()
 face=null
 neon=null
 ruby=null
 if is_instance_valid(stage):stage.free()
 stage=null

func _release():
 finish=Callable()
 _clear()
 if is_instance_valid(viewport):viewport.free()
 viewport=null

func _return(g,ok):
 if not is_instance_valid(viewport):return
 var cb=finish
 var perfect=ok and clean
 _release()
 if cb.is_valid():cb.call(g,ok,perfect)

func close(g):_return(g,false)

func _assist(g):
 if not clean:return
 clean=false
 assisted.emit(g)

func _listen(g,pair):
 spoken_at=clock
 g.say_english(pair[0])

func _picked():
 return ["I found "+NAMES[selected][0]+".","I have "+NAMES[selected][1]+"."]

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(viewport):return
 if op.begins_with("pick:"):
  var name=op.trim_prefix("pick:")
  if not objects.has(name):return
  selected=name
  since=clock
  error=""
  _listen(g,_picked())
  g.ui.queue_redraw()
  return
 match op:
  "listen":_listen(g,row.ask)
  "repeat":
   if error=="wrong" or tip:_listen(g,row.hint)
   elif selected!="":_listen(g,_picked())
  "cn","en","audio":
   mode=op
   if op=="audio":_listen(g,row.ask)
  "hint":
   _assist(g)
   tip=true
   error=""
   _listen(g,row.hint)
  "undo":
   selected=""
   error=""
  "submit":
   if selected=="":error="empty"
   elif selected==row.item:_return(g,true)
   else:
    _assist(g)
    error="wrong"
    _listen(g,row.hint)

# Collectible models use the same local origin in the room and in the
# close-up handover scene. Each model is a single vertex-coloured mesh.
func prop(item):
 if item not in NAMES:return null
 if props.has(item):return props[item]
 var b=Builder.new()
 b._primitives()
 match item:
  "socks":
   for s in [-1,1]:
    var x=s*.201-.056
    b.b(x,.358,0,.229,.492,.173,RED)
    b.oval(x+.045,.138,0,.17,.134,.107,RED)
    b.oval(x+.194,.104,0,.116,.102,.10,WHITE)
    b.oval(x+.101,.12,0,.135,.115,.112,RED)
    b.oval(x-.042,.123,0,.087,.098,.101,"ff8574")
    b.b(x,.595,0,.253,.105,.192,WHITE)
    for y in [.434,.498]:b.b(x,y,0,.231,.032,.176,WHITE)
  "teddy":
   var tan="bb682d"
   var light="e29b52"
   var sand="ffe1ab"
   b.oval(0,.289,0,.232,.262,.178,tan)
   b.oval(0,.301,.137,.143,.163,.056,sand)
   for s in [-1,1]:
    b.oval(.219*s,.675,0,.134,.135,.083,tan)
    b.oval(.219*s,.675,.055,.091,.092,.057,PINK)
    b.oval(.245*s,.321,.045,.089,.157,.097,light,37*s)
    b.oval(.163*s,.116,.114,.122,.119,.148,tan)
    b.oval(.163*s,.115,.229,.089,.08,.046,sand)
   b.oval(0,.569,.02,.281,.236,.218,light)
   for s in [-1,1]:
    b.oval(.126*s,.589,.221,.031,.042,.023,INK)
    b.oval(.123*s,.601,.242,.012,.013,.007,WHITE)
    b.oval(.168*s,.514,.193,.046,.021,.023,PINK)
    b.oval(.062*s,.38,.195,.073,.053,.022,"df273c",-20*s)
   b.oval(0,.386,.222,.038,.039,.021,RED)
   b.oval(0,.51,.229,.104,.079,.055,sand)
   b.oval(0,.537,.277,.041,.03,.017,DARK)
   b.b(0,.504,.282,.012,.045,.009,DARK)
  "shoes":
   for s in [-1,1]:
    var x=s*.229
    b.oval(x,.074,.009,.196,.082,.353,INK)
    b.oval(x,.125,.009,.195,.087,.349,WHITE)
    b.oval(x,.197,-.056,.177,.123,.278,BLUE)
    b.oval(x,.289,-.129,.167,.173,.18,TEAL)
    b.oval(x,.416,-.143,.148,.044,.143,MINT)
    b.oval(x,.437,-.145,.109,.027,.116,INK)
    b.oval(x,.179,.212,.173,.074,.13,GOLD)
    for i in 3:b.b(x,.282+i*.04,.169-i*.048,.169,.025,.043,WHITE,0,0,24)
  "bag":
   b.oval(0,.674,0,.142,.147,.037,INK)
   b.oval(0,.659,.017,.083,.097,.033,WHITE)
   for s in [-1,1]:
    b.oval(.247*s,.342,-.119,.091,.279,.10,TEAL)
    b.b(.318*s,.214,0,.095,.234,.23,PINK)
    b.b(.321*s,.323,0,.1,.04,.24,WHITE)
   b.b(0,.262,0,.598,.438,.299,"dd5741")
   b.oval(0,.425,0,.319,.305,.16,RED)
   b.oval(0,.477,.053,.311,.249,.165,"ff8164")
   b.b(0,.234,.169,.498,.295,.145,"086c7b")
   b.b(0,.248,.196,.49,.235,.141,TEAL)
   b.b(0,.319,.267,.471,.036,.013,WHITE)
   b.b(.141,.294,.279,.033,.068,.017,GOLD)
   b.tube(0,.532,.218,.078,.02,WHITE,0,90)
   b.b(0,.531,.235,.085,.085,.018,GOLD,45)
  "pencil":
   b.tube(0,.111,0,.107,.776,GOLD,90)
   b.tube(-.36,.111,0,.111,.096,"bfdbd9",90)
   b.tube(-.481,.111,0,.107,.153,"f87280",90)
   b.b(.068,.154,.091,.59,.033,.014,"e26326")
   for i in 10:
    b.tube(.394+i*.019,.111,0,.105-i*.009,.022,INK if i>6 else "ecb16d",90)
  "book":
   b.b(0,.314,0,.807,.604,.163,"203c84")
   b.b(.029,.331,.013,.743,.575,.143,WHITE)
   b.b(.003,.32,.101,.804,.602,.052,"2776c7")
   b.b(-.314,.319,.12,.035,.605,.022,"154889")
   b.b(.281,.057,.117,.073,.114,.017,RED)
   b.b(.026,.318,.134,.535,.397,.016,"194f8f")
   b.b(.026,.318,.144,.51,.377,.019,"2b8abc")
   b.tube(.036,.31,.166,.121,.021,"ffdc65",0,90)
   b.tube(.09,.35,.18,.1,.018,"2b8abc",0,90)
   for xy in [[-.106,.41],[.153,.244],[.095,.36]]:b.b(xy[0],xy[1],.173,.043,.043,.018,WHITE,45)
  "hat":
   b.oval(0,.084,0,.484,.083,.412,"d9801b")
   b.oval(0,.107,0,.496,.08,.426,"ffdc4d")
   b.oval(0,.226,0,.327,.285,.306,GOLD)
   b.tube(0,.21,0,.322,.083,"ee492c")
   b.tube(0,.27,0,.321,.035,"ffdd36")
   _flower(b,.16,.23,.283,.106,WHITE)
  "apple":
   b.b(.02,.618,.004,.058,.216,.053,DARK,-11)
   for s in [-1,1]:b.oval(s*.104,.32,0,.266,.319,.30,"dc2330")
   b.oval(-.112,.472,.249,.065,.104,.035,"ffd2bf",-26)
   b.oval(.166,.697,0,.173,.073,.068,"6cbd3e",28)
  "milk":
   b.b(0,.306,0,.457,.602,.349,WHITE)
   for s in [-1,1]:b.b(s*.11,.692,0,.32,.052,.351,BLUE,-s*41)
   b.b(0,.825,0,.037,.079,.35,"175e99")
   for y in [.054,.541]:b.b(0,y,0,.467,.086,.358,BLUE)
   b.b(0,.311,.18,.446,.246,.021,"a1dff0")
   b.tube(0,.317,.207,.121,.022,BLUE,0,90)
   b.oval(0,.309,.23,.057,.07,.018,WHITE)
   b.b(0,.355,.233,.063,.063,.018,WHITE,45)
   b.tube(.108,.716,0,.071,.07,RED,-48)
  "ball":
   var sphere=SphereMesh.new()
   sphere.radius=1.
   sphere.height=2.
   sphere.radial_segments=20
   sphere.rings=10
   b.shapes[2]=sphere.surface_get_arrays(0)
   b.oval(0,.354,0,.35,.35,.35,WHITE)
   # Twelve pentagonal patches at the vertices of a regular icosahedron.
   var patch=CylinderMesh.new()
   patch.radial_segments=5
   patch.rings=0
   patch.top_radius=1.
   patch.bottom_radius=1.
   patch.height=1.
   b.shapes[1]=patch.surface_get_arrays(0)
   for s in [-1,1]:
    for t in [-1,1]:
     var a=Vector3(1.618*s,t,0).normalized()
     for j in 3:
      a=Vector3(a.y,a.z,a.x)
      var p=Vector3.UP*.354+a*.325
      var rot=Basis(Quaternion(Vector3.UP,a)).get_euler()*180./PI
      b.stamp(1,p,Vector3(.128,.053,.128),INK,rot)
 props[item]=b._mesh()
 b.camera.free()
 b.free()
 return props[item]

func _flower(b,x,y,z,r,color):
 for i in 7:
  var a=i*TAU/7.
  b.oval(x+cos(a)*r*.62,y+sin(a)*r*.62,z,r*.473,r*.272,r*.226,color,i*360./7.)
 b.oval(x,y,z+r*.162,r*.405,r*.385,r*.242,GOLD)


func _build(g):
 _clear()
 view=g.view
 inset=g.margin
 field=Rect2(Vector2.ZERO,view) if g.s.get("compact",true) else Rect2(0,TOP,view.x,view.y-TOP-BOTTOM)
 scale_px=minf(field.size.y/3.4,(view.x-inset*2.)/9.36)
 span=(view.x-inset*2.)/scale_px
 width=view.x/scale_px
 viewport.size=Vector2i((field.size*clampf(1480./view.x,1.,1.42)).round())
 stage=Builder.new()
 viewport.add_child(stage)
 stage._primitives()
 stage.mat.albedo_color=Color(.97,.97,.993)
 var cam=stage.camera
 stage.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.near=.1
 cam.far=45.
 cam.size=field.size.y/scale_px
 cam.position=Vector3(0,14.*sin(PITCH),14.*cos(PITCH))
 cam.rotation.x=-PITCH
 cam.current=true
 var school=row.room=="classroom"
 var night=row.room=="lounge"
 _lights(night)
 _shell(school,night)
 _window((.131 if school else -.137)*span,night)
 if school:_school()
 elif night:_evening()
 else:_morning()
 _ruby(g,(-.024 if school else .039)*span)
 _sync()

func _lights(night):
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("efb580")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("dfd1fa" if night else "fff6fc")
 env.ambient_light_energy=.535 if night else .545
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 var sky=WorldEnvironment.new()
 sky.environment=env
 stage.add_child(sky)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-53,-27,0)
 key.light_color=Color("ffe1b0" if night else "fff2d1")
 key.light_energy=.47 if night else .52
 key.shadow_enabled=true
 key.shadow_bias=.05
 key.shadow_normal_bias=.87
 key.shadow_opacity=.355
 key.directional_shadow_max_distance=24.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 stage.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-25,138,0)
 rim.light_color=Color("baacff" if night else "9adeff")
 rim.light_energy=.38
 stage.add_child(rim)
 if night:
  var lamp=OmniLight3D.new()
  lamp.position=Vector3(span*.29,1.16,.84)
  lamp.omni_range=5.36
  lamp.light_energy=1.23
  lamp.light_color=Color("ffdb99")
  stage.add_child(lamp)

func _bake(pos=Vector3.ZERO,casts=true):
 var obj=MeshInstance3D.new()
 obj.mesh=stage._mesh()
 stage.add_child(obj)
 obj.position=pos
 if not casts:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return obj

func _shell(school,night):
 var c=["97d8cf","61bfae","e6a379","fcce88"]
 if night:c=["8677a9","674b76","b6724f","e3a868"]
 elif school:c=["ffdf95","459e81","d9ab75","fff1b1"]
 var floor_shades=["ebb078","edb17d","eca264","e8a771"]
 if night:floor_shades=["cd8965","c0774c","c67956","c47a4b"]
 # Staggered floorboards and beadboard wainscoting.
 stage.b(0,-.963,2,width+.2,.125,9.33,DARK)
 for i in 11:
  var z=-1.69+.75*i
  for j in 5:
   var x=(j-2)*width*.293+((i%3)-1)*.43
   stage.b(x,-.921,z,width*.293-.012,.08,.735,floor_shades[(i*5+j*3)%4])
   if (i+j)%2==1:
    stage.b(x+.33,-.879,z+.116,.8,.007,.023,c[3])
    stage.b(x+.48,-.878,z+.172,.44,.007,.022,c[2])
 stage.b(0,1.9,-2.13,width+.1,5.8,.2,c[0])
 for i in 41:
  var x=(i-20)*.415
  stage.b(x,1.5,-2.011,.034,4.18,.02,Color(c[0]).lightened(.19))
  stage.b(x,-.518,-1.988,.403,.73,.088,c[1])
 stage.b(0,-.76,-1.895,width+.1,.188,.135,WOOD)
 stage.b(0,-.141,-1.926,width+.1,.108,.145,c[3])
 stage.b(0,-.072,-1.93,width+.1,.063,.159,WHITE)
 for s in [-1,1]:
  var edge=s*(width*.5-.048)
  stage.b(edge,.48,-1.96,.162,3.74,.173,WOOD)
  stage.b(edge,.48,-1.85,.107,3.74,.057,HONEY)
 _bake(Vector3.ZERO,false)
 if not school:
  _picture(span*.129,.664,1.06,.99,night)
  _pennants(-span*.339,.27*span)
  _lantern(span*.36,.815,night)

 else:
  _pennants(span*.429,span*.126)
  _lantern(-span*.089,.817,false)
  _board(-span*.344)
  _clock(span*.296,.628)

func _picture(x,y,w,h,night):
 stage.b(0,0,0,w,h,.076,DARK)
 stage.b(0,0,.042,w-.039,h-.04,.046,HONEY)
 stage.b(0,0,.073,w-.14,h-.14,.027,WHITE)
 stage.b(0,0,.09,w-.21,h-.21,.015,"716099" if night else "86dddb")
 stage.tube(w*.131,h*.118,.104,h*.092,.027,GOLD,0,90)
 stage.b(0,-.17*h,.116,w-.21,.14*h,.02,"38878b")
 for side in [-1,1]:
  stage.oval(side*w*.093,-h*.14,.125,w*.151,.127*h,.032,TEAL if side==1 else "559787")
 stage.b(-.05*w,-.106*h,.151,.154*w,.206*h,.035,WHITE)
 stage.b(-.05*w,-.052*h,.172,.155*w,.045*h,.028,RED)
 stage.tube(-.05*w,.047*h,.145,.106*w,.039,RED,0,90)
 _bake(Vector3(x,y,-1.93),false)

func _pennants(x,w):
 var count=5 if w<2. else 9
 for i in count:
  var n=(float(i)/(count-1)-.5)*1.94
  var y=.309*n*n
  var px=x+n*w*.5
  stage.b(px,.898+y,-1.81,w*1.06/(count-1),.018,.028,WHITE,n*19)
  var tone=[PINK,WHITE,GOLD,TEAL,"f64957"][i%5]
  stage.b(px,.764+y,-1.783,.207,.207,.029,tone,45+n*14)
  stage.b(px,.848+y,-1.779,.29,.102,.038,tone,n*14)
 _bake(Vector3.ZERO,false)

func _clock(x,y):
 stage.tube(x,y,-1.929,.393,.102,DARK,0,90)
 stage.tube(x,y,-1.86,.361,.06,WHITE,0,90)
 for i in 12:
  var a=i*TAU/12.
  stage.b(x+.308*cos(a),y+.308*sin(a),-1.811,.026,.052,.026,INK,(i*30.)-90)
 stage.b(x+.03,y+.129,-1.782,.031,.27,.019,INK,-16)
 stage.b(x-.069,y-.028,-1.775,.036,.165,.021,INK,-66)
 stage.tube(x,y,-1.752,.045,.037,RED,0,90)
 _bake(Vector3.ZERO,false)

func _board(x):
 var w=span*.275
 stage.b(0,0,0,w,1.48,.11,WOOD)
 stage.b(0,0,.057,w-.136,1.31,.074,"235860")
 stage.b(0,-.725,.129,w+.126,.068,.24,HONEY)
 for i in 3:stage.b(.244*i,-.67,.146,.174,.045,.055,[WHITE,PINK,MINT][i])
 var chalk="fff7cd"
 for i in [-1,1]:
  stage.b(-.23*w+i*.119,.189,.11,.061,.67,.024,chalk,i*21)
 stage.b(-.23*w,.122,.119,.266,.053,.024,chalk)
 stage.b(-.061*w,.191,.147,.068,.633,.025,chalk)
 for i in [-1,1]:
  stage.b(-.027*w,.193+i*.148,.116,.201,.34,.02,chalk)
  stage.tube(-.027*w+.11,.193+i*.148,.117,.17,.032,chalk,0,90)
  stage.b(-.012*w,.193+i*.148,.143,.165,.208,.019,"235860")
  stage.tube(-.027*w+.11,.193+i*.148,.145,.106,.024,"235860",0,90)
 stage.tube(.29*w,.196,.116,.315,.033,chalk,0,90)
 stage.tube(.29*w,.196,.121,.256,.039,"235860",0,90)
 stage.b(.29*w+.269,.196,.151,.27,.228,.016,"235860")
 for i in 5:stage.b((i-2)*w*.146,-.318,.122,.172,.05,.012,MINT)
 _bake(Vector3(x,.402,-1.924),false)

func _lantern(x,y,night):
 stage.b(0,.851,0,.027,1.605,.027,DARK)
 stage.tube(0,.159,0,.092,.185,HONEY)
 stage.tapered(0,0,0,.38,.286,"ffb339" if night else "e45848")
 stage.tube(0,-.132,0,.379,.041,WHITE)
 stage.oval(0,-.153,0,.14,.112,.14,"ffe87c")
 _bake(Vector3(x,y,-1.39),false)
 if night:
  neon=OmniLight3D.new()
  neon.light_color=Color("ffdb94")
  neon.position=Vector3(x,y-.24,-1.14)
  neon.omni_range=2.69
  stage.add_child(neon)

func _window(x,night):
 var w=2.137
 var curtain="de6057" if row.room=="bedroom" else ("217d86" if not night else "665697")
 stage.b(0,.714,0,w+.23,1.921,.104,WOOD)
 stage.b(0,.714,.072,w+.12,1.859,.08,WHITE)
 stage.b(0,.722,.128,w-.039,1.756,.036,"445196" if night else "74dce5")
 for y in [.793,1.176]:
  stage.b(0,y,.158,w-.069,.374,.019,("4c57a6" if y>.9 else "6862ba") if night else ("67cae5" if y>.9 else "9aeaff"))
 for i in 7:
  var px=(i-3)*.27
  var y=.643+sin(i*2.371)*.29
  if night:stage.b(px,y,.191,.05,.05,.021,WHITE,45)
  else:stage.oval(px,y,.184,.17,.064,.018,WHITE)
 stage.tube(-.442,.817,.183,.163,.029,"fff0bc" if night else GOLD,0,90)
 for i in 4:
  stage.oval((i-1.5)*.405,.122,.222,.428,.184+(i%2)*.096,.036,["2b4869","203966"][i%2] if night else ["61ba77","368d77"][i%2])
 stage.b(0,.814,.269,.067,1.673,.059,WHITE)
 stage.b(0,.527,.267,w,.062,.051,WHITE)
 stage.b(0,-.039,.479,w+.239,.236,.699,WOOD)
 stage.b(0,.078,.477,w+.264,.052,.758,HONEY)
 for s in [-1,1]:
  for i in 3:
   stage.b(s*(.782+i*.114),.98,.36,.152,1.271,.118,Color(curtain).lightened(.13*(i%2)),s*12)
   stage.b(s*(.833+i*.099),.227,.362,.122,.465,.122,Color(curtain).lightened(.13*(i%2)),-s*15)
  stage.b(.89*s,.441,.377,.469,.092,.161,GOLD)
 _bake(Vector3(x,0,-1.972),false)


func _desk(x,z,top,w,clr):
 var h=top+.88
 _shade(x,-.868,z,w*1.22,1.764)
 for s in [-1,1]:
  for t in [-1,1]:
   stage.b(s*(w*.5-.122),h*.5-.88,t*.487,.099,h,.105,WOOD)
   stage.b(s*(w*.5-.122),-.758,t*.487,.109,.238,.117,clr)
 stage.b(0,top-.145,0,w-.114,.219,1.069,clr)
 stage.b(0,top-.052,0,w,.103,1.234,WOOD)
 stage.b(0,top-.022,0,w+.031,.055,1.249,HONEY)
 for side in [-1,1]:
  stage.b(side*(w*.234),top-.172,.552,w*.433,.122,.034,Color(clr).lightened(.096))
  stage.b(side*(w*.234),top-.158,.582,.186,.044,.045,WHITE)
 _bake(Vector3(x,0,z))

func _chair(x,z,clr):
 _shade(x,-.868,z,1.603,1.674)
 for i in [-1,1]:
  stage.b(i*.446,.082,-.463,.094,1.902,.095,DARK)
  stage.tube(i*.446,1.036,-.463,.077,.042,HONEY)
  stage.b(i*.446,-.462,.463,.096,.87,.095,WOOD)
 stage.b(0,.641,-.469,1.079,.51,.127,clr)
 stage.b(0,.932,-.469,1.123,.101,.135,HONEY)
 stage.b(0,-.119,0,1.114,.136,1.103,WOOD)
 stage.b(0,-.049,0,1.154,.102,1.117,clr)
 _bake(Vector3(x,0,z))

func _rug(x,z,color):
 for e in [[.018,1.12,1.232,WHITE],[.033,1.059,1.137,color],[.049,.974,1.,WHITE],[.063,.938,.961,color]]:
  stage.oval(0,e[0],0,e[1],.013,e[2],e[3])
 for s in [-1,1]:
  for i in 5:
   stage.b(s*.666,.076,.246*(i-2),.074,.018,.074,WHITE,0,45)
 _bake(Vector3(x,-.88,z),false)

func _morning():
 var x=-span*.34
 var w=span*.298
 for s in [-1,1]:
  for t in [-1,1]:
   stage.b(s*(w*.5-.137),-.517,.7*t,.141,.749,.15,WOOD)
   stage.tube(s*(w*.5-.137),-.782,.7*t,.094,.145,DARK)
  stage.b(s*(w*.5-.137),.091,-.701,.159,1.94,.178,WOOD)
  stage.oval(s*(w*.5-.137),1.043,-.701,.115,.124,.115,HONEY)
 stage.b(0,.477,-.729,w-.189,.922,.152,HONEY)
 stage.b(0,.477,-.638,w-.42,.808,.057,PINK)
 stage.b(0,-.068,0,w,.146,1.676,WOOD)
 stage.b(0,.039,0,w-.033,.163,1.654,WHITE)
 stage.b(w*.19,.171,.037,w*.613,.181,1.719,"248c9b")
 stage.b(w*.119,.266,.028,.115,.008,1.67,WHITE)
 for i in 6:
  var dx=(i%3-1)*.416+w*.258
  var z=(i/3-.5)*.745
  stage.b(dx,.266,z,.173,.012,.174,MINT,0,45)
 stage.b(-w*.109,.206,.041,.209,.158,1.723,MINT)
 # Tuck the striped quilt over the foot of the bed, clear of both socks.
 for i in 6:
  var px=w*(.184+i*.05)
  var edge=.27+.025*(i%2)
  stage.b(px,.218-edge*.5,.904,w*.05+.004,edge+.029,.048,"148694" if i%2 else "279fa1")
  stage.b(px,.218-edge,.923,w*.05+.003,.04,.034,MINT)
 for n in 8:
  stage.tube((n-3.5)*w*.107,.82,-.536,.023,.012,HONEY,0,90)
 stage.oval(-w*.306,.216,-.078,.414,.155,.643,WHITE,5)
 stage.oval(-w*.306,.179,-.078,.436,.121,.672,"f2dfbd",5)
 _bake(Vector3(x,0,-.148))
 _desk(span*.213,.137,.377,span*.204,"dd645b")
 _chair(span*.414,.365,TEAL)
 _rug(-span*.105,1.759,"f5a537")
 _shade(x,-.864,-.19,w*1.26,2.63)
 _put("socks",x+.09,-.859,.509,.865,-5)
 _put("teddy",x-.069,.139,.038,1.01,14)
 _put("hat",-span*.137,.107,-1.427,.94,-8)
 _put("pencil",span*.211,.382,.154,1.129,21)
 _put("book",span*.212,-.846,.616,.998,-9,-38)
 _put("bag",span*.414,.012,.406,.962,-12)
 _put("shoes",-span*.104,-.803,1.705,1.02,-16)

func _school():
 var x=-span*.346
 _desk(x,.082,.384,span*.227,TEAL)
 _put("pencil",x,.389,.15,1.23,-17)
 _put("bag",x,-.873,.55,1.,9)
 _chair(-span*.153,.292,"e67941")
 _put("book",-span*.153,.053,.455,.963,13,-31)
 _rug(span*.146,1.776,"3e91bf")
 _put("ball",span*.146,-.806,1.766,1.086,27,18)
 _put("apple",span*.131,.109,-1.427,.98,-16)
 x=span*.314
 var w=span*.156
 stage.b(0,-.369,.093,w-.12,.954,1.009,"248674")
 stage.b(0,.162,.093,w,.127,1.124,HONEY)
 for i in [-1,1]:
  stage.b(i*w*.226,-.321,.608,w*.425,.744,.077,"8dd4a1")
  stage.tube(i*.142,-.226,.675,.061,.073,WOOD,0,90)
  stage.b(i*w*.346,-.762,.051,.126,.224,.908,DARK)
 _bake(Vector3(x,0,0))
 _shade(x,-.868,.093,w*1.42,1.735)
 _put("teddy",x,.234,.131,1.119,-13)
 _put("milk",span*.445,-.873,.535,1.022,-20)

func _evening():
 var x=-span*.355
 var w=span*.263
 for s in [-1,1]:
  stage.b(s*(w*.5-.22),-.751,0,.15,.345,1.18,DARK)
 stage.b(0,-.393,0,w-.098,.427,1.366,"723755")
 stage.b(0,.232,-.603,w-.16,1.457,.246,"a3496f")
 for s in [-1,1]:
  stage.b(s*(w*.5-.127),-.122,0,.242,.758,1.418,"c34c72")
  stage.oval(s*(w*.5-.132),.26,0,.136,.137,.741,"fc90a1")
  stage.b(s*(w*.25-.066),.477,-.484,w*.49-.172,.807,.219,"e3677d",0,0,-9)
  stage.b(s*(w*.25-.075),-.102,.122,w*.49-.16,.224,1.158,"f08187")
  stage.tube(s*w*.183,.545,-.282,.048,.029,"b44337",0,90)
 stage.b(-w*.242,.381,-.017,.568,.618,.224,GOLD,10,0,-15)
 stage.b(-w*.242,.381,.119,.191,.19,.02,WHITE,45)
 stage.b(0,-.198,.699,w-.543,.037,.032,"ffd399")
 for i in 9:stage.b((i-4)*.174,-.333,.697,.063,.063,.038,PINK,45)
 _bake(Vector3(x,0,-.103))
 _shade(x,-.868,-.03,w*1.32,2.91)
 _put("book",x+.335,.065,.268,.946,-9,-31)
 _put("teddy",-span*.163,-.869,.298,1.09,18)
 _put("milk",-span*.137,.107,-1.424,.976,13)
 _rug(-span*.045,1.866,"8e76a7")
 _put("shoes",-span*.045,-.803,1.888,1.033,17)
 _desk(span*.213,.168,.317,span*.209,"488b8e")
 _put("ball",span*.214,-.874,.42,.929,-13,26)
 _put("apple",span*.214,.323,.168,1.01,-23)
 _chair(span*.411,.388,"be4d55")
 _put("hat",span*.411,.008,.432,.912,-6)

func _ruby(g,x):
 var z=.872
 stage.oval(0,.009,0,.309,.012,.238,"c57f52")
 _bake(Vector3(x,-.878,z),false)
 ruby=g.person(16,stage)
 g.style_ruby(ruby,1.118)
 ruby.node.position=Vector3(x,-.855,z)
 face=ShaderMaterial.new()
 var shading=Shader.new()
 shading.code=Actors.ACTION_SHADER
 face.shader=shading
 for mesh in ruby.parts[0].find_children("*","MeshInstance3D",true,false):mesh.material_override=face

func _shade(x,y,z,w,d):
 if soft_shadow==null:
  var fade=Gradient.new()
  fade.offsets=PackedFloat32Array([0.,.4,.64,.98])
  fade.colors=PackedColorArray([Color(.21,.095,.10,.46),Color(.24,.124,.08,.29),Color(.26,.14,.095,.16),Color(.32,.2,.11,0.)])
  var texture=GradientTexture2D.new()
  texture.gradient=fade
  texture.fill=GradientTexture2D.FILL_RADIAL
  texture.fill_from=Vector2(.5,.5)
  texture.fill_to=Vector2(1.,.5)
  soft_shadow=StandardMaterial3D.new()
  soft_shadow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  soft_shadow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  soft_shadow.albedo_texture=texture
 var patch=MeshInstance3D.new()
 patch.mesh=PlaneMesh.new()
 patch.mesh.size=Vector2(w,d)
 patch.mesh.material=soft_shadow
 patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 patch.position=Vector3(x-.048,y,z-.03)
 stage.add_child(patch)

func _project(v):
 return field.get_center()+scale_px*Vector2(v.x,v.z*sin(PITCH)-v.y*cos(PITCH))

func _put(item,x,y,z,size,yaw=0,pitch=0):
 var node=MeshInstance3D.new()
 node.mesh=prop(item)
 stage.add_child(node)
 node.position=Vector3(x,y,z)
 node.rotation_degrees=Vector3(pitch,yaw,0)
 node.scale=Vector3.ONE*size
 var box=node.mesh.get_aabb()
 var center=_project(node.transform*box.get_center())
 var shadow_box=node.transform*box
 _shade(x,y+.008,z,shadow_box.size.x*1.34,maxf(shadow_box.size.z*1.61,.449))
 var area=Rect2(center,Vector2.ZERO)
 for j in 8:area=area.expand(_project(node.transform*box.get_endpoint(j)))
 area=area.grow(5.)
 area.size=area.size.max(Vector2(71,62))
 area.position=center-area.size*.5
 bounds[item]=area.intersection(field)
 objects[item]={"node":node,"home":node.position,"yaw":node.rotation.y}

func _sync():
 var turn=sin(clock*1.7)*.14
 if selected!="":turn=clampf(objects[selected].home.x*.21,-.74,.74)
 ruby.rig.rotation.y=turn
 ruby.rig.position.y=.016*sin(clock*3.)
 var inside=1 if turn<0. else 2
 var wave=1.-smoothstep(.38,1.43,clock)
 var point=0. if selected=="" else 1.
 var active=1.-smoothstep(1.43,2.33,clock-spoken_at)
 for s in [-1,1]:
  var arm=ruby.parts[1 if s==-1 else 2]
  var pull=point if arm==ruby.parts[inside] else 0.
  arm.rotation.z=s*(.216+.08*sin(clock*3.)+pull*.89)
  if s==1 and selected=="":arm.rotation.z+=wave*(1.90+.29*sin(clock*10.))
  arm.rotation.x=-.22-pull*.43-active*.17
 face.set_shader_parameter("turn",Vector3(.034*active*sin(clock*5.),.15*turn+.09*sin(clock*1.67),.047*sin(clock*2.1)))
 face.set_shader_parameter("blink",clampf(1.-abs(fposmod(clock,3.17)-2.021)/.085,0.,1.))
 face.set_shader_parameter("voice",active*(.53+.46*sin(clock*17.)))
 face.set_shader_parameter("smile",.36+point*.42)
 if neon!=null:neon.light_energy=1.94+.054*sin(clock*1.87)
 for item in objects:
  var obj=objects[item]
  var t=clampf((clock-since)/.42,0.,1.)
  var lift=sin(PI*t) if selected==item else 0.
  obj.node.position=obj.home+Vector3.UP*(lift*.146)
  obj.node.rotation.y=obj.yaw+lift*.24

func tick(g,dt):
 if not is_instance_valid(viewport):return
 if g.page!=PAGE:
  _release()
  return
 if g.view!=view or g.margin!=inset:_build(g)
 clock+=dt
 _sync()

func _header(g):
 var right=view.x-inset
 if g.s.get("compact",true):
  _speech(g,row.ask,7,right-inset-266,"listen")
  for i in 3:
   g.button(right-254+i*67,12,61,46,["Hints","Text","Audio"][i],CMD+MODES[i],g.TEAL if mode==MODES[i] else g.PAPER,"",16)
  g.close_btn(right-43,14)
  return
 var w=right-inset-297
 g.ui.draw_rect(g.rect(0,0,view.x,TOP),g.CREAM)
 g.card(g.rect(inset,8,w,69),g.NAVY,17,2)
 g.button(inset+10,17,52,51,"",CMD+"listen",g.GOLD,"sound")
 if mode=="audio":
  var mid=inset+w*.5
  for i in 17:
   var h=5.+(19. if clock-spoken_at<3. else 7.)*absf(sin(clock*7.+i*.67))
   g.card(g.rect(mid-116+i*6,42-h*.5,3,h),g.GOLD,2,0)
  g.txt("Listen to what Ruby needs.",mid,42,18,g.PAPER)
 else:
  g.txt(row.ask[0],inset+76,28 if mode=="cn" else 42,21,g.PAPER,0,w-93)
  if mode=="cn":g.txt(row.ask[1],inset+76,56,16,g.MINT,0,w-93)
 for i in 3:g.button(right-284+i*78,17,71,50,["Hints","Text","Audio"][i],CMD+MODES[i],g.TEAL if mode==MODES[i] else g.PAPER,"",17)
 g.close_btn(right-43,21)

func _speech(g,pair,y,limit,op):
 var w=0.
 if mode!="audio":
  w=g.FONT.get_string_size(pair[0],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
  if mode=="cn":w=maxf(w,g.FONT.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)
  w=minf(limit-78,w)
  g.card(g.rect(inset,y,w+78,56),Color(g.NAVY,.93),16,2)
  g.txt(pair[0],inset+61,y+(17 if mode=="cn" else 28),20,g.PAPER,0,w)
  if mode=="cn":g.txt(pair[1],inset+61,y+41,15,g.MINT,0,w)
 g.button(inset+5,y+5,46,46,"",CMD+op,g.GOLD if op=="listen" else g.PAPER,"sound")

func _footer(g):
 if g.s.get("compact",true):
  var right=view.x-inset
  var y=view.y-65
  var x=right-(330 if selected!="" else 245)
  if selected!="" or tip:
   _speech(g,row.hint if tip or error=="wrong" else _picked(),y,x-inset-10,"repeat")
  elif error=="empty":
   g.card(g.rect(x-168,y+5,158,46),g.NAVY,15,1)
   g.txt("Choose something first.",x-86,y+28,16,g.PAPER,1)
  g.button(x,y+5,76,46,"Hint",CMD+"hint",g.PAPER)
  if selected!="":g.button(x+85,y+5,76,46,"Put back",CMD+"undo",g.MINT)
  g.button(right-160,y+5,160,46,"Give to Ruby",CMD+"submit",g.GOLD,"chat",17)
  return
 var y=view.y-BOTTOM
 var x=view.x-inset-397
 g.ui.draw_rect(g.rect(0,y,view.x,BOTTOM),g.CREAM)
 if selected!="" or tip:
  var pair=row.hint if tip or error=="wrong" else _picked()
  g.button(inset,y+12,49,49,"",CMD+"repeat",g.PAPER,"sound")
  if mode!="audio":
   g.txt(pair[0],inset+63,y+(23 if mode=="cn" else 36),18,g.INK,0,x-inset-76)
   if mode=="cn":g.txt(pair[1],inset+63,y+50,16,g.CORAL if error=="wrong" else g.TEAL,0,x-inset-76)
  else:g.txt("Tap the speaker to replay.",inset+63,y+36,17,g.TEAL)
 else:
  g.txt("Choose something first." if error=="empty" else "Find Ruby's item. Tap it, then give it to her.",inset+3,y+36,17,g.SLATE,0,x-inset-14)
 g.button(x,y+11,98,51,"Hint",CMD+"hint",g.PAPER)
 g.button(x+107,y+11,100,51,"Put back",CMD+"undo",g.MINT if selected!="" else g.PALE)
 g.button(x+216,y+10,181,53,"Give to Ruby",CMD+"submit",g.GOLD,"chat",18)

func _marker(g,item,color):
 var area=bounds[item].grow(1.8*sin(clock*4.))
 area=area.intersection(field.grow(-3))
 for i in [-1,1]:
  for j in [-1,1]:
   var p=area.get_center()+Vector2(i,j)*area.size*.5
   var pts=PackedVector2Array([p-Vector2(15*i,0),p,p-Vector2(0,15*j)])
   g.ui.draw_polyline(pts,g.NAVY,7,true)
   g.ui.draw_polyline(pts,color,4,true)

func paint(g):
 if not is_instance_valid(viewport):return
 g.origin=Vector2.ZERO
 g.ui.draw_texture_rect(viewport.get_texture(),field,false)
 _header(g)
 for item in ITEMS[row.room]:
  g.hit(bounds[item],CMD+"pick:"+item)
 if tip or error=="wrong":_marker(g,row.item,g.GOLD)
 if selected!="":
  _marker(g,selected,g.CORAL if error=="wrong" else g.MINT)
  if error!="wrong":
   var t=clampf((clock-since)/.8,0.,1.)
   var end=bounds[selected].end
   for k in 4:
    var v=Vector2.from_angle(-1.48+k*1.176)
    var p=end-Vector2(7,14)+v*(t*25.)
    var radius=sin(PI*t)*7.
    if radius>.3 and field.grow(-10).has_point(p):
     for a in [Vector2.RIGHT,Vector2.UP]:g.ui.draw_line(p-radius*a,p+radius*a,WHITE,2,true)
 _footer(g)


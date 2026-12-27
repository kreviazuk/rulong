extends "res://scripts/features/coast_batch.gd"

# The three primitive batches share the same paint. Nothing here is attached
# to the street, and the small moving groups do not rebuild their geometry.
const Batch=preload("res://scripts/features/coast_batch.gd")
const CREAM="ffedcd"
const BRASS="eaa456"
const TEAL="206962"
const CORAL="eb5a43"
var rounds=Batch.new()
var barrels=Batch.new()
var paint=StandardMaterial3D.new()
var boat:Node3D
var prop:Node3D

func _ball(x,y,z,w,h,d,c,tilt=0.):
 rounds._piece(Vector3(x,y,z),Vector3(w,h,d),c,Basis(Vector3.BACK,tilt))

func _tin(x,y,z,w,h,c):
 barrels._piece(Vector3(x,y,z),Vector3(w,h,w),c)

func _finish(parent,batch,mesh):
 if batch.pieces.is_empty():return
 var n=MultiMeshInstance3D.new()
 n.multimesh=batch._mesh(mesh)
 n.material_override=paint
 parent.add_child(n)

func _flush(parent):
 var oval=SphereMesh.new()
 oval.rings=5
 oval.radial_segments=12
 var can=CylinderMesh.new()
 can.radial_segments=24
 can.rings=0
 _finish(parent,self,cube)
 _finish(parent,rounds,oval)
 _finish(parent,barrels,can)

func build(stage,inside,ratio):
 paint.vertex_color_use_as_albedo=true
 paint.roughness=.8
 paint.metallic_specular=.13
 if inside:_cafe()
 else:_jetty(ratio)
 _flush(stage)
 if not inside:
  boat=Node3D.new()
  stage.add_child(boat)
  _yacht()
  _flush(boat)
 prop=Node3D.new()
 stage.add_child(prop)
 if inside:_cup()
 else:_postcard()
 _flush(prop)

func animate(time):
 if boat:
  boat.position=Vector3(-1.29+.25*sin(time*.27),.36+.034*sin(time*1.53),-3.7)
  boat.rotation.z=.073*sin(time*1.26)

func _flowers(x,y,z):
 _tin(x,y+.113,z,.273,.222,"b55437")
 _tin(x,y+.197,z,.315,.055,"eb8654")
 _tin(x,y+.137,z,.274,.022,CREAM)
 _tin(x,y+.225,z,.287,.015,"6e4336")
 _tin(x,y+.016,z,.287,.028,"85392e")
 for i in 11:
  var t=i*TAU/11.
  var u=x+.143*cos(t)
  var v=y+.309+.066*sin(i*8.)
  var w=z+.123*sin(t)
  _ball(u,v,w,.093,.323,.081,["34805c","63a441","9cbd43"][i%3],-.68*cos(t))
  if i%2:continue
  for j in 6:
   var a=j*TAU/6.
   _ball(u+.036*cos(a),v+.12+.036*sin(a),w,.064,.043,.043,CREAM if i%4 else CORAL,a)
  _ball(u,v+.12,w+.015,.055,.055,.046,"ffc142")

func _cafe():
 # Striped valance over a window, oak shelves, colourful tins and pendants.
 _box(0,1.22,-1.89,5.,3.5,.1,"efb06f")
 _box(0,.47,-1.47,4.,.94,.63,"90482e")
 for i in range(-8,9):
  _box(i*.173,.5,-1.139,.164,.85,.033,"bb7144" if i%2 else "b26740")
 _box(0,.93,-1.44,4.,.103,.74,"75422b")
 _box(0,.988,-1.44,4.,.053,.78,"e2a666")
 _box(-.73,1.54,-1.815,1.37,1.23,.063,"512c27")
 for level in 3:
  var y=1.04+.35*level
  for i in 6:
   var x=-1.283+i*.217
   var h=.212+.037*sin(i*2.)
   var tint=[CORAL,TEAL,"cb862e","519895"][(i+level)%4]
   _tin(x,y+h*.5,-1.579,.173,h,tint)
   _tin(x,y+h,-1.579,.188,.036,BRASS)
   _box(x,y+h*.54,-1.49,.091,.072,.016,CREAM)
   _ball(x,y+h*.54,-1.48,.032,.043,.009,"783626",-.44)
  _box(-.73,y-.026,-1.623,1.43,.062,.398,"b56436")
  _box(-.73,y-.018,-1.404,1.43,.015,.043,BRASS)
 _box(.805,1.53,-1.794,1.48,1.19,.062,"a8d2d7")
 for x in [.04,.74,1.44]:
  _box(x,1.49,-1.751,.081,1.33,.152,TEAL)
 for y in [1.02,1.62]:
  _box(.74,y,-1.725,1.51,.076,.167,TEAL)
 for i in range(-6,7):
  var color=CREAM if i%2 else TEAL
  _box(i*.207,2.041,-1.37,.207,.319,.332,color,.23)
  _ball(i*.207,1.892,-1.253,.211,.144,.183,color)
 for i in [-1,1]:
  var x=i*.618
  var h=1.77+i*.072
  _tin(x,h+.261,-.731,.014,.492,"432d23")
  _tin(x,h+.041,-.731,.069,.098,BRASS)
  _ball(x,h-.048,-.731,.115,.117,.114,"fff2a3")
  _ball(x,h,-.731,.23,.116,.23,"b96131")
  _tin(x,h-.034,-.731,.251,.026,"ffb850")
 _flowers(.716,1.014,-1.251)
 _flowers(-.659,.494,-.411)

func _jetty(ratio):
 _box(0,.19,-6.54,17.,.18,12.4,"419ca6")
 for i in range(-9,10):
  var x=i*.67
  _ball(x,.337,-8.,2.24,1.52+sin(i*.84)*.916,2.27,"77aea4" if i%2 else "7cb4ac")
  _ball(x,2.7+.136*sin(i*6.),-6.,2.47,.6,.85,"f9f1dc")
 for i in 72:
  _box(sin(i*12.12)*3.,.284,-.71-6.*fposmod(i*.618,1.),.172+absf(sin(i))*.362,.008,.061,"8fdad8" if i%4 else "d8fafa")
 # Whitewashed beacon above a breakwater.
 # Keep the lantern room between the hair silhouette and the panel on 4:3.
 var wide=smoothstep(.62,.92,ratio)
 var x=lerpf(1.19,1.49,wide)
 var width=lerpf(.73,1.,wide)
 for i in 6:
  _ball(x+.22*cos(i*4.),.41,-4.58+.21*sin(i*4.),.71,.59,.6,"867a72")
  _tin(x,.774+i*.199,-4.58,(.571-i*.047)*width,.201,CREAM if i%2 else CORAL)
 _tin(x,1.902,-4.58,.514*width,.08,"28394e")
 _tin(x,2.058,-4.58,.297*width,.251,"ffe18d")
 _ball(x,2.197,-4.58,.49*width,.247,.49*width,"b0362c")
 _tin(x,2.363,-4.58,.036,.182,"52362f")
 _box(0,.421,-.783,4.,.52,.71,"af673b")
 for i in range(-3,4):
  _tin(i*.57,.774,-.904,.079,.537,TEAL)
  _tin(i*.57,1.03,-.904,.124,.051,"df923f")
 _box(0,.679,-.883,4.,.11,.121,TEAL)
 _box(0,.986,-.883,4.,.064,.121,TEAL)
 _box(0,1.024,-.883,4.,.028,.125,BRASS)
 _flowers(.674,.596,-.384)
 for i in range(-6,7):
  var y=1.822+.007*i*i
  _ball(i*.164,y,-.69,.061,.073,.064,"fff2b3" if i%2 else "ffaf60")
  _piece(Vector3(i*.164,y+.036,-.69),Vector3(.171,.009,.009),"473331",Basis(Vector3.BACK,.085*i))

func _yacht():
 _box(0,.08,0,.885,.203,.353,"aa422b")
 _box(0,.204,0,.92,.094,.372,CREAM)
 _box(.096,.359,0,.561,.243,.31,"f0a34b")
 for i in 3:_box(-.054+.142*i,.38,.158,.093,.139,.026,"294656")
 _box(.096,.504,0,.633,.057,.367,CREAM)
 _tin(.023,.581,0,.083,.534,"684541")
 _box(-.117,.81,0,.259,.114,.052,CORAL)

func _cup():
 # A thumb-sized handle goes through the mitten. Foam and a leaf rosette
 # sit just below the rolled ceramic rim.
 for i in 16:
  var a=i*TAU/16.
  _ball(-.091+.048*cos(a),.062*sin(a),0,.046,.023,.023,TEAL,a+PI*.5)
 for row in [[-.083,.102,.022,"174846"],[-.06,.116,.046,TEAL],[-.007,.134,.082,TEAL],[.048,.141,.04,TEAL],[.07,.145,.012,BRASS],[.082,.147,.014,CREAM],[.09,.138,.007,"99502f"],[.094,.126,.003,"d7924f"]]:
  _tin(0,row[0],0,row[1],row[2],row[3])
 for i in 4:
  for side in [-1,1]:
   var p=Vector3(side*.012,.096,-.032+i*.018)
   rounds._piece(p,Vector3(.056-.007*i,.004,.018),CREAM,Basis(Vector3.UP,side*.63))
 _ball(0,0,.067,.073,.072,.009,CREAM)
 _ball(0,0,.072,.029,.047,.006,"985132",-.51)
 _ball(.001,.001,.075,.004,.045,.003,BRASS,-.54)

func _postcard():
 _box(0,0,0,.233,.157,.012,CREAM)
 _box(0,.012,.007,.21,.117,.005,"89d6ec")
 _ball(.052,.034,.011,.048,.048,.005,"fff197")
 _box(0,-.029,.011,.211,.038,.005,"4eabb2")
 for i in 4:_box(-.052,.003+.017*i,.014,.041-i*.005,.017,.005,CORAL if i%2 else CREAM)
 _box(-.052,.061,.015,.043,.009,.005,"28394e")
 _box(.022,-.058,.01,.142,.005,.005,"c47443")

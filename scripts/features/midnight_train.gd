extends Node3D
# +X points down the line. Both sides have doors, with wheels on the two rail heads.
const Painter=preload("res://scripts/features/decor_room.gd")
const NIGHT="23334b"
const INK="172335"
const TEAL="16716e"
const JADE="25958a"
const GOLD="f6bb58"
const BRASS="b56b39"
const CREAM="ffe7ad"
const RED="ce3d38"
const RUBY="822c36"
const STEEL="96a6ac"
const BIG=.46
const THROW=.245
const RAIL=.48
const DRIVER_X=3.46
var axles=[]
var crank
var rods

func _part(label,mesh):
 var item=MeshInstance3D.new()
 item.name=label
 item.mesh=mesh
 add_child(item)
 return item

func build():
 if not axles.is_empty():return
 var p=Painter.new()
 p._primitives()
 var drum=CylinderMesh.new()
 drum.radial_segments=28
 drum.rings=0
 drum.top_radius=1.
 drum.bottom_radius=1.
 drum.height=1.
 p.shapes.append(drum.surface_get_arrays(0))
 _frame(p)
 _coach(p)
 _engine(p)
 _part("NightExpress",p._mesh())
 _lights(p)
 var lights=_part("Lanterns",p._mesh())
 lights.material_override=p.mat.duplicate()
 lights.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 lights.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 _running_gear(p)
 p.camera.free()
 p.free()
 roll(0.)

# The boiler and arched roofs use a finer cylinder than the small fittings.
func _barrel(p,x,y,length,ry,rz,color):
 p.stamp(4,Vector3(x,y,0),Vector3(ry,length,rz),color,Vector3(0,0,90))

func _roof(p,x,length,y):
 p.b(x,y-.04,0,length-.05,.12,1.71,NIGHT)
 p.b(x,y-.073,0,length,.042,1.77,GOLD)
 _barrel(p,x,y,length,.197,.90,NIGHT)
 for e in [-1,1]:
  _barrel(p,x+e*(length*.5-.08),y,.055,.205,.904,"466278")

func _frame(p):
 for section in [Vector2(-2.62,6.),Vector2(1.65,1.74)]:
  p.b(section.x,.56,0,section.y,.20,1.58,NIGHT)
  p.b(section.x,.67,0,section.y,.055,1.66,BRASS)
 p.b(4.05,.585,0,3.13,.22,.67,INK)
 p.b(4.05,.716,0,3.13,.10,.76,NIGHT)
 p.b(.58,.51,0,.50,.135,.21,STEEL)
 for s in [-1,1]:
  p.b(s*5.56,.545,0,.135,.235,1.62,RED)
  for z in [-.54,.54]:
   p.tube(s*5.70,.53,z,.078,.19,BRASS,90)
   p.tube(s*5.81,.53,z,.127,.08,INK,90)
  p.b(-2.62,.40,s*.35,2.45,.225,.45,INK)
  for x in [-4.68,-.56]:
   p.b(x,.35,s*.48,1.32,.18,.18,INK)
  for x in [-5.17,-.10,1.27]:
   p.b(x,.435,s*.797,.68,.085,.19,NIGHT)
   p.b(x,.466,s*.876,.65,.03,.026,GOLD)

func _door(p,x,s):
 p.b(x,1.315,s*.809,.686,1.36,.061,RUBY)
 p.b(x,1.316,s*.842,.602,1.283,.028,RED)
 p.b(x,1.55,s*.86,.462,.571,.019,GOLD)
 p.b(x,1.55,s*.872,.407,.52,.012,NIGHT)
 p.b(x,.927,s*.859,.458,.323,.016,RUBY)
 p.b(x,.927,s*.872,.407,.274,.015,RED)
 p.oval(x+.219,1.18,s*.875,.043,.043,.024,GOLD)
 for offset in [-.382,.382]:
  p.tube(x+offset,1.07,s*.857,.017,.666,CREAM)
  for y in [.758,1.39]:
   p.tube(x+offset,y,s*.829,.03,.08,BRASS,0,90)

func _window(p,x,s):
 p.b(x,1.587,s*.808,.626,.656,.038,BRASS)
 p.b(x,1.587,s*.83,.57,.60,.026,NIGHT)
 p.b(x,1.246,s*.836,.657,.045,.085,GOLD)
 for e in [-1,1]:
  p.b(x+e*.229,1.714,s*.855,.084,.30,.015,RED,-e*12)
  p.b(x+e*.23,1.424,s*.855,.057,.235,.014,RUBY,e*9)
  p.b(x+e*.251,1.549,s*.868,.073,.033,.021,GOLD)
 p.b(x,1.774,s*.862,.54,.033,.035,BRASS)
 p.b(x,1.53,s*.858,.026,.457,.025,BRASS)

func _coach(p):
 p.b(-2.62,.952,0,5.975,.554,1.596,TEAL)
 p.b(-2.62,1.619,0,5.975,.804,1.596,CREAM)
 _roof(p,-2.62,6.104,2.075)
 for x in [-4.98,-3.57,-2.15,-.74]:
  _barrel(p,x,2.075,.052,.205,.905,"415572")
  p.b(x,2.282,0,.36,.085,.44,NIGHT)
  p.b(x,2.334,0,.412,.038,.49,"466278")
 for s in [-1,1]:
  p.b(-2.62,1.193,s*.799,5.97,.072,.031,GOLD)
  p.b(-2.62,1.123,s*.799,5.97,.021,.029,JADE)
  p.b(-2.62,.741,s*.799,5.97,.037,.029,GOLD)
  for x in [-5.17,-.10]:_door(p,x,s)
  for i in 6:_window(p,-4.445+.73*i,s)
  for i in 5:
   var x=-4.08+.73*i
   p.b(x,.932,s*.806,.082,.082,.022,GOLD,45)
   for e in [-1,1]:p.b(x+e*.177,.932,s*.807,.145,.023,.023,JADE)
  for x in [-5.61,.37]:
   p.b(x,1.57,s*.341,.048,.611,.487,BRASS)
   p.b(x,1.57,s*.341,.068,.559,.433,NIGHT)
  p.tube(-5.638,.9,s*.622,.107,.13,BRASS,90)

func _engine(p):
 p.b(1.65,.94,0,1.714,.532,1.598,TEAL)
 p.b(1.65,1.632,0,1.714,.878,1.598,CREAM)
 _roof(p,1.65,1.894,2.11)
 p.b(1.66,2.302,0,.914,.106,.584,INK)
 p.b(1.66,2.367,0,1.,.045,.655,"45617a")
 _barrel(p,3.901,1.324,2.901,.597,.597,TEAL)
 _barrel(p,4.986,1.324,.73,.607,.607,NIGHT)
 for x in [2.654,3.136,4.134,4.612,5.273]:
  _barrel(p,x,1.324,.079,.618,.618,BRASS)
  _barrel(p,x+.01,1.324,.044,.626,.626,GOLD)
 # Brass steam dome, whistle and flared stack.
 p.tube(2.909,2.058,0,.071,.403,BRASS)
 p.tube(2.909,2.23,0,.1,.116,GOLD)
 p.tube(3.618,1.961,0,.245,.29,BRASS)
 p.oval(3.618,2.076,0,.249,.169,.249,GOLD)
 p.tube(3.618,1.944,0,.261,.044,GOLD)
 p.stamp(3,Vector3(4.956,2.031,0),Vector3(.219,.377,.219),INK,Vector3(180,0,0))
 p.tube(4.956,1.954,0,.223,.069,BRASS)
 p.tube(4.956,2.213,0,.256,.149,NIGHT)
 p.tube(4.956,2.297,0,.288,.073,GOLD)
 p.tube(4.956,2.349,0,.252,.054,INK)
 p.tube(4.956,2.378,0,.181,.013,"0c1726")
 _barrel(p,5.369,1.324,.076,.566,.566,BRASS)
 _barrel(p,5.427,1.324,.061,.511,.511,INK)
 _barrel(p,5.474,1.324,.075,.402,.402,NIGHT)
 _barrel(p,5.534,1.324,.15,.233,.233,GOLD)
 for s in [-1,1]:
  p.b(1.65,1.189,s*.8,1.709,.068,.03,GOLD)
  p.b(1.65,.75,s*.8,1.71,.039,.03,GOLD)
  _door(p,1.27,s)
  _window(p,2.06,s)
  p.b(2.509,1.602,s*.655,.05,.618,.248,BRASS)
  p.b(.784,1.556,s*.371,.035,.63,.512,NIGHT)
  p.tube(5.444,.87,s*.532,.14,.254,BRASS,90)
  p.b(4.053,.996,s*.552,3.144,.104,.438,NIGHT)
  p.b(4.053,1.016,s*.77,3.144,.046,.026,RED)
  p.tube(3.963,1.13,s*.649,.022,2.861,GOLD,90)
  for x in [2.739,3.967,5.211]:p.tube(x,1.086,s*.649,.023,.141,BRASS)
  _crest(p,s)

func _crest(p,s):
 for disc in [[.342,.558,.11,GOLD],[.305,.62,.03,NIGHT],[.206,.641,.03,GOLD]]:
  p.stamp(4,Vector3(3.625,1.477,s*disc[1]),Vector3(disc[0],disc[2],disc[0]),disc[3],Vector3(90,0,0))
 p.tube(3.695,1.543,s*.66,.178,.026,NIGHT,0,90)
 for dot in [Vector3(3.757,1.544,.083),Vector3(3.635,1.665,.042)]:
  p.b(dot.x,dot.y,s*.682,dot.z,dot.z,.023,CREAM,45)
 for x in [2.889,4.37]:
  p.b(x,1.457,s*.578,.112,.112,.081,GOLD,45)

func _lights(p):
 for s in [-1,1]:
  for x in [-5.17,-.10,1.27]:p.b(x,1.55,s*.88,.354,.464,.011,"ffcb68")
  for i in 7:
   var x=-4.445+.73*i if i<6 else 2.06
   p.b(x,1.587,s*.844,.512,.546,.01,"ffdf86" if i%3 else "ffbd63")
  for x in [-5.646,.406]:p.b(x,1.57,s*.341,.014,.486,.372,"ffd277")
  p.b(2.538,1.602,s*.655,.021,.539,.188,"ffda8e")
  p.b(.763,1.556,s*.371,.021,.555,.439,"ffd277")
  p.oval(-5.7,.9,s*.622,.062,.083,.083,"ff4c43")
  p.oval(5.568,.87,s*.532,.087,.112,.112,"ffb74b")
 p.oval(5.609,1.324,0,.112,.19,.19,"fff3bc")

func _wheel_pair(p,r,driver):
 p.tube(0,0,0,.085,RAIL*2,INK,0,90)
 for s in [-1,1]:
  for layer in [[r,RAIL,.163,INK],[r*.955,.558,.047,STEEL],[r*.855,.588,.036,RUBY],
   [r*.732,.609,.02,NIGHT]]:
   p.stamp(4,Vector3(0,0,s*layer[1]),Vector3(layer[0],layer[2],layer[0]),layer[3],Vector3(90,0,0))
  for i in 6:p.b(0,0,s*.626,r*1.55,.041,.037,RED if driver else BRASS,i*30)
  p.tube(0,0,s*.659,r*.303,.086,RED,0,90)
  p.tube(0,0,s*.711,r*.163,.042,GOLD,0,90)
  if driver:p.tube(THROW,0,s*.695,.06,.151,BRASS,0,90)
 return p._mesh()

func _running_gear(p):
 var bogie=_wheel_pair(p,.303,false)
 var driver=_wheel_pair(p,BIG,true)
 for x in [-5.098,-4.262,-.978,-.142,1.16,1.948,5.051]:
  var pair=_part("Bogie",bogie)
  pair.position=Vector3(x,.303,0)
  axles.append(pair)
 for x in [DRIVER_X-.529,DRIVER_X+.529]:
  crank=_part("Driver",driver)
  crank.position=Vector3(x,BIG,0)
  axles.append(crank)
 for s in [-1,1]:
  p.b(0,0,s*.773,1.063,.076,.059,STEEL)
  for x in [-.529,.529]:
   p.tube(x,0,s*.784,.086,.066,GOLD,0,90)
   p.tube(x,0,s*.829,.052,.032,RUBY,0,90)
 rods=_part("CouplingRods",p._mesh())

# Signed distance in world units. Both cranks and the coupling rods use the same phase.
func roll(distance:float):
 for pair in axles:
  pair.rotation.z=wrapf(pair.rotation.z-distance/pair.position.y,-PI,PI)
 var phase=crank.rotation.z
 rods.position=Vector3(DRIVER_X+THROW*cos(phase),BIG+THROW*sin(phase),0)

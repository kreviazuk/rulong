extends "res://scripts/features/bay35/pitstop/art/forge.gd"

const Floor = preload("floor.gdshader")
const BEAM = "37535b"
const COBALT = "315376"
const WOOD = "ac704b"
const OAK = "e4a565"
const PANEL = "e8cfab"
const DEPTH = 7.92
const FACING := Vector3(PI/2,0,0)
var polish := ShaderMaterial.new()
var banks:Array[Node3D] = []

func build(parent:Node3D,mat:Material,night:bool):
 polish.shader = Floor
 polish.set_shader_parameter("dark",1. if night else 0.)
 var plane := PlaneMesh.new()
 plane.size = Vector2.ONE*26.
 plane.material = polish
 pack(parent,"Epoxy",plane,Vector3.ZERO,false)
 for side in BOTH:
  for k in 5:
   box(Vector3(side*1.974,.006,k*.903-1.806),Vector3(.038,.009,.583),MILK)
  box(Vector3(.134*side,.008,-2.557),Vector3(.347,.014,.068),MILK,Vector3(0,-.619*side,0))
  box(Vector3(.134*side,.008,-2.724),Vector3(.347,.014,.068),GOLD,Vector3(0,-.619*side,0))
 for j in 4:
  var basis := Basis(Y,PI*.5*j)
  frame = Transform3D(basis,basis*Vector3(0,0,-DEPTH))
  _facade(night)
  # Furniture is recessed around the room to keep the sight lines open.
  for k in 3:
   frame = Transform3D(basis,basis*Vector3((k-1)*4.89,0,-DEPTH))
   match (j+k)%4:
    0: _bench()
    1: _rack()
    2: _cabinets()
    3: _lounge()
  for k in colors.size():
   colors[k] = colors[k].darkened(.16)
  banks.append(pack(parent,"Wall%d"%j,finish(mat),Vector3.ZERO,false))
 frame = Transform3D.IDENTITY

func pose(height:float,yaw:float):
 polish.set_shader_parameter("lift",height)
 # When the tablet camera pulls through a wall, hide the entire near bay,
 # like a cutaway miniature. The far walls stay in world space.
 for i in banks.size():
  banks[i].visible = cos(yaw-PI*.5*i)>-.65

func _facade(night:bool):
 box(Vector3(0,3.,0),Vector3(15.85,6.1,.112),PANEL)
 box(Vector3(0,.78,.069),Vector3(15.85,1.62,.059),"4b7a7a")
 box(Vector3(0,.101,.119),Vector3(15.84,.168,.101),INK)
 box(Vector3(0,1.591,.105),Vector3(15.84,.118,.125),OAK)
 box(Vector3(0,1.437,.102),Vector3(15.84,.063,.014),GOLD)
 for j in 7:
  var a = (j-3)*2.44
  if j%2==0:
   box(Vector3(a,2.5,.208),Vector3(.212,5.,.197),BEAM)
   for level in [1.701,3.693]:
    box(Vector3(a,level,.215),Vector3(.289,.131,.235),STEEL)
  else:
   var glass = "304f73" if night else "a7d7eb"
   box(Vector3(a,2.793,.09),Vector3(4.139,1.962,.084),BEAM)
   box(Vector3(a,2.793,.147),Vector3(3.993,1.774,.044),glass,Vector3.ZERO,MATTE)
   for k in 5:
    box(Vector3(a+(k-2)*.675,2.793,.195),Vector3(.052,1.789,.068),BEAM)
   box(Vector3(a,2.963,.195),Vector3(4.003,.058,.058),BEAM)
   box(Vector3(a,1.804,.174),Vector3(4.256,.116,.248),OAK)
   for x in BOTH:
    cylinder(Vector3(a+x*1.542,3.976,.567),.023,.824,INK)
    cylinder(Vector3(a+x*1.542,3.581,.567),.223,.142,BEAM)
    cylinder(Vector3(a+x*1.542,3.482,.567),.193,.071,"ffd587",Vector3.ZERO,LAMP)
 box(Vector3(0,4.348,.219),Vector3(15.83,.245,.379),WOOD)

func _bench():
 soft(Vector3(0,.51,.726),Vector3(3.59,1.009,.884),.05,NAVY)
 box(Vector3(0,1.041,.726),Vector3(3.71,.104,.939),OAK)
 box(Vector3(0,1.817,.265),Vector3(2.739,1.393,.091),WOOD)
 for j in 4:
  var x = (j-1.5)*.859
  for k in 3:
   box(Vector3(x,.263+k*.273,1.182),Vector3(.814,.249,.077),RED if j%2==0 else TEAL)
   box(Vector3(x,.341+k*.273,1.234),Vector3(.464,.031,.042),SILVER,Vector3.ZERO,ALLOY)
 for j in 8:
  var x = (j-3.5)*.302
  var length = .384+.037*j
  box(Vector3(x,2.219-length*.5,.358),Vector3(.058,length,.057),STEEL)
  cylinder(Vector3(x,2.219,.344),.088,.095,STEEL,FACING)
  cylinder(Vector3(x,2.219,.399),.042,.027,WOOD,FACING)
  box(Vector3(x,2.198-length,.371),Vector3(.091,.212,.072),GOLD if j%2==0 else TEAL)
 for side in BOTH:
  for j in 3:
   var p := Vector3(side*(1.49-.28*j),1.278,.781)
   cylinder(p,.109,.362,[INK,RED,TEAL][j])
   cylinder(p,.111,.129,MILK)
   cylinder(p+Y*.208,.057,.072,INK)

func _rack():
 for s in BOTH:
  for d in BOTH:
   box(Vector3(1.788*s,1.181,.802+d*.284),Vector3(.078,2.362,.076),BEAM)
 for k in 2:
  box(Vector3(0,.174+k*.982,.802),Vector3(3.702,.119,.762),OAK)
  for j in 7:
   var p := Vector3((j-3)*.469,.639+k*.982,.802)
   cylinder(p,.4,.338,TIRE_COLOR,Vector3(0,0,PI/2),MATTE,20)
   for s in BOTH:
    cylinder(p+X*.106*s,.407,.054,INK,Vector3(0,0,PI/2),MATTE,20)
   box(p+Z*.403,Vector3(.136,.156,.008),[GOLD,MILK,STEEL][j%3])
const TIRE_COLOR = "313947"

func _cabinets():
 for j in 4:
  var x = (j-1.5)*.765
  soft(Vector3(x,1.193,.702),Vector3(.751,2.318,.784),.049,TEAL if j<2 else COBALT,Vector3.ZERO,MATTE,1)
  for level in [.359,2.057]:
   for k in 3:
    box(Vector3(x,level+k*.061,1.102),Vector3(.423,.023,.015),INK)
  box(Vector3(x-.218,1.214,1.108),Vector3(.035,.279,.061),STEEL,Vector3.ZERO,ALLOY)
  box(Vector3(x,1.814,1.104),Vector3(.234,.085,.032),MILK)

func _lounge():
 soft(Vector3(0,.293,.763),Vector3(2.483,.48,.881),.128,WOOD)
 soft(Vector3(0,.588,.763),Vector3(2.51,.224,.881),.104,"e3a755")
 soft(Vector3(0,.951,.397),Vector3(2.51,1.022,.296),.121,"d2864c")
 for s in BOTH:
  var p := Vector3(1.771*s,0,.673)
  cylinder(p+Y*.298,.295,.593,RED)
  cylinder(p+Y*.588,.315,.122,MILK)
  for j in 7:
   var d = TAU*j/7
   var b = Basis(Y,d)*Basis(Z,.52)
   ball(p+b*Y*.386+Y*.619,Vector3(.143,.52,.095),"3d8869" if j%2 else "87b864",b)

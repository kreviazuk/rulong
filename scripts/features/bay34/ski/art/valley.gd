extends RefCounted

const P = preload("enamel.gd")
const Run = preload("../rules/run.gd")
const Lift = preload("lift.gd")
var stage := Node3D.new()
var guide:MeshInstance3D
var boards:MeshInstance3D
var poles := []
var route:String
var length:float
var half:float
var pine := Lift.new()
var rng := RandomNumberGenerator.new()
var quality:int

func build(parent:Node3D,p:P,line:String,level:int):
 route = line
 length = Run.length_of(route)
 half = Run.width_at(route,0.)
 quality = level
 rng.seed = 3421
 stage.name = "Snow_"+route
 parent.add_child(stage)
 _peaks(p)
 _ground(p)
 _trees(p)
 _course(p)
 if line=="pine":pine.build(stage,p,quality)

func point(x:float,d:float,y:=0.) -> Vector3:
 return Vector3(x,Run.height_at(route,d)+y,-d)

func _peaks(p):
 # Two overlapping alpine skylines with windward crags and uneven snow lines.
 var base := Vector3(0,Run.height_at(route,length)-13.,-length*.5)
 for layer in 2:
  var bands := []
  for j in 88:
   var a := TAU*j/88.
   var radial := Vector3(cos(a),0,sin(a))
   var r := 257.-layer*77.+rng.randf_range(-14.,14.)
   var h := 49.+14.*cos(13*a)+rng.randf_range(-14.,15.)-layer*19.
   # Stretch the range with the slope. Its near edge must stay clear of
   # the valley station camera and the longest race braking apron.
   var shift := Vector3.BACK*(.5*length*sin(a))
   var tip := base+shift+radial*r+Vector3.UP*h
   var shoulder := base+shift+radial*(r*.78)+Vector3.UP*h*rng.randf_range(.38,.81)
   var toe := base+shift+radial*(r*.46)+Vector3.UP*rng.randf_range(-9.,18.)
   bands.append([toe,shoulder,tip])
  for j in bands.size():
   var a = bands[j-1]
   var b = bands[j]
   var stone := "89a6cf" if layer==0 else "6789ac"
   p.tri(a[0],b[0],a[1],stone)
   p.tri(b[0],a[1],b[1],"a8c7df")
   p.tri(a[1],b[1],a[2],"bfd4ef" if j%3 else stone)
   p.tri(b[1],a[2],b[2],"d5e6fb")
 p.box(base,Vector3(422,.91,456),"76c4db")
 for i in 64:
  p.oval(base+Vector3(rng.randf_range(-131.,131.),.97,rng.randf_range(-159.,159.)),Vector3(7.,.053,.56),"bce9f7")
 p.put(stage,Vector3.ZERO,null,false)
 for i in 16:
  var at := base+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/16.)*227.+Vector3.UP*rng.randf_range(71.,119.)
  for j in 5:
   p.oval(at+Vector3(17.*(j-2),rng.randf_range(-2.,5.),0),Vector3(27.,rng.randf_range(2.,8.),13.),"fffbec")
 p.put(stage,Vector3.ZERO,null,false)

func _ground(p):
 for j in range(-20,int(length)+36):
  var d := float(j)
  var type := Run.surface_at(route,d)
  var shade := "d1e1f4"
  if type=="ice":
   shade = "9acfe8"
   if Run.surface_at(route,d-1.)!="ice" or Run.surface_at(route,d+1.)!="ice":
    shade = "b1d7ed"
  if type=="powder":shade = "f4f9ff"
  p.quad(point(-half,d),point(half,d),point(half,d+1.),point(-half,d+1.),shade)
 var snow = p.put(stage,Vector3.ZERO,null,false)
 var mat := ShaderMaterial.new()
 mat.shader = preload("snow.gdshader")
 snow.material_override = mat
 for side in [-1.,1.]:
  for i in range(-20,int(length)+36):
   var d := float(i)
   p.quad(point(side*half,d),point(side*half,d+1.),point(side*21.,d+1.),point(side*21.,d),"c1d6ec")
   var band := "19869d" if route!="race" else "d04d43"
   if d>=0 and d<length:
    p.quad(point(side*half,d,.018),point(side*half,d+1.,.018),point(side*(half-.109),d+1.,.018),point(side*(half-.109),d,.018),band)
   if i%5!=0:continue
   var rise := 3.7*sin(d*.11)-.19
   var after := 3.7*sin((d+5.)*.11)-.19
   p.quad(point(side*21.,d),point(side*21.,d+5.),point(side*52.,d+5.,after),point(side*52.,d,rise),"c0d4eb")
   p.quad(point(side*52.,d,rise),point(side*52.,d+5.,after),point(side*94.,d+5.,-13.),point(side*94.,d,-13.),"bacfe6")
   if d<7 or d>=length+24.:continue
   var post := point(side*(half+.16),d)
   p.pin(post,post+Vector3.UP*.983,.052,P.RED)
   p.pin(post+Vector3.UP*.693,post+Vector3.UP*.838,.054,P.CREAM)
   if i%15!=0:
    p.pin(post+Vector3.UP*.652,point(side*(half+.16),d+5.,.652),.022,P.RED)
   p.oval(point(side*(half+1.55),d-.75,-.17),Vector3(1.26,.721,2.43),"eaf5ff")
 p.box(point(0,length+35.,-.753),Vector3(93.,1.489,17.),"cce5f4")
 p.put(stage)
 for i in 5:
  var x := (-1. if i%2 else 1.)*(12.+7.*i)
  if i==1 and route=="pine":continue
  pine.hut(stage,p,point(x,length+6.+i*3.),rng.randf_range(-.44,.44),false)

func _tree(p,detail:bool) -> Mesh:
 # Irregular overhanging skirts and scalloped white snow caps. Each tree
 # is made once, then instanced across the valley.
 var count := 12 if detail else 7
 p.pin(Vector3.DOWN*.6,Vector3.UP*2.3,.174,"684539")
 var dark := ["124750","1c625e","2e7472","428687"]
 for k in (4 if detail else 3):
  var wide := 1.27-k*.218
  var y := .71+k*1.019
  var cap := Vector3(.079*k,y+1.971,0)
  var skirt := []
  for j in count:
   var a := TAU*j/count
   var branch := Vector3(cos(a),0,sin(a))*wide*(1. if j%2 else .78)
   var low := branch+Vector3.UP*(y+.188*(j%2))
   var white := low.lerp(cap,.219)+Vector3.UP*(.044*sin(j*2.65))
   skirt.append([low,white])
  for j in count:
   var a = skirt[j-1]
   var b = skirt[j]
   p.quad(a[0],b[0],b[1],a[1],dark[k])
   p.tri(a[1],b[1],cap,"d9f0f8" if k<3 else "effaff")
   p.tri(a[0],b[0],Vector3.UP*y,dark[0],Vector3.DOWN)
 return p.mesh()

func _trees(p):
 for tier in 2:
  var transforms := []
  for side in [-1.,1.]:
   var count := int(length*.38)+13 if tier==0 else int(length*.87)+16
   if quality==0:count = int(count*.69)
   for i in count:
    var d := rng.randf_range(-16.,length+34.)
    var x:float = side*rng.randf_range(half+1.68,19.) if tier==0 else side*rng.randf_range(21.,62.)
    if route=="pine" and side<0 and absf(x-Lift.X)<4.8:
     continue
    if d>length-6. and d<length+8. and absf(x)<21.:continue
    var scale := Vector3.ONE*rng.randf_range(.56,1.48)
    scale.y *= rng.randf_range(.76,1.23)
    var basis := Basis(Vector3.UP,d*.87).scaled(scale)
    var y := 0. if tier==0 else clampf((absf(x)-21.)/31.,0.,1.)*(3.7*sin(d*.11)-.19)-maxf(0.,absf(x)-52.)*.43
    transforms.append(Transform3D(basis,point(x,d,y)))
  p.copies(stage,_tree(p,tier==0),transforms,tier==0)

func _course(p):
 var start := Vector2.ZERO
 for gate in Run.gates_for(route):
  var end := Vector2(gate.x,gate.d)
  _dots(p,start,end)
  start = end
 _dots(p,start,Vector2(0,length))
 guide = p.put(stage,Vector3.ZERO,null,false)
 var flags := []
 for tint in [P.RED,"1477bd",P.PINE]:
  for side in [-1.,1.]:
   var at := Vector3(side*Run.gates_for(route)[0].half,0,0)
   p.pin(at,at+Vector3.UP*2.061,.053,tint)
   p.pin(at+Vector3.UP*.334,at+Vector3.UP*.717,.055,P.CREAM)
   p.oval(at+Vector3.UP*2.069,Vector3.ONE*.074,P.CREAM)
   p.box(at+Vector3(side*.446,1.566,0),Vector3(.904,.875,.045),tint)
   for j in [-1.,1.]:
    p.box(at+Vector3(side*.467,1.566+j*.127,.026),Vector3(.417,.133,.025),P.CREAM,j*side*.64)
   p.oval(at,Vector3(.219,.108,.231),P.ICE)
  flags.append(p.mesh())
 for gate in Run.gates_for(route):
  var node = p.put(stage,point(gate.x,gate.d),flags[poles.size()%2])
  poles.append([node,node.mesh,flags[2],gate.d,gate.x,gate.half])
 for i in 32:
  for j in 2:
   var x := half*(2.*i/32.-1.)
   var d := length+j*.41
   var end_x := x+half/16.
   p.quad(point(x,d,.034),point(x,d+.41,.034),point(end_x,d+.41,.034),point(end_x,d,.034),P.INK if (i+j)%2 else P.CREAM)
 for side in [-1.,1.]:
  var at := point(side*(half+.17),length)
  p.pin(at,at+Vector3.UP*4.28,.144,P.RED)
  p.pin(at+Vector3.UP*1.13,at+Vector3.UP*1.67,.147,P.CREAM)
  for j in 9:
   var u:float = side*(j+.5)*(half+.17)/9.
   p.box(point(u,length,4.23),Vector3((half+.17)/9.,.337,.212),P.CREAM if j%2 else P.RED)
 p.box(point(0,length,4.18),Vector3(5.83,1.299,.291),P.PINE)
 p.put(stage)
 p.lettering(stage,point(0,length,4.21)+Vector3.BACK*.167,"FINISH",1.)
 if route!="pine":return
 p.box(Vector3(0,1.391,0),Vector3(.199,3.178,.18),"7a472f")
 for i in 2:
  var y := 2.439-i*.861
  var side := i*2.-1.
  var tint := P.PINE if i==0 else "cc342c"
  p.box(Vector3(0,y,.141),Vector3(3.73,.8,.113),P.CREAM)
  p.box(Vector3(0,y,.171),Vector3(3.639,.72,.111),tint)
  for j in [-1.,1.]:
   p.box(Vector3(side*1.583,y+.092*j,.231),Vector3(.304,.091,.025),P.CREAM,-j*side*.728)
 boards = p.put(stage,point(1.7,1.4))
 p.lettering(boards,Vector3(.124,2.44,.242),"PINE GLADE",.425)
 p.lettering(boards,Vector3(-.134,1.575,.242),"SUMMIT DASH",.397)

func _dots(p,a:Vector2,b:Vector2):
 var n := int((b.y-a.y)/1.54)
 for i in n:
  var d := lerpf(a.y,b.y,(i+.5)/n)
  var x := lerpf(a.x,b.x,smoothstep(a.y,b.y,d))
  for side in [-1.,1.]:
   p.slat(point(x,d+.229,.031),point(x+.311*side,d-.171,.031),.082,.021,"1a97ac")

func sync(m):
 guide.visible = m.guide and m.phase=="run"
 if route=="pine":
  boards.visible = m.phase=="summit"
  # The turnstile and kiosk occupy the waiting area alongside the
  # run-out. Move the kiosk clear of the playable apron on descent.
  pine.kiosk.position.x = -18.3 if m.phase in ["run","result"] else Lift.X+Lift.R+5.
  pine.step(m.lift,m.clock,m.phase=="lift")
 for i in poles.size():
  var item = poles[i]
  # Only flash a cleared gate green when the chase camera sees the
  # open gap. A near miss must never leave a panel across the skier.
  var inside:bool = absf(m.s.x-item[4])<item[5]-.64
  item[0].visible = m.s.d<item[3]+(.99 if inside else -.74)
  item[0].mesh = item[2] if i<m.s.next else item[1]

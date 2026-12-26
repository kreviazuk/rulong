extends "res://scripts/features/lights/live_stage.gd"
# Curvature is sampled from the handling model. Rivals, pads, medians
# and the finish all use the same distance -> track transform.
const Art=preload("res://scripts/features/lights/models/mini.gd")
const Town=preload("res://scripts/features/lights/models/town.gd")
const LENGTH=6.
const WIDTH=5.2
const COUNT=28
var bends=PackedFloat32Array()
var lanes=PackedFloat32Array()

func build(g):
 var p=painter()
 var dusk=g.dusk
 var env=room.get_child(1).environment
 if dusk:
  env.ambient_light_color=Color("ffd3bf")
  room.get_child(2).light_color=Color("ffbc7e")
 p.b(0,-.88,-52,860,.44,440,"4a9ca8" if not dusk else "927b98")
 p.oval(-47,19,-140,13,13,13,"fffac6" if not dusk else "ffac61")
 for j in 22:
  var x=-161+j*16
  var y=5.+6.*sin(j*50.)
  p.oval(x,y*.17,-136,25.,y+14,30,"8fc8b6" if not dusk else "826e93")
  if j%3==1:
   for k in 4:p.oval(x+k*4,27+sin(k+j)*4,-124,7,4,5,"fff0ce" if dusk else "fffafa")
 put("bay",p)
 for version in 2:
  p.b(0,-.136,0,11.,.272,6.54,"49586a" if dusk else "627285")
  for side in [-1,1]:
   p.b(side*8.84,-.147,0,6.8,.203,7.32,"cf9d5b" if dusk else "9ac96c")
   p.b(side*5.26,.024+version*.004,0,.48,.05,6.51,"ff7351" if version else "fff7e1")
   p.b(side*4.87,.009,0,.095,.022,6.47,"fff7e1")
   p.b(side*6.06,.245,0,.26,.14,6.55,"fff1d0")
   p.b(side*6.06,.103,0,.21,.14,6.55,"2b8a97")
   p.b(side*6.06,.32,0,.14,.68,.13,"51616c")
   p.oval(side*6.06,.68,0,.105,.07,.105,"fff6b2")
   p.b(side*1.69,.013,0,.11,.018,2.6,"fdf3ca")
  put("road"+str(version),p).visible=false
 Art.palm(p)
 put("palm",p).visible=false
 Art.tree(p)
 put("tree",p).visible=false
 Town.shop(p)
 put("shop",p).visible=false
 for i in COUNT:
  copy(i,"road"+str(i%2))
  if i%2==0:
   var o=copy("green"+str(i),"palm" if i%4 else "tree")
   o.scale=Vector3.ONE*(1.5 if i%4 else 2.4)
  if i%4==1:copy("town"+str(i),"shop").scale=Vector3.ONE*2.46
 for i in 4:
  var tone=g.scene.PAINT[i] if i else g.scene.player_color
  Art.car(p,tone)
  p.oval(-.03,.007,0,.776,.011,.427,"344359")
  p.oval(-.11,.653,0,.168,.155,.155,tone)
  p.oval(-.068,.663,0,.149,.077,.163,"29415b")
  p.b(-.24,.615,0,.047,.032,.262,"fff6e9")
  p.b(-.691,.616,0,.032,.056,.491,"fff9ea")
  p.b(-.704,.62,0,.023,.057,.113,tone)
  var car=put("car"+str(i),p)
  car.scale=Vector3.ONE*1.44
 for j in 2:
  var side=-1 if j==0 else 1
  p.oval(0,0,.41,.099,.094,.54,"4fd4f9")
  p.oval(0,0,.17,.124,.126,.334,"fffbc3")
  put("jet"+str(j),p)
 p.b(0,.027,0,2.95,.037,4.18,"258ed7")
 for j in 3:
  for side in [-1.,1.]:
   p.b(side*.52,.061,-1.15+j*1.09,1.32,.027,.348,"abf8ff",0,-side*28.)
 put("pad",p).visible=false
 for i in g.PADS.size():copy("pad"+str(i),"pad")
 for i in 20:
  for j in 2:
   p.b((i-9.5)*.522,.025,j*.521,.522,.023,.522,"faf9ef" if (i+j)%2 else "20364a")
   p.b((i-9.5)*.522,5.+j*.48,0,.522,.48,.28,"faf9ef" if (i+j)%2 else "20364a")
 for side in [-1,1]:
  p.b(side*5.65,2.9,0,.45,5.94,.44,"fb773f")
  p.b(side*5.66,5.44,0,.94,1.4,.68,"ffbd46")
 put("gate",p)
 finish(p)
 bends.resize(184)
 lanes.resize(184)

func track(d,lane=0.):
 var i=clampi(floori(d),0,182)
 var a=lerpf(bends[i],bends[i+1],d-i)
 var x=lerpf(lanes[i],lanes[i+1],d-i)
 return Transform3D(Basis(Vector3.UP,-atan(a)),Vector3(x,0,-d)).translated_local(Vector3.RIGHT*(WIDTH*lane))

func update(g):
 var distance=g.distance
 for i in range(1,184):
  bends[i]=bends[i-1]+g.turn(distance+i)*.009
  lanes[i]=lanes[i-1]+bends[i]
 var start=floori(distance/LENGTH)-2
 for j in COUNT:
  var i=posmod(start+j,COUNT)
  var d=(start+j)*LENGTH-distance
  var t=track(d)
  nodes[i].transform=t.scaled_local(Vector3(1.,1.,sqrt(1.+pow(bends[maxi(0,int(d))],2))))
  if i%2==0:
   var side=-1. if i%4 else 1.
   nodes["green"+str(i)].position=t*Vector3(side*7.87,-.05,0)
  if i%4==1:
   var shop=nodes["town"+str(i)]
   shop.position=t*Vector3(-9.44,-.05,0)
   shop.rotation.y=t.basis.get_euler().y+1.42
 for i in 4:
  var car=nodes["car"+str(i)]
  var d=0. if not i else g.rivals[i-1]-distance
  car.visible=d>=-4. and d<145.
  if not car.visible:continue
  var pose=track(d,g.lane if not i else g.positions[i-1])
  car.position=pose.origin+Vector3.UP*.045
  car.rotation.y=pose.basis.get_euler().y+PI*.5-(g.steering*.28 if not i else .035*sin(i+distance*.025))
  if i==0:
   car.rotation.x=.09*g.steering+g.bump*.18*sin(g.elapsed*27.)
   for j in 2:
    var flame=nodes["jet"+str(j)]
    flame.visible=g.nitro>0.
    flame.position=car.transform*Vector3(-.79,.168,-.161 if not j else .161)
    flame.rotation.y=car.rotation.y-PI*.5
    flame.scale.z=1.25+.41*sin(g.elapsed*31.+j*3.)
 for i in g.PADS.size():
  var pad=nodes["pad"+str(i)]
  var ahead=fposmod(g.PADS[i][0]-distance+6.,g.LAP)-6.
  pad.visible=ahead<132.
  if pad.visible:pad.transform=track(ahead,g.PADS[i][1])
 var line=fposmod(-distance+8.,g.LAP)-8.
 nodes.gate.visible=line<135.
 if nodes.gate.visible:nodes.gate.transform=track(line)
 camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 camera.fov=49.+minf(5.,g.nitro*5.)
 var x=WIDTH*g.lane
 camera.position=Vector3(x*.87,3.15,6.22) if g.racing else Vector3(-2.5,2.18,4.9)
 camera.look_at(Vector3(x*.81+g.turn(distance+12)*1.35,0.,-7.96) if g.racing else Vector3(.4,.63,-2.32))

func garage(h,g):
 if begin("showroom",Rect2(0,0,1000,450),"12465a"):
  ortho(9.,Vector3(0,3.4,10.),Vector3(0,.76,0))
  var p=painter()
  p.b(0,-.18,0.,22,.29,24,"0f384b")
  p.b(0,1.91,-3.75,22,5.19,.25,"1a5362")
  for n in 18:
   p.b(-10.2+n*1.2,2.28,-3.55,.033,5.,.135,"337583")
   p.b(-10.2+n*1.2,.632,-3.476,.599,.299,.05,"fff7cf" if n%2 else "153e4c")
  put("bay",p)
  for i in 3:
   var shade=g.scene.MODELS[i]
   var x=(i-1)*5.64
   p.tube(x,-.031,0.,2.176,.196,"ffe391" if g.model==i else "358795")
   p.tube(x,.083,0.,2.11,.055,"112e46")
   p.tube(x,.136,0.,1.807,.054,"397883")
   for t in 20:p.oval(x+2.*cos(t*PI/10.),.114,2.*sin(t*PI/10.),.039,.042,.039,"bcf8f4")
   put("podium"+str(i),p)
   Art.car(p,shade)
   p.oval(-.11,.653,0,.168,.155,.155,shade)
   p.oval(-.068,.663,0,.149,.077,.163,"29415b")
   put(i,p,Vector3(x,.18,0.)).scale=Vector3.ONE*1.75
  finish(p)
 for i in 3:nodes[i].rotation.y=-.54+.447*sin(h.time*1.34+i*.6)
 paint(h)

func render(h,g):
 if g.garage:return garage(h,g)
 if begin([g.dusk,g.model],Rect2(0,0,1000,450),"f6a185" if g.dusk else "94d9eb"):build(g)
 update(g)
 paint(h)

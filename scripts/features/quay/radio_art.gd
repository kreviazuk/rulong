extends "res://scripts/features/lights/live_stage.gd"

# In the orthographic booth a unit is one logical pixel. Convert a desired
# screen height to world Y at each shelf so the buttons track the models.
const PITCH = 0.23
const CREAM = "fff2ce"
const GOLD = "f8b74d"
const BRASS = "b86a36"
const WOOD = "914835"
const INK = "223544"
const JADE = "197877"
const MINT = "8cdbbf"
const BERRY = "d54449"
const BASE = -76.0
const REVERSE_ONLY = ["satchel","camera","book"]
var _pins := {}
var tuning := 0.12
var _night := false
var _kind := ""
var _phase := ""
var _since := 0.0

func _y(screen:float, depth:float) -> float:
 return (225.0-screen + depth*sin(PITCH))/cos(PITCH)

func setup(night:bool):
 if not begin("radio-night" if night else "radio-day",Rect2(0,0,610,450),"253965" if night else "83cfec"):
  return
 _night = night
 _kind = ""
 _phase = ""
 _pins.clear()
 var focus = Vector3(305,0,0)
 ortho(450.0,focus+Vector3(0,sin(PITCH),cos(PITCH))*1000,focus)
 for n in room.get_children():
  if n is WorldEnvironment:
   n.environment.ambient_light_color = Color("d8cdea" if night else "ecf8ff")
   n.environment.ambient_light_energy = 0.52 if night else 0.61
  if n is DirectionalLight3D:
   n.rotation_degrees = Vector3(-46,29,0)
   n.light_energy = 0.92 if night else 0.84
   n.light_color = Color("ffd99f" if night else "fff2dc")
 var rim = DirectionalLight3D.new()
 rim.rotation_degrees = Vector3(-24,-138,0)
 rim.light_color = Color("83b9f1" if night else "ffe4b9")
 rim.light_energy = 0.64
 room.add_child(rim)
 var p = _brush()
 _window(p)
 _shelves(p)
 _plant(p)
 _microphone(p)
 _receiver(p)
 put("studio",p)
 _light_pools(p)
 _moving_parts(p)
 for i in 3:
  var body = MeshInstance3D.new()
  room.add_child(body)
  nodes[i] = body
  var badge = MeshInstance3D.new()
  body.add_child(badge)
  nodes["badge%d"%i] = badge
 for mark in ["star","moon","heart"]:
  _emblem(p,mark,[-1,1])
  meshes[mark] = p._mesh()
  _emblem(p,mark,[-1])
  meshes[mark+"_back"] = p._mesh()
 finish(p)

func _brush():
 var p = painter()
 var cylinder = CylinderMesh.new()
 cylinder.height = 1
 cylinder.top_radius = 1
 cylinder.bottom_radius = 1
 cylinder.radial_segments = 32
 cylinder.rings = 0
 p.shapes[1] = cylinder.surface_get_arrays(0)
 p.mat.roughness = 0.64
 return p

func _stock(kind:String):
 _kind = kind
 if not meshes.has(kind):
  var p = _brush()
  # Body and enamel badges are separate shared meshes. Only the
  # badge varies between otherwise identical copies of a lost item.
  match kind:
   "mug": _mug(p)
   "flask": _flask(p)
   "satchel": _satchel(p)
   "camera": _camera(p)
   "book": _book(p)
   "cap": _cap(p)
  meshes[kind] = p._mesh()
  finish(p)
 for i in 3:
  nodes[i].mesh = meshes[kind]
  nodes["badge%d"%i].transform = _pins[kind]

func sync(items:Array, selected:int, angle:float, phase:String, clock:float):
 if items.is_empty() or not is_instance_valid(view):return
 if _kind != items[0].kind: _stock(items[0].kind)
 if phase != _phase or clock < _since:
  _phase = phase
  _since = clock
 var elapsed = clock - _since
 var happy = phase == "thanks"
 var wrong = phase == "wrong"
 var active = selected >= 0 and phase != "skipped" and phase != "done"
 var dial = clampf(tuning,0,1)
 nodes.needle.position.x = 292 + dial*98
 nodes.knob.rotation.z = 2.4-4.8*dial
 for i in 6:
  nodes["vu%d"%i].scale.y = 0.15 if phase=="ready" else 0.58+0.42*sin(clock*10.0+i*1.8)
 var hit = 195*selected+110
 for i in 3:
  var item = nodes[i]
  var badge = nodes["badge%d"%i]
  badge.mesh = meshes[items[i].mark+("_back" if _kind in REVERSE_ONLY else "")]
  var chosen = active and i == selected
  var lift = 0.0
  if chosen:
   lift = 9+sin(clock*3)*1.5
   if happy: lift += 11+absf(sin(elapsed*5))*exp(-elapsed*2)*20
  item.position = Vector3(110+195*i,BASE+lift,0)
  item.rotation = Vector3(0,angle if chosen else 0,0)
  if chosen and wrong: item.rotation.z = 0.145*sin(elapsed*30)*exp(-elapsed*4)
 for key in ["gold","green","red"]:
  var ring = nodes[key]
  ring.visible = active and key == ("green" if happy else ("red" if wrong else "gold"))
  ring.position.x = hit
 nodes.sparks.visible = active and happy
 nodes.sparks.position = Vector3(hit,0,0)
 nodes.sparks.rotation.z = 0.08*sin(elapsed*5.0)

# Rounded shells with an inset front and back bevel. Each loop follows the
# same counterclockwise outline, with a smooth normal across the corner.
func _tone(hex):
 var c = Color(hex)
 return c.lerp(c.srgb_to_linear(),0.54).darkened(0.055)

func _strip(p, a:int, b:int, count:int):
 for i in count:
  var j = (i+1)%count
  p.indices.append_array(PackedInt32Array([a+i,b+i,a+j,a+j,b+i,b+j]))

func _shell(p,x,y,z,w,h,d,r,color):
 var center = Vector3(x,y,z)
 var bevel = minf(r*0.56,d*0.35)
 var col = _tone(color)
 var start = p.vertices.size()
 for ring in 4:
  var back = -1 if ring<2 else 1
  var flat = ring==0 or ring==3
  var corner = r-bevel if flat else r
  for j in 4:
   var cx = w*0.5-r if j==0 or j==3 else r-w*0.5
   var cy = h*0.5-r if j<2 else r-h*0.5
   for i in 5:
    var v = Vector2.from_angle((j+i*0.25)*PI*0.5)
    p.vertices.append(center+Vector3(cx+v.x*corner,cy+v.y*corner,back*(d*0.5 if flat else d*0.5-bevel)))
    p.normals.append(Vector3(0,0,back) if flat else Vector3(v.x,v.y,0))
    p.colors.append(col)
  if ring: _strip(p,start+(ring-1)*20,start+ring*20,20)
 for i in range(1,19):
  p.indices.append_array(PackedInt32Array([start,start+i,start+i+1,start+60,start+61+i,start+60+i]))

# Revolve a radius / height profile. Allows open hollow rims and hems.
func _lathe(p,x,y,z,profile:Array,color,aspect:=1.0):
 var col = _tone(color)
 var start = p.vertices.size()
 for i in profile.size():
  var a = profile[maxi(0,i-1)]
  var b = profile[mini(profile.size()-1,i+1)]
  for j in 32:
   var v = Vector2.from_angle(j*TAU/32.0)
   p.vertices.append(Vector3(x+v.y*profile[i][0],y+profile[i][1],z+v.x*profile[i][0]*aspect))
   p.normals.append(Vector3(v.y*(b[1]-a[1]),a[0]-b[0],v.x*(b[1]-a[1])/aspect).normalized())
   p.colors.append(col)
  if i: _strip(p,start+(i-1)*32,start+i*32,32)

func _wire(p,a:Vector3,b:Vector3,r,color):
 var d = b-a
 p.stamp(1,(a+b)*0.5,Vector3(r,d.length()+0.5,r),color,Quaternion(Vector3.UP,d.normalized()).get_euler()*(180.0/PI))

func _window(p):
 # A miniature harbour beyond the glass, with a lighthouse and two headlands.
 var sea = _y(79,-490)
 p.b(305,sea-46,-490,650,94,6,"264576" if _night else "62cdd7")
 p.oval(82,sea-4,-478,128,24,10,"253852" if _night else "65b9a3")
 p.oval(510,sea-6,-478,99,16,14,"313f66" if _night else "7eb49d")
 p.oval(561,sea+54,-490,20,20,6,"f6efc0" if _night else "ffdd88")
 if _night:
  for i in 23:
   p.oval(12+i*27,sea+18+(i*37)%58,-486,1.6,1.6,1,"fff4bf")
 else:
  for x in [88,272,480]:
   p.oval(x,sea+50,-486,43,8,6,"faf6dd")
   p.oval(x+6,sea+54,-486,20,12,7,"fffce6")
 for i in 18:
  p.b(24+i*33,sea-(i*7)%17-5,-472,11+i%4*5,1.6,2,"77b0cd" if _night else "c0fcf1")
 for i in 4:
  p.tube(165,sea+9*i+15,-473,10-i*0.9,9,CREAM if i%2==0 else BERRY)
 p.tube(165,sea+49,-473,11,3,INK)
 p.tube(165,sea+55,-473,6,9,"fff5ab")
 p.oval(165,sea+60,-473,9,5,9,BERRY)
 p.tube(165,sea+23,-462,2.5,5,INK,0,90)
 for x in [6,203,408,604]:
  p.b(x,sea,-451,13,260,17,WOOD)
  p.b(x+3,sea,-441,4,260,4,"e59852")
 # Hanging brass lamp.
 var ly = _y(39,-314)
 p.tube(450,ly+56,-314,1.7,98,INK)
 p.oval(450,ly-3,-314,10,12,10,"fff293")
 _lathe(p,450,ly,-314,[[23,0],[21,6],[11,15],[7,17],[6,24],[0,24]],JADE)
 p.tube(450,ly,-314,23,3,GOLD)

func _shelves(p):
 var shelf = _y(149,-235)
 p.b(305,shelf-9,-265,652,18,207,"d18d56")
 p.b(305,shelf+2,-365,652,6,10,BRASS)
 for z in [-318,-262,-206]:
  p.b(305,shelf+0.2,z,652,0.3,4,"b57445")
 p.b(305,shelf-80,-258,640,146,24,"753d37")
 for i in 32:
  p.b(i*20,shelf-80,-242,14,145,10,"a46146")
 p.b(305,shelf-19,-163,650,6,8,BRASS)
 p.b(305,shelf-13,-159,650,3,4,GOLD)
 # Edge-lit timber display case.
 p.b(305,BASE-38,-70,650,20,370,"c68453")
 p.b(305,BASE-94,111,650,140,18,WOOD)
 p.b(305,BASE-24,116,650,10,12,BRASS)
 p.b(305,BASE-21,122,650,4,4,GOLD)
 for x in [110,305,500]:
  _shell(p,x,BASE-76,122,184,78,8,10,"b46541")
  _shell(p,x,BASE-76,126,174,68,6,9,"974a36")
  for dx in [-74,74]:
   p.tube(x+dx,BASE-48,130,3,3,GOLD,0,90)
  for part in [[86,-22,12,INK],[89,-16,4,BRASS],[88,-12,6,GOLD],[83,-7,9,JADE],[77,-3,5,MINT],[72,-1,2,"f8d597"]]:
   p.tube(x,BASE+part[1],0,part[0],part[2],part[3])


# A single, static gradient mesh gives the desk contact shadows and the
# lights their soft edges, without shadow maps or extra viewport passes.
func _pool(p,at:Vector3,w:float,h:float,color:String,strength:float,vertical:=false):
 var start = p.vertices.size()
 var col = Color(color)
 var up = Vector3.UP if vertical else Vector3.BACK
 for j in 3:
  var radius = [0.0,0.52,1.0][j]
  col.a = strength * [1.0,0.58,0.0][j]
  for i in 24:
   var v = Vector2.from_angle(i*TAU/24.0)
   p.vertices.append(at + radius*(Vector3.RIGHT*v.x*w + up*v.y*h))
   p.normals.append(Vector3.BACK if vertical else Vector3.UP)
   p.colors.append(col)
  if j: _strip(p,start+(j-1)*24,start+j*24,24)

func _light_pools(p):
 var shelf = _y(149,-235)+0.7
 for prop in [[84,72,68],[305,159,61],[516,62,66]]:
  _pool(p,Vector3(prop[0]-14,shelf,-249),prop[1],prop[2],"4b1920",0.63)
 for x in [209,401]:
  _pool(p,Vector3(x,shelf,-235),29,28,"2a1720",0.71)
 for x in [84,516]:
  _pool(p,Vector3(x,shelf,-235),48,48,"321421",0.75)
 for x in [110,305,500]:
  _pool(p,Vector3(x-4,BASE-27.2,-2),105,106,"421625",0.93)
  _pool(p,Vector3(x-4,BASE+0.75,0),69,66,"653228",0.87)
 if _night:
  _pool(p,Vector3(450,shelf,-249),126,92,"ffc24c",0.49)
  _pool(p,Vector3(450,_y(45,-285),-285),50,53,"ffb42f",0.39,true)
  _pool(p,Vector3(450,_y(45,-285),-285),21,21,"fff3ae",0.94,true)
  _pool(p,Vector3(165,_y(30,-450),-450),28,21,"ffce74",0.52,true)
  _pool(p,Vector3(561,_y(26,-460),-460),54,54,"ffeba5",0.30,true)
 var mat = p.mat.duplicate()
 mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.cull_mode = BaseMaterial3D.CULL_DISABLED
 put("pools",p).mesh.surface_set_material(0,mat)

func _plant(p):
 var y = _y(149,-235)
 p.tube(84,y+3,-234,35,6,WOOD)
 _lathe(p,84,y,-234,[[22,4],[27,9],[30,32],[33,33],[33,38],[24,38]],"ee8261")
 p.tube(84,y+30,-234,30.2,4,CREAM)
 p.tube(84,y+37,-234,28,2,WOOD)
 for i in 10:
  var x = i*10-45
  var h = 19+(i*23)%26
  p.oval(84+x,y+37+h*0.55,-233+i%4*4,10,h,11,["377e62","8fc056","4ca873"][i%3],-x*1.24)
 for i in 3:
  var x = 72+i*23
  var h = y+66-(i%2)*15
  for j in 5:
   p.oval(x+cos(j*TAU/5)*5,h+sin(j*TAU/5)*5,-204,4.5,4.5,2,CREAM)
  p.oval(x,h,-202,4,4,2,GOLD)

func _microphone(p):
 var y = _y(149,-235)
 p.tube(516,y+4,-235,33,8,INK)
 p.tube(516,y+9,-235,26,3,GOLD)
 p.tube(516,y+22,-235,5,29,INK)
 p.tube(516,y+20,-235,6,8,BRASS)
 _shell(p,516,y+32,-235,70,10,12,5,INK)
 for x in [484,548]:
  _shell(p,x,y+52,-235,8,45,12,4,INK)
  p.tube(x,y+67,-235,6,13,GOLD,90)
 _shell(p,516,y+68,-235,52,65,36,20,GOLD)
 _shell(p,516,y+68,-218,45,58,8,16,INK)
 for i in range(-3,4):
  _shell(p,516,y+68+7*i,-213,46-2*i*i,3,5,1.5,"edc47c")
 _shell(p,516,y+68,-210,6,54,5,3,GOLD)
 p.tube(516,y+68,-205,7,6,BRASS,0,90)
 p.tube(516,y+68,-201,4,3,"ff6554",0,90)

func _receiver(p):
 var y = _y(99,-235)
 for x in [209,401]:
  p.tube(x,y-47,-235,10,9,INK)
  p.tube(x,y+47,-235,8,9,BRASS)
 _wire(p,Vector3(399,y+48,-235),Vector3(365,y+95,-235),2,INK)
 p.oval(365,y+95,-235,4,4,4,GOLD)
 for x in [247,363]:
  _shell(p,x,y+53,-235,9,26,11,4,BRASS)
 _shell(p,305,y+67,-235,123,12,14,6,WOOD)
 _shell(p,305,y,-235,240,91,59,18,"187a76")
 _shell(p,305,y,-207,233,86,9,16,GOLD)
 _shell(p,305,y,-202,227,80,6,14,CREAM)
 p.tube(237,y,-197,36,5,BRASS,0,90)
 p.tube(237,y,-193,33,4,INK,0,90)
 for i in range(-4,5):
  _shell(p,237,y+i*7,-190,2*sqrt(1100-i*i*49),3.8,5,1.8,"d69254")
 p.tube(237,y,-184,10,7,BRASS,0,90)
 p.tube(237,y,-179,7,4,GOLD,0,90)
 _shell(p,341,y+17,-198,120,29,6,6,BRASS)
 _shell(p,341,y+17,-194,114,24,4,5,INK)
 for i in 25:
  var h = 11 if i%4==0 else 6
  p.b(292+i*98.0/24,y+25-h*0.5,-191,1.7,h,1.5,CREAM)
 p.b(341,y+10,-191,99,1,2,MINT)
 for x in [299,382]:
  p.tube(x,y-18,-198,17,8,BRASS,0,90)
  p.tube(x,y-18,-191,15,9,INK,0,90)
  p.tube(x,y-18,-185,12,5,GOLD,0,90)
  p.tube(x,y-18,-182,10,3,CREAM,0,90)
 p.b(295,y-12,-179,3,8,2,INK,32)
 _shell(p,341,y-18,-197,44,22,7,5,JADE)

func _moving_parts(p):
 var y = _y(99,-235)
 p.b(0,0,0,3,22,3,BERRY)
 p.oval(0,9,0,3,3,2,"ff5f3f")
 put("needle",p,Vector3(292,y+17,-188))
 p.b(0,6,0,3,8,2,INK)
 put("knob",p,Vector3(382,y-18,-179))
 p.b(0,7,0,3,14,3,MINT)
 put("vu0",p,Vector3(326,y-25,-191))
 for i in range(1,6): copy("vu%d"%i,"vu0",Vector3(326+i*6,y-25,-191))
 for key in ["gold","green","red"]:
  var tone = {"gold":"ffdf51","green":"4de5aa","red":"ff664a"}[key]
  var trim = Color(tone).darkened(0.28)
  _lathe(p,0,BASE,0,[[89,-15],[91,-11],[91,-7]],trim)
  _lathe(p,0,BASE,0,[[91,-7],[90,-5],[84,-2],[78,1]],tone)
  _lathe(p,0,BASE,0,[[78,1],[75,1],[74,-3]],CREAM)
  _shell(p,0,BASE-9,89,41,16,8,7,tone)
  p.b(0,BASE-8,94,10,10,2,INK,45)
  var ring = put(key,p)
  ring.visible = false
  ring.mesh.surface_set_material(0,p.mat.duplicate())
  var material = ring.mesh.surface_get_material(0)
  material.emission_enabled = true
  material.emission = Color(tone)
  material.emission_energy_multiplier = 0.15
 for i in 10:
  var a = i*TAU/10
  var r = 85 if i%2==0 else 95
  for j in 2: p.oval(sin(a)*r,cos(a)*r,10,3,10,3,CREAM if i%2 else GOLD,90*j)
 put("sparks",p).visible = false

# Two-sided enamel pins. Raised contours keep the three shapes legible on
# curved surfaces and from the back, even without their different colours.
func _icon(mark:String, inset:float) -> PackedVector2Array:
 var path = PackedVector2Array()
 if mark == "star":
  for i in 10:
   path.append(Vector2.from_angle(i*PI/5+PI/2)*(1.0 if i%2==0 else 0.48))
 elif mark == "moon":
  # Inset the two circular edges in opposite directions to keep a
  # continuous ivory stroke along the inside of the crescent.
  var outer = 1.0-inset
  var inner = 0.835+inset
  var x = (outer*outer-inner*inner+0.55*0.55)/1.1
  var start = acos(x/outer)
  var cut = acos((x-0.55)/inner)
  for i in 23:
   path.append(Vector2.from_angle(lerpf(start,TAU-start,i/22.0))*outer)
  for i in range(1,18):
   path.append(Vector2(0.55,0)+Vector2.from_angle(lerpf(-cut,cut-TAU,i/18.0))*inner)
 else:
  for i in 36:
   var a = i*TAU/36
   var x = sin(a)
   path.append(Vector2(-x*x*x,(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)+2)/16))
 return path

func _emblem(p,mark,sides):
 var color = {"star":"f39a15","heart":"e52d48","moon":"81c3ff"}[mark]
 for layer in 2:
  var path = _icon(mark,0.09*layer)
  var tris = Geometry2D.triangulate_polygon(path)
  for side in sides:
   var tone = _tone(CREAM if layer==0 else color)
   var offset = p.vertices.size()
   for pt in path:
    var pt2 = pt*(0.92 if layer==0 or mark=="moon" else 0.75)
    p.vertices.append(Vector3(pt2.x*side,pt2.y,side*(1+layer*0.025)))
    p.normals.append(Vector3(0,0,side))
    p.colors.append(tone)
   for i in range(0,tris.size(),3):
    p.indices.append_array(PackedInt32Array([offset+tris[i],offset+tris[i+2],offset+tris[i+1]]))

func _pin(p,x,y,depth,r):
 var sides = [-1] if _kind in REVERSE_ONLY else [-1,1]
 for s in sides:
  p.tube(x,y,(depth-5)*s,r+1.7,8,BRASS,0,90)
  p.tube(x,y,(depth-2)*s,r,3.5,INK,0,90)
 _pins[_kind] = Transform3D(Basis.from_scale(Vector3(r,r,depth)),Vector3(x,y,0))

func _mug(p):
 # Hollow ceramic rim, open handle and spotted reverse glaze.
 _lathe(p,-10,0,0,[[0,0],[40,0],[48,4],[54,14],[55,103],[54,109],[51,110],[48,109],[47,106],[47,20],[42,12],[0,12]],"5bc3be")
 _lathe(p,-10,0,0,[[55,101],[55.5,106],[54,110],[50,111],[46,109],[46,101]],CREAM)
 _lathe(p,-10,0,0,[[51,7],[54.5,14],[54.5,18]],JADE)
 for i in 15:
  var a = -PI*0.5+PI*i/14
  var at = Vector3(38+34*cos(a),56+33*sin(a),0)
  p.oval(at.x,at.y,at.z,8,8,9,JADE)
  if i>0:
   var b = a-PI/14
   _wire(p,Vector3(38+34*cos(b),56+33*sin(b),0),at,8,JADE)
 for s in [-1,1]:
  for i in 5: p.oval(-10+s*36,28+i*14,-41,4,4,4,CREAM)
  p.oval(-10+s*36,57,41,4,8,4,CREAM)
 _pin(p,-10,58,59,26)

func _flask(p):
 _lathe(p,0,0,0,[[0,0],[34,1],[39,5],[40,13],[40,94],[38,102],[26,113],[26,119],[0,119]],"f18854")
 p.tube(0,10,0,41,13,BERRY)
 p.tube(0,108,0,33,5,CREAM)
 p.tube(0,115,0,29,9,INK)
 p.tube(0,126,0,32,18,JADE)
 p.tube(0,136,0,30,4,MINT)
 for i in 20:
  var a = TAU*i/20
  p.tube(32*cos(a),126,32*sin(a),1.3,12,MINT)
 for i in 3:
  p.b(0,31+7*i,-40,29+9*i,3,4,CREAM)
  for s in [-1,1]: p.b(35*s,54+9*i,19,4,4,4,CREAM,45)
 _pin(p,0,68,45,22)

func _satchel(p):
 _shell(p,0,51,0,138,101,55,17,"a35534")
 _shell(p,0,48,26,128,87,15,12,"d98039")
 for s in [-1,1]:
  _shell(p,31*s,109,0,10,30,12,5,WOOD)
  _shell(p,68*s,53,0,15,54,40,7,WOOD)
  _shell(p,68*s,78,0,15,9,42,4,GOLD)
 _shell(p,0,122,0,72,12,11,5,BRASS)
 _shell(p,0,80,33,133,47,14,11,"e99449")
 for s in [-1,1]:
  _shell(p,44*s,57,40,17,83,6,8,WOOD)
  _shell(p,44*s,49,44,23,20,6,5,GOLD)
  _shell(p,44*s,49,47,15,12,3,3,WOOD)
  p.tube(44*s,30,44,3,3,GOLD,0,90)
  _shell(p,47*s,53,-29,16,84,7,8,"6d3932")
  for i in 7: p.b(47*s,25+i*10,-33,5,2,1,CREAM)
 _shell(p,0,32,-30,61,34,6,4,BRASS)
 _shell(p,0,32,-34,51,23,3,3,CREAM)
 for i in 3: p.b(0,27+i*5,-36,37-i*4,2,2,WOOD)
 _shell(p,0,61,41,32,25,6,6,GOLD)
 _shell(p,0,61,45,21,7,4,3,WOOD)
 p.tube(0,61,48,5,4,BRASS,0,90)
 _pin(p,0,72,34,22)

func _camera(p):
 _shell(p,0,53,0,150,104,49,14,"203846")
 _shell(p,0,86,0,152,39,52,13,"a9ced3")
 _shell(p,0,10,0,149,16,52,8,"87a8ad")
 _shell(p,0,105,0,54,22,44,8,"86acbd")
 p.tube(49,109,0,14,13,INK)
 p.tube(49,117,0,10,5,BERRY)
 _shell(p,-50,86,26,34,20,5,5,INK)
 _shell(p,-50,86,29,27,13,3,3,CREAM)
 p.tube(54,86,28,6,6,INK,0,90)
 p.tube(54,86,32,4,3,BERRY,0,90)
 for layer in [[44,33,17,INK],[40,45,9,GOLD],[37,51,8,"25323d"],[31,55,4,"4e7893"],[28,58,3,"1c2446"],[21,60,2,"123344"]]:
  p.tube(17,51,layer[1],layer[0],layer[2],layer[3],0,90)
 p.oval(4,65,62,8,6,2,"90e7ee",35)
 p.oval(29,37,62,4,4,2,CREAM)
 _shell(p,20,48,-26,90,62,6,7,INK)
 _shell(p,20,48,-30,80,52,4,5,"5cbed5")
 p.oval(40,60,-33,8,8,2,CREAM)
 _shell(p,20,32,-33,80,20,3,5,JADE)
 p.oval(-6,42,-35,13,10,2,"56aa6c")
 # A little of the caller's last photograph survives on the rear display.
 p.oval(23,33,-37,20,1.9,1,MINT)
 p.oval(23,40,-38,14,7,2,"ffe48a")
 p.oval(25,41,-40,7,4,1,GOLD,-12)
 p.oval(13,49,-39,7,7,2,"ffe48a")
 p.oval(6,47,-40,5,2,1,"ee743c")
 p.oval(11,50,-41,1.6,1.6,1,INK)
 _shell(p,0,94,-26,36,17,8,6,INK)
 for i in 6: p.b(-49,52-5*i,25,28,2,3,"496574")
 p.tube(-47,64,27,7,5,BRASS,0,90)
 p.tube(-47,64,32,4,6,BERRY,0,90)
 _pin(p,-46,42,31,20)

func _book(p):
 _shell(p,-49,67,0,17,134,42,8,"563456")
 _shell(p,4,67,0,96,126,35,4,CREAM)
 for s in [-1,1]:
  _shell(p,1,67,s*20,108,134,7,5,"6c5285")
  for x in [-40,43]:
   p.b(x,67,s*24,2,114,2,GOLD)
   for y in [11,123]: p.b(x,y,s*25,10,10,2,GOLD,45)
  for y in [11,123]:
   p.b(1, y,s*24,84,2,2,GOLD)
   p.b(1,67+(y-67)*0.71,s*24,16,2,2,CREAM)
 for i in 6: p.b(52,67,i*5-12,1.6,119,1.3,"e0b97a")
 p.b(30,115,26,9,38,3,BERRY)
 p.tube(0,82,26,14,3,GOLD,0,90)
 p.tube(0,82,28,9,2,"6c5285",0,90)
 p.b(0,56,26,5,32,3,GOLD)
 for y in [43,52]: p.b(6,y,26,13,5,3,GOLD)
 _pin(p,0,68,29,28)

func _cap(p):
 _lathe(p,0,0,0,[[0,1],[64,1],[71,6],[70,48],[63,73],[47,91],[24,100],[0,104]],"e75b53")
 p.oval(0,8,43,77,9,67,JADE)
 p.oval(0,12,42,75,7,66,MINT)
 p.tube(0,104,0,10,8,JADE)
 for side in [-1,1]:
  for i in 8:
   var a = i*PI/16
   p.oval(side*50*cos(a),42+61*sin(a),50*cos(a),2,4,2,CREAM)
  p.tube(side*65,55,0,5,9,BRASS,90)
  p.tube(side*68,55,0,3,6,INK,90)
 _shell(p,0,13,-68,69,24,9,10,JADE)
 for i in range(-2,3):
  p.tube(10*i,13,-73,3,2,CREAM,0,90)
 _pin(p,0,57,74,26)

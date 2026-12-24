extends RefCounted

# A stepped movie palace. All geometry is local to the centre of the floor.
const GOLD="e4ac5d"
const INK="263a46"
const RED="92243c"
const STONE="e7c29a"
const BULB="ff00ff"
const Parts=preload("res://scripts/features/coast_bridges.gd")
var body=Parts.new()
var lights=Parts.new()
var bulbs=Parts.new()

func build(s):
 var hall=Node3D.new()
 hall.name="Starlight"
 s.add_child(hall)
 _shell()
 _stage()
 _marquee()
 _poster(-6.34,"16546a","eb8551")
 _poster(6.34,"8e3445","efad51")
 var sphere=SphereMesh.new()
 sphere.radial_segments=8
 sphere.rings=5
 for part in [body,lights,bulbs]:
  var node=MultiMeshInstance3D.new()
  node.multimesh=part._mesh(sphere if part==bulbs else part.cube)
  node.material_override=s.pigment("ffcd85",.95) if part==lights else s.garden.garden
  node.visibility_range_end=[60.,89.,120.][s.quality]
  if part!=body:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  hall.add_child(node)
 var title=TextMesh.new()
 title.font=preload("res://assets/maple.ttf")
 title.font_size=56
 title.pixel_size=.019
 title.text="星 光 剧 场"
 title.depth=.038
 var letters=MeshInstance3D.new()
 letters.mesh=title
 letters.position=Vector3(0,3.97,4.12)
 letters.material_override=s.pigment("fff4bd",1.1)
 letters.visibility_range_end=[54.,78.,94.][s.quality]
 hall.add_child(letters)
 for side in [-1.,1.]:s.bulb(Vector3(50.+side*3.25,2.97,-66.94),"ffb264",6.3,6.8)
 return hall

func _box(x,y,z,w,h,d,tint):
 body._piece(Vector3(x,y,z),Vector3(w,h,d),tint)

func _lit(x,y,z,w,h,d):
 lights._piece(Vector3(x,y,z),Vector3(w,h,d),"ffffff")

func _shell():
 _box(0,3.55,0,17.34,7.1,5.88,STONE)
 _box(0,.25,0,17.54,.5,6.15,INK)
 for bar in [[3.25,.17,GOLD],[3.44,.16,RED],[6.9,.25,RED],[7.15,.18,INK],[7.29,.1,GOLD]]:
  _box(0,bar[0],0,17.6,bar[1],6.35,bar[2])
 _box(0,7.9,0,8.22,1.36,5.86,STONE)
 _box(0,8.64,0,8.44,.18,6.12,GOLD)
 for i in 3:
  _box(0,8.9+i*.39,0,6.7-1.6*i,.46,5.61,RED)
  _box(0,9.13+i*.39,0,6.8-1.6*i,.09,5.72,GOLD)
 for k in [-1.,1.]:
  for x in [4.4,8.32]:
   _box(k*x,3.48,0,.42,6.95,6.31,"b56141")
   _box(k*x,3.48,3.17,.086,6.95,.033,GOLD)
  for i in 3:
   var x=k*(5.42+i*.91)
   _box(x,5.24,0,.81,2.64,6.11,INK)
   _lit(x,5.24,0,.57,2.33,6.15)
   for y in [4.74,5.73]:_box(x,y,0,.75,.082,6.22,INK)
  _box(k*6.34,3.98,0,3.21,.13,6.36,GOLD)
  for z in [-1.72,0.,1.72]:
   for y in [1.8,5.21]:
    _box(k*8.69,y,z,.10,2.22,1.19,INK)
    _lit(k*8.75,y,z,.05,1.95,.96)
    for dy in [-.43,.43]:_box(k*8.78,y+dy,z,.03,.064,1.12,INK)
    _box(k*8.78,y,z,.03,2.,.061,INK)
 for i in 5:
  var x=(i-2)*1.45
  _box(x,4.88,-3.,1.23,4.65,.16,INK)
  _lit(x,4.88,-3.09,.94,4.34,.04)
  for y in [3.55,5.,6.36]:_box(x,y,-3.14,1.1,.12,.05,INK)
 _box(0,1.15,-3.08,2.77,2.3,.15,RED)
 _box(0,1.15,-3.17,.058,2.3,.04,GOLD)

func _stage():
 _box(0,1.51,3.,8.14,3.,.24,INK)
 for i in 4:
  var x=(i-1.5)*1.21
  _box(x,1.42,3.123,1.17,2.83,.046,GOLD)
  _box(x,1.42,3.157,1.09,2.74,.03,RED)
  _lit(x,1.75,3.18,.92,1.81,.02)
  _box(x,1.88,3.198,.031,1.79,.025,RED)
  _box(x,1.95,3.198,1.,.046,.025,RED)
  _box(x+(.43 if i%2==0 else -.43),1.18,3.21,.056,.45,.052,INK)
 for k in [-1.,1.]:
  for i in 8:
   _box(k*(2.61+.19*i),1.55,3.123,.193,3.,.112 if i%2 else .18,RED if i%2 else "cc3b41")
  _box(k*3.27,1.34,3.212,1.49,.128,.044,GOLD)

func _marquee():
 for bar in [[2.96,9.88,.17,1.22,INK],[3.11,9.76,.13,1.21,GOLD],[3.89,9.55,1.47,1.10,RED],[4.68,9.76,.16,1.21,GOLD],[4.83,9.97,.13,1.22,INK]]:
  _box(0,bar[0],3.55,bar[1],bar[2],bar[3],bar[4])
 for y in [3.30,4.51]:
  for i in 33:bulbs._piece(Vector3((i-16)*.28,y,4.118),Vector3.ONE*.103,BULB)
 for k in [-1.,1.]:
  for i in 3:_lit(k*3.65,3.66+i*.235,4.12,1.52-abs(i-1)*.45,.067,.05)
 # Recessed sunburst flanked by stepped wing accents.
 _box(0,6.72,3.0,7.9,3.6,.372,INK)
 for k in [-1.,1.]:
  for i in 6:
   var x=k*(3.57-.31*i)
   var h=1.32+.383*i
   _box(x,4.91+h*.5,3.14,.19,h,.13,GOLD)
   _lit(x,4.91+h*.5,3.217,.057,h-.12,.04)
 for i in 20:
  var a=TAU*i/20.
  var rad=Vector3(sin(a),cos(a),0)
  body._piece(Vector3(0,6.72,3.2)+rad*1.59,Vector3(.07,.33,.075),GOLD,Basis(Vector3.BACK,-a))
  bulbs._piece(Vector3(0,6.72,3.2)+rad*1.36,Vector3.ONE*.11,BULB)
 for i in 10:
  var v=_tip(i)
  var w=_tip(i+1)
  lights._piece((v+w)*.5,Vector3(v.distance_to(w)+.066,.136,.11),"ffffff",Basis(Vector3.BACK,atan2(w.y-v.y,w.x-v.x)))

func _tip(i):
 var a=TAU*i/10.
 return Vector3(0,6.72,3.28)+Vector3(sin(a),cos(a),0)*(1.15 if i%2==0 else .53)

func _poster(x,tint,sun):
 _box(x,1.76,3.,2.68,2.52,.2,INK)
 _box(x,1.76,3.11,2.51,2.37,.045,GOLD)
 _box(x,1.76,3.145,2.34,2.21,.03,tint)
 bulbs._piece(Vector3(x+.38,2.24,3.17),Vector3(.85,.85,.04),sun)
 for i in 7:
  var h=.45+posmod(i*7+int(x),11)*.084
  var at=x+(i-3)*.319
  _box(at,.71+h*.5,3.194,.31,h,.016,INK)
  for j in floori((h-.2)*5):_lit(at,.92+.182*j,3.207,.093,.067,.016)
 _lit(x,2.93,3.148,2.31,.059,.078)

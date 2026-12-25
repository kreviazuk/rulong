extends RefCounted

# Local +Z is the processional way. Keep the court separate so an obelisk
# between the lens and the player never takes the whole pyramid with it.
const Batch=preload("res://scripts/features/coast_batch.gd")
const STONE=["ffda96","f7cc8e","f4c27a","facd82","ffdb9e","ebba78"]
const JOINT="bb804b"
const IVORY="fff1c0"
const GOLD="ffc151"
const TEAL="249b99"
const LAPIS="1e4e66"
const RED="cb5037"
const LIGHT="ffe2a0"
const SIDES=[-1.,1.]
var boxes=Batch.new()
var drums=Batch.new()
var tube=CylinderMesh.new()
var stone=SurfaceTool.new()

func build(s,base:Vector3):
 tube.height=1.
 tube.radial_segments=20
 tube.rings=0
 var body=Node3D.new()
 body.name="SunPyramid"
 body.position=base
 s.add_child(body)
 _masonry(s,body)
 var door=_gate(s,body)
 var ground=Vector2(base.x,base.z)
 s.clip_boxes.append(Rect2(ground-Vector2.ONE*16.39,Vector2.ONE*32.78))
 s.clip_boxes.append(Rect2(ground+Vector2(-5.32,16.),Vector2(10.64,5.84)))
 s.district.landmarks.append([AABB(base+Vector3(-16,0,-16),Vector3(32,21.3,32)),body])
 s.district.landmarks.append([AABB(base+Vector3(-4.92,0,16),Vector3(9.84,6.76,3.)),door])
 var pillar=_obelisk()
 for side in SIDES:
  var p=base+Vector3(6.8*side,0,24.5)
  var monument=MeshInstance3D.new()
  monument.name="Obelisk"
  monument.position=p
  monument.mesh=pillar
  monument.material_override=s.mat(2)
  s.add_child(monument)
  _inlay(s,monument)
  s.district.landmarks.append([AABB(p-Vector3(1,0,1),Vector3(2,8.4,2)),monument])
  s.clip_boxes.append(Rect2(Vector2(p.x,p.z)-Vector2.ONE*1.42,Vector2.ONE*2.84))
  s.bulb(p+Vector3(-side*.69,.71,1.36),"ffb558",6.3,7.2)
 _court(s,base)

# A square frustum band. Subdivide each face for irregular, staggered stone
# joints without any hidden backs, coplanar decals or per-block draw calls.
func _band(y,r,top,rim,tint,course=-1):
 for side in 4:
  var turn=Basis(Vector3.UP,side*PI*.5)
  var a=turn*Vector3(-r,y,r)
  var b=turn*Vector3(-rim,top,rim)
  var end_a=turn*Vector3(r,y,r)
  var end_b=turn*Vector3(rim,top,rim)
  var count=ceili(r*1.16) if course>=0 else 1
  var shift=.38 if course%2 else -.31
  var left=a
  var upper=b
  for i in count:
   var t=1. if i==count-1 else (i+1.+shift+.09*sin(i*3.74+course))/count
   var gap=0. if i==count-1 else .019/r
   var c=a.lerp(end_a,t-gap)
   var d=b.lerp(end_b,t-gap)
   var color=tint if course<0 else STONE[posmod(i*5+course*7+side+floori(i*.47),STONE.size())]
   _face(left,upper,d,c,color)
   left=a.lerp(end_a,t)
   upper=b.lerp(end_b,t)
   if gap>0.:_face(c,d,upper,left,JOINT)

func _face(a,b,c,d,tint):
 stone.set_color(Color(tint).srgb_to_linear())
 stone.add_vertex(a)
 stone.add_vertex(b)
 stone.add_vertex(d)
 if b!=c:
  stone.add_vertex(d)
  stone.add_vertex(b)
  stone.add_vertex(c)

func _finish_stone():
 stone.generate_normals()
 stone.index()
 return stone.commit()

func _masonry(s,parent):
 stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 stone.set_smooth_group(-1)
 for i in 28:
  var y=i*.66
  var r=16.-i*.5
  _band(y,r,y+.039,r-.023,JOINT)
  _band(y+.039,r-.023,y+.62,r-.351,IVORY,i)
  _band(y+.62,r-.351,y+.66,r-.393,"ffe7b4")
  _band(y+.66,r-.393,y+.66,r-.5,"f5cd8c")
 # A narrow enamel collar and luminous thread beneath the capstone.
 _band(18.48,2.,18.72,1.82,LAPIS)
 _band(18.72,1.82,18.79,1.77,LIGHT)
 _band(18.79,1.77,19.06,1.57,TEAL)
 _band(19.06,1.57,19.19,1.47,GOLD)
 var sides=MeshInstance3D.new()
 sides.mesh=_finish_stone()
 sides.material_override=s.mat(2)
 parent.add_child(sides)
 stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 stone.set_smooth_group(-1)
 _band(19.19,1.47,21.25,0.,GOLD)
 var cap=MeshInstance3D.new()
 cap.mesh=_finish_stone()
 cap.material_override=s.pigment("ffb329",1.16)
 parent.add_child(cap)

func _detail(s,parent):
 for pair in [[boxes,boxes.cube],[drums,tube]]:
  if pair[0].pieces.is_empty():continue
  var node=MultiMeshInstance3D.new()
  node.multimesh=pair[0]._mesh(pair[1])
  node.material_override=s.mat(2)
  node.layers=4
  node.visibility_range_end=[71.,107.,158.][s.quality]
  if s.quality==0:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)

func _disc(y,z,d,tint):
 drums._piece(Vector3(0,y,z),Vector3(d,.077,d),tint,Basis(Vector3.RIGHT,PI*.5))

func _gate(s,parent):
 var door=Node3D.new()
 door.name="SunGate"
 parent.add_child(door)
 # Shallow steps and two low parapets with bronze lamp bowls.
 boxes._box(0,.59,16.15,9.84,1.18,5.4,JOINT)
 boxes._box(0,1.214,16.2,9.92,.115,5.48,IVORY)
 for i in 7:
  var h=(i+1)*.158
  boxes._box(0,h*.5,21.31-.38*i,7.92,h,.375,STONE[i%3])
  boxes._box(0,h-.031,21.49-.38*i,7.94,.062,.091,IVORY)
 for side in SIDES:
  var x=4.44*side
  boxes._box(x,.704,20.06,.94,1.41,2.91,STONE[2])
  boxes._box(x,1.447,20.06,1.04,.11,2.99,IVORY)
  for row in [[1.55,.77,.12,LAPIS],[1.68,.54,.16,GOLD],[1.81,.88,.14,RED],[1.94,1.02,.14,GOLD],[2.096,.82,.205,LIGHT]]:
   drums._piece(Vector3(x,row[0],20.8),Vector3(row[1],row[2],row[1]),row[3])
  s.bulb(parent.position+Vector3(x,2.38,20.7),"ffad54",6.9,8.8)
 # The bronze double door is sealed by a raised sun disc.
 boxes._box(0,3.38,14.2,9.25,4.22,6.11,"342538")
 for side in SIDES:
  boxes._box(.80*side,3.26,17.28,1.555,3.91,.13,LAPIS)
  for j in 5:boxes._box(side*(.182+j*.304),3.26,17.36,.247,3.78,.052,"207278")
  for y in [1.57,2.02,4.59,5.02]:boxes._box(side*.80,y,17.422,1.52,.092,.086,GOLD)
  boxes._box(.069*side,3.26,17.44,.082,3.86,.064,GOLD)
  boxes._box(side*1.83,3.36,17.52,.47,4.16,.81,GOLD)
  boxes._box(side*1.83,3.36,17.986,.29,4.16,.143,TEAL)
  # Painted column shafts and broad papyrus capitals.
  boxes._box(side*3.36,3.36,17.25,2.59,4.16,1.16,STONE[0])
  for row in [[1.52,1.46,.47,LAPIS],[1.84,1.29,.19,RED],[3.32,1.08,2.79,IVORY],[4.78,1.13,.14,GOLD],[4.981,1.29,.263,TEAL],[5.19,1.49,.16,LAPIS],[5.344,1.66,.15,GOLD]]:
   drums._piece(Vector3(side*3.34,row[0],17.97),Vector3(row[1],row[2],row[1]),row[3])
  for y in [2.12,2.29,4.31,4.49]:
   drums._piece(Vector3(side*3.34,y,17.97),Vector3(1.107,.098,1.107),TEAL)
 _disc(3.38,17.519,1.49,GOLD)
 _disc(3.38,17.61,1.22,RED)
 _disc(3.38,17.69,.97,LIGHT)
 # The spreading wings repeat the blue and red bands on the obelisks.
 boxes._box(0,6.,14.53,9.77,1.19,8.37,LAPIS)
 for y in [5.47,6.53]:boxes._box(0,y,14.49,9.84,.13,8.54,GOLD)
 boxes._box(0,6.725,14.47,10.12,.25,8.88,IVORY)
 for side in SIDES:
  for j in 14:
   var turn=Basis(Vector3.BACK,-side*(.21+j*.03))
   var hue=[TEAL,"61c9b4","30969e",GOLD][j%4]
   boxes._piece(Vector3((.73+j*.253)*side,5.94+j*.016,18.761),Vector3(.193,.59-.018*j,.09),hue,turn)
  boxes._piece(Vector3(side*2.46,6.25,18.815),Vector3(3.96,.124,.10),GOLD,Basis(Vector3.BACK,side*.049))
 _disc(6.,18.845,1.31,GOLD)
 _disc(6.,18.93,1.055,RED)
 _disc(6.,19.02,.744,LIGHT)
 _detail(s,door)
 return door

func _obelisk():
 stone.begin(Mesh.PRIMITIVE_TRIANGLES)
 stone.set_smooth_group(-1)
 var y=0.
 var radius=1.03
 for layer in [[.32,1.03,JOINT],[.43,.923,IVORY],[.86,.852,LAPIS],[.93,.836,GOLD],
   [1.19,.668,STONE[1]],[1.31,.66,TEAL],[1.39,.65,GOLD],[6.96,.397,STONE[0]],
   [7.12,.39,TEAL],[7.19,.382,LIGHT],[7.36,.376,LAPIS],[8.27,0.,GOLD]]:
  _band(y,radius,layer[0],layer[1],layer[2])
  y=layer[0]
  radius=layer[1]
 return _finish_stone()

func _inlay(s,parent):
 # A repeating lozenge pattern follows the taper on all four faces.
 for side in 4:
  var turn=Basis(Vector3.UP,side*PI*.5)
  var lean=turn*Basis(Vector3.RIGHT,-.0454)
  for i in 6:
   var y=1.94+i*.862
   var r=.65-(y-1.39)*.0454
   var p=turn*Vector3(0,y,r+.014)
   boxes._piece(p,Vector3(.418,.418,.046),TEAL if i%2 else LAPIS,lean*Basis(Vector3.BACK,PI*.25))
   boxes._piece(p+turn*Vector3.BACK*.028,Vector3(.213,.213,.037),GOLD if i<5 else LIGHT,lean*Basis(Vector3.BACK,PI*.25))
   boxes._piece(p+lean*Vector3.UP*.383,Vector3(.434,.069,.04),RED,lean)
 _detail(s,parent)

func _court(s,base):
 var paving=Node3D.new()
 paving.name="ProcessionalWay"
 paving.position=base
 s.add_child(paving)
 for i in 10:
  var z=21.964+i*.93
  for j in range(-3,4):
   boxes._box(j*1.04,.003,z,1.021,.026,.913,STONE[(i*3+j+5)%STONE.size()])
  for side in SIDES:
   boxes._box(side*3.835,.004,z,.364,.028,.91,TEAL if i%2 else LAPIS)
   boxes._box(side*4.082,.004,z,.105,.028,.91,IVORY)
 _detail(s,paving)

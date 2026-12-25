extends "res://scripts/features/coast_batch.gd"

# Anchors in the local coordinates of the fascias in art/houses.py.
# These are decorative, with the same ownership and occlusion as the house.
const SIGNS={
 "home":["HOME",2.779,2.749,1.816,.582,"26564e"],
 "market":["MARKET",3.379,2.034,4.088,.931,"1d6045"],
 "inn":["INN",3.515,2.113,1.881,.837,"783b2d"],
 "bakery":["BAKERY",3.426,2.082,4.029,.868,"922f43"],
 "clinic":["CLINIC",3.086,2.21,3.584,.829,"28767a"],
 "school":["SCHOOL",3.254,2.272,2.67,.859,"303e59"],
 "garage":["GARAGE",3.329,2.127,3.655,.833,"a53929"],
 "bank":["BANK",3.726,2.459,3.498,.813,"1c344b"],
 "library":["LIBRARY",3.972,2.185,4.193,.829,"225248"],
 "florist":["FLORIST",3.218,2.116,4.165,.82,"953250"],
 "diner":["DINER",3.337,2.253,3.635,.871,"a7222e"],
 "post":["POST",3.376,2.178,2.705,.883,"aa3033"],
 "museum":["MUSEUM",3.486,2.369,4.238,.833,"274744"],
 "station":["STATION",3.234,2.079,4.174,.784,"1e3a50"],
 "arcade":["ARCADE",3.134,2.381,4.206,.848,"244e62"]
}
const IVORY="fff1cc"
const BRASS="e7b775"
const WOOD="664334"
const GLOW="ffe2a0"
const SIDES=[-1.,1.]
const TRIM=["355f51","814235","33586c","39746c","994d3a","45694c"]
const TERRA=["a94931","b9553a","c96141","c45c3e"]
const PLUM=["70354a","803f54","954559","8f3c50"]
const SEA=["26726c","32837b","449588","398476"]
const SLATE=["34526e","446581","587991","4a6c89"]
# Eave, rise, hip inset and slip colours. Preserve the glass conservatory,
# clock tower, flat and front-gabled roofs.
const PITCH={
 "bakery":[3.937,1.613,0.,PLUM], "post":[4.128,1.309,1.721,TERRA],
 "home":[5.15,1.55,1.75,SLATE], "market":[3.94,.998,.36,SEA],
 "library":[4.487,1.637,1.531,SEA], "school":[4.687,1.06,1.295,SLATE],
 "station":[3.67,1.528,.473,SLATE],
 "cottage0":[3.16,1.56,1.12,TERRA],"cottage2":[4.95,1.56,1.12,SLATE],
 "cottage3":[3.16,1.56,1.12,SEA],"cottage5":[4.95,1.56,1.12,SEA]
}
var roofs={}
var shingles
var porches={}

func _batch(s,model,label,distances):
 var trim=MultiMeshInstance3D.new()
 trim.name=label
 trim.layers=model.layers
 trim.material_override=s.mat(2)
 trim.visibility_range_end=distances[s.quality]
 if s.quality==0:trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 model.add_child(trim)
 return trim

func build(s,model,key,id):
 var roof="cottage3" if key=="arcade" else key
 if PITCH.has(roof):
  if not roofs.has(roof):roofs[roof]=_roof(PITCH[roof])
  var tiles=_batch(s,model,"RoofTiles",[14.,26.,40.])
  tiles.multimesh=roofs[roof]
  tiles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if id>=1:
  var panel=_batch(s,model,"ShopName",[26.,47.,68.])
  _fascia(s,panel,SIGNS[key])
  panel.multimesh=_mesh(cube)
 else:
  var index=key.right(1).to_int()
  var style=posmod(roundi(model.position.x/5.+model.position.z/4.),3)
  var code=index*3+style
  if not porches.has(code):
   _porch(index,style)
   porches[code]=_mesh(cube)
  var porch=_batch(s,model,"Porch",[16.,29.,43.])
  porch.multimesh=porches[code]
  # The same flower-box mesh as the terrace, mounted to the existing sills.
  for side in SIDES:
   var flowers=MeshInstance3D.new()
   flowers.mesh=s.mesh_for("far_planter")
   flowers.material_override=s.mat(3)
   flowers.position=Vector3(2.04*side,.73,2.32)
   flowers.scale=Vector3(.90,.92,.86)
   flowers.layers=model.layers
   flowers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   flowers.visibility_range_end=[10.,17.,24.][s.quality]
   model.add_child(flowers)

func _fascia(s,panel,sign):
 var y=sign[1]
 var z=sign[2]+.155
 var w=sign[3]
 var h=sign[4]
 var wide=w>3.12
 var face=sign[5]
 _box(0.,y,z-.045,w-.058,h-.047,.128,WOOD)
 _box(0.,y,z+.028,w-.081,h-.067,.044,face)
 for dir in SIDES:
  _box(0.,y+dir*(h*.5-.073),z+.058,w-.156,.021,.019,BRASS)
  var edge=dir*(w*.5-.088)
  _box(edge,y,z+.057,.022,h-.13,.023,BRASS)
  var size=.076 if wide else .05
  _piece(Vector3(edge-dir*.105,y,z+.071),Vector3(size,size,.027),IVORY,Basis(Vector3.BACK,PI*.25))
  if wide:
   # Paired leaves beside the name, with a thin brass midrib.
   _box(edge-dir*.32,y,z+.071,.26,.018,.02,BRASS)
   for i in 2:
    for up in SIDES:
     _piece(Vector3(edge-dir*(.244+i*.117),y+up*.057,z+.074),Vector3(.052,.135,.022),BRASS,Basis(Vector3.BACK,dir*up*.82))
 var lettering=" ".join(sign[0].split("")) if wide else sign[0]
 _words(s,panel,lettering,Vector3(0,y,z+.09),w-(1.26 if wide else .55),h*.51,0.,IVORY)

func _porch(i,style):
 var levels=i%3
 var paint=TRIM[i]
 var eave=[3.16,4.62,4.95][levels]
 # Painted jambs, recessed timber panels and a copper mail slot.
 for dir in SIDES:
  _box(dir*.687,1.30,2.057,.076,2.33,.21,paint)
  _box(dir*.688,.345,2.074,.123,.38,.228,WOOD)
  for y in [.55,2.31]:
   _box(dir*.69,y,2.08,.103,.062,.256,BRASS)
 _box(0,.87,2.235,.451,.094,.044,BRASS)
 _box(0,.873,2.259,.366,.043,.01,"58392d")
 _box(0,2.473,2.148,1.55,.11,.413,paint)
 _box(0,2.525,2.24,1.61,.051,.34,BRASS)
 for k in 9:
  _box((k-4)*.193,2.61,2.271,.188,.089,.83,paint if style!=1 or k%2==0 else IVORY,.21)
 for dir in SIDES:
  # Lit glass, bronze frame and a folded curtain on each window.
  _box(dir*.956,2.015,2.26,.175,.201,.175,GLOW)
  var x=dir*2.04
  for n in 1 if levels==0 else 2:
   var y=1.5+n*2.07
   var h=1.29-n*.19
   for side in SIDES:
    _box(x+side*.68,y,2.071,.082,h+.215,.09,paint)
    for j in 3:
     _box(x+side*(.587-.056*j),y,2.062,.06,h,.024,["f0cd9c","d49773","ffedc7"][j])
   _box(x,y+.16,2.087,1.25,.042,.043,IVORY)
   _box(x,y,2.087,.046,h,.043,IVORY)
   if n==1 and style!=0:
    _box(x,2.83,2.246,1.77,.13,.571,paint)
    _box(x,3.196,2.514,1.77,.059,.081,BRASS)
    for j in 9:
     _box(x+(j-4)*.206,3.03,2.507,.039,.35,.047,paint)
  var post=dir*3.15
  _box(post,eave*.5,2.001,.096,eave-.1,.105,paint)
  for y in [.46,eave-.313]:
   _box(post,y,2.024,.137,.087,.128,BRASS)
  # Sills and shade hoods on the return walls face the north/south lanes.
  for z in [-1.10,.85]:
   for n in 1 if levels==0 else 2:
    var y=1.48+2.03*n
    _box(dir*3.31,y-.72,z,.246,.096,1.31,paint)
    _box(dir*3.32,y+.755,z,.326,.091,1.35,paint)
    for side in SIDES:
     _box(dir*3.278,y,z+.573*side,.101,1.44,.062,WOOD)
    if style==2 and n==0:
     for j in 6:_box(dir*3.365,y+.4+j*.052,z,.087,.035,1.11,BRASS)

# Shallow overlapping scallops. The tile's lip sits above the next course.
func _tile():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rim=[Vector3(-.5,0.,-.5),Vector3(.5,0.,-.5),Vector3(.5,0.,.31),Vector3(.32,0.,.45),Vector3(0,0.,.5),Vector3(-.32,0.,.45),Vector3(-.5,0.,.31)]
 for k in rim.size():
  var a=rim[k]
  var b=rim[(k+1)%rim.size()]
  for p in [Vector3.UP*.034,a,b,a,a-Vector3.UP*.085,b,b,a-Vector3.UP*.085,b-Vector3.UP*.085]:st.add_vertex(p)
 st.generate_normals()
 return st.commit()

func _roof(spec):
 if not shingles:shingles=_tile()
 var slope=atan2(spec[1],2.27)
 var rows=10
 var step=Vector2(spec[1],2.27).length()/rows
 var up=Basis(Vector3.RIGHT,slope)
 for row in rows:
  var t=(row+.47)/rows
  var half=3.5-spec[2]*t
  var count=roundi(half*2/.336)
  var w=half*2/count
  for k in count:
   var x=-half+(k+.5)*w
   var p=Vector3(x,spec[0],2.13)+up*Vector3(0,.058,-step*(row+.47))
   var col=spec[3][(k*31+row*11+k*row*7)%4]
   _piece(p,Vector3(w*.992,.34,step*1.28),col,Basis(Vector3.RIGHT,slope-.073))
 return _mesh(shingles)

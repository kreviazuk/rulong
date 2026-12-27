extends RefCounted

# Local +Z is the rostrum, +Y the dorsal side. Loft all the contours into
# a single surface so the spine shader also carries the fins, eyes and jaw.
const DOLPHIN=["235878","60a6c4","eef8ed"]
const WHALE=["253d5c","476986","c2dce0"]
var verts=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var faces=PackedInt32Array()

func build(large:bool)->ArrayMesh:
 if large:_humpback()
 else:_bottlenose()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=verts
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=faces
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 return mesh

# Each section specifies the center and two transverse radii. Winding
# follows the two section axes and the direction of travel along the loft.
func _loft(rows:Array,u:Vector3,v:Vector3,palette:Array,steps:int=14):
 var base=verts.size()
 var ink=[]
 for hex in palette:ink.append(Color(hex).srgb_to_linear())
 for row in rows:
  var c=Vector3(row[0],row[1],row[2])
  for i in steps:
   var angle=TAU*i/steps
   var rib=u*cos(angle)*row[3]+v*sin(angle)*row[4]
   verts.append(c+rib)
   var color=ink[0]
   if ink.size()==3:
    # The pale belly curls up to the corners of the mouth.
    var h=cos(angle) if u==Vector3.UP else sin(angle)
    var edge=-.38+.12*sin(c.z*2.)+.19*smoothstep(.55,1.1,c.z)
    color=ink[1].lerp(ink[0],smoothstep(.0,.74,h))
    color=color.lerp(ink[2],1.-smoothstep(edge-.13,edge+.08,h))
   colors.append(color)
 for j in rows.size():
  var start=base+j*steps
  for i in steps:
   var a=start+i
   var b=start+(i+1)%steps
   var tangent=verts[b]-verts[start+(i+steps-1)%steps]
   var spine=verts[a+steps if j+1<rows.size() else a]-verts[a-steps if j>0 else a]
   normals.append(tangent.cross(spine).normalized())
   if j>0:faces.append_array(PackedInt32Array([a-steps,a,b,a-steps,b,b-steps]))

func _oval(center:Vector3,scale_by:Vector3,hex:String,steps:int=10):
 var rows=[]
 for i in 7:
  var a=lerpf(-1.56,1.56,float(i)/6.)
  rows.append([center.x,center.y,center.z+sin(a)*scale_by.z,scale_by.x*cos(a),scale_by.y*cos(a)])
 _loft(rows,Vector3.RIGHT,Vector3.UP,[hex],steps)

func _eye(side:float,x:float,y:float,z:float,r:float):
 var at=Vector3(side*x,y,z)
 _oval(at,Vector3(.66,.95,1.18)*r,"132437")
 _oval(at+Vector3(side*.57,.36,.29)*r,Vector3.ONE*r*.28,"f3ffff",7)

func _bottlenose():
 _loft([
  [0,0,-1.38,.025,.033],[0,0,-1.21,.065,.095],[0,.012,-.97,.09,.15],
  [0,.024,-.71,.14,.205],[0,.022,-.39,.225,.276],[0,0,-.08,.307,.342],
  [0,0,.25,.338,.355],[0,.005,.53,.314,.331],[0,.012,.77,.252,.26],
  [0,.008,.92,.184,.195],[0,-.008,1.02,.137,.14],[0,-.055,1.08,.1,.075],
  [0,-.067,1.22,.09,.062],[0,-.051,1.36,.073,.055],[0,-.047,1.4,.034,.032],
  [0,-.047,1.418,.004,.004]
 ],Vector3.RIGHT,Vector3.UP,DOLPHIN,24)
 _loft([
  [0,.207,-.15,.33,.07],[0,.335,-.165,.213,.054],[0,.46,-.226,.121,.032],
  [0,.56,-.309,.068,.022],[0,.632,-.42,.009,.006]
 ],Vector3.BACK,Vector3.RIGHT,["224e6d"])
 for s in [-1.,1.]:
  _eye(s,.255,.015,.738,.051)
  _loft([
   [.254*s,-.036,.724,.012,.009],[.211*s,-.086,.846,.011,.009],
   [.145*s,-.097,.973,.01,.008],[.099*s,-.089,1.066,.009,.009],
   [.085*s,-.087,1.22,.009,.008],[.061*s,-.075,1.36,.006,.006]
  ],Vector3.RIGHT,Vector3.UP,["183655"],7)
  # Scimitar flippers and swept, forked horizontal flukes.
  _loft([
   [.19*s,-.136,.29,.082,.173],[.324*s,-.171,.23,.048,.151],
   [.472*s,-.218,.064,.03,.108],[.584*s,-.28,-.121,.02,.056],
   [.631*s,-.315,-.249,.006,.009]
  ],Vector3.UP,Vector3.BACK*s,["2c6386","4b88a8","a3cbcf"])
  _loft([
   [0,0,-1.276,.052,.139],[.12*s,.008,-1.304,.045,.178],
   [.251*s,.013,-1.348,.037,.134],[.393*s,.033,-1.438,.021,.083],
   [.497*s,.07,-1.548,.005,.006]
  ],Vector3.UP,Vector3.BACK*s,["235477","4d83a1","b6d4d5"])
 _oval(Vector3(0,.354,.306),Vector3(.043,.008,.026),"1f4051")

func _humpback():
 _loft([
  [0,.01,-5.13,.19,.12],[0,.02,-4.61,.295,.39],[0,.065,-4.03,.378,.51],
  [0,.104,-3.36,.515,.664],[0,.04,-2.47,.718,.863],[0,0,-1.46,.984,1.075],
  [0,0,-.29,1.247,1.208],[0,0,.89,1.342,1.226],[0,.023,1.92,1.267,1.184],
  [0,.031,2.75,1.118,1.039],[0,-.015,3.41,.978,.823],
  [0,-.063,4.08,.825,.581],[0,-.092,4.61,.598,.384],
  [0,-.08,4.93,.392,.252],[0,-.09,5.081,.214,.161],[0,-.09,5.16,.02,.018]
 ],Vector3.RIGHT,Vector3.UP,WHALE,28)
 _loft([
  [0,.76,-2.47,.71,.21],[0,.956,-2.51,.497,.137],
  [0,1.205,-2.65,.211,.078],[0,1.393,-2.81,.029,.024]
 ],Vector3.BACK,Vector3.RIGHT,["233854"])
 for s in [-1.,1.]:
  _eye(s,1.108,-.057,2.78,.103)
  _oval(Vector3(.111*s,1.217,1.72),Vector3(.057,.033,.176),"152536")
  _loft([
   [1.*s,-.137,2.92,.046,.036],[1.037*s,-.186,3.081,.044,.031],
   [.952*s,-.245,3.41,.042,.032],[.8*s,-.213,4.08,.036,.032],
   [.588*s,-.167,4.61,.031,.025],[.383*s,-.141,4.93,.024,.024]
  ],Vector3.RIGHT,Vector3.UP,["162737"],8)
  for dot in [[.73,.7,3.029],[.557,.59,3.61],[.399,.47,4.03],[.243,.302,4.52],[.117,.18,4.89]]:
   _oval(Vector3(dot[0]*s,dot[1],dot[2]),Vector3(.079,.076,.112),"537792",7)
  _loft([
   [.95*s,-.336,1.1,.222,.62],[1.448*s,-.47,.93,.169,.602],
   [1.783*s,-.627,.64,.15,.47],[2.048*s,-.837,.116,.132,.323],
   [2.237*s,-1.063,-.581,.094,.205],[2.309*s,-1.17,-1.122,.016,.015]
  ],Vector3.UP,Vector3.BACK*s,["426486","c0d5db","f2f2de"])
  # Rounded leading edge, trailing scallops and a pronounced center notch.
  _loft([
   [0,0,-4.86,.219,.382],[.34*s,.013,-5.048,.186,.661],
   [.578*s,.046,-5.158,.166,.593],[.795*s,.081,-5.25,.15,.646],
   [1.016*s,.105,-5.349,.131,.532],[1.244*s,.101,-5.471,.109,.511],
   [1.473*s,.054,-5.584,.086,.351],[1.646*s,-.009,-5.692,.059,.282],
   [1.829*s,-.137,-5.825,.035,.143],[2.016*s,-.323,-5.989,.012,.011]
  ],Vector3.UP,Vector3.BACK*s,["24415d","698aa2","e4e7d7"],18)

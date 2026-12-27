extends RefCounted

# A single, vertex-painted skin. All bind transforms are identity. The legs
# use independent two-link chains, while each tail/lead ring follows its joint.
enum {BODY, HEAD, EYES, LIDS, LEFT, RIGHT, TONGUE, LEGS}
const TAIL=LEGS+4*3
const TIP=TAIL+8
const LEAD=TIP+1
const CLIP=LEAD+16
const JOINTS=CLIP+1
const CREAM="fff2d9"
const SNOW="fff9ee"
const INK="372334"
const BRASS="ffbe43"
const EYE_Y=.018
const EAR_X=.187
const EAR_Y=.137
const EAR_Z=-.006
const RING=Vector3(0,.213,-.047)

var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var tints:=PackedColorArray()
var bones:=PackedInt32Array()
var weights:=PackedFloat32Array()
var triangles:=PackedInt32Array()
var paints:Dictionary={}
var detail:int
var cat:bool
var young:bool
var fur:String
var dark:String
var shade:String
var strap:String
var edge:String
var sides:int

func paint(html:String)->Color:
 if not paints.has(html):paints[html]=Color(html)
 return paints[html]

func vertex(j:int,p:Vector3,n:Vector3,color:Color):
 points.append(p)
 normals.append(n)
 tints.append(color)
 bones.append(j)
 weights.append(1.)
 for k in 3:
  bones.append(0)
  weights.append(0.)

func join(count:int):
 var offset:=points.size()-count*2
 for i in count:
  var a:=offset+i
  var b:=offset+(i+1)%count
  triangles.append(a)
  triangles.append(a+count)
  triangles.append(b)
  triangles.append(b)
  triangles.append(a+count)
  triangles.append(b+count)

# Cross sections are (height, half width, half depth, depth offset). Normal
# calculation follows both the taper and centre line of the sculpted profile.
func loft(j:int,center:Vector3,sections:Array,color:String,count:int,rot:=Basis.IDENTITY,pattern:=""):
 var base:=paint(color)
 for i in sections.size():
  var row:Vector4=sections[i]
  var tangent:Vector4=sections[mini(i+1,sections.size()-1)]-sections[maxi(0,i-1)]
  for k in count:
   var a:=TAU*k/count
   var x:=sin(a)
   var z:=cos(a)
   var p:=Vector3(row.y*x,row.x,row.w+row.z*z)
   var n:=Vector3(row.y*z,0,-row.z*x).cross(Vector3(tangent.y*x,tangent.x,tangent.w+tangent.z*z)).normalized()
   var c:=base
   match pattern:
    "head":
     if i<3 or (i==3 and z>.14) or (z>.95 and i<=5):c=paint(CREAM)
     elif cat and i>5 and i<10 and z>.60 and absf(x)<.57:
      if i>=8 or absf(x)<.1:c=paint(shade)
    "body":
     if z>.63 or (i>=7 and z>.08):c=paint(CREAM)
     elif z>.26:c=base.lerp(paint(CREAM),.13)
    "ear":
     if i<=2:c=paint(shade)
   vertex(j,center+rot*p,rot*n,c)
  if i>0:join(count)

# Half-axes, not diameters. Tiny details use a smaller latitude budget.
func bean(j:int,pos:Vector3,r:Vector3,color:String,tilt:=0.,pitch:=0.,extra:=0):
 var count:=sides+extra
 var rows:=4+detail+extra/2
 var profile:=[]
 for i in rows+1:
  var phi:=PI*(float(i)/rows-.5)
  var radius:=maxf(cos(phi),.001)
  profile.append(Vector4(r.y*sin(phi),r.x*radius,r.z*radius,0))
 loft(j,pos,profile,color,count,Basis(Vector3.BACK,tilt)*Basis(Vector3.RIGHT,pitch))

func stroke(j:int,path:PackedVector3Array,r:float,color:String,axis:=Vector3.BACK):
 var c:=paint(color)
 var count:=5+detail
 for i in path.size():
  var tangent:=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
  var u:=axis.cross(tangent).normalized()
  var v:=u.cross(tangent)
  for k in count:
   var a:=TAU*k/count
   var n:=u*sin(a)+v*cos(a)
   vertex(j,path[i]+n*r,n,c)
  if i>0:join(count)

func hoop(j:int,pos:Vector3,width:float,height:float,r:float,color:String):
 var path:=PackedVector3Array()
 var count:=16+detail*4
 for k in count+1:
  var a:=TAU*k/count
  path.append(pos+Vector3(width*sin(a),height*cos(a),0.))
 stroke(j,path,r,color)

func snout()->float:
 return .205 if cat else .243

func face():
 loft(HEAD,Vector3.ZERO,[
  Vector4(-.187,.001,.001,.015),Vector4(-.171,.104,.093,.022),
  Vector4(-.136,.18,.146,.016),Vector4(-.091,.225,.18,.009),
  Vector4(-.037,.247,.199,0),Vector4(.023,.246,.203,-.003),
  Vector4(.078,.23,.19,-.009),Vector4(.144,.187,.162,-.016),
  Vector4(.189,.122,.113,-.021),Vector4(.208,.058,.055,-.023),
  Vector4(.213,.001,.001,-.022)],fur,24+detail*4,Basis.IDENTITY,"head")
 var nose:=snout()
 for side in [-1.,1.]:
  var sign_x:float=side
  var eye:=Vector3(.098*sign_x,0.,.179)
  var pupil:=Vector3(.037,.045,.018) if cat else Vector3(.034,.041,.018)
  bean(EYES,eye,pupil*1.15,INK,0,0,4)
  bean(EYES,eye+Vector3(0,-.003,.005),pupil,"5cb0a0" if cat else "ad6945",0,0,4)
  bean(EYES,eye+Vector3(-sign_x*.003,.004,.012),pupil*Vector3(.82,.88,.72),"292134",0,0,4)
  bean(EYES,eye+Vector3(-.011,.017,.024),Vector3.ONE*.011,"ffffff")
  if detail>0:bean(EYES,eye+Vector3(.012,-.012,.024),Vector3.ONE*.0055,"ffecc2")
  stroke(LIDS,[Vector3(.065*sign_x,0,.196),Vector3(.084*sign_x,.011,.19),
   Vector3(.102*sign_x,.014,.183),Vector3(.12*sign_x,.011,.175),Vector3(.133*sign_x,0,.169)],.006,INK)
  if cat:
   for h in 2:
    var y:float=-.043-.027*h
    stroke(HEAD,[Vector3(.101*sign_x,y,.199),Vector3(.169*sign_x,y,.186),
     Vector3(.25*sign_x,y+.014-h*.044,.167)],.0036,"91453e")
   for h in 2:
    bean(HEAD,Vector3(.208*sign_x,-.026+.054*h,.089),Vector3(.042,.014,.04),shade,.24*sign_x)
  else:
   bean(HEAD,Vector3(.092*sign_x,.091,.156),Vector3(.036,.016,.013),"ffcd87",-.18*sign_x)
  bean(HEAD,Vector3(.051*sign_x,-.068,nose-.057),Vector3(.077,.062,.054 if cat else .071),CREAM,.12*sign_x,0.,4)
  if detail>0:
   for h in 3:
    var z:float=nose+(.012 if not cat else -.005)-h*.004
    bean(HEAD,Vector3((.063+h*.011)*sign_x,-.077+(.015 if h==1 else 0.),z),Vector3.ONE*.0046,"b77952")
  stroke(HEAD,[Vector3(0,-.078,nose+.008),Vector3(.016*sign_x,-.098,nose+.008),
   Vector3(.034*sign_x,-.106,nose+.005),Vector3(.052*sign_x,-.098,nose+.004)],.005,INK)
 # Heart-shaped nose and mouth, with a separate soft panting tongue.
 var scale_n:=.79 if cat else 1.
 loft(HEAD,Vector3(0,-.051,nose+.012),[
  Vector4(-.032,.001,.001,0)*scale_n,Vector4(-.014,.032,.024,0)*scale_n,
  Vector4(.008,.043,.028,0)*scale_n,Vector4(.019,.037,.021,0)*scale_n,
  Vector4(.023,.001,.001,0)*scale_n],"b45857" if cat else INK,sides+4)
 bean(HEAD,Vector3(-.009,-.045,nose+.039*scale_n),Vector3(.011,.004,.004),"ffdaad" if cat else "96817b")
 if not cat:
  bean(HEAD,Vector3(0,-.105,.222),Vector3(.046,.033,.023),INK)
  bean(TONGUE,Vector3(0,-.025,.006),Vector3(.027,.039,.014),"f87984",0.,-.31)
  stroke(TONGUE,[Vector3(0,-.036,.024),Vector3(0,-.012,.019)],.002,"cb536a")
 # A pair of swept locks break the silhouette above the brow.
 for i in 2:
  bean(HEAD,Vector3(i*.047-.019,.193-i*.005,-.014),Vector3(.038,.044,.057),fur,.71,.53)

func ears():
 for side in [-1,1]:
  var j:=LEFT if side<0 else RIGHT
  if cat:
   var rot:=Basis(Vector3.BACK,-.29*side)
   loft(j,Vector3.ZERO,[Vector4(-.067,.071,.065,-.018),Vector4(-.014,.093,.071,-.012),
    Vector4(.035,.074,.055,-.011),Vector4(.122,.034,.035,-.008),
    Vector4(.148,.02,.022,-.006),Vector4(.157,.002,.002,-.006)],fur,sides+4,rot)
   loft(j,Vector3.ZERO,[Vector4(.004,.034,.011,.042),Vector4(.025,.051,.019,.041),
    Vector4(.091,.022,.012,.028),Vector4(.121,.002,.001,.024)],"f3847a",sides,rot)
  else:
   loft(j,Vector3.ZERO,[Vector4(-.262,.002,.002,.029),Vector4(-.251,.035,.051,.025),
    Vector4(-.219,.064,.088,.016),Vector4(-.162,.075,.109,.002),
    Vector4(-.083,.066,.104,-.009),Vector4(-.018,.061,.081,-.016),
    Vector4(.018,.045,.064,-.017),Vector4(.043,.001,.001,-.015)],dark,sides+4,Basis(Vector3.BACK,.28*side),"ear")

func trunk():
 loft(BODY,Vector3.ZERO,[Vector4(-.293,.001,.001,.005),Vector4(-.271,.091,.089,.008),
  Vector4(-.219,.148,.135,.004),Vector4(-.147,.17,.167,-.003),Vector4(-.077,.165,.171,0),
  Vector4(.005,.165,.163,0),Vector4(.086,.177,.168,-.007),Vector4(.156,.178,.178,-.019),
  Vector4(.228,.144,.157,-.038),Vector4(.285,.091,.119,-.054),Vector4(.312,.001,.001,-.064)],
  fur,16+detail*4,Basis(Vector3.RIGHT,PI*.5),"body")
 # Contrast piping and brass snaps over a padded two-band harness.
 for k in 2:
  var z:=.133 if k else -.049
  var r:=.178 if k else .167
  var p:=Vector3(0,.018 if k else .001,z)
  hoop(BODY,p,r,r+.003,.028,strap)
  for side in [-1,1]:
   hoop(BODY,p+Vector3(0,0,.022*side),r+.014,r+.016,.005,edge)
 for side in [-1,1]:
  var x:float=.18*side
  stroke(BODY,[Vector3(x,.014,-.048),Vector3(x,.029,.04),Vector3(x,.022,.138)],.022,strap,Vector3.RIGHT)
  bean(BODY,Vector3(x,.021,.042),Vector3(.027,.041,.048),edge)
  bean(BODY,Vector3(.204*side,.021,.042),Vector3(.01,.025,.027),BRASS)
 bean(BODY,Vector3(0,.175,.031),Vector3(.055,.024,.13),strap)
 hoop(BODY,RING,.03,.032,.009,BRASS)
 bean(BODY,Vector3(0,-.071,.282),Vector3(.053,.058,.026),BRASS)
 bean(BODY,Vector3(0,-.071,.307),Vector3(.033,.035,.009),edge)

func feet():
 for i in 4:
  var j:=LEGS+i*3
  var back:=i>=2
  var w:=.081 if back else .062
  bean(j,Vector3(0,-.061,0),Vector3(w,.132,w*1.17),fur,0.,0.,2)
  bean(j+1,Vector3(0,-.062,0),Vector3(.052,.109,.056),fur,0.,0.,2)
  bean(j+2,Vector3(0,.021,-.011),Vector3(.054,.062,.057),CREAM)
  bean(j+2,Vector3(0,0,.016),Vector3(.066,.046,.078),CREAM,0.,0.,2)
  if detail:
   for digit in [-1,0,1]:
    bean(j+2,Vector3(.031*digit,-.009,.065-.008*absf(digit)),Vector3(.028,.032,.036),SNOW)

func tail_and_lead():
 for j in range(TAIL,TIP+1):
  var i:=j-TAIL
  var r:float=([.035,.041,.046,.046,.046,.044,.043,.038,.022] if cat else [.045,.066,.076,.075,.064,.053,.045,.035,.017])[i]
  var color:=CREAM if i>=6 else (shade if cat and i%2==1 else fur)
  ring(j,r,sides+2,color,j!=TAIL)
 bean(TIP,Vector3.ZERO,Vector3.ONE*(.023 if cat else .018),CREAM)
 for j in range(LEAD,CLIP):
  ring(j,.012,6+detail,BRASS if j in [LEAD,LEAD+1,CLIP-2] else strap,j!=LEAD)
 bean(CLIP,Vector3.ZERO,Vector3(.022,.043,.022),BRASS)
 hoop(CLIP,Vector3(0,.053,0),.012,.043,.008,edge)

func ring(j:int,r:float,count:int,color:String,connect:bool):
 for k in count:
  var a:=TAU*k/count
  var n:=Vector3(sin(a),0,cos(a))
  vertex(j,n*r,n,paint(color))
 if connect:join(count)

func make(p:Dictionary,q:int)->ArrayMesh:
 cat=p.species=="cat"
 young=p.young
 detail=clampi(q,0,2)
 sides=8+detail*2
 fur="ee924b" if cat else ("ffdb96" if p.name=="Cream" else "ca733b")
 if p.get("coat","")!="":fur=p.coat
 dark=Color(fur).darkened(.32).to_html(false)
 shade=Color(fur).darkened(.21).to_html(false)
 strap="db5348" if cat else "098f92"
 edge="ffb566" if cat else "77ebcb"
 if young:
  strap="57468e"
  edge="ffaec6"
 face()
 ears()
 trunk()
 feet()
 tail_and_lead()
 var data:=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=points
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=tints
 data[Mesh.ARRAY_INDEX]=triangles
 data[Mesh.ARRAY_BONES]=bones
 data[Mesh.ARRAY_WEIGHTS]=weights
 var result:=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var finish:=StandardMaterial3D.new()
 finish.vertex_color_use_as_albedo=true
 finish.vertex_color_is_srgb=true
 finish.roughness=.77
 finish.metallic_specular=.25
 result.surface_set_material(0,finish)
 return result

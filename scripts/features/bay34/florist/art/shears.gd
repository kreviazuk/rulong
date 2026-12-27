extends "res://scripts/features/bay34/florist/art/counter.gd"

const PIVOT=.28
const HANDLE="145455"
const CLIP="ffcf7d"
const STEEL="b6d3d9"

func cutting_mat(parent):
 # The overhead view targets y=.28 at a distance of eight units. The trim
 # controller and both blade edges meet at the same projected point.
 b(0,.038,0,2.48,.068,3.78,"2a5754")
 b(0,.084,0,2.45,.035,3.76,"427970")
 for s in [-1,1]:
  b(1.15*s,.106,0,.012,.005,3.57,"afbf90")
  b(0,.106,1.79*s,2.3,.005,.012,"afbf90")
  for j in 28:
   b(1.09*s,.106,(j-13.5)*.121,.009,.006,.062,"b6cb9e")
  for j in 2:
   var p=Vector3(1.035*s,.118,1.676*(j*2-1))
   oval(p.x,p.y,p.z,.061,.021,.061,BRASS)
   b(p.x,.14,p.z,.076,.004,.009,WALNUT,0,32.)
 b(-.776,.135,.41,.27,.056,2.41,HONEY)
 for j in 81:
  var z=blade_at(j+20)*1.014
  if j%5==0 or detail>0:
   var length=.165 if j%10==0 else (.098 if j%5==0 else .039)
   b(-.648-length*.5,.166,z,length,.006,.009,WALNUT)
  if j%10==0:oval(-.865,.168,z,.018,.006,.018,"7a442d")
 b(-.919,.144,blade_at(70),.029,.051,1.25,"c3ec7d")
 pack(parent,"LeatherMat")

func blade_at(cm):
 return (-.11+.44*(cm-20.)/80.)*4.48

func cutter(parent):
 var pivot=group(parent,"Shears")
 for side_sign in [-1,1]:
  var s=float(side_sign)
  var plane=.023*s
  var ring=Vector3(.621,plane,.121*s)
  # Twin tapered steel edges, dark forged necks and lined oval finger loops.
  for i in 11:
   var x=-.06*i
   var width=.051-.00375*i
   b(x,plane,-width*s,.071,.036,width*2.1,STEEL)
   b(x,plane+.018,-.011*s,.066,.005,.018,"f5fff8")
  pole(Vector3.ZERO,Vector3(.39,plane,.085*s),.057,HANDLE)
  var path=[]
  for j in 29:
   path.append(ring+Vector3(.263*cos(TAU*j/28.),0,.143*sin(TAU*j/28.)))
  sweep(path,.046,.052,HANDLE)
  sweep(path,.051,.029,BRASS)
  pack(pivot,"TopBlade" if s>0 else "BottomBlade")
 oval(0,.046,0,.099,.051,.099,BRASS)
 oval(0,.086,0,.055,.021,.055,CLIP)
 b(0,.109,0,.073,.009,.015,WALNUT,0,36.)
 for j in 6:
  b(-.4-j*.094,-.156,0,.057,.011,.014,"ffdb9f")
 oval(-1.037,-.097,0,.082,.011,.049,"ffe68e")
 pack(pivot,"Hinge")
 # Sleeve, grip and fingernail highlights. Both fingertip pads sit through
 # the open handles and travel with the scissors while the player drags.
 var skin="f8b680"
 oval(1.57,.004,.34,.586,.167,.321,skin,0,-16.)
 oval(1.12,.085,.206,.401,.136,.249,skin,0,-26.)
 oval(.767,.114,.238,.256,.122,.107,"ffc390",0,5.)
 oval(.674,.223,.239,.098,.018,.061,"ffe0b5")
 oval(.961,.041,-.122,.371,.098,.116,"e79f71",0,-27.)
 oval(.702,.041,-.225,.151,.109,.105,skin)
 oval(.682,.144,-.225,.077,.015,.067,"ffdeb8")
 for j in 3:
  oval(.98+.121*j,-.076,.191+.116*j,.227,.084,.096,skin,0,-42.)
 sweep([Vector3(1.54,.02,.325),Vector3(2.07,.02,.488),Vector3(5.9,.02,1.653)],.384,.231,SAGE,Vector3.UP,20)
 sweep([Vector3(1.706,.02,.376),Vector3(1.731,.02,.384)],.388,.234,BRASS,Vector3.UP,20)
 oval(1.535,.012,.319,.155,.26,.426,SHELL,0,-17.)
 pack(pivot,"Grip")
 return pivot

func specimen(parent,loose):
 var root=group(parent,"Specimen")
 var id=int(loose.id)
 var z=blade_at(float(loose.get("max_length",100)))
 var head_at=-1.125
 var anchor=Vector3(0,PIVOT,head_at)
 var flower=pack(root,"Bloom",head(id))
 flower.position=anchor
 flower.rotation.x=-.34
 flower.scale=Vector3.ONE*1.31
 pole(anchor,Vector3(0,PIVOT,z),.037,STEM)
 pole(anchor+Vector3(.019,.026,0),Vector3(.019,PIVOT+.026,z),.009,"87b049")
 for j in 3:
  var p=anchor+Vector3.BACK*minf(.95,(.416+.25*j)*(z-head_at)*.7)
  var s=-1. if j%2 else 1.
  leaf(p,p+Vector3(s*.55,.014,-.296),.147,"86b63e" if j==1 else "38914e",0. if j!=1 else PI,.104)
 pack(root,"Spray")
 return root

func halo(parent):
 var band=group(parent,"Selection")
 for k in 4:
  var pts=[]
  for j in 11:
   var a=PI*.5*k+j*.099
   pts.append(Vector3(cos(a),sin(a),0.))
  sweep(pts,.034,.034,"ffdc6b",Vector3.BACK)
 var ring=pack(band,"Gold")
 var shine=StandardMaterial3D.new()
 shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shine.albedo_color=Color("ffdd76")
 ring.material_override=shine
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return band

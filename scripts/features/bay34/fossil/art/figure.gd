extends "res://scripts/features/decor_room.gd"

# One vertex-painted mesh per removable unit. Model-space X runs from snout
# to tail. Both exhibits and their trays use exactly the same eight casts.
const IVORY="f9e2b5"
const CHALK="fff0c9"
const UMBER="c08c5d"
const OCHRE="dfac72"
const PIT="543429"
const MINT="70c9af"
const INK="173849"
const BRASS="eaae57"
const JADE="226267"
const SKIN=["389e89","d7794e"]
const MARK=["1f6069","88464a"]
const SIDES=[-1.,1.]
var species=-1
var casts=[]
var centres=[]
var body=[]
var sockets=[]

func init():
 _primitives()
 mat.roughness=.73
 mat.metallic_specular=.22
 add_child(camera)
 var smooth=SphereMesh.new()
 smooth.radius=1.
 smooth.height=2.
 smooth.radial_segments=16
 smooth.rings=8
 var rim=CylinderMesh.new()
 rim.height=1.
 rim.top_radius=1.
 rim.bottom_radius=1.
 rim.radial_segments=48
 rim.rings=0
 shapes.append(smooth.surface_get_arrays(0))
 shapes.append(rim.surface_get_arrays(0))

func egg(p,r,col,tilt=0.,yaw=0.,pitch=0.):
 stamp(4,p,r,col,Vector3(pitch,yaw,tilt))

func disk(p,r,h,col,pitch=0.):
 stamp(5,p,Vector3(r,h,r),col,Vector3(pitch,0,0))

func rod(a,end,r,col,kind=1):
 var delta=end-a
 var rot=Basis(Quaternion(Vector3.UP,delta.normalized()))
 stamp(kind,a+delta*.5,Vector3(r,delta.length(),r),col,rot.get_euler()*180./PI)

# Non-circular lofts for curved horns, scalloped plates, ribs and tails.
# Each ring is [centre, radius in local XY, depth]. The tangent follows
# the path, keeping the contours continuous through bends.
func loft(path,col,n=10):
 var tint=Color(col)
 tint=tint.lerp(tint.srgb_to_linear(),.54).darkened(.055)
 for j in path.size():
  var start=vertices.size()
  var row=path[j]
  var before=path[maxi(0,j-1)]
  var after=path[mini(path.size()-1,j+1)]
  var span=after[0]-before[0]
  var tangent=span.normalized()
  var u=Vector3.BACK.cross(tangent).normalized()
  var v=tangent.cross(u)
  for i in n:
   var angle=TAU*i/n
   var dx=cos(angle)
   var dz=sin(angle)
   vertices.append(row[0]+u*dx*row[1]+v*dz*row[2])
   var radial=u*dx/row[1]+v*dz/row[2]
   var slope=(dx*dx*(after[1]-before[1])/row[1]+dz*dz*(after[2]-before[2])/row[2])/span.length()
   normals.append((radial-tangent*slope).normalized())
   colors.append(tint.lightened(.045*dx))
   if j>0:
    var a=start+i
    var d=start+(i+1)%n
    indices.append_array(PackedInt32Array([a-n,a,d-n,d-n,a,d]))

func horn(base,end,r,col=CHALK,bend=.09):
 var mid=base.lerp(end,.48)+Vector3.UP*bend
 loft([[base,r,r],[mid,r*.62,r*.62],[end,.002,.002]],col)
 oval(base.x,base.y,base.z,r*1.13,r*1.16,r*1.13,OCHRE)

func new_model(id):
 if species==id:return
 species=id
 casts.clear()
 centres.clear()
 body.clear()
 sockets=[
  Vector3(-3.42 if not id else -3.22,1.15,0),
  Vector3(-2.52 if not id else -2.07,1.52,0),
  Vector3(-.77,1.4,0),Vector3(.66,1.7,0),
  Vector3(-1.64 if not id else -1.36,.57,0),Vector3(.75,.58,0),
  Vector3(2.39,1.5,0),Vector3(-2.93 if id else -.28,2.62,0)]
 for i in 8:
  match i:
   0:_skull(false)
   1:_spine(-2.52 if id else -3.18,_shoulder(),6)
   2:_ribs()
   3:_pelvis()
   4,5:
    for s in SIDES:_foot(i==4,s,false)
   6:_tail(false)
   7:_armour(false)
  casts.append(_mesh())
  centres.append(casts.back().get_aabb().get_center())
 _body()
 if not id:_armour(true)
 body.append(_mesh())
 _skull(true)
 if id:_armour(true)
 body.append(_mesh())
 _tail(true)
 body.append(_mesh())
 for j in 4:
  _foot(j<2,SIDES[j%2],true)
  body.append(_mesh())

func _shoulder():
 return -1.51 if species else -1.88

func _back(x):
 var ht=2.02-.117*pow(absf(x-.04),2)
 if species:
  if x< -1.51:ht=lerpf(1.68,1.74,(x+2.52)/1.01)
  elif x>1.:ht-=.11*(x-1.)
 else:
  if x< -1.88:ht=lerpf(1.23,1.59,(x+3.18)/1.3)
 if x>1.:
  ht=1.91-(x-1.)*(.36 if species else .31)+.27*sin((x-1.)*2.)*(x-1.)*.3
 return Vector3(x,ht,0.)

func _spine(start,end,count,tail=false):
 for i in count:
  var a=_back(lerpf(start,end,float(i)/count))
  var d=_back(lerpf(start,end,(i+1.)/count))
  var p=(a+d)*.5
  var r=(.146-.094*float(i)/count) if tail else (.103 if p.x<_shoulder() else .143)
  var tilt=rad_to_deg(atan2(d.y-a.y,d.x-a.x))
  rod(a,d,r*.56,UMBER)
  oval(p.x,p.y,p.z,a.distance_to(d)*.58,r,r,IVORY if i%3 else "efd1a0",tilt)
  oval(p.x+.025,p.y+r*.92,0,r*.41,r*1.17,r*.4,CHALK,-27.)
  oval(p.x,p.y+.016,0,r*.42,r*.5,r*1.62,OCHRE)
  if tail:oval(p.x,p.y-r*.94,0,r*.39,r,r*.36,IVORY,28.)

func _skull(live):
 var tri=species==1
 var x=-2.96 if tri else -3.44
 var y=1.45 if tri else 1.19
 var w=1.52 if tri else 1.
 var skin=SKIN[species] if live else IVORY
 egg(Vector3(x,y,0.),Vector3(.371*w,.323*w,.29*w),skin,13.)
 egg(Vector3(x-.30*w,y-.045*w,0.),Vector3(.431*w,.211*w,.23*w),skin,12.)
 egg(Vector3(x-.365*w,y-.253*w,0.),Vector3(.39*w,.098*w,.173*w),PIT,9.)
 egg(Vector3(x-.325*w,y-.309*w,0.),Vector3(.435*w,.089*w,.184*w),OCHRE if not live else "efca85",15.)
 egg(Vector3(x-.692*w,y-.154*w,0.),Vector3(.129*w,.149*w,.196*w),UMBER if tri else OCHRE,16.)
 for s in SIDES:
  var eye=Vector3(x-.091*w,y+.051*w,.255*s*w)
  egg(eye,Vector3(.14,.15,.061)*w,MARK[species] if live else OCHRE,-17.)
  egg(eye+Vector3(0,.008,.024*s)*w,Vector3(.104,.116,.062)*w,"1c292c" if live else PIT,-17.)
  if live:
   oval(x-.121*w,y+.105*w,.337*w*s,.031*w,.031*w,.018*w,WHITE)
  else:
   oval(x+.16*w,y+.043*w,.224*w*s,.082*w,.11*w,.043*w,UMBER,-12.)
   for i in 5:
    var tooth=Vector3(x-(.28+.067*i)*w,y-(.172+.015*i)*w,.18*s*w)
    horn(tooth,tooth+Vector3(-.011,-.079,0)*w,.028*w,CHALK,0.)
  oval(x-.569*w,y-.052*w,.19*s*w,.078*w,.054*w,.039*w,PIT,20.)
  egg(Vector3(x+.04*w,y-.146*w,.215*s*w),Vector3(.111,.22,.066)*w,skin,-18.)

func _armour(live):
 if species:
  # Parietal frill with scalloped rim, two brow horns and one nasal horn.
  egg(Vector3(-2.51,1.98,0),Vector3(.158,.92,.827),MARK[1] if live else OCHRE,-24.)
  egg(Vector3(-2.565,1.98,0),Vector3(.142,.85,.74),SKIN[1] if live else IVORY,-24.)
  for i in 15:
   var t=-2.07+i*4.14/14.
   var p=Vector3(-2.51+.347*cos(t),1.98+.816*cos(t),.79*sin(t))
   egg(p,Vector3(.109,.136,.107),CHALK,-23.,0.,rad_to_deg(t))
  for s in SIDES:
   var p=Vector3(-3.13,1.81,s*.276)
   horn(p,Vector3(-4.046,2.54,s*.519),.134,CHALK,-.047)
  horn(Vector3(-3.805,1.56,0),Vector3(-3.995,1.976,0),.125)
 else:
  # Alternating, wedge-shaped dermal plates anchored above the spine.
  for i in 15:
   var x=-2.45+i*.353
   var h=.21+.92*exp(-pow(absf(x-.14)*.56,2))
   var w=.093+.218*h
   var p=_back(x)+Vector3(0,.047,(.165 if i%2 else -.165))
   if live:p.y+=.09
   var col=("f7b45a" if i%3 else "ef8748") if live else ("f5d49c" if i%2 else OCHRE)
   loft([[p,w*.5,.062],[p+Vector3(.04,h*.38,0),w,.072],
    [p+Vector3(.09,h*.64,0),w*.89,.054],
    [p+Vector3(.13,h,.017),.006,.013]],col,12)
   rod(p,p+Vector3(.127,h*.89,.037*signf(p.z)),.033,BRASS if live else IVORY,3)

func _ribs():
 var x0=_shoulder()
 _spine(x0,.29,11)
 for i in 10:
  var x=lerpf(x0,.25,i/9.)
  var p=_back(x)
  var m=.57+.42*sin(.32+i*.32)
  for s in SIDES:
   var prev=p
   for j in 7:
    var a=(j+1)*.378
    var tip=p+Vector3((.065+.032*i)*a*.44,(cos(a)-1.)*.585*m,sin(a)*.579*s*m)
    rod(prev,tip,.062-j*.004,IVORY if i%2 else "f0c794")
    oval(tip.x,tip.y,tip.z,.062-j*.004,.062-j*.004,.062-j*.004,IVORY)
    prev=tip
 for s in SIDES:
  egg(Vector3(x0+.191,1.44,s*.42),Vector3(.142,.449,.077),CHALK,-33.)
  rod(Vector3(x0+.018,1.029,.4*s),Vector3(x0+.58,.9,.06*s),.066,OCHRE)

func _pelvis():
 _spine(.29,1.16,5)
 for s in SIDES:
  egg(Vector3(.688,1.805,.376*s),Vector3(.559,.168,.131),IVORY,-11.)
  egg(Vector3(.684,1.693,.337*s),Vector3(.232,.256,.155),OCHRE)
  rod(Vector3(.39,1.86,.13*s),Vector3(.628,1.73,.368*s),.133,IVORY)
  rod(Vector3(.51,1.67,.38*s),Vector3(1.19,1.03,.19*s),.083,IVORY,3)
  rod(Vector3(.826,1.66,.35*s),Vector3(1.19,1.03,.19*s),.068,OCHRE,3)
  oval(1.19,1.03,.19*s,.135,.079,.077,IVORY,-36.)

func _tail(live):
 if live:
  var path=[]
  for i in 14:
   var t=float(i)/13.
   var r=.009+.455*pow(1.-t,1.55)
   path.append([_back(.69+t*3.42)-Vector3.UP*.25*(1.-t),r,r])
  loft(path,SKIN[species],16)
 else:_spine(1.16,4.11,17,true)
 if not species:
  for i in 2:
   var start=_back(3.33+.36*i)
   for s in SIDES:
    horn(start,start+Vector3(.352,.159+(1-i)*.202,.435*s),.074,CHALK,.025)

func leg_joint(front,s):
 return Vector3((_shoulder()+.196 if front else .658)+s*.126,1.284 if front else 1.55,.407*s)

func _foot(front,s,live):
 var hip=leg_joint(front,s)
 var bend=hip+Vector3(.244 if front else -.249,-.559 if front else -.779,s*.075)
 var hock=Vector3(hip.x+(.037 if front else .147),.244,bend.z)
 var toe=hock-Vector3(.105,.15,0.)
 var r=.088 if front else .12
 if live:
  for joints in [[hip,bend],[bend,hock]]:
   var a=joints[0]
   var d=joints[1]
   rod(a,d,r*2.05,SKIN[species],3)
   egg(a,Vector3.ONE*r*2.33,SKIN[species])
  egg(toe,Vector3(.285,.172,.235),SKIN[species])
 else:
  for joints in [[hip,bend],[bend,hock],[hock,toe]]:
   var a=joints[0]
   var d=joints[1]
   rod(a,d,r*.864,IVORY)
   for anchor in [a,d]:
    oval(anchor.x,anchor.y,anchor.z,r*1.48,r*1.05,r*1.37,OCHRE)
    oval(anchor.x,anchor.y-.016,anchor.z+s*r*.717,r*.856,r,r*.92,CHALK)
  rod(bend+Vector3(.136,0,0),hock+Vector3(.071,0,0),.043,CHALK)
 for i in [-1,0,1]:
  var end=toe+Vector3(-.184+.031*absf(i),-.019,.128*i)
  if not live:rod(toe,end,.047,UMBER)
  oval(end.x,end.y,end.z,.128,.072,.061,IVORY,18.,i*18.)

func _body():
 var skin=SKIN[species]
 egg(Vector3(-.317,1.326,0),Vector3(1.731,.823,.744),skin,8.)
 egg(Vector3(-.41,1.016,0),Vector3(1.37,.564,.69),"f7cc82",8.)
 var p=Vector3(-2.16,1.45,0) if species else Vector3(-2.316,1.265,0)
 egg(p,Vector3(1.246,.387,.371),skin,12.)
 for i in 6:
  var x=-1.19+i*.398
  for s in SIDES:
   var y=1.71+.137*x
   var z=s*(.633-.157*x*x)
   oval(x,y,z,.083,.263,.094,MARK[species],24.)

extends "res://scripts/features/decor_room.gd"

# Local, batched, vertex-painted props. Coordinates in the cook's frame.
const MINT="367e79"
const RIM="efb758"
const POT="cd4d36"
const CREAM="fff3cf"
const INK="223544"
const STEEL="bccdd1"
const BASIL="3e8d43"
const CHERRY="e63828"
const CLAY="af482a"
const SKIN="ffc497"
const SHADE="a95f39"
const WALNUT="713a24"

func init():
 _primitives()
 mat.roughness=.69
 mat.metallic_specular=.31
 add_child(camera)
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=14
 ball.rings=7
 shapes.append(ball.surface_get_arrays(0))
 var cylinder=CylinderMesh.new()
 cylinder.radial_segments=48
 cylinder.rings=0
 cylinder.top_radius=1.
 cylinder.bottom_radius=1.
 cylinder.height=1.
 shapes.append(cylinder.surface_get_arrays(0))

func group(parent,title):
 var node=Node3D.new()
 node.name=title
 parent.add_child(node)
 return node

func pack(parent,title):
 var node=MeshInstance3D.new()
 node.mesh=_mesh()
 node.name=title
 parent.add_child(node)
 return node

func egg(x,y,z,w,h,d,col,tilt=0,yaw=0,pitch=0):
 stamp(4,Vector3(x,y,z),Vector3(w,h,d),col,Vector3(pitch,yaw,tilt))

func disk(x,y,z,r,h,col,tilt=0,pitch=0):
 stamp(5,Vector3(x,y,z),Vector3(r,h,r),col,Vector3(pitch,0,tilt))

# Turn a cross section into one continuous profile. Duplicate the ring at
# hard transitions so a painted edge remains crisp even in a macro shot.
func lathe(x,y,z,profile,col,n=48,scale_z=1.,wobble=0.):
 for j in range(1,profile.size()):
  var lo=profile[j-1]
  var hi=profile[j]
  var normal=Vector2(hi[1]-lo[1],lo[0]-hi[0]).normalized()
  var tone=Color(hi[2] if hi.size()>2 else col)
  tone=tone.lerp(tone.srgb_to_linear(),.54).darkened(.055)
  var start=vertices.size()
  for i in n:
   var a=i*TAU/n
   var sx=cos(a)
   var sz=sin(a)
   var scatter=1.+wobble*(sin(a*3.)+.6*cos(5.*a)+.3*sin(7.*a))
   for p in [lo,hi]:
    vertices.append(Vector3(x+p[0]*sx*scatter,y+p[1],z+p[0]*sz*scale_z*scatter))
    normals.append(Vector3(normal.x*sx,normal.y,normal.x*sz/scale_z).normalized())
    colors.append(tone)
   var one=start+i*2
   var two=start+(i+1)%n*2
   indices.append_array(PackedInt32Array([one,two,one+1,one+1,two,two+1]))

func ring(x,y,z,r,w,col,sections=48):
 lathe(x,y,z,[[r-w,-w],[r+w,-w],[r+w,w],[r-w,w],[r-w,-w]],col,sections)

func sprig(x,y,z,r,yaw):
 var turn=deg_to_rad(yaw)
 b(x,y,z,.044*r,.04*r,1.9*r,"64933d",0,yaw)
 for i in 5:
  for side_sign in [-1,1]:
   var delta=Vector3(.24*r*side_sign,0,(i*.34-.7)*r).rotated(Vector3.UP,turn)
   oval(x+delta.x,y+.06*r,z+delta.z,.112*r,.057*r,.386*r,
    ["316b3c","6faa3f","499549"][(i+side_sign+3)%3],0,yaw-side_sign*43)

func cherry(x,y,z,r):
 egg(x,y,z,r,.94*r,r,CHERRY)
 oval(x-.28*r,y+.7*r,z+.53*r,.21*r,.1*r,.07*r,"ffb279",15)
 for i in 5:
  oval(x,y+.9*r,z,.61*r,.093*r,.125*r,BASIL,0,i*36)

func petal(x,y,z,r,tone):
 for i in 8:
  var t=i*TAU/8.
  oval(x+cos(t)*r*.6,y,z+sin(t)*r*.6,.5*r,.24*r,.24*r,tone,12,-i*45)
 oval(x,y+r*.16,z,r*.41,r*.31,r*.41,"ffac28")

func vase(x,y,z,r,col):
 lathe(x,y,z,[[0.,0.],[r*.58,0.],[r,.57*r],[r,r],[r*.42,r*1.85],[r*.4,2.15*r],
  [r*.48,2.16*r],[r*.48,2.22*r,RIM],[0.,2.22*r,INK]],col,24)
 for i in 7:
  var a=i*TAU/7.
  var h=r*(1.24+.36*cos(i*5.))
  var dx=cos(a)*r*.98
  var dz=sin(a)*r*.98
  var bottom=Vector3(x,y+2.14*r,z)
  var d=Vector3(dx,h,dz)
  stamp(1,bottom+d*.5,Vector3(.024*r,d.length(),.024*r),BASIL,
   Basis(Quaternion(Vector3.UP,d.normalized())).get_euler()*180./PI)
  oval(x+dx*.8,y+2.54*r,z+dz*.8,r*.68,r*.17,r*.25,"70a145",37,-i*360./7.)
  petal(x+dx,y+2.14*r+h,z+dz,.57*r,[WHITE,"ffc260","f4926b"][i%3])

func tumbler(x,y,z,r,color):
 disk(x,y+.005,z,r*1.34,.009,"aa6436")
 lathe(x,y,z,[[0.,0.],[r*.63,0.],[r*.95,.84*r],[r,1.44*r],[r*.93,1.44*r,RIM],[.92*r,1.26*r,CREAM],
  [0.,r*1.26,"804535"]],color,32)
 ring(x,y+.12*r,z,.72*r,.06*r,RIM,28)
 for i in 9:
  var t=i*PI/8.
  oval(x+r*(.88+.49*sin(t)),y+r*(.77+.47*cos(t)),z,r*.133,r*.13,r*.108,color)
 for i in 4:
  egg(x,y+r*1.26,z+r*(.4-i*.217),r*(.26+i*.112),.035*r,.12*r,"edc68d")
 b(x,y+1.28*r,z,r*.049,r*.014,r*1.25,CREAM)

func shade(x,y,z,w,d,wood=SHADE):
 oval(x,y,z,w,.003,d,wood)

func chair(x,y,z):
 for i in [-1,1]:
  for j in [-1,1]:tube(x+.185*i,y-.245,z+.185*j,.034,.49,WALNUT)
  tube(x+.195*i,y+.24,z-.19,.032,.6,OAK)
 b(x,y+.51,z-.186,.48,.147,.062,WOOD)
 b(x,y+.51,z-.151,.381,.092,.018,MINT)
 b(x,y,z,.5,.062,.498,WOOD)
 egg(x,y+.033,z,.283,.066,.259,"eba54d")

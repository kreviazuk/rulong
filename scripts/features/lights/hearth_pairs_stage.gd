extends "res://scripts/features/lights/live_stage.gd"

const House=preload("res://scripts/features/lights/hearth_art.gd")
const GOLD="ffcb68"
const WOOD="915439"
const PAPER="fff2c9"
const FIELD=Rect2(0,0,656,450)
var poses=[]
var reveal=[]
var stamp=[]

func at(p,z=0.):
 return Vector3((p.x-328.)*.02,(225.-p.y)*.02,z)

# Round corners belong to the card mesh, so both sides turn as one.
func slab(p,w,h,z,d,r,tint,offset=0.):
 p.b(0,offset,z,w-2.*r,h,d,tint)
 for side in [-1,1]:
  var x=side*(w-r)*.5
  p.b(x,offset,z,r,h-2.*r,d,tint)
  for j in [-1,1]:p.tube(side*(w*.5-r),offset+j*(h*.5-r),z,r,d,tint,0,90)

func build(h,f):
 ortho(9.,Vector3(0,0,21.))
 var p=painter()
 p.b(0,0,-.492,13.3,9.1,.16,"683d2d")
 for j in 16:p.b(j*.835-6.281,0,-.363,.819,9.05,.155,"aa5b36" if j%2 else "be7246")
 slab(p,12.926,8.777,-.254,.087,.39,"ffd391")
 slab(p,12.841,8.697,-.184,.075,.34,"17534f")
 for s in [-1,1]:
  for j in 49:p.b(s*6.264,-4.07+.17*j,-.131,.016,.083,.013,"75b4a3")
  for j in 72:p.b(-6.053+.17*j,s*4.188,-.131,.084,.016,.013,"75b4a3")
 put("mat",p)
 slab(p,2.69,2.41,0,.088,.192,"0d3736")
 put("shadow",p).visible=false
 slab(p,2.697,2.397,0.,.108,.214,"bc895a")
 slab(p,2.694,2.395,.05,.046,.218,PAPER)
 slab(p,2.524,2.226,.084,.034,.173,"216b79")
 slab(p,2.391,2.096,.101,.028,.155,"85c5ba")
 slab(p,2.352,2.055,.114,.027,.146,"246f7a")
 for dx in [-1,1]:
  for dy in [-1,1]:
   p.b(.978*dx,.832*dy,.145,.107,.107,.031,GOLD,45)
   p.b(.778*dx,.832*dy,.147,.169,.027,.029,"83c3b3")
 for j in 12:
  var a=j*TAU/12.
  p.oval(.696*cos(a),.696*sin(a),.134,.137,.057,.039,"8ad4c6" if j%3 else GOLD,j*30.)
 p.tube(0,0,.149,.502,.054,"174559",0.,90.)
 put("back",p).visible=false
 for j in 3:
  # Identical backs and edge profiles reveal nothing about an unseen card.
  var tone=[PAPER,"f5c265","79cfc8"][j]
  slab(p,2.687,2.388,-.071,.053,.201,tone)
  slab(p,2.501,2.174,-.111,.037,.163,"fffae9")
  slab(p,2.479,.575,-.142,.039,.147,tone,-.741)
  put("side"+str(j),p).visible=false
 finish(p)
 var studio=House.new()
 studio.prepare()
 studio.swatch(int(h.data.theme))
 poses=[]
 reveal=[]
 stamp=[]
 for i in 12:
  var center=f.rect(i).get_center()
  copy("shade"+str(i),"shadow",at(center+Vector2(2,4),-.08))
  var card=copy(i,"back",at(center,.112))
  copy("claim"+str(i),"side0",Vector3.ZERO,card)
  var prop=studio.fixture(f.deck[i],0)
  room.add_child(prop)
  nodes["item"+str(i)]=prop
  var rot=Basis(Vector3.RIGHT,.514)*Basis(Vector3.UP,-.419)
  var xf=Transform3D(rot,Vector3.ZERO)*prop.transform
  var bounds=xf*prop.get_aabb()
  var ratio=minf(1.934/bounds.size.x,1.36/bounds.size.y)
  poses.append([xf.basis.scaled(Vector3.ONE*ratio),bounds.get_center()*ratio])
  reveal.append(false)
  stamp.append(-1.)
 studio.free()

func render(h,f):
 if begin("pairs",FIELD,"144746"):build(h,f)
 for i in 12:
  var up=f.claimed[i]>=0 or i in f.exposed
  if up!=reveal[i]:
   reveal[i]=up
   stamp[i]=h.time
  var t=clampf((h.time-stamp[i])/.225,0.,1.)
  var ease=smoothstep(0.,1.,t)
  var card=nodes[i]
  card.rotation.y=PI*(ease if up else 1.-ease)
  card.position.z=.112+1.386*sin(t*PI)
  var owner=nodes["claim"+str(i)]
  owner.mesh=meshes["side"+str(f.claimed[i]+1)]
  var item=nodes["item"+str(i)]
  item.visible=up and t>=.5
  if item.visible:
   var rise=smoothstep(.38,.99,t)
   var pt=at(f.rect(i).get_center()+Vector2(0,-12),1.318+card.position.z)
   item.transform=Transform3D(poses[i][0].scaled(Vector3.ONE*rise),pt-poses[i][1]*rise)
 paint(h)
 for i in 12:
  var center=f.rect(i).get_center()
  if reveal[i]:
   if nodes["item"+str(i)].visible:h.text(f.B.P.STUFF[f.deck[i]],center.x,center.y+37,17,f.DARK,117)
  elif h.time-stamp[i]>.11:
   h.text(i+1,center.x,center.y,25,f.PAPER)

extends RefCounted

const Batch=preload("res://scripts/features/coast_batch.gd")
const JADE="258079"
const PINE="246357"
const SAGE="83b76a"
const NAVY="21415a"
const COPPER="c2673c"
const RED="e75c47"
const OAK="a66840"
const WALNUT="6a4031"
const MILK="fff1cb"
const GOLD="ffb94f"
# These swatches light up in the shared coastal facade shader after dusk.
const GLOW="ffe2a0"
const WINDOW="f1b473"
const SIDES=[-1.,1.]
const FLOWERS=["ef6582","ffb64f","fff4ce","fb8a76","c0a6ff"]
var cube=BoxMesh.new()
var globe=SphereMesh.new()
var cylinder=CylinderMesh.new()
var cone=CylinderMesh.new()
var boxes=Batch.new()
var spheres=Batch.new()
var rods=Batch.new()
var caps=Batch.new()
var mat
var quality
var marine

func start(stage,sea):
 quality=stage.quality
 marine=sea
 mat=stage.mat(2)
 globe.radial_segments=8
 globe.rings=3
 for shape in [cylinder,cone]:
  shape.height=1.
  shape.radial_segments=12
  shape.rings=0
 cone.top_radius=0.

func commit(parent):
 for row in [[boxes,cube],[spheres,globe],[rods,cylinder],[caps,cone]]:
  if row[0].pieces.is_empty():continue
  var node=MultiMeshInstance3D.new()
  node.multimesh=row[0]._mesh(row[1])
  node.material_override=mat
  node.layers=1 if marine else 4
  node.visibility_range_end=[26.,43.,65.][quality]
  if quality==0 or row[1]==globe:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(node)

func box(p,w,h,d,color,angle=0.):
 boxes._piece(p,Vector3(w,h,d),color,Basis(Vector3.BACK,angle))

func oval(p,w,h,d,color,angle=0.):
 spheres._piece(p,Vector3(w,h,d),color,Basis(Vector3.BACK,angle))

func disk(p,r,h,color,front=false):
 rods._piece(p,Vector3(2*r,h,2*r),color,Basis(Vector3.RIGHT,PI*.5 if front else 0.))

func rod(a,b,r,color):
 rods._piece((a+b)*.5,Vector3(r*2,a.distance_to(b),r*2),color,Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func blossom(p,r,index):
 for k in 5:
  var turn=k*TAU/5.+.28*index
  var dir=Vector3.UP.rotated(Vector3.BACK,turn)
  oval(p+dir*r*.57,r*.76,r*.96,.61*r,FLOWERS[index%5],turn)
 oval(p+Vector3.BACK*r*.24,r*.73,r*.73,r*.64,GOLD)

func vine(p,index,size):
 var angle=cos(.55*index)
 oval(p,size*1.41,size*2.77,size*1.23,SAGE if index%3 else JADE,angle)
 blossom(p+Vector3(0,.05,size*.65),size,index)

func garden(level):
 # Grow the arch around the existing brass lantern posts and leave a
 # full-height opening for the original path through the flower beds.
 for sign_x in SIDES:
  var side=Vector3(sign_x*2.553,0,0)
  disk(side+Vector3.UP*.32,.345,.58,RED)
  disk(side+Vector3.UP*.59,.39,.125,MILK)
  for z in [-.235,.235]:
   var pos=side+Vector3(.095*sign_x,0,z)
   rod(pos,pos+Vector3.UP*3.12,.06,MILK)
  for k in 7:
   var pos=side+Vector3(.15*sin(k),.68+.38*k,.29)
   vine(pos,k+int(sign_x)+1,.184)
  for j in 3:
   var pos=side+Vector3(0,1.+j*.68,0)
   rod(pos+Vector3.FORWARD*.24,pos+Vector3.BACK*.24,.032,OAK)
   if level==2:vine(pos+Vector3(.41*sign_x,.15,.23),j+3,.217)
 for i in 21:
  var angle=PI*i/20.
  var last=PI*(i-1)/20.
  var p=Vector3(2.65*cos(angle),3.08+1.42*sin(angle),0)
  if i:
   var prev=Vector3(2.65*cos(last),3.08+1.42*sin(last),0)
   for z in [-.235,.235]:
    rod(prev+Vector3.BACK*z,p+Vector3.BACK*z,.066,MILK)
  rod(p+Vector3.FORWARD*.28,p+Vector3.BACK*.28,.046,GOLD)
  if i%2==0 or level==2:vine(p+Vector3(0,.09*sin(2.*i),.297),i,.196)
  if level==2 and i%2:
   var tip=p+Vector3(0,-.33-.16*sin(1.42*i),.15)
   rod(p,tip,.018,WALNUT)
   oval(tip,.21,.26,.21,GLOW)
 if level==2:
  var center=Vector3(0,4.02,.36)
  for i in 12:
   var angle=TAU*i/12.
   var offset=Vector3.UP.rotated(Vector3.BACK,angle)
   oval(center+offset*.37,.25,.43,.19,GOLD,angle)
  disk(center,.294,.226,OAK,true)
  disk(center+Vector3.BACK*.11,.243,.046,GLOW,true)

func pier(level):
 for j in 22:
  var z=-.29*j
  box(Vector3(0,0,z),1.97,.152,.277,"d79758" if j%2 else "e4ae73")
  for sign_x in SIDES:disk(Vector3(.86*sign_x,.074,z),.026,.024,WALNUT)
 for sign_x in SIDES:
  var x=.917*sign_x
  box(Vector3(x,-.17,-3.05),.16,.24,6.4,WALNUT)
  for i in 5:
   var post=Vector3(x,.14,-1.497*i)
   disk(post,.136,2.38,OAK)
   for k in 3:disk(post+Vector3.UP*(.51+.072*k),.156,.06,MILK)
   disk(post+Vector3.UP*1.18,.169,.1,JADE)
   if i%2==0:
    oval(post+Vector3.UP*1.351,.265,.327,.265,GLOW)
    caps._piece(post+Vector3.UP*1.543,Vector3(.408,.182,.408),NAVY)
   if i<4:
    for k in 4:
     var p=post+Vector3(0,.849-.258*sin(PI*k*.25),-.374*k)
     var q=post+Vector3(0,.849-.258*sin(PI*(k+1)*.25),-.374*(k+1))
     rod(p,q,.027,MILK)
 if level==2:
  for x in [-.92,.92]:
   disk(Vector3(x,1.52,-1.49),.085,3.04,JADE)
  box(Vector3(0,2.806,-1.49),2.47,.61,.19,NAVY)
  for side in SIDES:box(Vector3(0,2.806+.27*side,-1.382),2.47,.043,.051,GOLD)
  for i in 5:disk(Vector3((i-2)*.441,2.796,-1.368),.091,.069,GLOW,true)
  for j in 11:
   var angle=j*TAU/11.
   var a=Vector3.UP.rotated(Vector3.BACK,angle)*.314
   var b=a.rotated(Vector3.BACK,TAU/11.)
   var c=Vector3(.912,.659,-1.21)
   rod(c+a,c+b,.087,RED if j%3 else MILK)

func boat(index):
 var paint=RED if not index else JADE
 for k in 3:
  oval(Vector3(0,.21+.127*k,0),3.5+.21*k,.54,.91+.21*k,[NAVY,paint,MILK][k])
 oval(Vector3(0,.612,0),3.48,.24,1.03,OAK)
 box(Vector3(-.09,.778,0),1.21,.437,.736,MILK)
 for x in [-.38,.18]:disk(Vector3(x,.771,.389),.142,.06,NAVY,true)
 box(Vector3(-.1,1.025,0),1.39,.092,.794,paint)
 disk(Vector3(0,2.566,0),.048,3.52,WALNUT)
 oval(Vector3(0,4.321,0),.17,.17,.17,GOLD)
 box(Vector3(.236,4.061,0),.465,.245,.053,paint)
 # Small lapped strips give each curved sail a cream border and a broad stripe.
 for sign_x in SIDES:
  for j in 24:
   var u=(j+.5)/24.
   var span=(1.359 if sign_x<0 else 1.694)*(1.-u)
   var y=1.158+u*(2.69 if sign_x<0 else 2.27)
   var z=.116*sin(u*PI)
   box(Vector3((.067+span*.5)*sign_x,y,z),span,.124,.068,paint if j in [3,4,5,14,15] else MILK)
  rod(Vector3(0,3.87,0),Vector3(1.76*sign_x,.52,0),.016,OAK)

func terrace(level):
 # Extend the shallow centre balcony to the two upper bays. Keep the
 # original address plaque visible through the gap in the rails.
 for side in SIDES:
  var x=side*2.26
  box(Vector3(x,2.784,2.638),2.13,.174,1.446,JADE)
  box(Vector3(x,2.878,3.301),2.14,.071,.13,GOLD)
  for j in 8:
   var post=Vector3(x-1.006+j*.282,3.238,3.275)
   disk(post,.043,.752,MILK)
   if j in [0,7]:oval(post+Vector3.UP*.45,.132,.155,.132,GLOW)
  box(Vector3(x,3.619,3.276),2.149,.09,.096,JADE)
  box(Vector3(x+side*1.001,3.617,2.689),.092,.092,1.18,JADE)
  box(Vector3(x,3.34,3.421),1.599,.233,.31,COPPER)
  for k in 7:vine(Vector3(x+(k-3)*.218,3.537+.066*sin(k*1.182),3.51),k+3,.113)
  if level==2:
   for k in 7:
    var p=Vector3(x+(k-3)*.317,4.765,2.751)
    boxes._piece(p,Vector3(.316,.097,1.499),MILK if k%2 else JADE,Basis(Vector3.RIGHT,.32))
    oval(p+Vector3(0,-.264,.688),.321,.291,.112,MILK if k%2 else JADE)
   for sign_x in SIDES:rod(Vector3(x+sign_x,4.539,3.409),Vector3(x+sign_x,3.617,3.275),.044,OAK)
 var p=Vector3(0,3.632,2.939)
 disk(p,.518,.138,NAVY,true)
 for j in 16:
  var angle=1.027+j*.277
  var v=Vector3(cos(angle),sin(angle),0)
  var r=.07+.066*sin(j*PI/15.)
  oval(p+v*.286+Vector3.BACK*.093,2*r,2*r,.112,GLOW)
 if level==2:
  for j in 7:
   var v=Vector3.UP.rotated(Vector3.BACK,TAU*j/7.)
   oval(p+Vector3(.158,.09,.09)+v*.078,.05,.157,.06,GOLD,TAU*j/7.)

func clocktower(level):
 # Restore the original station clock with a raised brass dial.
 var p=Vector3(0,4.502,2.36)
 disk(p,.859,.293,NAVY,true)
 disk(p+Vector3.BACK*.151,.781,.062,GOLD,true)
 disk(p+Vector3.BACK*.188,.708,.033,GLOW,true)
 for k in 12:
  var angle=-k*TAU/12.
  box(p+Vector3.UP.rotated(Vector3.BACK,angle)*.571+Vector3.BACK*.215,.059,.159 if k%3==0 else .097,.031,NAVY,angle)
 disk(p+Vector3.BACK*.309,.093,.067,RED,true)
 for sign_x in SIDES:
  var x=1.33*sign_x
  disk(Vector3(x,4.44,2.26),.106,1.397,JADE)
  for y in [3.867,5.081]:disk(Vector3(x,y,2.26),.14,.158,GOLD)
  if level==2:
   var tip=Vector3(x*1.38,4.55,2.33) if sign_x>0 else Vector3(-2.984,3.725,2.35)
   if sign_x>0:rod(Vector3(x,4.995,2.26),tip+Vector3.UP*.446,.057,NAVY)
   disk(tip+Vector3.UP*.249,.024,.458,GOLD)
   oval(tip,.358,.445,.358,GLOW)
   caps._piece(tip+Vector3.UP*.186,Vector3(.452,.215,.452),RED)
   for k in 6:disk(Vector3(sign_x*(1.287+.293*k),2.714,2.89),.052,.035,GLOW,true)
 if level==2:
  # Ceramic gull, with two upturned wings, tail, beak and bead eyes.
  # Perch next to the dial so the bird stays below the top of the
  # doorstep framing, even on very wide screens.
  var bird=Vector3(-2.331,4.545,2.358)
  rod(Vector3(-1.326,4.174,2.26),Vector3(-2.984,4.174,2.35),.063,NAVY)
  rod(Vector3(-1.326,3.859,2.26),Vector3(-2.852,4.174,2.35),.033,GOLD)
  oval(bird,.84,.486,.51,MILK)
  oval(bird+Vector3(.293,.236,.046),.395,.395,.395,MILK)
  oval(bird+Vector3(.387,.276,.215),.078,.084,.084,NAVY)
  oval(bird+Vector3(.535,.179,.096),.291,.135,.155,GOLD,-.144)
  for sign_x in SIDES:
   oval(bird+Vector3(sign_x*.469,.139,-.059),.828,.174,.271,MILK,sign_x*.35)
   oval(bird+Vector3(sign_x*.924,.354,-.083),.487,.115,.227,NAVY,sign_x*.6)
   disk(bird+Vector3(sign_x*.128,-.288,0),.027,.212,GOLD)

func hands(root):
 commit(root)
 var watch=[]
 for j in 2:
  var node=Node3D.new()
  node.name="Hour" if j==0 else "Minute"
  root.add_child(node)
  node.position=Vector3(0,4.502,2.614+j*.024)
  var length=.386+.17*j
  box(Vector3(0,length*.382,0),.076-.027*j,length+.103,.022,NAVY if j==0 else RED)
  commit(node)
  watch.append(node)
 return watch

func bookshop(level):
 # A pair of miniature lending cupboards fixed to the existing planters.
 for side in SIDES:
  var x=3.519*side
  var center=Vector3(x,1.472,3.477)
  box(center,1.073,1.119,.249,WALNUT)
  box(center+Vector3.BACK*.129,.948,1.037,.029,OAK)
  for j in 3:box(center+Vector3(0,-.527+.527*j,.226),1.182,.066,.496,MILK)
  for j in 2:
   for i in 6:
    var h=.313+posmod(i*3+j*4,5)*.031
    var p=center+Vector3((i-2.5)*.148,(j-1)*.527+.029+h*.5,.27)
    box(p,.139,h,.237,[NAVY,RED,GOLD,JADE,"ac6282"][posmod(j+i,5)])
    box(p+Vector3(0,-.062,.123),.121,.031,.024,GOLD if i%2 else MILK)
  for k in SIDES:
   box(center+Vector3(.334*k,.718,.153),.803,.079,.816,PINE,-.41*k)
   box(center+Vector3(.334*k,.697,.558),.822,.057,.053,GOLD,-.41*k)
  disk(center+Vector3(0,.672,.239),.091,.094,GLOW,true)
  if level==2:
   var top=Vector3(x,3.39,2.94)
   for k in 3:
    caps._piece(top+Vector3.UP*(.32+.32*k),Vector3(1.185-.202*k,.828,1.185-.202*k),[PINE,JADE,SAGE][k])
    for j in 3:
     var offset=(j-1)*(.43-.084*k)
     oval(top+Vector3(offset,k*.316,.491-.087*k-absf(offset)*.188),.098,.098,.098,GLOW)
   oval(top+Vector3.UP*1.408,.166,.192,.166,GOLD)
 if level==2:
  # Reading canopy above the door, leaving the library lettering exposed.
  for j in 9:
   var x=(j-4)*.272
   var shade=RED if j%2 else MILK
   boxes._piece(Vector3(x,3.155,2.738),Vector3(.273,.113,1.29),shade,Basis(Vector3.RIGHT,.25))
   oval(Vector3(x,2.971,3.336),.277,.251,.14,shade)

func market(level):
 # Two swagged strings attach to the lamp brackets flanking the doorway.
 # The lower strand stays high enough to clear the hands of passers-by.
 for side in SIDES:
  var x=side*3.578
  disk(Vector3(x,3.744,2.91),.073,1.157,JADE)
  disk(Vector3(x,4.357,2.91),.112,.121,GOLD)
  rod(Vector3(x,4.296,2.91),Vector3(x,4.199,4.11),.046,WALNUT)
  rod(Vector3(x,3.684,2.91),Vector3(x,4.193,3.948),.04,OAK)
 for j in level:
  var prev=Vector3.ZERO
  for k in 17:
   var u=k/16.
   var p=Vector3(7.156*u-3.578,4.207-.95*j-(.56-.16*j)*sin(PI*u),3.962-.48*j)
   if k:rod(prev,p,.021,WALNUT)
   prev=p
   if (k+j)%2:continue
   if j==0 and k in [0,16]:continue
   var center=p+Vector3.DOWN*(.351+.051*sin(k*1.91))
   var shade=RED if (k/2)%2==0 else JADE
   rod(p,center,.016,NAVY)
   oval(center,.362,.445,.362,GLOW)
   for sign_y in SIDES:
    disk(center+Vector3.UP*sign_y*.191,.124,.061,shade)
    disk(center+Vector3.UP*sign_y*.142,.144,.023,GOLD)
   disk(center+Vector3.DOWN*.286,.024,.144,GOLD)
   caps._piece(center+Vector3.DOWN*.388,Vector3(.112,.145,.112),shade)

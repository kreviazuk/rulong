extends "res://scripts/features/decor_room.gd"

# A flower head is one reusable mesh. The curved petal faces meet around
# elliptical cross sections, so the underside is visible on a turned vase.
const PETALS=[
 ["911236","f02243","ff8075"], ["b8265e","ff76a2","ffcec1"],
 ["cfa574","fff8db","fffffe"], ["cc400d","ffac0a","ffea48"],
 ["593387","9869d9","ddc4fc"], ["242074","4265ed","9ad9ff"],
 ["d7b341","fff5db","fffcf4"], ["b01350","fc5384","ffb6a2"]]
const STEM="457838"
const BRASS="e8ac4c"
const SHELL="fff6d5"
const SAGE="29726b"
const FLARE=1.12
const LIP=1.26
const SIZES=[.39,.42,.357,.447,.29,.35,.458,.32]
var heads={}
var detail=1

func init(quality):
 detail=quality
 _primitives()
 mat.roughness=.65
 mat.metallic_specular=.26
 add_child(camera)

func group(parent,title):
 var node=Node3D.new()
 node.name=title
 parent.add_child(node)
 return node

func pack(parent,title,mesh=null):
 var node=MeshInstance3D.new()
 node.mesh=_mesh() if mesh==null else mesh
 node.name=title
 parent.add_child(node)
 return node

func paint(tint):
 var shade=Color(tint)
 return shade.lerp(shade.srgb_to_linear(),.54).darkened(.055)

func pole(a,bottom,r,tint):
 var dir=a-bottom
 stamp(1,(a+bottom)*.5,Vector3(r,dir.length(),r),tint,
  Basis(Quaternion(Vector3.UP,dir.normalized())).get_euler()*180./PI)

# Stitch a stack of closed loops, using the differences across each point for
# smooth normals. The same topology makes leaves, petals, handles and ribbon.
func loft(start:int,n:int,rows:int):
 for i in rows:
  for j in n:
   var a=start+i*n+j
   var right=start+i*n+(j+1)%n
   var left=start+i*n+(j+n-1)%n
   var rise=vertices[a+(n if i<rows-1 else 0)]-vertices[a-(n if i>0 else 0)]
   normals.append(rise.cross(vertices[right]-vertices[left]).normalized())
   if i<rows-1:
    indices.append_array(PackedInt32Array([a,right,a+n,right,right+n,a+n]))

func pottery(origin,points,tint,n=40,flutes=0):
 var first=vertices.size()
 for p in points:
  var ink=paint(p[2] if p.size()>2 else tint)
  for j in n:
   var a=TAU*j/n
   var r=p[0]*(1.+.033*cos(a*flutes) if flutes else 1.)
   vertices.append(origin+Vector3(r*cos(a),p[1],r*sin(a)))
   colors.append(ink)
 loft(first,n,points.size())

func bead(origin,r,t,tint,n=36):
 pottery(origin,[[r-t,0],[r-t*.7,-t*.7],[r,-t],[r+t*.7,-t*.7],[r+t,0],
  [r+t*.7,t*.7],[r,t],[r-t*.7,t*.7],[r-t,0]],tint,n)

func sweep(path,r,w,tint,axis=Vector3.UP,n=8):
 var start=vertices.size()
 var col=paint(tint)
 for i in path.size():
  var dir=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
  var side=dir.cross(axis).normalized()
  var up=side.cross(dir)
  for j in n:
   var a=TAU*j/n
   vertices.append(path[i]+side*(r*cos(a))+up*(w*sin(a)))
   colors.append(col)
 loft(start,n,path.size())

func leaf(at,tip,width,green,angle,arch=.105,vein=true):
 var first=vertices.size()
 var chord=tip-at
 var crossway=Vector3(-sin(angle),0,cos(angle))
 var up=crossway.cross(chord).normalized()
 var ridge=[]
 var tone=paint(green)
 for i in 9:
  var t=i*.125
  var wave=sin(PI*t)
  var base=at+chord*t+Vector3.UP*wave*arch
  ridge.append(base+up*.009)
  for j in 8:
   var a=TAU*j/8.
   var width_here=maxf(.008,wave)*width
   var k=sin(a)
   vertices.append(base+crossway*(width_here*cos(a))+up*width_here*(.24*absf(cos(a))+.09*k))
   colors.append(tone.lightened(maxf(0.,k)*.041+t*.06).darkened(.14*(1.-t)))
 loft(first,8,9)
 if vein:sweep(ridge,.005,.005,"a6bc62",crossway,5)

func petal(id,angle,base_y,reach,lift,arc,width,cup,seed,shade):
 var n=10 if detail>0 else 8
 var m=9 if detail>0 else 7
 var start=vertices.size()
 var outer=Vector3(cos(angle),0,sin(angle))
 var tangent=Vector3(-sin(angle),0,cos(angle))
 var palette=PETALS[id]
 var bottom=paint(palette[0])
 var mid=paint(palette[1])
 var rim=paint(palette[2])
 for i in m:
  var t=float(i)/(m-1)
  var wave=sin(PI*t)
  var breadth=width*maxf(.009,pow(maxf(0.,wave),.43 if id in [0,1,7] else .68))*(.48+.82*t)
  var centre=outer*(reach*t+arc*wave)+Vector3.UP*(base_y+lift*t)
  centre+=tangent*(wave*sin(seed)*width*.22)
  var curl=Vector3.UP*(reach+arc*PI*cos(PI*t))-outer*lift
  curl=curl.normalized()
  var ink=bottom.lerp(mid,minf(t*1.65,1.)).lerp(rim,pow(t,3.)*.87).darkened(shade)
  for j in n:
   var phi=TAU*j/n
   var u=cos(phi)
   var edge=cup*u*u+sin(phi)*.127
   if id==1:edge+=sin(seed+u*6.)*.105*t
   if id==5:edge+=cos(u*7.)*.23*t
   vertices.append(centre+tangent*(u*breadth)+curl*edge*breadth)
   colors.append(ink.lightened(.025*absf(u)))
 loft(start,n,m)

func _petal_ring(id,count,offset,y,reach,lift,arch,width,cup,shade=0.):
 for i in count:
  var seed=i*5.71+offset*13.
  petal(id,offset+i*TAU/count+.036*sin(seed),y,reach*(1.+.046*cos(3.*seed)),
   lift+.024*sin(seed),arch,width,cup,seed,maxf(0.,shade+.045*cos(seed)))

func _disc(r,h,seeds,brown):
 oval(0,h,0,r,r*.55,r,"5d291d" if brown else "ed890c")
 var count=seeds if detail else seeds/2
 for i in count:
  var t=sqrt(float(i)/count)
  var a=i*2.4
  var side=r*t
  var y=h+r*.5*sqrt(1.-t*t)
  var p=r*.139
  var ink=["71331c","48221d","a45521"][i%3] if brown else ["ffb71b","ffdf55","f9950d"][i%3]
  oval(cos(a)*side,y,sin(a)*side,p,p*1.34,p,ink)

func head(id):
 if heads.has(id):return heads[id]
 oval(0,-.058,0,.122,.085,.122,"467b27")
 for i in 6:
  var a=TAU*i/6.
  leaf(Vector3(0,-.087,0),Vector3(.203*cos(a),-.025,.203*sin(a)),.046,"75a345",a,.004,false)
 match id:
  0: # tightly overlapping whorls
   _petal_ring(id,7,.19,-.032,.343,.171,.062,.238,.34)
   _petal_ring(id,6,.74,-.015,.253,.244,.084,.185,.41,.05)
   _petal_ring(id,5,.41,0.,.14,.28,.105,.13,.48,.08)
   _petal_ring(id,4,.11,.057,.058,.215,.061,.079,.51,.14)
   oval(0,.208,0,.052,.067,.052,"c9153f")
  1:
   _petal_ring(id,10,.15,-.021,.387,.136,.065,.18,.34)
   _petal_ring(id,9,.46,0.,.307,.231,.08,.167,.42,.04)
   _petal_ring(id,8,.13,.008,.206,.274,.061,.108,.35,.08)
   _petal_ring(id,7,.21,.05,.108,.233,.032,.083,.36,.05)
   _disc(.079,.216,15,false)
  2:
   _petal_ring(id,12,.15,-.012,.341,.011,0.,.061,.22,.08)
   _petal_ring(id,12,.43,0.,.308,.061,0.,.065,.29)
   _disc(.104,.038,25,false)
  3:
   _petal_ring(id,18,0.,-.02,.426,-.021,0.,.076,.32,.13)
   _petal_ring(id,17,.18,0.,.396,.075,0.,.072,.3)
   _disc(.197,.041,63,true)
  4:
   pole(Vector3.UP*.356,Vector3.DOWN*.04,.019,STEM)
   for j in 8:
    var size=.065-j*.0038
    for i in 5:
     var a=i*TAU/5.+j*.67
     oval(cos(a)*size,.05*j,sin(a)*size,size*.78,size*1.12,size*.76,
      ["7540a5","bc83ec","9766de","6343b6","b88ce2"][(i+j)%5],-24,-rad_to_deg(a))
  5:
   _petal_ring(id,13,.2,0.,.312,.117,.024,.078,.42)
   _petal_ring(id,11,.5,0.,.205,.159,.038,.056,.55,.12)
   _disc(.09,.088,22,true)
  6:
   _petal_ring(id,3,.06,-.03,.447,.207,-.07,.155,.49)
   _petal_ring(id,3,1.12,-.01,.382,.314,-.047,.164,.35)
   for j in 6:
    var a=j*TAU/6.
    var top=Vector3(.114*cos(a),.33+.034*cos(4.*j),.114*sin(a))
    pole(top,Vector3.ZERO,.009,"bbab4c")
    oval(top.x,top.y,top.z,.021,.024,.051,"a64818",0,-rad_to_deg(a))
  7:
   _petal_ring(id,3,.17,-.052,.18,.429,.13,.23,.39)
   _petal_ring(id,3,1.16,-.035,.139,.403,.117,.201,.39,.08)
 heads[id]=_mesh()
 return heads[id]

func branch(parent,stem):
 var root=group(parent,"Sprig")
 var top=group(root,"Flower")
 var id=int(stem.id)
 pack(top,"Corolla",head(id))
 # Transparent vases show the stalk below the water line. Above the lip,
 # tilt the stalk and leaves as one rigid piece while the player drags.
 pole(Vector3.UP*LIP,Vector3.UP*.08,.022,STEM)
 var submerged=pack(root,"LowerStem")
 var stick=group(root,"UpperStem")
 var h=.103+.0152*float(stem.length)
 pole(Vector3.UP*h,Vector3.ZERO,.021,STEM)
 pole(Vector3(.011,h,.015),Vector3(.011,0,.015),.005,"82af49")
 for j in 3:
  var a=j*2.53+.43*id
  var size=.323+.097*sin(id*1.67+j*2.)
  var origin=Vector3.UP*(h*(.13+j*.194))
  leaf(origin,origin+Vector3(cos(a)*size,minf(h*.32,.17),sin(a)*size),
   size*.284,["207750","44924c","6ca832"][(j+id)%3],a,.097,detail>0)
 pack(stick,"Foliage")
 var piece={"root":root,"top":top,"bottom":submerged,"stick":stick,"height":h,"id":id}
 position_branch(piece,stem)
 return piece

func position_branch(piece,stem):
 var radial=Vector3(float(stem.x),0,float(stem.z))
 var entry=radial*.276+Vector3.UP*LIP
 var delta=radial*(FLARE-.276)+Vector3.UP*piece.height
 piece.bottom.position=radial*.276
 piece.stick.position=entry
 piece.stick.quaternion=Quaternion(Vector3.UP,delta.normalized())
 piece.stick.scale.y=delta.length()/piece.height
 piece.top.position=entry+delta
 var lean=Vector3(radial.x*.7,1.,.67+radial.z*.71)
 if piece.id==4:lean=radial*.51+Vector3.UP
 if piece.id==7:lean=radial*.69+Vector3.UP*1.3
 piece.top.quaternion=Quaternion(Vector3.UP,lean.normalized())

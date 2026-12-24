extends RefCounted

# Railings and trim share the café's vertex-colour material. Split batches
# at the bridges so the renderer can cull the rest of the canal.
const COPPER="d6a35a"
const DARK="364b48"
const CREAM="f5dfb5"
const COLOURS=["af4937","963d30","327676"]
var pieces=[]
var cube=BoxMesh.new()

func setup(s,r):
 var start=r.BANK_START
 for i in r.BRIDGES.size():
  var span=r.BRIDGES[i]
  var half=span[1]*.5
  _quay(s,r,start,span[0]-half)
  _bridge(s,r,i,span[0],half)
  start=span[0]+half
 _quay(s,r,start,r.BANK_END)

func _piece(p,size,tint,rotation=Basis.IDENTITY):
 pieces.append([Transform3D(rotation*Basis.from_scale(size),p),Color(tint).srgb_to_linear()])

func _mesh(mesh,halo=false):
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.use_colors=not halo
 batch.use_custom_data=halo
 batch.mesh=mesh
 batch.instance_count=pieces.size()
 for i in pieces.size():
  batch.set_instance_transform(i,pieces[i][0])
  if halo:batch.set_instance_custom_data(i,pieces[i][1])
  else:batch.set_instance_color(i,pieces[i][1])
 pieces.clear()
 return batch

func _batch(s,mesh,material,label,halo=false):
 var node=MultiMeshInstance3D.new()
 node.name=label
 node.multimesh=_mesh(mesh,halo)
 node.material_override=material
 node.visibility_range_end=[48.,75.,106.][s.quality]
 if s.quality==0 or halo:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if halo:
  node.layers=4
  node.visibility_range_end=[23.,39.,56.][s.quality]
 s.add_child(node)
 return node

func _quay(s,r,a,b):
 var length=b-a
 var count=ceili(length/2.15)
 for z in [r.NORTH,r.SOUTH]:
  var x=(a+b)*.5
  _piece(Vector3(x,.23,z),Vector3(length,.16,.28),CREAM)
  for y in [.53,.76,1.02]:
   _piece(Vector3(x,y,z),Vector3(length,.052,.068),DARK)
  for j in range(1,count):
   var base=Vector3(a+length*j/count,0,z)
   _piece(base+Vector3.UP*.68,Vector3(.115,.82,.115),DARK)
   _piece(base+Vector3.UP*1.10,Vector3(.146,.06,.146),COPPER)
 _batch(s,cube,s.garden.garden,"QuayRail")

func _bridge(s,r,i,x,half):
 var length=r.SOUTH-r.NORTH
 var z=(r.SOUTH+r.NORTH)*.5
 var paint=COLOURS[i]
 # The same tiled surface as the promenade keeps reflections in the rain.
 s.slab(Vector3(x,-.08,z),Vector3(half*2.,.42,length),s.pigment("725444"))
 s.floorplate(Vector3(x,.15,z),Vector2(half*2.,length),2)
 for side in [-1.,1.]:
  var edge=x+half*side
  _piece(Vector3(edge-.28*side,.151,z),Vector3(.094,.008,length),COPPER)
  _piece(Vector3(edge,.24,z),Vector3(.31,.18,length),CREAM)
  _piece(Vector3(edge,-.08,z),Vector3(.25,.28,length),paint)
  for h in [.42,.96,1.055]:
   _piece(Vector3(edge,h,z),Vector3(.129,.092,length),CREAM if h==.96 else paint)
  for j in 9:
   var at=Vector3(edge,0,r.NORTH+j*length/8.)
   _piece(at+Vector3.UP*.70,Vector3(.19,.91,.19),paint)
   _piece(at+Vector3.UP*1.17,Vector3(.24,.076,.24),COPPER)
   if j==8:break
   var centre=at+Vector3(0,.69,length/16.)
   if i==0:
    for k in [-1.,1.]:
     _piece(centre+Vector3.RIGHT*.029*k,Vector3(.056,.062,length/8.),paint,Basis(Vector3.RIGHT,.254*k))
   else:
    for k in [-1.,0.,1.]:
     _piece(centre+Vector3.BACK*.46*k,Vector3(.065,.50,.065),paint)
  if i!=1:
   for bank in [r.NORTH,r.SOUTH]:
    var lamp=s.model("lamp",Vector3(edge,1.19,bank),0.,.74,5)
    lamp.material_override=s.garden.lantern
    if (bank==r.SOUTH)==(side>0.):s.district.signs.plate(s,lamp,r.NAMES[i])
    lamp.visibility_range_end=[28.,42.,57.][s.quality]
    s.trees.append([lamp,Vector2(edge,bank)])
    s.bulb(Vector3(edge,2.96,bank),"ffbc78",5.,4.8)
 _batch(s,cube,s.garden.garden,"BridgeRail")
 if i==1:
  for k in [-1.,1.]:
   var edge=x+half*k
   _festoon(s,edge,r.NORTH,length)
   var bounds=AABB(Vector3(edge-.28,2.08,r.NORTH),Vector3(.56,1.96,length))
   var string=[bounds,_batch(s,cube,s.garden.garden,"LanternWire")]
   _paper_lights(s,edge,r.NORTH,length,string)
   r.strings.append(string)

# Two suspended spans on each side keep the sightline down the bridge open.
func _anchor(x,z,length,j):
 var u=j/12.
 return Vector3(x,3.78-.68*absf(sin(TAU*u)),z+u*length)

func _festoon(s,x,z,length):
 for j in 13:
  var p=_anchor(x,z,length,j)
  if j>0:
   var prev=_anchor(x,z,length,j-1)
   var d=p-prev
   _piece((p+prev)*.5,Vector3(.028,.028,d.length()+.014),DARK,Basis(Vector3.RIGHT,-atan2(d.y,d.z)))
  if j%6==0:
   # Occlude just the nearest post if the player turns the camera through it.
   var post=s.slab(p-Vector3.UP*1.29,Vector3(.125,2.74,.125),s.pigment(DARK))
   post.visibility_range_end=[48.,75.,106.][s.quality]
   s.trees.append([post,Vector2(p.x,p.z)])
   _piece(p+Vector3.UP*.115,Vector3(.22,.083,.22),COPPER)
   continue
  _piece(p-Vector3.UP*.085,Vector3(.025,.17,.025),DARK)
  for dy in [.16,.64]:
   _piece(p-Vector3.UP*dy,Vector3(.185,.055,.185),DARK)
  _piece(p-Vector3.UP*.75,Vector3(.044,.19,.044),COPPER)
  if j%6==3:s.bulb(p-Vector3.UP*.49,"ffab5a",6.3,7.8)

func _paper_lights(s,x,z,length,string):
 var paper=SphereMesh.new()
 paper.radial_segments=12
 paper.rings=7
 var halos=[]
 for parity in 2:
  for j in range(1,12):
   if j%6==0 or j%2!=parity:continue
   var p=_anchor(x,z,length,j)-Vector3.UP*.40
   _piece(p,Vector3(.43,.51,.43),"ffffff")
   halos.append([Transform3D(Basis.IDENTITY,p),Color(1.12,.25,.62,1.)])
  var shade=s.pigment("ffbc69" if parity==0 else "ff5738",1.12)
  string.append(_batch(s,paper,shade,"PaperLantern"))
 var quad=QuadMesh.new()
 quad.size=Vector2(2.,2.)
 pieces=halos
 string.append(_batch(s,quad,s.garden.glow,"LanternGlow",true))

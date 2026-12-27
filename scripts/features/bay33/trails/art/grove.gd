extends RefCounted

# Batches of native-colour meshes. The steep downhill side is left open
# toward the river. A second, irregular row adds depth to the pine wood.
const Brush=preload("brush.gd")
const BARK="754738"
const TREES=[
 ["184f46","24735b","5d9e62"],
 ["224954","356958","509467"],
 ["356d50","609d4d","adca62"],
 ["a74433","da6634","ffa841"]]
var rng=RandomNumberGenerator.new()

func build(root:Node3D,route,quality:int):
 rng.seed=16337
 var p=Brush.new()
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=6 if quality>0 else 5
 ball.rings=2 if quality>0 else 1
 p.shapes[2]=ball.surface_get_arrays(0)
 var trunk=CylinderMesh.new()
 trunk.radial_segments=6
 trunk.rings=0
 trunk.height=1.
 trunk.top_radius=.74
 trunk.bottom_radius=1.
 p.shapes[1]=trunk.surface_get_arrays(0)
 var crown=trunk.duplicate()
 crown.top_radius=.10
 crown.radial_segments=8
 p.shapes.append(crown.surface_get_arrays(0))
 var shapes=[]
 for i in TREES.size():shapes.append(_tree(p,i))
 for i in 4:shapes.append(_patch(p,i))
 var sets=[[],[],[],[],[],[],[],[]]
 var shade=[]
 for side in [-1,1]:
  # Reuse the same near trees at all settings.
  var last=Vector3.INF
  for i in range(11,230):
   if (i>96 and i<128) or (i>57 and i<75 and side>0):continue
   var a=route.sample(i,side)
   # Keep the inside of a hairpin clear. Its normals converge before
   # reaching the outer edge of the grass.
   var tight=side*a.curve>.056
   if side>0 and i>=194 and i<=214:continue
   for layer in (1 if quality==0 or tight else 2):
    rng.seed=160001+side*1024+i*2+layer
    if rng.randf()>(.25 if layer==0 else .32):continue
    var dist=rng.randf_range(5.96,7.19) if layer==0 else rng.randf_range(8.3,9.78)
    var base=a.pos+a.right*side*dist
    if base.distance_squared_to(last)<5.:continue
    if layer==0:last=base
    var kind=rng.randi_range(0,5)
    if kind==4:kind=0
    if kind==5:kind=2
    var size=rng.randf_range(.85,1.32)+layer*.31
    if tight:size*=.81
    var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,size*rng.randf_range(.91,1.32),size))
    sets[kind].append(Transform3D(basis,base-Vector3.UP*.12))
    if layer==0:
     var s=dist-a.width-.15
     _shade(shade,a,side*dist,-.01-.11*s/8.,1.27*size,.91*size)
     if quality>0 and kind==3:_leaves(p,route,i,side)
  for i in int(route.LENGTH):
   if i>=100 and i<=124:continue
   rng.seed=169001+side*1024+i
   if rng.randf()>(.64 if quality>0 else .40):continue
   var a=route.sample(i,side)
   var kind=rng.randi_range(4,7)
   var size=rng.randf_range(.60,1.22)
   var dist=a.width+rng.randf_range(.78,1.82)
   if i<10 or i>228:
    kind=5 if i%3 else 4
    dist=a.width+.76
   if i>=195 and i<=212 and side>0:dist=a.width+.72
   if kind==7:dist+=.4
   var pos=a.pos+a.right*dist*side-Vector3.UP*.044
   sets[kind].append(Transform3D(Basis(Vector3.UP,i*2.39).scaled(Vector3.ONE*size),pos))
   _shade(shade,a,dist*side,-.026,.56*size,.43*size)
 if not p.vertices.is_empty():p.put(root).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for i in shapes.size():_batch(root,shapes[i],sets[i])
 _batch(root,_shadow_mesh(),shade)
 p.camera.free()
 p.free()

func _tree(p,kind):
 var tones=TREES[kind]
 p.tube(0,1.17,0,.194,3.32,BARK)
 if kind<2:
  for i in 3:
   var r=(1.54-.28*i)*(1. if kind==0 else .81)
   p.stamp(4,Vector3(.069*sin(i+kind),2.48+i,0.),Vector3(r,2.14,r),tones[i],Vector3(0,23*i,0))
 else:
  for side in [-1.,1.]:
   p.rod(Vector3(0,1.2,0),Vector3(.73*side,2.43,.26),.104,BARK)
   p.oval(.794*side,2.68+.28*side,.27,.93,1.18,1.047,tones[0 if side<0 else 1])
  p.oval(-.203,3.33,-.422,1.61,1.49,1.406,tones[1])
  p.oval(.545,3.98,.39,.97,1.07,1.173,tones[2])
 return p._mesh()

func _patch(p,kind):
 match kind:
  0,1:
   p.oval(0,.093,0,.49,.29,.345,"518549")
   p.oval(.28,.092,.125,.244,.202,.31,"8db949")
   for j in 3:
    var tint=["ffcb43","fff7cf","fb8144"][j] if kind==0 else ["ffb5c5","fff1d9","ea6888"][j]
    p.oval((j-1)*.21,.35+.038*sin(j*3.6),.131*cos(j*2.),.095,.096,.10,tint)
  2:
   for i in 5:
    p.stamp(4,Vector3(.081*(i-2),.156,.141*cos(i)),Vector3(.087,.43+.126*cos(i),.077),
     ["669b3c","85b748","b8ce4e"][i%3],Vector3(0,0,44-i*22))
  3:
   p.oval(0,.041,0,.613,.534,.52,"778383",-11.)
   p.oval(-.32,.019,.328,.42,.29,.32,"99a094")
   p.oval(.15,.456,0,.32,.129,.28,"77974d",-13.)
 return p._mesh()

func _leaves(p,route,s,side):
 for j in 9:
  var at=route.sample(s+rng.randf_range(-1.48,1.48),side)
  var base=at.pos+at.right*side*(at.width-rng.randf_range(.27,1.06))+Vector3.UP*.026
  var f=at.forward*rng.randf_range(.048,.113)
  var r=at.right*.046
  p.quad(base-f,base-r,base+f,base+r,Color(["cf662a","ca9146","e29838"][j%3]))

func _shade(poses,a,x,y,w,h):
 var normal=a.right.cross(a.forward)
 poses.append(Transform3D(Basis(a.right*w,normal,-a.forward*h),a.pos+a.right*x+Vector3.UP*(y+.038)))

func _shadow_mesh():
 var disc=SurfaceTool.new()
 disc.begin(Mesh.PRIMITIVE_TRIANGLES)
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.vertex_color_use_as_albedo=true
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 disc.set_material(material)
 for i in 10:
  disc.set_color(Color(.07,.13,.18,.46))
  disc.add_vertex(Vector3.ZERO)
  disc.set_color(Color(.07,.13,.18,0.))
  for j in [i,i+1]:disc.add_vertex(Vector3.RIGHT.rotated(Vector3.UP,TAU*j/10.))
 return disc.commit()

func _batch(root,shape,poses):
 if poses.is_empty():return
 var instances=MultiMesh.new()
 instances.transform_format=MultiMesh.TRANSFORM_3D
 instances.mesh=shape
 instances.instance_count=poses.size()
 for i in poses.size():instances.set_instance_transform(i,poses[i])
 var grove=MultiMeshInstance3D.new()
 grove.multimesh=instances
 grove.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(grove)

extends SceneTree

# Offline only. Bake one indexed relief and instanced woodland; the phone
# reads back the same metre samples for the rider, camera and touch ray.
const Land=preload("res://scripts/features/coast_highlands.gd")
const Batch=preload("res://scripts/features/coast_batch.gd")
const W=Land.WIDTH
const H=Land.ROWS
# Summit x, z, height, run along x/z. Overlapping buttresses form the
# broken skyline of the north ridge, foothills and two headlands.
const PEAKS=[
 [-128,-204,50,48,38],[-143,-194,42,31,29],[-113,-198,38,29,34],
 [-93,-212,42,35,28],[-81,-203,36,29,25],[-63,-205,27,28,24],
 [-172,-192,39,34,33],[-159,-179,45,37,44],[-174,-162,32,24,32],
 [-135,-167,32,51,54],[-116,-165,27,32,36],[-104,-148,20,25,38],
 [-160,-138,18,30,24],[-141,-137,17,30,28],[-123,-146,17,26,34],
 [-91,-145,16,26,29],[-83,-123,6,19,18],[-35,-153,13,17,34],
 [-30,-168,11,14,33],[-43,-189,17,27,22],[-45,-118,5,18,14]]
var land=Land.new()
var noise=FastNoiseLite.new()
var rng=RandomNumberGenerator.new()
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var tones=PackedColorArray()
var uv=PackedVector2Array()
var indices=PackedInt32Array()
var hills=Node3D.new()
var crowns=Batch.new()
var trunks=Batch.new()
var boulders=Batch.new()
var petals=Batch.new()

func _init():
 hills.name="PineRange"
 noise.seed=841
 noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 noise.frequency=.067
 noise.fractal_octaves=4
 rng.seed=2035
 _relief()
 _groves()
 hills.set_meta("heights",land.heights)
 var packed=PackedScene.new()
 var result=packed.pack(hills)
 if result==OK:result=ResourceSaver.save(packed,Land.FILE,ResourceSaver.FLAG_COMPRESS)
 print("Highlands: ",indices.size()/3," triangles, ",hills.get_child_count()," batches, result=",result)
 hills.free()
 quit(result)

func _edge(p):
 var gap=INF
 for i in land.shore.size():
  var q=Geometry2D.get_closest_point_to_segment(p,land.shore[i-1],land.shore[i])
  gap=minf(gap,p.distance_squared_to(q))
 return sqrt(gap)*(1. if Geometry2D.is_point_in_polygon(p,land.shore) else -1.)

# Distance to the centreline and elevation along the graded road.
func _road(p):
 var nearest=INF
 var level=0.
 for k in Land.TRAILS.size():
  var line=Land.TRAILS[k]
  var grade=Land.GRADE[k]
  for i in range(1,line.size()):
   var a=line[i-1]
   var b=line[i]
   var t=clampf((p-a).dot(b-a)/a.distance_squared_to(b),0.,1.)
   var dist=p.distance_squared_to(a.lerp(b,t))
   if dist<nearest:
    nearest=dist
    level=lerpf(grade[i-1],grade[i],t)
 return Vector2(sqrt(nearest),level)

func _height(p,edge,road):
 if edge< -2.:return -2.
 var n=noise.get_noise_2dv(p)
 var detail=noise.get_noise_2dv(2.85*p)
 var axis=p+Vector2(n,noise.get_noise_2dv(p+Vector2(65,31)))*3.8
 var h=1.8
 for peak in PEAKS:
  var v=(axis-Vector2(peak[0],peak[1]))/Vector2(peak[3],peak[4])
  h=maxf(h,peak[2]*(1.-.78*v.length()))
 h+=minf(1.,h*.10)*(n*5.9+detail*2.6+sin(p.x*.28+p.y*.21))
 h=lerpf(.15,h,smoothstep(0.,15.,edge))
 h=lerpf(h,road.y,1.-smoothstep(4.3,11.5,road.x))
 var plaza=p.distance_to(p.clamp(Land.CLEARING.position,Land.CLEARING.end))
 h=lerpf(5.65,h,smoothstep(1.,10.,plaza))
 h=lerpf(30.15,h,smoothstep(7.6,13.,p.distance_to(Land.SUMMIT)))
 # A beach shelf level with the landing extends under the bridge.
 h=lerpf(h,.15,1.-smoothstep(1.,8.,p.distance_to(Vector2(-70,-104))))
 return lerpf(-1.82,h,smoothstep(-1.7,1.,edge))

func _relief():
 for row in H:
  for col in W:
   var p=Land.ORIGIN+Vector2(col,row)
   var edge=_edge(p)
   var road=_road(p)
   var h=_height(p,edge,road)
   land.heights.append(h)
   vertices.append(Vector3(p.x,h,p.y))
   uv.append(Vector2(minf(road.x,10.),clampf(edge,-2.,10.)))
 # A small filter eases the changes in grade at the switchbacks.
 var road=[]
 for i in range(W+1,W*(H-1)-1):
  if uv[i].x<4.9 and uv[i].y>2.:road.append(i)
 for pass_id in 9:
  var raw=land.heights.duplicate()
  for i in road:
   var sum=0.
   var count=0
   for k in [i-1,i+1,i-W,i+W]:
    if uv[k].x>4.25:continue
    sum+=raw[k]
    count+=1
   if count>0:land.heights[i]=lerpf(raw[i],sum/count,.72)
 # At the inner edge of a hairpin, vertices can be closest to different
 # stretches of road. Limit the cross-slope there without moving the plazas.
 for pass_id in 12:
  for i in road:
   for k in [i+1,i+W]:
    if uv[k].x>4.75:continue
    var delta=land.heights[i]-land.heights[k]
    var adjust=(delta-clampf(delta,-.33,.33))*.5
    land.heights[i]-=adjust
    land.heights[k]+=adjust
 for i in road:
  var p=Vector2(vertices[i].x,vertices[i].z)
  if Land.CLEARING.has_point(p):land.heights[i]=5.65
  if p.distance_to(Land.LANDING)<2.:land.heights[i]=.15
  vertices[i].y=land.heights[i]
 for i in vertices.size():
  var east=vertices[mini(i+1,vertices.size()-1)]-vertices[maxi(0,i-1)]
  var south=vertices[mini(i+W,vertices.size()-1)]-vertices[maxi(0,i-W)]
  var normal=south.cross(east).normalized()
  normals.append(normal)
  tones.append(_swatch(vertices[i],normal))
  if i%W==W-1 or i>=W*(H-1):continue
  if maxf(maxf(uv[i].y,uv[i+1].y),maxf(uv[i+W].y,uv[i+W+1].y))< -1.5:continue
  indices.append_array(PackedInt32Array([i,i+1,i+W,i+W,i+1,i+W+1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=vertices
 arrays[Mesh.ARRAY_NORMAL]=normals
 arrays[Mesh.ARRAY_COLOR]=tones
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_INDEX]=indices
 var top=MeshInstance3D.new()
 top.mesh=ArrayMesh.new()
 top.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 top.name="Slopes"
 top.layers=2
 hills.add_child(top)
 top.owner=hills

func _swatch(v,n):
 var p=Vector2(v.x,v.z)
 var brush=noise.get_noise_2dv(p*.46)
 var fleck=noise.get_noise_2dv(p*1.93)
 var desert=smoothstep(-97.,-70.,p.x+brush*6.)*(1.-smoothstep(12.,22.,v.y))
 var grass=Color("a7be59").lerp(Color("358268"),smoothstep(1.,23.,v.y-brush*11.))
 grass=grass.lerp(Color("edbc73"),desert)
 var rock=Color("7c736a").lerp(Color("ac9281"),.5+brush*.56)
 rock=rock.lerp(Color("c27249"),desert)
 var steep=1.-smoothstep(.65,.93,n.y+.14*fleck)
 var slope=grass.lerp(rock,maxf(steep,smoothstep(25.,36.,v.y+brush*7.)))
 var snow=smoothstep(31.,36.,v.y+n.y*4.6+fleck*6.+brush*4.)*smoothstep(.29,.82,n.y)
 var color=slope.lerp(Color("fffbf3"),snow)
 color=color.lerp(Color("f6d58d"),.78*(1.-smoothstep(6.,9.,p.distance_to(Land.SUMMIT))))
 return color.lightened(maxf(0.,fleck*.09)).darkened(maxf(0.,-brush*.19)).srgb_to_linear()

func _groves():
 for i in 4650:
  var p=Land.ORIGIN+Vector2(rng.randf_range(2.,W-3.),rng.randf_range(2.,H-3.))
  var idx=roundi(p.x-Land.ORIGIN.x)+W*roundi(p.y-Land.ORIGIN.y)
  var edge=uv[idx].y
  if edge< -1.2 or p.distance_to(Land.LANDING)<8.:continue
  var gap=uv[idx].x
  var pos=Vector3(p.x,land.height(p),p.y)
  var size=rng.randf_range(.57,1.37)
  var az=Basis(Vector3.UP,rng.randf_range(0.,TAU))
  if gap<3.95 or p.distance_to(Land.SUMMIT)<9.3 or Land.CLEARING.grow(2.5).has_point(p):continue
  # Keep the capstone visible along the sightline from the telescope.
  if p.x> -130. and absf(p.y+166.)<5.+(p.x+130.)*.14:continue
  if edge<1.5 or (normals[idx].y<.72 and i%4==0):
   var tint=["ba9279","a79888","9c7f69","927967"][i%4]
   boulders._piece(pos-Vector3.UP*.35,Vector3(2.7,2.08,2.3)*size,tint,az*Basis(Vector3.RIGHT,size))
   continue
  if p.x> -77. or normals[idx].y<.69 or pos.y>30. or gap<6.4:continue
  if noise.get_noise_2dv(p*.65)< -.25 or i%3==1:continue
  # Each tree is a stack of gently flared boughs with a warm cedar trunk.
  size*=1.-smoothstep(18.,36.,pos.y)*.48
  trunks._piece(pos+Vector3.UP*.53*size,Vector3(.31,2.34,.31)*size,"815037",az)
  var hue=i%3
  var palette=[["236154","307865","51965e"],["285349","3a7456","75a45a"],["336449","629253","a1b95a"]][hue]
  if i%13==0:palette=["a83a29","db5a24","ffae36"]
  for layer in 3:
   var r=(2.97-.49*layer)*size
   crowns._piece(pos+Vector3.UP*(2.04+layer*1.03)*size,Vector3(r,2.5*size,r),palette[layer],az)
 for line in Land.TRAILS:
  for k in range(1,line.size()):
   var a=line[k-1]
   var b=line[k]
   var direction=a.direction_to(b).orthogonal()
   for j in range(ceili(a.distance_to(b)*.64)):
    var p=a.lerp(b,rng.randf())+direction*(1. if j%2 else -1.)*rng.randf_range(2.48,3.52)
    if p.x> -76. or p.distance_to(Land.SUMMIT)<7. or _road(p).x<2.37:continue
    var pt=Vector3(p.x,land.height(p),p.y)
    petals._piece(pt,Vector3(.79,.48,.61),"779439")
    var color=["fff2b8","ffb44d","f99790","b5a3ed"][j%4]
    for m in 5:
     var off=Vector3(.21*cos(2.4*m),rng.randf_range(.19,.31),.16*sin(2.4*m))
     petals._piece(pt+off,Vector3(.138,.105,.122),color)
 var pine=CylinderMesh.new()
 pine.height=1.
 pine.top_radius=.055
 pine.radial_segments=9
 pine.rings=0
 var stone=SphereMesh.new()
 stone.radial_segments=7
 stone.rings=3
 var floret=SphereMesh.new()
 floret.radial_segments=5
 floret.rings=2
 _batch(crowns,pine,"Pines")
 _batch(trunks,trunks.cube,"Cedar")
 _batch(boulders,stone,"Scree")
 _batch(petals,floret,"Flowers")

func _batch(bank,shape,label):
 var node=MultiMeshInstance3D.new()
 node.name=label
 # The headless renderer cannot read back GPU instance buffers. Store
 # each transform as three rows followed by its linear RGBA tint.
 var instances=PackedFloat32Array()
 for item in bank.pieces:
  var b=item[0].basis
  var t=item[0].origin
  var c=item[1]
  instances.append_array(PackedFloat32Array([
   b.x.x,b.y.x,b.z.x,t.x,b.x.y,b.y.y,b.z.y,t.y,b.x.z,b.y.z,b.z.z,t.z,
   c.r,c.g,c.b,c.a]))
 node.set_meta("instances",instances)
 node.multimesh=MultiMesh.new()
 node.multimesh.transform_format=MultiMesh.TRANSFORM_3D
 node.multimesh.use_colors=true
 node.multimesh.mesh=shape
 hills.add_child(node)
 node.owner=hills

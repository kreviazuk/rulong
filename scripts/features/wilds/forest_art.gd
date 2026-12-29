extends RefCounted

# The Brook and Pony Club share their four species, bark, tack and coat.
# Trunks and the riding path never depend on a graphics preset.
const Kit=preload("res://scripts/features/quay/pier_art.gd")
const Grove=preload("res://scripts/features/bay33/trails/art/grove.gd")
const Brush=Grove.Brush
const PINE="225649"
const TIMBER="704734"
const HONEY="d39755"
const DAWN="ebbc77"
const CLAY="b14635"
const LIGHT="fff2ca"
const SIDE=[-1.,1.]
var kit=Kit.new()
var boxes=kit.boxes
var _stands={}
var _hidden=[]
var _groups=[]
var _poses=[]
var _focus=Vector2.INF
var _last_lens=Vector3.INF

func build(f,s,root):
 _stable(s,root)
 _entrance(f,s,root)
 _directions(f,s,root)
 _trail(f,s,root)
 _wood(f,s,root)

func _group(root,title,point):
 var node=Node3D.new()
 node.name=title
 node.position=point
 root.add_child(node)
 return node

func _stable(s,root):
 var unit=_group(root,"PineCreekStable",Vector3(111.85,.46,-107.))
 unit.rotation.y=-PI*.5
 # Lanterns hang under a two-pitching roof. A slatted loft sits above
 # the sliding front doors and the cream horseshoe on the ridge.
 boxes._box(0,1.44,0,6.62,2.94,5.36,"873831")
 for i in 24:
  var x=(i-11.5)*.274
  boxes._box(x,1.49,2.696,.263,2.94,.096,["c45137","b74733","ca5a42"][i%3])
 for side in SIDE:
  for j in 20:
   boxes._box(side*3.335,1.46,(j-9.5)*.267,.097,2.91,.254,["af452e","bf5033"][j%2])
  for z in [-2.68,2.68]:boxes._box(side*3.32,1.55,z,.18,3.16,.18,LIGHT)
  for z in [-1.63,0.,1.63]:
   boxes._box(side*3.414,1.68,z,.086,1.12,1.22,LIGHT)
   boxes._box(side*3.467,1.68,z,.056,.942,1.04,"366176")
   boxes._box(side*3.517,1.68,z,.063,.04,1.06,LIGHT)
   boxes._box(side*3.52,1.68,z,.066,.951,.04,LIGHT)
  var door=side*.84
  boxes._box(door,1.08,2.79,1.61,2.13,.11,"63392d")
  for j in 7:boxes._box(door+(j-3)*.223,1.07,2.866,.212,2.06,.062,["9a5334","ac653c"][j%2])
  for d in SIDE:
   kit._rod(Vector3(door-.75,1.04+d*.92,2.928),Vector3(door+.75,1.04-d*.92,2.928),.057,LIGHT)
   boxes._box(door+d*.781,1.06,2.936,.09,2.07,.065,LIGHT)
   boxes._box(door,1.05+d*.996,2.937,1.64,.098,.07,LIGHT)
  boxes._box(side*.145,1.06,3.,.067,.29,.114,TIMBER)
  var lx=side*2.474
  kit._lantern(Vector3(lx,2.16,3.),Kit.GLOW)
  boxes._box(lx,2.529,2.912,.081,.093,.51,TIMBER)
  # Hay bales outside each stall and the striped saddlery awning.
  for j in 2:
   kit._disk(Vector3(lx,.286+j*.53,3.06),.27,.8,DAWN,Vector3.RIGHT)
   for gap in SIDE:kit._disk(Vector3(lx+gap*.198,.286+j*.53,3.06),.28,.053,TIMBER,Vector3.RIGHT)
  boxes._piece(Vector3(1.844*side,3.91,0),Vector3(4.28,.21,6.51),PINE,Basis(Vector3.BACK,-.457*side))
  for j in 11:
   boxes._piece(Vector3(1.844*side,4.043,(j-5)*.619),Vector3(4.322,.082,.072),"347560",Basis(Vector3.BACK,-.457*side))
  kit._rod(Vector3(0,4.9,3.24),Vector3(3.789*side,3.04,3.24),.127,LIGHT)
 for i in 21:
  boxes._box(0,2.964+i*.09,0,6.89-.318*i,.102,5.41,"b24835" if i%2 else CLAY)
 boxes._box(0,3.,0,7.42,.16,6.26,LIGHT)
 boxes._box(0,4.936,0,.292,.207,6.59,"56805e")
 boxes._box(0,2.548,2.947,4.03,.649,.233,TIMBER)
 boxes._box(0,2.548,3.067,3.95,.551,.035,PINE)
 for i in 10:
  var a=.79+i*.475
  var b=a+.475
  kit._rod(Vector3(.393*sin(a),3.819+.393*cos(a),2.79),Vector3(.393*sin(b),3.819+.393*cos(b),2.79),.073,Kit.BRASS)
 var shell=kit._batch(s,unit,boxes,boxes.cube,81.)
 boxes._words(s,shell,"Pine Creek Stable",Vector3(0,2.548,3.096),3.68,.393)
 kit._finish(s,unit,60.)
 s.district.landmarks.append([AABB(Vector3(107.95,.33,-110.98),Vector3(7.91,5.19,7.91)),unit])
 s.bulb(Vector3(108.24,2.49,-106.77),"ffbb67",5.39,4.21)

func _entrance(f,s,root):
 var gate_height=f.height(Vector2(104,-86))
 var unit=_group(root,"MapleWoodsGate",Vector3(104,gate_height,-86))
 for side in SIDE:
  var x=2.21*side
  kit._disk(Vector3(x,1.94,0),.161,3.93,TIMBER)
  kit._disk(Vector3(x,.325,0),.268,.67,"918073")
  kit._disk(Vector3(x,3.857,0),.184,.249,DAWN)
  kit._lantern(Vector3(x,2.81,.433),Kit.GLOW,.91)
  boxes._box(x,3.194,.254,.119,.1,.744,TIMBER)
  kit._rod(Vector3(x,2.13,0),Vector3(x-side*.92,3.39,0),.082,HONEY)
  for i in 6:
   var z=-7.-1.83*i
   var p=Vector2(104+side*(f._mouth(-86.+z)-.11),-86.+z)
   var foot=Vector3(p.x,f.height(p),p.y)-unit.position
   kit._disk(foot+Vector3.UP*.47,.084,1.16,TIMBER)
   kit._disk(foot+Vector3.UP*1.061,.103,.096,DAWN)
   if i==0:continue
   var prev_p=Vector2(104+side*(f._mouth(p.y+1.83)-.11),p.y+1.83)
   var prev=Vector3(prev_p.x,f.height(prev_p),prev_p.y)-unit.position
   for h in [.44,.863]:kit._rod(foot+Vector3.UP*h,prev+Vector3.UP*h,.057,HONEY)
 boxes._box(0,3.52,0,5.38,.86,.25,TIMBER)
 boxes._box(0,3.52,.13,5.227,.692,.052,PINE)
 boxes._box(0,3.996,0,5.66,.129,.63,HONEY)
 for side in SIDE:
  for j in 3:boxes._piece(Vector3(side*(2.06+.125*j),3.54+.094*(j-1),.184),Vector3(.185,.073,.042),Kit.BRASS,Basis(Vector3.BACK,side*.49))
 var shell=kit._batch(s,unit,boxes,boxes.cube,61.)
 boxes._words(s,shell,"Maple Woods",Vector3(0,3.52,.164),3.64,.462)
 boxes._words(s,shell,"Bay Station",Vector3(0,3.52,-.16),3.64,.462,PI)
 kit._finish(s,unit,47.)
 s.bulb(Vector3(104,3.55,-85.61),"ffc588",5.4,3.6)

func _directions(f,s,root):
 var foot=Vector3(f.SIGN.x,f.height(f.SIGN),f.SIGN.y)
 var unit=_group(root,"PineCreekFork",foot)
 kit._disk(Vector3(0,1.38,0),.092,2.83,TIMBER)
 kit._ball(Vector3(0,2.85,0),Vector3(.2,.26,.2),Kit.GLOW)
 for side in SIDE:
  var y=2.+side*.321
  boxes._box(.22*side,y,.11,2.47,.538,.101,TIMBER)
  boxes._box(.22*side,y,.169,2.36,.453,.052,PINE)
  for d in SIDE:
   boxes._piece(Vector3(1.16*side,y+d*.063,.221),Vector3(.217,.062,.049),Kit.BRASS,Basis(Vector3.BACK,-d*side*.72))
 var board=kit._batch(s,unit,boxes,boxes.cube,47.)
 for side in SIDE:
  boxes._words(s,board,"Creek" if side<0. else "Pine Ridge",Vector3(.014*side,2.+side*.321,.216),1.69,.292)
 kit._finish(s,unit,47.)
 s.district.landmarks.append([AABB(foot-Vector3(1.47,0,.14),Vector3(2.94,3.06,.41)),unit])

func _trail(f,s,root):
 var unit=_group(root,"CreekCrossings",Vector3.ZERO)
 for z in f.BRIDGES:
  for i in 34:
   var x=80.+(i-16.5)*.321
   boxes._box(x,.385,z,.312,.175,4.16,[DAWN,"eab877","df9a60","ebb577"][i%4])
   if i%3==0:
    for side in SIDE:kit._disk(Vector3(x,.477,z+side*1.67),.038,.013,TIMBER)
  for side in SIDE:
   var edge=z+side*1.973
   boxes._box(80.,.121,edge,10.971,.412,.218,TIMBER)
   for h in [.69,1.24]:boxes._box(80.,h,edge,10.923,.105,.151,HONEY)
   for i in 7:
    var x=80.+(i-3)*1.788
    boxes._box(x,-.067,edge,.182,2.955,.181,TIMBER)
    boxes._box(x,1.46,edge,.234,.113,.233,DAWN)
    if i in [0,6]:kit._ball(Vector3(x,1.642,edge),Vector3(.171,.27,.171),Kit.GLOW)
  for x in [-4.,4.]:
   kit._rod(Vector3(80.+x,-.24,z-1.78),Vector3(80.+x,.162,z+1.78),.171,TIMBER)
 for at in f.LOGS:
  var left=Vector3(at.x,f.height(at+Vector2.UP*2.22)+.216,at.y-2.22)
  var right=Vector3(at.x,f.height(at+Vector2.DOWN*2.22)+.216,at.y+2.22)
  var axis=left.direction_to(right)
  kit._rod(left,right,.224,TIMBER)
  for side in SIDE:
   var end=(left if side<0. else right)+side*axis*.05
   kit._disk(end,.19,.044,DAWN,axis)
   kit._disk(end+side*axis*.024,.105,.039,HONEY,axis)
   kit._disk(end-side*axis*.31,.231,.191,LIGHT,axis)
   kit._disk(end-side*axis*.533,.234,.18,Kit.RED,axis)
   kit._disk(end+Vector3.UP*.342,.046,1.52,PINE)
   boxes._box(end.x+.014,end.y+1.,end.z+side*.229,.074,.34,.516,Kit.RED)
  # Signal a jump early from both directions with three chalk arrows.
  for side in SIDE:
   for j in 3:
    var x=at.x+side*(3.1+j*.77)
    var p=Vector2(x,at.y)
    for arm in SIDE:
     var tip=Vector3(x,f.height(p)+.055,at.y)
     var wing=p+Vector2(side*.34,arm*.43)
     kit._rod(tip,Vector3(wing.x,f.height(wing)+.055,wing.y),.031,LIGHT)
 kit._finish(s,unit,86.)

func _wood(f,s,root):
 var brush=Brush.new()
 var grove=Grove.new()
 var rng=RandomNumberGenerator.new()
 rng.seed=317031
 var cone=CylinderMesh.new()
 cone.height=1.
 cone.top_radius=.1
 cone.bottom_radius=1.
 cone.radial_segments=7
 cone.rings=0
 var trunk=cone.duplicate()
 trunk.top_radius=.69
 brush.shapes[1]=trunk.surface_get_arrays(0)
 var ball=SphereMesh.new()
 ball.radius=1.
 ball.height=2.
 ball.radial_segments=6
 ball.rings=2
 brush.shapes[2]=ball.surface_get_arrays(0)
 brush.shapes.append(cone.surface_get_arrays(0))
 var meshes=[]
 for k in 4:meshes.append(grove._tree(brush,k))
 for k in 4:meshes.append(grove._patch(brush,k))
 meshes.append(grove._shadow_mesh())
 for mesh in meshes:_poses.append([])
 # A jittered grove, with gradual thinning near both bridge mouths, the
 # stables and the bridle path. Every colliding trunk exists at all presets.
 for x in range(41,144,4):
  for z in range(-172,-102,4):
   var p=Vector2(x+rng.randf_range(-1.32,1.32),z+rng.randf_range(-1.32,1.32))
   if not f._in_land(p,.69) or f.HOUSE.grow(2.5).has_point(p) or p.distance_to(f.STABLE)<6.77:continue
   if f._trail_distance(p)<3.53 or f._bank(p.x,p.y)<1.1:continue
   if p.distance_squared_to(f.SIGN)<4.:continue
   if rng.randf()<.19:continue
   var tree=[0,1,0,1,2,2,3][rng.randi_range(0,6)]
   var size=rng.randf_range(.82,1.48)
   var at=Vector3(p.x,f.height(p)-.092,p.y)
   var orientation=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,size*rng.randf_range(.9,1.18),size))
   _stands.get_or_add(f._cell(p),[]).append([tree,_poses[tree].size(),at,size])
   _poses[tree].append(Transform3D(orientation,at))
   f._tree(p,.34+.21*size)
   _shade(f,p,size*1.71)
 for i in [380,680,980][s.quality]:
  var p=Vector2(rng.randf_range(40.,144.),rng.randf_range(-172.,-102.))
  if not f._clear(p,.18) or f._trail_distance(p)<2.23 or absf(f._bank(p.x,p.y))<.28:continue
  var kind=rng.randi_range(4,7)
  var size=rng.randf_range(.49,1.)
  _poses[kind].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),Vector3(p.x,f.height(p)-.063,p.y)))
  if s.quality>0:_shade(f,p,size*.62)
 for j in 71:
  var z=f.NORTH+1.+j
  var x=f._stream(z)+rng.randf_range(-1.6,1.6)+(1.31 if j%2 else -1.31)
  var size=rng.randf_range(.38,1.14)
  _poses[7].append(Transform3D(Basis(Vector3.UP,j*.78).scaled(Vector3.ONE*size),Vector3(x,-.89,z)))
 for i in meshes.size():
  grove._batch(root,meshes[i],_poses[i])
  var cluster=root.get_child(-1)
  if i!=8:cluster.material_override=s.mat(3 if i<4 else 2)
  # Keep the distant silhouette, but cull ground cover behind the fog.
  if i>=4:cluster.visibility_range_end=[87.,102.,129.][s.quality]
  cluster.layers=4
  _groups.append(cluster.multimesh)
 brush.camera.free()
 brush.free()

func _shade(f,p,scale):
 var dx=f.height(p+Vector2.RIGHT*.5)-f.height(p-Vector2.RIGHT*.5)
 var dz=f.height(p+Vector2.DOWN*.5)-f.height(p-Vector2.DOWN*.5)
 var basis=Basis(Vector3(1,dx,0)*scale,Vector3.UP,Vector3(0,dz,1)*scale)
 _poses[8].append(Transform3D(basis,Vector3(p.x,f.height(p)+.044,p.y)))

func sight(s,p):
 if _focus==p and _last_lens==s.cam.position:return
 _focus=p
 _last_lens=s.cam.position
 # Only hide trees between the camera and the rider. The forest still
 # appears behind the avatar and through the gaps on either side.
 for item in _hidden:
  _groups[item[0]].set_instance_transform(item[1],_poses[item[0]][item[1]])
 _hidden.clear()
 var feet=Vector3(p.x,s.ground_height(p)+.69,p.y)
 var cell=Vector2i(floori(p.x/6.),floori(p.y/6.))
 var face=feet+Vector3.UP*(2.24 if s.district.forest.riding else .91)
 var lens=s.cam.position
 for x in range(cell.x-2,cell.x+3):
  for z in range(cell.y-2,cell.y+3):
   for t in _stands.get(Vector2i(x,z),[]):
    var crown=t[2]+Vector3.UP*(3.1*t[3])
    var gap=Geometry3D.get_closest_point_to_segment(crown,face,lens)
    var trunk=Geometry2D.get_closest_point_to_segment(Vector2(t[2].x,t[2].z),p,Vector2(lens.x,lens.z))
    if gap.distance_squared_to(crown)<pow(t[3]*2.09,2.) or trunk.distance_squared_to(Vector2(t[2].x,t[2].z))<.47:
     _groups[t[0]].set_instance_transform(t[1],Transform3D(Basis.from_scale(Vector3.ONE*.001),t[2]))
     _hidden.append(t)

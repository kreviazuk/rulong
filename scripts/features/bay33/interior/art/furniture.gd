extends "res://scripts/features/lights/hearth_art.gd"

# All props keep their original plan id, pose and one-tile footprint.
# The upholstery is bevelled before batching; a complete sofa is one mesh.
const CUSTOM=[1,2,3,7,27,29,32]
const SHEET="fff7e5"
const LACQUER="437878"
const FLAX="ffda96"
const OXIDE="b46345"
const ROSE="e97559"
const INK="283d49"
var door_panel
var steam=[]
var shadows
var good
var bad
var collision
var soft

func prepare():
 super.prepare()
 good=_ink("5affc3")
 bad=_ink("ff5345")
 collision=_ink("ff7260")
 collision.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 collision.albedo_color.a=.43
 soft=StandardMaterial3D.new()
 soft.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 soft.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var stops=Gradient.new()
 stops.offsets=PackedFloat32Array([0.,.34,.66,.97])
 stops.colors=PackedColorArray([Color("361d1490"),Color("361d147b"),Color("48281e39"),Color("48281e00")])
 var tex=GradientTexture2D.new()
 tex.width=64
 tex.height=64
 tex.gradient=stops
 tex.fill=GradientTexture2D.FILL_RADIAL
 tex.fill_from=Vector2(.5,.5)
 tex.fill_to=Vector2(1.,.5)
 soft.albedo_texture=tex

func _ink(hue):
 var paint=StandardMaterial3D.new()
 paint.albedo_color=Color(hue)
 paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return paint

func _attach(mesh,shading=true):
 var part=MeshInstance3D.new()
 part.mesh=mesh
 if not shading:part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(part)
 return part

func contact():
 var plane=PlaneMesh.new()
 plane.size=Vector2(1.37,1.14)
 plane.material=soft
 return _attach(plane,false)

func contacts(items):
 if is_instance_valid(shadows):shadows.free()
 shadows=null
 if items.is_empty():return
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 plane.material=soft
 var batch=MultiMesh.new()
 batch.transform_format=MultiMesh.TRANSFORM_3D
 batch.mesh=plane
 batch.instance_count=items.size()
 var index=0
 for i in items:
  var node=items[i]
  var box=node.transform*node.get_aabb()
  var span=box.size
  var center=box.get_center()
  center.y=.028
  batch.set_instance_transform(index,Transform3D(Basis.IDENTITY.scaled(Vector3(span.x*1.48+.43,1.,span.z*1.48+.43)),center))
  index+=1
 shadows=MultiMeshInstance3D.new()
 shadows.multimesh=batch
 shadows.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(shadows)

func outline_node():
 for s in [-1,1]:
  for t in [-1,1]:
   b(.91*s,0,.675*t,.067,.053,.53,WHITE)
   b(.675*s,0,.91*t,.53,.053,.067,WHITE)
   tube(.91*s,0,.91*t,.069,.062,WHITE)
  b(.089*s,.012,.898,.084,.066,.314,WHITE,0,-s*45)
 return _attach(_mesh(),false)

func lattice():
 for i in 54:
  _at(i)
  for x in [-.93,.93]:
   for z in [-.93,.93]:
    b(x,.019,z,.129,.018,.021,WHITE)
    b(x,.019,z,.021,.018,.129,WHITE)
 shift=Vector3.ZERO
 var result=_attach(_mesh(),false)
 result.material_override=_ink("fff2b4")
 return result

func _puff(x,y,z,w,h,d,r,hue,roll=0.,pitch=0.):
 # Six faces share the outer bevel's analytical normals. This avoids the
 # flat cube corners that catch hard highlights on pillows and chair arms.
 var tint=Color(hue)
 var value=tint.lerp(tint.srgb_to_linear(),.49).darkened(.047)
 var radius=minf(r,minf(w,minf(h,d))*.49)
 var half_size=Vector3(w,h,d)*.5
 var inside=half_size-Vector3.ONE*radius
 var rot=Basis.from_euler(Vector3(deg_to_rad(pitch),0,deg_to_rad(roll)))
 var center=Vector3(x,y,z)
 for side in 3:
  var u=(side+1)%3
  var v=(side+2)%3
  var xx=[-half_size[u],-inside[u],inside[u],half_size[u]]
  var yy=[-half_size[v],-inside[v],inside[v],half_size[v]]
  for polarity in [-1,1]:
   var first=vertices.size()
   for j in 4:
    for k in 4:
     var at=Vector3.ZERO
     at[side]=half_size[side]*polarity
     at[u]=xx[k]*polarity
     at[v]=yy[j]
     var near=at.clamp(-inside,inside)
     var n=(at-near).normalized()
     vertices.append(center+rot*(near+n*radius))
     normals.append(rot*n)
     colors.append(value)
     if j<3 and k<3:
      var a=first+j*4+k
      indices.append_array(PackedInt32Array([a,a+4,a+1,a+1,a+4,a+5]))

func _feet(w,d,h):
 for s in [-1,1]:
  for t in [-1,1]:
   tube(w*s,h*.53,d*t,.058,h,"874c36",s*-6)
   tube((w+.007)*s,.035,d*t,.06,.068,BRASS)

func _bed(double):
 var w=1.76 if double else 1.37
 _feet(w*.41,.734,.246)
 _puff(0,.243,0,w+.025,.208,1.838,.058,"ae653e")
 _puff(0,.561,-.848,w+.025,1.011,.136,.057,"9a583c")
 _puff(0,.785,-.77,w-.121,.457,.129,.063,"e6a36a")
 for i in 6:tube((i-2.5)*(w-.32)/5.,.816,-.692,.027,.024,BRASS,0,90)
 _puff(0,.416,-.007,w,.225,1.773,.112,SHEET)
 for side_sign in [-1,1]:
  _puff(w*.226*side_sign,.611,-.521,w*.444,.207,.436,.1,SHEET,side_sign*3.,11.)
  _puff(w*.226*side_sign,.646,-.59,w*.448,.168,.064,.032,"f3d6ae",side_sign*3.,11.)
 _puff(0,.489,.271,w+.061,.237,1.302,.113,c[3])
 _puff(0,.584,-.217,w+.075,.138,.26,.065,"9edbd0")
 for i in 4:
  for j in 3:
   var x=(i-1.5)*(w-.16)*.25
   var z=.076+j*.176
   b(x,.614,z,.077,.016,.077,BUTTER,0,45)
   b(x,.622,z,.039,.009,.039,c[3],0,45)
 _puff(0,.637,.683,w+.082,.104,.343,.045,ROSE)
 for i in 2:b(0,.695,.71+i*.056,w-.051,.011,.024,BUTTER)
 for i in 12:tube((i-5.5)*(w-.127)/11.,.631,.852,.018,.105,FLAX,0,-16.)

func _sofa():
 # Flatwoven rug with a contrast border, contained in the sofa tile.
 b(0,.006,.187,1.723,.012,1.322,"447e77")
 b(0,.014,.187,1.66,.006,1.258,"ebcd91")
 b(0,.019,.187,1.613,.006,1.219,"528e87")
 for i in 11:
  var x=(i-5)*.143
  b(x,.023,.697,.072,.006,.072,SHEET,0,45)
  b(x,.027,.697,.038,.006,.038,ROSE,0,45)
 for i in 21:b((i-10)*.078,.005,.881,.031,.011,.099,FLAX)
 _feet(.718,.388,.227)
 _puff(0,.246,0,1.785,.198,1.03,.079,"a04f3b")
 _puff(0,.62,-.394,1.766,.873,.249,.119,c[2],0,-7.)
 for s in [-1,1]:
  _puff(.363*s,.434,.124,.732,.239,.801,.105,"ed9365")
  _puff(.365*s,.807,-.188,.731,.59,.257,.122,"e88154",0,-13.)
  _puff(.811*s,.566,.019,.217,.574,1.028,.107,c[2])
  tube(.391*s,.819,-.045,.03,.033,OXIDE,0,90)
  var tint=FLAX if s==1 else "75bba9"
  _puff(.576*s,.736,.096,.35,.383,.203,.093,tint,-s*15.,-14.)
  b(.576*s,.759,.203,.133,.134,.022,SHEET,45-s*16,0,-14.)
  b(.576*s,.759,.217,.072,.077,.02,tint,45-s*16,0,-14.)

func _wardrobe():
 _feet(.523,.317,.19)
 b(0,1.054,-.374,1.392,1.852,.124,BARK)
 for s in [-1,1]:
  b(.658*s,1.079,-.03,.09,1.86,.816,"b36d41")
 for i in [.188,.591,1.96]:_puff(0,i,-.013,1.438,.103,.872,.035,OAK)
 for j in 2:
  b(0,.305+.182*j,.329,1.214,.176,.108,"df9963")
  tube(0,.306+.182*j,.41,.039,.064,BRASS,0,90)
 tube(0,1.783,-.019,.029,1.24,BRASS,90)
 for i in 5:
  var x=(i-2)*.212
  tube(x,1.714,0,.011,.121,BRASS)
  var tone=["faa161","a1d4c5",SHEET,"ea7c62","4e8090"][i]
  _puff(x,1.344,-.041,.179,.624,.414,.069,tone,-4.)
  b(x,1.094,.17,.138,.038,.019,FLAX)
 _puff(-.296,.743,-.013,.48,.222,.499,.044,SAGE)
 _puff(.296,.743,-.013,.48,.222,.499,.044,ROSE)

func _hinge():
 if not door_panel:
  _puff(.311,1.28,0,.617,1.27,.079,.028,"b56f49")
  b(.313,1.281,.045,.51,1.148,.035,"e7ad73")
  for j in 5:b(.111+j*.101,1.28,.069,.016,1.109,.027,"ca8b57")
  tube(.523,1.24,.109,.047,.067,BRASS,0,90)
  oval(.523,1.24,.153,.046,.044,.033,FLAX)
  door_panel=_mesh()
 var leaf=MeshInstance3D.new()
 leaf.mesh=door_panel
 return leaf

func _hob():
 _feet(.592,.345,.146)
 _puff(0,.568,0,1.479,.938,.893,.061,LACQUER)
 for s in [-1,1]:
  _puff(.355*s,.498,.454,.678,.669,.076,.037,SAGE)
  b(.355*s,.496,.498,.562,.524,.018,"9ad4bc")
  oval(.112*s,.701,.529,.04,.04,.043,BRASS)
 _puff(0,.945,.45,1.388,.167,.086,.031,"b7d8be")
 for k in 3:
  tube((k-1)*.222,.943,.53,.057,.093,INK,0,90)
  b((k-1)*.222,.956,.58,.013,.057,.021,WHITE,19)
 _puff(0,1.081,0,1.593,.129,1.041,.06,OAK)
 _puff(0,1.128,0,1.602,.06,1.051,.029,FLAX)
 _puff(0,1.174,0,1.347,.058,.861,.028,INK)
 tube(-.216,1.208,0,.34,.031,ROSE)
 tube(.421,1.21,.045,.18,.026,"859399")
 tube(.421,1.227,.045,.142,.019,INK)
 tube(-.216,1.395,0,.32,.339,"c64237")
 tube(-.216,1.564,0,.337,.045,SHEET)
 oval(-.216,1.592,0,.324,.116,.324,"e65743")
 tube(-.216,1.722,0,.078,.079,INK)
 for s in [-1,1]:
  _puff(-.216+s*.364,1.503,0,.173,.079,.11,.032,INK)
 oval(-.417,1.421,.246,.062,.081,.021,"f09272")

func _dining(short):
 var h=.541 if short else .81
 var w=1.266 if short else 1.683
 _feet(w*.39,.293,h)
 _puff(0,h-.092,0,w-.176,.138,.718,.039,WOOD)
 _puff(0,h,0,w,.111,.938,.047,"dd9457")
 _puff(0,h+.061,0,w-.084,.03,.87,.014,"f0bf81")
 b(0,h+.084,0,.358,.016,.904,c[3])
 for s in [-1,1]:
  b(.135*s,h+.094,0,.027,.009,.904,BUTTER)
  tube(w*.286*s,h+.093,.014,.197,.031,WHITE)
  tube(w*.286*s,h+.116,.014,.162,.019,FLAX)
  tube(w*.286*s,h+.145,.014,.143,.053,WHITE)
  tube(w*.286*s,h+.175,.014,.116,.021,"b96438")
  tube(w*.286*s,h+.123,-.279,.063,.095,SAGE)
 _plant(0,h+.097,-.183,.342)

func object_at(id):
 shift=Vector3.ZERO
 turn=0.
 if id not in CUSTOM:return fixture(id,2)
 var key=1000+id
 if not mesh_cache.has(key):
  match id:
   1,29:_bed(id==29)
   2:_sofa()
   3:_hob()
   7,32:_dining(id==32)
   27:_wardrobe()
  mesh_cache[key]=_mesh()
 var obj=MeshInstance3D.new()
 obj.mesh=mesh_cache[key]
 if id==27:
  for s in [-1,1]:
   var leaf=_hinge()
   leaf.position=Vector3(.612*s,0,.41)
   leaf.scale.x=-s
   obj.add_child(leaf)
 return obj

func animate(m,fixtures,items,dt):
 var current=[]
 for person in m.people:
  if person.target>=0 and not person.moving and person.pose not in ["walk","idle"]:
   current.append(person.target)
 var pot=-1
 for i in items:
  var kind=fixtures[i][0]
  if kind==27:
   var open=i in current or (m.mode=="edit" and m.selected==i and m.hover<0)
   for leaf in items[i].get_children():
    var angle=signf(leaf.position.x)*(1.015 if open else 0.)
    leaf.rotation.y=lerpf(leaf.rotation.y,angle,1.-exp(-dt*8.))
  if kind==3 and i in current:pot=i
 if pot>=0 and steam.is_empty():
  var vapor=_ink("fff4d7")
  vapor.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  vapor.albedo_color.a=.42
  var cloud=SphereMesh.new()
  cloud.rings=3
  cloud.radial_segments=8
  cloud.material=vapor
  for j in 4:steam.append(_attach(cloud,false))
 for j in steam.size():
  var puff=steam[j]
  puff.visible=pot>=0
  if pot<0:continue
  var phase=fposmod(m.elapsed*.79+j*.25,1.)
  puff.position=items[pot].transform*Vector3(-.215+.097*sin(phase*TAU),1.71+.818*phase,.08)
  puff.scale=Vector3(.147,.186,.143)*maxf(.001,sin(phase*PI))

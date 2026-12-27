extends "res://scripts/features/bay32/villa/art/house.gd"

var orchard:Node3D
var float_ring:Node3D
var boat:Node3D

func build(spec:Dictionary):
 _prepare(spec.quality,spec.night)
 finish.set_shader_parameter("pool",spec.pool)
 finish.set_shader_parameter("garden",spec.garden)
 _house(spec)
 _terrace(spec)
 _borders()
 _flush(self)
 if spec.pool:_float()
 if spec.tree and spec.garden:
  orchard=Node3D.new()
  orchard.name="Citrus"
  add_child(orchard)
  _tree(-9.,.35,5.58,1.02,true)
  _flush(orchard)
 _seascape()
 _illuminate()

func animate(dt,garage_open:bool):
 clock+=dt
 for mat in [finish,water,ocean]:mat.set_shader_parameter("clock",clock)
 _lift(dt,garage_open)
 if orchard and is_inside_tree():
  # Keep the camera clear when the player orbits through the crown.
  var lens=get_viewport().get_camera_3d()
  if lens:orchard.visible=to_local(lens.global_position).distance_squared_to(Vector3(-9.,2.47,5.58))>4.41
 if float_ring:
  float_ring.position.y=.096+.022*sin(clock*2.43)
  float_ring.rotation.x=.066*sin(clock*2.18)
  float_ring.rotation.z=.052*cos(clock*1.53)
 if boat:
  boat.position.y=-1.43+.133*sin(clock)
  boat.rotation.z=.081*sin(clock*.83)
  boat.position.x=9.+sin(clock*.048)*19.

func _terrace(spec):
 _box(.0,-.319,3.563,24.832,.553,21.718,"708281")
 _box(.0,-1.164,3.563,24.517,1.232,21.447,"67595a")
 _box(-13.461,-.931,.31,2.467,.619,8.113,"547346")
 for i in 9:
  _ball(-14.006,-1.291,-3.896+i*.931,2.216,1.569,1.643,"75888a" if i%2 else "a5a6a4")
 for i in 19:
  _ball(-11.831+i*1.349,-1.327,14.009,2.737,1.564,2.229,"9d9583" if i%2 else "bcac94")
 _box(.0,-.083,7.,24.706,.15,14.5,"8cbc69",GRASS)
 _box(.0,-.052,1.496,24.663,.089,3.012,BEAM)
 for j in 11:
  var offset=((j*3)%4)*1.204
  for i in range(-1,6):
   var head=maxf(-12.331,-12.331+offset+i*4.812)
   var tail=minf(12.331,-12.331+offset+(i+1)*4.812)
   if tail-head<.05:continue
   _box((head+tail)*.5,-.015,.137+j*.2723,tail-head-.014,.033,.265,Color(cedar).darkened(rng.randf_range(.0,.112)),WOOD)
 for j in 8:
  for side in [-1,1]:
   _box(.673*side,-.012,3.513+j*.967,1.298,.044,.898,"e4d1b8" if j%2 else "efdcc3")
 _rail()
 if spec.pool:_pool()
 if spec.garden:_garden(spec)

func _rail():
 for side in [-1,1]:
  for i in 5:
   _lantern(12.18*side,3.5*i)
  _box(12.18*side,.634,7.,.094,.096,14.022,BEAM,WOOD)
  _box(12.18*side,.121,7.,.166,.178,14.08,stucco)
  for j in 16:_box(12.18*side,.373,.463+.872*j,.052,.495,.052,frame,METAL)
 for i in range(-3,4):_lantern(3.047*i,14.082)
 _box(0.,.612,14.088,24.455,.094,.095,BEAM,WOOD)
 _box(0.,.104,14.071,24.483,.178,.172,stucco)
 for i in 24:_box(-11.704+i*1.016,.376,14.068,.046,.467,.046,frame,METAL)

func _lantern(x,z):
 _box(x,.39,z,.266,.791,.262,stucco)
 _box(x,.744,z,.358,.072,.351,frame,METAL)
 _box(x,.921,z,.22,.281,.22,YELLOW,LAMP)
 _box(x,1.079,z,.331,.064,.331,frame,METAL)
 _halo(x,.922,z,1.038,.864,.162)

func _pool():
 _sheet(self,6.5,.045,7.25,7.529,4.501,water)
 _box(6.5,-.024,7.25,8.28,.059,5.28,"967e6c")
 for side in [-1,1]:
  for i in 16:
   _box(2.749+i*.5,.064,7.25+2.349*side,.491,.179,.302,"dcccc0" if i%2 else "efddc0")
   _box(2.749+i*.5,.093,7.25+2.184*side,.489,.083,.026,["39b8b3","4ebacc","3284ab"][i%3],METAL)
  for i in 9:
   _box(6.5+3.848*side,.064,5.295+i*.487,.298,.179,.477,"dcccc0" if i%2 else "efddc0")
   _box(6.5+3.687*side,.093,5.295+i*.487,.024,.083,.477,["3884ad","39a8b2","5bacc7"][i%3],METAL)
  # Brushed steel grab rails set into the coping, with a rounded return.
  var x=4.718+side*.409
  var steel="a6c2cb"
  _tube(x,.182,4.891,.17,.063,IRON,METAL)
  _tube(x,.379,4.891,.073,.424,steel,METAL)
  _tube(x,.307,5.397,.073,.596,steel,METAL)
  var prev=Vector3(x,.591,4.891)
  for j in range(1,10):
   var a=PI*j/9.
   var point=Vector3(x,.591+.253*sin(a),5.144-.253*cos(a))
   _bar(prev,point,.073,steel)
   prev=point
 for j in 2:
  _box(4.718,.144+.243*j,5.397,.813,.061,.15,"7198aa",METAL)
  _box(4.718,.176+.243*j,5.397,.728,.019,.135,"224b57")
 # Towels hang over the far end. Keep the swim path clear.
 for i in 3:
  var tone=["76b5bc",IVORY,linen][i]
  var y=.202+i*.091
  _box(9.234,y,4.898,.643,.096,.298,tone)
  for x in [9.016,9.452]:_box(x,y,4.898,.034,.103,.31,IVORY)
 _light(7.51,.88,7.62,"5bdfff",5.246,1.335)

func _float():
 float_ring=Node3D.new()
 float_ring.name="StripedRing"
 float_ring.position=Vector3(9.684,.096,5.61)
 add_child(float_ring)
 var prev=Vector3(.37,0.,0.)
 for i in range(1,25):
  var a=i*TAU/24.
  var p=Vector3(cos(a)*.37,0.,sin(a)*.37)
  _bar(prev,p,.222,IVORY if ((i-1)/3)%2==0 else "f45440",PAINT)
  prev=p
 _flush(float_ring,false)

func _garden(spec):
 var state=int(spec.plants)
 var crop=int(spec.crop)
 for i in 3:
  var x=-9.+i*2.
  var soil="62392b" if state>=2 else "8f5235"
  _box(x,.148,6.5,1.882,.32,3.463,TIMBER,WOOD)
  _box(x,.31,6.5,1.719,.065,3.163,soil)
  for s in [-1,1]:
   _box(x+s*.871,.341,6.5,.143,.086,3.461,cedar,WOOD)
   _box(x,.341,6.5+1.661*s,1.687,.086,.147,cedar,WOOD)
   for e in [-1,1]:
    _box(x+s*.868,.211,6.5+e*1.651,.184,.418,.174,BEAM,WOOD)
    _tube(x+s*.868,.425,6.5+e*1.651,.085,.019,GOLD,METAL)
    _box(x+s*.588,.163,6.5+e*1.733,.117,.303,.025,frame,METAL)
  for row in 4:
   var z=5.372+.741*row
   _ball(x,.349,z,1.703,.121,.589,Color(soil).darkened(.103))
   for col in [-1,1]:
    var u=x+col*.371+sin(i+row)*.047
    if spec.tree and i==0 and row<2:continue
    if state>0:_crop(u,z,state,crop)
    else:
     _ball(u,.395,z,.232,.039,.181,"503125")
     for q in 3:_ball(u+.13*col+.087*q,.402,z+.057*q,.107,.036,.086,"ad7355")
  # Wooden plant stakes show the current crop by silhouette and colour.
  if state>0:
   var tag=x+.602
   _box(tag,.616,7.85,.064,.58,.046,cedar,WOOD)
   _box(tag,.827,7.85,.354,.289,.061,IVORY)
   _ball(tag,.82,7.903,.172,.134,.062,["cd3556","ec4923","ec821e"][crop])
   _leaf(tag+.031,.904,7.919,.071,.034,.125,"4c8835",1.44,-.39)
 if not spec.tree:_basket(-9.,.369,7.864,1.391)
 if quality>0:
  for i in 5:_flower(-9.474+i*.237,.531,8.052,.127,PASTEL[i%4])
 _light(-7.,1.61,6.31,"ffd17e",4.996,1.417)

func _crop(x,z,state,crop):
 var height=[0.,.149,.296,.381][state]
 var y=.4+height
 var r=.154+height*.427
 if crop==1 and state>=2:
  _tube(x+.054,.858,z,.043,.931,cedar,WOOD)
  _tube(x,.766,z,.043,.86,"618636")
  y+=.398
 if state==3:
  if crop==0:
   _ball(x,.496,z,.463,.397,.456,"ed3857")
   _ball(x-.08,.614,z+.124,.068,.08,.073,"ff9b91")
   y-=.101
  elif crop==1:
   for j in 4:
    var a=j*2.4
    var xx=x+.164*cos(a)
    var zz=z+.17*sin(a)
    _ball(xx,.741+.091*j,zz,.277,.261,.273,"fa4526")
    _ball(xx,.853+.091*j,zz,.139,.089,.162,"588139")
  else:
   for j in 7:
    var a=j*TAU/7.
    _ball(x+.147*cos(a),.572,z+.147*sin(a),.292,.36,.291,"ef8527" if j%2 else "eb721d")
   _tube(x,.768,z,.083,.173,"628334",WOOD,.19)
   y=.846
 _tube(x,(y+.382)*.5,z,.037,y-.38,"598434")
 for j in 3+state:
  var a=j*2.4+z*.78
  var tone=["539742","77b744","9fcf4f"][j%3]
  _leaf(x+sin(a)*r*.479,y+.067,z+cos(a)*r*.479,r*.611,.089,r*1.27,tone,a,-.76+.124*j)
 if state==2 and crop!=0:_flower(x+.12,y+.125,z,.093,"ffdc68")

func _tree(x,y,z,k,fruit=false):
 var root=Vector3(x,y,z)
 var fork=root+Vector3(.046,1.158,-.039)*k
 _bar(root,fork,k*.243,BEAM,WOOD)
 _tube(x,y+.389*k,z,k*.339,k*.821,BEAM,WOOD,0.,0.,true)
 for i in 8:
  var a=i*2.4+z
  var reach=(.829-.061*i)*k
  var tip=fork+Vector3(sin(a)*reach,(.65+.14*i)*k,cos(a)*reach)
  var elbow=fork.lerp(tip,.58)+Vector3(sin(a),-.57,cos(a))*k*.19
  _bar(fork,elbow,k*.133,TIMBER,WOOD)
  _bar(elbow,tip,k*.084,BEAM,WOOD)
  var c=["34653f","438146","56953b","6eaa41"][i/2]
  _ball(tip.x,tip.y,tip.z,1.023*k,.91*k,1.047*k,c)
  for j in 9+quality*7:
   var b=j*2.4+a
   var latitude=rng.randf_range(-1.18,1.35)
   var branch=Vector3(sin(b)*cos(latitude),sin(latitude),cos(b)*cos(latitude))
   var point=tip+branch*k*rng.randf_range(.441,.618)
   var col=GREEN[clampi(i/2+roundi(branch.y)+j%2-1,0,3)]
   _leaf(point.x,point.y,point.z,.436*k,.123*k,.634*k,col,b,-latitude*.67+.158,.19)
  if fruit:
   for j in 2:
    var p=tip+Vector3(.496*sin(a+j),-.312,.511*cos(a+j))*k
    _ball(p.x,p.y,p.z,.267,.257,.268,"ff643b" if j else "fb9e28")
    _leaf(p.x+.045,p.y+.139,p.z,.092,.047,.163,GREEN[1],1.618,-.301)
    _ball(p.x-.039,p.y+.046,p.z+.119,.039,.057,.044,"ffd8ad")

func _borders():
 # The outlying planting strip is outside the playable fence.
 _box(10.11,-.099,-3.623,4.37,.214,7.19,"669850",GRASS)
 for j in 6:
  _box(9.243+(j%2)*1.22,.019,-.58-(j/2)*1.036,1.111,.039,.852,"b7b399")
 _tree(10.663,.01,-2.231,1.637)
 _tree(8.954,.01,-4.976,1.319)
 _tree(-14.033,-.672,-1.943,1.282)
 _tree(-13.326,-.711,2.624,1.315)
 for i in 10:
  var x=8.277+i*.405
  _shrub(x,.02,-.331,.561,9+quality*2)
  _flower(x,.382,-.197,.154,PASTEL[i%4])
 for s in [-1,1]:
  _box(12.442*s,-.392,4.756,.869,.668,9.964,BEAM,WOOD)
  for i in 21+quality*4:
   var z=i*(9.413/(21+quality*4))
   var h=.397+.081*sin(z*2.36)+.32*(1.-smoothstep(1.,6.,z))
   _shrub(s*12.441,.0,z,h,7+quality*3)
   if i%2==0:_flower(s*12.249,h*.768,z,.161,PASTEL[i%4])
  for j in 2:
   _basket(s*(3.689+1.573*j),.01,.019,1.345)
 for x in [-13.71,8.44,11.63]:
  for j in 6:
   var z=-.733-.563*j
   var rise=-.614 if x<0. else .024
   _shrub(x,rise,z,.757,8+quality*3)
   _flower(x+.104,rise+.637,z,.154,PASTEL[j%4])
 _string(Vector3(7.988,4.088,.042),Vector3(10.662,2.897,-2.234),6,.521)
 _string(Vector3(-11.9,3.064,.183),Vector3(-13.32,1.54,2.617),6,.454)
 for i in 31:
  var x=-11.671+i*.778
  _shrub(x,.01,14.053,.271,5+quality*2)
  if i%2==1:_flower(x,.223,13.889,.109,PASTEL[i%4])
 for i in 46+quality*29:
  var x=rng.randf_range(1.619,11.837)*(1. if i%2 else -1.)
  var z=rng.randf_range(3.141,10.412)
  if z>4.642 and z<9.928 and absf(x)>2.406 and absf(x)<10.658:continue
  _leaf(x,.023,z,.054,.029,.131,"508c47",i*.784,-.612)
  _leaf(x+.063,.028,z,.058,.033,.151,"7fac45",i*.184,-.726)
  if i%5==0:_flower(x,.052,z,.071,IVORY)
 _light(10.53,1.736,-1.283,"ffc46c",3.88,1.77)

func _seascape():
 _sheet(self,0.,-1.547,0.,304.,304.,ocean)
 preload("res://scripts/features/bay32/villa/art/horizon.gd").build(self)

extends RefCounted

const TEAK = "99664e"
const SNOW = "fff4d6"
const RED = "e74a37"
const DEEP = "18304b"
const GLOW = "ffdb8100"

func _light(b):
 b.bush(0,-1.,0,8.,3.9,6.9,"817475")
 b.bush(0,.04,0,6.8,3.2,6.3,"76a25a")
 for i in 5:
  var r = 2.2-i*.145
  b.post(0,4.08+2.46*i,0,r,2.47,RED if i%2 else SNOW)
  for s in [-1,1]:
   b.box(0,4.08+2.46*i,r*s,.63,1.13,.13,DEEP)
   b.box(0,4.08+2.46*i,(r+.077)*s,.39,.88,.051,"87ccc2")
 b.post(0,15.22,0,2.43,.697,DEEP)
 b.post(0,15.66,0,2.35,.21,RED)
 for i in 12:
  var p = Vector2(2.23,0).rotated(TAU*i/12.)
  b.post(p.x,16.18,p.y,.049,1.02,DEEP)
 b.ring(Vector3(0,16.67,0),Vector3.UP,2.23,.072,DEEP)
 b.post(0,17.,0,1.19,2.56,GLOW)
 for i in 8:
  var p=Vector2(1.23,0).rotated(TAU*i/8.)
  b.post(p.x,17.,p.y,.095,2.56,DEEP)
 b.post(0,19.,0,1.96,1.62,RED,true)
 b.post(0,20.,0,.117,1.39,DEEP)
 b.oval(0,20.81,0,.237,.237,.237,GLOW)

func _cottage(b,i):
 var paint = ["fff2c0","fda970","78d1c1","f19583","ede4c9"][i%5]
 var roof = ["377787","cb5739","294966","c24f3a"][i%4]
 b.box(0,2.43,0,6.54,4.86,5.31,paint)
 b.box(0,.53,0,6.7,1.06,5.39,"726667")
 for s in [-1,1]:
  b.box(s*1.88,5.3,0,4.37,.45,6.046,roof,Vector3(0,0,-s*.495))
  b.box(s*1.87,5.3,-3.036,4.37,.21,.14,SNOW,Vector3(0,0,-s*.495))
  b.box(s*1.964,2.58,-2.681,1.54,2.32,.13,DEEP)
  b.box(s*1.964,2.58,-2.766,1.25,2.,.05,GLOW if i%3 else "8cc0ce")
  b.box(s*1.964,2.58,-2.814,.13,2.,.05,SNOW)
  b.box(s*1.964,2.91,-2.82,1.34,.13,.067,SNOW)
  b.box(s*1.964,1.41,-2.805,1.68,.181,.53,SNOW)
 b.box(0,4.87,0,2.64,2.1,5.27,paint)
 b.box(0,1.62,-2.675,1.38,3.28,.21,roof)
 b.box(0,1.99,-2.81,.95,1.14,.12,GLOW)
 b.box(-1.931,5.82,1.21,.94,2.119,.97,"ab5742")
 b.box(-1.931,6.89,1.21,1.06,.29,1.086,SNOW)

func _piers(b):
 b.box(0,-.2,33,95.,3.21,12.8,"86645b")
 for i in 26:
  var x = i*3.62-45.
  b.post(x,.81,26.62,.399,2.84,TEAK)
  b.post(x,2.21,26.62,.413,.275,SNOW)
  if i%3==0:
   b.post(x,3.49,26.62,.125,3.7,DEEP)
   b.post(x,5.48,26.62,.405,.849,GLOW)
   b.post(x,6.1,26.62,.666,.47,DEEP,true)
  else:
   b.ring(Vector3(x,.789,26.18),Vector3.BACK,.536,.16,DEEP,"",12)
 for s in [-1,1]:
  for i in 3:
   b.box((i*1.2+12.)*s,.72,24,1.151,.616,4.9,"c88754")
  for x in [11.6,14.79]:
   b.post(x*s,.58,22.08,.231,2.52,TEAK)
   b.post(x*s,1.81,22.08,.265,.31,SNOW)

func _pine(b,x,y,z,h):
 b.post(x,y+h*.24,z,.125*h,h*.49,TEAK)
 b.post(x,y+h*.415,z,.405*h,h*.66,"2c7061",true)
 b.post(x,y+h*.676,z,.301*h,h*.668,"53a566",true)

func build(b,root):
 # The navigable rectangle is x [-140,140], z [-150,20].
 var rng := RandomNumberGenerator.new()
 rng.seed = 2319
 for i in 42:
  var angle = TAU*i/42.
  var p = Vector2(253,0).rotated(angle)
  var h = rng.randf_range(26.,65.)
  b.bush(p.x,-7.3,p.y-68.,55.,h,51.,["739eba","6989a5","97bfc0"][i%3])
  p = p*.834
  b.bush(p.x,-2.,p.y-68.,42.,h*.54,39.,["438e8c","4f827c","72b08b"][i%3])
 for i in 23:
  var p = Vector2(rng.randf_range(-117.,117.),-180. if i<14 else 61.)
  b.bush(p.x,-.83,p.y,29.,8.,15.,"94817b")
  b.bush(p.x,1.9,p.y,28.,7.1,14.3,"83b556")
  for j in 3:
   _pine(b,p.x+j*3.,6.,p.y,rng.randf_range(4.,11.))
 for s in [-1,1]:
  for i in 15:
   var z = -173.+i*15.
   b.bush(167.*s,-.8,z,17.,10.,22.,"7c7c77")
   b.bush(167.*s,3.,z,15.,9.5,21.,"83b556")
   _pine(b,165.*s,10.,z,9.+4.*sin(i))
 b.finish(root,"Headlands",false)
 _piers(b)
 for i in 10:
  b.frame = Transform3D(Basis(Vector3.UP,rng.randf_range(-.134,.136)),Vector3(-40.+i*8.5,1.34,32.))
  _cottage(b,i)
 b.frame = Transform3D.IDENTITY
 for i in 22:
  _pine(b,i*5.-58.,.5,39.,rng.randf_range(9.,18.))
 for p in [Vector3(-50.,0,28.),Vector3(-49.,0,-166.)]:
  b.frame.origin = p
  _light(b)
 b.finish(root,"Harbor",false)
 # A row of wind turbines on the eastern promontory.
 var fans = []
 for i in 3:
  var hub = Vector3(157.,23.+2.*sin(i),-111.+24.*i)
  b.post(hub.x,10.,hub.z,.585,2.*(hub.y-10.),SNOW)
  b.oval(hub.x,hub.y,hub.z,2.,1.,1.,SNOW)
  b.finish(root,"Tower"+str(i),false)
  for j in 3:
   b.frame.basis = Basis(Vector3.RIGHT,TAU*j/3.)
   b.oval(0,5.,0,.21,4.983,.58,SNOW)
   b.oval(0,9.,0,.21,.93,.29,RED)
  b.frame.basis = Basis.IDENTITY
  b.oval(0,0,0,.827,.875,.875,RED)
  var rotor=b.finish(root,"Blades"+str(i),false)
  rotor.position=hub-Vector3.RIGHT*1.73
  fans.append(rotor)
 return fans

func marker(b,side):
 var color = "ed402d" if side<0 else "0c9a84"
 b.post(0,.045,0,.59,.53,color)
 b.post(0,.32,0,.564,.12,SNOW)
 b.post(0,.6,0,.31,.45,color)
 b.post(0,.896,0,.299,.158,SNOW)
 b.post(0,1.12,0,.279,.34,color)
 b.post(0,1.42,0,.23,.27,DEEP)
 b.oval(0,1.67,0,.221,.212,.22,"ff844100" if side<0 else "4effc600")

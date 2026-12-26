extends "res://scripts/features/decor_room.gd"

# Batch by visibility. The ground, headland, mugs and lantern are all still
# in one mesh as the tent goes up and the supper moves off the grill.
const PIT=.93
const TOWER_Z=-3.21
const CREAM="ffefcd"
const BRASS="ffc14a"
const RED="e04a41"
const ROPE="ebbe87"
const IRON="343548"
const JADE="33b9ac"
const SIDES=[-1,1]
const BLOOM=["ff91b0","ffc642","ff714a","b5deff"]
const FOLIAGE=["4faf7e","298567","cd5535","559597"]
var _season=0
var _pieces=[]
var _flames=[]
var _glow
var _sparks
var _halo
var _beacon

func _finish(lit=false):
 var part=MeshInstance3D.new()
 part.mesh=_mesh()
 add_child(part)
 if lit:
  part.material_override=_glow
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return part

func _rod(a,z,r,col):
 stamp(1,(a+z)*.5,Vector3(r,a.distance_to(z),r),col,Quaternion(Vector3.UP,a.direction_to(z)).get_euler()*180./PI)

func _light(at,size,level):
 var glow=MeshInstance3D.new()
 glow.mesh=_halo
 glow.position=at
 glow.scale=Vector3.ONE*size
 glow.rotation=camera.rotation
 glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 glow.transparency=1.-level
 add_child(glow)
 return glow

func build_camp(site,season,period):
 _season=season
 _glow=mat.duplicate()
 _glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 var cone=CylinderMesh.new()
 cone.top_radius=0.
 cone.bottom_radius=1.
 cone.height=1.
 cone.rings=0
 cone.radial_segments=12
 shapes.append(cone.surface_get_arrays(0))
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.21,.45,.75,1.])
 grad.colors=PackedColorArray([Color("ffffdb"),Color("ffbc45bd"),Color("ff853556"),Color("ff7e241a"),Color("ff661100")])
 var map=GradientTexture2D.new()
 map.width=96
 map.height=96
 map.gradient=grad
 map.fill=GradientTexture2D.FILL_RADIAL
 map.fill_from=Vector2(.5,.5)
 map.fill_to=Vector2(1.,.5)
 _halo=QuadMesh.new()
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 m.albedo_texture=map
 _halo.material=m
 _sky(period)
 _shoreline(site)
 _provisions()
 _logs()
 _finish()
 _lamps(site)
 _poles()
 _tent()
 _dinner()
 _fireplace()

func _sky(period):
 var grad=Gradient.new()
 grad.offsets=PackedFloat32Array([0.,.44,.68,.88,1.])
 var palette=[
  ["54b4df","93d6e8","b4e3f0","d8f5ec","ffefce"],
  ["5865aa","df8298","ffb780","ffda9e","fff5d0"],
  ["121644","353c84","9c6589","ff9584","ffd196"]][period]
 var colors=PackedColorArray()
 for shade_hex in palette:colors.append(Color(shade_hex))
 grad.colors=colors
 var image=GradientTexture1D.new()
 image.gradient=grad
 var shade=StandardMaterial3D.new()
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shade.albedo_texture=image
 var sky=MeshInstance3D.new()
 sky.mesh=QuadMesh.new()
 sky.mesh.size=Vector2(1.51,4.5)
 sky.mesh.material=shade
 sky.position=Vector3(0,-.122,-6.25)
 sky.rotation=Vector3(camera.rotation.x,0,-PI/2)
 sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(sky)
 if period==0:
  for j in 4:
   var cx=-1.94+j*1.05
   for k in 5:
    var dy=.089*cos(4.*k)
    oval(cx+(k-2)*.096,.313+.21*sin(5.*j)+dy,-5.25,.188,.093,.065,"fffcf1")
 for i in [0,21,121][period]:
  var x=2.18*sin(i*13.919)
  var y=.224+.638*cos(i*23.54)
  var r=.005+.0045*cos(i*7.8)
  oval(x,y,-5.,r,r,r,["fff6d3","a8dbff","c8c4f3"][i%3])
  if i%13==0:
   oval(x,y,-5.,.005,.034,.005,WHITE)
   oval(x,y,-5.,.023,.005,.005,WHITE)
 oval(-1.24,.593,-4.88,.163,.163,.163,"fff4c7")
 _light(Vector3(-1.24,.66,-4.7),.44,.54)
 var hills=[["68b3b2","82c7bd","5aa5ae"],["795c82","916589","a87586"],["433e69","5a4e77","524c7b"]][period]
 for i in 12:
  var x=(i-5.5)*.43
  oval(x,-.08,-4.63,.46,.19+.13*cos(41.*i),.23,hills[i%3])
 b(0,-.126,-3.26,6,.07,2.96,["3aafbc","686ea4","394a81"][period])
 for i in 88:
  var x=1.98*sin(i*37.3)
  var z=-3.43+.856*sin(i*4.93)
  b(x,-.087,z,.085+.066*cos(i*76.),.005,.024,"f9b594" if absf(x+1.24)<.19 else ["8cddd8","af9bb1","5272a4"][period])
 _finish(true)

func _shoreline(site):
 b(0,-.072,.12,5,.138,4.84,["6d9863","589565","ae774b","afc6dd"][_season])
 for i in 13:
  var x=-2.3+i*.391
  oval(x,.026,-2.24,.32,.124+.054*cos(i*2.9),.29,["586983","627493","85889e"][i%3])
 for side_x in SIDES:
  for i in 10:
   var z=-1.73+.352*i
   var x=side_x*(2.13-.17*cos(i*7.))
   oval(x,.10,z,.32,.17+.052*sin(i*4.),.28,FOLIAGE[_season])
   if _season==3:oval(x,.192,z,.31,.111,.27,"d8edff")
  for k in 28:
   var x=side_x*(1.90-.151*cos(k*2.84))
   var z=-1.74+.125*k
   var y=.22+.223*absf(cos(k*1.45))
   tube(x,y*.5,z,.011,y,"4bab6f")
   oval(x+.06,y*.66,z,.091,.032,.031,"90be55",42)
   oval(x-.057,y*.71,z,.078,.035,.041,"58a755",-27)
   _flower(x,y,z,.036,WHITE if k%3==0 else BLOOM[_season])
 for i in 3:
  var x=-1.97+.24*i
  var h=1.9-.48*i
  var z=-1.94+.36*i
  tube(x,h*.5,z,.069,h,BARK)
  for j in 4:
   var r=.41-j*.066
   var mid=Vector3(x,h*(.42+.163*j),z)
   stamp(4,mid,Vector3(r,h*.445,r),["16474f","165f62","1c7966","2f8665"][j],Vector3.ZERO)
   if _season==3:stamp(4,mid+Vector3.UP*.062,Vector3(r*.85,h*.41,r*.85),"cfedff",Vector3.ZERO)
 if site==17:_gazebo()
 else:_tower()

func _flower(x,y,z,r,col):
 for i in 5:
  var a=i*TAU/5.
  oval(x+r*cos(a),y+r*sin(a),z,r*.91,r*.8,r*.58,col,rad_to_deg(a))
 oval(x,y,z+r*.56,r*.81,r*.81,r*.66,BRASS)

func _tower():
 const X=1.59
 const Z=TOWER_Z
 oval(X,-.062,Z,.624,.14,.41,"474967")
 for i in 5:
  var r=.207-i*.015
  tapered(X,.158+.161*i,Z,r,.169,CREAM if i%2==0 else RED)
  tube(X,.163+.161*i,Z+.81*r,.032,.04,IRON,0,90)
 tube(X,.912,Z,.228,.066,NAVY)
 tube(X,.951,Z,.223,.022,CREAM)
 tube(X,1.09,Z,.121,.221,RED)
 for i in 10:
  var a=i*TAU/10.
  tube(X+.205*cos(a),1.007,Z+.205*sin(a),.008,.098,IRON)
  tube(X+.121*cos(a),1.124,Z+.121*sin(a),.009,.15,IRON)
 tube(X,1.193,Z,.155,.029,NAVY)
 stamp(4,Vector3(X,1.265,Z),Vector3(.17,.134,.17),RED,Vector3.ZERO)
 oval(X,1.346,Z,.021,.04,.021,BRASS)

func _gazebo():
 const X=1.54
 const Z=-3.62
 oval(X,-.07,Z,.88,.226,.51,"43856e")
 tube(X,.168,Z,.50,.119,CREAM)
 for i in 8:
  var a=(i+.5)*TAU/8.
  var x=X+.412*cos(a)
  var z=Z+.412*sin(a)
  tube(x,.552,z,.019,.707,CREAM)
  tube(x,.281,z,.033,.127,JADE)
  tube(x,.805,z,.033,.092,BRASS)
  tube(x,.703,z,.024,.10,"ffbb51")
 tube(X,.886,Z,.524,.065,CREAM)
 stamp(4,Vector3(X,1.074,Z),Vector3(.569,.353,.569),"238c96",Vector3.ZERO)
 oval(X,1.266,Z,.042,.067,.042,BRASS)
 for i in 9:
  var x=X-.678+i*.17
  var y=.237+.147*absf(sin(i*4.05))
  oval(x,y,-3.27,.172,.17,.149,FOLIAGE[_season])
  _flower(x,y+.048,-3.13,.046,BLOOM[_season])

func _provisions():
 for side_x in SIDES:
  var x=side_x*1.316
  var z=1.204
  b(x,.13,z,1.02,.26,.65,"ae5d31")
  for i in 7:b(x+(i-3)*.146,.273,z,.141,.061,.706,OAK if i%2==0 else "b97243")
  for i in [-1,1]:
   b(x+.382*i,.13,z+.332,.043,.26,.03,BARK)
   oval(x+.382*i,.177,z+.35,.015,.015,.012,GOLD)
  var u=side_x*.969
  tube(u,.428,1.35,.104,.23,"eb6441" if side_x<0 else JADE)
  tube(u,.541,1.35,.111,.029,WHITE)
  tube(u,.555,1.35,.088,.013,BARK)
  oval(u+side_x*.123,.434,1.35,.061,.078,.023,CREAM)
  oval(u+side_x*.133,.434,1.371,.034,.041,.021,BARK)
  _flower(u,.428,1.445,.022,CREAM)
 tube(-1.479,.332,1.138,.176,.063,IRON)
 tube(-1.479,.388,1.138,.134,.07,RED)
 tube(-1.479,.72,1.138,.177,.044,IRON)
 tapered(-1.479,.793,1.138,.134,.117,RED)
 oval(-1.479,.862,1.138,.043,.042,.043,BRASS)
 for side_x in SIDES:
  tube(-1.479+.134*side_x,.562,1.138,.021,.332,IRON)
  tube(-1.479+.137*side_x,.735,1.138,.016,.471,IRON,side_x*15.)
 tube(-1.479,.964,1.138,.023,.17,IRON,90)
 tube(1.375,.335,1.156,.308,.049,JADE)
 tube(1.375,.36,1.156,.279,.024,WHITE)
 for i in 24:
  var x=1.69*cos(26.07*i)
  var z=1.77*sin(i*1.71)
  oval(x,.006,z,.054,.009,.029,BLOOM[_season],0,31.*i)

func _lamps(site):
 tube(-1.479,.557,1.138,.113,.283,"fff2af")
 _light(Vector3(-1.479,.59,1.31),.481,.66)
 if site==18:
  tube(1.59,1.125,TOWER_Z,.119,.145,"fff7b2")
  _beacon=_light(Vector3(1.59,1.182,TOWER_Z+.17),.445,.75)
 else:
  for i in 3:
   oval(1.54+(i-1)*.288,.721,-3.496,.056,.082,.056,"ffdb8c")
   _light(Vector3(1.54+(i-1)*.288,.762,-3.341),.204,.5)
 _finish(true)

func _logs():
 tube(0,.062,PIT,.529,.093,IRON)
 for i in 15:
  var a=TAU*i/15.
  oval(.535*cos(a),.097,PIT+.535*sin(a),.128,.11+.017*cos(5.*i),.118,["636279","958793","716c7a"][i%3])
 for i in 5:
  var a=TAU*i/5.+.31
  var p=Vector3(.43*cos(a),.174,PIT+.43*sin(a))
  var q=Vector3(.065*cos(a),.365,PIT+.065*sin(a))
  _rod(p,q,.076,BARK)
  _rod(p,p+(p-q)*.032,.063,OAK)
  _rod(p,p+(p-q)*.035,.033,WOOD)

func _poles():
 for i in SIDES:
  tube(0,.107+i*.028,-.896,.033,1.94,ROPE,i*3+90)
  tube(i*.726,.11,-.896,.037,.064,BARK,90)
 tube(0,.126,-1.211,.139,1.17,JADE,90)
 for i in SIDES:tube(.342*i,.126,-1.211,.144,.069,CREAM,90)
 _pieces.append(_finish())
 for z in [-.821,-2.095]:
  for side_x in SIDES:
   _rod(Vector3(1.08*side_x,.01,z),Vector3(-.085*side_x,1.728,z),.035,ROPE)
   tube(1.08*side_x,.087,z,.048,.12,BARK,side_x*35)
  tube(0,1.574,z,.081,.138,BARK)
 tube(0,1.582,-1.478,.037,1.544,OAK,0,90)
 _pieces.append(_finish())

func _tent():
 # Open flaps, two heavy canvas slopes and a rolled blanket on the floor.
 for side_x in SIDES:
  b(.557*side_x,.799,-1.47,.049,1.94,1.522,JADE,side_x*35)
  b(.557*side_x,.799,-.698,.08,1.95,.034,CREAM,side_x*35)
  b(.557*side_x,.799,-.756,.054,1.94,.062,RED,side_x*35)
  for i in 25:
   var width=(i+.5)*.0435
   b(.5*width*side_x,1.525-i*.061,-2.069,width,.066,.059,"ffc55b")
   var hem=.518*width
   b(.745*width*side_x,1.525-i*.061,-.726,hem,.066,.064,"65d8ba" if side_x==1 else "50cdb2")
  _rod(Vector3(.527*side_x,0,-.692),Vector3(0,1.557,-.692),.015,ROPE)
  oval(.369*side_x,.691,-.654,.18,.044,.035,RED,side_x*24)
 b(0,.025,-1.423,1.84,.048,1.471,"e14338")
 for i in 8:b(0,.054,-.829-i*.151,1.623,.007,.042,"ffbf67")
 for i in SIDES:oval(.276*i,.142,-1.622,.251,.124,.221,CREAM if i==1 else CORAL,-7*i)
 for i in range(-7,8):
  var x=i*.264
  var h=1.522-.764*absf(x)+.307*x*x
  if i!=0:
   var j=(i-1 if i>0 else i+1)*.264
   _rod(Vector3(x,h,-.623),Vector3(j,1.522-.764*absf(j)+.307*j*j,-.623),.009,BARK)
  tube(x,h-.034,-.623,.017,.07,BARK)
 for side_x in SIDES:tube(side_x*1.85,.634,-.618,.026,1.268,OAK)
 _pieces.append(_finish())
 for i in range(-7,8):
  var x=i*.264
  var h=1.449-.764*absf(x)+.307*x*x
  oval(x,h,-.623,.041,.048,.041,"fff2b8")
 _pieces.append(_finish(true))

func _dinner():
 for i in SIDES:
  for k in SIDES:tube(i*.453,.22,PIT+.315*k,.025,.435,IRON)
  b(i*.455,.431,PIT,.044,.035,.708,NAVY)
 for i in 13:tube(0,.443,PIT+(i-6)*.055,.013,.931,"ababbb",90)
 _pieces.append(_finish())
 for y in [0.,1.]:
  var cooked=y>0.
  for i in [-1,0,1]:
   var z=.222*i
   tube(0,.012,z,.018,1.32,OAK,90)
   tube(.549,.012,z,.033,.231,BARK,90)
   for k in 5:
    var x=-.356+k*.18
    if k==2:
     tube(x,.02,z,.096,.15,BRASS,90)
     for j in 4:
      for a in 5:
       var angle=a*PI/4
       oval(x-.061+.041*j,.014+.087*sin(angle),z+.087*cos(angle),.024,.021,.028,"f5a932" if cooked else "ffe756")
    elif k==1 or k==4:
     oval(x,.032,z,.087,.075,.091,"d5894b" if cooked else "fff2bc")
     tube(x,-.034,z,.049,.072,CREAM)
    else:
     oval(x,.015,z,.086,.095,.091,"ff4126" if k==0 else "8fce35")
    if cooked:
     for d in SIDES:oval(x+.028*d,.09,z,.009,.012,.049,BARK)
  var dinner=_finish()
  if cooked:
   dinner.position=Vector3(1.424,.428,1.184)
   dinner.scale=Vector3(.59,.67,.65)
   dinner.rotation.y=-.64
  else:dinner.position=Vector3(0,.538,PIT)
  _pieces.append(dinner)

func _fireplace():
 for i in 7:
  oval(0,.15,0,.113,.172,.117,"ff7113")
  oval(.032,.27,0,.07,.152,.063,"ff8521",-20)
  oval(0,.128,.063,.094,.149,.085,"ffcb1c")
  oval(.018,.093,.115,.066,.104,.061,"fff6a5")
  var flame=_finish(true)
  flame.position=Vector3(.227*cos(i*TAU/6.),.205,PIT+.227*sin(i*TAU/6.)) if i else Vector3(0,.33,PIT)
  _flames.append(flame)
 _sparks=MultiMeshInstance3D.new()
 var sparks=MultiMesh.new()
 sparks.transform_format=MultiMesh.TRANSFORM_3D
 sparks.instance_count=24
 var point=SphereMesh.new()
 point.radial_segments=6
 point.rings=2
 var spark=StandardMaterial3D.new()
 spark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 spark.albedo_color=Color("ffdb6f")
 point.material=spark
 sparks.mesh=point
 _sparks.multimesh=sparks
 _sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(_sparks)

func show_step(step):
 var visible_parts=[step==0,step>0,step>=2,step>=2,step in [2,3],step==3,step>=4]
 for i in _pieces.size():_pieces[i].visible=visible_parts[i]
 for flame in _flames:flame.visible=step>=2
 _sparks.visible=step>=4

func animate(t,step):
 if _beacon:_beacon.scale=Vector3.ONE*(.22+.268*pow(.5+.5*sin(2.*t),4))
 if step<2:return
 for i in _flames.size():
  var flame=_flames[i]
  var h=1.62 if i==0 else .9+.17*cos(i*4.)
  flame.scale.y=(h+.21*sin(t*11.+i*4.13)+.12*cos(t*18.-i)) if step>=4 else .33+.069*sin(t*12.+i)
  flame.rotation.z=.24*sin(t*4.+i)+.118*cos(t*7.+i*3.)
 if step<4:return
 for i in 24:
  var phase=fposmod(t*(.49+.21*cos(37.*i))+i*.613,1.)
  var r=.017*(1.-phase*phase)
  var p=Vector3(.28*sin(i*46.)+.094*sin(phase*5.+i),.43+phase*(1.+.39*cos(43.*i)),PIT+.22*cos(i*33.))
  _sparks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),p))

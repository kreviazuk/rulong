extends "res://scripts/features/decor_room.gd"

# All static details, from the park fence to the seeds on the strawberries,
# share one vertex-colour mesh. The only moving props are flames and balloons.
const WICKS=[Vector3(-.405,1.102,1.),Vector3(0,1.174,.96),Vector3(.405,1.102,1.)]
const WAX=["ef2345","1673ee","ffbf0a"]
const FLAGS=["ff766a","ffc64c","4acbb2","ff9cb4","75c3ef"]
const JAM="dc2849"
const MINT="30aba1"
const BISCOTTI="d77d44"
const COTTON="fffaf0"

func _finish():
 var item=MeshInstance3D.new()
 item.mesh=_mesh()
 add_child(item)
 return item

func park(present):
 _lawn()
 _table()
 _cake()
 _parcel(-1.06,.34,.86,.47,.36,"53c9c0",BUTTER)
 _parcel(-1.355,.34,1.24,.30,.26,"ff9977",JAM)
 _juice(-.87,1.36)
 _present(present)
 _finish()

func _lawn():
 b(0,-.072,.2,7,.138,5.6,"9bd46c")
 b(0,-.146,-4.6,8,.16,4.2,"69cacc")
 for i in 14:
  b(sin(i*21.)*1.83,-.058,-3.-.23*i,.12+.06*cos(i*53.),.006,.028,"b0eae5")
 for i in 10:
  var x=i*.55-2.54
  oval(x,.13,-5.,.64,.27+.12*sin(i*12.),.65,"8cc596")
 for y in [.21,.455]:b(0,y,-1.84,5,.084,.072,"ffeec8")
 for i in 17:
  var x=.256*(i-8)
  b(x,.30,-1.77,.136,.60,.086,COTTON)
  b(x,.59,-1.77,.096,.096,.086,COTTON,45)
 for sign_x in [-1,1]:
  var x=1.75*sign_x
  tapered(x,.76,-1.27,.164,1.56,WOOD)
  tube(x-.14*sign_x,1.21,-1.27,.084,.73,WOOD,34*sign_x)
  for j in 8:
   var a=j*2.4
   var tone=["63b36a","95cb58","adce53","75bd57"][j%4]
   oval(x+.346*cos(a),1.77+.235*sin(a),-1.30+.29*cos(a*4.),.50,.45,.51,tone)
  for j in 6:
   var z=-1.+.25*j
   oval(x-.12*sin(j*5.),.16,z,.36,.28+.066*sin(j*3.),.34,["51ac73","79bd57"][j%2])
  for i in 15:
   var z=-1.13+.22*i
   var h=.14+.07*sin(12.*i)+(.298 if z<.5 else 0.)
   var px=sign_x*(1.61-.13*sin(i*7.))
   tube(px,h*.5,z,.012,h,LEAF)
   oval(px-.05,h*.61,z,.085,.026,.04,GREEN,-26)
   oval(px+.05,h*.51,z,.093,.027,.04,"53a752",35)
   oval(px,h,z,.054,.048,.055,[COTTON,"ff9873",GOLD][i%3])
   oval(px,h+.012,z+.037,.024,.023,.03,GOLD)
 _bunting()

func _bunting():
 for i in range(-6,7):
  var x=i*.29
  var h=1.858+.102*x*x
  var angle=rad_to_deg(atan(.204*x))
  b(x,h,-.76,.305,.012,.012,WOOD,angle)
  # Five decreasing strips give each pennant a broad folded hem.
  for j in 5:
   var d=.026+j*.039
   b(x+d*sin(deg_to_rad(angle)),h-d,-.76,.22-.041*j,.042,.018,FLAGS[(i+6)%5],angle)
  oval(x,h,-.73,.021,.021,.021,BUTTER)

func balloons(sign_x):
 for j in 2:
  var x=sign_x*(-.085+j*.208)
  var h=1.38-j*.30
  var tone=FLAGS[(j+(2 if sign_x<0 else 0))%5]
  tube(x*.5,h*.5,0,.006,h,COTTON,-rad_to_deg(atan(x/h)))
  tapered(x,h-.244,0,.036,.072,tone)
  oval(x,h,0,.185,.239,.18,tone)
  oval(x-.068,h+.094,.146,.031,.058,.01,COTTON,-23)
 var pair=_finish()
 pair.position=Vector3(sign_x*1.41,.022,-.30)
 return pair

func _table():
 for x in [-1.24,1.24]:
  for z in [.49,1.46]:b(x,.144,z,.138,.286,.13,WOOD)
 b(0,.288,.96,3.,.086,1.386,BISCOTTI)
 b(0,.329,.96,3.045,.016,1.402,COTTON)
 b(0,.211,1.66,3.045,.249,.018,COTTON)
 var stripe="ffb4aa"
 for i in 11:
  var x=(i-5)*.278
  b(x,.338,.96,.14,.004,1.402,stripe)
  b(x,.21,1.672,.14,.249,.004,stripe)
  for j in 5:
   b(x,.341,.404+j*.278,.14,.004,.139,CORAL)
  b(x,.155,1.676,.14,.138,.004,CORAL)
 for j in 5:b(0,.338,.404+j*.278,3.045,.003,.139,stripe)
 b(0,.155,1.67,3.045,.138,.003,stripe)
 for i in 22:
  oval((i-10.5)*.138,.092,1.67,.079,.049,.018,COTTON)

func _cake():
 var z=1.
 tube(0,.365,z,.622,.044,MINT)
 tube(0,.394,z,.663,.035,"c6f5e5")
 tube(0,.412,z,.63,.02,COTTON)
 tube(0,.574,z,.55,.31,"edac5a")
 tube(0,.552,z,.555,.072,"fff4dc")
 tube(0,.578,z,.557,.023,"ed6478")
 tube(0,.72,z,.57,.118,"ffb3be")
 tube(0,.78,z,.563,.036,COTTON)
 for i in 28:
  var a=i*TAU/28.
  var x=cos(a)
  var d=sin(a)
  oval(.536*x,.694,z+.536*d,.069,.089+.03*cos(i*3.),.069,"ffb3be")
  oval(.544*x,.45,z+.544*d,.073,.049,.073,COTTON)
  if i==0 or i==14:continue
  if i%2==1:
   oval(.487*x,.797,z+.487*d,.092,.057,.091,COTTON)
   oval(.487*x+.01,.837,z+.487*d,.055,.043,.055,COTTON)
  elif i%4==0:
   _berry(.477*x,.804,z+.477*d)
  else:
   oval(.478*x,.827,z+.478*d,.043,.038,.043,"494986")
 for i in WICKS.size():
  var p=WICKS[i]
  tube(p.x,(p.y+.754)*.5,p.z,.048,p.y-.834,WAX[i])
  for j in 3:tube(p.x,.842+.079*j,p.z,.049,.017,COTTON,-15)
  tube(p.x,p.y-.019,p.z,.009,.059,BARK)

func _berry(x,y,z):
 oval(x,y+.058,z,.066,.081,.067,JAM)
 for j in [-1,0,1]:
  oval(x+.032*j,y+.04+abs(j)*.032,z+.057,.007,.011,.006,BUTTER)
  oval(x+.024*j,y+.131,z,.036,.012,.025,LEAF,j*17)

func _parcel(x,y,z,w,h,box,ribbon):
 b(x,y+.5*h,z,w,h,w,box)
 b(x,y+.91*h,z,w+.023,h*.18,w+.023,box)
 b(x,y+.5*h,z,w*.17,h+.012,w+.03,ribbon)
 b(x,y+.5*h,z,w+.03,h+.013,w*.17,ribbon)
 for s in [-1,1]:
  oval(x+s*.15*w,y+h+w*.085,z,.165*w,.069*w,.074*w,ribbon,s*28)
 oval(x,y+h+.04*w,z,.079*w,.079*w,.08*w,ribbon)

func _juice(x,z):
 tapered(x,.461,z,.106,.237,"ffb330")
 tube(x,.582,z,.098,.026,COTTON)
 tube(x-.038,.644,z,.014,.135,MINT,18)
 oval(x,.474,z+.084,.046,.043,.012,COTTON)

func _present(present):
 var x=1.066
 var z=1.04
 match present:
  0:
   b(x,.543,z,.549,.417,.035,"ffc46a",0,-12,-10)
   b(x,.543,z+.026,.497,.367,.025,COTTON,0,-12,-10)
   for i in 3:b(x-.05,.423+.038*i,z+.068,.24-.046*i,.011,.012,WOOD,0,-12,-10)
   for s in [-1,1]:
    oval(x+s*.036,.626,z+.05,.047,.083,.022,JAM,-38*s)
   b(x,.389,z+.085,.41,.079,.104,"e39b5d")
  1:
   tapered(x,.446,z,.115,.22,MINT)
   tube(x,.563,z,.085,.04,"ace7cb")
   for j in [-1,1,0]:
    var px=x+j*.146
    var h=.872-.098*abs(j)
    tube(x+j*.073,(h+.537)*.5,z,.014,h-.50,LEAF,-j*27)
    oval(px+.054*j,.652,z,.082,.03,.042,LEAF,37*j)
    for k in 10:
     var a=k*TAU/10.
     oval(px+.095*cos(a),h+.095*sin(a),z,.06,.031,.025,GOLD,rad_to_deg(a))
    oval(px,h,z+.036,.072,.072,.033,BARK)
  2:
   tube(x,.364,z,.293,.043,"70cabc")
   tube(x,.47,z,.243,.18,"ffe2af")
   tube(x,.463,z,.25,.043,"ff8093")
   tube(x,.566,z,.253,.059,COTTON)
   for i in 3:_berry(x+.117*cos(i*TAU/3.),.596,z+.117*sin(i*TAU/3.))

func flame(index):
 oval(0,.072,0,.056,.081,.056,"ff8a10")
 oval(.012,.125,0,.032,.074,.032,"ff9520",-15)
 oval(0,.063,.033,.039,.063,.039,"fff288")
 oval(0,.043,.064,.021,.035,.021,COTTON)
 var fire=_finish()
 var shine=mat.duplicate()
 shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 fire.material_override=shine
 fire.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fire.position=WICKS[index]
 return fire

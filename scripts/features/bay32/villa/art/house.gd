extends "res://scripts/features/bay32/villa/art/joinery.gd"

const Home=preload("res://scripts/features/lights/hearth_art.gd")
const Car=preload("res://scripts/features/coast_motor_car.gd")
# Stucco, cladding, window frame, roof tile and the summer awning.
const THEMES=[
 ["fff1db","ce8456","245152","ae5440","e58d41"],
 ["fff6e6","ceab82","245374","327489","48acba"],
 ["ffe4dc","b97360","62435a","894d66","dd7093"],
 ["fff6cd","ba8053","365949","496953","82ad67"]]
var site=0
var stucco=""
var cedar=""
var frame=""
var roof=""
var linen=""
var shutter:Node3D
var opening=0.

func _house(spec):
 var swatch=THEMES[spec.theme]
 stucco=swatch[0]
 cedar=swatch[1]
 frame=swatch[2]
 roof=swatch[3]
 linen=swatch[4]
 site=spec.site
 if site==4:roof="ae4437"
 # Staggered upper storey, with the ocean-facing lounge under a deep loggia.
 _box(1.,3.07,-5.33,14.,6.14,2.82,stucco)
 _box(1.,.0,-3.1,14.05,.12,6.29,cedar,WOOD)
 _box(1.,2.98,-2.78,14.36,.25,7.36,stucco)
 _box(1.,2.817,-2.78,14.22,.084,7.32,cedar,WOOD)
 _box(1.,3.127,-2.73,14.21,.069,7.16,frame)
 for x in [-5.79,-1.67,1.67,7.79]:
  _box(x,3.,-2.,.43,6.,4.,stucco)
  if absf(x)<2.:
   for j in 4:_box(x-.142+j*.098,1.41,.06,.067,2.82,.091,cedar,WOOD)
  else:
   for j in 11:_box(x,.129+j*.246,.054,.45,.235,.1,["d6bb9a","e2c9ad","f1dcc2"][j%3])
 for level in 2:
  var y=level*3.11
  _window(-3.73,y,-.092,3.68,3)
  _window(4.72,y,-1.211 if level else -.139,5.71,5)
  _pendant(-3.73,y,-1.69)
  for x in [3.41,6.046]:_pendant(x,y,-2.1)
 _entry()
 _interiors(spec)
 _balcony()
 _roof()
 _garage(spec.garage)
 _flush(self)
 if spec.garage:
  _roller()
  if spec.car:
   var car=Car.new()
   car.build(self,int(spec.get("paint",1)),.96)
   car.rotation.y=PI
   car.position=Vector3(-9.,.025,-2.94)
 _light(-3.8,1.87,-1.1,"ffc063",4.2,2.1)
 _light(4.7,1.9,-1.49,"ffb966",5.2,2.6)
 _light(0.,2.15,.85,"ffb353",4.19,2.39)
 if quality>=2:
  _light(4.,4.79,-.46,"ffc569",4.31,2.08)
  _light(-9.,2.12,-.61,"ffcb86",4.3,1.67)

func _window(x,y,z,w,n):
 _box(x,y+.142,z,w,.24,.185,frame)
 _box(x,y+2.676,z,w,.21,.185,frame)
 for i in n+1:
  var u=x-w*.5+i*w/n
  _box(u,y+1.37,z,.092,2.72,.157,frame)
  _box(u+.023,y+1.37,z+.081,.021,2.59,.024,"bf9662",METAL)
 _box(x,y+2.187,z,w,.065,.153,frame)
 _pane(x,y+1.424,z-.029,w,2.33,.013)
 # The two folds nearest the reveal are pulled back with brass ties.
 for side in [-1,1]:
  for i in 4:
   var p=x+side*(w*.5-.08-i*.107)
   _box(p,y+1.873,z-.35+.036*(i%2),.137,1.614,.12,IVORY if i%2 else "dbc5ac",ROOM,-side*.028*i)
   _box(p,y+.581,z-.35+.036*(i%2),.142,1.143,.12,IVORY if i%2 else "dbc5ac",ROOM,side*.043*i)
  _box(x+side*(w*.5-.179),y+1.105,z-.289,.467,.093,.14,GOLD,METAL)

func _pendant(x,level,z):
 _tube(x,level+2.564,z,.025,.427,IRON)
 _tube(x,level+2.289,z,.51,.291,cedar,WOOD,0.,0.,true)
 _tube(x,level+2.131,z,.541,.047,GOLD,METAL)
 _ball(x,level+2.105,z,.262,.264,.262,YELLOW,LAMP)
 _halo(x,level+2.078,z,.96,.79,.135)

func _sconce(x,y,z):
 _box(x,y,z,.19,.49,.126,IRON,METAL)
 _box(x,y+.252,z+.102,.046,.08,.32,GOLD,METAL)
 _tube(x,y,z+.214,.243,.441,YELLOW,LAMP)
 for sy in [-1,1]:
  _tube(x,y+sy*.218,z+.214,.304,.069,IRON,METAL)
  _tube(x,y+sy*.163,z+.214,.264,.026,GOLD,METAL)
 _halo(x,y,z+.214,1.234,.98,.156)

func _entry():
 _box(0.,3.03,-2.113,3.18,6.06,3.92,stucco)
 for i in 19:
  _box((i-9)*.155,4.579,-.08,.136,3.1,.138,cedar,WOOD)
 _box(0.,1.314,-.075,2.374,2.711,.21,BEAM,WOOD)
 for side in [-1,1]:
  var x=.501*side
  _box(x,1.21,.059,.974,2.41,.128,frame)
  _box(x,1.52,.131,.722,1.463,.045,GOLD,METAL)
  _box(x,1.52,.162,.674,1.401,.027,"286074" if hour==0 else "fbba65",ROOM)
  for k in [-1,1]:
   _box(x,1.52+k*.246,.195,.711,.038,.048,frame)
  _box(x,1.52,.195,.039,1.408,.048,frame)
  _box(x,.425,.128,.764,.453,.051,stucco)
  _box(x,.425,.16,.697,.386,.047,frame)
  _box(.104*side,1.166,.223,.053,.56,.096,GOLD,METAL)
  _sconce(side*1.436,1.82,.121)
 _box(0.,2.62,.074,2.58,.171,.176,stucco)
 _box(0.,.029,.196,2.452,.07,.412,"edc882")
 # Brass compass medallion in the central cedar lantern.
 for piece in [[1.644,frame],[1.483,GOLD],[1.387,IVORY],[1.281,frame]]:
  _tube(0.,4.632,.091,piece[0],.153-piece[0]*.041,piece[1],METAL,0.,PI*.5)
 for i in 8:
  var a=i*PI*.25
  var size=.71 if i%2 else 1.12
  _box(0.,4.632,.193,.049,size,.029,IVORY,METAL,a)
 _tube(0.,4.632,.209,.236,.048,GOLD,METAL,0.,PI*.5)
 _box(0.,3.025,.665,3.47,.212,.91,frame)
 for i in 13:
  _box((i-6)*.248,2.979,.802,.137,.159,1.67,cedar,WOOD,0.,0.,.091)
 _box(0.,2.863,1.468,3.494,.157,.122,stucco)
 _box(0.,2.749,1.473,3.35,.054,.087,YELLOW,LAMP)

func _interiors(spec):
 # Display actual furniture from the two storeys in the four glazed bays.
 # Furniture remains in its original room even if the player changes lots.
 var art=Home.new()
 art.prepare()
 art.swatch(spec.theme)
 var slots=[0,0,0,0]
 for i in 108:
  var kind=int(spec.cells[i][1])
  if kind not in [1,2,6,7,8,9,12,13,14,15,16,25,27,28,29,30,32]:continue
  var bay=(i/54)*2+int(i%9>=4)
  if slots[bay]>=1+(bay%2):continue
  var x=-3.71 if bay%2==0 else 3.61+2.34*slots[bay]
  var unit=art.fixture(kind,0)
  unit.position=Vector3(x,.072+3.105*(i/54),-2.532 if i>=54 else -1.649)
  unit.scale*=1.127
  unit.rotation.y=-int(spec.get("facing",{}).get(str(i),0))*PI*.5
  add_child(unit)
  slots[bay]+=1
 art.free()
 for level in 2:
  for x in [-3.74,4.68]:
   var y=level*3.105
   _box(x,y+1.441,-3.91,3.82,2.862,.108,"e9ba84",ROOM)
   _box(x,y+1.545,-3.737,1.797,1.203,.111,BEAM,WOOD)
   _box(x,y+1.545,-3.663,1.61,1.035,.073,linen,ROOM)
   _ball(x+.287,y+1.732,-3.62,.457,.457,.041,YELLOW,ROOM)
   _box(x,y+1.211,-3.593,1.622,.42,.053,frame,ROOM)
   if quality>0:
    for i in 3:
     _box(x-.299+sin(i)*.089,y+1.253+i*.087,-3.548,.711,.038,.026,IVORY,ROOM)

func _balcony():
 for side in [-1,1]:
  var x=-3.886 if side<0 else 4.858
  var w=4.142 if side<0 else 6.061
  _pane(x,3.612,.793,w,.863,.028)
  _box(x,4.047,.799,w,.102,.127,frame,METAL)
  _box(x,3.238,.788,w,.049,.096,GOLD,METAL)
  for i in 5:
   _box(x+(i-2)*w*.25,3.605,.81,.062,.924,.091,frame,METAL)
 _basket(-3.83,3.163,.579,2.936)
 _basket(6.988,3.163,.557,1.489)
 for x in [2.094,7.71]:
  _box(x,4.651,.511,.182,3.01,.186,cedar,WOOD)
 _string(Vector3(2.09,5.82,.68),Vector3(7.71,5.82,.68),10,.462)
 # A retractable valance shading the upper terrace.
 for i in 16:
  var x=1.98+i*.39
  var c=linen if i%2 else IVORY
  _box(x,5.889,.204,.39,.075,1.923,c,PAINT,0.,0.,.208)
  _box(x,5.632,1.148,.39,.185,.075,c)
  _ball(x,5.55,1.148,.393,.178,.073,c)

func _roof():
 _box(1.,6.086,-2.981,14.93,.249,8.091,stucco)
 _box(1.,6.243,-2.982,14.811,.109,8.007,frame)
 # The west gable has overlapping tile courses and a double bargeboard.
 for side in [-1,1]:
  var theta=-side*.412
  var x=-2.24+side*2.121
  _box(x,7.092,-2.917,4.707,.245,8.416,roof,PAINT,theta)
  for j in 2:
   _box(x,7.063-j*.128,1.311,4.813,.154,.182,stucco if j==1 else frame,PAINT,theta)
  for i in 12:
   var d=(i+.5)*.349
   var y=8.021-.437*d
   _box(-2.24+side*d,(6.125+y)*.5,-2.96,.351,y-6.093,7.952,stucco)
   _box(-2.24+side*d,y+.179,-2.917,.454,.076,8.429,roof if i%2 else Color(roof).lightened(.091),PAINT,theta*.64)
 _tube(-2.24,8.209,-2.913,.274,8.611,roof,PAINT,0.,PI*.5)
 _tube(-2.24,6.983,1.058,.934,.106,frame,METAL,0.,PI*.5)
 _tube(-2.24,6.983,1.117,.769,.047,GOLD,METAL,0.,PI*.5)
 for i in 5:_box(-2.24,6.734+i*.114,1.156,.544,.06,.066,frame)
 _box(5.202,6.32,-3.018,6.835,.153,7.973,roof)
 for i in 12:_box(2.079+i*.579,6.429,-3.018,.041,.076,7.921,frame,METAL)
 if site in [0,1,3,4]:
  _box(-4.832,7.38,-4.509,.907,2.037,.937,"bf7752")
  for i in 7:_box(-4.832,6.596+.235*i,-4.509,.916,.036,.945,"e1b194")
  _box(-4.832,8.26,-4.509,1.121,.18,1.105,stucco)
  for dx in [-.22,.22]:_tube(-4.832+dx,8.526,-4.509,.291,.461,COPPER)
 if site in [2,5,7]:
  _tube(7.2,7.605,-3.966,.106,2.58,IVORY)
  for i in 5:
   _box(7.356+.214*i,8.54,-3.966,.219,.695-.119*i,.077,linen if i%2==0 else IVORY)

func _garage(available):
 _box(-9.,1.48,-5.653,5.969,3.,.236,BEAM,WOOD)
 _box(-9.,.0,-2.91,5.972,.049,5.898,"949a9a")
 for side in [-1,1]:
  _box(-9.+2.673*side,1.49,-2.817,.598,2.98,5.806,stucco)
  _sconce(-9.+2.673*side,1.87,.169)
  _box(-9.+2.296*side,1.308,-.06,.161,2.631,.201,frame)
  _box(-9.+1.536*side,.039,-2.803,.091,.017,5.23,YELLOW)
 _box(-9.,2.796,-.083,4.991,.433,.321,frame)
 _box(-9.,2.989,-2.571,6.466,.292,6.491,stucco)
 _box(-9.,3.184,-2.571,6.337,.111,6.366,cedar,WOOD)
 _box(-9.,2.719,.134,1.68,.062,.063,YELLOW,LAMP)
 # Rooftop shade pergola and flowering boxes.
 for x in [-11.67,-6.43]:
  for z in [-.06,-4.385]:_box(x,4.293,z,.172,2.223,.161,cedar,WOOD)
 for z in [-.06,-4.385]:_box(-9.,5.358,z,5.896,.166,.168,BEAM,WOOD)
 for i in 12:_box(-11.726+i*.486,5.511,-2.238,.17,.151,5.682,cedar,WOOD)
 _string(Vector3(-11.67,5.19,-.01),Vector3(-6.43,5.19,-.01),9,.52)
 _basket(-9.,3.241,.184,5.458)
 _vines(-11.699,5.398,.286,2.01)
 _vines(-6.49,5.397,.284,1.53)
 _vines(7.857,6.32,.973,2.37)
 if available:
  for i in 3:
   _box(-10.983,.47+.582*i,-3.16,.417,.062,3.69,cedar,WOOD)
   for j in 4:_box(-10.99,.736+.582*i,-4.396+j*.71,.405,.401,.52,[linen,"e9d3a3",frame][(i+j)%3])
 else:
  _box(-9.,1.29,-.161,4.581,2.582,.252,stucco)
  for i in 23:_box(-11.129+i*.194,1.29,.02,.154,2.56,.119,cedar,WOOD)
  _basket(-9.,0.,.091,4.132)
  for x in [-10.086,-7.914]:
   _tube(x,1.664,.131,1.273,.112,frame,METAL,0.,PI*.5)
   _tube(x,1.664,.196,1.059,.066,"72b4bd",METAL,0.,PI*.5)

func _roller():
 shutter=Node3D.new()
 shutter.name="CedarShutter"
 shutter.position=Vector3(-9.,2.607,-.228)
 add_child(shutter)
 for i in 11:
  var y=-.117-i*.236
  if i==2:
   for j in 6:
    _box(-2.191+j*.876,y,0.,.079,.237,.11,frame)
   _pane(0.,y,-.066,4.36,.236,.013)
  else:
   _box(0.,y,0.,4.436,.228,.113,Color(cedar).darkened(.058*(i%3)),WOOD)
 _box(0.,-2.562,.067,4.46,.072,.043,frame)
 for s in [-1,1]:
  _box(1.889*s,-1.296,.077,.069,2.582,.052,frame)
  _box(.369*s,-2.164,.098,.391,.087,.087,GOLD,METAL)
 _flush(shutter)

func _lift(dt,up):
 if not shutter:return
 opening=move_toward(opening,1. if up else 0.,dt*1.134)
 # The top rolls back along the ceiling. The lower edge clears the hood.
 var f=smoothstep(0.,1.,opening)
 shutter.rotation.x=-f*PI*.5
 shutter.position.z=-.228-2.59*sin(f*PI*.5)

func _vines(x,y,z,h):
 _bar(Vector3(x,y,z),Vector3(x,y-h,z-.16),.069,BEAM)
 for i in 7+quality*2:
  var t=i/float(7+quality*2)
  var dx=x+sin(i*2.52)*.227
  var py=y-h*t
  _shrub(dx,py,z,.321-.166*t,6)
  if i%2==0:_flower(dx,py+.141,z+.213,.104,"ff91ad")

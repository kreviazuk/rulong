extends "res://scripts/features/bay33/terminal/art/model.gd"

const GATES=[-8.,0.,8.]
const COLORS=["1a9682","dd6849","4c7aad"]
var canopies
var checkpoint
var fence
var luggage=[]
var trays=[]
var ray
var lights=[]
var readers=[]

static func footprints():
 var solids=[]
 for side in [-1,1]:
  var x=side*5.
  solids.append(Rect2(x-1.72,2.43,3.44,1.01))
  solids.append(Rect2(x-1.16,3.62,.16,2.34))
  solids.append(Rect2(x+1.,3.62,.16,2.34))
  solids.append(Rect2(x-.69,-5.32,2.84,1.19) if side<0 else Rect2(x-2.15,-5.32,2.84,1.19))
  for z in [-7.65,2.96]:
   solids.append(Rect2(side*2.53-.35,z-.35,.7,.7))
  solids.append(Rect2(9.38 if side>0 else -11.56,2.68,2.18,3.16))
  solids.append(Rect2(-12 if side<0 else 1.1,-1.54,10.9,1.09))
 solids.append(Rect2(1.1,-.45,1.37,1.34))
 for x in GATES:solids.append(Rect2(x-1.68,-10.12,3.36,1.10))
 return solids

func build(shared):
 share(shared)
 canopies=group("Departures")
 checkpoint=group("Scanner")
 fence=group("Partition")
 _shell()
 _desks()
 _security()
 _boarding()
 _carousel()
 _tea()

func _shell():
 block(0,-.127,0,26.,.25,23.8,"e4dbca",TILE)
 for side in [-1,1]:
  var x=side*12.5
  for i in 7:
   var z=-10.5+3.5*i
   pane(x,3.3,z+1.75,3.5,6.6,PI*.5)
   block(x,3.32,z,.18,6.64,.13,TEAL,STEEL)
   block(x-side*.081,1.11,z,.085,2.23,.17,OAK,WOOD)
   if i%2==0:
    block(x-side*.93,5.11,z,.19,4.41,.25,OAK,WOOD,-side*.48)
    block(x-side*.65,5.8,z,.11,3.1,.125,SLATE,STEEL,side*.47)
  for level in [.28,1.1,3.93,5.4]:
   block(x,level,0,.1,.105,21.1,SILVER,STEEL)
  for z in [-7.65,2.96]:
   _palm(side*2.53,z)
  # Wayfinding inlays underfoot.
  block(side*2.11,.002,5.28,.041,.005,11.5,MAPLE)
  block(side*2.24,.002,5.28,.11,.005,11.5,TEAL)
  block(side*4.,.002,-3.58,7.95,.006,.042,TEAL)
  for i in 3:
   for signum in [-1,1]:
    block(side*(6.07+.39*i),.006,-3.69+signum*.143,.083,.009,.351,TEAL,PAINT,0.,-.68*side*signum)
  for i in 11:
   block(side*(1.1+i),.003,-2.35,.62,.007,.088,MAPLE)
 for i in 13:
  var x=-12.+i*2.
  pane(x,3.33,-10.72,2.,6.68)
  block(x-1.,3.33,-10.70,.068,6.67,.15,OCEAN,STEEL)
  if i%2==0:
   block(x,5.17,-9.82,.16,4.0,.27,OAK,WOOD,0.,0.,.54)
   block(x,6.8,-2.1,.14,.27,17.1,MAPLE,WOOD)
 for level in [.25,3.65,5.6]:
  block(0,level,-10.66,26.,.112,.148,OCEAN,STEEL)
 for i in 3:
  for side in [-1,1]:
   block(.165*side,.007,1.82+i*.45,.411,.01,.128,TEAL,PAINT,0.,-.62*side)
 flush(self,false)

func _palm(x,z):
 shade(x,z,1.51,1.25)
 tube(x,.27,z,.68,.536,"bf6348",PAINT)
 tube(x,.516,z,.724,.119,OAK,WOOD)
 tube(x,.582,z,.63,.046,"50333c",PAINT)
 tube(x,.142,z,.69,.038,GOLD)
 for j in (10 if detail==0 else 22):
  var a=j*2.4
  var radius=.14+(j%5)*.075
  var y=1.75-radius*2.
  part("leaf",x+sin(a)*radius,y,z+cos(a)*radius,.37,.123,1.04,GREEN[j%4],LEAF,.24,a,-1.45+radius*3.4)
  block(x+sin(a)*radius*.62,(y+.52)*.5,z+cos(a)*radius*.62,.017,y-.46,.019,GREEN[1],LEAF,0.,a,.37)

func _header(parent,x,y,z,text,width,tint):
 pad(x,y,z,width,.65,.17,NIGHT)
 block(x,y-.298,z+.076,width-.24,.035,.033,tint,LIT)
 for side in [-1,1]:
  tube(x+side*(width*.5-.28),y+1.94,z,.031,3.8,SLATE)
  tube(x+side*(width*.5-.28),y+.27,z+.095,.038,.042,GOLD,STEEL,0.,PI*.5)
 sign_text(parent,x,y+.028,z+.091,text,.326)

func _desks():
 for side in [-1,1]:
  var x=side*5.
  var tint=TEAL if side<0 else CORAL
  _header(canopies,x,2.34,2.71,"01   CHECK-IN" if side<0 else "02   BAG DROP",3.51,GOLD if side<0 else CORAL)
  # Shade and brass queue posts.
  shade(x,3.,4.7,1.98)
  for a in [-1,1]:
   for i in 3:
    var px=x+1.08*a
    var z=3.72+i*1.08
    shade(px,z,.56,.54)
    tube(px,.044,z,.31,.065,SLATE)
    tube(px,.41,z,.052,.74,SILVER)
    tube(px,.756,z,.087,.123,NIGHT)
    tube(px,.821,z,.093,.022,OAK)
    if i<2:block(px,.775,z+.54,.038,.106,1.08,tint,CLOTH)
  block(x,.008,3.74,1.69,.018,.15,tint)
  # Keep the bag belt open between the two check-in desks.
  var cx=x if side<0 else x-.64
  var w=3.34 if side<0 else 1.97
  pad(cx,.405,3.123,w,.74,.61,tint)
  pad(cx,.09,3.123,w+.05,.127,.636,INK)
  pad(cx,.792,3.123,w+.075,.123,.694,OAK,WOOD)
  block(cx,.68,3.447,w-.145,.039,.045,VANILLA,LIT)
  for i in int(w*8.4):
   block(cx-w*.5+.13+.117*i,.395,3.424,.037,.491,.034,NIGHT)
  pad(cx,.41,3.454,1.49,.41,.054,NIGHT)
  sign_text(canopies,cx,.423,3.488,"SKY TICKETS" if side<0 else "BAGS",.193,GOLD)
  # Monitor, swivel stand, keyboard, docket and reader.
  var screen=cx-(1.237 if side<0 else .49)
  block(screen,.869,3.03,.271,.034,.25,INK)
  block(screen,1.026,3.03,.063,.29,.04,SLATE,STEEL)
  pad(screen,1.219,3.08,.576,.374,.072,INK,PAINT,0.,0.,.17)
  pad(screen,1.229,3.118,.18,.071,.016,MINT,LIT)
  block(cx+.21,.864,2.925,.39,.024,.168,SLATE)
  block(cx+.26,.875,3.191,.217,.033,.197,VANILLA,PAINT,0.,-.12)
  pad(cx+.61,.906,3.291,.283,.122,.172,NIGHT)
  block(cx+.61,.926,3.383,.25,.029,.019,MINT,LIT)
 flush(canopies)
 for dx in [-.51,.51]:
  pad(5.94+dx,.322,2.997,.112,.602,.95,SLATE,STEEL)
  block(5.94+dx,.626,2.997,.121,.042,.966,GOLD)
 block(5.94,.511,2.997,.946,.194,.932,INK)
 for j in 9:
  tube(5.94,.588,2.58+j*.103,.082,.914,SLATE,STEEL,PI*.5)
 flush(canopies)

func _security():
 for side in [-1,1]:
  var x=side*7.54
  for i in 4:
   var px=side*(3.52+i*2.22)
   pane(px+1.11*side,1.075,-1,2.2,2.15)
   tube(px,1.09,-1,.066,2.18,SILVER)
  block(x,2.121,-1,8.58,.086,.139,OCEAN)
  block(x,1.035,-1,8.58,.108,.063,TEAL)
  block(x,.127,-1,8.58,.248,.153,MAPLE,WOOD)
  var edge=side*1.213
  pad(edge,1.1,-1,.225,2.2,.741,NIGHT)
  flush(fence)
  var light=group("Clearance",checkpoint)
  block(edge,1.61,-.591,.084,.84,.036,MINT,LIT)
  flush(light,false)
  lights.append(light)
  block(edge,1.09,-.625,.158,2.12,.041,OCEAN)
  block(edge,.14,-.575,.216,.266,.14,GOLD)
  block(edge*.85,.008,-1,.087,.017,1.19,GOLD,LIT)
  pad(side*2.48,.478,-1,2.46,.94,.932,OCEAN)
  block(side*2.48,.912,-1,2.49,.147,.96,OAK,WOOD)
  shade(side*2.48,-1,3.65,2.34)
 flush(fence)
 _header(checkpoint,0,2.39,-.962,"03   SECURITY",3.29,GOLD)
 pad(0,2.08,-1,2.65,.164,.73,NIGHT)
 pad(1.965,1.261,-.919,1.178,1.107,1.084,SILVER,STEEL)
 pad(1.965,1.243,-.35,.912,.679,.072,INK)
 for i in 9:block(1.572+i*.098,1.319,-.293,.081,.461,.064,NIGHT)
 block(1.973,.786,.175,1.138,.23,1.45,NIGHT)
 for dx in [-1,1]:block(1.973+.553*dx,.907,.182,.105,.202,1.462,SILVER,STEEL)
 for i in 12:tube(1.97,.904,.822-i*.1,.089,1.,SLATE,STEEL,PI*.5)
 flush(checkpoint)
 ray=group("Beam",checkpoint)
 block(0,0,-.94,2.22,.027,.467,MINT,LIT)
 block(1.953,0,-.234,.832,.035,.027,MINT,LIT)
 flush(ray,false)
 var tray=group("Tray",checkpoint)
 pad(0,.984,0,.749,.094,.488,"6698af")
 for side in [-1,1]:
  block(0,1.048,side*.236,.737,.08,.038,SILVER)
  block(side*.355,1.048,0,.031,.08,.474,SILVER)
 flush(tray)
 trays.append(tray)
 for i in 3:
  var item=group("CarryOn",tray)
  if i==0:
   pad(0,1.075,0,.239,.119,.239,CORAL,CLOTH)
   block(0,1.138,0,.185,.013,.05,VANILLA)
  elif i==1:
   pad(0,1.1,0,.241,.143,.14,INK)
   tube(0,1.118,.089,.128,.09,SILVER,STEEL,0.,PI*.5)
   tube(0,1.118,.139,.092,.019,OCEAN,STEEL,0.,PI*.5)
  else:
   for dx in [-.064,.064]:
    pad(dx,1.078,0,.116,.091,.22,MAPLE,WOOD)
    pad(dx,1.144,-.029,.113,.133,.133,MAPLE,WOOD)
  flush(item)
  trays.append(item)

func _boarding():
 for side in [-1,1]:
  var x=side*4.27
  shade(x,-4.74,4.31,1.96)
  block(x,.306,-4.8,2.63,.084,.212,SLATE,STEEL)
  for dx in [-.85,.85]:
   block(x+dx,.16,-4.8,.132,.31,.146,SLATE,STEEL)
   block(x+dx,.037,-4.8,.266,.06,.654,OCEAN)
  for i in 3:
   var px=x+(i-1)*.862
   pad(px,.419,-4.682,.834,.155,.769,OCEAN,CLOTH)
   pad(px,.749,-5.017,.831,.801,.179,TEAL,CLOTH,0.,0.,-.17)
   pad(px,1.032,-5.028,.497,.193,.147,VANILLA,CLOTH,0.,0.,-.17)
   for dx in [-.395,.395]:
    pad(px+dx,.677,-4.691,.077,.102,.573,SILVER,STEEL)
  for dx in [-1.38,1.38]:
   pad(x+dx,.553,-4.784,.081,.34,.364,INK)
 for i in 3:
  var x=GATES[i]
  var color=COLORS[i]
  # Glass doors and card readers; a brass ring locates each letter.
  for side in [-1,1]:
   pane(x+side*.56,1.28,-9.821,1.1,2.56)
   block(x+side*1.21,1.241,-9.842,.143,2.49,.269,color)
   block(x+side*.545,1.13,-9.787,1.12,.093,.042,color)
   block(x+side*.044,1.165,-9.741,.042,2.33,.08,SILVER,STEEL)
  pad(x,2.388,-9.8,3.32,.764,.241,NIGHT)
  block(x+.347,2.051,-9.66,2.31,.052,.048,color,LIT)
  tube(x-1.076,2.38,-9.624,.937,.167,color,PAINT,0.,PI*.5)
  tube(x-1.076,2.38,-9.534,.853,.041,GOLD,STEEL,0.,PI*.5)
  tube(x-1.076,2.38,-9.509,.782,.038,NIGHT,PAINT,0.,PI*.5)
  sign_text(self,x-1.076,2.389,-9.473,"A"+str(i+1),.397)
  sign_text(self,x+.474,2.396,-9.669,"BOARDING",.293)
  pad(x+.937,.477,-9.328,.411,.944,.523,OCEAN)
  pad(x+.937,.907,-9.285,.468,.194,.528,NIGHT,PAINT,0.,0.,.23)
  block(x+.937,.991,-9.217,.283,.043,.336,MINT,LIT,0.,0.,.23)
  shade(x+.932,-9.21,1.08,.927)
  flush(self)
  var lit=group("Gate")
  block(x,2.849,-9.661,2.807,.058,.132,MINT,LIT)
  block(x,.013,-9.012,1.631,.023,.136,MINT,LIT)
  flush(lit,false)
  readers.append(lit)
 flush(self)

func _carousel():
 # A rounded return belt with slats following the two semicircles.
 var x=10.47
 pad(x,.238,4.27,1.78,.438,1.41,SLATE,STEEL)
 pad(x,.42,4.27,1.8,.09,1.42,INK)
 shade(x,4.27,3.3,4.94)
 for side in [-1,1]:
  tube(x,.223,4.27+.702*side,1.791,.404,SLATE)
  tube(x,.438,4.27+.702*side,1.79,.072,INK)
  tube(x,.54,4.27+.702*side,.797,.182,OCEAN)
  tube(x,.64,4.27+.702*side,.812,.056,GOLD)
 pad(x,.531,4.27,.811,.191,1.433,OCEAN)
 block(x,.63,4.27,.813,.071,1.411,GOLD)
 for j in 52:
  var point=_track(j/52.)
  block(point.x,.479,point.z,.502,.032,.113,SLATE,STEEL,0.,point.y)
 _header(self,x,2.332,4.27,"BAGGAGE",2.06,GOLD)
 flush(self)
 for i in 5:
  var bag=group("Suitcase")
  suitcase(0,.491,0,[CORAL,TEAL,MINT,GOLD,"ac779f"][i])
  flush(bag)
  luggage.append(bag)

func _track(progress):
 var arc=PI*.648
 var length=(2.8+2.*arc)*progress
 var angle=0.
 var z=4.27
 if length<1.4:z+=length-.7
 elif length<1.4+arc:
  angle=-(length-1.4)/.648
  z+=.7
 elif length<2.8+arc:
  angle=-PI
  z+=.7-(length-1.4-arc)
 else:
  angle=-PI-(length-2.8-arc)/.648
  z-=.7
 return Vector3(10.47+.648*cos(angle),angle,z-.648*sin(angle))

func _tea():
 # A small concession stand with jars, pastries and a striped canopy.
 var x=-10.49
 pad(x,.421,4.832,2.152,.816,1.96,OCEAN)
 pad(x,.831,4.832,2.19,.155,2.06,OAK,WOOD)
 shade(x,4.77,3.38,3.34)
 for side in [-1,1]:
  for z in [3.39,5.48]:tube(x+side*.98,1.143,z,.089,2.28,MAPLE,WOOD)
  for j in 3:
   tube(x+side*(.19+j*.237),1.165,4.35,.184,.478,SILVER,STEEL)
   tube(x+side*(.19+j*.237),1.396,4.35,.205,.076,CORAL,PAINT)
   oval(x+side*(.19+j*.237),.984,5.32,.218,.173,.235,OAK,WOOD)
   tube(x+side*(.19+j*.237),.946,4.882,.201,.088,VANILLA,PAINT)
 for i in 11:
  var tint=CORAL if i%2 else VANILLA
  var dx=x-1.11+i*.222
  block(dx,2.29,4.413,.222,.12,2.842,tint,CLOTH,0.,0.,.179)
  oval(dx,2.016,5.791,.231,.264,.141,tint,CLOTH)
 pad(x,1.77,5.676,1.826,.402,.081,NIGHT)
 sign_text(self,x,1.779,5.738,"BAY  BAKERY",.241)
 flush(self)

func update(view):
 var z=view.pos.y
 canopies.visible=z>2.25
 checkpoint.visible=z>-.48
 fence.visible=z>-.94
 var scanning=view.motion=="scan"
 var q=view.progress if scanning else 0.
 ray.visible=scanning
 ray.position.y=.31+1.55*absf(sin(q*PI*2.))
 trays[0].position=Vector3(1.963,0,.417-.885*smoothstep(.21,.95,q))
 for i in 3:
  trays[i+1].visible=i in view.b
  trays[i+1].position.x=-.156 if view.b.find(i)==0 else .156
  readers[i].visible=view.p>=2 and view.gate==i
 for light in lights:light.visible=view.p>=2 or scanning
 for i in luggage.size():
  var pt=_track(fposmod(view.time*.071+.2*i,1.))
  luggage[i].position=Vector3(pt.x,0.,pt.z)
  luggage[i].rotation.y=pt.y

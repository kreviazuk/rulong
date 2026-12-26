extends "res://scripts/features/lights/live_stage.gd"

const Mini=preload("res://scripts/features/lights/models/mini.gd")
const INK="244457"
const CREAM="fff2d7"
const TEAL="288077"
const GOLD="ffba48"
const RED="d5513f"
const OAK="bc7748"
const FIELD=Rect2(17,76,638,359)
const Z_RATIO=1.25 # camera inclined 3:4

func render(h,w):
 if begin([w.job,w.variant,w.stage],FIELD,["daab7e","a6cdba","8ace87","df974d","214960"][w.kind]):
  var p=painter()
  match w.job:
   "barista":cafe(p,w)
   "cashier":market(p,w)
   "taxi":town(p,w)
   "hotel":desk(p,w)
   "developer":board(p,w)
  finish(p)
 match w.job:
  "barista":pour(w)
  "cashier":scan(w,h.time)
  "taxi":drive(w)
  "hotel":issue(w)
  "developer":power(w)
 paint(h)

# This view faces the counter. The two tilted boards use ground() instead.
func front(point,z=0.):
 return Vector3((point.x-336.)*.02,(255.5-point.y)*.02,z)

func ground(point,y=0.):
 return Vector3((point.x-336.)*.02,y,(point.y-255.5)*.02*Z_RATIO)

func cafe(p,w):
 ortho(7.18,Vector3(0,1.4,22))
 p.b(0,0,-2.1,14.,8.,.44,"9e5e40")
 for i in 19:p.b(i*.72-6.5,0,-1.84,.69,8,.085,"b5744f" if i%2 else "bd8157")
 p.b(0,-2.61,0,14,1.34,5.6,"774635")
 p.b(0,-1.895,0,14,.141,5.6,"ffda90")
 p.b(0,0,-1.43,7.7,6.7,.58,"32525a")
 p.b(0,2.78,-.76,7.843,1.11,2.171,"327f7d")
 p.b(0,2.17,-.731,7.822,.12,2.174,"f6d58a")
 p.tube(0,2.023,-.056,.588,.372,"aebabc")
 p.tube(0,1.834,-.07,.183,.305,"6c594c")
 for side in [-1,1]:
  var x=side*3.57
  p.b(x,.14,-.793,.337,4.359,.586,"69ab98")
  p.tube(x,2.682,.416,.192,.143,GOLD,0,90)
  p.b(x*1.49,.073,-1.,2.33,.164,1.2,OAK)
  for j in 2:
   var u=x*1.38+side*j*.79
   p.tube(u,.769,-1.,.315,1.16,[CREAM,"6a392a"][j])
   p.tube(u,1.379,-1.,.339,.147,"e59d48")
   p.b(u,.885,-.673,.377,.252,.042,TEAL if side>0 else RED)
  for i in 4:p.oval(side*(4.43+i*.322),-1.71,.36+sin(i*7),.243,.142,.174,"633524",16*i)
 p.oval(0,-1.802,.06,3.108,.121,1.553,CREAM)
 p.b(0,-1.666,0,3.956,.16,1.887,"e8ded0")
 for i in 2:
  var x=(-1.927 if not i else 1.927)
  p.b(x,-.044,0,.168,3.273,1.894,CREAM)
  p.b(x,1.529,.037,.276,.146,1.971,MILK)
 for j in 3:p.b(2.413+j*.232,.074,-.121,.226,1.249-j*.257,.183,CREAM)
 p.b(2.442,.725,-.121,1.14,.162,.183,CREAM)
 p.b(2.442,-.55,-.121,1.14,.163,.183,CREAM)
 p.b(0,-.068,-.97,3.848,3.235,.143,"bd9372")
 for i in 8:p.b(-1.752,-1.524+i*.429,.964,.261,.047,.044,MILK)
 put("bar",p)
 p.b(0,.5,0,3.653,1.,1.769,["75351f","b16a3f","d5925b"][w.stage])
 put("coffee",p)
 p.b(0,0,0,3.66,.078,1.788,"ffdfb1")
 for j in 12:p.oval(-1.581+j*.289,.032,sin(j*31.)*.458,.104,.064,.131,"ffefba")
 put("foam",p)
 p.tube(0,-.5,0,.086,1.,"ad5e32")
 p.tube(-.035,-.5,.083,.026,1.,"deb179")
 put("stream",p)
 var y=(255.5-336.+w.target*.69)*.02+.068
 for i in [-1,1]:p.oval(i*2.149,y,.991,.119,.119,.119,"98ffc2")
 p.b(0,y,.986,4.373,.036,.064,"7effac")
 put("mark",p)

const MILK="fff9eb"

func pour(w):
 var height=w.fill*.0138
 nodes.coffee.position.y=-1.611
 nodes.coffee.scale.y=maxf(.001,height)
 nodes.foam.position.y=-1.594+height
 nodes.coffee.visible=w.fill>0.
 nodes.foam.visible=w.fill>0.
 nodes.stream.position.y=1.737
 nodes.stream.scale.y=maxf(.079,3.348-height)
 nodes.stream.visible=w.held

func market(p,w):
 ortho(7.18,Vector3(0,0,17))
 p.b(-2.33,.19,-.94,7.451,4.29,.216,"245663")
 for i in 2:p.b(-2.33,.264+(-2.09 if not i else 2.09),-.76,7.52,.157,.27,"c9dede")
 p.b(-.36,.37,-.49,1.643,3.306,.493,"204a51")
 p.b(-.36,.37,-.215,1.116,2.699,.154,"152633")
 for j in 2:
  var pt=front(w.bag(j).get_center())
  var tone="c8edf9" if j==0 else "f7cd78"
  p.b(pt.x,pt.y,-.307,3.622,2.127,.909,tone)
  p.b(pt.x,pt.y+.714,.176,3.537,.421,.174,"50838e" if not j else "db8358")
  for x in [-1.43,1.43]:p.b(pt.x+x,pt.y-.206,.163,.132,1.65,.126,MILK)
  for x in [-.545,.545]:p.b(pt.x+x,pt.y+.962,.212,.106,.801,.144,TEAL)
  p.b(pt.x,pt.y+1.329,.212,1.169,.106,.161,TEAL)
 for j in 5:
  p.oval(-4.874+j*.87,-2.694,0,.277,.101,.037,"71aa9c")
 put("scanner",p)
 p.b(0,0,0,.051,3.682,.039,"63868b")
 put("line",p).visible=false
 for i in 13:copy(i,"line")
 for j in 2:
  p.b(0,0,0,.133,2.2,.074,"76efab" if j else "ff6456")
  p.b(0,0,.048,.031,2.297,.026,CREAM)
  put("beam"+str(j),p,front(Vector2(318,237)))
 var color=["d6edf4","d78141","ffc487","fff2cd","bfe6ea","dca431"][w.product]
 match w.product:
  0,5:
   p.tube(0,0,0,.576,1.27,color)
   p.tube(0,.657,0,.617,.114,"417cb7" if not w.product else "d86437")
   p.b(0,.166,.578,.728,.493,.035,CREAM)
   p.oval(0,.127,.64,.17,.178,.043,"607ab5" if w.product==0 else GOLD)
  1:
   p.oval(0,0,0,.821,.481,.476,"e4a053")
   for j in 3:p.oval(-.362+j*.362,.148,.37,.087,.271,.061,"f8d48e",-22)
  2:
   p.tapered(0,-.288,0,.382,.93,OAK)
   p.oval(0,.359,0,.482,.456,.499,"ea84a7")
   p.oval(.118,.746,0,.154,.133,.151,RED)
  3,4:
   p.b(0,0,0,1.13,1.371,.641,color)
   p.b(0,.658,0,1.209,.236,.67,TEAL if w.product==4 else OAK)
   p.oval(0,.107,.336,.326,.319,.04,"fff9f1")
   p.oval(0,.091,.403,.188,.187,.044,TEAL if w.product==4 else GOLD)
 for j in 9:p.b(-.235+j*.061,-.328,.652,.018+.009*(j%3),.224,.024,INK)
 put("product",p)

func scan(w,t):
 for i in 13:nodes[i].position=Vector3(-5.875+fposmod(i*.521+t*.632,6.783),.224,-.673)
 nodes.beam0.visible=not w.scanned
 nodes.beam1.visible=w.scanned
 nodes.product.position=front(w.pos,1.2)
 nodes.product.rotation=Vector3(.232,.38*sin(t*1.28),-.09 if w.held else .0)

func town(p,w):
 ortho(7.18,Vector3(0,24,18))
 p.b(0,-.103,0,13,.164,9.1,"89bf69")
 for i in 12:
  var at=ground(w.node(i))
  p.tube(at.x,.009,at.z,.284,.074,"607375")
  p.tube(at.x,.062,at.z,.091,.044,MILK)
  for step in [1,4]:
   if i+step>=12 or (step==1 and i%4==3):continue
   var q=ground(w.node(i+step))
   var c=(at+q)/2.
   p.b(c.x,.005,c.z,.506 if step==4 else 2.784,.035,2.4 if step==4 else .613,"5e7074")
   for j in 5:
    var pt=at.lerp(q,.12+.196*j)
    p.b(pt.x,.039,pt.z,.041 if step==4 else .21,.019,.21 if step==4 else .046,CREAM)
   if not w.neighbor(i,i+step):
    p.tube(c.x,.169,c.z,.314,.26,RED)
    p.b(c.x,.314,c.z,.463,.025,.109,MILK)
 put("avenue",p)
 p.b(0,.26,0,1.74,.359,.855,GOLD)
 p.b(-.068,.553,0,1.033,.32,.773,"315469")
 p.b(-.062,.743,0,1.063,.104,.822,GOLD)
 p.b(-.062,.851,0,.186,.16,.42,INK)
 for side in [-1,1]:
  p.b(-.062,.844,side*.217,.136,.097,.016,CREAM)
  p.b(-.119,.565,side*.394,.066,.312,.048,GOLD)
  p.b(.889,.296,side*.247,.05,.135,.133,CREAM)
  p.b(-.891,.302,side*.252,.056,.146,.154,RED)
  for axle in [-.55,.55]:
   p.tube(axle,.185,side*.398,.195,.162,INK,0.,90.)
   p.tube(axle,.185,side*.488,.095,.044,CREAM,0.,90.)
  for j in 5:p.b(-.322+j*.159,.315,side*.434,.134,.149,.03,MILK if j%2 else INK)
 put("cab",p).scale=Vector3.ONE*.656
 Mini.store(p)
 put("store",p).visible=false
 Mini.tree(p)
 put("tree",p).visible=false
 for j in 6:
  var block=ground(w.node((j/3)*4+j%3))+Vector3(1.38,0.,1.132)
  copy("shop"+str(j),"store",block).scale=Vector3.ONE*.295
  copy("green"+str(j),"tree",block+Vector3(.804,0.,.074)).scale=Vector3.ONE*.421
 p.tube(0,.587,0,.05,1.241,INK)
 p.tube(0,.093,0,.269,.131,CREAM)
 for j in 5:p.b(.343-j*.05,1.169-j*.067,0,.667-j*.094,.084,.064,RED)
 put("flag",p,ground(w.node(w.dest)))
 p.b(0,0,0,1.,.031,.147,GOLD)
 put("route",p).visible=false
 for i in 17:copy("part"+str(i),"route")

func drive(w):
 nodes.cab.position=ground(w.node(w.car),.122)
 for i in 17:nodes["part"+str(i)].visible=false
 var used={}
 var index=0
 for i in range(1,w.trail.size()):
  var a=ground(w.node(w.trail[i-1]),.083)
  var b=ground(w.node(w.trail[i]),.083)
  var pair=Vector2i(mini(w.trail[i],w.trail[i-1]),maxi(w.trail[i],w.trail[i-1]))
  nodes.cab.rotation.y=atan2(a.z-b.z,b.x-a.x)
  if used.has(pair):continue
  used[pair]=true
  var id="part"+str(index)
  var segment=nodes[id]
  segment.visible=true
  segment.position=(a+b)*.5
  segment.scale.x=a.distance_to(b)
  segment.rotation.y=nodes.cab.rotation.y
  index+=1

# Numeric drums have a ring of raised enamel plaques. Swiping changes
# the same two room numbers that are checked when issuing the key.
func desk(p,w):
 ortho(7.18,Vector3(0,0,18.))
 p.b(0,0,-2.4,13,7.8,1.33,"79402f")
 for i in 15:p.b(-6.166+i*.882,0,-1.72,.85,7.18,.216,"995535" if i%2 else "ac6947")
 for j in 2:
  var pt=front(w.dial(j).get_center())
  p.b(pt.x,pt.y,-1.42,4.11,4.637,.26,INK)
  for side in [-1,1]:
   p.b(pt.x+side*1.973,pt.y,.316,.136,4.531,2.866,OAK)
   p.b(pt.x,pt.y+2.138*side,.416,3.956,.251,2.711,GOLD)
   p.b(pt.x,pt.y+.724*side,1.698,3.804,.087,.088,GOLD)
   p.oval(pt.x+1.927*side,pt.y,1.774,.144,.144,.118,"f6c553")
 put("lobby",p)
 for j in 2:
  var spool=Node3D.new()
  room.add_child(spool)
  nodes[j]=spool
  spool.position=front(w.dial(j).get_center())
  for v in 5+j:
   p.b(0,0,0,3.73,1.517 if j==0 else 1.302,.203,"e5d6b7" if v%2 else MILK)
   var segments=[[1,2],[0,1,6,4,3],[0,1,6,2,3],[5,6,1,2],[0,5,6,2,3],[0,5,6,4,2,3]][v]
   for n in segments:
    var pos=[Vector2(0,.467),Vector2(.265,.231),Vector2(.265,-.231),Vector2(0,-.467),Vector2(-.265,-.232),Vector2(-.265,.232),Vector2.ZERO][n]
    p.b(pos.x,pos.y,.138,.129 if pos.x else .573,.421 if pos.x else .109,.063,INK)
   var plaque=put("dial%d_%d"%[j,v],p,Vector3.ZERO,spool)
   plaque.rotation.x=TAU*v/(5+j)
   plaque.position=plaque.basis.z*1.239

func issue(w):
 for j in 2:
  var wheel=nodes[j]
  var angle=-TAU*(w.room[j]-1)/(5+j)
  wheel.rotation.x=angle
  wheel.scale.z=1.081 if w.held and w.wheel==j else 1.

func board(p,w):
 ortho(7.18,Vector3(0,24,18))
 p.b(0,-.211,0,14,.29,10,"204454")
 for j in 14:p.b(-6.54+j*1.016,-.039,0,.012,.012,9.1,"3e6972")
 for j in 10:p.b(0,-.038,-4.464+j*.961,14,.013,.013,"3e6972")
 for i in 12:
  var v=ground(w.node(i))
  p.b(v.x,-.021,v.z,1.927,.161,2.021,"173a4d")
  p.b(v.x,.066,v.z,1.828,.126,1.968,"3c7f81" if i in w.circuit else "2e5966")
  for j in [-1,1]:
   for k in [-1,1]:p.tube(v.x+j*.755,.141,v.z+k*.822,.051,.026,"94bebf")
 put("board",p)
 for i in w.circuit:
  var v=ground(w.node(i))
  for on in 2:
   var tone=GOLD if on else "83c5cd"
   p.tube(0,.181,0,.264,.08,INK)
   p.tube(0,.238,0,.139,.081,tone)
   put("lamp%d_%d"%[i,on],p,v)
   for d in 4:
    var long=d%2!=0
    var x=[0.,.697,0.,-.697][d]
    var z=[-.601,0.,.601,0.][d]
    p.b(x,.164,z,1.394 if long else .302,.066,.328 if long else 1.207,INK)
    p.b(x,.221,z,1.394 if long else .147,.043,.179 if long else 1.207,tone)
    put("wire%d_%d_%d"%[i,on,d],p,v)

func power(w):
 for i in w.circuit:
  for on in 2:
   var enabled=bool(on)==(i in w.live)
   nodes["lamp%d_%d"%[i,on]].visible=enabled
   for d in 4:nodes["wire%d_%d_%d"%[i,on,d]].visible=enabled and bool(w.tiles[i]&(1<<d))

extends RefCounted

# Project the strip of road in front of the kart. Integrating turn *twice*
# across the visible section gives consecutive bends a continuous silhouette.
const PAINT=["fc5e43","ffc04a","3ecfbb","9d79ef"]
const INK="203547"
const IVORY="fff6cf"
const FAR=108
const STRIP=251.
var centres=PackedFloat32Array()

func _project(g):
 centres.resize(FAR+1)
 centres[0]=0.
 var slope=0.
 for d in range(1,FAR+1):
  slope+=g.turn(g.distance+d)*.0034
  centres[d]=centres[d-1]+slope

func _scale(d):
 return 12./(12.+d)

func _pos(g,d,offset=0.):
 var k=clampf(d,0.,FAR-1.)
 var left=floori(k)
 var curve=lerpf(centres[left],centres[left+1],k-left)
 var z=_scale(d)
 return Vector2(500.+STRIP*z*(curve+offset-g.lane),138.+z*197.)

func _road_quad(h,a,b,wa,wb,l,r,c):
 h.poly([a+Vector2(wa*l,0),a+Vector2(wa*r,0),b+Vector2(wb*r,0),b+Vector2(wb*l,0)],c)

func _surface(h,g):
 var d=FAR
 var a=_pos(g,d)
 var wa=STRIP*_scale(d)
 while d>-4.5:
  var step=6 if d>48 else (3 if d>24 else 1)
  var next=d-step
  var b=_pos(g,next)
  var wb=STRIP*_scale(next)
  var parity=floori((d+g.distance)/4.)%2==0
  _road_quad(h,a,b,wa,wb,-1.55,1.55,"ccaf7a" if g.dusk else "f1dca1")
  _road_quad(h,a,b,wa,wb,-1.12,1.12,IVORY if parity else "ec6250")
  _road_quad(h,a,b,wa,wb,-1,1,"685e68" if g.dusk else "566579")
  for edge in [-1,1]:
   _road_quad(h,a,b,wa,wb,.96*edge,.98*edge,IVORY)
   if parity:_road_quad(h,a,b,wa,wb,.32*edge,.34*edge,"ffffdcac")
  d=next
  a=b
  wa=wb
 var lap=floorf(g.distance/g.LAP)
 var goal=(lap+1)*g.LAP-g.distance
 if goal<FAR:
  for i in 2:
   for j in range(-7,7):
    var z=goal+i*.8
    _road_quad(h,_pos(g,z),_pos(g,z+.8),STRIP*_scale(z),STRIP*_scale(z+.8),j/7.,(j+1)/7.,INK if (j+i)%2 else IVORY)
 for pad in g.PADS:
  var z=fposmod(pad[0]-g.distance,g.LAP)
  if z>g.LAP-6.:z-=g.LAP
  if z>FAR or z< -4.:continue
  var lower=_pos(g,z,pad[1])
  var upper=_pos(g,z+6.,pad[1])
  _road_quad(h,lower,upper,STRIP*_scale(z),STRIP*_scale(z+6.),-.3,.3,"2bb6d9")
  for i in 3:
   var p=_pos(g,z+.4+i*1.8,pad[1])
   var w=STRIP*.19*_scale(z+i*1.8)
   var dy=maxf(1.,w*.22)
   h.line(p.x-w,p.y,p.x,p.y-dy,"ecffff",w*.09)
   h.line(p.x,p.y-dy,p.x+w,p.y,"ecffff",w*.09)

func _island(h,x,y,k,front,dusk):
 var dark=("884867" if front else "b67677") if dusk else ("388690" if front else "79b3b5")
 var light=("bd6f6b" if front else "d99077") if dusk else ("59aa97" if front else "97c6bb")
 for i in 4:
  var r=[24,43,30,20][i]*k
  h.oval(x+(i-1.4)*32*k,y,r*1.6,r,dark)
  h.oval(x+(i-1.65)*32*k,y-2*k,r*1.35,r,light)

func _sky(h,g):
 var dusk=g.dusk
 var top=Color("6e5c9b" if dusk else "4cb6df")
 var bottom=Color("ffc781" if dusk else "fff3d3")
 for i in 36:h.box(0,i*4,1000,4,top.lerp(bottom,i/35.))
 var sun=687+sin(g.distance*.008)*114.
 h.dot(sun,65,49,"fffddb32")
 h.dot(sun,65,35,"fff4b6")
 h.dot(sun,65,29,"fffce3")
 for i in 4:
  var x=fposmod(224.+278.*i-h.time*3.-g.distance*.64,1248.)-112.
  var y=45.+sin(i*5.)*18.
  var c="ffe3c9" if dusk else "fffcef"
  h.oval(x,y+12,52,9,c)
  h.dot(x-20,y+5,11,c)
  h.dot(x,y,20,c)
  h.dot(x+21,y+4,13,c)
 var drift=sin(g.distance*.013)
 for i in 5:_island(h,29+i*246+drift*57,146,.79+.32*sin(i*2.),false,dusk)
 var x=786.+drift*118.
 _island(h,x,160,.78,true,dusk)
 # Lighthouse on the headland.
 h.poly([Vector2(x-11,133),Vector2(x-6,76),Vector2(x+6,76),Vector2(x+11,133)],"fff4cd")
 h.box(x-8,95,16,10,"e45f45")
 h.box(x-10,115,20,9,"e45f45")
 h.box(x-8,76,16,11,INK)
 h.box(x-5,77,10,9,"ffcf62")
 h.poly([Vector2(x-12,76),Vector2(x,65),Vector2(x+12,76)],"e45f45")
 h.box(x-11,86,22,4,INK)
 h.box(0,138,1000,312,"698099" if dusk else "299fb6")
 for i in 66:
  var phase=fposmod(i*33.+g.distance*1.7,305.)
  var px=fposmod(119.*i+h.time*3.,1000.)
  h.line(px,139.+phase,px+17.+phase*.15,139.+phase,"ffffff56",1.+phase*.01)
 for i in 17:
  var px=sun+sin(i+h.time*1.9)*14.
  h.oval(px,139+i*4.,20.+sin(i*2.)*17.,1.8,"ffedb087")
 for i in 3:
  var px=359.+i*34.+drift*65.
  var y=91.+cos(i*1.1+h.time*2.)*5.
  for side in [-1,1]:h.line(px,y,px+side*8.,y-4.+sin(h.time*4.+i)*3.,INK,2)

func _palm(h,p,z,side):
 var x=p.x
 var y=p.y
 h.oval(x,y,42*z,11*z,"4f534968")
 var crown=p+Vector2(22.*side,-177.)*z
 h.line(x,y,crown.x,crown.y,"82543e",18*z)
 h.line(x-5*z,y,crown.x-4*z,crown.y,"d89355",6*z)
 for i in 7:
  var a=-PI*.97+PI*.99*i/6.
  var dir=Vector2.from_angle(a)
  var tip=crown+(dir*91.+Vector2.DOWN*42.)*z
  # Construct a convex leaf around the actual (drooping) midrib.
  var curve=crown.lerp(tip,.55)
  var wing=crown.direction_to(tip).orthogonal()*13.*z
  h.poly([crown,curve+wing,tip,curve-wing],"28836a" if i%2 else "52b969")
  h.line(crown.x,crown.y,curve.x,curve.y,"a7d765",2*z)
 h.dot(crown.x,crown.y+5*z,12*z,"704534")
 h.dot(crown.x+14*z,crown.y+10*z,9*z,"945136")

func _prop(h,g,d,i):
 var z=_scale(d)
 for side in [-1,1]:
  var p=_pos(g,d,side*1.28)
  if p.x< -180 or p.x>1180:continue
  if posmod(i+side,4)==0:
   _palm(h,p,z,side)
   continue
  var height=40.*z
  h.box(p.x-7*z,p.y-height,14*z,height,"e9c691")
  h.box(p.x-8*z,p.y-height,16*z,14*z,"f8745a")
  var curve=g.turn(g.distance+d)
  if side*curve< -.5:
   var y=p.y-66*z
   h.box(p.x-29*z,y-21*z,58*z,43*z,"ffce54",int(7*z))
   for a in [-1,1]:h.line(p.x+11*z*side,y+a*15*z,p.x-9*z*side,y,INK,8*z)

const MODELS=["fc5e43","269783","457cd1"]
var player_color=MODELS[0]

func paint_model(i):
 player_color=MODELS[i]

func _kart(h,x,y,s,id,lean,flame,t,custom=""):
 var paint=Color(custom if custom!="" else (PAINT[id] if id else player_color))
 var dark=paint.darkened(.33)
 h.oval(x,y+3*s,81*s,17*s,"10233169")
 h.box(x-51*s,y-37*s,102*s,34*s,INK,int(10*s))
 for side in [-1,1]:
  var wheel=x+side*58*s
  h.box(wheel-19*s,y-46*s,38*s,49*s,"162334",int(10*s))
  h.box(wheel-15*s,y-44*s,30*s,37*s,"354458",int(8*s))
  for j in 3:
   var stripe=fposmod(j*11.+t*69.,33.)
   h.line(wheel-9*s,y-(41.-stripe)*s,wheel+9*s,y-(36.-stripe)*s,"677482",2*s)
 var hx=x+lean*20.*s
 var hy=y-95.*s
 h.oval(hx,hy+45*s,39*s,33*s,dark)
 h.dot(hx,hy,36*s,"202e3e")
 h.dot(hx,hy-4*s,34*s,paint)
 h.dot(hx-5*s,hy-9*s,28*s,paint.lightened(.21))
 h.box(hx-6*s,hy-37*s,12*s,66*s,IVORY,int(4*s))
 h.box(hx-2*s,hy-37*s,4*s,65*s,paint,int(2*s))
 h.oval(hx-18*s,hy-20*s,8*s,4*s,"fff9ecb2")
 h.box(hx-24*s,hy+3*s,48*s,9*s,INK,int(5*s))
 for side in [-1,1]:
  h.dot(hx+32*side*s,hy+3*s,9*s,dark)
  h.dot(hx+32*side*s,hy+3*s,5*s,"f8d586")
  h.line(x+side*36*s,y-23*s,x+side*43*s,y-63*s,INK,8*s)
 h.box(x-60*s,y-66*s,120*s,16*s,dark,int(6*s))
 h.box(x-63*s,y-72*s,126*s,13*s,paint,int(5*s))
 h.box(x-54*s,y-70*s,108*s,3*s,IVORY)
 h.box(x-47*s,y-42*s,94*s,26*s,paint,int(10*s))
 h.box(x-20*s,y-40*s,40*s,21*s,IVORY,int(4*s))
 if s>.5:h.text("%02d"%(7+id),x,y-30*s,17*s,INK)
 for side in [-1,1]:
  var x1=x+32*s*side
  h.box(x1-8*s,y-36*s,16*s,8*s,"ffeb7c",int(3*s))
  h.dot(x1,y-14*s,11*s,"b8d6da")
  h.dot(x1,y-14*s,8*s,INK)
  if flame:
   h.poly([Vector2(x1-8*s,y-14*s),Vector2(x1,y+(22.+sin(t*37.)*7.)*s),Vector2(x1+8*s,y-14*s)],"5bdfee")
   h.dot(x1,y-14*s,5*s,IVORY)

func draw(h,g):
 _project(g)
 _sky(h,g)
 _surface(h,g)
 var cars=[]
 for i in 3:
  var gap=g.rivals[i]-g.distance
  if gap>0 and gap<FAR:cars.append([gap,i])
 cars.sort_custom(func(a,b):return a[0]<b[0])
 var idx=floori(g.distance/9.)
 for j in range(12,-2,-1):
  var d=(idx+j)*9.-g.distance
  while not cars.is_empty() and cars.back()[0]>d:
   var pair=cars.pop_back()
   var i=pair[1]
   var p=_pos(g,pair[0],g.positions[i])
   _kart(h,p.x,p.y,_scale(pair[0]),i+1,g.turn(g.rivals[i])*.5,false,h.time)
  if d>=-4.5:_prop(h,g,d,idx+j)
 if g.nitro>0 or g.drifting or absf(g.lane)>.91:
  var fx="75ebf7" if g.nitro>0 else ("ffd876" if g.drifting else "ffdb99")
  for i in 14:
   var side=1 if i%2 else -1
   var a=fposmod(h.time*4.+i*.29,1.)
   var x=500.+side*(58.+140*a)
   var y=323.+a*100.+sin(i*2.)*18
   h.line(x,y,x+side*15.,y+13.,fx,5.*(1.-a))
 _kart(h,500.+sin(h.time*63.)*g.bump*9.,335,1.,0,g.steering,g.nitro>0,h.time if g.speed>0 else 0.)

extends "res://scripts/features/lights/live_stage.gd"

const Night=preload("res://scripts/features/lights/models/night.gd")
const FIELD=Rect2(0,56,1000,344)
const SKY=["a0e3e6","243e6a","ebad69","93bfd9"]
const CREAM="fffae5"
const INK="19374b"
const GOLD="ffbf43"
const TEAL="177672"
const RED="ce493a"
const OAK="985336"
const SNOW="fffefa"
const BALL_Y=[312.,206.,125.]
const RADIUS=[64.,48.,38.]
var pool_size=0
var showing=[]
var turned=[]
var broken=Vector2.ZERO
var burst_at=-2.

# All four scenes use the original touch coordinates. Moving a prop along
# the camera axis changes its depth without moving its scoring point.
func at(point,depth=0.):
 return camera.basis*Vector3((point.x-500.)*.02,(228.-point.y)*.02,depth)

func render(h,f):
 if begin(f.season,FIELD,SKY[f.season]):
  var p=painter()
  match f.season:
   0:garden(p)
   1:evening(p,f)
   2:patch(p,f)
   3:mountains(p)
  finish(p)
 match f.season:
  0:catch_petals(f)
  1:turn_lanterns(f)
  2:ripen(f)
  3:stack(f)
 paint(h)
 if f.season==1:
  for i in 12:
   var center=f.card(i).get_center()
   h.text(f.SYMBOLS[f.deck[i]] if showing[i] else "?",center.x,center.y,23,INK if showing[i] else CREAM,113)
   if i in f.found:h.text("✓",center.x+76,center.y,22,"fff5ac")
 if f.season==2:
  for i in 8:
   if f.crops[i]>=1.8:
    var pt=f.crop(i)
    h.text("★",pt.x,pt.y,24,CREAM)

func landscape(p,winter):
 var ground="dbedf8" if winter else "96ca79"
 p.b(0,-3.51,0,25,.4,21,ground)
 p.oval(-4.82,.62,-8,.93,.93,.87,"fff8d5")
 for i in 11:
  var x=i*2.28-11.
  p.oval(x,-2.93,-7.6,2.46,1.93+.72*sin(i*2.1),2.1,"739aba" if winter else "4e9e88")
  p.oval(x-.54,-3.14,-5.47,2.45,1.36+.34*cos(i*4),2.,ground)
  if i%3==0:
   p.oval(x,.96,-6.,1.46,.214,.3,SNOW)
   p.oval(x-.26,1.13,-6.,.63,.323,.4,SNOW)
 for i in 32:
  var x=i*.66-10.22
  p.b(x,-2.615,-2.62,.39,1.48,.21,"ab755a" if winter else "f6d7a7")
  p.oval(x,-1.91,-2.62,.214,.146,.133,SNOW if winter else "f3d09b")
 for j in 2:p.b(0,-2.96+j*.64,-2.456,21,.17,.163,"9c6245" if winter else "da965c")

func garden(p):
 ortho(6.88,Vector3(0,3.66,20))
 landscape(p,false)
 for side in [-1,1]:
  var x=9.379*side
  p.tube(x,-1.03,-1.399,.317,4.81,"864938")
  for j in 3:
   p.tube(x-side*.41*j,.184+j*.39,-1.41,.153,2.65,OAK,49*side)
  for j in 13:
   var dx=sin(j*2.47)*1.825
   p.oval(x+dx,2.687+cos(j*2.47)*.89,-1.52+sin(j)*.58,1.107,.918,.962,"ef92a2" if j%2 else "ffbdc6")
  for i in 16:
   p.oval(side*(1.037+i*.588),-3.338,-1.69,.528,.388+.162*sin(i*3.811),.343,"509760")
 put("garden",p)
 # Wicker basket with a recessed dark opening at the original catch height.
 p.oval(0,-.48,0,1.586,.653,.873,"ae6238")
 for j in 6:
  var w=1.643-j*.083
  p.oval(0,-.206-j*.143,0,w,.142,.824,"e2a45b" if j%2 else "c17a39")
 for j in 13:
  var a=.23+j*.225
  p.oval(1.419*cos(a),-.481,.824*sin(a),.056,.441,.058,"f5bd6b",cos(a)*-26)
 p.oval(0,-.087,0,1.743,.147,.914,"ffc97c")
 p.oval(0,-.009,0,1.546,.094,.777,"693822")
 for j in 2:
  var x=-1.5+3.*j
  p.oval(x,-.32,.624,.136,.129,.087,TEAL)
 put("basket",p)
 for z in 2:
  for j in 5:
   var a=j*TAU/5.
   p.oval(.227*sin(a),.227*cos(a),0,.151,.236,.113,"f780a7" if z else "ffb023",-72*j)
   p.oval(.261*sin(a),.261*cos(a),.085,.08,.111,.05,"ffb9c7" if z else "fff18a",-72*j)
  p.oval(0,0,.094,.157,.157,.113,"ffe373" if z else OAK)
  p.oval(-.055,.052,.174,.046,.049,.039,CREAM)
  put("pink" if z else "gold",p).visible=false
 p.oval(0,0,0,.241,.393,.252,"754130")
 for j in 4:
  for k in 6:
   var a=k*TAU/6.+.39*(j%2)
   p.oval(cos(a)*.206,-.225+j*.154,sin(a)*.206,.101,.117,.091,"a9653a" if j%2 else "c48651")
 p.oval(0,.348,0,.232,.08,.228,"744030")
 p.tube(0,.416,0,.062,.14,"624431",22)
 put("cone",p).visible=false
 pool_size=0

func catch_petals(f):
 nodes.basket.position=at(Vector2(f.basket,337.),.631)
 while pool_size<f.objects.size():
  copy(pool_size,"gold")
  pool_size+=1
 for i in pool_size:
  var obj=nodes[i]
  obj.visible=i<f.objects.size()
  if not obj.visible:continue
  var v=f.objects[i]
  obj.mesh=meshes["gold" if v[3]==0 else ("cone" if v[3]==2 else "pink")]
  obj.position=at(Vector2(v[0],v[1]),.176)
  obj.rotation=Vector3(.38*cos(v[0]+f.elapsed*2.2),.33*sin(v[0]+f.elapsed*3.),f.elapsed*1.81+v[0])

func evening(p,f):
 ortho(6.88,Vector3(0,0,20))
 for j in 86:
  p.oval(-9.86+posmod(j*173,997)*.02,3.44-posmod(j*89,344)*.02,-2.,.034,.034,.032,CREAM)
 for j in 3:
  var y=at(f.card(4*j).get_center()).y
  p.b(0,y+.962,-1.32,19.84,.147,.191,"824331")
  p.b(0,y+1.026,-1.24,19.89,.054,.191,"ffae53")
 for side in [-1,1]:
  p.tube(side*9.32,0,-1.36,.083,7.4,OAK)
 put("night",p)
 Night.lantern(p)
 put("edge",p).visible=false
 for side in [-1,1]:
  for j in 3:
   var y=at(f.card(4*j).get_center()).y
   copy("edge%d_%d"%[side,j],"edge",Vector3(9.32*side,y+.68,-.68)).scale=Vector3.ONE*1.13
 p.b(0,0,-.88,3.818,1.941,.168,"1e3150")
 p.b(0,.943,-.722,3.78,.031,.184,"ba7250")
 p.b(0,.004,-.419,.039,2.12,.041,GOLD)
 put("frame",p).visible=false
 p.b(0,0,-.689,3.811,1.886,.097,"156962")
 put("matched",p).visible=false
 for i in 7:
  var tint=RED if i==6 else f.PAIRS[i]
  for j in 8:
   var a=j*TAU/8.
   p.oval(.711*cos(a),0,.427*sin(a),.591,.754,.344,tint)
  p.oval(0,0,0,1.099,.739,.657,tint)
  for side in [-1,1]:
   p.tube(0,side*.72,0,.435,.133,"76372b")
   p.tube(0,side*.661,0,.455,.038,GOLD)
   p.oval(0,.167,side*.721,.822,.326,.098,tint)
   for j in [-1,1]:p.oval(j*.973,.017,side*.496,.043,.364,.062,CREAM)
  put("shade"+str(i),p).visible=false
 showing=[]
 turned=[]
 for i in 12:
  var pt=at(f.card(i).get_center())
  copy("case"+str(i),"frame",pt)
  copy("check"+str(i),"matched",pt)
  copy(i,"shade6",pt)
  showing.append(true)
  turned.append(-1.)

func turn_lanterns(f):
 for i in 12:
  var known=i in f.found
  var face=f.elapsed<2. or known or i in [f.first,f.second]
  if showing[i]!=face:
   turned[i]=f.elapsed
   showing[i]=face
  var lantern=nodes[i]
  nodes["check"+str(i)].visible=known
  var progress=clampf((f.elapsed-turned[i])/.24,0.,1.)
  lantern.rotation.y=(1.-progress)*PI
  lantern.scale=Vector3.ONE*((.907 if known else 1.)+.072*sin(progress*PI))
  lantern.mesh=meshes["shade"+str(f.deck[i] if face else 6)]

func patch(p,f):
 ortho(6.88,Vector3(0,19,12))
 p.b(0,-.565,0.,21.,.852,9.98,"d59756")
 for i in 2:
  var z=plot(f.crop(i*4)).z
  p.b(0,-.051,z,19.532,.13,3.011,"8f5237")
  for n in [-1,1]:
   p.b(0,.11,z+1.588*n,19.723,.388,.24,"b0693e")
   p.b(9.711*n,.11,z,.241,.388,3.206,"d5874c")
  for j in 61:
   p.oval(sin(j*6.25)*9.61,.037,z+1.32*cos(j*3.),.098,.034,.083,"b97747")
 for i in 8:
  var center=plot(f.crop(i))
  p.oval(center.x,.049,center.z,1.409,.032,.998,"714436")
  for n in [-1.,1.]:
   p.tube(center.x+n*1.1,.083,center.z,.063,1.728,"467435",90.)
   for j in 3:
    p.oval(center.x+n*(1.127+j*.211),.135,center.z+.396*cos(i+j*3.),.462,.097,.208,"719e46" if j%2 else "558845",0.,n*(j*39-18))
 put("beds",p)
 for state in 2:
  for j in 10:
   var a=j*TAU/10.
   var color=(["e86d23","f69021"] if state else ["408040","659f47"])[j%2]
   p.oval(.731*cos(a),.561,.544*sin(a),.488,.581,.413,color)
  p.oval(0,.555,0,1.091,.679,.866,"ffb83b" if state else "83b349")
  p.tube(.041,1.328,-.027,.111,.416,"5f7436",-17)
  p.oval(-.272,1.289,-.075,.356,.076,.193,"7bc049",26,21)
  put("fruit"+str(state),p).visible=false
 for i in 8:copy(i,"fruit0",plot(f.crop(i)))

func plot(pt):
 return Vector3((pt.x-500.)*.02,0.,((pt.y-228.)*.02+.32)/camera.basis.z.y)

func ripen(f):
 for i in 8:
  var age=f.crops[i]
  var obj=nodes[i]
  obj.visible=age>=0.
  if not obj.visible:continue
  obj.mesh=meshes["fruit1" if age>=1.8 else "fruit0"]
  var size=clampf(.54+age*.31,.55,1.)
  obj.scale=Vector3.ONE*size
  obj.rotation.y=sin(i*3.01)*.233
  obj.rotation.z=.045*sin(age*9.) if age>=1.8 else 0.

func mountains(p):
 ortho(6.88,Vector3(0,2.36,20))
 landscape(p,true)
 for side in [-1,1]:
  for i in 4:
   var x=side*(5.82+i*1.32)
   var z=-4.+.781*i
   p.tube(x,-2.469,z,.176,1.66,OAK)
   for j in 3:
    var y=-1.721+j*.951+.359*cos(i*13.)
    p.tapered(x,y,z,1.082-j*.201,2.661-j*.29,"24716c")
    p.tapered(x,y+.221,z,1.034-j*.208,2.354-j*.344,SNOW)
 put("winter",p)
 p.b(0,-.011,0,.062,6.29,.044,"43699c")
 for j in 17:p.b(0,2.99-j*.382,.046,.092,.214,.068,"ffd263")
 put("guide",p)
 for i in 3:
  var r=RADIUS[i]*.02
  p.oval(0,0,0,r,r,r,SNOW)
  if i<2:
   for j in [-1,1]:p.oval(0,j*.264,r-.04,.103,.113,.091,INK)
  else:
   for j in [-1,1]:
    p.oval(.268*j,.146,.677,.087,.105,.079,INK)
    p.oval(.291*j,.175,.737,.024,.029,.03,CREAM)
    p.oval(.416*j,-.039,.61,.104,.052,.041,"ffa69b")
   p.oval(.113,-.036,.77,.263,.097,.108,"ff832b",12.)
   for j in 5:p.oval(-.167+j*.086,-.222+.026*abs(j-2),.721,.03,.031,.033,INK)
   p.tube(0,-.53,0,.69,.186,RED)
   p.b(.339,-.849,.646,.242,.592,.157,RED,16.)
   p.tube(0,.616,0,.54,.096,TEAL)
   p.tube(0,.756,0,.371,.241,TEAL)
   p.tube(0,.686,0,.386,.082,GOLD)
  put(i,p)
 p.oval(0,0,0,.053,.053,.053,SNOW)
 put("snow",p).visible=false
 for i in 54:copy("flake"+str(i),"snow")
 for i in 11:copy("chip"+str(i),"snow")
 burst_at=-2.

func stack(f):
 nodes.guide.position=at(Vector2(f.target,223.),-1.49)
 for i in 3:
  var ball=nodes[i]
  ball.visible=i<f.snow.size() or (i==f.snow.size() and f.drop<=0.)
  if not ball.visible:continue
  var px=f.snow[i] if i<f.snow.size() else f.x
  var air=f.drop/.47 if i==f.snow.size()-1 else 0.
  ball.position=at(Vector2(px,BALL_Y[i]-26.*air*air))
  ball.rotation.z=.13*sin(f.elapsed*3.) if i==f.snow.size() else 0.
 for i in 54:
  nodes["flake"+str(i)].position=at(Vector2(posmod(i*173,1000)+11*sin(f.elapsed*1.57+i),56.+fposmod(f.elapsed*(28.+i%26)+i*67,344.)),1.626 if i%3 else -1.63)
 if f.left>0. and f.toast.begins_with("Snowball") and f.snow.size()<3:
  var when=f.elapsed+f.left-1.
  if when>burst_at+.01:
   broken=Vector2(f.x,BALL_Y[f.snow.size()])
   burst_at=when
 var t=clampf((f.elapsed-burst_at)/.52,0.,1.)
 for i in 11:
  var chip=nodes["chip"+str(i)]
  chip.visible=t<1.
  if not chip.visible:continue
  chip.position=at(broken+Vector2.from_angle(i*2.4)*t*82.+Vector2.DOWN*t*t*91.,1.5)
  chip.scale=Vector3.ONE*(1.-t)*4.

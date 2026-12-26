extends "res://scripts/features/lights/live_stage.gd"
const Mini=preload("res://scripts/features/lights/models/mini.gd")
const Green="66b95f"
const DEPTH=1.201850425 # 3:2 camera, compensate the ground plane for touch.
var previous=Vector2.INF

func at(p,y=0.):
 return Vector3((p.x-500.)*.02,y,(p.y-225.)*.02*DEPTH)

func build(g):
 ortho(9.,Vector3(0,30,20))
 var p=painter()
 var c=g.COURSES[g.hole]
 p.b(0,-.44,0,29,.1,17,"389fac")
 p.b(0,-.27,0,19.6,.43,8.49,"925336")
 p.b(0,-.073,0,19.62,.11,8.45,"f4cc93")
 p.b(0,-.031,0,18.71,.063,8.06,"298359")
 p.b(0,-.02,0,18.05,.05,7.3,Green)
 for i in 14:p.b(-8.49+i*1.284,.007,0,.615,.009,7.31,"73c368")
 for j in 17:
  var x=-9.+j*1.12
  p.oval(x,-.01,3.96,.384,.158,.28,"4e9e58")
  for i in 3:p.oval(x-.13+i*.141,.136,3.97,.068,.064,.071,["ffeb8b","ffa7a1","f6e6ff"][(j+i)%3])
 for line in g.rails:
  var a=at(line[0])
  var b=at(line[1])
  var pos=(a+b)/2.
  var rot=rad_to_deg(atan2(a.z-b.z,b.x-a.x))
  p.b(pos.x,.064,pos.z,a.distance_to(b),.171,.247,"ce773e",0,rot)
  p.b(pos.x,.164,pos.z,a.distance_to(b),.055,.243,"ffe0a5",0,rot)
  for v in [a,b]:
   p.tube(v.x,.127,v.z,.14,.254,"e87446")
   p.tube(v.x,.26,v.z,.131,.021,"ffcc7a")
 for pool in c[6]:
  var v=at(pool)
  p.oval(v.x,.018,v.z,pool.z*.02+.036,.01,pool.z*.02*DEPTH+.046,"ffd890")
  p.oval(v.x,.033,v.z,pool.z*.02,.011,pool.z*.02*DEPTH,"3f9ec3")
  for i in 7:
   var u=Vector2.from_angle(i*2.43)*(.32+.11*i)
   p.oval(v.x+u.x,.059,v.z+u.y,.132,.007,.024,"98eee4")
  p.oval(v.x-.3,.066,v.z+.24,.25,.011,.179,"64c35d")
  for i in 6:p.oval(v.x-.3+sin(i)*.053,.11,v.z+.24+cos(i)*.053,.044,.064,.055,"f5c1d2")
 for v in c[5]:
  var spot=at(v)
  p.tube(spot.x,.143,spot.z,.5,.28,"d04e3d")
  p.tube(spot.x,.282,spot.z,.5,.078,"ff8059")
  p.tube(spot.x,.33,spot.z,.416,.025,"ffecc8")
  p.tube(spot.x,.355,spot.z,.345,.025,"fa6657")
  for i in 5:p.oval(spot.x+sin(i*TAU/5)*.22,.373,spot.z+cos(i*TAU/5)*.22,.075,.023,.075,"fff4d2")
  p.oval(spot.x,.388,spot.z,.113,.051,.113,"ffd35d")
 var cup=at(c[3])
 p.tube(cup.x,.021,cup.z,.358,.019,"d3eb8d")
 p.tube(cup.x,.042,cup.z,.301,.021,"183c38")
 p.tube(cup.x,.873,cup.z,.025,1.69,"fffae1")
 p.oval(cup.x,1.716,cup.z,.069,.069,.069,"ffbb47")
 var tee=at(c[2])
 p.oval(tee.x,.033,tee.z,.16,.033,.16,"fff2cb")
 put("course",p)
 for i in 8:p.b(.38-i*.039,1.63-i*.047,0,.744-i*.078,.048,.032,"f75746")
 put("flag",p,cup)
 Mini.tree(p)
 put("tree",p).visible=false
 for i in 14:
  var tree=copy("pine"+str(i),"tree",Vector3(-9.24+i*1.42,0.,-4.03))
  tree.scale=Vector3.ONE*(.32+.106*(i%3))
 for i in 2:
  for j in 5:
   var plant=copy("edge%d%d"%[i,j],"tree",Vector3(-9.48+18.96*i,0.,-3.21+j*1.48))
   plant.scale=Vector3.ONE*.57
 p.oval(0,0,0,.18,.18,.18,"fffaf7")
 p.oval(.126,.052,0,.054,.066,.048,"50769c")
 put("ball",p)
 p.oval(0,.029,0,.19,.011,.166,"2c8153")
 put("shadow",p)
 p.oval(0,0,0,.056,.061,.056,"fffcde")
 put("dot",p).visible=false
 for i in 86:copy(i,"dot")
 finish(p)
 previous=Vector2.INF

func render(h,g):
 if begin(g.hole,Rect2(0,0,1000,450)):build(g)
 var ball=nodes.ball
 ball.visible=g.splash<=0 and not (g.ended and g.ball==g.COURSES[g.hole][3])
 nodes.shadow.visible=ball.visible
 nodes.shadow.position=at(g.ball)
 ball.position=at(g.ball,.201)
 if previous.is_finite():
  var delta=at(g.ball)-at(previous)
  if delta.length()>.0001:ball.rotate(Vector3.UP.cross(delta).normalized(),delta.length()/.18)
 previous=g.ball
 nodes.flag.rotation.y=sin(h.time*3)*.31
 var n=mini(g.dots.size(),86) if g.aim and g.target.distance_to(g.ball)>=17 else 0
 for i in 86:
  var dot=nodes[i]
  dot.visible=i<n
  if dot.visible:
   dot.position=at(g.dots[i],.159)
   dot.scale=Vector3.ONE*(2. if i==n-1 else 1.)
 paint(h)

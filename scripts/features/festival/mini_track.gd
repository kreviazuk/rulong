extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/mini.gd")
# Sample the same centreline used by the corner and power simulation.
func pt(v):
 return Vector3((v.x-326.)*.02,0,(v.y-210.)*.023)

func build(g):
 var p=painter()
 ortho(9.,Vector3(0,18,9))
 p.b(0,-.24,0,17,.35,14,["8ac681","eebf76","7fc7af"][g.track])
 for i in 155:
  var a=g.length*i/155.
  var b=g.length*(i+1)/155.
  var u=pt(g.route_at(a))
  var v=pt(g.route_at(b))
  var d=v-u
  var mid=(u+v)*.5
  var angle=-atan2(d.z,d.x)
  p.b(mid.x,-.046,mid.z,d.length()+.19,.11,1.4,"677083",0,rad_to_deg(angle))
  for k in [-1.5,-.5,.5,1.5]:
   if absf(k)<1. and i%2:continue
   var x=mid+Vector3(0,0,k*.43).rotated(Vector3.UP,angle)
   var side=absf(k)>1.
   p.b(x.x,.049 if side else .021,x.z,d.length()+(.07 if side else .004),.112 if side else .017,.073 if side else .025,"f57159" if side and i%4<2 else "fff6dc",0,rad_to_deg(angle))
 for j in 9:
  var mark=pt(g.route_at(60))+Vector3(0,0,(j-4)*.135)
  p.b(mark.x,.029,mark.z,.132,.019,.135,"fff8e7" if j%2 else "262641")
 for point in g.art.turn_marks:
  var where=pt(point)
  p.oval(where.x,.052,where.z,.085,.045,.085,"ffdb77")
 put("asphalt",p)
 if g.track==1:Art.palm(p)
 else:Art.tree(p)
 put("tree",p,Vector3(-2.,0,.17)).scale=Vector3.ONE*.48
 for j in 10:
  var side=1 if j%2==0 else -1
  copy("plant"+str(j),"tree",Vector3(side*(2.35+.33*(j/2)),0.,.26*sin(j))).scale=Vector3.ONE*(.33+.097*sin(j))
 for i in 3:
  Art.car(p,g.PAINT[(i+g.paints)%3])
  put(i,p).scale=Vector3.ONE*.39
 finish(p)

func show(h,g):
 if begin(str([g.track,g.paints]),Rect2(0,0,653,450)):build(g)
 var mark
 for i in 3:
  var d=g.progress[i]+60.
  var axis=g.heading(d)
  var pos=g.route_at(d)+axis.orthogonal()*[0.,21.,-21.][i]
  var jump=0.
  if i==0 and g.spin>0:
   jump=sin(g.spin/.85*PI)
   pos+=axis.orthogonal()*44.*jump*clampf((pos.y-35.)/75.,0.,1.)
  nodes[i].position=pt(pos)+Vector3.UP*(.043+.6*jump)
  nodes[i].rotation.y=-axis.angle()+(g.spin*TAU*2./.85 if i==0 else 0.)
  if i==0:mark=camera.unproject_position(nodes[i].position)*rect.size/Vector2(view.size)
 paint(h)
 h.box(653,0,347,450,"dfefe1")
 var y=maxf(53.,mark.y-35.)
 h.box(mark.x-19,y-11,38,24,"ffdc75",10)
 h.text("Me",mark.x,y,15,"243753")
 if g.boost and g.spin<=0 and g.boost_wait<=0 and g.elapsed>0:
  var nozzle=mark-g.heading(g.progress[0]+60.)*18.
  h.dot(nozzle.x,nozzle.y,6+sin(h.time*35.)*2,"ff843e")
  h.dot(nozzle.x,nozzle.y,4,"fff1ab")

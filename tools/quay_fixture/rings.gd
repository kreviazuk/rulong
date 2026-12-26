extends RefCounted

# Every fixture uses the same small 3D spinner. A real offscreen world makes
# viewport leaks detectable even in headless runs. Release on the right to win.
var stage=preload("res://scripts/features/lights/live_stage.gd").new()
var view
var star
var score=0
var done=false
var dragging=false
var ticks=0
var releases=0
var cancels=0
var restarts=0
var mounts=0
var last=Vector2.ZERO

func mount(_h,g):
 mounts+=1
 stage.mount(g)
 stage.begin("fixture",Rect2(0,0,1000,450),"234765")
 view=stage.view
 stage.ortho(6.,Vector3(0,1,8))
 var p=stage.painter()
 p.oval(0,0,0,.72,.72,.72,"ffc354")
 for i in 6:
  var a=TAU*i/6.
  p.oval(cos(a)*1.13,sin(a)*1.13,0,.86,.31,.36,["f06664","56c9ce","fde696"][i%3],i*60)
 star=stage.put("star",p)
 stage.finish(p)

func tick(_h,dt):
 ticks+=1
 star.rotation.y+=dt*1.4
 star.position.x=clampf((last.x-500.)/135.,-3.,3.) if dragging else 0.

func draw(h):
 stage.paint(h)
 h.text("Test round    /    Release on the right",500,32,20,"ffffff")

func input(_h,kind,p):
 if kind=="cancel":
  cancels+=1
  dragging=false
  return
 if done:return
 last=p
 if kind=="down":dragging=true
 elif kind=="up" and dragging:
  dragging=false
  if p.x>500.:
   score=42
   done=true

func restart():
 restarts+=1
 dragging=false
 done=false
 score=0
 last=Vector2.ZERO

func release():
 releases+=1
 dragging=false
 stage.release()
 star=null
 view=null

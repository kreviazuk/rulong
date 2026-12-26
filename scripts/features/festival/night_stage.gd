extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/night.gd")

func build(g):
 var p=painter()
 if g.booth==1:
  ortho(9.,Vector3(0,21,0))
  p.b(0,-.47,0,22,.64,11,"a35553")
  p.b(0,-.19,0,18.36,.27,6.85,"ffd88c")
  p.b(0,-.052,0,17.79,.07,6.31,"2c92aa")
  for i in 60:p.oval((i*197%845-421)*.02,.0,(i*87%296-148)*.02,.14,.013,.042,"78cdd3")
  put("pool",p)
  for k in 3:
   Art.koi(p,["ff894a","ffda55","fff5cd"][k])
   put(k,p).visible=false
  for i in 16:copy("fish"+str(i),0)
 else:
  ortho(9.,Vector3(0,1.7,20))
  if g.booth==0:
   p.b(0,0,-2,21,10,.12,"713647")
   for i in 13:p.b(i*1.56-9.32,0,-1.64,1.48,10,.34,"8c4156")
   for i in 2:
    var y=.72-i*2.71
    p.b(0,y,-1.41,18.47,2.34,.37,"442443")
    p.b(0,y,-.13,19,.39,1.92,"f99759")
   put("booth",p)
   for i in g.toys.size():
    Art.bunny(p,["f8c5af","ff984e","c692dc"][g.toys[i].tint])
    put(i,p)
  else:
   for j in 61:p.oval(j*29%20-10,j*17%9-4.5,-3,.027,.027,.02,"ffdfab")
   for j in 19:p.b(j*1.12-10,-3.94,-2.,1.074,2.4+sin(j),.85,"3f3e68")
   put("sky",p)
   for k in 6:
    Art.rocket(p,g.PALETTE[k])
    put(k,p).visible=false
   for i in 12:copy("jet"+str(i),0)
  Art.lantern(p)
  for i in 5:
   var pt=Vector3((i-2)*4.28,4.7,-.42)
   if i==0:put("lamp",p,pt)
   else:copy("lamp"+str(i),"lamp",pt)
 finish(p)

func show(h,g):
 if begin(g.booth,Rect2(0,0,1000,450),"252344"):build(g)
 if g.booth==0:
  for i in g.toys.size():
   var toy=g.toys[i]
   nodes[i].visible=not toy.gone
   nodes[i].position=Vector3((toy.x-500)/50.,(184.-toy.y)/50.,.0)
   nodes[i].rotation.y=.3*sin(h.time*3.+i)
 elif g.booth==1:
  for i in 16:
   var fish=nodes["fish"+str(i)]
   fish.visible=i<g.fish.size()
   if not fish.visible:continue
   var f=g.fish[i]
   fish.mesh=meshes[f.tint]
   fish.position=Vector3((f.x-500.)/50.,.24,(f.y-225.)/50.)
   fish.rotation.y=(0. if f.speed>0 else PI)+sin(h.time*6.+i)*.19
 else:
  for i in 12:
   var obj=nodes["jet"+str(i)]
   obj.visible=i<g.rockets.size()
   if not obj.visible:continue
   var r=g.rockets[i]
   obj.mesh=meshes[g.PALETTE.find(r.tint)]
   obj.position=Vector3((r.p.x-500.)/50.,(225.-r.p.y)/49.82,0.)
 paint(h)

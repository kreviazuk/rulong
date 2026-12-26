extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/ghost.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const COLORS=["ff9764","84decc","cb9ffe","f4ce66"]
var team
var guests=[]

func build(g):
 ortho(9.,Vector3(0,2.,25.))
 var p=painter()
 for i in 29:
  p.b(i*.742-10.39,.88,-3,.715,8.2,.34,"513451" if i%2 else "613a52")
  p.b(i*.742-10.39,-2.88,.29,.724,.18,9.37,"8f5854")
 for x in [-8.7,-5.72,5.72,8.7]:
  p.b(x,.8,-2.52,.39,8.,.55,"39233c")
  p.b(x,1.,-2.06,.14,1.28,.38,"895445")
  p.oval(x,1.45,-1.7,.33,.58,.32,"ffca70")
  p.tube(x,.91,-1.73,.25,.19,"d88745")
 for y in [-2.48,3.18]:p.b(0,y,-2.34,21,.24,.36,"c98256")
 put("inn",p)
 if g.room==0:
  p.b(0,-.86,-1.45,4.74,3.72,.74,"281c37")
  p.tube(0,.86,-1.45,2.37,.75,"281c37",0,90)
  for i in 21:
   var a=PI*i/20.
   p.b(cos(a)*2.46,.86+sin(a)*2.46,-1.1,.4,.41,.4,"cf8354" if i%2 else "efa565",a*180/PI)
  for x in [-2.46,2.46]:p.b(x,-.88,-1.1,.4,3.52,.42,"d38d58")
  p.tube(0,1.34,-.89,.76,.11,"ffdc7f",0,90)
  p.tube(.32,1.54,-.76,.71,.12,"281c37",0,90)
  for i in 3:p.tube((i-1)*1.41,-.69,-.95,.56,.12,"966452",0,90)
  put("door",p)
 elif g.room==1:
  Art.clockface(p)
  put("face",p,Vector3(0,1.62,0))
  p.b(0,0,0,.12,1.,.09,"f7bb63")
  put("arm",p)
  p.oval(0,0,0,.43,.43,.39,"ffdb79")
  put("weight",p)
  p.oval(0,-.31,-.4,1.46,.57,.1,"ffcb66")
  p.oval(0,-.31,-.22,1.34,.46,.07,"794454")
  put("zone",p)
 elif g.room==2:
  p.b(0,-1.92,0,12.4,.36,1.7,"c37b57")
  put("table",p)
  for i in 5:
   var x=(251.+123*i-500.)/50.
   Art.candle(p)
   put("wax"+str(i),p,Vector3(x,-1.73,.0)).scale=Vector3.ONE*1.98
   p.oval(0,0,0,.28,.46,.28,"ff6d29")
   p.oval(0,-.13,.14,.19,.32,.19,"fff49d")
   put("fire"+str(i),p,Vector3(x,1.11,.0))
 else:
  for i in 4:
   Art.bell(p,COLORS[i])
   put(i,p,Vector3((i-1.5)*2.68,.38,0))
 for i in 3:
  Art.spirit(p,g.GLOW[i])
  put("ghost"+str(i),p)
 Art.spirit(p,"463652")
 put("shade",p)
 team=Family.new()
 guests=[]
 for id in [0,g.friend]:
  var who=team._new_actor(room,{"key":"guest"+str(id),"id":id,"age":24},[0,0,0,0])
  who.scale=1.64
  who.yaw=PI+(.75 if id else -.75)
  guests.append(who)
 finish(p)

func show(h,g):
 if begin(str([g.room,g.friend]),Rect2(0,0,1000,450),"29203b"):build(g)
 team.animation.clock=h.time
 for i in 2:
  var entry=guests[i]
  team._move(entry,{"x":4.+(-3.78 if i==0 else 3.78),"y":2.86,"target":-1,"pose":"play" if g.haunt>0 else "listen"},{},21,.04)
  entry.actor.body.position.y=-2.74
 var saved=g.room>0 and g.found[g.room-1]
 for i in 3:
  var ghost=nodes["ghost"+str(i)]
  ghost.visible=(g.room==0 and g.found[i]) or (saved and g.room==i+1)
  ghost.position=Vector3(0,.48+.17*sin(h.time*2.),2) if saved else Vector3((i-1)*1.41,-.6+.12*sin(h.time*3.+i),-.2)
  ghost.scale=Vector3.ONE*(2.31 if saved else 1.)
  ghost.rotation.y=sin(h.time*2.)*.32
 var lit=-1
 if g.room==1:
  var u=sin(g.angle)
  var root=Vector3(0,1.62,1)
  var delta=Vector3(3.26*u,-2.02+.9*u*u,0)
  nodes.arm.position=root+delta*.5
  nodes.arm.scale.y=delta.length()
  nodes.arm.rotation.z=atan2(delta.x,-delta.y)
  nodes.weight.position=root+delta
  nodes.weight.visible=not saved
  nodes.arm.visible=not saved
 elif g.room==2:
  for i in 5:
   var flame=nodes["fire"+str(i)]
   flame.visible=bool(g.candles&(1<<i))
   flame.rotation.z=.19*sin(h.time*7.+i)
 elif g.room==3:
  if g.replay>0.:
   var pos=(4.7-g.replay-.38)/.85
   if pos>=0 and pos<5 and fposmod(pos,1.)<.72:lit=g.sequence[int(pos)]
  for i in 4:
   nodes[i].scale=Vector3.ONE*(2.06 if lit==i else 1.4)
   nodes[i].rotation.z=.27*sin(h.time*19.) if lit==i else 0.
 nodes.shade.visible=g.haunt>0.
 if nodes.shade.visible:
  nodes.shade.position=Vector3((g.shade.x-500.)/50.,(225.-g.shade.y)/49.84+.34,4.1)
  nodes.shade.scale=Vector3.ONE*(3.4-.43*g.haunt)
 paint(h)
 if g.room==0 and g.count==3:h.btn(401,213,198,58,"Open moon gate","ffce77","3c2947",21)
 if saved:return
 if g.room==1:h.btn(379,281,242,62,"Ring bell   %d / 3"%g.ticks)
 if g.room==2:h.text("Each tap toggles a light and its neighbors",500,102,19,g.GOLD)
 if g.room==3:
  for i in 4:
   h.dot(299+134*i,204,22,"ffefb3" if i==lit else "312442")
   h.text(str(i+1),299+134*i,204,29,"473440" if i==lit else COLORS[i])
  for i in 5:h.dot(412+i*44,106,9,g.GOLD if g.matched>i else "1b1731")
  if g.replay>0.:h.text("Watch the lights",500,328,19,g.GOLD)
  else:h.btn(419,302,162,50,"Replay","704559",g.PALE)
 if g.haunt>0:
  h.box(g.shade.x-79,g.shade.y+72,158,9,"2c1833",4)
  h.box(g.shade.x-79,g.shade.y+72,158*g.haunt/2.4,9,"ff736f",4)

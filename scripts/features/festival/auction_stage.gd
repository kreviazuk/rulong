extends "res://scripts/features/lights/live_stage.gd"
const Toys=preload("res://scripts/features/lights/models/prizes.gd")

func build(g):
 ortho(6.,Vector3(0,3,16))
 var p=painter()
 p.b(0,0,-2.,15,8,.32,"633e3f")
 for i in 27:p.b((i-13)*.438,0,-1.74,.426,8,.1,"926353")
 for y in [2.67,.54,-1.87]:p.b(0,y,-1.48,14,.18,.21,"593742")
 for x in [-1.39,1.51,4.19]:
  p.tube(x,2.57,-.35,.047,.87,"352d45")
  p.tube(x,2.13,-.35,.41,.18,"35465a")
  p.oval(x,2.08,-.35,.26,.17,.26,"ffe588")
 put("warehouse",p)
 for i in 5:
  var k=g.kinds[i]
  var mid=g.BOXES[i]
  var where=Vector3((mid.x-370.5)/64.5,(193.5-mid.y)/63.4,0)
  var trim=["ffd895","edaa55","eab749"][k]
  var wood=["be743e","9c572e","764237"][k]
  p.b(0,0,0,2.31,1.34,1.,wood)
  for j in 5:p.b(j*.46-.92,0,.51,.039,1.24,.04,"694733")
  for side in [-1,1]:
   p.b(0,.61*side,0,2.49,.23,1.14,trim)
   p.b(side*1.03,0,.56,.16,1.36,.146,trim)
   for r in [-1,1]:p.oval(side*1.03,.58*r,.644,.048,.05,.04,"694337")
  p.b(0,0,.58,1.48,.54,.08,"ffefc5")
  if k==2:p.b(0,-.5,.64,.44,.38,.09,"ffcb4f")
  put(i,p,where)
  p.b(0,0,-.42,2.44,1.78,.24,"493341")
  p.b(0,-.65,0,2.53,.46,1.32,wood)
  put("s"+str(i),p,where)
  Toys.item(p,int(g.ids[i]))
  put("p"+str(i),p,where+Vector3.UP*-.36).scale=Vector3.ONE*.95
 finish(p)

func show(h,g):
 if begin("sale",Rect2(0,0,741,387)):build(g)
 for i in 5:
  var revealed=i==g.seen if g.mode=="bid" else g.opened(h,i)
  nodes[i].visible=not revealed
  nodes["s"+str(i)].visible=revealed
  var item=nodes["p"+str(i)]
  item.visible=revealed
  item.rotation.y=.43*sin(h.time*1.97+i)
 paint(h)
 h.box(9,4,227,45,"312e40",10)
 h.text(g.SITES[g.site]+"  ·  Entire lot",122,26,18,"ffefbc")
 for i in 5:
  var pt=g.BOXES[i]
  if not nodes[i].visible:
   var k=int(g.ids[i])
   h.box(pt.x-84,pt.y+19,168,37,"302e45",10)
   h.text(g.NAMES[k]+"  %d"%g.VALUES[k],pt.x,pt.y+37,17,"ffdd77",157)
  else:
   h.text(g.HINT[g.kinds[i]],pt.x,pt.y+6,16,"312e40",88)
   if i==0 and g.seen==-1 and g.mode=="bid":h.text("↓",pt.x,pt.y-69+4*sin(4*h.time),21,"ffda7a")

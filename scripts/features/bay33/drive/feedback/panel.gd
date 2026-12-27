extends RefCounted

const Words=preload("zh.tres")
const Rules=preload("../rules/drive.gd")
const SEA=Color("102f3fe8")
const RIM=Color("fff4d946")
const TEAL=Color("087b78ee")
const WARN=Color("ff9973")
const GLASS=Color("123849b8")

func _line(g,text):
 return Words.get_meta("zh").get(text,text) if g.language.chinese else text

func areas(g,m):
 var l=g.margin
 var r=g.view.x-l
 var cx=g.view.x*.5
 var y=g.view.y-101.
 if m.service!="":return {"cancel":Rect2(cx+85,y+17,113,52)}
 var a={
  "park":Rect2(r-122,15,122,46),
  "camera":Rect2(r-220,15,90,46),
  "recover":Rect2(r-321,15,93,46),
  "left":Rect2(l,y,89,82),"right":Rect2(l+96,y,89,82),
  "go":Rect2(r-94,y,94,82),"brake":Rect2(r-196,y,95,82),
  "shift":Rect2(r-280,y,77,82)
 }
 if m.rules.docked:
  a.fuel=Rect2(cx-165,y+7,139,68)
  a.wash=Rect2(cx-18,y+7,139,68)
 elif m.assist.active or m.assist.available(g.venues.coast,m):
  a.assist=Rect2(l,y-57,151,47)
 return a

func _instruction(f,m):
 var r=m.rules
 if m.delay>0.:return m.hint
 if r.docked:
  if r.gear>0:return "Ready to go"
  return "Shift to D to leave" if r.progress==7 else "Parked"
 if r.fuel<=0.:return "Empty tank"
 if m.assist.active:
  if r.gear<0:return "Hold GO to reverse"
  if f.point.y< -61. and absf(m.speed)<.01:return "Stop and shift to R"
  return "Hold GO to line up"
 if r.gear<0:
  if r.inside(f.point,f.heading):
   return "Brake now" if absf(m.speed)>.01 else "Go past the bay first"
  if r.aligned(f.point,f.heading):return "Reverse slowly"
  return "Straighten up" if f.point.distance_to(Rules.BAY)<8. else "Check your mirrors"
 if r.aligned(f.point,f.heading):return "Stop and shift to R"
 if f.point.x>=7. or absf(f.heading)>.85:return "Service bay"
 if f.point.y< -65.:return "Service bay"
 if f.point.y< -46.:return "Pass the bay slowly" if f.point.x>4. else "Use the right lane"
 if f.point.y< -31.:return "Use the right lane"
 if f.point.y< -15.:return "Keep right after the lights"
 return "North on Coast Avenue"

func _direction(g,center,f):
 var delta=Rules.BAY-f.point
 var yaw=Rules.Roads.forward(f.heading).angle_to(delta)
 var dir=Vector2.UP.rotated(yaw)
 var side=dir.orthogonal()
 var tip=center+dir*12.
 var end=center-dir*8.
 g.ui.draw_colored_polygon(PackedVector2Array([tip,end+side*8.,center-dir*4.,end-side*8.]),g.GOLD)

func _route(g,f,m,a):
 var l=g.margin
 var left=l+198.
 var right=a.park.position.x-204.
 var center=(left+right)*.5
 var width=minf(380.,right-left)
 if width<254.:
  center=g.view.x*.5
  width=278.
 var y=91. if right-left<254. else 38.
 var on_site=m.rules.docked
 var text=_instruction(f,m)
 var alert=text in ["Red light","Pedestrians","Traffic","Obstacle","Curb","Bollard","Pump","Empty tank","Not enough cash","Save failed","Brake now"]
 var ink=WARN if alert else g.MINT
 g.card(Rect2(center-width*.5,y-23,width,46),SEA,23,2,RIM)
 if on_site:
  g.raw_txt(_line(g,text),center-32,y-1,17,ink,1,width-98.)
  g.raw_txt("$%d"%g.s.cash,center+width*.5-43,y-1,17,g.GOLD,1,72.)
 else:
  _direction(g,Vector2(center-width*.5+25,y),f)
  g.raw_txt(_line(g,text),center-11,y-1,17,ink,1,width-116.)
  g.raw_txt("%.0f m"%f.point.distance_to(Rules.BAY),center+width*.5-38,y-1,16,g.GOLD,1,59.)
 # Show the actual junction state, independent of the warning text.
 var gap=f.point.y-Rules.Roads.CROSSING
 if absf(f.point.x)<6.5 and absf(gap)<15. and gap*cos(f.heading)*m.rules.gear>=-2.:
  var aspect=f.stage.traffic.junction.light()
  g.card(Rect2(center-42,y+29,84,26),SEA,13,1)
  for i in 3:
   var c=[Color("66ebbd"),g.GOLD,WARN][i] if i==aspect else Color("456170")
   g.ui.draw_circle(Vector2(center+21*(1-i),y+42),6.,c,true,-1.,true)

func _instruments(g,f,m):
 var x=g.margin
 g.card(Rect2(x,15,184,46),SEA,23,2,RIM)
 g.txt(f.stage.district.name_at(f.point),x+67,37,16,g.WHITE,1,109)
 g.raw_txt(g.sim.time_label(),x+147,37,15,g.GOLD,1,51)
 if m.service!="":return
 var cx=g.view.x*.5-22.
 var y=g.view.y-50.
 if m.rules.docked:
  cx=x+85.
  y=101.
  g.card(Rect2(x,y-31,170,62),SEA,17,2,RIM)
 else:
  if m.rules.gear<0:
   cx=x+117.
   y=103.
  g.card(Rect2(cx-117,y-31,234,62),SEA,23,2,RIM)
  g.raw_txt("%02d"%roundi(absf(m.speed)*3.6),cx-75,y-3,29,g.WHITE,1,47)
  g.raw_txt("km/h",cx-33,y-1,14,g.MINT,1,42)
  cx+=49.
 var fuel=m.rules.fuel
 var color=WARN if fuel<=15. else g.MINT
 # Match the pump silhouette on the service station sign.
 var base=Vector2(cx-53.,y-9.)
 g.ui.draw_rect(Rect2(base-Vector2(5.,7.),Vector2(9.,14.)),color)
 g.ui.draw_rect(Rect2(base-Vector2(3.,5.),Vector2(5.,4.)),SEA)
 g.ui.draw_line(base+Vector2(-7.,7.),base+Vector2(6.,7.),color,2.)
 g.ui.draw_polyline(PackedVector2Array([base+Vector2(3.,1.),base+Vector2(7.,1.),base+Vector2(7.,-4.),base+Vector2(5.,-6.)]),color,1.5,true)
 # Petrol gauge uses nine fixed segments to stay legible at low resolution.
 g.raw_txt("%.0f%%"%fuel,cx-23,y-10,16,color,1,48)
 g.raw_txt("%.0f m"%m.metres,cx+26,y-10,14,g.WHITE,1,56)
 for i in 9:
  g.card(Rect2(cx-44.+i*10.,y+7,8,9),color if fuel>i*100./9. else Color("476676"),2,0)
 if not m.rules.docked and m.clearance<3.2:
  var close=m.clearance<1.1
  var box=Rect2(x,143. if m.rules.gear<0 else 73.,166,33)
  g.card(box,SEA,16,1,RIM)
  g.raw_txt(_line(g,"Watch the gap")+"  %.1f m"%m.clearance,box.get_center().x,box.get_center().y-1.,15,WARN if close else g.GOLD,1,149)

# Project the rear tyre paths onto the asphalt through the existing camera.
# Drawing in canvas space avoids another viewport and depth flicker at night.
func _guide(g,f,m):
 if m.rules.docked or m.rules.gear>0:return
 var stage=f.stage
 var cam=stage.cam
 var size=Vector2(stage.viewport.size)
 var axis=Rules.Roads.forward(f.heading)
 var normal=Rules.Roads.right(f.heading)
 var curve=m.steer*(1.72+.15*m.grip)/4.8*(.82 if stage.rain else 1.)
 for side in [-1.,1.]:
  var last=null
  for step in 17:
   var d=step*.25
   var turn=curve*d
   var p=f.point-axis.rotated(-turn*.5)*d
   p-=axis.rotated(-turn)*Rules.Roads.LENGTH
   p+=normal.rotated(-turn)*Rules.Roads.WIDTH*side
   var pixel=cam.unproject_position(Vector3(p.x,.08,p.y))*g.view/size
   if last!=null:
    var color=WARN if d<=1. else (g.GOLD if d<=2. else g.MINT)
    g.ui.draw_line(last,pixel,Color("192e3c99"),5.,true)
    g.ui.draw_line(last,pixel,color,2.5,true)
   last=pixel

func _button(g,m,key,box):
 var center=box.get_center()
 var x=center.x
 var y=center.y-1.
 var on=(key=="go" and m.throttle) or (key=="brake" and m.brake) or (key=="assist" and m.assist.active)
 on=on or (key=="left" and m.steer<-.2) or (key=="right" and m.steer>.2)
 var bg=TEAL if key in ["go","fuel","wash"] else SEA
 if key in ["left","right","brake"]:bg=GLASS
 if key=="park" or on:bg=g.GOLD
 var ink=g.INK if bg==g.GOLD else g.WHITE
 g.card(box,bg,21,2,RIM)
 if key in ["left","right"]:
  var v=Vector2(-1. if key=="left" else 1.,0.)
  var tip=center+v*7.
  for side in [-1.,1.]:g.ui.draw_line(tip,center-v*8.+Vector2(0.,side*14.),ink,5.,true)
 elif key=="shift":
  g.raw_txt("R" if m.rules.gear<0 else "D",x,y-9,26,WARN if m.rules.gear<0 else g.GOLD,1,60)
  g.raw_txt(_line(g,"Shift"),x,y+17,14,g.MINT,1,62)
 elif key in ["fuel","wash"]:
  var label="Fill up" if key=="fuel" else "Car wash"
  var done=m.rules.fuel>=100. if key=="fuel" else m.rules.dirt<=0.
  g.raw_txt(label,x,y-11,18,g.WHITE,1,123)
  var price="$%d"%Rules.FEES[key] if not done else "OK"
  if g.language.chinese:price=_line(g,label)+"  "+price
  g.raw_txt(price,x,y+13,16,g.GOLD if not done else g.MINT,1,121)
 else:
  var labels={"park":"Park & walk","recover":"Recover","go":"GO","brake":"BRAKE","cancel":"Cancel",
   "camera":"Reverse" if m.rules.gear<0 and m.camera!=2 else m.VIEWS[m.camera],
   "assist":"Assisting" if m.assist.active else "Bay assist"}
  if m.rules.docked:labels.camera=["Bay view","Pump view","High"][m.camera]
  g.raw_txt(_line(g,labels[key]),x,y,20 if key in ["brake","go"] else 16,ink,1,box.size.x-14)
 g.hit(box,("screen/coast/" if key in ["park","camera"] else "drive:")+key)

func draw(g,f,m):
 var a=areas(g,m)
 if m.service!="":
  var x=g.view.x*.5-61.
  var y=g.view.y-58.
  var title="Filling up" if m.service=="fuel" else "Washing"
  g.card(Rect2(x-139,y-26,278,52),SEA,22,2,RIM)
  g.raw_txt(_line(g,title)+"   %d%%"%roundi(m.ratio*100.),x,y-7,17,g.WHITE,1,230)
  g.bar(x-109,y+8,218,m.ratio,g.MINT)
 else:
  _guide(g,f,m)
  _route(g,f,m,a)
 _instruments(g,f,m)
 for key in a:_button(g,m,key,a[key])

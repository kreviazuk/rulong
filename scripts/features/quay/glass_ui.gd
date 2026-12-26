extends RefCounted

const Art=preload("res://scripts/features/quay/glass_art.gd")
const SHAPES=["Globe","Pear","Bell"]
const COLORS=["Lagoon","Amber","Rose","Iris"]
const BASES=["Brass","Walnut"]
const WOOD=["da8e31","884530"]
const CUSTOMERS=[[1,"Mia"],[3,"Kai"],[10,"Rosa"],[15,"Ben"],[5,"Louis"],[4,"Olivia"]]
const CREAM="fff4d9"
const INK="183e48"
const MINT="96efce"
const HONEY="ffcd65"
const MAIN=Rect2(767,354,202,58)
const SECOND=Rect2(767,282,202,54)
const HOLD=Rect2(765,308,206,90)
const KNOB=Rect2(751,311,63,84)
const CENTER=Rect2(233,0,510,450)
const CX=868

func _swatch(i):
 return Rect2(761+i%2*112,77+int(i/2)*74,102,66)

func _base(i):
 return Rect2(761+i*112,246,102,55)

func hit(g,p):
 if g.done:return ""
 if CENTER.has_point(p) and (g.review or g.phase in ["intro","finish","preview"]):return "turn"
 match g.phase:
  "intro":
   if MAIN.has_point(p):return "start"
  "heat","blow","shape":
   if g.review:
    if MAIN.has_point(p):return "next"
    if g.retry_left and SECOND.has_point(p):return "retry"
   elif g.phase=="shape":
    if KNOB.has_point(p):return "slide"
   elif HOLD.has_point(p):return "hold"
  "finish":
   for i in 4:
    if _swatch(i).has_point(p):return "color"+str(i)
   for i in 2:
    if _base(i).has_point(p):return "base"+str(i)
   if g.color_id>=0 and g.base_id>=0 and MAIN.has_point(p):return "light"
  "preview":
   if g.can_deliver() and MAIN.has_point(p):return "deliver"
   if SECOND.has_point(p):return "edit"
 return ""

func draw(h,g):
 _ticket(h,g)
 h.box(751,22,239,414,"15223444",23)
 h.box(747,17,239,414,"143844f5",23)
 h.box(766,18,201,2,"ffffff37",1)
 match g.phase:
  "intro":_lesson(h,g)
  "finish":_finish(h,g)
  "preview","done":_result(h,g)
  _:_work(h,g)
 if hit(g,Vector2(500,220))=="turn":
  h.box(366,396,268,42,"102e39de",21)
  for direction in [-1,1]:
   var x=500+direction*105
   h.line(x-10,417,x+10,417,MINT,2.5)
   for s in [-1,1]:h.line(x+direction*11,417,x+direction*4,417+s*6,MINT,2.5)
  h.text("Drag to turn",500,417,18,CREAM,160)

func _button(h,g,rect,action,label,active=true,main=true):
 var bg=HONEY if main else "39606a"
 var fg=INK if main else CREAM
 if not active:
  bg="2b4a54"
  fg="b9cccb"
 var down=g.pressed==action
 if down:bg=MINT if main else "53777d"
 h.btn(rect.position.x,rect.position.y+(3 if down else 0),rect.size.x,rect.size.y,label,bg,fg,21 if main else 18)

func _mark(h,x,y,ok):
 h.dot(x,y,10,"167965" if ok else "bb4936")
 if ok:
  h.line(x-5,y-1,x-1,y+4,CREAM,2.5)
  h.line(x-1,y+4,x+5,y-4,CREAM,2.5)
 else:
  h.line(x-4,y-4,x+4,y+4,CREAM,2.5)
  h.line(x-4,y+4,x+4,y-4,CREAM,2.5)

func _ticket(h,g):
 var customer=CUSTOMERS[g.order_id%CUSTOMERS.size()]
 h.box(22,46,206,355,"271c1a4d",20)
 h.box(18,40,206,355,CREAM,20)
 h.box(22,44,198,347,"ebc787",17)
 h.box(24,46,194,343,CREAM,15)
 h.box(89,33,64,17,"b87139",7)
 h.box(92,31,58,14,HONEY,6)
 h.box(102,33,38,3,"fff0b2",2)
 h.dot(59,84,25,"f4d399")
 h.face(customer[0],59,83,50)
 h.text(customer[1]+"'s order",147,84,21,INK,120)
 for i in 15:h.box(36+i*11.6,116,7,2,"d6b787")
 _sample(h,g)
 h.text(SHAPES[g.shape_id]+" lamp",121,271,22,INK,172)
 h.box(36,291,170,1,"ddc99c")
 for i in 2:
  var y=318+i*41
  var choice=g.color_id if not i else g.base_id
  var target=g.want_color if not i else g.want_base
  if not i:
   h.dot(56,y,13,"c8ac7b")
   h.dot(56,y,11,Art.TINTS[target])
   h.oval(52,y-4,3,2,"ffffffcf")
  else:_foot(h,56,y,WOOD[target])
  h.text(COLORS[target] if not i else BASES[target],124,y,20,INK,96)
  if choice>=0:_mark(h,191,y,choice==target)

func _foot(h,x,y,c):
 h.box(x-9,y-9,18,6,c,3)
 h.box(x-14,y-4,28,10,c,4)
 h.box(x-15,y+4,30,4,"593c2b",2)
 h.box(x-10,y-3,20,2,"ffdf96",1)

# Draw the order from the very same profile as the 3D glass.
func _sample(h,g):
 var x=121
 h.oval(x,243,42,6,"e9cf97")
 h.dot(x,185,58,"fae9be")
 h.dot(x,138,8,"a56f36")
 h.dot(x,138,5,"fae9be")
 h.box(x-10,143,20,6,"a56f36",3)
 var profile=Art.PROFILES[g.shape_id]
 var tint=Art.TINTS[g.want_color]
 var path=[]
 for i in 11:
  var v=Vector2(profile[i]*36.,0.)
  var p=Vector2(x,229-i*8.2)
  path.push_front(p-v)
  path.push_back(p+v)
 h.poly(path,tint.darkened(.18))
 for i in path.size():path[i]=Vector2(x,185)+(path[i]-Vector2(x,185))*Vector2(.89,.92)
 h.poly(path,tint)
 h.oval(x-16,184,4,10,"ffffffe0")
 h.dot(x-12,170,3,"ffffffcd")
 var star=[]
 for i in 8:
  star.append(Vector2(x+12,204)+Vector2.from_angle(PI*i/4.)*(3.5 if i%2 else 10.))
 h.poly(star,"ffdf83")
 _foot(h,x,235,WOOD[g.want_base])

func _lesson(h,g):
 h.text("Glass Studio",CX,58,26,CREAM,208)
 h.text("Beginner",CX,92,18,MINT,175)
 var steps=["Heat the glass","Blow a bubble","Shape the neck","Color and light"]
 for i in 4:
  var y=137+i*45
  if i<3:h.box(787,y,2,45,"48706f")
  h.dot(788,y,15,"35636b")
  h.text(i+1,788,y,17,HONEY)
  h.text(steps[i],890,y,18,CREAM,153)
 h.text("One retry per lamp",CX,320,17,MINT,202)
 _button(h,g,MAIN,"start","Start order")

func _work(h,g):
 var r=g.rules
 var step=r.STEPS.find(g.phase)
 var shaping=g.phase=="shape"
 var active=g.pressed in ["hold","slide"]
 for i in 3:
  h.box(773+i*65,42,59,5,HONEY if i==step else (MINT if i<step else "41616a"),2)
 h.text(["Heat the glass","Blow a bubble","Shape the neck"][step],CX,80,24,CREAM,207)
 var tip="Release in the green."
 if shaping:tip="Match both green bars."
 h.text(r.hint if g.review else tip,CX,120,18,MINT if not g.review or r.quality==100 else HONEY,210)
 h.text(["Heat","Air","Pinch"][step]+"   %d%%"%roundi(r.value*100),CX,161,18,CREAM,200)
 var y=191
 var mark=780+180*r.target
 var radius=180*r.tolerance
 var x=780+180*r.value
 h.box(780,y-7,180,14,"0a2532",6)
 h.box(780,y-7,x-780,14,["e77444","4daabf","b88acf"][step],6)
 h.box(mark-radius,y-12,radius*2,24,"26b788",4)
 h.line(mark,y-16,mark,y+16,MINT,2)
 h.dot(x,y,11,INK)
 h.dot(x,y,9,CREAM)
 h.dot(x,y,5,"18a380" if r.in_band() else "e78842")
 if g.review:
  h.text("Quality   %d / 100"%r.quality,CX,242,20,CREAM,205)
  _button(h,g,SECOND,"retry","Retry this step" if g.retry_left else "Retry used",g.retry_left,false)
  _button(h,g,MAIN,"next",["Blow next","Shape next","Choose a color"][step])
  return
 if active:
  h.text("Release now!" if r.quality==100 else r.hint,CX,233,20,HONEY,210)
 else:
  h.text("Aim for   %d%%"%roundi(100*r.target),CX,233,17,CREAM,190)
 if shaping:
  _slide(h,g)
 else:
  var note="Watch the glass grow" if step==1 else "Watch the glass glow"
  if active:note="Slide off to cancel"
  h.text(note,CX,278,17,MINT,199)
  var label="Hold to heat" if step==0 else "Hold to blow"
  if active:label="Heating..." if step==0 else "Blowing..."
  if active and (r.in_band() or r.value>r.target):label="Release to review"
  _button(h,g,HOLD,"hold",label)

func _slide(h,g):
 var pace=g.held/g.rules.ideal_seconds()
 h.text("Pace",CX,266,15,CREAM)
 h.box(780,283,180,7,"081f2c",3)
 var span=90*g.rules.PACE_MARGIN
 h.box(870-span,280,span*2.,13,"26b788",3)
 h.dot(780+minf(1.,pace*.5)*180,286,6,CREAM)
 var knob=780+180*g.drag
 h.box(757,330,222,46,"092a34",22)
 h.line(780,353,955,353,"55767e",3)
 for i in 3:
  for s in [-1,1]:h.line(840+i*19,353+s*8,848+i*19,353,"c2ebdf",3)
 h.dot(780+180*g.rules.target,353,12,MINT)
 h.dot(knob,355,26,"13222e")
 h.dot(knob,353,25,HONEY)
 for i in [-1,0,1]:h.box(knob-1+i*7,344,3,18,INK,1)
 h.text("Slide right, then let go",CX,402,16,CREAM,206)

func _finish(h,g):
 h.text("Choose a color",CX,49,23,CREAM,204)
 for i in 4:
  var pos=_swatch(i).position
  var selected=i==g.color_id
  var fg=INK if selected else CREAM
  h.box(pos.x,pos.y,102,66,HONEY if selected else "365c66",13)
  h.dot(pos.x+51,pos.y+20,15,CREAM)
  h.dot(pos.x+51,pos.y+20,13,Art.TINTS[i])
  h.oval(pos.x+47,pos.y+15,4,2.5,"ffffffcc")
  h.text(COLORS[i],pos.x+51,pos.y+49,17,fg,96)
 h.text("Choose a base",CX,231,18,CREAM,205)
 for i in 2:
  var pos=_base(i).position
  var selected=i==g.base_id
  h.box(pos.x,pos.y,102,55,HONEY if selected else "365c66",13)
  _foot(h,pos.x+51,pos.y+16,WOOD[i])
  h.text(BASES[i],pos.x+51,pos.y+39,16,INK if selected else CREAM,96)
 var ready=g.color_id>=0 and g.base_id>=0
 var match_order=g.color_id==g.want_color and g.base_id==g.want_base
 var tip="Pick both to continue"
 if ready:tip="Finish matched" if match_order else "Check the order"
 h.text(tip,CX,326,17,MINT if match_order else HONEY,211)
 _button(h,g,MAIN,"light","Light it up",ready)

func _result(h,g):
 h.text("Delivered!" if g.done else "Your lamp",CX,60,26,CREAM,208)
 var color_ok=g.color_id==g.want_color
 var base_ok=g.base_id==g.want_base
 var points=g.rules.points(color_ok,base_ok)
 h.text("%d / 1000"%points,CX,111,30,HONEY,200)
 h.box(773,142,190,1,"45717b")
 var craft=g.rules.points(false,false)
 h.text("Craft    %d / 750"%craft,CX,169,18,CREAM,200)
 h.text("Finish    %d / 250"%(points-craft),CX,202,18,CREAM,200)
 var msg="Order matched" if points==1000 else "Finish matched"
 if not color_ok and not base_ok:msg="Color and base differ"
 elif not color_ok:msg="Color differs"
 elif not base_ok:msg="Base differs"
 h.text(msg,CX,246,18,MINT if color_ok and base_ok else HONEY,209)
 if not g.done:
  _button(h,g,SECOND,"edit","Change finish",true,false)
  _button(h,g,MAIN,"deliver","Deliver" if g.can_deliver() else "Lighting...",g.can_deliver())

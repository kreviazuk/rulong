extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

const Words=preload("words.tres")
# Zones also expose the physical layout for the host's safe-area tests.
# Only buttons actually visible on this frame can capture a touch.
var zones={}
var active_zones={}
var _field=Rect2()
var _pad=20.
var _radio=[]
var _current=""
var _event=""
var _time=0.
var _seen=0

static func entry_label(chinese)->String:
 return Words.line("Flight school",chinese)

func reset():
 zones.clear()
 active_zones.clear()
 _current=""
 _event=""
 _time=0.
 _seen=0
 _radio.clear()

func layout(field,margin,s):
 _layout(field,margin,s)
 active_zones=zones.duplicate()
 if not s.approach:active_zones.erase("go")
 if not s.grounded:active_zones.erase("brake")

func _layout(field,margin,s):
 _field=field
 _pad=maxf(18.,margin)
 var right=field.end.x-_pad
 var bottom=field.end.y-22.
 zones.clear()
 if s.help:
  zones.help=Rect2(field.get_center()+Vector2(-88,151),Vector2(176,44))
  zones.language=Rect2(field.get_center()+Vector2(235,-188),Vector2(64,42))
  return
 zones.exit=Rect2(_pad,14,46,44)
 zones.help=Rect2(right-44,14,44,44)
 zones.language=Rect2(right-110,14,60,44)
 if s.phase in ["parked","retry"]:
  zones.reset=Rect2(field.get_center()+Vector2(-158,64),Vector2(151,45))
  zones.exit=Rect2(field.get_center()+Vector2(7,64),Vector2(151,45))
  return
 zones.camera=Rect2(right-205,14,89,44)
 zones.guide=Rect2(right-296,14,85,44)
 zones.reset=Rect2(right-89,67,89,40)
 zones.stick=Rect2(_pad+6,bottom-138,138,138)
 zones.throttle=Rect2(right-64,bottom-155,64,144)
 zones.brake=Rect2(right-161,bottom-47,85,47)
 zones.go=Rect2(right-174,bottom-103,98,47)

const FONT=preload("res://assets/maple.ttf")
const INK=Color("102f3b")
const GLASS=Color("102f3bdc")
const FOAM=Color("fff8e7")
const GREEN=Color("86efd0")
const YELLOW=Color("ffca52")
const ALERT=Color("ff9168")
const EDGE=Color("fff8e744")
const RADIO={
 "taxi":"Taxi to the runway. Slide the throttle up.",
 "roll":"Full power. Raise the nose at 11 m/s.",
 "climb":"Climb straight ahead. Ease back to 50%.",
 "tower":"Turn right. Fly over the lighthouse.",
 "bridge":"Fly over the bridge above 32 m.",
 "base":"Turn north. Hold 38 m over the bridge.",
 "downwind":"Fly south past the island.",
 "final":"Follow the diamond to the glide path.",
 "occupied":"Hold position. Runway occupied.",
 "rotate":"Rotate now. Push the stick up.",
 "stall":"Stall. Add power and level the wings.",
 "boundary":"Turn back now. Stay inside the bay.",
 "terrain":"Terrain ahead. Pull up!",
 "fast":"Reduce power to 50%.",
 "slow":"Add power. Aim for 12 m/s.",
 "steep":"Raise the nose. Slow your descent.",
 "align":"Line up with the runway.",
 "assist":"Glide path captured. Release the stick.",
 "go_around":"Go around. Full power, climb straight ahead.",
 "ceiling":"Level off. Maximum altitude 90 m.",
 "brake":"Touchdown. Hold the brake.",
 "landed":"Touchdown. Hold the brake.",
 "parked":"Welcome back to Bay Airport."}
const FAILURES={"off_strip":"Off the runway","overrun":"Past the end of the runway","short":"Landed short",
 "hard":"Hard landing","fast":"Too fast on touchdown","slow":"Too slow on touchdown","heading":"Heading off the centerline",
 "terrain":"Too close to terrain","bank":"Wings tilted on touchdown","boundary":"Outside the bay","occupied":"Runway occupied"}
const GOALS={"taxi":"Taxi","roll":"Runway","climb":"Climb","tower":"Lighthouse","bridge":"Bridge",
 "base":"Turn north","downwind":"Downwind","final":"Final","landed":"Touchdown"}
const CAUTION=["boundary","terrain","stall","fast","slow","steep","occupied","ceiling"]
var _styles={}
var _zh=false
var _ui:Control
var _nav=preload("instruments.gd").new()

func update(s,dt):
 _time=maxf(0.,_time-dt)
 if s.seen!=_seen:
  _event="Lighthouse passed. Head south." if (s.seen^_seen)==1 else "Bridge passed. Turn right for the runway."
  _time=2.2
  _seen=s.seen
 var next=RADIO.get(s.goal,"")
 if s.goal=="tower" and absf(s.heading)>1.85:next="Climb to 38 m. Fly over the lighthouse."
 if s.goal=="bridge" and s.position.y<32.:next="Climb to 38 m before crossing the bridge."
 if not s.guided and s.phase=="air":next=""
 if _time>0. and s.guided:next=_event
 if RADIO.has(s.warning):next=RADIO[s.warning]
 if s.warning=="assist" and s.go_arounds==0 and s.position.z>30. and s.position.z<74.:
  next="Try a go-around or hold steady to land."
 if s.blocked and s.grounded:next=RADIO.occupied
 if next==_current:return
 _current=next
 if next!="":
  _radio.push_front(next)
  if _radio.size()>2:_radio.pop_back()

func _box(box,bg,r=14,edge=EDGE):
 var key=[bg,r,edge]
 if not _styles.has(key):
  var style=StyleBoxFlat.new()
  style.bg_color=bg
  style.set_corner_radius_all(r)
  style.corner_detail=8
  style.border_color=edge
  style.set_border_width_all(1)
  style.shadow_color=Color("021d262a")
  style.shadow_size=2
  style.shadow_offset=Vector2(0,2)
  _styles[key]=style
 _ui.draw_style_box(_styles[key],box)

func _t(value):
 return Words.line(value,_zh)

func _text(value,center,size=16,tint=FOAM,width=480.):
 var len=FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if len>width:
  size=maxi(10,floori(size*width/len))
  len=FONT.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var pos=center+Vector2(-len*.5,(FONT.get_ascent(size)-FONT.get_descent(size))*.5)
 _ui.draw_string(FONT,pos.round(),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func _button(id,label,fill=GLASS,size=15):
 var rect=zones[id]
 _box(rect,fill,15)
 _text(_t(label),rect.get_center(),size,INK if fill in [YELLOW,GREEN,FOAM,ALERT] else FOAM,rect.size.x-12.)

func _language():
 _button("language","EN" if _zh else Learner.data.language)

func _readout(center,title,value,tint=FOAM):
 _text(_t(title),center-Vector2(0,10),11,GREEN,62.)
 _text(value,center+Vector2(0,7),16,tint,64.)

func _header(s):
 var back=zones.exit
 _box(back,GLASS,15)
 var x=back.get_center()
 _ui.draw_polyline(PackedVector2Array([x+Vector2(4,-8),x+Vector2(-5,0),x+Vector2(4,8)]),FOAM,3.,true)
 var box=Rect2(back.end.x+6,14,275,44)
 _box(box,GLASS)
 var start=box.position+Vector2(37,22)
 _readout(start,"Speed","%.1f m/s"%s.speed,ALERT if s.warning in ["fast","slow","stall"] else FOAM)
 _readout(start+Vector2(67,0),"Height","%.1f m"%maxf(0.,s.position.y-.184))
 _readout(start+Vector2(133,0),"Heading","%03d°"%posmod(roundi(rad_to_deg(s.heading)),360))
 _readout(start+Vector2(200,0),"Wind","%+.1f m/s"%s.wind)
 _button("help","?",GLASS,21)
 _language()
 _button("guide","Guide on" if s.guided else "Guide off",GREEN if s.guided else GLASS)
 _button("camera","Chase" if s.cockpit else "Cockpit")
 _button("reset","Reset")
 var name=_t(GOALS.get(s.goal,"Runway"))
 if s.phase=="air":
  var dist=Vector2(s.position.x-s.target.x,s.position.z-s.target.z).length()
  name=("%s   %d m"%[name,roundi(dist)]) if s.guided or s.approach else _t("Free flight")
 elif s.blocked:name=_t("Runway occupied")+"   %d"%ceili(s.hold)
 var limit=zones.guide.position.x-box.end.x-16.
 var span=minf(limit,maxf(152.,FONT.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+64.))
 var mid=Vector2((box.end.x+zones.guide.position.x)*.5,36)
 _box(Rect2(mid-Vector2(span*.5,22),Vector2(span,44)),GLASS)
 _text(name,mid-Vector2(13,0),16,YELLOW,span-52.)
 for i in 2:
  var dot=mid+Vector2(span*.5-30+i*14,0)
  _ui.draw_circle(dot,4.5,GREEN if s.seen&(1<<i) else EDGE,true,-1,true)
  _ui.draw_circle(dot,4.5,FOAM,false,1.,true)

func _stick(s):
 var c=zones.stick.get_center()
 _ui.draw_circle(c,69,Color("102f3b82"),true,-1,true)
 _ui.draw_circle(c,68,Color("fff8e7bb"),false,1.7,true)
 for i in 4:
  var dir=Vector2.UP.rotated(i*PI*.5)
  var p=c+dir*57.
  var arm=dir.orthogonal()*6.
  _ui.draw_polyline(PackedVector2Array([p+arm-dir*5,p,p-arm-dir*5]),FOAM,2.,true)
 _text(_t("Up"),c-Vector2(0,40),12)
 _text(_t("Down"),c+Vector2(0,40),12)
 var handle=c+s.stick*Vector2(46,-46)
 _ui.draw_circle(handle+Vector2(0,3),24,Color("0a223657"),true,-1,true)
 _ui.draw_circle(handle,24,FOAM,true,-1,true)
 _ui.draw_circle(handle,19,YELLOW,true,-1,true)
 _ui.draw_circle(handle,5,FOAM,true,-1,true)
 var slide=zones.throttle
 _box(slide.grow_individual(0,50,0,12),GLASS,21)
 var cx=slide.get_center().x
 _text(_t("Power"),Vector2(cx,slide.position.y-37),12,GREEN,56.)
 _text("%d%%"%roundi(s.throttle*100),Vector2(cx,slide.position.y-22),16,FOAM,56.)
 var a=Vector2(cx,slide.position.y)
 var b=Vector2(cx,slide.end.y)
 var lever=b.lerp(a,s.throttle)
 _ui.draw_line(a,b,EDGE,7.,true)
 _ui.draw_line(b,lever,YELLOW,7.,true)
 for i in 11:
  var pos=a.lerp(b,.1*i)
  _ui.draw_line(pos-Vector2(19,0),pos-Vector2(9 if i%5==0 else 14,0),GREEN if i==5 else FOAM,1.5,true)
 _box(Rect2(lever-Vector2(24,9),Vector2(48,18)),YELLOW,7,FOAM)
 _ui.draw_line(lever-Vector2(12,0),lever+Vector2(12,0),INK,2.,true)
 if s.grounded:_button("brake","Brake",ALERT if s.brake or s.phase=="landed" else GLASS)
 if s.approach:_button("go","Go around",YELLOW)

func _caption(s):
 if _current=="":return
 var h=56 if _zh else 40
 var c=Vector2(_field.get_center().x,66+h*.5)
 var w=clampf(FONT.get_string_size(_current,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+64.,290.,445.)
 _box(Rect2(c-Vector2(w,h)*.5,Vector2(w,h)),GLASS,17)
 var colour=ALERT if s.warning in CAUTION or s.blocked else GREEN
 for i in 5:
  var base=c+Vector2(15-w*.5+i*3,0)
  var d=Vector2(0,[2,5,9,6,3][i])
  _ui.draw_line(base-d,base+d,colour,2.,true)
 _text(_current,c+Vector2(10,-10 if _zh else 0),17,FOAM,w-53.)
 if _zh:_text(_t(_current),c+Vector2(10,11),15,colour,w-53.)

func _notes():
 var c=_field.get_center()
 _ui.draw_rect(_field,Color("031a2a7d"))
 _box(Rect2(c-Vector2(322,209),Vector2(644,418)),INK,24)
 _language()
 _text(_t("Flight notes"),c-Vector2(0,166),23,YELLOW)
 var lines=[
  ["Taxi and lift off","Move the lever up. At 11 m/s, push the stick up.","Up and down control pitch. Steer left or right."],
  ["Circuit","Hold 38 m over both sights. Turn right at the bridge.","Go around on final to fly another circuit."],
  ["Return","Face north at 50% power. Follow the diamond.","With guidance, release the stick when aligned."]]
 for i in 3:
  var row=c+Vector2(0,-119+i*51)
  _text(_t(lines[i][0]),row-Vector2(225,0),16,GREEN,139.)
  for j in 2:_text(_t(lines[i][j+1]),row+Vector2(68,-10+j*20),15,FOAM,433.)
 _ui.draw_line(c+Vector2(-285,10),c+Vector2(285,10),EDGE)
 _text(_t("W / S   Power     5   Half power     Arrows   Steer"),c+Vector2(0,25),15,YELLOW)
 _text(_t("G  Go around     Space  Brake     R  Reset"),c+Vector2(0,46),15)
 _text(_t("C  Camera      H  Guide      L  Language"),c+Vector2(0,67),15)
 _text(_t("F1  Flight notes      Esc  Return to airport"),c+Vector2(0,88),15)
 for i in mini(2,_radio.size()):
  var text=_radio[i]+"   "+Words.line(_radio[i],true)
  _text(text,c+Vector2(0,110+20*i),14,GREEN,596.)
 _button("help","Resume flight",YELLOW,17)

func _result(s):
 var ok=s.phase=="parked"
 var c=_field.get_center()
 _ui.draw_rect(_field,Color("00152d40"))
 _box(Rect2(c-Vector2(236,127),Vector2(472,254)),GLASS,23)
 var title=FAILURES.get(s.reason,"Try another circuit")
 if ok:title="Circuit complete" if s.seen==3 and s.go_arounds>0 else "Safe landing"
 _text(_t(title),c-Vector2(0,89),23,YELLOW if ok else ALERT)
 var tip=RADIO.parked if ok else "Aim for 9–14.5 m/s. Sink below 3.6 m/s."
 if not ok:
  match s.reason:
   "terrain":tip="Climb above the landmarks. Aim for 38 m."
   "boundary":tip="Turn back before the mountains."
   "off_strip","overrun":
    tip="Stay over the centerline. Brake after touchdown." if s.landing_speed>0. else "Raise the nose at 11 m/s, before the runway ends."
   "heading","bank":tip="Level the wings and point north to land."
   "occupied":tip="Hold the brake. Wait for clearance."
 _text(tip,c-Vector2(0,52),16,FOAM,438.)
 if _zh:_text(_t(tip),c-Vector2(0,29),15,GREEN,438.)
 var row=c+Vector2(-150,17)
 _readout(row,"Sights",str((s.seen&1)+(s.seen>>1))+" / 2")
 _readout(row+Vector2(100,0),"Go-arounds",str(s.go_arounds))
 _readout(row+Vector2(200,0),"Touchdown","%.1f m/s"%s.landing_speed if s.landing_speed>0. else "--")
 _readout(row+Vector2(300,0),"Sink rate","%.1f m/s"%s.sink if s.landing_speed>0. else "--")
 _button("reset","Try again",FOAM,16)
 _button("exit","To airport",YELLOW,16)
 _language()
 _button("help","?",GLASS,21)

func draw(ui,s,zh,stage):
 _ui=ui
 _zh=zh
 if s.help:_notes()
 elif s.phase in ["parked","retry"]:_result(s)
 else:
  _header(s)
  _stick(s)
  if s.phase=="air":_nav.draw(ui,s,stage,_field,_pad)
  _caption(s)
 _ui=null

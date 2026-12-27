extends RefCounted

const Nav=preload("res://scripts/features/bay32/yacht/navigation.gd")
const L=preload("res://scripts/features/bay32/yacht/feedback/zh.tres")
const MAYDAY="Mayday! A swimmer is in the water. Approach slowly and throw a life ring."
# Visual reading cadence, independent of voice availability and device rate.
# The last marker ends the final word. Allow a breath at each sentence break.
const CUES=[0.,.78,.96,1.51,1.75,1.97,2.18,3.04,3.64,4.28,4.51,4.92,5.1,5.53,6.25]
const ANSWERS=["I'll speed past the swimmer.","I'll slow down and throw a life ring.","I'll drop anchor and wait for low tide."]
const FIELD=Rect2(0,0,1000,500)
const TILLER=Rect2(12,354,216,124)
const THRUST=Rect2(856,264,132,230)
const WHEEL=Vector2(120,415)
const LEVER=Vector2(923,380)
const LOCK=76.
const TRAVEL=78.
const SMOKE="0f3347ce"
const WHITE="fff9e8"
const HAIRLINE="fff5d866"
var _helm=null
var _engine=null

func clear():
 _helm=null
 _engine=null

# Each finger owns one axis for the gesture. Small movements around neutral
# give fine thrust at the berth. A slide through the middle never swaps axes.
static func _axis(amount):
 var a=clampf((absf(amount)-.08)/.92,0.,1.)
 return signf(amount)*(.52*a+.48*a*a)

func axes(m,kind,p,id):
 if kind=="cancel":
  clear()
  m.throttle=0.
  m.steer=0.
  return true
 if kind not in ["down","move","up"]:return false
 if kind=="down" and id!=_helm and id!=_engine:
  if TILLER.has_point(p):
   if _helm!=null:return true
   _helm=id
  elif THRUST.has_point(p):
   if _engine!=null:return true
   _engine=id
 var release=kind=="up" or not FIELD.has_point(p)
 if id==_helm:
  m.steer=0. if release else _axis((p.x-WHEEL.x)/LOCK)
  if release:_helm=null
  return true
 if id==_engine:
  m.throttle=0. if release else _axis((LEVER.y-p.y)/TRAVEL)
  if release:_engine=null
  return true
 return false

static func _chevron(h,p,d,color,r=7.,weight=3.):
 var tip=p+d*(r*.56)
 for side in [-1,1]:
  var a=tip-d*r+d.orthogonal()*side*r
  h.line(a.x,a.y,tip.x,tip.y,color,weight)
 h.dot(tip.x,tip.y,weight*.5,color)

static func _wheel(h,m):
 var x=WHEEL.x+m.steer*LOCK
 var y=WHEEL.y
 h.box(16,y-38,208,76,HAIRLINE,33)
 h.box(17,y-37,206,74,SMOKE,32)
 h.box(42,y-3,156,6,"092d3f",3)
 for i in range(-3,4):
  var t=120+i*19
  h.line(t,y-14,t,y-9,WHITE if i==0 else HAIRLINE,2.)
 h.box(minf(120,x),y-2,absf(x-120),4,Nav.MINT,2)
 for side in [-1,1]:
  _chevron(h,Vector2(120+side*75,y),Vector2.RIGHT*side,WHITE,10.,4.)
 h.dot(x,y+3,25,"081d3688")
 h.dot(x,y,26,Nav.GOLD)
 h.dot(x,y,21,Nav.INK)
 for i in 3:
  var v=Vector2.DOWN.rotated(m.boat.rudder*2.1+i*TAU/3.)*21.
  h.line(x,y,x+v.x,y+v.y,Nav.GOLD,4.)
 h.dot(x,y,8,Nav.GOLD)
 h.dot(x,y,4,Nav.INK)
 var index=Vector2.UP.rotated(m.boat.rudder*2.1)*23.
 h.dot(x+index.x,y+index.y,3.5,WHITE)
 h.box(75,341,90,30,SMOKE,14)
 Nav.text(h,L.line(h,"Helm"),120,356,15,WHITE,78)

static func _lever(h,m):
 var x=LEVER.x
 var y=LEVER.y-TRAVEL*m.throttle
 var color=Nav.CORAL if m.throttle<0. else Nav.MINT
 h.box(x-39,271,78,218,HAIRLINE,32)
 h.box(x-38,272,76,216,SMOKE,31)
 h.box(x-4,300,8,160,"092d3f",4)
 for i in range(-3,4):
  var t=LEVER.y+i*19.5
  for side in [-1,1]:
   h.line(x+side*12,t,x+side*(23 if i==0 else 17),t,WHITE if i==0 else HAIRLINE,2.)
 h.box(x-2,minf(y,LEVER.y),4,absf(LEVER.y-y),color,2)
 _chevron(h,Vector2(x,301),Vector2.UP,Nav.MINT,11.,4.)
 _chevron(h,Vector2(x,459),Vector2.DOWN,Nav.CORAL,11.,4.)
 h.box(x-31,y-13,62,33,"081d3688",12)
 h.box(x-31,y-16,62,32,Nav.GOLD if m.throttle==0. else color,12)
 for i in [-1,0,1]:h.box(x-13,y+i*5-1,26,2,Nav.INK,1)
 var gear="Neutral" if m.throttle==0. else ("Ahead" if m.throttle>0. else "Astern")
 h.box(x-59,196,118,68,Nav.DEEP,17)
 # Show actual travel independently of the lever. In neutral the boat
 # may still be making sternway, and its total speed includes sideslip.
 var moving=absf(m.boat.speed)>.05
 if moving:_chevron(h,Vector2(x-43,217),Vector2.UP if m.boat.speed>0. else Vector2.DOWN,WHITE,5.,2.)
 Nav.text(h,"%.1f m/s"%m.boat.velocity.length(),x+6 if moving else x,217,18,WHITE,91)
 Nav.text(h,L.line(h,gear),x,244,15,color,107)

static func _instruments(h,m):
 var b=m.boat
 h.box(14,13,140,120,Nav.DEEP,8)
 if m.departed and b.pos.distance_to(b.HOME)<=12.:
  _berth_chart(h,b)
 else:
  Nav.plot(h,m,Vector2(84,73),1.)
 var offset=m.target_point()-b.pos
 var bearing=offset.normalized().rotated(-b.heading)
 var tint=[Nav.GOLD,Nav.CORAL,Nav.PURPLE][m.target]
 var title=Nav.L.line(h,["Home","Rescue","Wreck"][m.target])
 m.hot["target"]=Rect2(163,13,187,53)
 h.box(163,13,187,53,Nav.DEEP,16)
 var c=Vector2(190,39)
 h.dot(c.x,c.y,17,"36576b")
 if offset.length()<.5:
  h.dot(c.x,c.y,6,tint)
 else:
  var tail=c-bearing*9.
  h.poly([c+bearing*13.,tail+bearing.orthogonal()*8.,c-bearing*5.,tail-bearing.orthogonal()*8.],tint)
 Nav.text(h,title+"   %d m"%roundi(offset.length()),267,39,16,WHITE,108)
 _chevron(h,Vector2(334,39),Vector2.RIGHT,Nav.MINT,6.)
 if not m.rescued:
  Nav.button(h,m,"radio",L.line(h,"Radio"),675,14,103,50,Nav.DEEP,WHITE,16)
  h.dot(690,27,4,Nav.MINT if m.acknowledged else Nav.CORAL)
 else:
  h.box(635,14,143,50,Nav.DEEP,13)
  Nav.text(h,L.line(h,"Survivor aboard"),706,39,16,Nav.MINT,128)
 Nav.button(h,m,"view",L.line(h,["Helm view","Overhead","Chase view"][m.view]),787,14,131,50,Nav.DEEP,WHITE,16)
 Nav.button(h,m,"pause","",927,14,56,50,Nav.DEEP)
 for x in [946,958]:h.box(x,29,6,20,WHITE,2)
 var edge=minf(b.LIMIT.x-absf(b.pos.x),b.pos.y+b.LIMIT.y)
 var warning=""
 if b.impact>0.:warning="Swing clear"
 elif edge<8.:warning="Bay limit"
 elif b.shallow:warning="Shallows"
 if warning!="":
  h.box(14,140,140,35,Nav.DEEP,13)
  Nav.text(h,L.line(h,warning),84,157,15,Nav.CORAL if b.impact>0. else Nav.GOLD,132)

# North up like the open-water chart. Keep the whole hull and the berth
# in frame; the bow stays pointed along the keel when moving astern.
static func _berth_chart(h,b):
 var area=Rect2(20,19,128,108)
 var center=area.get_center()
 var scale=minf(6.,52./(b.pos.distance_to(b.HOME)+3.8))
 h.ui.draw_rect(area,Color("165568"))
 for i in [-2,-1,0,1,2]:
  var d=i*4.*scale
  h.line(center.x+d,area.position.y,center.x+d,area.end.y,"afefd922",1.)
  h.line(area.position.x,center.y+d,area.end.x,center.y+d,"afefd922",1.)
 for pier in b.PIERS:
  var bounds=Rect2(center+(pier.position-b.HOME)*scale,pier.size*scale)
  var visible_pier=bounds.intersection(area)
  if visible_pier.has_area():h.ui.draw_rect(visible_pier,Color("c49568"))
 var jetty=center.x+(b.PIERS[0].end.x-b.HOME.x)*scale
 for i in [-2,-1,0,1]:
  h.dot(jetty-4.,center.y+i*3.8*scale,2.5,Nav.INK)
 var span=b.DOCK_LENGTH*scale
 var slot=Rect2(jetty,center.y-span,center.x+b.DOCK_WIDTH*scale-jetty,span*2.)
 h.ui.draw_rect(slot,Color("ffce7259"))
 h.ui.draw_rect(slot,Color(Nav.GOLD),false,2.)
 h.line(jetty,center.y,slot.end.x,center.y,Nav.GOLD,1.)
 var pos=center+(b.pos-b.HOME)*scale
 var front=b.forward()*scale
 var side=-front.orthogonal()
 var shape=PackedVector2Array([pos+front*3.3,pos+front*1.4+side*1.2,
  pos-front*3.1+side*1.2,pos-front*3.1-side*1.2,pos+front*1.4-side*1.2])
 h.ui.draw_colored_polygon(shape,Color(WHITE))
 shape.append(shape[0])
 h.ui.draw_polyline(shape,Color(Nav.INK),1.6,true)
 var cabin=pos-front*.75
 h.dot(cabin.x,cabin.y,scale*.87,Nav.INK)
 h.dot(cabin.x,cabin.y,scale*.5,Nav.MINT)
 _chevron(h,pos+front*1.45,b.forward(),Nav.INK,scale*.55,1.5)
 h.ui.draw_rect(area,Color("81c8be"),false,1.5)

static func _dock(h,m):
 var b=m.boat
 var angle=absf(wrapf(b.heading,-PI*.5,PI*.5))
 var parallel=angle<=b.DOCK_ANGLE and absf(b.yaw_rate)<=b.DOCK_YAW
 var slow=b.velocity.length()<=b.DOCK_SPEED
 var range_m=b.pos.distance_to(b.HOME)
 var inside=absf(b.pos.y-b.HOME.y)<=b.DOCK_LENGTH and absf(b.pos.x)<=b.DOCK_WIDTH
 h.box(242,405,516,80,Nav.DEEP,19)
 var rows=[
  ["Berth","%.1f m"%range_m,inside],
  ["Angle","%d° / %d°"%[roundi(rad_to_deg(angle)),roundi(rad_to_deg(b.DOCK_ANGLE))],parallel],
  ["Speed (m/s)","%.2f / %.2f"%[b.velocity.length(),b.DOCK_SPEED],slow]]
 for i in 3:
  var x=298+105*i
  var row=rows[i]
  Nav.text(h,L.line(h,row[0]),x,429,14,WHITE,102)
  Nav.text(h,row[1],x,460,16,Nav.MINT if row[2] else Nav.GOLD,100)
 if m.can_dock():
  Nav.button(h,m,"dock",L.line(h,"Dock"),568,417,177,56)
 else:
  var hint="Move alongside"
  if not slow:hint="Ease off"
  elif angle>b.DOCK_ANGLE:hint="Align fore or aft"
  elif not parallel:hint="Steady the helm"
  h.line(567,426,567,464,HAIRLINE)
  Nav.text(h,L.line(h,hint),661,444,16,Nav.GOLD,166)

static func _approach(h,m,rescue):
 var b=m.boat
 var range_m=b.pos.distance_to(b.RESCUE if rescue else b.WRECK)
 var limit=m.RESCUE_RANGE if rescue else m.SURVEY_RANGE
 var speed=m.RESCUE_SPEED if rescue else m.SURVEY_SPEED
 var color=Nav.CORAL if rescue else Nav.PURPLE
 var title=L.line(h,"Swimmer" if rescue else "Shipwreck")
 var prompt=L.line(h,"Approach at idle")
 if b.velocity.length()>speed:prompt=L.line(h,"Slow to %.1f m/s")%speed
 elif range_m>limit:prompt=L.line(h,"Move within %.1f m")%limit
 h.box(284,405,432,80,Nav.DEEP,18)
 Nav.text(h,title+"   %.1f m"%range_m,397,431,17,color,199)
 Nav.text(h,prompt,397,460,15,WHITE,200)
 if rescue and not m.acknowledged:
  # The permanent radio control already owns this command's hit rect.
  Nav.text(h,L.line(h,"Call on the radio"),606,445,17,Nav.GOLD,183)
 elif m.can_rescue() or m.can_wreck():
  Nav.button(h,m,"rescue" if rescue else "wreck",L.line(h,"Throw ring" if rescue else "Explore"),516,417,187,56)
 else:
  var good=range_m<=limit
  var slow=b.velocity.length()<=speed
  Nav.text(h,"%.1f / %.1f m"%[range_m,limit],609,431,15,Nav.MINT if good else Nav.GOLD,182)
  Nav.text(h,"%.1f / %.1f m/s"%[b.velocity.length(),speed],609,459,15,Nav.MINT if slow else Nav.GOLD,182)

static func _sail(h,m):
 _instruments(h,m)
 _wheel(h,m)
 _lever(h,m)
 var b=m.boat
 if m.departed and b.pos.distance_to(b.HOME)<=16.:
  _dock(h,m)
 elif not m.rescued and b.pos.distance_to(b.RESCUE)<=18.:
  _approach(h,m,true)
 elif b.pos.distance_to(b.WRECK)<=20.:
  _approach(h,m,false)

# Keep the entire line shaped and drawn by Nav.text. Only the background
# moves, so no word or neighbouring space jumps when the highlight changes.
static func _highlight(h,time):
 var i=CUES.bsearch(time,false)-1
 if i<0 or i>=CUES.size()-1:return
 var words=MAYDAY.split(" ")
 var start=0
 for j in i:start+=words[j].length()+1
 var px=19
 var w=Nav.FONT.get_string_size(MAYDAY,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>651.:
  px=maxi(10,floori(px*651./w))
  w=Nav.FONT.get_string_size(MAYDAY,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var x=roundf(500.-w*.5)
 var left=x+Nav.FONT.get_string_size(MAYDAY.left(start),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var right=x+Nav.FONT.get_string_size(MAYDAY.left(start+words[i].length()),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 h.box(left-2,139,right-left+4,30,"257476",5)
 h.box(left,168,right-left,3,Nav.GOLD,1)

static func _radio(h,m):
 Nav.veil(h,m,"071a303d")
 h.box(153,46,694,408,Nav.DEEP,24)
 h.dot(187,85,8,Nav.CORAL)
 Nav.text(h,L.line(h,"VHF 16    /    DISTRESS"),323,85,18,Nav.GOLD,234)
 var reading=m.radio_time<CUES.back()
 for i in 14:
  var a=5.+absf(sin(i*1.73-m.radio_time*8.))*(15. if reading else 3.)
  h.box(456+i*6,85-a*.5,3,a,Nav.MINT,1)
 var repeat_label=L.line(h,"Listen again")
 if m.replays>0:repeat_label+="  %d"%m.replays
 Nav.button(h,m,"repeat",repeat_label,562,61,154,47,Nav.TEAL,WHITE,16)
 Nav.button(h,m,"close",L.line(h,"Back"),726,61,100,47,Nav.TEAL,WHITE,16)
 h.line(179,122,821,122,"86c0c861",1.)
 _highlight(h,m.radio_time)
 Nav.text(h,MAYDAY,500,154,19,WHITE,651)
 var prompt="Try again. Listen for the rescue equipment." if m.radio_error else "What will you do to help?"
 Nav.text(h,L.line(h,prompt),500,196,17,Nav.GOLD if m.radio_error else Nav.MINT,640)
 for i in 3:
  Nav.button(h,m,"answer_%d"%i,ANSWERS[i],182,228+i*71,636,57,"29556a",WHITE,18)
  h.dot(214,256+i*71,16,Nav.INK)
  Nav.text(h,["A","B","C"][i],214,256+i*71,15,Nav.MINT)

static func _rescue(h,m):
 h.box(237,399,526,85,Nav.DEEP,19)
 Nav.text(h,L.line(h,"Hauling the swimmer aboard")+"  %d%%"%floori(100*m.progress),416,427,17,WHITE,318)
 h.box(266,454,300,9,"375a6e",4)
 h.box(266,454,300*clampf(m.progress,0.,1.),9,Nav.MINT,4)
 Nav.button(h,m,"close",L.line(h,"Stop rescue"),594,414,155,55,Nav.TEAL,WHITE,16)

func draw(h,m):
 match m.phase:
  "sail":_sail(h,m)
  "radio":_radio(h,m)
  "rescue":_rescue(h,m)

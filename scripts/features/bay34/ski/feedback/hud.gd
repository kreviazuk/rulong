extends RefCounted

const Words = preload("zh.tres")
const INK := "12344d"
const GLASS := "102f49e8"
const SHADOW := "08263960"
const CREAM := "fff9e6"
const LEMON := "ffd56d"
const MINT := "82f0cf"
const SKY := "c4e9ff"
const CORAL := "ff9d7b"
const TRAILS := {"lesson":"Lesson", "pine":"Pine Glade", "race":"Summit Dash"}
const STATIONS := {"queue":"Lower station", "lift":"Chairlift", "summit":"Choose a trail"}
const SNOW := {"packed":"Packed","powder":"Powder","ice":"Ice"}
const ERRORS := {
 "gate":["Missed gate %d","Turn early and aim between the flags."],
 "forest":["Fell in the trees","Ease off the turn and stay on the trail."],
 "overrun":["Past the stop zone","Hold the brake as soon as you cross the line."]
}

var hot := {}
var _zh := false
var _page := ""

static func entrance(chinese:bool) -> String:
 return Words.zh["Ski lift"] if chinese else "Ski lift"

func layout(m):
 hot.clear()
 _zh = m.chinese
 _page = m.phase
 if m.menu:_page = "pause"
 elif m.phase == "run" and m.s.status in ["fallen","missed"]:_page = "fault"
 var right:float = m.size.x - 18.
 var foot:float = m.size.y - 18.
 var cx:float = roundf(m.size.x * .5)
 hot.leave = Rect2(18,14,99,46)
 if _page == "run":
  hot.pause = Rect2(right-50,14,50,46)
  right -= 58.
 hot.language = Rect2(right-76,14,76,46)
 hot.calm = Rect2(right-205,14,121,46)
 hot.guide = Rect2(right-330,14,117,46)
 match _page:
  "queue":hot.board = Rect2(cx+124,foot-67,214,63)
  "lift":hot.skip = Rect2(18,foot-54,182,54)
  "summit":
   for i in 3:hot[TRAILS.keys()[i]] = Rect2(cx-422+i*286,foot-78,272,78)
  "run":
   hot.steer = Rect2(18,foot-81,246,81)
   hot.brake = Rect2(m.size.x-168,foot-81,150,81)
  "fault":
   hot.checkpoint = Rect2(cx+65,foot-67,185,63)
   hot.resume = Rect2(cx+263,foot-67,170,63)
  "pause":hot["continue"] = Rect2(cx-170,m.size.y*.5+48,340,54)
  "result":hot.again = Rect2(cx+211,foot-76,199,68)

func _t(key:String) -> String:
 return Words.zh.get(key,key) if _zh else key

# Trail names are also painted on the mountain. Keep that English visible
# in both languages, without running translated text through the Desk twice.
func _label(h,text:String,x:float,y:float,px:int,color,width:float):
 var font:Font = h.FONT
 var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w > width:
  px = maxi(11,floori(px * width/w))
  w = font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var at := Vector2(x-w*.5,y+(font.get_ascent(px)-font.get_descent(px))*.5).round()
 h.ui.draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,h.ink(color))

func _panel(h,r:Rect2,color=GLASS,radius:=14):
 h.box(r.position.x,r.position.y+3,r.size.x,r.size.y,SHADOW,radius)
 h.box(r.position.x,r.position.y,r.size.x,r.size.y,color,radius)

func _arrow(h,at:Vector2,direction:float,color):
 for side in [-1,1]:
  h.line(at.x+direction*5,at.y,at.x-direction*3,at.y+side*8,color,3.8)

func _action(h,id:String,title:String,color=LEMON):
 var r:Rect2 = hot[id]
 var c := r.get_center()
 _panel(h,r,color)
 _label(h,_t(title),c.x-10,c.y,20,INK,r.size.x-50)
 _arrow(h,Vector2(r.end.x-23,c.y),1.,INK)

func _switch(h,id:String,title:String,enabled:bool):
 var r:Rect2 = hot[id]
 var c := r.get_center()
 _panel(h,r,GLASS)
 h.dot(r.position.x+20,c.y,9,MINT if enabled else "829aaa")
 if enabled:
  h.line(r.position.x+15,c.y-1,r.position.x+19,c.y+3,INK,2.6)
  h.line(r.position.x+19,c.y+3,r.position.x+25,c.y-4,INK,2.6)
 else:h.line(r.position.x+15,c.y,r.position.x+25,c.y,INK,2.6)
 _label(h,_t(title),c.x+12,c.y,16,CREAM,r.size.x-40)

func _toolbar(h,m):
 _panel(h,hot.leave)
 _arrow(h,Vector2(36,37),-1.,CREAM)
 _label(h,_t("Trip"),76,37,17,CREAM,66)
 _switch(h,"guide","Guide line",m.guide)
 _switch(h,"calm","Steady cam",m.calm)
 _panel(h,hot.language)
 _label(h,"English" if _zh else Words.zh.Chinese,hot.language.get_center().x,37,16,CREAM,64)
 if not hot.has("pause"):return
 _panel(h,hot.pause)
 var x:float = hot.pause.get_center().x
 for dx in [-8,3]:h.box(x+dx,27,5,20,CREAM,2)

func _mountain(h,x,y):
 h.dot(x+10,y-7,6,LEMON)
 h.poly([Vector2(x-21,y+10),Vector2(x-6,y-12),Vector2(x+9,y+10)],CREAM)
 h.poly([Vector2(x-6,y+10),Vector2(x+6,y-5),Vector2(x+18,y+10)],MINT)

func _station(h,m):
 var cx:float = roundf(m.size.x*.5)
 var base:float = m.size.y-18.
 _panel(h,Rect2(125,14,343,46))
 _mountain(h,157,37)
 _label(h,"FROSTPINE",236,37,17,CREAM,108)
 h.box(298,26,2,22,"b9dcef66")
 _label(h,_t(STATIONS[m.phase]),383,37,17,MINT,149)
 match m.phase:
  "queue":
   _panel(h,Rect2(cx-338,base-72,449,72))
   _label(h,_t("Your ticket includes the lift"),cx-113,base-50,20,LEMON,420)
   _label(h,_t("Try the ski lesson first. No time or money spent."),cx-113,base-23,16,CREAM,420)
   _action(h,"board","Ride the lift")
  "lift":
   _action(h,"skip","Go to summit",CREAM)
   _panel(h,Rect2(cx-169,base-54,338,54))
   _label(h,_t("Drag to look around    /    A · D"),cx,base-35,17,CREAM,310)
   h.box(cx-142,base-18,284,5,"66869d",2)
   h.box(cx-142,base-18,284*m.lift,5,MINT,2)
   h.dot(cx-142+m.lift*284,base-15.5,6,LEMON)
  "summit":
   var lines = ["Free run   ·   45 m" if m.lesson_done else "Practice stop   ·   45 m","Easy   ·   180 m","Fast   ·   250 m"]
   for i in 3:
    var id:String = TRAILS.keys()[i]
    var r:Rect2 = hot[id]
    var c := r.get_center()
    _panel(h,r,[CREAM,MINT,LEMON][i])
    var x := r.position.x+36
    if i == 0:h.dot(x,c.y,18,INK)
    elif i == 1:h.box(x-17,c.y-17,34,34,INK,6)
    else:h.poly([Vector2(x-23,c.y),Vector2(x,c.y-23),Vector2(x+23,c.y),Vector2(x,c.y+23)],INK)
    _label(h,str(i+1),x,c.y,18,CREAM,23)
    if m.best.has(id):
     _label(h,TRAILS[id],c.x+15,c.y-22,20,INK,175)
     _label(h,_t(lines[i]),c.x+15,c.y+1,16,INK,175)
     _label(h,_t("Best %.2f s")%m.best[id],c.x+15,c.y+22,15,INK,175)
    else:
     _label(h,TRAILS[id],c.x+15,c.y-12,21,INK,175)
     _label(h,_t(lines[i]),c.x+15,c.y+14,16,INK,175)
    _arrow(h,Vector2(r.end.x-20,c.y),1.,INK)

func _gauges(h,m):
 var s:Dictionary = m.s
 var w:float = minf(534.,hot.guide.position.x-133)
 _panel(h,Rect2(125,14,w,46))
 _label(h,"%.1f m/s"%s.speed,175,37,17,CREAM,90)
 _label(h,_t(SNOW[s.surface]),257,37,16,CORAL if s.surface=="ice" else MINT,68)
 var span := w-276.
 h.box(301,42,span,4,"688292",2)
 h.box(301,42,span*minf(1.,s.d/s.length),4,MINT,2)
 for gate in s.gates:
  var color = {"ahead":CREAM,"missed":CORAL,"passed":MINT}[gate.state]
  h.dot(301+span*gate.d/s.length,44,4,color)
 h.dot(301+span*minf(1.,s.d/s.length),44,6,LEMON)
 _label(h,TRAILS[s.route]+"    %d/%d"%[s.passed,s.gates.size()],301+span*.5,28,14,MINT if m.flash>0 else CREAM,span)
 var time := "%d m"%maxi(0,ceili(s.length-s.d)) if s.route=="lesson" else "%.1f s"%m.total
 _label(h,time,125+w-49,37,18,LEMON,83)

func _cue(h,m):
 var s:Dictionary = m.s
 var msg := ""
 var warning := false
 var sign := 0.
 if s.d>=s.length:
  msg = "Hold the brake to stop"
  warning = true
 elif s.brake and s.speed<.25:
  msg = "Release the brake to move"
 elif absf(s.x)>(5.85 if s.route=="race" else 6.85):
  msg = "Steer away from the trees"
  sign = -signf(s.x)
  warning = true
 elif s.next == s.gates.size():
  msg = "Brake after the line"
 elif m.guide or s.route=="lesson":
  var gate:Dictionary = s.gates[s.next]
  var delta:float = gate.x-s.x-s.vx*(.33 if s.surface=="ice" else .23)
  if absf(delta)>minf(.85,gate.half*.5):sign = signf(delta)
  if s.route=="lesson":
   msg = "Let go to glide" if sign == 0 else ("Drag left to turn" if sign<0 else "Drag right to turn")
  else:msg = "%d m"%ceili(gate.d-s.d)
 if msg=="":return
 var caption := _t(msg)
 var width := clampf(h.FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+48,87,362)
 var cx:float = roundf(m.size.x*.5)
 _panel(h,Rect2(cx-width*.5,69,width,34),LEMON if warning else GLASS,13)
 if sign != 0.0:_arrow(h,Vector2(cx+sign*(width*.5-17),86),sign,INK if warning else MINT)
 _label(h,caption,cx-sign*8,86,17,INK if warning else CREAM,width-32)

func _drive(h,m):
 var c:Vector2 = hot.steer.get_center()
 _panel(h,hot.steer,GLASS,19)
 for sign in [-1,1]:_arrow(h,Vector2(c.x+sign*104,c.y-12),sign,SKY)
 h.box(c.x-80,c.y-15,160,6,"6b8fa1",3)
 h.box(c.x-1,c.y-23,2,22,SKY,1)
 h.dot(c.x+m.steer*80.,c.y-12,13,MINT if m.steer else CREAM)
 _label(h,_t("Drag to turn    /    A · D"),c.x,c.y+17,16,CREAM,206)
 c = hot.brake.get_center()
 _panel(h,hot.brake,LEMON if m.brake else CREAM,19)
 for i in 3:h.line(c.x-52+i*7,c.y-4,c.x-45+i*7,c.y-18,INK,4.)
 _label(h,_t("Brake"),c.x+15,c.y-11,23,INK,91)
 _label(h,_t("Hold    /    Space"),c.x,c.y+17,15,INK,132)

func _fault(h,m):
 var s:Dictionary = m.s
 var lines:Array = ERRORS[s.reason]
 var title := _t(lines[0])
 if s.reason=="gate":title%=s.next+1
 if s.route!="lesson":title+="   +3 s" if s.reason=="gate" else "   +5 s"
 var c := Vector2(roundf(m.size.x*.5)-190,m.size.y-54)
 _panel(h,Rect2(c-Vector2(243,36),Vector2(486,72)))
 _label(h,title,c.x,c.y-13,21,CORAL,456)
 _label(h,_t(lines[1]),c.x,c.y+13,16,CREAM,456)
 _action(h,"checkpoint","Retry gate")
 _action(h,"resume","Keep going" if s.reason=="gate" else "Get up",CREAM)

func _pause(h,m):
 var c:Vector2 = m.size*.5
 _panel(h,Rect2(c-Vector2(222,122),Vector2(444,244)),GLASS,23)
 _label(h,_t("Paused")+"    /    "+TRAILS[m.s.route],c.x,c.y-89,22,LEMON,410)
 _label(h,_t("Drag to turn. Hold Brake or right-click to slow."),c.x,c.y-51,18,CREAM,410)
 _label(h,_t("Stop beyond the finish line."),c.x,c.y-25,18,CREAM,410)
 _label(h,_t("Untimed lesson" if m.s.route=="lesson" else "Gate missed +3 s    /    Fall +5 s"),c.x,c.y+11,17,MINT,410)
 _action(h,"continue","Continue")

func _result(h,m):
 var s:Dictionary = m.s
 var c := Vector2(roundf(m.size.x*.5)-106,m.size.y-61)
 var detail := _t("Gates %d/%d")%[s.passed,s.gates.size()]+"    ·    "+_t("Misses %d    /    Falls %d")%[s.missed,s.falls]
 _panel(h,Rect2(c-Vector2(304,43),Vector2(608,86)))
 if s.route=="lesson":
  _label(h,_t("Nice stop!")+"    ·    "+_t("Lesson complete"),c.x,c.y-16,22,MINT,584)
  _label(h,_t("Untimed lesson")+"    /    "+detail,c.x,c.y+15,17,CREAM,584)
 else:
  _label(h,TRAILS[s.route]+"    %.2f s"%m.total,c.x-145,c.y-15,21,LEMON,286)
  _label(h,_t("Time %.2f s    +    %.0f s penalty")%[s.elapsed,m.penalty],c.x-145,c.y+15,16,CREAM,286)
  h.box(c.x+4,c.y-28,2,56,"c3eaff65")
  var best := _t("New best") if m.record else _t("Best this visit")+"    %.2f s"%m.best[s.route]
  _label(h,best,c.x+154,c.y-15,19,MINT,272)
  _label(h,detail,c.x+154,c.y+15,16,CREAM,272)
 _action(h,"again","Ride again")

func draw(h,m):
 if m.menu:h.box(0,0,m.size.x,m.size.y,"112f4d4a")
 _toolbar(h,m)
 match _page:
  "queue","lift","summit":_station(h,m)
  "run":
   _gauges(h,m)
   _cue(h,m)
   _drive(h,m)
  "fault":_fault(h,m)
  "pause":_pause(h,m)
  "result":_result(h,m)

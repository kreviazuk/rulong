extends RefCounted

const FONT = preload("res://assets/maple.ttf")
const WORDS = preload("words.tres")
const BLUE = Color("173d4c")
const NIGHT = Color("102d3bee")
const TEAL = Color("126b69")
const BEIGE = Color("f1ead8")
const PAPER = Color("fff9ea")
const HONEY = Color("ffbf5b")
const SEA = Color("9ce5cb")
const GREY = Color("456670")
const RED = Color("a44029")
const SALMON = Color("ffd2b4")
const NAMES = ["Front left","Front right","Rear left","Rear right"]
const MARKS = ["FL","FR","RL","RR"]
const STEPS = ["intake","inspect","service","down","run","result"]
const TITLES = ["Training car","Inspect","Service","Rollers","Low speed test","Road test"]
const TASK = {"on":"loosen","tight":"loosen","loose":"remove","fitted":"tighten"}
const LABELS = {
 "accept":"Start inspection","demo":"Guide","mark":"Mark wheel","clear":"No wheel","raise":"Lift car",
 "loosen":"Loosen bolts","remove":"Remove wheel","tighten":"Tighten bolts","undo":"Undo","lower":"Lower car",
 "run":"Low speed test","next":"Return car","restart":"Restart","retry":"Repair",
}
const ERRORS = {
 "select":"Choose a wheel first.", "inspect":"Check all four wheels first.",
 "mark":"Which wheel did the customer mention?", "remark":"Listen again and change your mark.",
 "step":"Check the current tool.", "stock":"No spares of this type left.",
 "missing":"Wheel missing", "loose":"Bolts loose", "undo":"Nothing to undo on this wheel.",
 "spec":"Wrong type", "reading":"Abnormal reading", "tread":"Worn tread", "extra":"Unneeded change",
 "miss":"Drop the tool on the selected wheel."
}
var _ui: Control
var _zh := false
var _styles := {}
var _x := 0.
var _y := 0.
var _bottom := 0.
var _hot: Dictionary
var _pressed := ""

static func entry_label(zh: bool) -> String:
 return WORDS.local("Bay Tyre Workshop",zh)

static func sentence(order: int) -> String:
 return WORDS.lines[order]

func _tr(s: String) -> String:
 return WORDS.local(s, _zh)

func layout(a) -> Dictionary:
 var v: Dictionary = a.view
 var h: float = a.field.size.y
 var gap := (h - 500.) * .5
 _x = a.area.end.x + 14.
 _y = 186. + gap
 _bottom = h - 116.
 var right: float = a.area.end.x - 14.
 var hot := {
  "exit":Rect2(a.margin,14,75,43),
  "lang":Rect2(right-56,14,56,43),
  "mute":Rect2(right-105,14,43,43),
  "repeat":Rect2(_x+201,66+gap*.44,85,40),
  "left":Rect2(a.margin,h-59,46,44),
  "right":Rect2(right-46,h-59,46,44)
 }
 if v.phase != "intake": hot.restart = Rect2(a.margin+82,14,91,43)
 if v.phase in ["inspect","service"]:
  for i in 4:
   hot["wheel:%d"%i] = Rect2(_x+2+92*(i%2), _y+30+(60 if i>=2 else 0), 46,48)
 match v.phase:
  "intake":
   hot.prev = Rect2(_x,_bottom,53,47)
   hot.demo = Rect2(_x+60,_bottom,166,47)
   hot.next = Rect2(_x+233,_bottom,53,47)
   hot.accept = Rect2(_x,_bottom+54,286,49)
  "inspect":
   hot.mark = Rect2(_x,_bottom,140,47)
   hot.clear = Rect2(_x+146,_bottom,140,47)
   hot.raise = Rect2(_x,_bottom+54,286,49)
  "service":
   hot.wide = Rect2(right-192,14,81,43)
   hot.undo = Rect2(_x,_bottom+54,100,49)
   hot.lower = Rect2(_x+107,_bottom+54,179,49)
   var state: String = v.wheels[v.selected].state
   if state == "off":
    for i in 3:
     hot["fit:"+"ABC"[i]] = Rect2(_x+97*i,_bottom,92,47)
   else: hot[TASK[state]] = Rect2(_x,_bottom,286,47)
  "down":
   hot.raise = Rect2(_x,_bottom,286,47)
   hot.run = Rect2(_x,_bottom+54,286,49)
  "result":
   hot["next" if v.passed else "retry"] = Rect2(_x,_bottom+54,286,49)
 return hot

func _box(r: Rect2, color: Color, radius := 11):
 var key := [color,radius]
 if not _styles.has(key):
  var style := StyleBoxFlat.new()
  style.bg_color = color
  style.set_corner_radius_all(radius)
  _styles[key] = style
 _ui.draw_style_box(_styles[key],r)

func _text(s: String, p: Vector2, size := 16, tint := BLUE, max_w := 276.):
 var w := FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 if w > max_w:
  size = maxi(10,floori(size * max_w / w))
  w = FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 var baseline := (FONT.get_ascent(size) - FONT.get_descent(size)) * .5
 _ui.draw_string(FONT,(p+Vector2(-w*.5,baseline)).round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)

func _line(p: Vector2, q: Vector2, color: Color, width := 2.):
 _ui.draw_line(p,q,color,width,true)

func _circle(p: Vector2, r: float, tint: Color):
 _ui.draw_circle(p,r,tint,true,-1.,true)

func _arrow(p: Vector2, dir: Vector2, color: Color):
 var offset := dir.orthogonal()
 _ui.draw_polyline(PackedVector2Array([p-dir*3-offset*7,p+dir*4,p-dir*3+offset*7]),color,3.,true)

func _tire(p: Vector2, tint: Color, hub: Color, r := 15.):
 _circle(p,r,tint)
 _circle(p,r*.66,hub)
 for i in 5:
  _line(p,p+Vector2.UP.rotated(TAU*i/5.)*r*.7,tint,2.)
 _circle(p,r*.23,tint)

func _button(id: String, label: String, fill := BLUE, tint := PAPER, size := 16):
 var r: Rect2 = _hot[id]
 _box(r,fill.lightened(.18) if id == _pressed else fill)
 if label != "": _text(_tr(label),r.get_center(),size,tint,r.size.x-14.)

func _bar(a):
 var v: Dictionary = a.view
 _ui.draw_rect(Rect2(a.area.end.x,0,300+a.margin,a.field.size.y),PAPER)
 _ui.draw_rect(Rect2(a.area.end.x,0,300+a.margin,56),BLUE)
 _tire(Vector2(_x+17,27),HONEY,BLUE)
 _text(_tr(TITLES[STEPS.find(v.phase)]),Vector2(_x+120,27),20,PAPER,159.)
 _box(Rect2(_x+206,11,80,33),NIGHT,8)
 _text("%02d / 10" % (v.order+1),Vector2(_x+246,27),15,SEA)
 for i in 6:
  _ui.draw_rect(Rect2(a.area.end.x+i*(300.+a.margin)/6.,55,(300.+a.margin)/6.-1.,4),HONEY if i<=STEPS.find(v.phase) else GREY)
 var p: Vector2 = _hot.repeat.get_center()
 _text(_tr("Customer"),Vector2(_x+47,p.y),15,TEAL,92.)
 _button("repeat","",SEA if a.replay>0. else BEIGE)
 _text(_tr("Replay"),p+Vector2(11,0),14,BLUE,53.)
 for i in 5:
  var bar := Vector2(_x+213+3*i,p.y)
  var span := 3.+4.*absf(sin((a.elapsed*7. if a.replay>0. else 0.)+i*.8))
  _line(bar-Vector2(0,span),bar+Vector2(0,span),TEAL)
 var line := sentence(v.order)
 var split := -1
 if FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x > 280:
  split = line.find(" ",line.length()/2-3)
 var centre := Vector2(_x+143,p.y+46)
 if split > 0:
  _text(line.left(split),centre-Vector2(0,10),17,BLUE)
  _text(line.substr(split+1),centre+Vector2(0,10),17,BLUE)
 else: _text(line,centre,17,BLUE)
 if _zh: _text(_tr(line),centre+Vector2(0,34),14,GREY)
 if a.replay > 0.:
  _ui.draw_rect(Rect2(_x,p.y+24.,286.*(1.-a.replay/3.5),2),HONEY)
 _line(Vector2(_x,_y-4),Vector2(_x+286,_y-4),BEIGE)

func _mini_car(v: Dictionary):
 var centre := Vector2(_x+71,_y+82)
 _text(_tr("Front"),Vector2(centre.x,_y+11),13,TEAL)
 _arrow(centre-Vector2(0,54),Vector2.UP,TEAL)
 for offset in [-28,32]:
  _line(centre+Vector2(-35,offset),centre+Vector2(35,offset),GREY,5)
 _box(Rect2(centre-Vector2(20,45),Vector2(40,92)),TEAL,14)
 _box(Rect2(centre-Vector2(16,25),Vector2(32,49)),BLUE,8)
 _box(Rect2(centre-Vector2(15,11),Vector2(30,25)),SEA,6)
 for side in [-1.,1.]:
  _box(Rect2(centre+Vector2(11*side-4,-41),Vector2(8,5)),PAPER,2)
  _box(Rect2(centre+Vector2(11*side-5,37),Vector2(10,5)),HONEY,2)
 for i in 4:
  var key := "wheel:%d"%i
  var w: Dictionary = v.wheels[i]
  var bad: bool = i==v.get("extra",-1) or w.fault!="" or w.state not in ["on","tight"]
  var color := (SALMON if bad else SEA) if w.checked else BEIGE
  var r: Rect2 = _hot[key]
  if i == v.selected: _box(r.grow(2),BLUE,10)
  _button(key,MARKS[i],color,BLUE,15)
  if i == v.marked:
   _circle(r.position+Vector2(40,4),7,BLUE)
   _circle(r.position+Vector2(40,4),4,HONEY)
  if w.checked:
   _line(r.position+Vector2(14,39),r.position+Vector2(32,39),RED if bad else TEAL,3)

func _diagnostics(v: Dictionary):
 _mini_car(v)
 var x := _x+150.
 var have: bool = v.selected >= 0 and v.wheels[v.selected].state!="off"
 var w: Dictionary = v.wheels[v.selected] if have else {}
 var title := _tr(NAMES[v.selected] if v.selected>=0 else "Tap to check")
 _text(title,Vector2(x+68,_y+11),15,BLUE,132.)
 var rows := [["Reading", "80-100", str(w.get("reading","-")), "reading"],
  ["Tread", "4-8", str(w.get("tread","-")), "tread"],
  ["Type", v.target, str(w.get("spec","-")), "spec"]]
 for j in 3:
  var row: Array = rows[j]
  var bad: bool = w.get("fault","") == row[3]
  var y := _y+42+j*38
  _box(Rect2(x,y-17,136,35),SALMON if bad else BEIGE,7)
  _text(_tr(row[0]),Vector2(x+37,y-7),13,GREY,70.)
  _text(row[1],Vector2(x+37,y+8),12,TEAL,70.)
  _text(row[2],Vector2(x+106,y-2 if j==1 else y),19,RED if bad else BLUE,48.)
  if j==1:
   for k in 8:
    var p := Vector2(x+83+6*k,y+10)
    var tint := (RED if bad else TEAL) if w.get("tread",0)>k else Color("c9c9b9")
    _line(p,p+Vector2(2,-4),tint,3.)

func _detail(v: Dictionary) -> String:
 if v.phase == "inspect":
  var choice := ""
  if v.marked == -1: choice = _tr("No wheel named")
  elif v.marked>=0: choice = _tr("Marked")+"  "+_tr(MARKS[v.marked])
  else: choice = _tr("Wheel check")
  return "%s     %d / 4"%[choice,v.count]
 var extra: int = v.get("extra",-1)
 if extra>=0: return _tr(NAMES[extra])+"   ·   "+_tr(ERRORS.extra)
 var w: Dictionary = v.wheels[v.selected]
 if w.state=="off": return _tr("Choose a spare")+"   ·   "+_tr("Target")+" "+v.target
 if w.fault!="": return _tr(ERRORS[w.fault])
 return _tr({"on":"OK","loose":"Loose","fitted":"Fitted","tight":"Secured"}[w.state])

func _intake(v: Dictionary):
 var mid := _x+143.
 _text(_tr("Game limits"),Vector2(mid,_y+16),15,TEAL)
 for i in 3:
  var x := _x+46.+97*i
  _box(Rect2(x-46,_y+34,92,68),BEIGE)
  _text(_tr(["Reading","Tread","Type"][i]),Vector2(x,_y+52),14,GREY,85.)
  _text(["80-100","4-8",v.target][i],Vector2(x,_y+81),20,BLUE,84.)
 _text(_tr("Game data and tools only"),Vector2(mid,_y+122),14,GREY)
 _text(_tr("Choose a job"),Vector2(mid,_bottom-21),16,BLUE)
 for id in ["prev","next"]:
  _button(id,"",BLUE)
  _arrow(_hot[id].get_center(),Vector2.LEFT if id=="prev" else Vector2.RIGHT,PAPER)
 _button("demo","Guide",SEA if v.order==0 else BEIGE,BLUE)
 _button("accept",LABELS.accept,HONEY,BLUE,18)

func _track(a):
 var v: Dictionary = a.view
 var h := _bottom-_y
 var run: bool = v.phase == "run"
 var result: bool = v.phase == "result"
 var mid := _x+143.
 if run:
  _box(Rect2(_x,_y+14.,286.,h+47.),BLUE,15)
  for i in 4:
   var y := _y+50.+i*((h-10.)/4.)
   _text(_tr(MARKS[i]),Vector2(_x+27.,y),15,PAPER)
   var bad: bool = v.wheels[i].fault!=""
   var stroke := PackedVector2Array()
   for k in 103:
    var x := _x+57.+k*2.
    var t: float = k*.25+a.elapsed*11.
    stroke.append(Vector2(x,y+sin(t)*3.+(sin(2.*t)*9. if bad else 0.)))
   _ui.draw_polyline(stroke,HONEY if bad else SEA,2.,true)
  _box(Rect2(_x+17.,_y+h+32.,252,7),GREY,3)
  _ui.draw_rect(Rect2(_x+17.,_y+h+32.,252.*v.progress,7),HONEY)
  _text("%d %%"%int(v.progress*100),Vector2(mid,_bottom+91),21)
  return
 if result:
  _text(_tr("All clear" if v.passed else "Needs work"),Vector2(mid-62,_y+24),19,TEAL if v.passed else RED,145.)
  _text("%d / 100"%v.score,Vector2(mid+75,_y+24),21,BLUE,121.)
 else: _text(_tr("Ready for rollers"),Vector2(mid,_y+20),18)
 for i in 4:
  var y := _y+48.+i*((h+(42. if result else -17.)-42.)/4.)
  var w: Dictionary = v.wheels[i]
  var match_code := ""
  for fault in v.faults:
   if fault.wheel==i: match_code=fault.reason
  _box(Rect2(_x,y,286,31),SALMON if match_code!="" else BEIGE,8)
  _text(_tr(MARKS[i])+"   "+w.spec,Vector2(_x+45,y+16),15,BLUE,78.)
  var detail := _tr("New" if w.new_part else "Original")
  if result: detail = _tr(ERRORS.get(match_code,"OK"))
  _text(detail,Vector2(_x+187,y+16),15,RED if match_code!="" else TEAL,177.)
 if result:
  var id := "next" if v.passed else "retry"
  _button(id,LABELS[id],HONEY,BLUE,18)
 else:
  _button("raise","Lift again")
  _button("run",LABELS.run,HONEY,BLUE,18)
  if a.busy: _ui.draw_rect(Rect2(_x-1,_bottom-1,288,106),Color("fff9ea91"))

func _work(a):
 var v: Dictionary = a.view
 _diagnostics(v)
 var extra: int = v.get("extra",-1)
 var detail := _detail(v)
 var mid := _x+143.
 if a.busy and v.action!="":
  _box(Rect2(_x,_bottom-38,286,31),BLUE,8)
  var action: String = "Fit wheel" if v.action.begins_with("fit:") else LABELS[v.action]
  _text(_tr(action)+"   %d %%"%roundi(v.progress*100.),Vector2(mid,_bottom-23),15,PAPER)
  _ui.draw_rect(Rect2(_x+6,_bottom-10,274*v.progress,3),HONEY)
 else:
  _text(detail,Vector2(mid,_bottom-21),15,RED if extra>=0 else TEAL)
 if v.phase == "inspect":
  _button("mark","Mark wheel",SEA if v.marked>=0 else BLUE,BLUE if v.marked>=0 else PAPER)
  _button("clear","No wheel",SEA if v.marked==-1 else BEIGE,BLUE)
  _button("raise","Lift car",HONEY,BLUE,18)
 else:
  _button("undo","Undo",HONEY if extra==v.selected else BEIGE,BLUE if v.can_undo else GREY)
  var ready: bool = extra<0 and v.wheels.all(func(item): return item.state in ["on","tight"] and item.fault=="")
  _button("lower","Lower car",HONEY if ready else TEAL,BLUE if ready else PAPER)
  var w: Dictionary = v.wheels[v.selected]
  if w.state=="off":
   for spec in ["A","B","C"]:
    var key: String = "fit:"+spec
    _button(key,"",HONEY if extra<0 and spec==v.target else BEIGE)
    var c: Vector2 = _hot[key].get_center()
    _tire(c-Vector2(25,0),BLUE,PAPER,12.)
    _text(spec+" ×"+str(v.stock[spec]),c+Vector2(14,0),15,BLUE,50.)
  else:
   var key: String = TASK[w.state]
   var usable: bool = w.state in ["loose","fitted"] or w.fault!=""
   _button(key,"",HONEY if extra<0 and usable else BEIGE)
   var c: Vector2 = _hot[key].get_center()
   _text(_tr(LABELS[key]),c-Vector2(30,0),17,BLUE,148.)
   _box(Rect2(c+Vector2(49,-14),Vector2(81,28)),BLUE,7)
   _text(_tr("Tap or drag"),c+Vector2(88,0),12,PAPER,73.)
   if not OS.has_feature("mobile"):
    _box(Rect2(c+Vector2(-130,-11),Vector2(22,22)),PAPER,5)
    _text("T",c-Vector2(119,0),13,BLUE)
 if a.busy:
  _ui.draw_rect(Rect2(_x-1,_bottom-1,288,106),Color("fff9ea91"))

func _hint(v: Dictionary) -> String:
 if v.phase=="intake": return "Start here to practise a rear left repair." if v.order==0 else "Listen first. Check every wheel."
 if v.phase=="inspect":
  if v.selected<0: return "Tap a wheel on the car or diagram."
  if v.order==0 and v.marked!=2: return "Select the rear left and mark it."
  if v.marked==-2: return "Mark the wheel named, or choose No wheel."
  if v.count<4: return "Tap all four wheels to check them."
  return "All checked. Lift the car."
 if v.phase=="service":
  var extra: int = v.get("extra",-1)
  if extra>=0:
   return "Keep tapping Undo to restore the original." if extra==v.selected else "Select this wheel, then tap Undo."
  var w: Dictionary = v.wheels[v.selected]
  if w.state=="loose": return "Remove the loose wheel."
  if w.state=="off": return "Pick a spare that matches the target."
  if w.state=="fitted": return "Undo to take off the wrong spare." if w.fault!="" else "Tighten the bolts to finish."
  if w.state=="tight" and w.fault=="spec": return "Wrong type. Undo to try another spare."
  if w.fault!="": return "Tap a tool or drag it to the wheel."
  var untouched := true
  for data in v.wheels:
   if data.fault!="" or data.state not in ["on","tight"]:
    return "Select the rear left to fix the worn tread." if v.order==0 and v.wheels[2].fault=="tread" else "Change only the wheels that failed."
   if data.new_part: untouched=false
  return "All good. Lower the car without replacing parts." if untouched else "Ready. Lower the car."
 if v.phase=="down": return "Run the low speed test."
 if v.phase=="run": return "Watch for an uneven wheel."
 if v.reason=="extra": return "Undo the change on the healthy wheel."
 return "All four wheels passed. Return the car." if v.passed else "Lift the car again to correct the issue."

func _guidance(a):
 var v: Dictionary = a.view
 var issue: bool = a.notice in ERRORS
 var line := _tr(ERRORS[a.notice] if issue else _hint(v))
 if issue and v.issue>=0: line = _tr(MARKS[v.issue])+"  ·  "+line
 if not issue and v.phase=="service" and v.get("extra",-1)>=0:
  line = _tr(MARKS[v.extra])+"  ·  "+line
 if not issue and a.busy and v.action not in ["run",""]:
  var action: String = "Fit wheel" if v.action.begins_with("fit:") else LABELS[v.action]
  line = _tr(action)+"   ·   %d %%"%roundi(v.progress*100.)
  if v.action in ["loosen","tighten"]:
   line = _tr(action)+"   ·   %d / 5"%mini(5,1+int(v.progress*5.))
 var span: float = minf(412.,_hot.right.position.x-_hot.left.end.x-16.)
 var mid := Vector2((_hot.left.end.x+_hot.right.position.x)*.5,_hot.left.get_center().y)
 _box(Rect2(mid-Vector2(span*.5,22),Vector2(span,44)),RED if issue else NIGHT)
 _text(line,mid,16,PAPER,span-20.)
 if v.phase not in ["inspect","service"] or a.busy: return
 for i in 4:
  if not a.lens.visible(i): continue
  var p: Vector2 = a.wheel_screen(i)
  var r: float = a.lens.radius(i)
  var selected: bool = i==v.selected
  if selected and v.tool!="":
   var range_px := maxf(39.,r+12.)
   var near: bool = p.distance_to(a.pointer)<=range_px
   _ui.draw_arc(p,range_px,0.,TAU,64,SEA if near else HONEY,3.,true)
   _circle(a.pointer,6.,SEA if near else HONEY)
  elif a.lens.wide:
   var tag := marker_rect(a,i)
   if not tag.has_area(): continue
   _box(tag,RED if i==v.get("extra",-1) else (HONEY if selected else NIGHT),8)
   _text(_tr(MARKS[i]),tag.get_center(),13,BLUE if selected and i!=v.get("extra",-1) else PAPER,37.)

func marker_rect(a,i: int) -> Rect2:
 if a.busy or a.view.phase not in ["inspect","service"] or not a.lens.wide or not a.lens.visible(i):
  return Rect2()
 var p: Vector2 = a.wheel_screen(i)
 var r: float = a.lens.radius(i)
 var q := Vector2(p.x,p.y+r+15.)
 if q.y>_bottom+41.: q.y=p.y-r-15.
 if q.y<75. or not a.area.grow(-23.).has_point(q): return Rect2()
 return Rect2(q-Vector2(21,13),Vector2(42,26))

func draw(ui: Control,a,zh: bool):
 _ui = ui
 _zh = zh
 _pressed = a.pressed
 _hot = a.hot
 _bar(a)
 _button("exit","",NIGHT)
 _arrow(_hot.exit.get_center()-Vector2(22,0),Vector2.LEFT,PAPER)
 _text(_tr("Exit"),_hot.exit.get_center()+Vector2(9,0),15,PAPER,44.)
 if _hot.has("restart"): _button("restart","Restart",NIGHT)
 if _hot.has("wide"): _button("wide","Close-up" if a.lens.wide else "Wide",NIGHT)
 _button("lang","EN" if _zh else WORDS.local("Chinese",true),NIGHT)
 _button("mute","",NIGHT)
 var speaker: Vector2 = _hot.mute.get_center()
 _box(Rect2(speaker-Vector2(11,4),Vector2(8,8)),PAPER,2)
 _ui.draw_colored_polygon(PackedVector2Array([speaker-Vector2(9,0),speaker-Vector2(1,9),speaker+Vector2(-1,9)]),PAPER)
 if a.muted:
  _line(speaker+Vector2(3,-5),speaker+Vector2(12,5),HONEY)
  _line(speaker+Vector2(3,5),speaker+Vector2(12,-5),HONEY)
 else:
  for r in [6.,11.]: _ui.draw_arc(speaker,r,-.77,.77,16,PAPER,2.,true)
 for key in ["left","right"]:
  _button(key,"",NIGHT)
  _arrow(_hot[key].get_center(),Vector2.LEFT if key=="left" else Vector2.RIGHT,PAPER)
 match a.view.phase:
  "intake": _intake(a.view)
  "inspect","service": _work(a)
  _: _track(a)
 _guidance(a)
 _ui = null

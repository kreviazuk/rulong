extends RefCounted

const WORDS = preload("words.tres")
const DIGITS := ["zero","one","two","three","four","five","six","seven","eight","nine"]
const LABELS := {
 "ask":"Ask for digits", "detail":"Description", "scan":"Check belts", "delay":"File delay",
 "verify":"Verify tag", "give":"Hand over", "flip":"Turn over", "return":"Put back",
 "next":"Next passenger", "replay":"Start over", "cancel":"Cancel", "listen":"Listen again"
}
const MESSAGES := {
 "intro":"Ask for the last two digits.", "detail":"Look for the matching bag.",
 "ask":"Look for the matching bag.", "belt":"Look for the matching bag.",
 "take":"Turn it over to read the tag.", "return":"Look for the matching bag.",
 "flip":"Read the tag before you hand it over.",
 "need_return":"Please put the bag back first.", "need_ask":"Ask for the last two digits.",
 "need_flip":"Turn it over to read the tag.", "need_bag":"Bring a bag to the desk first.",
 "need_verify":"Check the tag first.", "need_scan":"Check both belts before filing.",
 "wrong_flight":"Other flight. Put it back.", "wrong_tag":"Different number. Put it back.",
 "other_owner":"Another passenger's bag. Put it back.", "wrong_belt":"Check the other belt.",
 "found":"It's on this belt. Keep looking.", "cleared":"Ready to file a delay report.",
 "verified":"Tag confirmed. Ready to return."
}
const NAVY := Color("10293d")
const GLASS := Color("0d273bef")
const SLATE := Color("24465c")
const CLOUD := Color("b0c9d6")
const ICE := Color("f7faf8")
const GOLD := Color("ffce56")
const AQUA := Color("77e3d2")
const CORAL := Color("ffb19a")
const INK := Color("103449")
const SEA := Color("11675f")
const SWATCH := {
 "blue": Color("3988dd"), "green": Color("39a577"), "teal": Color("319ba6"),
 "yellow": Color("ffcd45"), "red": Color("d4433c"), "orange": Color("ff9238"),
 "purple": Color("986ad8")
}

var _g
var _zh := false
var _x := 0.
var _w := 0.
var _extra := 0.

static func entry_label(zh: bool) -> String:
 return WORDS.line("Baggage claim",zh)

func _t(s: String) -> String:
 return WORDS.line(s,_zh)

func _digits(tag: String) -> Array:
 var suffix := tag.right(2)
 return [DIGITS[suffix[0].to_int()],DIGITS[suffix[1].to_int()]]

func speech(v: Dictionary, kind: String) -> String:
 var b = v.request
 var pair := _digits(b.tag)
 match kind:
  "ask":
   var article := "an" if b.strap == "orange" else "a"
   return "Mine has %s %s strap and ends in %s %s." % [article,b.strap,pair[0],pair[1]]
  "correction":
   if not v.get("quiz",false):
    match v.event:
     "wrong_flight": return "Check my flight. My tag ends in %s %s." % pair
     "other_owner": return "That's theirs. Mine ends in %s %s." % pair
     "wrong_tag": return "That's not my bag. Mine ends in %s %s." % pair
   return "No, my last two digits are %s, %s." % pair
  "detail":
   var mark: String = {"stripe":"stripes","dots":"dots","star":"a star"}[b.pattern]
   return "It's a %s %s case with %s." % [b.size, "hard-shell" if b.material == "hard" else "soft-sided", mark]
  "given": return "That's mine. Thank you for checking!"
  "delayed": return "Please let me know when my bag arrives."
 return "I'm looking for a %s %s suitcase." % [b.size,b.color]

func layout(v: Dictionary, field: Rect2, area: Rect2, margin: float) -> Dictionary:
 var pad := clampf(margin,14.,24.)
 _x = area.end.x + 16.
 _w = field.end.x - _x - pad
 _extra = field.size.y - 500.
 var hot := {
  "baggage:exit":Rect2(pad,12,48,42),
  "baggage:lang":Rect2(area.end.x-70.,12,58,42),
  "baggage:mute":Rect2(area.end.x-125.,12,47,42),
  "baggage:listen":Rect2(_x+_w-126.,71.,119.,41.)
 }
 if not v.muted: hot["baggage:cc"] = Rect2(pad+55.,12.,52.,42.)
 if not v.quiz:
  var dx := (area.size.x-406.)*.5
  for i in v.flights.size():
   hot["baggage:flight:"+str(i)] = Rect2(dx+118.+i*97.,12.,91.,42.)
 if v.done:
  hot["baggage:replay" if v.complete else "baggage:next"] = Rect2(_x,432.+_extra,_w,52.)
 elif v.quiz:
  _pair(hot, "ask", "cancel", 440.+_extra)
  for i in v.choices.size():
   hot["baggage:digit:"+v.choices[i]] = Rect2(_x+i*(_w+8.)/3.,377.+_extra,(_w-16.)/3.,53.)
 else:
  _pair(hot,"ask","detail",229.+_extra*.4)
  if v.held == "":
   _pair(hot,"belt:1","belt:2",388.+_extra)
   _pair(hot,"scan","delay",440.+_extra)
  else:
   _pair(hot,"flip","return",388.+_extra)
   _pair(hot,"verify","give",440.+_extra)
 return hot

func _pair(hot: Dictionary, left: String, right: String, y: float):
 hot["baggage:"+left] = Rect2(_x,y,(_w-8.)*.5,44.)
 hot["baggage:"+right] = Rect2(_x+(_w+8.)*.5,y,(_w-8.)*.5,44.)

func _text(s: String, p: Vector2, width: float, size: int, color: Color, align := 1):
 _g.raw_txt(s,p.x,p.y,size,color,align,width)

func _box(rect: Rect2, color: Color, radius := 10):
 _g.card(rect,color,radius,0)

func _speaker(c: Vector2, ink: Color, muted: bool):
 var ui = _g.ui
 ui.draw_colored_polygon(PackedVector2Array([
  c+Vector2(-11,-3),c+Vector2(-7,-3),c+Vector2(-1,-9),
  c+Vector2(-1,9),c+Vector2(-7,3),c+Vector2(-11,3)]),ink)
 if muted:
  for i in [-1,1]:
   ui.draw_line(c+Vector2(3,4*i),c+Vector2(11,-4*i),ink,2.,true)
 else:
  for i in [5.,10.]: ui.draw_arc(c,i,-.87,.87,12,ink,2.,true)

func _button(v: Dictionary, key: String, r: Rect2):
 var label: String = LABELS.get(key,"")
 var fill := SLATE
 var ink := ICE
 var font := 16
 var primary := false
 if key in ["exit","mute","lang","cc"] or key.begins_with("flight:"): fill = GLASS
 if key.begins_with("flight:"):
  var i := key.right(1).to_int()
  label = v.flights[i]
  primary = v.index == i
 elif key.begins_with("belt:"):
  label = _t("Belt") + " 0" + key.right(1)
  if v.belt == key.right(1).to_int():
   fill = AQUA
   ink = INK
 elif key.begins_with("digit:"):
  label = key.right(2)
  font = 25
  fill = ICE
  ink = INK
 elif key == "cc":
  label = "CC"
  if v.get("captions",true):
   fill = AQUA
   ink = INK
 elif key == "lang":
  label = "EN" if _zh else WORDS.line("Chinese",true)
 elif key == "listen":
  fill = Color("def2ed")
  ink = SEA
  font = 14
 elif key == "ask":
  primary = not v.asked
  if v.asked: label = "Ask again"
 elif key == "flip": primary = not v.flipped and v.asked
 elif key == "verify": primary = v.flipped and v.asked and not v.verified
 elif key == "return": primary = v.event in ["other_owner","wrong_tag","wrong_flight","need_return"]
 elif key == "give": primary = v.verified
 elif key == "delay": primary = v.cleared
 elif key in ["next","replay"]: primary = true
 if primary:
  fill = GOLD
  ink = INK
 if v.pressed == "baggage:"+key: fill = fill.darkened(.17)
 _box(r,fill)
 var mid := r.get_center()
 match key:
  "exit":
   _g.ui.draw_polyline(PackedVector2Array([mid+Vector2(4,-8),mid+Vector2(-4,0),mid+Vector2(4,8)]),ICE,3.,true)
  "mute": _speaker(mid,CORAL if v.muted else ICE,v.muted)
  "cc":
   _text(label,mid,40.,font,ink)
   if not v.get("captions",true):
    _g.ui.draw_line(mid+Vector2(-15,11),mid+Vector2(15,-11),CORAL,2.,true)
  "listen":
   _speaker(mid-Vector2(43,0),ink,false)
   _text(_t(label),mid+Vector2(12,0),r.size.x-39.,font,ink)
  _:
   _text(_t(label),mid,r.size.x-14.,font,ink)

func draw(g, v: Dictionary, hot: Dictionary):
 _g = g
 _zh = v.zh
 var area: Rect2 = v.area
 _box(Rect2(area.end.x,0.,v.field.size.x-area.size.x,v.field.size.y),NAVY,0)
 if not v.quiz:
  var dock: Rect2 = hot["baggage:flight:0"]
  _box(Rect2(dock.position-Vector2(113.,3.),Vector2(401.,48.)),GLASS,12)
  _text(_t("Flights"),dock.position+Vector2(-56.,21.),100.,15,CLOUD)
 if v.drag_id != "":
  var pos: Vector2 = area.position + area.size * v.drag_uv
  var radius := clampf(area.size.y*.13,58.,96.)
  var inside := pos.distance_to(v.desk) <= radius
  var color := AQUA if inside else GOLD
  g.ui.draw_circle(v.desk,radius,Color(color,.22))
  g.ui.draw_arc(v.desk,radius,0,TAU,64,color,3.,true)
  _box(Rect2(v.desk-Vector2(55,16),Vector2(110,32)),color,12)
  _text(_t("Drop here"),v.desk,100.,15,INK)
 elif not v.done and not v.quiz:
  var cue := "Tap a bag or drag it to the desk." if v.held == "" else "Drag to rotate the bag."
  var length := 274. if v.held == "" else 198.
  var strip := Rect2(hot["baggage:exit"].position.x,area.end.y-50.,length,36.)
  _box(strip,GLASS,18)
  _text(_t(cue),strip.get_center(),length-18.,15,ICE)
 _heading(v)
 _passenger(v)
 if v.done: _result(v)
 elif v.quiz: _quiz(v)
 else: _inspection(v)
 for action in hot:
  _button(v,action.trim_prefix("baggage:"),hot[action])
 _g = null

func _heading(v: Dictionary):
 var icon := Vector2(_x+13.,29.)
 _box(Rect2(icon-Vector2(5,12),Vector2(10,7)),GOLD,2)
 _box(Rect2(icon-Vector2(12,7),Vector2(24,17)),GOLD,3)
 for i in [-1,1]:
  _g.ui.draw_line(icon+Vector2(6*i,-7),icon+Vector2(6*i,10),NAVY,2.)
 _text(entry_label(_zh),Vector2(_x+34.,28.),_w-97.,21,ICE,0)
 _text("%02d / %02d" % [v.case_index+1,v.total],Vector2(_x+_w,29.),62.,15,GOLD,2)
 var step: float = (_w+6.)/v.total
 for i in v.total:
  var color := SLATE
  if i < v.score: color = AQUA
  elif i == v.case_index: color = GOLD
  _box(Rect2(_x+i*step,49.,step-6.,4.),color,2)

func _passenger(v: Dictionary):
 var h := 154.+_extra*.4
 var c := _x+_w*.5
 var paper := Rect2(_x,65.,_w,h)
 _box(paper,ICE,13)
 _text(v.name,Vector2(_x+14.,90.),_w-154.,22,INK,0)
 # Without captions, show the staff question and a visual pattern, but
 # leave the passenger's reply to listening. Muting restores the text.
 var captions: bool = v.muted or v.get("captions",true)
 var line: String = v.line
 if not captions:
  match v.phrase:
   "ask", "correction": line = "What are the last two digits?"
   "detail": line = "What does it look like?"
   "given": line = "Is this your bag?"
   "delayed": line = "Can we call you when it arrives?"
   _: line = "How can I help you?"
 var words := line.split(" ",false)
 var first := ""
 var second := ""
 for word in words:
  if first.length() < line.length()*.5-3: first += (" " if first != "" else "")+word
  else: second += (" " if second != "" else "")+word
 var scale := clampi(roundi(17.+_extra*.012),17,20)
 var centre := 139.+_extra*.175
 _text(first,Vector2(c,centre-11.),_w-23.,scale,INK)
 _text(second,Vector2(c,centre+11.),_w-23.,scale,INK)
 var progress := 1. if v.muted else clampf(v.played/maxf(v.duration,.01),0.,1.)
 var y := paper.end.y-47.
 _g.ui.draw_dashed_line(Vector2(_x+5.,y),Vector2(_x+_w-5.,y),Color("93b7b8"),1.,4.)
 for side in [_x,_x+_w]: _g.ui.draw_circle(Vector2(side,y),5.,NAVY)
 if v.speaking:
  _box(Rect2(_x+10.,y-1.,maxf(2.,(_w-20.)*progress),3.),SEA,1)
 var b = v.request
 var row := Vector2(c,y+23.)
 if v.phrase in ["ask","correction"]:
  # The spoken pair is split into words, never converted to an integer.
  # The numeric alternatives in the quiz have to be decoded from English.
  var digits := _digits(b.tag)
  var strap := _t(b.strap)+("" if _zh else " ")+_t("strap")
  _strap(Vector2(_x+20.,row.y),b.strap,b.pattern)
  _text(strap if captions else _t("strap"),Vector2(_x+36.,row.y),_w-179.,14,INK,0)
  for i in 2:
   var tile := Rect2(_x+_w-139.+i*65.,row.y-15.,60.,30.)
   var revealed: bool = progress >= .66+.16*i or not v.speaking
   _box(tile,Color("c4ede0") if revealed else Color("dde8ea"),6)
   var hint: String = digits[i] if revealed else "..."
   _text(hint if captions else "?",tile.get_center(),54.,15,SEA)
 elif v.done:
  _text(v.flight+"   /   "+_t("Closed")+"  %d / %d" % [v.score,v.total],row,_w-20.,15,SEA)
 else:
  if not captions:
   _strap(Vector2(_x+20.,row.y),b.strap,b.pattern)
   _text(v.flight,Vector2(_x+42.,row.y),_w-55.,15,SEA,0)
   return
  var description := _t(b.size)+"  "+_t(b.color)
  if v.detail: description += "  "+_t(b.material)+"  "+_t(b.pattern)
  elif v.waiting != "": description += "   /   "+_t("Also waiting")+"  "+v.waiting
  _g.ui.draw_circle(Vector2(_x+19.,row.y),7.,SWATCH[b.color])
  _text(description,Vector2(_x+34.,row.y),_w-43.,14,SEA,0)

func _strap(c: Vector2, color: String, pattern: String):
 # Match the woven markings on each case, including in monochrome.
 _box(Rect2(c-Vector2(11,15),Vector2(22,30)),SWATCH[color],4)
 var thread := INK if color in ["orange","yellow","green"] else ICE
 match pattern:
  "stripe":
   for j in [-7,0,7]:
    _g.ui.draw_line(c+Vector2(-7,j+3),c+Vector2(7,j-3),thread,2.5,true)
  "star":
   var points := PackedVector2Array()
   for i in 10:
    var radius := 8.5 if i%2 == 0 else 4.
    points.append(c+Vector2.UP.rotated(i*TAU/10.)*radius)
   _g.ui.draw_colored_polygon(points,thread)
  "dots":
   for j in [-8,0,8]:
    _g.ui.draw_circle(c+Vector2(0,j),2.5,thread)

func _inspection(v: Dictionary):
 var top := 284.+_extra*.4
 var h := 93.+_extra*.6
 var c := _x+_w*.5
 var message: String = MESSAGES.get(v.event,"Ask for the last two digits.")
 var bad: bool = v.event in ["other_owner","wrong_flight","wrong_tag"] or v.event.begins_with("need_")
 if v.cleared and v.held == "" and not bad: message = MESSAGES.cleared
 elif v.held != "" and v.event in ["ask","detail","flip"]:
  message = MESSAGES.flip if v.flipped else MESSAGES.take
 _box(Rect2(_x,top,_w,h),Color("18394f"),10)
 var y := top+h*.27
 if v.held != "":
  _text(_t("Bag tag"),Vector2(_x+12.,y),_w*.38,14,CLOUD,0)
  var tag := "%s   %s" % [v.item.flight,v.item.tag] if v.flipped else "----    ------"
  _text(tag,Vector2(_x+_w-12.,y),_w*.57,19,AQUA if v.verified else ICE,2)
 elif v.cleared:
  _text(_t("All bags unloaded"),Vector2(c,y),_w-15.,17,AQUA)
 else:
  _text(_t("Claim check"),Vector2(_x+12.,y),_w*.42,15,CLOUD,0)
  _text(v.flight+"   /   "+v.name,Vector2(_x+_w-12.,y),_w*.52,17,ICE,2)
 _g.ui.draw_line(Vector2(_x+11.,top+h*.52),Vector2(_x+_w-11.,top+h*.52),Color("36566b"),1.)
 _text(_t(message),Vector2(c,top+h*.76),_w-18.,15,CORAL if bad else AQUA)
 if _extra > 150. and v.held != "" and v.flipped:
  # Tall layouts can show the matching claim stub after verification.
  var stub: String = v.flight+"   "+(v.request.tag if v.verified else "------")
  _text(_t("Claim check"),Vector2(_x+12.,y+32.),_w*.38,14,CLOUD,0)
  _text(stub,Vector2(_x+_w-12.,y+32.),_w*.57,16,CLOUD,2)

func _quiz(v: Dictionary):
 var c := _x+_w*.5
 var mid := 298.+_extra*.7
 _text(_t("Which two digits did you hear?"),Vector2(c,mid-21.),_w-5.,18,ICE)
 for i in 2:
  var tile := Rect2(c-49.+52.*i,mid+2.,46.,44.)
  _box(tile,SLATE,8)
  _text("?",tile.get_center(),30.,23,GOLD)
 if v.correction:
  _text(_t("Try again. Listen to the order."),Vector2(c,mid+62.),_w,15,CORAL)

func _result(v: Dictionary):
 var c := _x+_w*.5
 var mid := 313.+_extra*.7
 _box(Rect2(_x,mid-76.,_w,160.),Color("18394f"),12)
 _text(_t("Delay report" if v.delayed else "Bag returned"),Vector2(c,mid-49.),_w-18.,20,GOLD if v.delayed else AQUA)
 _text(v.report if v.delayed else v.flight+"    "+v.request.tag,Vector2(c,mid-13.),_w-20.,24,ICE)
 for i in 2:
  var x := _x+_w*(.25+.5*i)
  _text(_t("Returned" if i==0 else "Delayed"),Vector2(x,mid+29.),_w*.45,14,CLOUD)
  _text(str(v.returned if i==0 else v.reports),Vector2(x,mid+55.),_w*.45,19,ICE)

extends RefCounted
const HolidayText=preload("res://scripts/features/bay34/language.tres")

const Garden = preload("../rules/garden.gd")
const Symbols = preload("symbols.gd")
const ZH = preload("res://assets/coast/bay34/greenhouse/feedback/care.tres")
const GREEN = Color("174c44")
const TEAL = Color("257968")
const BUTTER = Color("ffcf68")
const PAPER = Color("fff9e9")
const MINT = Color("d8efdc")
const BLUE = Color("3686a9")
const CORAL = Color("c65332")
const SEEDS = ["Mint", "Strawberry", "Daisy"]
const GROWTH = ["Seeds", "Sprout", "Growing", ["New leaves", "In bloom", "Buds"], "Ready"]
const KEYS = {KEY_W:"water", KEY_H:"harvest", KEY_S:"shade", KEY_V:"vent", KEY_L:"lang",
 KEY_ESCAPE:"exit", KEY_B:"exit", KEY_SLASH:"help", KEY_1:"plant0", KEY_2:"plant1", KEY_3:"plant2"}
const ERRORS = {"rollback":"Saved progress is ahead of today.", "invalid":"Cannot read this garden.",
 "save":"Save failed. Nothing changed.", "changed":"Garden changed. Please try again.",
 "occupied":"Choose an empty pot.", "empty":"Plant a seed first.", "full":"Already watered.",
 "ready":"No need to water. Pick it!", "unripe":"Not ready to pick yet.",
 "same":"Choose another pot.", "limit":"Harvest limit reached."}
const EVENTS = {"plant":"Seeds planted", "water":"Watered", "move":"Pots swapped", "harvest":"Harvested!", "rest":"Good morning!"}
var _zh := false
var _first := true
var hint := false
var _held := ""
var _from := -1
var _start := Vector2.ZERO
var _pull := 0.
var _time := 0.
var _guard := 0.

static func entrance(g, box: Rect2):
 g.card(box, BUTTER, 22, 3)
 var label = "Balcony · Greenhouse"
 if g.language.chinese: label = str(ZH.get_message(label))
 Symbols.seed(g.ui,box.position+Vector2(22,22),0)
 g.raw_txt(label,box.get_center().x+14.,box.get_center().y,17,GREEN,1,box.size.x-46)

func _t(line: String) -> String:
 return str(ZH.get_message(line)) if _zh else line

func _at(a, p: Vector2) -> String:
 for id in a.hot:
  if a.hot[id].has_point(p): return id
 return ""

func _pot(a, p: Vector2) -> int:
 var best := -1
 var radius := clampf(a.area.size.y * .16,76.,110.)
 for i in a.centers.size():
  var delta: Vector2 = p - a.centers[i]
  if delta.y < 0.: delta.y *= .74
  if delta.length() < radius:
   best = i
   radius = delta.length()
 return best

func cancel(a):
 _held = ""
 _from = -1
 _pull = 0.
 if not a.spec.is_empty():
  a.spec.drag = -1
  a.spec.pour = 0.
  a.spec.pointer = Vector2.ZERO

func _run(a,id: String):
 if id == "help":
  hint = not hint
 elif id.begins_with("plant"):
  if _guard <= 0.: a.command("plant",int(id.right(1)))
 elif id != "":
  # A second tap on the harvest button must not sow the newly exposed seeds.
  if a.command(id) and id == "harvest": _guard = .42

func pointer(a, kind: String, p: Vector2):
 if kind == "cancel":
  cancel(a)
  return
 if kind == "down":
  cancel(a)
  _held = _at(a,p)
  _start = p
  if _held == "": _from = _pot(a,p)
  return
 var delta = p - _start
 var tap = delta.length() <= 14.
 if kind == "move":
  a.spec.pointer = p
  if _from >= 0 and not tap: a.spec.drag = _from
  elif _held == "water":
   _pull = clampf(-delta.y/36.,0.,1.)
   a.spec.pour = _pull
  elif _held == "shade": _pull = clampf(delta.length()/36.,0.,1.)
 elif kind == "up":
  var id = _held
  var first = _from
  cancel(a)
  if first >= 0:
   var last = _pot(a,p)
   if last < 0 or _at(a,p) != "": return
   if not a.command("select",first): return
   if last != first: a.command("move",last)
  elif id == "shade" and delta.length() >= 26.: _run(a,id)
  elif id == "water" and -delta.y >= 26.: _run(a,id)
  elif tap and _at(a,p) == id: _run(a,id)

func key(a, code: int):
 cancel(a)
 var i = a.spec.selected
 match code:
  KEY_LEFT, KEY_RIGHT:
   a.command("select",posmod(i + (1 if code == KEY_RIGHT else -1),6))
  KEY_UP, KEY_DOWN: a.command("select",(i + 3) % 6)
  KEY_SPACE, KEY_ENTER: _run(a,"harvest" if a.spec.pots[i].issue == "ready" else "water")
  _:
   if KEYS.has(code): _run(a,KEYS[code])

func tick(_a, dt):
 _time += dt
 _guard = maxf(0., _guard - dt)

func draw(g,a):
 if _first or _zh != g.language.chinese:
  _first = false
  _zh = g.language.chinese
  hint = _zh
 a.hot.clear()
 var s = a.spec
 var area: Rect2 = a.area
 var w = clampf(area.size.x*.271,265.,328.)
 var l = area.position.x + maxf(14., g.margin-7.)
 var x = area.end.x - maxf(14.,g.margin-7.) - w
 var h = 462.
 var y = area.get_center().y - h*.5
 var top = area.position.y + 14.
 var bottom = area.end.y - 63.
 _button(g,a,"exit",Rect2(l,top,46,44),"←",PAPER)
 var day = _t("Day %d") % int(s.today)
 var stock = _t("Trial · No rewards or saves") if s.trial else _t("Picked  %d") % int(s.harvests)
 var span = 288. if s.trial else 216.
 g.card(Rect2(l+55,top,span,44),GREEN,22,3)
 g.raw_txt(day,l+98,top+22,17,PAPER,1,72)
 g.raw_txt(stock,l+55+(span+81)*.5,top+22,15,BUTTER,1,span-93)
 var total = 486. if s.can_rest else 316.
 var cx = (l+x)*.5
 var start = cx-total*.5
 _button(g,a,"shade",Rect2(start,bottom,153,48),_t("Raise shade" if s.shade else "Draw shade"),MINT if s.shade else PAPER)
 _button(g,a,"vent",Rect2(start+163,bottom,153,48),_t("Close window" if s.vent else "Open window"),MINT if s.vent else PAPER)
 if s.can_rest: _button(g,a,"rest",Rect2(start+326,bottom,160,48),_t("Sleep till morning"),GREEN)
 _markers(g,a)
 g.card(Rect2(x,y,w,h),PAPER,23,6,Color("fffef8"),2)
 var p = s.pots[s.selected]
 var name = "Empty pot" if p.crop < 0 else SEEDS[p.crop]
 g.raw_txt(_t("Care card   /   %02d") % (s.selected+1),x+18,y+22,14,TEAL,0,w-115)
 g.raw_txt(_t(name),x+17,y+49,25,GREEN,0,w-109)
 _button(g,a,"lang",Rect2(x+w-86,y+13,73,42),"English" if _zh else str(HolidayText.get_message("Chinese")),MINT)
 _meters(g,p,x,y,w)
 _advice(g,a,p,x+12,y+137,w-24)
 if p.crop < 0:
  for i in 3:
   var row = Rect2(x+14,y+287+i*55,w-28,47)
   var good = p.light >= Garden.MIN_LIGHT[i] and p.light <= Garden.MAX_LIGHT[i]
   _button(g,a,"plant"+str(i),row,_t(SEEDS[i]),MINT if good else Color("eee6cf"))
   var v = row.get_center().y
   Symbols.seed(g.ui,Vector2(row.position.x+24,v),i)
   Symbols.sun(g.ui,Vector2(row.end.x-51,v))
   var low = Garden.MIN_LIGHT[i]
   var high = Garden.MAX_LIGHT[i]
   g.raw_txt(str(low) if low == high else "%d–%d"%[low,high],row.end.x-11,v,15,GREEN,2,32)
 else:
  _button(g,a,"water",Rect2(x+14,y+287,w-28,53),_t("Water plant"),Color("cde8ed") if p.stage != 4 else Color("eee6cf"))
  _button(g,a,"harvest",Rect2(x+14,y+351,w-28,53),_t("Harvest"),BUTTER if p.stage == 4 else Color("eee6cf"))
  g.raw_txt(_t("Drag or tap to adjust shade." if p.stage == 4 else "Drag up to pour, or tap."),x+w*.5,y+432,14,TEAL,1,w-29)
 _feedback(g,a,cx,top+71.)

func _button(g,a,id,box: Rect2,line,bg):
 a.hot[id] = box
 var pressed = _held == id
 if pressed: box.position.y += 2
 g.card(box,bg,mini(20,int(box.size.y*.4)),1 if pressed else 3)
 var icon = id in ["shade","vent","rest","water","harvest"]
 var shift = 13 if icon else 0
 var c = box.get_center()
 if icon:
  Symbols.issue(g.ui,Vector2(box.position.x+22,c.y),id)
 if id.begins_with("plant"): shift = -9
 var room = box.size.x - (112 if shift<0 else 46 if icon else 16)
 g.raw_txt(line,c.x+shift,c.y,25 if id == "exit" else 17,PAPER if bg == GREEN else GREEN,1,room)
 if pressed and id in ["shade","water"] and _pull > .0:
  g.card(Rect2(box.position.x+15,box.end.y-7,maxf(5.,(box.size.x-30)*_pull),4),TEAL,2,0)

func _meters(g,p,x,y,w):
 var stage = "Pick a seed" if p.crop < 0 else GROWTH[p.stage]
 if stage is Array: stage = stage[p.crop]
 g.raw_txt(_t(stage),x+18,y+82,16,TEAL,0,w-145)
 for i in 5:
  var on = p.crop >= 0 and i <= p.stage
  g.card(Rect2(x+w-123+21*i,y+79,17,7),TEAL if on else Color("e0d8be"),3,0)
 for k in 2:
  var left = x+18+(w-25.)*.5*k
  var amount = p.water if k else p.light
  if k: Symbols.drop(g.ui,Vector2(left+7,y+113))
  else: Symbols.sun(g.ui,Vector2(left+7,y+113))
  g.raw_txt(_t("Water" if k else "Light"),left+20,y+113,15,GREEN,0,(w-25.)*.5-81)
  for j in 3:
   g.ui.draw_circle(Vector2(left+(w-25.)*.5-52.+17*j,y+113),6.,(BLUE if k else BUTTER) if j<amount else Color("e0d8be"),true,-1,true)

func _advice(g,a,p,x,y,w):
 var lines = ["Growing well","Keep the soil moist.","Look again tomorrow."]
 match p.issue:
  "dry": lines = ["Needs water","The soil is dry.","Water it to start growth."] if p.stage == 0 else ["Needs water","The leaves are wilting.","Water the soil to revive it."]
  "hot": lines = ["Too bright","Mint likes soft light.","Draw the shade or move it."]
  "dim":
   var advice = "Move it to the back row."
   if a.spec.shade:
    advice = "Raise the shade." if p.light+1 >= Garden.MIN_LIGHT[p.crop] else "Raise the shade and move it."
   lines = ["Too dark","Give it more sunlight.",advice]
  "air": lines = ["Needs fresh air","Open the window.","Fresh air helps it grow."]
  "ready": lines = ["Ready to pick","Time to harvest!","Then plant a new seed."]
  "empty":
   var picks = ["Raise the shade.","Try mint here.","Try mint or a daisy.","Try a strawberry or a daisy."]
   lines = ["Sun guide","Check the light in this pot.",picks[p.light]]
 var color = CORAL if p.issue in ["dry","dim","hot","air"] else TEAL
 g.card(Rect2(x,y,w,136),color.lightened(.85),15,0)
 g.raw_txt(_t(lines[0]),x+11,y+24,16,color,0,w-91)
 _button(g,a,"help",Rect2(x+w-73,y+4,66,42),_t("Hide") if hint else str(HolidayText.get_message("Show translation")),BUTTER if hint else PAPER)
 # The learner keeps both English lines in view when revealing the translation.
 for j in 2:
  var sentence = lines[j+1]
  g.raw_txt(sentence,x+11,y+(55+j*20 if hint else 58+j*23),16,GREEN,0,w-22)
  if hint:
   g.raw_txt(str(ZH.get_message(sentence)),x+11,y+97+j*20,15,color.darkened(.12),0,w-22)
 if not hint:
  g.raw_txt(_t("Drag a pot to swap places."),x+11,y+111,15,color,0,w-22)

func _markers(g,a):
 for i in a.centers.size():
  # Keep the back row labels on the clay, clear of the near foliage.
  var pos:Vector2 = a.centers[i]+(Vector2(14,25) if i < 3 else Vector2(0,37))
  var selected = a.spec.selected == i
  var reason = a.spec.pots[i].issue
  var problem = reason not in ["","empty"]
  var width = 56. if problem else 30.
  var chip = Rect2(pos-Vector2(width*.5,15),Vector2(width,30))
  g.card(chip,BUTTER if selected else GREEN,15,2,PAPER if selected else null,2)
  g.raw_txt(str(i+1),chip.position.x+15,pos.y,15,GREEN if selected else PAPER,1,20)
  if problem:
   var dot = pos+Vector2(13,0)
   g.ui.draw_circle(dot,12.,PAPER,true,-1.,true)
   Symbols.issue(g.ui,dot,reason)
  if selected:
   var head = pos-Vector2(0,25+sin(_time*3.)*2.)
   g.ui.draw_colored_polygon(PackedVector2Array([head+Vector2(-6,0),head+Vector2(6,0),head+Vector2(0,7)]),BUTTER)
  if a.spec.drag >= 0 and i != a.spec.drag and i == _pot(a,a.spec.pointer):
   g.ui.draw_arc(a.centers[i],46.,0,TAU,48,BUTTER,3.5,true)

func _feedback(g,a,cx,cy):
 var line = ""
 if a.spec.invalid: line = ERRORS.invalid
 elif a.spec.today < a.spec.day: line = ERRORS.rollback
 elif a.spec.drag >= 0:
  var target = _pot(a,a.spec.pointer)
  line = "Release to swap." if target >= 0 and target != _from else "Move it to the other pot."
 elif _pull > .1: line = ("Release to water." if _held=="water" else "Release to adjust.") if _pull >= 26./36. else "Pull further."
 elif a.notice > 0.:
  if a.error != "": line = ERRORS.get(a.error,ERRORS.invalid)
  elif a.event == "harvest" and a.spec.trial: line = "Trial harvest · Not saved"
  else: line = EVENTS.get(a.event,"")
 if line.is_empty(): return
 var label = _t(line)
 var w = clampf(44.+g.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x,120.,362.)
 g.card(Rect2(cx-w*.5,cy-17,w,34),GREEN,17,2)
 g.raw_txt(label,cx,cy,16,PAPER,1,w-23)

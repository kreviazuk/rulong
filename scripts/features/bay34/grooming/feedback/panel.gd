extends "motifs.gd"
const HolidayText=preload("res://scripts/features/bay34/language.tres")

const Words = preload("res://assets/coast/bay34/grooming/feedback/zh.tres")
const PHASES = {"welcome":"Welcome", "inspect":"Coat check", "wash":"Bath", "dry":"Blow-dry",
 "brush":"Brush", "style":"Style", "review":"Mirror time"}
const ZONES = {"back":"Back", "side":"Side", "paws":"Paws", "tail":"Tail"}
const GLASS = Color("143941eb")
const AQUA = Color("d2f1df")
const PAPER = Color("fffaeef5")
const TRACK = Color("dfdacc")
var hot:Dictionary = {}
var blocked:Array[Rect2] = []
var zh := false
var pressed := ""

func hit(p:Vector2) -> String:
 for op in hot:
  if hot[op].has_point(p): return op
 for rect in blocked:
  if rect.has_point(p): return "block"
 return ""

func center(op:String) -> Vector2:
 return hot[op].get_center() if hot.has(op) else Vector2.INF

func key(event:InputEventKey) -> String:
 if event.echo or not event.pressed: return ""
 match event.keycode:
  KEY_ESCAPE: return "exit"
  KEY_ENTER, KEY_SPACE: return "next"
  KEY_H: return "help"
  KEY_LEFT: return "left"
  KEY_RIGHT: return "right"
  KEY_HOME: return "home"
  KEY_TAB: return "switch"
  KEY_1: return "coral" if hot.has("coral") else "soap"
  KEY_2: return "mint" if hot.has("mint") else "rinse"
  KEY_3: return "gold"
  KEY_F: return "direction"
  KEY_C: return "calm"
  KEY_R: return "again"
 return ""

func motion_op(delta:Vector2, grain:Vector2) -> Dictionary:
 # Measured in logical points, so a low-resolution surface needs no extra passes.
 return {"amount":minf(.13,delta.length()/250.), "with_grain":delta.normalized().dot(grain) >= .15}

func _t(text:String) -> String:
 return Words.get_message(text) if zh else text

func draw_entry(g, rect:Rect2, busy:bool):
 zh = g.language.chinese
 var c = rect.get_center()
 g.card(rect,PAPER if busy else JADE,20,4,MILK,2)
 var x = rect.position.x
 var ink = INK if busy else MILK
 g.ui.draw_circle(Vector2(x+33,c.y),20.,TRACK if busy else SUN,true,-1,true)
 paw(g.ui,Vector2(x+33,c.y),INK)
 g.raw_txt(_t("Grooming studio"),x+65,c.y-11,18,ink,0,143)
 g.raw_txt(_t("Finish your outing first" if busy else "Bath, brush & style"),x+65,c.y+11,14,ink,0,162)
 if not busy:
  g.card(Rect2(x+207,c.y-21,23,23),AQUA,7,0)
  g.raw_txt("G",x+218,c.y-10,14,JADE,1)

func draw(g,a):
 hot.clear()
 blocked.clear()
 zh = g.language.chinese
 pressed = a.action
 var s = a.state
 var inset:float = maxf(16.,g.margin)
 _header(g,s,inset)
 if s.phase == "welcome" or s.help:
  _card(g,s,inset)
 elif s.phase == "inspect" or s.tool != "":
  _chart(g,s,inset)
 var hidden = _marks(g,a)
 _footer(g,s,inset,hidden)

func _header(g,s,inset):
 var pet = s.profile
 var kind = ("Kitten" if pet.young else "Cat") if pet.species == "cat" else ("Puppy" if pet.young else "Dog")
 var plate = Rect2(inset,12,174,54)
 blocked.append(plate)
 g.card(plate,PAPER,20,3)
 var badge = Vector2(inset+28,39)
 g.ui.draw_circle(badge,19.,JADE,true,-1,true)
 paw(g.ui,badge,MILK)
 g.raw_txt(pet.name,inset+55,28,19,INK,0,106)
 g.raw_txt(_t("Studio guest" if pet.demo else kind),inset+55,49,14,JADE,0,106)
 var x = g.view.x*.5
 var center_box = Rect2(x-112,12,224,54)
 blocked.append(center_box)
 g.card(center_box,GLASS,20,3)
 g.raw_txt(_t(PHASES[s.phase]),x,29,19,MILK,1,202)
 var current:int = PHASES.keys().find(s.phase)
 for i in PHASES.size():
  g.card(Rect2(x-89+i*26,49,22,5),SUN if i==current else SEA if i<current else Color("567676"),3,0)
 var mood = "Relaxed" if s.comfort > .63 else "Uneasy"
 if s.relax > 0: mood = "Settling"
 if s.tense: mood = "Shaking!" if s.shake > 0 else "Nervous"
 var color = ROSE if s.tense else (SUN if s.comfort <= .63 else JADE)
 x = g.view.x-inset-213
 var meter = Rect2(x,12,149,54)
 blocked.append(meter)
 g.card(meter,PAPER,20,3)
 heart(g.ui,Vector2(x+24,32),ROSE)
 g.raw_txt(_t(mood),x+44,30,17,INK,0,94)
 g.card(Rect2(x+17,47,115,6),TRACK,3,0)
 g.card(Rect2(x+17,47,maxf(6,s.comfort*115),6),color,3,0)
 _button(g,"exit","",x+159,12,54,MILK,"exit",54)

func _card(g,s,inset):
 # The order stays in English in either locale. Its own toggle opens the gloss.
 var gloss = s.help
 var air = "Gentle air, please." if s.preferred == 0 else "Blow straight at my coat."
 var request = "I'd like a coral scarf." if s.wanted == "coral" else "I'd like a mint scarf."
 var box = Rect2(inset,88,184,217 if gloss else 170)
 blocked.append(box)
 g.card(box,PAPER,17,4,MILK)
 var x = inset+92
 g.card(Rect2(x-27,81,54,14),SUN,5,1)
 g.raw_txt(_t("Appointment"),x,116,17,JADE,1,164)
 g.ui.draw_dashed_line(Vector2(inset+13,134),Vector2(inset+171,134),Color("c5bcab"),1.5,4.)
 icon(g,Vector2(x,155),"direction",JADE)
 g.raw_txt(air,x,178,16,INK,1,168)
 if gloss: g.raw_txt(Words.get_message(air),x,199,14,JADE,1,167)
 var y = 230 if gloss else 208
 scarf(g.ui,Vector2(x,y),SCARVES[s.wanted])
 g.raw_txt(request,x,y+25,16,INK,1,168)
 if gloss: g.raw_txt(Words.get_message(request),x,y+47,14,JADE,1,167)

func _chart(g,s,inset):
 var box = Rect2(inset,86,143,173)
 blocked.append(box)
 g.card(box,PAPER,17,3)
 for i in ZONES.size():
  var area = ZONES.keys()[i]
  var z = s.zones[area]
  var selected = area == (s.hover if s.hover != "" else s.target)
  var v = 0.
  match s.phase:
   "wash": v = .5*(1.-z.dirt) if z.dirt > 0 else 1.-.5*z.foam
   "dry": v = 1.-z.wet
   "brush": v = z.brush
  var y = 109+40*i
  if selected: g.card(Rect2(inset+6,y-17,131,38),AQUA,11,0)
  g.raw_txt(_t(ZONES[area]),inset+16,y-3,16,INK,0,86)
  if v >= 1.: icon(g,Vector2(inset+117,y-3),"done",JADE)
  elif selected: g.ui.draw_circle(Vector2(inset+117,y-3),5.,JADE,true,-1,true)
  g.card(Rect2(inset+16,y+10,111,5),TRACK,2,0)
  if v>0: g.card(Rect2(inset+16,y+10,maxf(5.,v*111),5),JADE if v>=1 else Color("e39535"),2,0)

func _marks(g,a) -> bool:
 var s = a.state
 var inspect = s.phase == "inspect"
 if s.tense or (s.target=="" and not inspect): return false
 var area = s.hover if s.hover!="" and s.dragging else s.target
 var hidden = false
 for zone in ZONES:
  if not inspect and zone!=area: continue
  var p:Vector2 = a.art.point(zone)
  if not p.is_finite() or hit(p)!="":
   hidden = true
   continue
  if s.tool=="brush":
   var d:Vector2 = a.art.grain(zone)
   var at = p + d*4.*sin(s.elapsed*4.)
   arrow(g.ui,at,d,INK,7.)
   arrow(g.ui,at,d,SUN,3.5)
  elif not s.dragging:
   var radius = 10. if inspect else 15.+sin(s.elapsed*4.)*2.
   g.ui.draw_circle(p,radius,INK,false,4.5,true)
   g.ui.draw_circle(p,radius,MILK if inspect else SUN,false,2.5,true)
   g.ui.draw_circle(p,3.,MILK,true,-1,true)
 return hidden

func _guidance(s,hidden) -> String:
 if s.tense: return "Lift your finger, then tap Reassure."
 match s.hint:
  "soap": return "Tap Lather to wash the muddy spots first."
  "rinse": return "Tap Rinse to wash out the suds."
  "direction": return "Tap the fan to switch to direct air." if s.preferred==1 else "Tap the fan to switch to gentle air."
  "scarf": return "Try the color on the appointment card."
 if hidden: return "Tap the camera to bring this spot into view."
 match s.phase:
  "welcome": return "Drag the background to turn the view."
  "inspect": return "Four muddy spots. Find the rings on the coat."
  "wash": return "Rub the ring to work up a lather." if s.tool=="soap" else "Drag the shower over the suds."
  "dry": return "Sweep the dryer over the damp fur."
  "brush": return "Wrong way! Brush with the arrow." if s.hint=="grain" else "Follow the arrow. Lift and repeat."
  "style": return "Tap a scarf to try it on." if s.scarf=="" else "A perfect match! Take a look in the mirror."
  _: return "Clean, fluffy and ready to go!"

func _button(g,op,label,x,y,w,tint,symbol="",height=50):
 var rect = Rect2(x,y,w,height)
 hot[op] = rect
 if pressed==op: rect.position.y+=2
 var ink = MILK if tint==JADE else INK
 var c = rect.get_center()
 g.card(rect,tint,17,1 if pressed==op else 4,MILK if tint==JADE else Color("e7e1cd"),1)
 if symbol!="":
  icon(g,Vector2(x+25,c.y) if label!="" else c,symbol,ink)
 if label!="":
  var pad = 15 if symbol!="" else 0
  g.raw_txt(_t(label),c.x+pad,c.y-1,17,ink,1,w-18-pad*2)

func _footer(g,s,inset,hidden):
 var y = g.view.y-65
 var x = g.view.x*.5
 for i in 3:
  var id = ["left","home","right"][i]
  _button(g,id,"",inset+i*53,y,48,SUN if hidden and i==1 else MILK,id)
 var gloss = str(HolidayText.get_message("Chinese tips")) if s.phase=="welcome" else str(HolidayText.get_message("Card with hint"))
 if s.help: gloss = "English only" if s.phase=="welcome" else "Hide card"
 _button(g,"help",gloss,g.view.x-inset-148,y,148,AQUA if s.help else MILK)
 var hint = _t(_guidance(s,hidden))
 var width = clampf(g.FONT.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+38,240,g.view.x*.54)
 var caption = Rect2(x-width*.5,y-43,width,35)
 g.card(caption,GLASS,16,2)
 g.raw_txt(hint,x,y-26,17,SUN if s.tense else MILK,1,width-24)
 match s.phase:
  "welcome":
   var many = s.count > 1
   if many: _button(g,"switch","Next pet",x-154,y,144,MILK,"switch")
   _button(g,"next","Say hello",x+2 if many else x-76,y,152,SUN,"next")
  "inspect":
   _button(g,"next","Start bath",x-90,y,180,SUN,"soap")
  "wash","dry","brush":
   var size = {"wash":416,"dry":334,"brush":150}[s.phase]
   var left = x-size*.5
   if s.phase=="wash":
    for i in 2:
     var op = "soap" if i==0 else "rinse"
     var bg = JADE if s.tool==op else SUN if s.hint==op else MILK
     _button(g,op,"Lather" if i==0 else "Rinse",left+i*132,y,121,bg,op)
   elif s.phase=="dry":
    _button(g,"direction","Gentle air" if s.direction==0 else "Direct air",left,y,172,
     JADE if s.direction==s.preferred else SUN,"direction")
   _button(g,"calm","Reassure",x+size*.5-150,y,150,SUN if s.tense else MILK,"calm")
  "style":
   for i in 3:
    var op = SCARVES.keys()[i]
    _button(g,op,op.capitalize(),x-261+i*118,y,108,JADE if s.scarf==op else MILK,op)
   _button(g,"next","To the mirror",x+95,y,166,SUN if s.scarf==s.wanted else MILK,"next")
  "review":
   _button(g,"again","New visit",x-157,y,150,MILK,"again")
   _button(g,"done","All done",x+7,y,150,SUN,"done")

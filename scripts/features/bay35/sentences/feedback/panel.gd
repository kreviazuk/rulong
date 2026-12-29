extends RefCounted

const Words = preload("res://assets/coast/bay35/sentences/feedback/words.tres")
const Clues = preload("res://data/zh/clues.json")
const ROOMS = {
 "kitchen":["Kitchen","cup"],"classroom":["Classroom","book"],"beach":["Beach","sun"]
}
const INK = Color("153f43")
const PINE = Color("09695f")
const HUSH = Color("486966")
const PAPER = Color("fffbef")
const MILK = Color("fffefa")
const LINEN = Color("eee7d6")
const MINT = Color("c7efdb")
const GOLD = Color("ffca56")
const CORAL = Color("ffd6bc")
const RUST = Color("983720")
const GLASS = Color("103c40ec")
var _zh = false
var _x = 0.
var _y = 0.
var _w = 0.
var _h = 0.

static func entry_label(g):
 return String(Words.get_message("3D Sentences")) if g.language.chinese else "3D Sentences"

func _t(en):
 return String(Words.get_message(en)) if _zh else en

func _button(g,a,id,r,label,bg=LINEN,fg=INK,size=17,icon=""):
 var key = a.PREFIX+id
 var down = a.controls.pressed == key and not a.controls.dragging
 if id != "":a.hot[key] = r
 if down:r.position.y += 2
 g.card(r,bg,mini(16,int(r.size.y*.34)),0 if down or id == "" else 2)
 var c = r.get_center()
 var offset = 0
 if icon != "":
  offset = 14
  g.pic(icon,r.position.x+20,c.y,27)
 g.raw_txt(label,c.x+offset,c.y,size,fg,1,r.size.x-14-2*offset)

func draw(g,a):
 _zh = g.language.chinese
 a.tray = Rect2()
 var split = a.field.end.x
 var side = a.bounds.end.x-split
 _h = minf(626.,a.bounds.size.y)
 _y = floorf((a.bounds.size.y-_h)*.5)
 _x = split+19
 _w = side-19-maxf(20,g.margin)
 g.ui.draw_rect(Rect2(split,0,side,a.bounds.size.y),PAPER)
 g.ui.draw_rect(Rect2(split-3,0,3,a.bounds.size.y),Color("103c4024"))
 if a.card_open:
  _card(g,a)
  return
 _button(g,a,"exit",Rect2(g.margin,12,103,43),"←  "+_t("Back"),PAPER)
 _button(g,a,"language",Rect2(split-103,12,89,43),g.language.next_label(),PAPER)
 _button(g,a,"mute",Rect2(split-205,12,94,43),_t("Unmute" if a.muted else "Mute"),GOLD if a.muted else GLASS,INK if a.muted else PAPER,16)
 match a.phase:
  "menu":_menu(g,a)
  "result":_results(g,a)
  _:_exercise(g,a)

func _caption(g,a,one,two="",ink=PAPER):
 var w = minf(a.field.size.x-g.margin-14,554.)
 var h = 45 if two == "" else 67
 var r = Rect2((a.field.size.x-w)*.5,a.field.end.y-h-12,w,h)
 g.card(r,GLASS,18,2)
 var c = r.get_center()
 g.raw_txt(one,c.x,c.y-(12 if two != "" else 0),18,ink,1,w-24)
 if two != "":g.raw_txt(two,c.x,c.y+13,16,PAPER,1,w-24)

func _menu(g,a):
 var c = _x+_w*.5
 var extra = _h-500.
 var top = _y+extra*.19
 g.raw_txt(_t("Word Park"),_x,top+29,16,PINE)
 g.raw_txt(entry_label(g),_x,top+66,34,INK)
 g.raw_txt(_t("Build a sentence and watch it come to life."),_x,top+106,18,HUSH,0,_w)
 var y = _y+153+extra*.32
 g.raw_txt(_t("Choose a scene"),_x,y,19,INK)
 var step = (_w+10)/3.
 for i in a.ROOMS.size():
  var room = a.ROOMS[i]
  var selected = a.room == room
  var box = Rect2(_x+i*step,y+21,step-10,98+extra*.12)
  var key = a.PREFIX+"room:"+room
  a.hot[key] = box
  g.card(box,MINT if selected else MILK,18,2,PINE if selected else LINEN,2)
  var mid = box.get_center()
  g.pic(ROOMS[room][1],mid.x,mid.y-15,47)
  g.raw_txt(_t(ROOMS[room][0]),mid.x,mid.y+27,18,INK,1,box.size.x-14)
  if selected:
   var check = Vector2(box.end.x-17,box.position.y+17)
   g.ui.draw_circle(check,10,PINE,true,-1,true)
   g.raw_txt("✓",check.x,check.y,14,PAPER,1,19)
 var matched = []
 for id in a.source_ids:
  for t in a.tasks:
   if id in t.ids:
    matched.append(a.park.book.words[id][2])
    break
 var title = "Mistake review" if a.review else "Your words"
 if matched.is_empty():
  title = "Starter set"
  for t in a.tasks.slice(0,3):matched.append(t.steps[0].item)
 y = _y+300+extra*.59
 g.card(Rect2(_x,y,_w,81),Color("f5eedb"),16,0)
 g.raw_txt(_t(title),_x+17,y+22,16,PINE)
 g.raw_txt(" · ".join(matched.slice(0,4)),_x+17,y+52,21,INK,0,_w-34)
 var linked = 0
 for t in a.tasks:
  if t.ids.any(func(id):return id in a.source_ids):linked += 1
 var source = "错词" if a.review else "本课"
 var note = "%s %d 题 · 通用练习 %d 题 · 不改变单词进度"%[source,linked,5-linked] if _zh else "%d from your cards · %d general · Word Park scores stay the same"%[linked,5-linked]
 g.raw_txt(note,c,_y+_h-96,16,HUSH,1,_w)
 var small = _w*.38
 _button(g,a,"card",Rect2(_x,_y+_h-72,small,54),_t("Word cards"),LINEN,INK,17,"book")
 _button(g,a,"start",Rect2(_x+small+10,_y+_h-72,_w-small-10,54),_t("Start")+"  →",GOLD,INK,21)
 _caption(g,a,_t("Drag the scene to look around"))

func _header(g,a):
 var room = ROOMS[a.room]
 var pos = a.history.size()
 if a.phase == "observe" and a.verdict.ok:pos -= 1
 if a.phase == "acting" and a.history.size() > 0 and a.history.back().task.id == a.task.id:pos -= 1
 g.pic(room[1],_x+17,_y+31,34)
 g.raw_txt(_t(room[0]),_x+41,_y+31,19,INK,0,99)
 var right = _x+_w
 var cx = (_x+139+right-207)*.5
 g.raw_txt("%d / 5"%(pos+1),cx,_y+22,15,PINE,1,75)
 for i in 5:
  var color = LINEN
  if i < pos:color = PINE
  elif i == pos:color = GOLD
  g.card(Rect2(cx-35+i*15,_y+38,11,5),color,2,0)
 _button(g,a,"listen",Rect2(right-201,_y+10,101,42),_t("Listen"),MINT,INK,16,"sound")
 _button(g,a,"card",Rect2(right-92,_y+10,92,42),_t("Card"),LINEN,INK,16,"book")
 var show_answer = a.hint or a.phase != "build"
 var lines = a.task.target.split(", then ") if show_answer else a.task.clue.split(". Then, ")
 if not show_answer and _zh and a.task.has("card_tiles"):
  var step = a.task.steps[0]
  var meaning = Clues.data.get(a.task.ids[0],step.label)
  if step.verb=="give":lines = ["把写着「%s」的词卡交给米娅。"%meaning]
  else:
   var where = {"in":"里","on":"上","under":"下方","next to":"旁边"}[step.prep]
   lines = ["把「%s」的词卡放到%s%s。"%[meaning,"盒子" if step.place=="box" else "篮子",where]]
 if lines.size() > 1:
  lines[0] += "," if show_answer else "."
  lines[1] = ("then " if show_answer else "Then, ")+lines[1]
 var toggle = a.phase == "build"
 var width = _w-(90 if toggle else 0)
 var y = _y+85+(_h-500)*.05
 for i in lines.size():
  var base = y+(i-.5)*23 if lines.size() == 2 else y
  g.raw_txt(lines[i],_x,base,19 if lines.size() == 2 else 22,INK,0,width)
 if toggle:_button(g,a,"hint",Rect2(right-79,y-20,79,40),_t("Clue" if show_answer else "Hint"),LINEN,INK,16)

# Keep multi-word source cards readable on the narrow side of the panel.
func _tile_text(g,text,box,color):
 var w = box.size.x-10
 var mid = box.get_center()
 if text.length()<15 or g.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=w:
  g.raw_txt(text,mid.x,mid.y,18,color,1,w)
  return
 var split = text.length()/2
 var at = text.rfind(" ",split)
 var after = text.find(" ",split)
 if after>=0 and (at<0 or after-split<split-at):at = after
 if at<=0:at = split
 g.raw_txt(text.left(at),mid.x,mid.y-8,14,color,1,w)
 g.raw_txt(text.substr(at).strip_edges(),mid.x,mid.y+8,14,color,1,w)

# Fit each line independently so long nouns get a larger touch area than "in".
func _flow(g,words,box,columns,max_height):
 var result = []
 var rows = maxi(1,ceili(float(words.size())/columns))
 var h = minf(max_height,(box.size.y-6*(rows-1))/rows)
 var y = box.get_center().y-(h*rows+6*(rows-1))*.5
 for line in rows:
  var start = line*columns
  var count = mini(columns,words.size()-start)
  var widths = []
  var total = 0.
  for i in count:
   var size = maxf(46,g.FONT.get_string_size(words[start+i],HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+22)
   widths.append(size)
   total += size
  var usable = box.size.x-(count-1)*7
  var scale = minf(1.,usable/total)
  var extra = minf(39.,(usable-total*scale)/count)
  var x = box.position.x
  for size in widths:
   var width = size*scale+extra
   result.append(Rect2(x,y,width,h))
   x += width+7
  y += h+6
 return result

func _tray(g,a,failed):
 var c = a.controls
 var r = Rect2(_x,_y+117+(_h-500)*.1,_w,105+(_h-500)*.25)
 var active = c.dragging and r.has_point(c.point)
 a.tray = r
 g.card(r,INK,17,0,GOLD if active else null,2)
 var mid = r.get_center()
 var shown = a.shown_chunks()
 if shown.is_empty():
  g.raw_txt(_t("Tap or drag tiles here"),mid.x,mid.y-9,19,PAPER,1,_w-28)
  for i in a.task.answer.size():
   var dx = minf(63.,(_w-48)/a.task.answer.size())
   g.card(Rect2(mid.x+(i-a.task.answer.size()*.5)*dx+4,mid.y+19,dx-8,4),Color("90b3aa"),2,0)
  return
 var columns = 5 if shown.size() <= 10 else 6
 if a.task.has("card_tiles"):columns = 4 if shown.size()<=8 else 5
 var boxes = _flow(g,shown,r.grow(-8),columns,44.)
 for i in boxes.size():
  var item = boxes[i]
  var key = a.PREFIX+"slot:"+str(i)
  var selected = i == a.selected or (active and item.has_point(c.point))
  var wrong = failed and i == a.verdict.bad
  if a.comparing:wrong = i >= a.chunks.size() or shown[i] != a.chunks[i]
  var bg = MINT
  if a.phase == "acting" and a.verdict.steps.size() > 1:
   if (i < 4 and a.scene.step_index == 0) or (i > 4 and a.scene.step_index == 1):bg = GOLD
  if wrong:bg = CORAL
  if selected:bg = GOLD
  if a.editable():a.hot[key] = item
  if c.dragging and c.pressed == key:bg = Color("688c87")
  g.card(item,bg,10,0)
  _tile_text(g,shown[i],item,RUST if wrong else INK)
  if wrong:g.card(Rect2(item.position.x+7,item.end.y-5,item.size.x-14,3),RUST,1,0)

func _bank(g,a,failed):
 var top = a.tray.end.y+5
 var bottom = _y+_h-82
 var undo = "Remove" if a.selected >= 0 else "Undo"
 g.raw_txt(_t("Word bank"),_x,top+21,17,PINE,0,_w-201)
 _button(g,a,"undo",Rect2(_x+_w-190,top,97,40),_t(undo),LINEN,INK,16)
 _button(g,a,"clear",Rect2(_x+_w-85,top,85,40),_t("Clear"),LINEN,INK,16)
 var bank = Rect2(_x,top+48,_w,bottom-top-48)
 var tiles = _flow(g,a.task.bank,bank,4,60.)
 if a.task.has("card_tiles"):
  var labels = []
  var rest = []
  for tile in a.task.bank:
   if a.task.card_tiles.has(tile.to_lower()):labels.append(tile)
   else:rest.append(tile)
  var band = (bank.size.y-12.)/3.
  var cards = _flow(g,labels,Rect2(bank.position,Vector2(bank.size.x,band)),2,band)
  var row = Rect2(bank.position+Vector2(0,band+6),Vector2(bank.size.x,band*2+6))
  var actions = _flow(g,rest,row,4,band)
  for i in a.task.bank.size():
   tiles[i] = cards.pop_front() if a.task.bank[i] in labels else actions.pop_front()
 for i in tiles.size():
  var r = tiles[i]
  var key = a.PREFIX+"pick:"+str(i)
  var tile = a.task.bank[i]
  var enabled = a.available(i)
  var held = a.controls.pressed == key
  var bg = MILK if enabled else LINEN
  if held:bg = GOLD
  a.hot[key] = r
  g.card(r,bg,12,2 if enabled else 0,Color("dddbc9") if enabled else null,1)
  _tile_text(g,tile,r,INK if enabled else HUSH)
 var y = _y+_h-68
 var half = (_w-10)*.45
 var animated = failed and not a.verdict.steps.is_empty()
 _button(g,a,"replay" if animated else "read",Rect2(_x,y,half,51),_t("Replay" if animated else "Hear mine"),MINT,INK,17,"" if animated else "sound")
 var action = "edit" if failed else "run"
 _button(g,a,action,Rect2(_x+half+10,y,_w-half-10,51),_t("Try again" if failed else "Act it out")+"  →",GOLD,INK,19)

func _playback(g,a):
 var top = a.tray.end.y+8
 var y = _y+_h-68
 var words = a.target_words()
 var instruction = "Tap a word in the target sentence" if a.comparing else "Tap a word to hear it"
 g.raw_txt(_t(instruction),_x,top+16,17,PINE,0,_w)
 var tiles = _flow(g,words,Rect2(_x,top+35,_w,y-top-46),6,52)
 for i in words.size():
  var heard = words[i] == a.last_spoken
  _button(g,a,"word:"+str(i),tiles[i],words[i],GOLD if heard else MILK,INK,17)
 var playing = a.phase == "acting"
 var left = (_w-10)*.44
 var last = a.history.size() == a.LENGTH
 if not playing and a.verdict.ok and not a.alternative.is_empty():
  var step = (_w+9)/3.
  _button(g,a,"compare",Rect2(_x,y,step-9,51),_t("Compare earlier"),CORAL,RUST)
  _button(g,a,"replay",Rect2(_x+step,y,step-9,51),_t("Replay answer"),MINT,PINE)
  _button(g,a,"next",Rect2(_x+2*step,y,step-9,51),_t("Results" if last else "Next")+"  →",GOLD,INK,19)
  return
 _button(g,a,"read" if playing else "replay",Rect2(_x,y,left,51),_t("Hear mine" if playing else "Replay"),MINT,INK)
 var action = "Stop action" if playing else ("Results" if last else "Next")
 _button(g,a,"undo" if playing else "next",Rect2(_x+left+10,y,_w-left-10,51),_t(action)+("" if playing else "  →"),LINEN if playing else GOLD,INK,19)

func _feedback(a):
 var bad = a.verdict.bad
 match a.verdict.code:
  "prep":
   if bad >= 0 and bad < a.chunks.size() and bad < a.task.answer.size():
    var first = a.task.answer[bad]
    var second = a.chunks[bad]
    if first in ["in","on"] and second in ["in","into","on","onto"]:
     return _t("on = on top of · in = inside")
    if first in ["under","next to"] and second in ["under","beneath","next to","beside"]:
     return _t("under = below · next to = beside")
  "number":return _t("One takes a singular noun. Two takes a plural noun.")
  "order":return _t("Do the first action before “then”.")
  "verb":return _t("Check the action word at the start.")
  "object":return _t("Check the object or its destination.")
 if bad >= a.task.answer.size():return _t("Check the extra tile at the end.")
 if bad < 0:return _t("Start with an action, then name the object.")
 if bad >= a.chunks.size():return _t("Try adding “%s”.")%a.task.answer[bad]
 return _t("Check tile %d · Try “%s”.")%[bad+1,a.task.answer[bad]]

func _contrast(a):
 var old = a.alternative
 var i = old.verdict.bad
 if old.verdict.code == "order":return _t("Earlier try · The actions are reversed.")
 if i < 0 or i >= old.chunks.size() or i >= a.task.answer.size():return _t("Earlier try")
 var span = 2 if old.verdict.code == "number" else 1
 var before = " ".join(old.chunks.slice(i,i+span))
 var target = " ".join(a.task.answer.slice(i,i+span))
 return _t("Earlier  %s    →    Target  %s")%[before,target]

func _exercise(g,a):
 var failed = a.phase == "observe" and not a.verdict.ok
 _header(g,a)
 _tray(g,a,failed)
 if a.editable():_bank(g,a,failed)
 else:_playback(g,a)
 if a.comparing:
  var label = _contrast(a)
  if a.phase == "acting" and a.alternative.verdict.steps.size() > 1:
   label += "    ·    "+_t("Step %d of %d")%[a.scene.step_index+1,a.alternative.verdict.steps.size()]
  _caption(g,a,a.shown_sentence(),label,CORAL)
 elif failed:_caption(g,a,a.sentence(),_feedback(a),CORAL)
 elif a.phase == "observe":_caption(g,a,"✓  "+_t("Right on target!"),a.sentence(),MINT)
 elif a.phase == "acting":
  var count = a.verdict.steps.size()
  _caption(g,a,_t("Step %d of %d")%[a.scene.step_index+1,count],a.sentence(),GOLD)
 elif a.selected >= 0:_caption(g,a,_t("Choose a replacement or remove this tile."))
 elif a.chunks.size() > 1:_caption(g,a,_t("Select a tile above, then tap its replacement."))
 else:_caption(g,a,_t("Hold a tile to listen · Drag to reorder"))
 var c = a.controls
 if c.dragging and c.pressed.begins_with(a.PREFIX):
  var op = c.pressed.get_slice(":",1)
  if op not in ["pick","slot"]:return
  var i = int(c.pressed.get_slice(":",2))
  var tile = a.task.bank[i] if op == "pick" else a.chunks[i]
  var half = 132 if tile.length()>14 else 62
  var p = c.point.clamp(Vector2(half+7,62),a.bounds.end-Vector2(half+7,0))-Vector2(0,35)
  var box = Rect2(p.x-half,p.y-22,half*2,44)
  g.card(box,GOLD,13,5)
  _tile_text(g,tile,box,INK)

func _results(g,a):
 var y = _y+54
 g.raw_txt(_t("Round complete"),_x,y-8,28,INK,0,_w-145)
 g.raw_txt(_t("Tap a sentence to revisit its words."),_x,y+27,16,HUSH,0,_w-133)
 g.card(Rect2(_x+_w-120,_y+18,120,75),PINE,17,0)
 g.raw_txt("%d / 5"%a.first_pass,_x+_w-60,y-7,25,PAPER,1,100)
 g.raw_txt(_t("First try"),_x+_w-60,y+20,15,MINT,1,104)
 var step = (_h-195)/5.
 for i in a.history.size():
  var row = a.history[i]
  var box = Rect2(_x,_y+110+i*step,_w,step-7)
  a.hot[a.PREFIX+"recap:"+str(i)] = box
  g.card(box,MINT if row.correct else CORAL,13,0)
  var center = box.get_center()
  var fg = PINE if row.correct else RUST
  g.raw_txt(_t("First try" if row.correct else "Corrected"),_x+50,center.y,15,fg,1,84)
  var lines = row.task.target.split(", then ")
  if lines.size() == 2:
   lines[0] += ","
   lines[1] = "then "+lines[1]
  for j in lines.size():
   var mid = center.y if lines.size() == 1 else center.y+(j-.5)*20
   g.raw_txt(lines[j],_x+101,mid,17,INK,0,_w-135)
  g.raw_txt("›",box.end.x-17,center.y,24,fg,1,20)
 var left = (_w-10)*.39
 var room = a.ROOMS[(a.ROOMS.find(a.room)+1)%a.ROOMS.size()]
 var text = _t("Review in %s" if a.first_pass < a.LENGTH else "Play in %s")%_t(ROOMS[room][0])
 _button(g,a,"again",Rect2(_x,_y+_h-72,left,54),_t("Choose scene"),LINEN)
 _button(g,a,"retry",Rect2(_x+left+10,_y+_h-72,_w-left-10,54),text+"  →",GOLD,INK,18)

func _card(g,a):
 var word = a.card_words[a.card_index]
 var shot = a.image
 var picture = shot is String or (shot is Texture2D and shot.get_width() > 0 and shot.get_height() > 0)
 var width = 874 if picture else 530
 var x = roundf((a.bounds.size.x-width)*.5)
 var y = roundf((a.bounds.size.y-430)*.5)
 g.ui.draw_rect(a.bounds,Color("103539bb"))
 g.card(Rect2(x,y,width,430),PAPER,23,7)
 g.pic("book",x+36,y+33,34)
 g.raw_txt(_t("Word card"),x+63,y+33,21,INK,0,190)
 _button(g,a,"language",Rect2(x+width-218,y+12,93,43),g.language.next_label(),LINEN,INK,16)
 _button(g,a,"close",Rect2(x+width-114,y+12,97,43),_t("Back"),MINT)
 var body = Rect2(x+16,y+68,width-32,282)
 if picture:
  var box = Rect2(body.position,Vector2(393,282))
  g.card(box,MILK,14,0)
  a.park.ui.illustration(g,shot,box.grow(-8))
  body.position.x += 407
  body.size.x -= 407
 g.card(body,INK,18,0)
 var c = body.get_center()
 var span = body.size.x-28
 var progress = a.park.book.progress
 var status = "To review" if progress.missed.has(word[0]) else ("Learned" if progress.known.has(word[0]) else "New word")
 var line = _t("Page %d")%int(word[1])+"    ·    "+_t(status)
 if not picture:line += "    ·    "+_t("Text card")
 g.raw_txt(line,c.x,c.y-108,16,MINT,1,span)
 g.raw_txt(word[2],c.x,c.y-50,34,PAPER,1,span)
 g.raw_txt(Clues.data.get(word[0],word[3]),c.x,c.y+2,24,GOLD,1,span)
 g.raw_txt(word[3],c.x,c.y+41,17,PAPER,1,span)
 _button(g,a,"listen",Rect2(c.x-87,c.y+74,174,49),_t("Listen again"),MINT,INK,17,"sound")
 var n = a.card_words.size()
 if n > 1:
  _button(g,a,"prev",Rect2(x+16,y+363,154,50),"←  "+_t("Previous"),LINEN)
  _button(g,a,"more",Rect2(x+width-170,y+363,154,50),_t("Next card")+"  →",GOLD)
 g.raw_txt("%d / %d"%[a.card_index+1,n],x+width*.5,y+388,18,PINE,1,122)

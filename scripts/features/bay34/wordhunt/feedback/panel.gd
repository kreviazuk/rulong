extends RefCounted

const Words = preload("res://assets/coast/bay34/wordhunt/feedback/words.tres")
const Examples = preload("res://scripts/features/bay34/wordhunt/feedback/examples.gd")
const Clues = preload("res://data/zh/clues.json")
const ROOMS = {"cafe":["Café","cup"],"market":["Market","play_market"],"home":["Home","house"]}
const INK = Color("163d40")
const PINE = Color("12645c")
const GLASS = Color("103537ec")
const PAPER = Color("fff8e9")
const GOLD = Color("ffcf65")
const MINT = Color("c6efda")
const PEACH = Color("ffd9c9")
const BRICK = Color("9e3e2c")
const SAND = Color("f3e9d5")
var _zh = false

static func entry_label(g):
 return String(Words.get_message("Word Hunt")) if g.language.chinese else "Word Hunt"

func _t(en):
 return String(Words.get_message(en)) if _zh else en

func _clue(word):
 return Clues.data.get(word[0],word[3])

func example(word):
 return Examples.LINES.get(word[0],"")

func prompt(a):
 # The original label retains both names for "dish / plate" on the card.
 var name = "plate" if a.word[0] == "055-001" else a.word[2]
 return "Find the %s %s." % [name,a.location]

func _button(g,a,key,box,label,bg=PAPER,fg=INK,size=17,icon=""):
 a.hot[key] = box
 g.card(box,bg,mini(19,int(box.size.y * .36)),2)
 var c = box.get_center()
 var offset = 0
 if icon != "":
  offset = 15
  g.pic(icon,box.position.x + 24,c.y,29)
 g.raw_txt(label,c.x+offset,c.y,size,fg,1,box.size.x-16-2*offset)

func _top(g,a):
 var right = a.field.end.x - g.margin
 _button(g,a,"language",Rect2(right-181,8,85,44),g.language.next_label(),GLASS,PAPER,16)
 _button(g,a,"exit",Rect2(right-88,8,88,44),_t("Back"),PAPER)

func _badge(g,x,y):
 # The gold-rimmed lens is also the marker on the selected room.
 var p = Vector2(x,y)
 g.ui.draw_circle(p,25,INK,true,-1,true)
 g.ui.draw_line(p+Vector2(6,6),p+Vector2(14,14),GOLD,6,true)
 g.ui.draw_circle(p-Vector2(3,3),11,MINT,true,-1,true)
 g.ui.draw_circle(p-Vector2(3,3),12,GOLD,false,3,true)
 g.ui.draw_arc(p-Vector2(3,3),7,PI,PI*1.47,12,g.WHITE,2,true)

func _menu(g,a):
 var x = g.margin
 var y = roundf((a.field.size.y-388)*.5)
 g.ui.draw_rect(a.field,Color("0e2a3228"))
 g.card(Rect2(x,y,392,388),PAPER,26,6)
 _badge(g,x+47,y+45)
 g.raw_txt(_t("Word Park"),x+85,y+29,15,PINE)
 g.raw_txt(entry_label(g),x+84,y+56,29,INK)
 _button(g,a,"language",Rect2(x+282,y+23,88,45),g.language.next_label(),SAND)
 var i = 0
 for room in ROOMS:
  var tab = Rect2(x+20+120*i,y+94,112,91)
  var active = a.room == room
  if a.matches.has(room):a.hot[room] = tab
  g.card(tab,GOLD if active else SAND,17,2)
  var c = tab.get_center()
  g.pic(ROOMS[room][1],c.x,c.y-13,49)
  g.raw_txt(_t(ROOMS[room][0]),c.x,c.y+24,17,INK,1,100)
  if active:
   g.ui.draw_circle(c+Vector2(40,-30),11,PINE,true,-1,true)
   g.raw_txt("✓",c.x+40,c.y-30,14,g.WHITE,1,22)
  i += 1
 var info = "%d words from this room"
 if a.matches[a.room] > 0:info = "%d words · Mistakes first" if a.review else "%d words · Start with this level"
 g.raw_txt(_t(info) % a.rounds.remaining(),x+196,y+211,17,INK,1,352)
 for k in 2:
  var challenge = k == 1
  var box = Rect2(x+20+k*180,y+237,172,76)
  a.hot["scored" if challenge else "practice"] = box
  g.card(box,PINE if challenge else MINT,18,3)
  var c = box.get_center()
  g.raw_txt(_t("Challenge" if challenge else "Practice"),c.x,c.y-12,20,PAPER if challenge else INK,1,154)
  g.raw_txt(_t("Saves progress" if challenge else "No progress saved"),c.x,c.y+13,14,MINT if challenge else PINE,1,158)
 _button(g,a,"exit",Rect2(x+20,y+326,116,44),_t("Back"),SAND)
 var left = a.rounds.fallback.size()
 if left > 0:
  _button(g,a,"cards",Rect2(x+145,y+326,227,44),_t("Other cards · %d") % left,SAND,INK,16,"book")

func _hunt(g,a):
 _top(g,a)
 var l = g.margin
 var r = a.field.end.x-l
 var y = a.field.end.y-53
 var c = a.field.size.x*.5
 # Passive HUD panels also consume taps when magnified props sit behind them.
 a.hot["_status"] = Rect2(l,8,192,44)
 g.card(a.hot["_status"],GLASS,19,2)
 g.pic(ROOMS[a.room][1],l+24,30,32)
 var count = a.history.size()
 var pos = count + (1 if a.phase == "find" else 0)
 var total = count + a.rounds.remaining() - (0 if a.phase == "find" else 1)
 g.raw_txt(_t(ROOMS[a.room][0]),l+87,21,16,PAPER,1,84)
 g.raw_txt(_t("Practice" if a.practice else "Challenge"),l+87,39,13,MINT,1,84)
 g.raw_txt("%d / %d" % [pos,total],l+157,30,17,GOLD,1,60)
 if a.phase != "find":
  _feedback(g,a)
  return
 # Leave the full height of all three rows available to the ray picker.
 # No image, Chinese meaning or marker is drawn until the answer is locked.
 var text = a.word[2] if not a.voice_available else _t("Listen and find it.")
 if a.hint:text = prompt(a)
 var width = minf(2*(c-l-204),maxf(220,g.FONT.get_string_size(text,0,-1,21).x+74))
 _button(g,a,"listen",Rect2(c-width*.5,6,width,48),text,PAPER,INK,21,"sound")
 _button(g,a,"hint",Rect2(l,y,132,45),_t("Hide hint" if a.hint else "Hint"),MINT if a.hint else GOLD)
 var guide = _t("Drag to look around" if a.scene.zoom > 1. else "Drag to turn · Tap to choose")
 if a.hint and _zh and Words.get_message(a.location) != "":guide = _t(a.location)
 if a.save_failed:guide = _t("Saved progress unchanged. Try again.")
 var center = (l+132+r-206)*.5
 width = minf(r-l-365,420)
 a.hot["_guide"] = Rect2(center-width*.5,y+3,width,39)
 g.card(a.hot["_guide"],GLASS,18,1)
 g.raw_txt(guide,center,y+22,17,PEACH if a.save_failed else PAPER,1,width-20)
 _button(g,a,"zoom_out",Rect2(r-206,y,47,45),"−",PAPER,INK,24)
 _button(g,a,"reset",Rect2(r-152,y,98,45),_t("Reset view"),PAPER,INK,16)
 _button(g,a,"zoom_in",Rect2(r-47,y,47,45),"+",PAPER,INK,24)

func _feedback(g,a):
 var c = a.field.size.x*.5
 var y = a.field.end.y-89
 var ok = a.phase == "hit"
 var reward = a.history.back().payout
 var title = _t("You found it!") if ok else _t("You picked")
 if reward > 0:title += "   +$%d" % reward
 var width = minf(884.,a.field.size.x-2*g.margin)
 var x = c-width*.5
 g.card(Rect2(x,y,width,80),PAPER,21,4)
 var right = x+width-294
 var unit = (right-x-22)*.5
 for i in 2:
  var w = a.picked if i == 0 else a.word
  var box = Rect2(x+8+i*(unit+7),y+8,unit,64)
  if ok and i == 1:
   g.raw_txt(example(w),box.get_center().x,y+29,16,PINE,1,unit-10)
   g.raw_txt(String(Words.get_message(example(w))),box.get_center().x,y+53,15,INK,1,unit-10)
   continue
  var good = ok or i == 1
  a.hot["listen" if good else "play_pick"] = box
  g.card(box,MINT if good else PEACH,15,0)
  g.pic("sound",box.position.x+23,y+40,26)
  var at = box.get_center().x + 14
  g.raw_txt(title if i == 0 else _t("Look for"),at,y+25,15,PINE if good else BRICK,1,unit-46)
  g.raw_txt(w[2]+"   "+_clue(w),at,y+50,19,INK,1,unit-46)
 _button(g,a,"card",Rect2(right+6,y+13,137,54),_t("Word card"),SAND,INK,16,"book")
 var final = ok and a.rounds.remaining() == 1
 _button(g,a,"next",Rect2(right+151,y+13,133,54),_t("See results" if final else "Next")+"  →",GOLD)

func _card(g,a):
 var w = a.card_words[a.card_index]
 var texture = a.image if a.image != null else a.get("portrait")
 var picture = texture is String or (is_instance_valid(texture) and texture is Texture2D and texture.get_width() > 0 and texture.get_height() > 0)
 var line = example(w)
 var width = 884 if picture else 534
 var x = roundf((a.field.size.x-width)*.5)
 var y = roundf((a.field.size.y-436)*.5)
 g.ui.draw_rect(a.field,Color("0e282fb4"))
 g.card(Rect2(x,y,width,436),PAPER,24,6)
 g.pic("book",x+38,y+34,36)
 g.raw_txt(_t("Word card"),x+65,y+33,21,INK)
 g.raw_txt(_t("Page %d") % int(w[1]),x+width-182,y+33,16,PINE,2,120)
 _button(g,a,"back",Rect2(x+width-130,y+12,110,44),_t("Back"),SAND)
 var body = Rect2(x+16,y+69,width-32,286)
 if picture:
  var box = Rect2(body.position,Vector2(402,286))
  g.card(box,g.WHITE,17,0)
  a.park.ui.illustration(g,texture,box.grow(-9))
  body.position.x += 412
  body.size.x -= 412
 g.card(body,INK,18,0)
 var c = body.get_center().x
 var span = body.size.x-30
 var mid = y+(121 if line != "" else 146)
 g.raw_txt(w[2],c,mid,34,PAPER,1,span)
 g.raw_txt(_clue(w),c,mid+42,23,MINT,1,span)
 if line != "":
  g.raw_txt(line,c,y+217,19,GOLD,1,span)
  g.raw_txt(String(Words.get_message(line)),c,y+246,17,PAPER,1,span)
  _button(g,a,"sample",Rect2(c+5,y+282,151,50),_t("Example"),MINT,INK,17,"sound")
 _button(g,a,"listen",Rect2(c-(156 if line != "" else 75),y+282,151,50),_t("Listen"),GOLD,INK,17,"sound")
 var total = a.card_words.size()
 if total > 1:
  _button(g,a,"prev",Rect2(x+16,y+369,168,50),"←  "+_t("Previous card"),SAND)
  _button(g,a,"more",Rect2(x+width-184,y+369,168,50),_t("Next card")+"  →",SAND)
 g.raw_txt("%d / %d" % [a.card_index+1,total],x+width*.5,y+394,18,PINE,1,100)

func _results(g,a):
 # Group repeated attempts by exact ID; a corrected item gets a gold tick.
 # Each tile opens the original card at its latest attempt in the full log.
 var latest = {}
 var retries = {}
 for i in a.history.size():
  var id = a.history[i].word[0]
  if latest.has(id):retries[id] = true
  latest[id] = i
 var columns = ceili(latest.size()/5.)
 var width = 778 if columns < 3 else 884
 var x = roundf((a.field.size.x-width)*.5)
 var y = roundf((a.field.size.y-452)*.5)
 g.ui.draw_rect(a.field,Color("0e282f99"))
 g.card(Rect2(x,y,width,452),PAPER,24,6)
 _badge(g,x+47,y+48)
 g.raw_txt(_t("Round complete"),x+85,y+34,25,INK)
 var n = a.history.size()
 var score = _t("%d of %d correct") % [n-a.errors,n]
 score += "    ·    " + (_t("Practice") if a.practice else "+$%d" % a.earned)
 g.raw_txt(score,x+85,y+63,17,PINE,0,352)
 g.raw_txt(_t("Tap a word to review it."),x+width-22,y+50,16,PINE,2,284)
 var step = (width-30.)/columns
 var i = 0
 for id in latest:
  var index = latest[id]
  var row = a.history[index]
  var box = Rect2(x+20+(i%columns)*step,y+94+55*floori(float(i)/columns),step-10,48)
  a.hot["recap:"+str(index)] = box
  g.card(box,(GOLD if retries.has(id) else MINT) if row.correct else PEACH,14,1)
  var at = box.position
  g.raw_txt("✓" if row.correct else "×",at.x+21,at.y+24,21,PINE if row.correct else BRICK,1,25)
  g.raw_txt(row.word[2],at.x+44,at.y+24,19,INK,0,(step-58)*.6)
  g.raw_txt(_clue(row.word),box.end.x-15,at.y+24,16,INK,2,(step-58)*.35)
  i += 1
 var mid = x+width*.5
 _button(g,a,"again",Rect2(mid-254,y+380,246,52),_t("Play again"),SAND)
 _button(g,a,"exit",Rect2(mid+8,y+380,246,52),_t("Back to Word Park"),GOLD)

func draw(g,a):
 _zh = g.language.chinese
 match a.phase:
  "menu":_menu(g,a)
  "find","hit","miss":_hunt(g,a)
  "card":_card(g,a)
  "result":_results(g,a)

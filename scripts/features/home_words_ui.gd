extends RefCounted

const Book=preload("res://scripts/features/home_word_book.gd")
const INK=Color("163c45")
const OCEAN=Color("173e48f5")
const JADE=Color("146b63")
const SHEET=Color("fff9ed")
const LEAF=Color("d4f3df")
const SKY=Color("dceffa")
const PEACH=Color("ffdeca")
const PLUM=Color("694a79")
const LILAC=Color("ede4f8")
const RUST=Color("a84732")

static func icon(g,h,id,x,y,size):
 var models=h.stage.furniture
 var target=Rect2(g.origin+Vector2(x-size*.5,y-size*.5),Vector2.ONE*size)
 g.ui.draw_texture_rect_region(models.atlas.get_texture(),target,models.symbols[id])

static func phrase(g,text,x,y,w,size,color):
 var font=g.FONT
 if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.raw_txt(text,x,y,size,color,1,w)
  return
 var best=0
 var diff=INF
 for i in text.length():
  if text[i]!=" ":continue
  var a=font.get_string_size(text.left(i),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  var b=font.get_string_size(text.substr(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
  if absf(a-b)<diff:
   diff=absf(a-b)
   best=i
 g.raw_txt(text.left(best),x,y-size*.63,size,color,1,w)
 g.raw_txt(text.substr(best+1),x,y+size*.63,size,color,1,w)

static func draw(g,h,f):
 var room=f.area(g)
 var width=room.size.x
 var top=Vector2(room.position.x,12)
 var data=f.record(g)
 var count=Book.count_for(data,Book.LISTEN|Book.RIDDLE)
 var review=Book.count_for(data,Book.REVIEW)
 var trial=f.practice!=null
 g.origin=top
 g.card(g.rect(0,0,width,46),OCEAN,19,2)
 g.pic("stories",26,23,30)
 g.txt("Room English",49,22,20,g.WHITE)
 var progress="%d / %d learned"%[count,f.total]
 if trial:progress="Practice only    ·    "+progress
 if review>0 and f.mode=="browse":
  g.button(width-124,3,120,40,"Review   "+str(review),f.C+"review",g.GOLD,"",16)
  g.txt(progress,width-138,23,16,g.MINT,2,width-333)
 else:
  if review>0:progress+="    ·    %d to review"%review
  g.txt(progress,width-17,23,16,g.MINT,2,width-210)
 g.origin=Vector2.ZERO
 if f.mode=="ask":
  var occupied=[]
  for id in f.options:
   if id in h.editor.items:occupied.append(project(g,h,f,id))
  for i in 3:
   var id=f.options[i]
   if id in h.editor.items:mark(g,h,f,id,i,occupied)
 elif f.mode!="score" and f.current in h.editor.items:
  mark(g,h,f,f.current,-1,[])
 var foot="Tap a piece of furniture to hear its name."
 var ink=g.WHITE
 if f.mode=="ask":
  foot="Tap an item in the room or choose its picture."
  if f.hint!="":
   foot=f.hint
   ink=g.GOLD
 elif f.mode=="score":foot="Select a word to see its example again."
 elif f.translated:
  foot=g.language.display(f.Layout.info(f.current)[1])+"    ·    "+g.language.display(f.LINES[f.current][1])
  ink=g.GOLD
 elif f.mode=="answer":
  foot="Try this one again in Review." if f.current in f.misses else "First try!  Say the sentence out loud."
  ink=g.MINT
 elif f.current not in h.editor.items:foot="This item is in the catalogue. Try it in your room."
 g.origin=Vector2(room.position.x,g.view.y-61)
 g.card(g.rect(0,0,width,49),OCEAN,17,2)
 g.txt(foot,width*.5,24,17,ink,1,width-26)
 g.origin=Vector2(room.end.x+12,(g.view.y-476)*.5)
 g.card(g.rect(0,0,336,476),SHEET,21,4)
 g.close_btn(281,12,f.C+"back")
 match f.mode:
  "browse","answer":card(g,h,f)
  "ask":quiz(g,h,f)
  "score":score(g,h,f)

static func project(g,h,f,id):
 var piece=h.stage.furniture.pieces[id]
 var bounds=piece.global_transform*piece.get_aabb()
 var p=h.stage.screen(g,bounds.get_center())
 var rect=Rect2(p,Vector2.ZERO)
 for j in 8:rect=rect.expand(h.stage.screen(g,bounds.get_endpoint(j)))
 return rect.grow(4).intersection(f.area(g))

# Prefer an empty edge. A pin for a rug should never sit over the sofa's
# centre when the player has pushed the two pieces together.
static func pin_position(area,rect,occupied):
 var mid=rect.get_center()
 var safe=area.grow(-17)
 var best=mid
 var least=INF
 for side in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
  var p=(mid+side*(rect.size*.5+Vector2.ONE*12)).clamp(safe.position,safe.end)
  var box=Rect2(p-Vector2.ONE*17,Vector2.ONE*34)
  var cost=0.
  for other in occupied:
   if other==rect:continue
   cost+=box.intersection(other).get_area()
   if other.has_point(p):cost+=1200.
  if cost<least:
   best=p
   least=cost
  if cost==0:break
 occupied.append(Rect2(best-Vector2.ONE*18,Vector2.ONE*36))
 return best

static func mark(g,h,f,id,i,occupied):
 var rect=project(g,h,f,id)
 var bad=i>=0 and id in f.wrong
 var tint=PEACH if bad else (g.GOLD if i>=0 else g.MINT)
 var area=f.area(g)
 if not rect.has_area():return
 g.card(rect,Color(tint,.1),9,0,tint,2)
 if i<0:
  var pin=Vector2(rect.get_center().x,maxf(rect.position.y-9,area.position.y+15))
  var label=f.word()
  var w=g.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+26
  pin.x=clampf(pin.x,area.position.x+w*.5,area.end.x-w*.5)
  g.card(g.rect(pin.x-w*.5,pin.y-15,w,30),OCEAN,13,2)
  g.raw_txt(label,pin.x,pin.y,15,g.WHITE,1,w-10)
 else:
  var pin=pin_position(area,rect,occupied)
  g.ui.draw_circle(pin,16.,INK,true,-1,true)
  g.ui.draw_circle(pin,14.,tint,true,-1,true)
  g.txt("×" if bad else "ABC"[i],pin.x,pin.y,16,INK,1,25)
  g.hit(Rect2(pin-Vector2(16,16),Vector2(32,32)),f.C+"pin:"+id)

static func card(g,h,f):
 var c=f.C
 var learn=f.mode=="browse"
 var id=f.current
 var data=f.record(g)
 var flags=int(data.get(id,0))
 if learn:
  var n=h.editor.items.size()
  g.button(13,12,133,42,"In room  "+str(n),c+"room" if n else "",g.TEAL if not f.all_items else g.PALE,"",16)
  g.button(153,12,119,42,"All  "+str(f.total),c+"all",g.TEAL if f.all_items else g.PALE,"",16)
 else:
  g.txt("Found it!" if id in f.misses else "That's right!",18,33,22,JADE)
 g.card(g.rect(14,66,308,169),LEAF if not learn else SKY,17,1)
 var subtitle="%d / %d"%[f.ids.find(id)+1,f.ids.size()] if learn else "%d / %d"%[f.index+1,f.questions.size()]
 g.txt(subtitle,29,85,14,INK)
 if flags&Book.REVIEW:g.txt("Review",308,85,14,RUST,2)
 elif flags:g.txt("✓ Learned",308,85,14,JADE,2)
 icon(g,h,id,167,125,111)
 if learn:
  g.button(22,109,46,47,"←",c+"prev",g.WHITE,"",21)
  g.button(268,109,46,47,"→",c+"next",g.WHITE,"",21)
 g.raw_txt(f.word(),144,205,23,INK,1,226)
 g.button(266,181,46,44,"",c+"sound",g.GOLD,"sound")
 phrase(g,f.LINES[id][0],168,272,300,18,INK)
 g.button(14,313,150,46,"Listen",c+"example",LEAF,"sound",17)
 g.button(172,313,150,46,"Hide meaning" if f.translated else "Meaning",c+"meaning",g.PALE,"",16)
 if learn:
  var ready=f.ids.size()>=3
  g.txt("Try a five-word round" if f.ids.size()>=5 else ("Try a short round" if ready else "Choose All for more items"),168,389,15,JADE,1,302)
  g.button(14,408,166,53,"Listen & find",c+"hear" if ready else "",g.GOLD if ready else g.PALE,"",17)
  g.button(188,408,134,53,"Riddles",c+"guess" if ready else "",LILAC if ready else g.PALE,"",17)
 else:
  g.txt("First try" if id not in f.misses else "Keep practising",168,389,15,JADE,1)
  g.button(14,408,308,53,"Next item   →" if f.index+1<f.questions.size() else "See results",c+"advance",g.GOLD)

static func quiz(g,h,f):
 var c=f.C
 var audio=f.skill==Book.LISTEN
 g.txt("Listen & find" if audio else "What am I?",17,33,21,INK)
 g.txt("%d / %d"%[f.index+1,f.questions.size()],262,34,17,JADE,2)
 for i in f.questions.size():
  var w=308./f.questions.size()
  g.card(g.rect(15+w*i,66,w-4,6),g.TEAL if i<f.index else (g.GOLD if i==f.index else Color("e6dfd2")),3,0)
 g.card(g.rect(14,87,308,167),SKY if audio else LILAC,17,2)
 var label="What did you hear?" if audio else f.prompt()
 phrase(g,f.word() if f.revealed else label,168,141,288,21,INK if audio else PLUM)
 g.button(24,187,142,52,"Replay" if audio else "Listen",c+"sound",g.WHITE,"sound",16)
 g.button(173,187,139,52,"Revealed" if f.revealed else "Show word",c+"reveal" if not f.revealed else "",g.PALE if f.revealed else g.WHITE,"",16)
 g.txt("Which one is it?",168,284,18,INK,1)
 for i in 3:
  var x=14+i*105
  var id=f.options[i]
  var bad=id in f.wrong
  var box=g.rect(x,310,98,143)
  g.card(box,PEACH if bad else g.WHITE,14,3)
  icon(g,h,id,x+49,360,91)
  g.card(g.rect(x+29,405,40,38),PEACH if bad else g.GOLD,16,0)
  g.txt("×" if bad else "ABC"[i],x+49,423,18,RUST if bad else INK,1)
  g.hit(box,c+"item:"+id)

static func score(g,h,f):
 var total=f.questions.size()
 g.txt("Round complete",18,33,21,INK)
 g.card(g.rect(14,67,308,70),LEAF,15,1)
 g.txt("%d / %d"%[total-f.misses.size(),total],33,101,28,JADE)
 g.txt("on the first try",299,102,17,INK,2)
 for i in total:
  var y=149+i*48
  var id=f.questions[i]
  var missed=id in f.misses
  var box=g.rect(14,y,308,44)
  g.card(box,g.WHITE,11,1)
  icon(g,h,id,42,y+22,42)
  g.raw_txt(f.Layout.english(id),71,y+22,17,INK,0,168)
  g.txt("Review" if missed else "✓",306,y+22,16,RUST if missed else JADE,2)
  g.hit(box,f.C+"card:"+id)
 g.button(14,406,150,54,"Again",f.C+"repeat",g.GOLD)
 var data=f.record(g)
 var review=f.ids.any(func(id):return int(data.get(id,0))&Book.REVIEW)
 g.button(172,406,150,54,"Review" if review else "Explore",f.C+("review" if review else "explore"),LEAF)

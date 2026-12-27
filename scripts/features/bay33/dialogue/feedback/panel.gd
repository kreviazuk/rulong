extends RefCounted

const Learner=preload("res://data/zh/bay33.json")

# Only layout and copy live here. Dialogues reuse the game's language flag,
# dictionary, LineEdit, narrator and microphone through the service owner.
const Labels=preload("labels.tres")
const Phrases=preload("phrases.gd")
const SHEET=Color("fff8e8")
const GREEN=Color("d9efdf")
const QUIET=Color("efe6d0")
const RUST=Color("9a4625")
const FADE=Color("476760")
const ORANGE=Color("ffbd73")
const WRAP=TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
const SOURCES={
 "preset":"Practice with a preset","mock":"Scripted test reply","model":"Qwen3-4B on device",
 "missing":"No Qwen3-4B · Using presets","error":"Offline error · Using presets",
 "timeout":"Timed out · Using presets","empty":"Empty reply · Using presets","cancelled":"Cancelled · Try again anytime"}
const NOTES={
 "save_failed":"Save failed. Your memories are unchanged.","forgot":"Memory forgotten.",
 "mic_error":"Try speaking again or type below.","check":"Check your words before sending.",
 "empty":"Type a sentence first."}

# Keep the two halves of a suggestion paired even if a request is cancelled
# after state.last changes. Neither half comes from free-form chat.
var _translation=""

func sample(state)->String:
 var pair=Phrases.example(state)
 _translation=pair[1]
 return pair[0]

static func _t(g,text):
 return Labels.get_meta("zh").get(text,text) if g.language.chinese else text

static func _button(g,x,y,w,h,text,command,bg,icon="",size=17):
 g.button(x,y,w,h,_t(g,text),"dialogue:"+command,bg,icon,size,true)

static func _paragraph(g,text,box,size,ink,align=HORIZONTAL_ALIGNMENT_LEFT):
 var height=0.
 while size>=12:
  height=g.FONT.get_multiline_string_size(text,align,box.size.x,size,-1,WRAP).y
  if height<=box.size.y:break
  size-=1
 var baseline=g.FONT.get_ascent(size)+maxf(0.,(box.size.y-height)*.5)
 var pos=box.position+Vector2(0,baseline)
 var count=maxi(1,floori(box.size.y/g.FONT.get_height(size)))
 g.ui.draw_multiline_string(g.FONT,pos.round(),text,align,box.size.x,size,count,ink,WRAP)

# All positions are in the same expanded 1000x500 canvas as the host.
# Distribute tablet height between text and controls rather than scaling x.
static func _bounds(g):
 var edge=roundf(g.view.x*.44)
 var margin=maxf(22,g.margin)
 return Rect2(edge+22,0,g.view.x-edge-22-margin,g.view.y)

static func _field(g,s):
 var b=_bounds(g)
 var width=b.size.x-110-(89 if s.mic else 0)
 return Rect2(b.position.x,b.end.y-72,width,52)

func layout(g,s,input):
 if not is_instance_valid(input):return
 var field=_field(g,s)
 input.position=field.position
 input.size=field.size
 input.visible=s.panel=="chat" and s.phase in ["idle","reply"]
 var placeholder=_t(g,"Type your reply in English")
 if input.placeholder_text!=placeholder:input.placeholder_text=placeholder

static func _location(g,s):
 var box=Rect2(g.margin,g.view.y-82,185,64)
 g.card(box,Color("11383dec"),19,3,Color("ffffff50"))
 var c=box.position+Vector2(28,32)
 g.ui.draw_circle(c,17,ORANGE,true,-1,true)
 g.pic("cup" if s.place=="Cafe" else "compass",c.x,c.y,28)
 g.raw_txt(s.name,box.position.x+56,c.y-11,22,g.PAPER,0,118)
 g.raw_txt(_t(g,"Café" if s.place=="Cafe" else "South Harbor"),box.position.x+56,c.y+12,15,Color("c6e5d8"),0,118)

static func _header(g,s,b):
 var x=b.position.x
 var right=b.end.x
 var w=b.size.x
 if s.panel=="chat":
  g.raw_txt(_t(g,"English chat"),x,28,25,g.INK,0,w-228)
  var error=s.source in ["missing","error","timeout","empty"]
  var color=RUST if error else g.TEAL
  g.ui.draw_circle(Vector2(x+5,55),4,color,true,-1,true)
  g.raw_txt(_t(g,SOURCES[s.source]),x+16,54,15,color,0,w-240)
  if s.phase not in ["waiting","mic"]:
   var title=_t(g,"Memories")+" · "+str(s.events.size())
   _button(g,right-222,17,166,43,title,"memories",GREEN,"envelope",16)
  g.close_btn(right-42,17,"dialogue:bye")
 else:
  var words=s.panel=="words"
  var title=_t(g,"Words") if words else s.name+"  ·  "+_t(g,"Memories")
  g.raw_txt(title,x,28,24,g.INK,0,w-114)
  var sub="Pick a word from the sentence." if words else "Choose a memory to talk about."
  if s.panel!="confirm" and (words or s.events):
   g.raw_txt(_t(g,sub),x,55,16,FADE,0,w-108)
  _button(g,right-96,17,96,44,"Back","back",QUIET)
 g.ui.draw_line(Vector2(x,75),Vector2(right,75),Color("d8d0b8"),1.5,true)

static func _speech(g,s,b,controls):
 var x=b.position.x
 var w=b.size.x
 var top=86
 if s.last!="":
  var last=s.last.left(56)+("…" if s.last.length()>56 else "")
  g.raw_txt(_t(g,"You")+"  ·  "+last,x,98,16,FADE,0,w)
  top=114
 var h=controls-top-11
 var y=top+h*.5
 g.card(Rect2(x,top,w,h),g.PAPER,16,1)
 g.card(Rect2(x+12,y-15,4,30),g.TEAL,2,0)
 _paragraph(g,s.line,Rect2(x+29,top+5,w-44,h-10),26 if b.size.y<600 else 29,g.INK)

static func _actions(g,s,b,y):
 var actions=[["Listen","listen","sound"],["Words","words","book"],["New topic","topic",""]]
 if s.last!="":actions.append(["Try again","retry",""])
 var span=(b.size.x+8)/actions.size()
 for i in actions.size():
  var row=actions[i]
  _button(g,b.position.x+i*span,y,span-8,43,row[0],row[1],QUIET if i else GREEN,row[2],16)

static func _toggle(g,x,y,w,label,op,enabled):
 var bg=g.TEAL if enabled else QUIET
 g.card(Rect2(x,y,w,40),bg,19,0)
 var color=g.PAPER if enabled else FADE
 g.ui.draw_circle(Vector2(x+18,y+20),5,color,enabled,-1. if enabled else 1.5,true)
 g.raw_txt(_t(g,label),x+w*.5+8,y+20,16,color,1,w-34)
 g.hit(Rect2(x,y,w,40),"dialogue:"+op)

func _suggest(g,s,b,y):
 var x=b.position.x
 var right=b.end.x
 var w=b.size.x
 var recast=not s.correction.is_empty()
 g.raw_txt(_t(g,"More natural" if recast else "Your turn"),x,y+20,20,g.INK,0,w-231)
 _toggle(g,right-222,y,120,"Examples","hints",s.hints)
 _toggle(g,right-93,y,93,Learner.data.language,"hint_zh",s.hint_zh)
 var top=y+51
 var h=b.size.y-107-top
 var center=top+h*.5
 var show_en=s.hints or recast
 var show_zh=s.hint_zh
 var explain=show_zh or (recast and s.hints)
 if not show_en and not show_zh:
  _paragraph(g,_t(g,"Reply in your own words."),Rect2(x,top,w,h),19,FADE)
  return
 var bg=Color("ffebc7") if recast else GREEN
 g.card(Rect2(x,top,w,h),bg,16,0)
 var width=w-126 if show_en else w-32
 if show_en:
  var sentence=s.correction.sentence if recast else s.sample
  var height=h-34 if explain else h-10
  _paragraph(g,sentence,Rect2(x+16,top+5,width,height),21,g.INK)
  _button(g,right-94,center-21,80,42,"Use","recast" if recast else "example",g.GOLD if recast else g.PAPER)
 if explain:
  var clue=Phrases.tip(s.correction) if recast else _translation
  if recast and not show_zh:clue=s.correction.tip
  g.raw_txt(clue,x+16,top+h-19 if show_en else center,16 if show_en else 19,RUST if recast else FADE,0,width)

static func _pending(g,s,b):
 var mic=s.phase=="mic"
 var mid=b.get_center().x
 var center=b.size.y*.63
 for i in 3:
  var y=center-24+sin(g.time*6-i*1.3)*4
  g.ui.draw_circle(Vector2(mid+(i-1)*19,y),5,g.TEAL,true,-1,true)
 g.raw_txt(_t(g,"Listening…" if mic else "Thinking…"),mid,center+16,22,g.INK,1,b.size.x)
 if mic:_button(g,mid-138,b.size.y-87,128,51,"Stop","mic",g.TEAL)
 _button(g,mid+10 if mic else mid-64,b.size.y-87,128,51,"Cancel","cancel",QUIET)

static func _note(g,s,b):
 if s.note not in NOTES:return
 var color=g.TEAL if s.note in ["forgot","check"] else RUST
 g.raw_txt(_t(g,NOTES[s.note]),b.position.x,b.size.y-90,16,color,0,b.size.x)

func _chat(g,s,b):
 var row=roundf(213+(b.size.y-500)*.56)
 _speech(g,s,b,row)
 if s.phase in ["mic","waiting"]:
  _pending(g,s,b)
  return
 _actions(g,s,b,row)
 _suggest(g,s,b,row+60)
 _note(g,s,b)
 var field=_field(g,s)
 if s.mic:_button(g,field.end.x+9,field.position.y,80,52,"Speak","mic",QUIET)
 _button(g,b.end.x-100,field.position.y,100,52,"Send","send",g.TEAL,"",19)

static func _words(g,s,b):
 var x=b.position.x
 var w=b.size.x
 var count=s.words.size()
 if count==0:return
 var cols=4 if count<=16 else 5
 var span=(w+7)/cols
 var rows=ceili(float(count)/cols)
 var step=minf(59,(b.size.y-235)/rows)
 for i in count:
  var y=91+(i/cols)*step
  var word=s.words[i].left(13)+("…" if s.words[i].length()>13 else "")
  g.button(x+(i%cols)*span,y,span-7,step-8,word,"dialogue:word:"+str(i),g.TEAL if i==s.term else QUIET,"",16,true)
 var top=91+rows*step+5
 var h=b.size.y-top-18
 var meaning=s.meaning.left(180)
 var detail=h-68
 if h>=240:
  # Group the gloss with its headword, leaving room for the original line.
  var measured=g.FONT.get_multiline_string_size(meaning,HORIZONTAL_ALIGNMENT_LEFT,w-36,18,-1,WRAP).y
  detail=clampf(measured,32,h-172)
  h=minf(h,detail+230)
 g.card(Rect2(x,top,w,h),GREEN,20,0)
 g.raw_txt(s.words[s.term].left(28),x+18,top+32,24,g.INK,0,w-164)
 _button(g,b.end.x-127,top+12,113,42,"Listen","say_word",g.PAPER,"sound",16)
 _paragraph(g,meaning,Rect2(x+18,top+58,w-36,detail),18,g.INK)
 if h>=240:
  var quote=Rect2(x+14,top+76+detail,w-28,h-92-detail)
  g.card(quote,g.PAPER,14,0)
  g.card(Rect2(x+26,quote.get_center().y-15,4,30),g.TEAL,2,0)
  _paragraph(g,s.line,Rect2(x+42,quote.position.y+6,w-72,quote.size.y-12),21,g.INK)

static func _memories(g,s,b):
 var x=b.position.x
 var w=b.size.x
 if s.events.is_empty():
  var mid=b.get_center()
  g.pic("envelope",mid.x,mid.y-22,60)
  g.raw_txt(_t(g,"No shared memories yet"),mid.x,mid.y+36,23,g.INK,1,w)
  g.raw_txt(_t(g,"Try an outing or share news by phone."),mid.x,mid.y+74,17,FADE,1,w)
  return
 var step=minf(98,(b.size.y-100)/s.events.size())
 for i in s.events.size():
  var event=s.events[i]
  var y=89+i*step
  var mid=y+(step-8)*.5
  var selected=event.id==s.event.get("id")
  g.card(Rect2(x,y,w,step-8),GREEN if selected else g.PAPER,15,1)
  g.raw_txt(_t(g,"Day %d")%event.day,x+14,mid-13,14,g.TEAL,0,w-216)
  g.raw_txt(event.line,x+14,mid+10,17,g.INK,0,w-216)
  _button(g,b.end.x-188,mid-21,80,42,"Talk","recall:"+event.id,g.TEAL)
  _button(g,b.end.x-98,mid-21,87,42,"Forget","erase:"+event.id,QUIET)

static func _confirm(g,s,b):
 var x=b.position.x
 var w=b.size.x
 var mid=b.get_center().y
 g.raw_txt(_t(g,"Forget this memory?"),x,mid-113,24,g.INK,0,w)
 for event in s.events:
  if event.id==s.confirm:
   g.card(Rect2(x,mid-80,w,89),g.PAPER,16,1)
   _paragraph(g,event.line,Rect2(x+20,mid-76,w-40,80),22,g.INK)
 var message="This chat will stop referring to it. Your game records will stay the same."
 _paragraph(g,_t(g,message),Rect2(x,mid+26,w,76),18,FADE)
 _note(g,s,b)
 _button(g,x,b.size.y-74,(w-14)/2,52,"Cancel","back",QUIET)
 _button(g,x+(w+14)/2,b.size.y-74,(w-14)/2,52,"Forget","confirm",g.CORAL)

func draw(g,s,input):
 layout(g,s,input)
 var b=_bounds(g)
 var edge=roundf(g.view.x*.44)
 g.card(Rect2(edge,-16,g.view.x-edge+23,g.view.y+32),SHEET,24,4)
 _location(g,s)
 if s.phase=="bye":
  var mid=b.get_center()
  g.raw_txt(s.line,mid.x,mid.y,29,g.INK,1,b.size.x)
  return
 _header(g,s,b)
 match s.panel:
  "chat":_chat(g,s,b)
  "words":_words(g,s,b)
  "memories":_memories(g,s,b)
  "confirm":_confirm(g,s,b)

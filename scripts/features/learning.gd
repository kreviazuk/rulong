extends RefCounted
const Book=preload("res://scripts/features/learning_book.gd")
const PAGE="screen/learning"
const MODES=["选回答","拼句子","自己说"]
var ui=preload("res://scripts/features/learning_ui.gd").new()
var voice=preload("res://scripts/features/maple_voice.gd").new()
var stage=preload("res://scripts/features/story_stage.gd").new()
var trade=preload("res://scripts/features/trade.gd").new()
var chat=preload("res://scripts/features/conversation.gd").new()
var origin=""
var mode=""
var home="hub"
var place=0
var batch=0
var level=0
var cn=true
var queue=[]
var cursor=0
var current=""
var line=[]
var choices=[]
var right=0
var parts=[]
var order=[]
var picked=[]
var wrong=-1
var assisted=false
var hint=false
var old=false
var reveal=false
var prompt=""
var message=""
var input
var total=0
var report=[]
var ready=[]
var spans=[]
var collection=""
var list_page=0
var words=[]
var term=0
var return_to=""
var previous=""
var jumped=false
var suspended={}
var away=false
var award=-1
var title=""
var tips=[]
var last_form=""
func register(v):
 v.learning=self
 v.add_screen("learning",paint,back,command)
 v.occurred.connect(observe)
 for key in v.keys:
  v.add_action(key,"english","场景英语 · 练习与自由说",open)
func count_all(s):return Book.count_all(s)
func earn(g,id,en,zh):
 var fresh=Book.lock_in(g.sim,id,en,zh)
 if fresh:
  if g.venues.estate.has_method("sync"):g.venues.estate.sync(g)
  g.sim.save()
 return fresh
func observe(g,_site,event,details):
 if event=="growth_story_completed" and g.sim.has_child():
  var ep=g.Life.GrowthBook.chapter(details.age).episodes[details.story]
  earn(g,"ruby-%d-%d"%[details.age,details.story]," ".join(ep.say),ep.meaning)
 elif event=="reply" and details.get("correct",false) and not details.get("parent",false) and details.get("mode","") in ["practice","review"]:
  if g.venues.estate.has_method("sync"):g.venues.estate.sync(g)
func paint(g):
 if not trade.paint(g,self):ui.paint(g,self)
func close_input():
 if is_instance_valid(input):
  if input.has_focus():input.release_focus()
  input.queue_free()
  input=null
func make_input(g):
 close_input()
 input=LineEdit.new()
 input.max_length=120
 input.placeholder_text="说英语或在这里输入… " if voice.has_mic() else "Type your answer here…"
 input.clear_button_enabled=true
 input.add_theme_font_override("font",g.FONT)
 input.add_theme_font_size_override("font_size",19)
 input.add_theme_color_override("font_color",g.INK)
 input.add_theme_color_override("font_placeholder_color",g.SLATE)
 input.add_theme_color_override("caret_color",g.TEAL)
 input.add_theme_color_override("font_selected_color",g.NAVY)
 for kind in ["normal","focus"]:
  var box=StyleBoxFlat.new()
  box.bg_color=g.PAPER
  box.set_corner_radius_all(13)
  box.set_border_width_all(2)
  box.border_color=g.TEAL if kind=="focus" else Color("e8ddbe")
  box.content_margin_left=14
  box.content_margin_right=12
  input.add_theme_stylebox_override(kind,box)
 g.ui.add_child(input)
 position_input(g)
 input.text_submitted.connect(func(_value):
  if g.page==PAGE and is_instance_valid(input):submit(g))
func position_input(g):
 var asking=mode=="chat"
 var start=((g.view-Vector2(926,466))*.5).round()
 var mic=voice.has_mic()
 input.position=start+Vector2(22,286 if asking else 276)
 input.size=Vector2(594 if mic else 722,55)
func capture_input(g,e):
 if g.page==PAGE and is_instance_valid(input) and input.has_focus() and e is InputEventKey:
  if e.keycode==KEY_ESCAPE and e.pressed:input.release_focus()
  return true
 return false
func tick(g,dt):
 if g.page!=PAGE:
  away=true
  return
 if voice.pending=="listening" and not g.get_window().has_focus():
  voice.cancel()
  message="录音已停止。"
 if away:
  if mode=="hub":refresh(g)
  away=false
 if mode=="chat":stage.tick(g,dt)
 if is_instance_valid(input):position_input(g)
 if voice.pending=="":return
 var result=voice.poll()
 if result=="":return
 if result.begins_with("heard:") and is_instance_valid(input):
  input.text=result.substr(6)
  message="检查一下，再点发送。"
 elif result.begins_with("answer:") or result=="model_error":chat.receive(g,result)
 else:message={"granted":"已允许，再点一次开始说英语。","denied":"未授权麦克风，可以键盘输入。","empty":"没听清，请再说一次。","error":"语音识别暂时不可用，可改用键盘。","cancelled":"已停止。"}.get(result,"")
func show(g,next):
 voice.cancel()
 close_input()
 if next!="chat":stage.release()
 else:stage.compose(g,Book.AREAS[chat.npc] if chat.npc<15 else "home",chat.npc+1)
 message=""
 mode=next
 g.display(PAGE)
 if (mode=="chat" and chat.order.is_empty()) or (mode=="practice" and level==2) or (mode=="drill" and trade.spoken):make_input(g)
func refresh(g):
 total=count_all(g.s)
 report=Book.report(g.s)
 ready=Book.due(g.s)
 spans=[]
 for i in Book.AREAS.size():spans.append(Book.span(g.s,i))
func open(g):
 suspended={}
 origin=g.page
 cn=g.s.cn
 place=clampi(g.room,0,14)
 jumped=false
 hub(g)
func hub(g):
 refresh(g)
 show(g,"hub")
func area(g,i):
 # A lesson can be nested inside a trip that was itself launched by this
 # screen. Keep the caller's progress, never a copy of the live game state.
 if mode in ["finish","hub"] and g.page=="screen/journey":
  suspended={}
  for k in ["mode","origin","place","jumped","queue","level","home","title","collection","cursor","line","current","batch","cn","message","old","award","list_page"]:
   suspended[k]=get(k)
 origin=g.page
 cn=g.s.cn
 place=clampi(i,0,24)
 jumped=true
 refresh(g)
 select(g,place)
func chat_here(g,i):
 if i>=15 and not g.sim.has_child():return
 origin=g.page
 cn=g.s.cn
 place=clampi(i,0,15)
 jumped=true
 begin_chat(g,place)
func leave(g):
 close_input()
 voice.cancel()
 stage.release()
 mode=""
 g.display(origin)
 if not suspended.is_empty():
  for k in suspended:set(k,suspended[k])
  suspended={}
  refresh(g)
func back(g):
 if is_instance_valid(input) and input.has_focus():
  input.release_focus()
  return
 if trade.back(g,self):return
 match mode:
  "hub":leave(g)
  "chat":
   if jumped and origin in ["talk","site"]:leave(g)
   elif jumped:select(g,place)
   else:hub(g)
  "deck":
   if jumped:leave(g)
   elif origin=="site":hub(g)
   else:show(g,"places")
  "people":begin_chat(g,chat.npc)
  "practice","finish","summary":
   if home=="list":listing(g,collection)
   elif home=="deck":select(g,place)
   else:hub(g)
  "words":
   show(g,return_to)
   if is_instance_valid(input):input.text=last_form
  _:hub(g)
func begin_chat(g,i):
 if i>=15 and not g.sim.has_child():return
 trade.example=0
 trade.suggested=""
 chat.begin(g,i)
 show(g,"chat")
func select(g,i):
 place=i
 Book.load_data()
 spans[place]=Book.span(g.s,i)
 batch=0
 for k in Book.CAP:
  if not Book.has(g.s,str(i*Book.CAP+k)):
   batch=k/10
   break
 show(g,"deck")
func lesson(g,k):
 if k<0 or k>=20:return
 batch=k
 var start=place*Book.CAP+10*k
 var next=[]
 for j in 10:
  if not Book.has(g.s,str(start+j)):next.append(str(start+j))
 if next.is_empty():
  for j in 10:next.append(str(start+j))
 home="deck"
 title=Book.ZH[place]+"   ·   第 %d 组"%(batch+1)
 run(g,next)
func listing(g,source):
 collection=source
 refresh(g)
 match source:
  "saved":queue=Book.saved(g.s).duplicate(); title="我的收藏"
  "due":queue=ready.duplicate(); title="轮到复习"
  "custom":queue=Book.read(g.s).get("custom",{}).keys(); title="我的素材"
  "known":
   queue=Book.known(g.s).keys()+Book.bonus(g.s).keys()
   for k in g.s.book:queue.append("b:"+k)
   title="已掌握的表达"
 queue.reverse()
 if source=="due":queue.reverse()
 list_page=clampi(list_page,0,maxi(0,(queue.size()-1)/5))
 show(g,"list")
func run(g,ids):
 if ids.is_empty():return
 cursor=0
 queue=ids.duplicate()
 challenge(g)
func split_sentence(text):
 var tokens=text.split(" ",false)
 var per=maxi(1,ceili(tokens.size()/6.))
 var chunks=[]
 for i in range(0,tokens.size(),per):chunks.append(" ".join(tokens.slice(i,i+per)))
 return chunks
func challenge(g):
 current=queue[cursor]
 line=Book.row(g.s,current)
 if line.is_empty():
  hub(g)
  return
 choices=[line[0]]
 Book.load_data()
 var area=int(current)/Book.CAP if current.is_valid_int() else place
 var start=randi_range(0,Book.CAP-1)
 for i in Book.CAP:
  var other=Book.row(g.s,str(area*Book.CAP+(start+i)%Book.CAP))[0]
  if other not in choices:choices.append(other)
  if choices.size()==3:break
 choices.shuffle()
 right=choices.find(line[0])
 parts=split_sentence(line[0])
 order=range(parts.size())
 order.shuffle()
 if order==range(parts.size()):order.reverse()
 picked=[]
 wrong=-1
 assisted=false
 hint=false
 reveal=false
 old=Book.has(g.s,current)
 award=-1
 show(g,"practice")
 g.speak(line[2])
func response():
 var answer=[]
 for i in picked:answer.append(parts[i])
 return " ".join(answer)
func complete(g):
 if mode!="practice":return
 var before=count_all(g.s)
 old=not earn(g,current,line[0],line[1])
 if not old and not current.begins_with("b:"):
  g.s.xp+=5
  g.sim.advance(2)
 if current.begins_with("b:") and not assisted:g.s.bad.erase(current.substr(2))
 Book.review(g.sim,current,not assisted)
 total=count_all(g.s)
 award=Book.GOALS.find(total) if total>before else -1
 g.sim.save()
 show(g,"finish")
 g.speak(line[0])
func submit(g):
 if not is_instance_valid(input) or voice.pending!="":return
 input.release_focus()
 var text=input.text.strip_edges()
 if text.is_empty():
  message="先试着说或输入一句英语。"
  return
 if mode=="chat":
  message=""
  chat.send(g,text,voice)
  chat.example=not trade.suggested.is_empty() and trade.English.equivalent(trade.suggested,text)
  trade.suggested=""
  input.text=""
  if not chat.order.is_empty():close_input()
 elif mode=="drill":trade.spoken_answer(g,self,text)
 elif mode=="practice":
  if trade.English.equivalent(line[0],text):complete(g)
  else:
   assisted=true
   message="与练习原句有差别，可以修改或看提示。"
func reveal_words(g):
 last_form=input.text if is_instance_valid(input) else ""
 return_to=mode
 var source=chat.line[0] if mode=="chat" else line[0]
 var pattern=RegEx.new()
 pattern.compile("[a-zA-Z]+(?:'[a-zA-Z]+)?")
 words=[]
 for m in pattern.search_all(source):
  if m.get_string().to_lower() not in words:words.append(m.get_string().to_lower())
 if words.is_empty():return
 term=0
 if Book.lexicon.is_empty():Book.lexicon=JSON.parse_string(FileAccess.get_file_as_string("res://data/lookup.json"))
 show(g,"words")
func meaning():
 var word=words[term]
 var keys=[word,word.trim_suffix("'s"),word.trim_suffix("s"),word.trim_suffix("es"),word.trim_suffix("ed"),word.trim_suffix("d"),word.trim_suffix("ing"),word.trim_suffix("ing")+"e"]
 for k in keys:
  if Book.lexicon.has(k):return Book.lexicon[k]
 return "本地词典暂无释义，可回听整句。"
func say(g):
 if mode=="practice":g.speak(line[2])
 elif mode=="finish":g.speak(line[0])
 elif mode=="words":g.speak(words[term])
 elif mode=="chat":g.speak(chat.line[0])
func command(g,op):
 if trade.command(g,self,op):return
 var cmd=op.get_slice(":",0)
 var arg=op.get_slice(":",1)
 var i=int(arg) if arg.is_valid_int() else -1
 if op=="question" and mode=="finish":g.speak(line[2]);return
 if op=="listen":
  say(g)
  return
 if op=="cn":
  cn=not cn
  return
 if op=="level" and mode in ["hub","deck","list"]:
  level=(level+1)%3
  return
 if mode in ["practice","chat","drill"] and is_instance_valid(input):
  if op=="send":submit(g);return
  if op=="mic":
   input.release_focus()
   message=""
   voice.mic(g)
   return
 match mode:
  "hub":
   match cmd:
    "estate":g.venues.estate.open(g)
    "travel":g.venues.journey.open(g)
    "places":show(g,"places")
    "deck":select(g,place)
    "report":show(g,"report")
    "chat":begin_chat(g,mini(14,place))
    "list":
     if arg in ["saved","due","known","custom"]:
      list_page=0
      listing(g,arg)
  "chat":
   if voice.pending!="":return
   if op=="example" and is_instance_valid(input):input.text=chat.sample(g)
   elif op=="words":reveal_words(g)
   elif op=="switch" and chat.order.is_empty() and not trade.shopping:show(g,"people")
   elif op in ["buy","cancel"] and not chat.order.is_empty():
    chat.settle(g,op=="buy")
    if chat.order.is_empty():make_input(g)
   elif op=="forget" and chat.order.is_empty():
    Book.read(g.s).get("people",{}).erase(str(chat.npc))
    g.sim.dirty=true
    g.sim.save()
    begin_chat(g,chat.npc)
  "people":
   if cmd=="npc" and i in range(16):begin_chat(g,i)
  "places":
   if cmd=="place" and i in range(25):select(g,i)
  "deck":
   if cmd=="unit":lesson(g,i)
   elif op=="chat" and place<15:begin_chat(g,place)
  "list":
   if cmd=="page":list_page=clampi(list_page+i,0,maxi(0,(queue.size()-1)/5))
   elif cmd=="practice" and i in range(queue.size()):
    home="list"
    run(g,queue.slice(i,i+10))
   elif cmd=="sound" and i in range(queue.size()):g.speak(Book.row(g.s,queue[i])[0])
   elif op=="import" and collection=="custom":
    var n=Book.import_text(g.sim,DisplayServer.clipboard_get())
    listing(g,collection)
    g.notice("新导入 %d 句，跳过重复或格式不符的内容。"%n)
  "practice":
   if cmd=="pick" and level==0 and i in range(3):
    if i==right:complete(g)
    else:
     wrong=i
     assisted=true
   elif cmd=="tile" and level==1 and i in order and i not in picked:
    if parts[i]!=parts[picked.size()]:
     wrong=i
     assisted=true
    else:
     wrong=-1
     picked.append(i)
     if picked.size()==parts.size():complete(g)
   elif op=="undo" and not picked.is_empty():picked.pop_back()
   elif op=="hint":
    assisted=true
    reveal=true
    g.speak(line[0])
   elif op=="skip":
    assisted=true
    Book.review(g.sim,current,false)
    g.sim.save()
    show(g,"finish")
    message="留到复习"
  "finish":
   match op:
    "star":Book.pin(g.sim,current)
    "words":reveal_words(g)
    "next":
     cursor+=1
     if cursor>=queue.size():show(g,"summary")
     else:challenge(g)
    "again":challenge(g)
    "estate":g.venues.estate.open(g)
  "words":
   if cmd=="word" and i in range(words.size()):
    term=i
    g.speak(words[i])
  "summary":
   if op=="again":run(g,queue)
   if op=="continue" and home=="deck" and batch<19:lesson(g,batch+1)

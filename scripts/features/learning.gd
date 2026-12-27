extends RefCounted
const Book=preload("res://scripts/features/learning_book.gd")
const Progress=preload("res://scripts/features/cafe_progress.gd")
const PAGE="screen/learning"
const MODES=["Choose","Build","Speak"]
var ui=preload("res://scripts/features/learning_ui.gd").new()
var cafe_voice=preload("res://scripts/features/cafe_voice.gd").new()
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
var street
var from_contacts=false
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
 for shop in Progress.SHOPS:
  var key=v.key_at(shop)
  v.add_action(key,"counter","Order with Mia" if shop==0 else "Shop in English",counter,at_counter.bind(shop))
 for key in v.keys:
  v.add_action(key,"english","Everyday English · Practice & chat",open)

func at_counter(g,shop):
 return g.sim.is_solo() and (shop!=4 or not Book.LifePath.first_day(g.s))

func counter(g):
 if g.room in Progress.SHOPS:chat_here(g,g.room)

func count_all(s):return Book.count_all(s)
func earn(g,id,en,zh):
 var fresh=Book.lock_in(g.sim,id,en,zh)
 if fresh:
  if g.venues.estate.has_method("sync"):g.venues.estate.sync(g)
  g.sim.save()
 return fresh
func observe(g,_site,event,details):
 # Both ordering interfaces emit the same validated cup description on payment.
 # Pastries are plain item names and must not replace Mia's last drink.
 if _site=="cafe" and event in ["english_purchase","menu_purchase"]:
  var item=details.get("item","")
  if item.get_slice(" ",0) in chat.Catalog._SIZES and item.get_slice(" ",1) in chat.Catalog._TEMPS:
   var m=g.sim.extension_state("learning").get_or_add("people",{}).get_or_add("0",{})
   m.day=g.s.day
   m.order=item
 if event=="growth_story_completed" and g.sim.has_child():
  var ep=g.Life.GrowthBook.chapter(details.age).episodes[details.story]
  earn(g,"ruby-%d-%d"%[details.age,details.story]," ".join(ep.say),ep.meaning)
 elif event=="reply" and details.get("correct",false) and not details.get("parent",false) and details.get("mode","") in ["practice","review"]:
  if g.venues.estate.has_method("sync"):g.venues.estate.sync(g)
func paint(g):
 if cafe_voice.active:cafe_voice.UI.draw(g,self,cafe_voice)
 elif mode=="dialogue":g.venues.social33.contacts(g)
 elif mode=="darts":street.paint_board(g)
 elif mode=="street":street.draw(g,self)
 elif not trade.paint(g,self):ui.paint(g,self)
func close_input():
 if is_instance_valid(input):
  if input.has_focus():input.release_focus()
  input.queue_free()
  input=null
func make_input(g):
 close_input()
 input=LineEdit.new()
 input.max_length=120
 input.placeholder_text="Speak or type here… " if voice.has_mic() else "Type your answer here…"
 if mode=="chat" and chat.casual:input.placeholder_text="Where can I eat for $10?"
 if mode=="chat" and chat.npc==2 and g.room==2 and g.venues.market.active():input.placeholder_text="Where can I find almond milk?"
 input.clear_button_enabled=true
 input.placeholder_text=g.language.display(input.placeholder_text)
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
 if g.page==PAGE and mode=="darts":return street.board.handle(g,e)
 if g.page==PAGE and is_instance_valid(input) and input.has_focus() and e is InputEventKey:
  if e.keycode==KEY_ESCAPE and e.pressed:input.release_focus()
  return true
 return false
func tick(g,dt):
 if cafe_voice.active:
  cafe_voice.tick(g,self)
  if cafe_voice.active:stage.tick(g,dt)
  return
 if g.page!=PAGE:
  away=true
  return
 if voice.pending=="listening" and not g.get_window().has_focus():
  voice.cancel()
  message="Recording stopped."
 if away:
  if mode=="hub":refresh(g)
  away=false
 if mode=="chat":stage.tick(g,dt)
 elif mode=="street":street.portrait.tick(g,dt)
 elif mode=="darts":street.advance(g,dt)
 if is_instance_valid(input):position_input(g)
 if voice.pending=="":return
 var result=voice.poll()
 if result=="":return
 if result.begins_with("heard:") and is_instance_valid(input):
  input.text=result.substr(6)
  message="Check it, then send."
 elif result.begins_with("answer:") or result in ["model_error","model_missing"]:
  chat.receive(g,result)
  if result=="model_missing":message=voice.MODEL_HINT
 else:message={"granted":"Allowed. Tap again to speak.","denied":"No mic access. Try typing.","empty":"Didn't catch that. Try again.","error":"Speech unavailable. Use the keyboard.","cancelled":"Stopped."}.get(result,"")
func show(g,next):
 cafe_voice.close(g,self,false)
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
func socialize(g,npc=-1):
 origin=g.page
 suspended={}
 jumped=false
 cn=g.s.cn
 from_contacts=npc<0
 if from_contacts:show(g,"contacts")
 else:begin_chat(g,npc,true)

func chat_here(g,i):
 if i>=15 and not g.sim.has_child():return
 origin=g.page
 cn=g.s.cn
 place=clampi(i,0,15)
 jumped=true
 begin_chat(g,place)
func leave(g):
 cafe_voice.close(g,self,false)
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
 if cafe_voice.active:
  cafe_voice.close(g,self)
  return
 if is_instance_valid(input) and input.has_focus():
  input.release_focus()
  return
 if mode in ["street","darts"]:
  street.close(g,self)
  return
 if mode in ["contacts","dialogue"]:
  if mode=="dialogue" and from_contacts:show(g,"contacts")
  else:leave(g)
  return
 if mode=="memory":
  show(g,"chat")
  input.text=last_form
  return
 if mode=="chat" and chat.order.is_empty():
  chat.end_visit()
  trade.suggested=""
  if chat.casual:
   if from_contacts:show(g,"contacts")
   else:leave(g)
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
func begin_chat(g,i,free=false):
 if i>=15 and not g.sim.has_child():return
 trade.example=0
 trade.suggested=""
 chat.begin(g,i,free)
 show(g,"chat")
 if chat.coached() or free:g.speak(chat.line[0])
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
 title=Book.ZH[place]+"   ·   Set %d"%(batch+1)
 run(g,next)
func listing(g,source):
 collection=source
 refresh(g)
 match source:
  "saved":queue=Book.saved(g.s).duplicate(); title="Saved"
  "due":queue=ready.duplicate(); title="Due"
  "custom":queue=Book.read(g.s).get("custom",{}).keys(); title="My phrases"
  "known":
   queue=Book.known(g.s).keys()+Book.bonus(g.s).keys()
   for k in g.s.book:queue.append("b:"+k)
   title="Mastered"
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
  message="Say or type a sentence first."
  return
 if mode=="chat":
  message=""
  chat.send(g,text,voice)
  chat.example=not trade.suggested.is_empty() and trade.English.equivalent(trade.suggested,text)
  trade.suggested=""
  input.text=""
  if not chat.order.is_empty():close_input()
 elif mode=="street":street.submit(g,self,text)
 elif mode=="drill":trade.spoken_answer(g,self,text)
 elif mode=="practice":
  var cafe_line=current.is_valid_int() and int(current)<Book.CAP
  if trade.English.equivalent(line[0],text) or (cafe_line and chat.cafe.same_request(line[0],text)):complete(g)
  else:
   assisted=true
   message="That differs from the example. Edit or check hints."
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
const IRREGULAR={"has":"have","had":"have","did":"do","done":"do","seen":"see","saw":"see","came":"come","went":"go","gone":"go","took":"take","taken":"take","bought":"buy","brought":"bring","said":"say","told":"tell","got":"get","gave":"give","given":"give","knew":"know","known":"know","made":"make","ate":"eat","eaten":"eat","wrote":"write","written":"write"}
func meaning(language=null):
 var word=words[term]
 var keys=[word,word.trim_suffix("'s"),word.trim_suffix("s"),word.trim_suffix("es"),word.trim_suffix("ed"),word.trim_suffix("d"),word.trim_suffix("ing"),word.trim_suffix("ing")+"e"]
 if IRREGULAR.has(word):keys.insert(1,IRREGULAR[word])
 for k in keys:
  if Book.lexicon.has(k):return language.definition(keys,Book.lexicon[k]) if language!=null else Book.lexicon[k]
 var missing="No local entry. Play the sentence again."
 return language.display(missing) if language!=null else missing
func say(g):
 if mode=="practice":g.speak(line[2])
 elif mode=="finish":g.speak(line[0])
 elif mode=="words":g.speak(words[term])
 elif mode=="chat":g.speak(chat.line[0])
# Offer explicit links only for a live, locally resolved answer. Do not
# abandon a pending sale, a lesson or an active route to start a new walk.
func world_action(g,reply,guest=false):
 if reply.is_empty():return ""
 if not guest and (voice.pending!="" or not chat.order.is_empty()):return ""
 var id=reply.get("target",-1)
 if reply.has("special"):
  return "Today's special" if not guest and g.room==0 and reply.special_day==g.s.day and reply.special==g.Life.CafeSpecial.current(g.s) else ""
 if g.room==2 and id==2 and g.venues.market.active() and reply.has("aisle") and not trade.shopping and suspended.is_empty() and chat.context.is_empty():
  if reply.aisle==12:return "Checkout"
  if reply.aisle==13:return "Help desk"
  return "Take me to aisle %02d"%(reply.aisle+1)
 if g.room==0 and id==0 and g.venues.cafe!=null:
  return "Picture menu" if not reply.has("item") else "Top picks"
 var coast=g.venues.coast
 if coast==null or not g.sim.is_solo() or id==g.room or id not in range(coast.guide.NAMES.size()):return ""
 if coast.active and (coast.mode in ["home","cross","wait"] or coast.guide.destination>=0):return ""
 if not guest and (trade.shopping or not suspended.is_empty() or chat.field!="" or not chat.context.is_empty()):return ""
 return "Take me to "+coast.guide.NAMES[id]

func follow_world(g,reply,guest=null):
 if world_action(g,reply,guest!=null)=="":return
 if reply.has("special"):
  g.venues.cafe.menu.preview(g,self,3)
  return
 if g.room==2 and reply.target==2 and reply.has("aisle"):
  chat.end_visit()
  trade.suggested=""
  leave(g)
  g.venues.market.guide(g,reply.aisle,reply.get("product",""))
  return
 if g.room==0 and reply.target==0:
  if guest!=null:
   guest.input.release_focus()
   guest.input.hide()
   g.venues.cafe.menu.open(g)
  else:g.venues.cafe.menu.preview(g,self)
  if reply.has("item"):g.venues.cafe.menu.suggestion(g,reply)
  return
 var target=reply.target
 if guest!=null:guest._release(g)
 else:
  chat.end_visit()
  trade.suggested=""
  leave(g)
 g.auto_scene=-1
 if g.room>=0:g.leave_room()
 var coast=g.venues.coast
 if not coast.active:coast.open(g)
 else:coast.show(g,"walk")
 coast.guide.start(g,coast,target)

func command(g,op):
 if mode=="contacts" and op=="dialogue" and g.venues.social33!=null:
  g.venues.social33.open(g,g.venues.coast,"dialogue")
  return
 if mode=="dialogue":
  var id=op.trim_prefix("talk:")
  if op.begins_with("talk:") and id.is_valid_int():g.venues.social33.talk(g,int(id))
  return
 if cafe_voice.active:
  cafe_voice.command(g,self,op)
  return
 if op=="voice_order":
  cafe_voice.begin(g,self)
  return
 if mode=="darts":
  street.play_command(g,self,op)
  return
 if mode in ["practice","chat","drill","street"] and is_instance_valid(input):
  if op=="send":submit(g);return
  if op=="mic":
   input.release_focus()
   message=""
   voice.mic(g)
   return
 if mode=="street":
  street.command(g,self,op)
  return
 if mode=="memory":
  if op=="forget":
   Book.read(g.s).get("people",{}).erase(str(chat.npc))
   g.sim.dirty=true
   g.sim.save()
   begin_chat(g,chat.npc,true)
  return
 if mode=="chat" and op=="world":
  follow_world(g,chat.world)
  return
 if mode=="chat" and chat.casual:
  if voice.pending!="":return
  match op:
   "difficulty":chat.Social.cycle(g)
   "listen":say(g)
   "words":reveal_words(g)
   "cn":cn=not cn
   "memory":
    last_form=input.text
    show(g,"memory")
   "switch":
    from_contacts=true
    show(g,"contacts")
   "recast":
    if not chat.correction.is_empty():g.speak(chat.correction.sentence)
   "topic":
    chat.change_topic(g)
    message=""
  return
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
   elif op=="words":
    if chat.coached() and chat.order.is_empty():chat.help_at(2)
    reveal_words(g)
   elif op=="switch" and chat.order.is_empty() and not trade.shopping:show(g,"people")
   elif op in ["buy","cancel"] and not chat.order.is_empty():
    chat.settle(g,op=="buy")
    if chat.order.is_empty():make_input(g)
   elif op=="forget" and chat.order.is_empty():
    Book.read(g.s).get("people",{}).erase(str(chat.npc))
    g.sim.dirty=true
    g.sim.save()
    begin_chat(g,chat.npc)
  "contacts":
   if cmd=="npc" and arg.is_valid_int() and i in range(16):begin_chat(g,i,true)
   elif op=="friends" and g.venues.friend_plans!=null:g.venues.friend_plans.open(g)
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
    g.notice("Imported %d. Skipped duplicates and invalid lines."%n)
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
    message="Review later"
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

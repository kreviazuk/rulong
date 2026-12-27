extends RefCounted
const World=preload("res://scripts/features/world_context.gd")
const Book=preload("res://scripts/features/cafe_guest_book.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const PAGE="screen/cafe_guests"
const C=PAGE+"/"

# Keep the conversation at an indoor table, with a window behind the two speakers.
class CafeTable extends "res://scripts/features/story_stage.gd":
 func _place(_g,place):
  stage_place=place
  _box(scene,0,.46,-1.92,5,.92,.12,"995837")
  _box(scene,0,.94,-1.92,5,.10,.26,"efb76c")
  for i in range(-2,3):
   _box(scene,i*1.28,1.94,-1.92,.083,1.91,.12,"945330")
  _box(scene,0,2.19,-1.92,5,.075,.122,"945330")
  for side in [-1,1]:
   _box(scene,1.23*side,2.75,-1.26,.025,1.29,.025,"61412d")
   _shape(scene,1,Vector3(side*1.23,2.087,-1.26),Vector3(.34,.16,.34),"146d68")
   _shape(scene,2,Vector3(side*1.23,1.975,-1.26),Vector3(.14,.14,.14),"ffe68a",true)

var stage=CafeTable.new()
var voice=preload("res://scripts/features/maple_voice.gd").new()
var origin=""
var index=0
var guest={}
var phase=""
var choices=[]
var line=[]
var history=[]
var world={}
var last=""
var pending_text=""
var input
var cn=true
var message=""

static func valid(data,day):return Book.valid(data,day)

func register(v):
 v.cafe_guests=self
 v.add_screen("cafe_guests",draw,close,command)

func label(g,id)->String:
 if id not in [0,1,2]:return ""
 var row=Book.GUESTS[id]
 if Book.read(g.s,id).is_empty():return "Greet "+row.label+"…"
 return "Chat with "+row.name+"…"

func open(g,id):
 if g.room!=0 or g.page not in ["","site"] or id not in [0,1,2]:return
 origin=g.page
 index=id
 guest=Book.GUESTS[id]
 cn=g.s.cn
 g.display(PAGE)
 stage.compose(g,"cafe",17+id,guest.prop)
 var record=Book.read(g.s,id)
 if record.is_empty():
  phase="open"
  line=guest.scene
  choices=guest.open
  return
 _make_input(g)
 var pick=int(record.pick)
 if pick<0:
  phase="pick"
  line=guest.again
  choices=guest.pick
 else:
  phase="talk"
  choices=guest.talk.duplicate()
  line=guest.pick[pick].slice(4,6) if g.s.day>record.day else ["Hey, you're back! "+guest.pick[pick][2],"Welcome back! "+guest.pick[pick][3]]
 g.speak(line[0])

func _release(g):
 if voice.pending!="":voice.cancel()
 if not g.testing:DisplayServer.tts_stop()
 if is_instance_valid(input):
  input.release_focus()
  input.queue_free()
  input=null
 stage.release()
 phase=""
 history.clear()
 world={}
 last=""
 pending_text=""
 message=""

func close(g):
 _release(g)
 g.display(origin)

func _remember(g,pick):
 var records=g.sim.extension_state("cafe_guests")
 records[str(index)]={"day":g.s.day,"pick":pick}
 g.sim.dirty=true
 g.sim.save()

func _reply(g,pair,status=""):
 history.append([last,pair[0]])
 if history.size()>2:history.pop_front()
 line=pair
 message=status
 g.speak(line[0])

func _choose(g,n,text=""):
 world={}
 var row=choices[n]
 last=row[0] if text=="" else text
 if is_instance_valid(input):
  input.release_focus()
  input.clear()
 match phase:
  "open":
   _remember(g,-1)
   phase="pick"
   choices=guest.pick
   _make_input(g)
  "pick":
   _remember(g,n)
   phase="talk"
   choices=guest.talk.duplicate()
  "talk":
   choices.remove_at(n)
   choices.append(row)
 _reply(g,row.slice(2,4))

func _make_input(g):
 input=LineEdit.new()
 input.max_length=120
 input.placeholder_text=g.language.display("Type your reply…")
 input.clear_button_enabled=true
 input.add_theme_font_override("font",g.FONT)
 input.add_theme_font_size_override("font_size",19)
 input.add_theme_color_override("font_color",g.INK)
 input.add_theme_color_override("font_placeholder_color",g.SLATE)
 input.add_theme_color_override("caret_color",g.TEAL)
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
 _position(g)
 input.text_submitted.connect(func(_text):
  if g.page==PAGE:_submit(g))

func _position(g):
 input.position=((g.view-Vector2(926,466))*.5).round()+Vector2(22,378)
 input.size=Vector2(614 if voice.has_mic() else 748,54)

func capture_input(g,e):
 if g.page==PAGE and is_instance_valid(input) and input.has_focus() and e is InputEventKey:
  if e.keycode==KEY_ESCAPE and e.pressed:input.release_focus()
  return true
 return false

func _normalized(text):
 return text.to_lower().replace("’","'").replace(",","").rstrip(".?!")

func _submit(g):
 if not is_instance_valid(input) or voice.pending!="":return
 var text=g.venues.learning.chat.clean(input.text).strip_edges()
 if text.is_empty():
  message="Type a reply or pick a line below."
  return
 var key=_normalized(text)
 for i in choices.size():
  if key==_normalized(choices[i][0]):
   _choose(g,i,text)
   return
 if phase=="pick":
  var options=[[["boat","fishing boat"],["sunset","sky"]],[["beach"],["hill","hills"]],[["cup","coffee cup"],["rain"]]][index]
  for prefix in ["how about ","i'd pick ","i prefer ","i choose ","try "]:key=key.trim_prefix(prefix)
  key=key.trim_prefix("the ").trim_prefix("a ")
  for i in 2:
   if key in options[i]:
    _choose(g,i,text)
    return
 input.release_focus()
 world=World.answer(g,16+index,text,true,world)
 if not world.is_empty():
  input.clear()
  last=text
  _reply(g,world.pair,World.status(g.s))
  return
 if g.testing or (voice.plugin==null and voice.binary==""):
  input.clear()
  last=text
  _fallback(g)
  return
 pending_text=text
 input.editable=false
 var system="You are "+guest.name+", "+guest.role+". Chat with another cafe guest in Maple Bay. Never take orders or claim payments. "
 system+=Social.RULES[Social.level(g.s)-1]+" Reply in English on one line. After a slash give a short English hint. No labels."
 system+=World.RULES+World.hint(g,16+index,text,true)
 voice.ask(World.chatml(system,text,history,line[0] if history.is_empty() else ""))

func _fallback(g):
 var key=_normalized(last)
 var pair=["Tell me a little more about that.","Ask for details."]
 if key in ["hello","hi","hey","how are you","nice to meet you"]:
  pair=["Hi! I'm "+guest.name+". It's nice to chat with you.","Hi, I'm "+guest.name+". Good to meet you."]
 elif key in ["bye","goodbye","see you","see you later"]:
  pair=["See you next time!","See you soon!"]
 elif key in ["what's your name","what is your name","who are you"]:
  pair=["I'm "+guest.name+". What can I call you?","My name is "+guest.name+". What's yours?"]
 else:
  var prompts=[["photo","film","tip"],["pepper","beginner","keep going"],["call","nervous","taught"]][index]
  for n in prompts.size():
   if prompts[n] in key:
    pair=guest.talk[n].slice(2,4)
    break
 _reply(g,pair,"Built-in chat")

func _receive(g,result):
 last=pending_text
 pending_text=""
 input.clear()
 var reply=result.trim_prefix("answer:").split("/",true,1)
 var en=g.venues.learning.chat.clean(reply[0]).strip_edges().trim_prefix(guest.name+": ").strip_edges()
 if not result.begins_with("answer:") or en.is_empty() or World.unsafe_reply(result):
  _fallback(g)
  if result=="model_missing":message=voice.MODEL_HINT
  return
 if en.length()>108:en=en.left(107)+"…"
 var zh=World.clean(reply[1]).left(38) if reply.size()==2 else ""
 _reply(g,[en,zh],"Local "+voice.reply_model)

func tick(g,dt):
 if g.page!=PAGE:
  if phase!="" and g.page==g.venues.cafe.menu.PAGE and g.venues.cafe.menu.origin==PAGE:return
  if phase!="":_release(g)
  return
 stage.tick(g,dt)
 if is_instance_valid(input):
  if not input.visible:input.show()
  _position(g)
 if voice.pending=="":return
 if voice.pending=="listening" and not g.get_window().has_focus():
  voice.cancel()
  input.editable=true
  message="Recording stopped."
  return
 var thinking=voice.pending in ["thinking","model_error"]
 var result=voice.poll()
 if result=="":return
 input.editable=true
 if thinking:_receive(g,result)
 elif result.begins_with("heard:"):
  input.text=result.substr(6).strip_edges()
  message="Check the transcript, then tap Send."
 else:message={"granted":"Mic enabled. Tap again to speak.","denied":"Mic access denied. Type instead.","empty":"Couldn't hear that. Try again.","error":"Voice unavailable. Try typing."}.get(result,"Stopped.")

func command(g,op):
 if op=="cn":
  cn=not cn
  return
 if op=="cancel" and voice.pending!="":
  voice.cancel()
  pending_text=""
  input.editable=true
  message="Stopped."
  return
 if op=="mic" and phase!="open" and voice.has_mic():
  input.release_focus()
  input.editable=false
  voice.mic(g)
  return
 if voice.pending!="":return
 match op:
  "world":g.venues.learning.follow_world(g,world,self)
  "listen":g.speak(line[0])
  "sample0","sample1":g.speak(choices[int(op.right(1))][0])
  "pick0","pick1":_choose(g,int(op.right(1)))
  "send":_submit(g)

func draw(g):
 var first=phase=="open"
 var busy=voice.pending!=""
 var title="Café  ·  "+(guest.label if first else guest.name)
 g.panel(926,466,title,"chat")
 var link=g.venues.learning.world_action(g,world,true)
 if not busy and link!="":g.button(495,12,211,46,link,C+"world",g.GOLD,"cup" if world.target==0 else "compass",16)
 g.button(718,12,126,46,"Hints  "+("on" if cn else "off"),C+"cn",g.MINT if cn else g.PAPER,"",17)
 stage.draw(g,22,68,309,298)
 g.card(g.rect(345,68,559,127),g.NAVY,16,2)
 var translate=cn and line[1]!=""
 g.venues.learning.ui.lines(g,line[0],363,116 if translate else 132,458,20,g.WHITE)
 if translate:g.txt(line[1],363,168,16,g.MINT,0,458)
 g.button(834,105,54,52,"","" if busy else C+"listen",g.GOLD,"sound")
 g.txt("Choose an opener" if first else ("Offer an idea" if phase=="pick" else "Keep chatting"),347,214,16,g.INK)
 if last!="":
  var caption=last if last.length()<=43 else last.left(42)+"…"
  g.txt("Me  ·  "+caption,902,214,16,g.SLATE,2,420)
 for i in 2:
  var y=232+i*70
  var row=choices[i]
  var box=g.rect(345,y,490,62)
  g.card(box,g.PAPER if busy else g.MINT,13,2)
  g.txt(row[0],362,y+(20 if cn else 31),19,g.INK,0,458)
  if cn:g.txt(row[1],362,y+44,15,g.SLATE,0,458)
  if not busy:g.hit(box,C+"pick"+str(i))
  g.button(846,y,58,62,"","" if busy else C+"sample"+str(i),g.PAPER,"sound")
 if first:
  g.txt("Choose a greeting. After introductions you can chat freely.",23,411,19,g.SLATE)
  g.button(734,383,170,54,"Maybe later","back",g.PAPER)
  return
 if voice.has_mic():
  g.button(648,378,122,54,"Done" if voice.pending=="listening" else "Speak",C+"mic" if voice.pending in ["","listening"] else "",g.MINT)
 g.button(782,378,122,54,"Cancel" if busy else "Send",C+("cancel" if busy else "send"),g.CORAL if busy else g.TEAL)
 var hint={"thinking":guest.name+" is thinking…","permission":"Allow microphone access.","loading":"Preparing audio…","listening":"Listening. Tap Done to finish."}.get(voice.pending,message)
 if hint!="":g.txt(hint,25,448,15,g.SLATE,0,873)

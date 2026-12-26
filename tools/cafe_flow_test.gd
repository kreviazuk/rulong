extends "res://tools/first_day_test.gd"

# --headless --script tools/cafe_flow_test.gd -- --smoke --coast
# Reuse first_day's unique temporary slots, touch hit tests and coast routing.
const Progress=preload("res://scripts/features/cafe_progress.gd")

func send_line(text):
 var f=g.venues.learning
 if not check(is_instance_valid(f.input),"editor for "+text):return false
 f.input.text=text
 if not (await tap(L+"send")):return false
 return check(f.voice.pending=="" and not f.chat.live,"local response to "+text)

func open_counter():
 if not (await tap(H+"menu")) or not (await tap(H+"order")):return false
 var f=g.venues.learning
 if not check(g.room==0 and g.page=="screen/learning" and f.mode=="chat" and f.chat.npc==0,"talk to Mia"):return false
 check(f.chat.field=="" and f.chat.order.is_empty() and f.chat.context.is_empty(),"no previous drink")
 check(f.chat.help_level==0 and f.chat.peak_help==0,"fresh conversation")
 return check(is_instance_valid(f.input) and f.input.text.is_empty(),"blank editor")

func leave_counter():
 if not (await tap("back")) or not (await tap("leave")):return false
 return check(g.page=="screen/coast" and g.room<0,"back on the coast")

# Exercise the same plugin contract without accessing models or the microphone.
class ChatPlugin:
 var result=""
 func ask(_prompt):pass
 func poll():return result
 func cancel():pass
 func chat_model():return "Qwen3-4B"

func chat_while_ordering():
 var f=g.venues.learning
 var plugin=f.voice.plugin
 var fake=ChatPlugin.new()
 f.voice.plugin=fake
 fake.result="model_missing"
 f.voice.ask("Hello")
 f.tick(g,.01)
 check(f.message==f.voice.MODEL_HINT and f.voice.pending=="" and not f.chat.live,"missing model hint")
 check(f.chat.field=="size" and f.chat.order.is_empty() and g.s.cash==500,"missing model keeps drink draft")
 f.message=""
 fake.result="model_error"
 f.voice.ask("Hello")
 f.tick(g,.01)
 check(f.voice.pending=="" and f.message=="" and not f.chat.live,"temporary model failure")
 fake.result="answer:Hello there!"
 f.voice.ask("Hello")
 f.voice.cancel()
 f.tick(g,.01)
 check(not f.chat.live,"ignored late model answer")
 f.voice.ask("Hello")
 f.tick(g,.01)
 check(f.chat.live and f.voice.reply_model=="Qwen3-4B" and f.chat.field=="size","phone model source and intact draft")
 f.voice.plugin=plugin

func abandon_draft():
 if not (await open_counter()):return false
 var c=g.venues.learning.chat
 if not (await send_line("I'd like a latte.")):return false
 chat_while_ordering()
 if not (await tap(L+"keywords")):return false
 check(c.field=="size" and c.help_level==2,"draft with a hint")
 if not (await tap(L+"example")) or not (await tap(L+"hear_sample")):return false
 check(g.venues.learning.input.text=="A large one, please." and c.field=="size","only model the part Mia asked for")
 if not (await leave_counter()):return false
 check(c.field=="" and c.peak_help==0 and c.cafe.draft.is_empty(),"leaving discards draft and hints")
 return check(Progress.info(g.s).orders==0 and g.s.cash==500,"nothing earned by leaving")

func cancel_revision():
 if not (await open_counter()):return false
 var f=g.venues.learning
 var c=f.chat
 if not (await tap(L+"example")):return false
 check(c.help_level==3 and f.input.text==c.sample(g),"optional written model")
 await frame()
 check(c.last=="" and c.order.is_empty() and Progress.info(g.s).orders==0,"no automatic send or purchase")
 if not (await tap(L+"send")):return false
 if not (await tap(L+"revise")):return false
 g.activate(L+"buy")
 check(c.order.is_empty() and c.peak_help==3 and g.s.cash==500,"revision invalidates old confirmation")
 if not (await send_line("Make it hot.")):return false
 check(c.order.get("item")=="large hot latte" and c.order.get("sugar")=="less sugar","edit only the temperature")
 if not (await tap(L+"cancel")):return false
 g.activate(L+"buy")
 check(c.order.is_empty() and c.context.is_empty() and c.peak_help==0,"cancel clears context")
 return check(Progress.info(g.s).orders==0 and g.s.cash==500 and g.s.coffee==0,"no reward or payment on stale taps")

# Inject the recognition result only. A headless test never opens a real microphone.
class VoiceReply:
 extends RefCounted
 var pending=""
 func has_mic():return true
 func cafe_ready():return false
 func mic(_g):pending="loading"
 func cancel():pending=""
 func poll():
  pending=""
  return "heard:I'd like a tea."

func independent_order():
 var f=g.venues.learning
 var c=f.chat
 if not (await tap(L+"listen")):return false
 var voice=f.voice
 f.voice=VoiceReply.new()
 var pressed=await tap(L+"mic")
 await frame()
 f.voice=voice
 if not pressed:return false
 check(f.input.text=="I'd like a tea." and c.field=="" and c.order.is_empty(),"speech is an editable draft, never an automatic order")
 if not (await send_line("I'd like a latte.")):return false
 check(c.field=="size" and c.order.is_empty() and c.peak_help==0,"wait for size without giving a hint")
 if not (await send_line("A large one, please.")):return false
 check(c.field=="temp" and c.order.is_empty() and c.help_level==0,"wait for hot or iced")
 if not (await send_line("Iced, with less sugar.")):return false
 if not check(c.field=="" and c.order.get("cost")==6 and c.order.get("qty")==1,"one large drink pending"):return false
 check(c.order.item=="large iced latte" and c.order.sugar=="less sugar","merge details across turns")
 check(Progress.info(g.s).orders==0 and g.s.cash==500 and c.peak_help==0,"await explicit payment")
 if not (await tap(L+"buy")):return false
 g.activate(L+"buy")
 var p=Progress.info(g.s)
 check(g.s.cash==494 and g.s.coffee==1 and p.orders==1,"pay exactly once")
 check(p.solo==1 and p.assisted==0 and p.last_help==0 and p.today_solo==1,"independent order")
 check("solo" in c.result_note and "bakery" in c.result_note,"independent feedback suggests next shop")
 return check(p.target==4 and p.due==2 and Progress.due(g.s)==-1,"bakery visit scheduled for tomorrow")

func assisted_order():
 var f=g.venues.learning
 var c=f.chat
 if not (await tap(L+"cn")):return false
 check(c.help_level==1 and c.line[1]!="" and f.input.text.is_empty(),"hint only")
 if not (await tap(L+"keywords")):return false
 check(c.help_level==2 and f.input.text.is_empty(),"keywords leave room to reply")
 if not (await tap(L+"example")):return false
 check(c.help_level==3 and not f.input.text.is_empty() and c.order.is_empty(),"example stays editable")
 if not (await send_line("I'd like a latte.")):return false
 check(c.field=="size" and c.help_level==0 and c.peak_help==3,"remember prior help across turns")
 if not (await send_line("A large one, please.")) or not (await send_line("Iced, with less sugar.")):return false
 check(c.peak_help==3 and Progress.info(g.s).orders==1,"unpaid assisted order excluded")
 if not (await tap(L+"buy")):return false
 var p=Progress.info(g.s)
 check(p.orders==2 and p.solo==1 and p.assisted==1 and p.last_help==3,"highest hint counts even after editing")
 check("examples" in c.result_note,"feedback reflects strongest help")
 check(p.today_assisted==1 and p.today_solo==1 and p.transfers==0 and p.due==2,"same day repeat leaves schedule intact")
 check(g.s.coffee==2 and g.s.cash==488 and c.peak_help==0,"new order starts clean")
 return await leave_counter()

func bakery_visit():
 if not check(g.sim.sleep_at(3),"next morning"):return false
 await unload()
 launch()
 g.s.pace=false
 var p=Progress.info(g.s)
 check(g.s.day==2 and not g.sim.fallback and p.orders==2 and p.today_solo==0 and p.today_assisted==0,"reload and reset only daily totals")
 if not check(Progress.due(g.s)==4,"bakery visit due"):return false
 check("1 solo, 1 with hints" in g.s.diary.back().lines.back() and "bakery" in g.s.diary.back().lines.back().to_lower(),"daily order summary and next destination")
 if not (await tap(H+"menu")) or not (await tap(H+"order_review")) or not arrive(4):return false
 if not (await tap("ext/bakery/counter")):return false
 var c=g.venues.learning.chat
 check(c.npc==4 and c.peak_help==0 and c.field=="","new counter without help")
 var bread=g.s.bread
 if not (await send_line("How much for two rolls?")):return false
 check(c.order.is_empty() and "$10" in c.line[0] and Progress.info(g.s)==p,"price enquiry alone earns nothing")
 if not (await send_line("I’ll take them.")):return false
 check(c.order.get("cost")==10 and Progress.info(g.s)==p,"pronoun refers to the quote, payment still pending")
 if not (await tap(L+"buy")):return false
 g.activate(L+"buy")
 p=Progress.info(g.s)
 check(g.s.cash==478 and g.s.bread==bread+2 and p.orders==3,"one bakery purchase")
 check(p.solo==2 and p.assisted==1 and p.today_solo==1 and p.today_assisted==0 and p.last_help==0,"independent in a different shop")
 check(p.transfers==1 and p.target==10 and p.due==5 and Progress.due(g.s)==-1,"flowers due in three days")
 check("Reviewed" in c.result_note,"shop transfer acknowledged")
 check(g.s.extensions.get("errands_en",{}).get("bakery-road-trip",{}).get("seen",false),"multi-turn order linked to a matching phrase")
 var disk=Life.new(true,slot,true)
 return check(disk.source=="primary" and disk.is_solo() and disk.s.cash==478 and Progress.info(disk.s)==p,"checkout and progress persisted together")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 launch()
 g.s.pace=false
 check(g.sim.is_solo() and g.sim.path==slot and Progress.info(g.s).orders==0,"isolated new life")
 if (await abandon_draft()) and (await cancel_revision()) and (await independent_order()) and (await assisted_order()):
  check(await bakery_visit(),"day two transfer")
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:await process_frame
 print("Cafe flow tests: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

extends RefCounted

# Half-duplex: only the end of our own utterance (or an explicit skip)
# can arm the next turn. Captions never enter the order parser.
const UI=preload("res://scripts/features/cafe_voice_ui.gd")
const Turn=preload("res://scripts/features/cafe_voice_turn.gd")
const QUIET_MS=260
const CHAT_BUDGET_MS=8000
var active=false
var phase=""
var heard=""
var hint=""
var cn=false
var voice_id=""
var utterance=1000
var started=false
var ended=false
var wait_since=0
var quiet_since=-1
var next_partial=0
var empty_turns=0
var end_after=false
var typed=""
var last_text=""

func available(g,f):
 return g.page==f.PAGE and f.mode=="chat" and g.room==0 and f.chat.npc==0 and not f.chat.casual and f.voice.cafe_ready()

func begin(g,f):
 if active or not available(g,f) or f.voice.pending!="" or not f.chat.order.is_empty():return
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty():
  f.message="请先启用系统英语语音包，也可以继续打字。"
  return
 voice_id=voices[0]
 typed=f.input.text if is_instance_valid(f.input) else ""
 f.close_input()
 active=true
 empty_turns=0
 end_after=false
 cn=f.chat.help_level>0
 heard=""
 f.message=""
 f.stage.voice_turn="idle"
 if f.chat.field=="" and f.chat.context.is_empty():
  f.chat.live=false
  f.chat.world={}
  var previous=f.chat.memory(g).get("order","")
  f.chat.line=Turn.greeting(g) if previous=="" else ["Welcome back! You had a "+previous+" last time. What can I get you?","欢迎回来！今天想喝点什么？"]
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED,_on_start)
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,_on_end)
 _prepare(f)

func _prepare(f):
 _silence(f)
 phase="preparing"
 hint="先准备英语识别，等 Mia 说完再开麦。"
 if not f.voice.cafe_mic(true):_pause(f,"语音暂不可用，可以切回文字。")

func _silence(f):
 utterance+=1
 f.voice.cancel()
 DisplayServer.tts_stop()
 f.stage.voice_turn="idle"

func close(g,f,restore=true,reason=""):
 if not active:return
 active=false
 _silence(f)
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED,Callable())
 DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED,Callable())
 phase=""
 heard=""
 last_text=""
 f.stage.voice_turn=""
 if restore and g.page==f.PAGE and f.mode=="chat":
  if f.chat.order.is_empty():
   f.make_input(g)
   f.input.text=typed
  else:Turn.review(f.chat)
  f.message=reason
 typed=""

func _pause(f,why):
 _silence(f)
 phase="paused"
 hint=why

func lost_focus(f):
 if not active or phase=="paused":return
 # Permission prompts may temporarily cover the window. Preparing has
 # no audio capture and cannot progress until the window regains focus.
 if phase=="preparing" and f.voice.pending in ["permission","preparing"]:return
 _pause(f,"已停止收音，点继续后才会重新开启。")

func _on_start(id):
 if active and phase=="speaking" and id==utterance:started=true

func _on_end(id):
 if active and phase=="speaking" and id==utterance:ended=true

func _speak(f):
 var c=f.chat
 utterance+=1
 phase="speaking"
 started=false
 ended=false
 quiet_since=-1
 wait_since=Time.get_ticks_msec()
 f.stage.voice_turn="idle"
 hint="说完停一下，Mia 会自动接话。"
 if c.live:hint=f.voice.reply_model+"  ·  本机生成的闲聊不会替你下单。"
 if not c.order.is_empty():hint="可以说堂食或打包，也可以修改订单。" if c.service=="" else "说 Yes 进入核对，也可以改口。付款需要手动确认。"
 if end_after:hint="本次语音点单已结束。"
 DisplayServer.tts_speak(c.line[0],voice_id,80,1.,.94,utterance,true)

func _playback(g,f,now):
 var talking=DisplayServer.tts_is_speaking()
 if talking:
  started=true
  quiet_since=-1
  f.stage.voice_turn="mia"
 elif ended or started:
  f.stage.voice_turn="idle"
  if quiet_since<0:quiet_since=now
  if now-quiet_since>=QUIET_MS:
   if end_after:
    close(g,f)
    return
   phase="listening"
   heard=""
   next_partial=0
   if not f.voice.cafe_mic(false):_pause(f,"麦克风暂不可用，请重试。")
   return
 if now-wait_since>20000 or (not started and not ended and now-wait_since>4500):
  _pause(f,"没有收到播报完成信号。请检查英语语音包。")

func _heard(g,f,text):
 var c=f.chat
 heard=text.left(120)
 last_text=text.left(120)
 empty_turns=0
 f.stage.voice_turn="idle"
 # Never interpret just the start of a long or interrupted phrase.
 var action=Turn.turn(g,c,text)
 if cn:c.help_at(1)
 match action:
  "exit","review":
   close(g,f)
   return
  "chat":
   phase="thinking"
   hint="正在本机生成回复，麦克风已关闭。"
   f.voice.ask(Turn.prompt(g,c,text))
   return
  "end":end_after=true
 _speak(f)

func _generated(g,f,result):
 var c=f.chat
 # Even an unexpected price or receipt in a generated answer is discarded.
 var invalid=not result.begins_with("answer:") or Turn.Guard._has(result.to_lower(),"[$0-9]|\\b(dollars?|paid|charged|receipt|confirmed|payment|your total)\\b")
 if not invalid:
  var request=c.last
  c.last=last_text
  c.receive(g,result,false)
  c.last=request
 if invalid or not c.live:Turn.ask_again(c)
 _speak(f)

func tick(g,f):
 if not active:return
 if not available(g,f):
  close(g,f,false)
  return
 if not g.get_window().has_focus():
  lost_focus(f)
  return
 if phase=="paused":return
 var now=Time.get_ticks_msec()
 if phase=="speaking":
  _playback(g,f,now)
  return
 var result=f.voice.poll()
 # A cold model can take much longer than a spoken turn. Never leave
 # someone waiting at the counter, and discard the late completion.
 if result=="" and phase=="thinking" and now-f.voice.since>CHAT_BUDGET_MS:
  f.voice.cancel()
  result="model_error"
 if result=="":
  if phase=="listening" and f.voice.pending=="listening" and now>=next_partial:
   next_partial=now+130
   heard=f.voice.partial_text()
   f.stage.voice_turn="alex" if heard!="" else "idle"
  return
 if result=="ready" and phase=="preparing":_speak(f)
 elif result.begins_with("heard:") and phase=="listening" and result.substr(6).strip_edges()!="":
  _heard(g,f,result.substr(6).strip_edges())
 elif result=="empty" or result=="heard:":
  empty_turns+=1
  if empty_turns>=2:
   _pause(f,"没有听清，已关麦。准备好后点继续。")
   return
  f.chat.live=false
  Turn.ask_again(f.chat)
  _speak(f)
 elif phase=="thinking" and (result.begins_with("answer:") or result=="model_error"):_generated(g,f,result)
 elif result=="denied":close(g,f,true,"麦克风未授权，可以用键盘继续点单。")
 elif result=="cancelled":_pause(f,"语音已停止，准备好后点继续。")
 else:close(g,f,true,"语音暂不可用，可以打字或用单句录音。")

func command(g,f,op):
 match op:
  "voice_stop":close(g,f)
  "voice_cn":
   cn=not cn
   f.chat.help_at(1 if cn else 0)
  "voice_pause":
   if phase=="paused":
    empty_turns=0
    _prepare(f)
   elif phase!="preparing":_pause(f,"已关麦，点继续会重听 Mia 的问题。")
  "voice_skip":
   if phase=="speaking":
    utterance+=1
    DisplayServer.tts_stop()
    ended=true
    quiet_since=-1
  "voice_finish":
   if phase=="listening" and f.voice.pending=="listening":f.voice.mic(g)

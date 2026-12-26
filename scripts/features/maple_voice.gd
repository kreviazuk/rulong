extends RefCounted
# The language model only returns speech. Save changes are explicit game actions.
const MODEL_HINT="Install Qwen3-4B for AI chat."
var plugin
var pending=""
var process={}
var since=0.
var binary=""
var weights=""
var microphone=""
var reply_model=""
func _init():
 if Engine.has_singleton("MapleVoice"):plugin=Engine.get_singleton("MapleVoice")
 elif OS.get_name()=="macOS":
  var root=OS.get_executable_path().get_base_dir()
  var folders=[ProjectSettings.globalize_path("res://.tools/voice/"),root+"/../../../../Resources/",root+"/../Resources/"]
  for dir in folders:
   if not FileAccess.file_exists(dir+"qwen.gguf"):continue
   weights=dir+"qwen.gguf"
   binary=dir+"mac/maplechat" if FileAccess.file_exists(dir+"mac/maplechat") else dir+"maplechat"
   if FileAccess.file_exists(dir+"voice/maplelisten"):microphone=dir+"voice/maplelisten"
   break
func has_mic():return plugin!=null or microphone!=""
func cancel():
 if plugin!=null:plugin.cancel()
 if not process.is_empty():
  if OS.is_process_running(process.pid):OS.kill(process.pid)
  process.clear()
 pending=""
func mic(g):
 if not has_mic():return
 if pending=="listening":
  if plugin!=null:plugin.finish()
  elif not process.is_empty() and OS.is_process_running(process.pid):OS.execute("/bin/kill",["-USR1",str(process.pid)])
  return
 if pending!="":return
 if not g.testing:DisplayServer.tts_stop()
 pending="loading"
 since=Time.get_ticks_msec()
 if plugin!=null:plugin.listen()
 else:
  process=OS.execute_with_pipe(microphone,[],false)
  pending="error" if process.is_empty() else "listening"
# Coffee mode explicitly prepares permission and the recognizer before
# starting a single recording. An older helper must never start as a fallback.
func cafe_ready():
 if plugin!=null:return plugin.has_method("prepare_mic") and plugin.has_method("listen_cafe")
 return microphone!=""

func cafe_mic(prepare):
 if pending!="" or not cafe_ready():return false
 since=Time.get_ticks_msec()
 pending="loading"
 if plugin!=null:
  if prepare:
   plugin.prepare_mic()
   if plugin.poll()=="permission":pending="permission"
  else:plugin.listen_cafe()
 else:
  process=OS.execute_with_pipe(microphone,["--prepare" if prepare else "--cafe"],false)
  if process.is_empty():pending="error"
  else:pending="preparing" if prepare else "listening"
 return true

func partial_text():
 if pending=="listening" and plugin!=null and plugin.has_method("partial_text"):
  return plugin.partial_text().strip_edges().left(120)
 return ""

func ask(prompt):
 cancel()
 since=Time.get_ticks_msec()
 pending="thinking"
 if plugin!=null:
  plugin.ask(prompt)
 elif binary!="" and FileAccess.file_exists(binary):
  process=OS.execute_with_pipe(binary,[weights],false)
  if not process.is_empty():
   process.stdio.store_buffer((prompt+String.chr(30)).to_utf8_buffer())
   process.stdio.flush()
  else:pending="model_error"
 else:pending="model_error"
func poll():
 if pending=="":return ""
 var timeout=90000 if pending=="thinking" and plugin!=null else 45000
 if Time.get_ticks_msec()-since>timeout:
  var code="model_error" if pending=="thinking" else "error"
  cancel()
  return code
 var result=pending
 if plugin!=null:
  result=plugin.poll()
  if result.begins_with("answer:"):
   reply_model=plugin.chat_model() if plugin.has_method("chat_model") else "Local AI"
 elif not process.is_empty():
  if OS.is_process_running(process.pid):return ""
  var data=process.stdio.get_buffer(2048).get_string_from_utf8().strip_edges()
  if pending in ["preparing","listening"]:result="error" if data.is_empty() else data
  else:
   result="model_error" if data.is_empty() else "answer:"+data
   if not data.is_empty():reply_model="Qwen2.5-0.5B"
  process.clear()
 if result in ["permission","listening","loading","thinking"]:
  pending=result
  return ""
 pending=""
 return result if result!="" else "cancelled"

extends "res://scripts/features/maple_voice.gd"

# Only the device plug-in is a double. The caller still traverses the shipping
# MapleVoice.ask/poll/cancel bridge, including its pending and reply_model fields.
class Device extends RefCounted:
 const FLOWERS="We arranged flowers together."
 const CAFE="Yellow would brighten the whole room. Shall we mix in a few white daisies?"
 const HARBOR="Those flowers would look lovely by the water. What do you think?"
 const RIBBON="I can picture that. Would you add a ribbon?"
 const GIFT="That sounds lovely. Who would you give them to?"
 const FREE=[
  "I'm glad we have a minute to talk. How's your day going?",
  "That sounds interesting. What got you into it?",
  "I'd love to hear more. What was the best part?"
 ]
 var missing=false
 var delay=18
 var result=""
 var prompt=""
 var token=0
 var asks=0
 var polls=0
 var stops=0
 var _left=0
 var _state=""
 var _answer=""

 func ask(text):
  cancel()
  asks+=1
  prompt=text
  _state="thinking"
  _left=0 if missing else delay
  if missing:_answer="model_missing"
  elif result!="":_answer=result
  elif FLOWERS in text.get_slice("<|im_end|>",0):
   var first=HARBOR if "harbor" in text.get_slice("<|im_end|>",0).to_lower() else CAFE
   for sentence in [first,RIBBON,GIFT]:
    if "<|im_start|>assistant\n"+sentence not in text:
     _answer="answer:"+sentence
     break
  else:_answer="answer:"+FREE[(asks-1)%FREE.size()]

 func poll():
  polls+=1
  if _state=="thinking":
   if _left==0:publish(token,_answer)
   elif _left>0:_left-=1
  return _state

 # Mirrors MapleVoice.java's request check before publishing a late result.
 func publish(id,reply):
  if token!=id:return false
  _state=reply
  return true

 func cancel():
  token+=1
  if _state=="thinking":stops+=1
  _state=""
  _answer=""
  prompt=""

 func chat_model():return "Scripted test"

func _init():
 plugin=Device.new()

func has_mic():return false

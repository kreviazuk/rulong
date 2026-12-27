extends RefCounted

const DRIVE=["gas","brake","reverse","action"]
const TURN=["left","right"]
const KEYS={
 KEY_LEFT:"left",KEY_A:"left",KEY_RIGHT:"right",KEY_D:"right",
 KEY_UP:"gas",KEY_W:"gas",KEY_DOWN:"brake",KEY_S:"brake",
 KEY_X:"reverse",KEY_SPACE:"action",KEY_R:"retry",KEY_V:"view",
 KEY_ENTER:"confirm",KEY_KP_ENTER:"confirm",KEY_ESCAPE:"back",KEY_B:"back"
}
var _keys={}
var _touches={}
var _pulses={}

func clear():
 _keys.clear()
 _touches.clear()
 _pulses.clear()

func key(event:InputEventKey)->String:
 var code=event.keycode if event.keycode else event.physical_keycode
 if event.echo or not KEYS.has(code):return ""
 if not event.pressed:
  _keys.erase(code)
  return ""
 if _keys.has(code):return ""
 var op=KEYS[code]
 _keys[code]=op
 if op in TURN or op=="action":_pulses["key"+str(code)]=op
 if op in DRIVE or op in TURN:return ""
 return op

func _hit(p,hot):
 for op in hot:
  if hot[op].has_point(p):return op
 return ""

func pointer(id:int,kind:String,p:Vector2,hot:Dictionary)->String:
 if kind=="cancel" or not p.is_finite():
  _touches.erase(id)
  _pulses.erase(id)
  return ""
 var hit=_hit(p,hot)
 if kind=="down":
  _pulses.erase(id)
  _touches[id]={"start":hit,"current":hit}
  if hit in TURN or hit=="action":_pulses[id]=hit
 elif _touches.has(id):
  var press=_touches[id]
  if kind=="up":
   _touches.erase(id)
   if hit==press.start and hit not in DRIVE and hit not in TURN:return hit
  elif kind=="move":
   # Sliding a thumb from gas onto Jump keeps propulsion. It can never
   # fire a menu command or steal the opposite thumb's steering contact.
   if press.start in TURN:
    press.current=hit if hit in TURN else ""
    _pulses.erase(id)
   elif press.start in DRIVE:
    press.current=hit if hit in DRIVE else ""
    if hit=="action":_pulses[id]=hit
 return ""

func active(op:String)->bool:
 for code in _keys:
  if _keys[code]==op:return true
 for id in _touches:
  var press=_touches[id]
  if press.current==op:return true
  if op=="gas" and press.start=="gas" and press.current=="action":return true
 return false

func choose(branch:String):
 # A tap on either half of the bilingual sign has the same timing and
 # steering rules as tapping the corresponding direction button.
 _pulses["sign"]="left" if branch=="ridge" else "right"

func _sample(op):
 return active(op) or _pulses.values().has(op)

func read()->Dictionary:
 # A tap can start and finish between two simulation frames.
 var result={"steer":float(_sample("right"))-float(_sample("left")),
  "action":_sample("action"),"gas":active("gas"),"brake":active("brake"),"reverse":active("reverse")}
 _pulses.clear()
 return result

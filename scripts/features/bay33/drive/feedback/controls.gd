extends RefCounted

# Keep independent owners even when the pedal finger slides onto the brake
# or a third finger clicks a dashboard control. No write-through to walk input.
const MOVE={KEY_W:"go",KEY_UP:"go",KEY_S:"brake",KEY_SPACE:"brake",KEY_DOWN:"brake",
 KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right"}
const ACTION={KEY_P:"park",KEY_B:"park",KEY_ESCAPE:"park",KEY_C:"camera",
 KEY_R:"shift",KEY_F:"fuel",KEY_H:"wash",KEY_T:"recover",KEY_G:"assist"}
const PAD={JOY_BUTTON_B:"park",JOY_BUTTON_Y:"camera",JOY_BUTTON_RIGHT_SHOULDER:"shift"}
var _owners={}
var _held={}
var _wheel=0.
var _pedal=""
var _latched={}

func reset():
 _owners.clear()
 _held.clear()
 _wheel=0.
 _pedal=""
 # A held controller trigger must return to neutral after a focus change,
 # gear selection or service. Touch/key owners are already cleared above.
 _latched.clear()
 for pad in Input.get_connected_joypads():
  for input in [JOY_AXIS_LEFT_X,JOY_AXIS_TRIGGER_RIGHT,JOY_AXIS_TRIGGER_LEFT]:
   if absf(Input.get_joy_axis(pad,input))>.17:_latched[Vector2i(pad,input)]=true

func _analog(pad,input):
 var key=Vector2i(pad,input)
 var value=Input.get_joy_axis(pad,input)
 if key in _latched:
  if absf(value)<=.17:_latched.erase(key)
  return 0.
 return value

func axis():
 var value=_wheel
 for op in _held.values():
  if op=="left":value-=1.
  if op=="right":value+=1.
 for pad in Input.get_connected_joypads():
  var stick=_analog(pad,JOY_AXIS_LEFT_X)
  if absf(stick)>.17:value+=stick
 return clampf(value,-1.,1.)

func _pressed(op,trigger):
 if _pedal==op or op in _held.values():return true
 for pad in Input.get_connected_joypads():
  if _analog(pad,trigger)>.25:return true
 return false

func gas():
 return _pressed("go",JOY_AXIS_TRIGGER_RIGHT)

func braking():
 return _pressed("brake",JOY_AXIS_TRIGGER_LEFT)

func _hit(areas,p):
 for op in areas:
  if areas[op].has_point(p):return op
 return ""

func _pointer(id,p,event,areas):
 var over=_hit(areas,p)
 if event=="down":
  if id in _owners or over=="":return ""
  var role=over
  if over in ["left","right"]:role="wheel"
  if over in ["go","brake"]:role="pedal"
  if role in _owners.values():return ""
  _owners[id]=role
 if not _owners.has(id):return ""
 var owner=_owners[id]
 if event=="cancel" or event=="up":
  _owners.erase(id)
  if owner=="wheel":_wheel=0.
  elif owner=="pedal":_pedal=""
  elif owner==over and event=="up":return owner
 elif owner=="wheel" and areas.has("left"):
  var span=areas.left.merge(areas.right)
  var x=(p.x-span.get_center().x)/(span.size.x*.25)
  _wheel=clampf(x,-1.,1.) if absf(x)>.1 else 0.
 elif owner=="pedal":
  _pedal=over if over in ["go","brake"] else ""
 elif owner!=over:
  _owners.erase(id)
 return ""

func capture(g,f,m,e,areas):
 var op=""
 if e is InputEventScreenTouch:
  op=_pointer(e.index,e.position,"cancel" if e.canceled else ("down" if e.pressed else "up"),areas)
 elif e is InputEventScreenDrag:
  op=_pointer(e.index,e.position,"drag",areas)
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  op=_pointer(-1,e.position,"down" if e.pressed else "up",areas)
 elif e is InputEventMouseMotion and e.device!=-1:
  op=_pointer(-1,e.position,"drag",areas)
 elif e is InputEventKey and not e.echo:
  if MOVE.has(e.keycode):
   if e.pressed:_held[e.keycode]=MOVE[e.keycode]
   else:_held.erase(e.keycode)
  elif e.pressed:op=ACTION.get(e.keycode,"")
 elif e is InputEventJoypadButton:
  var key=Vector2i(e.device,e.button_index)
  if e.button_index in [JOY_BUTTON_A,JOY_BUTTON_X]:
   if e.pressed:_held[key]="go" if e.button_index==JOY_BUTTON_A else "brake"
   else:_held.erase(key)
  elif e.pressed:op=PAD.get(e.button_index,"")
 if op!="":m.command(g,f,"drive:"+op)
 return true

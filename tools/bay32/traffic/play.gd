extends "res://tools/bay32/traffic/street.gd"

# -- --smoke --coast [--tour]. This is a street camera preview, so no new
# gameplay command or permanent controls are added to the main HUD.
var touring=false
var stopping=false
var suspended=false
var frozen=false
var pointer=-1
var last=Vector2.ZERO
var menu_seconds=0.
var lapse=-1.

func run():
 if not boot():return
 touring="--tour" in OS.get_cmdline_user_args()
 print("1 Wheel   2 Quay   3 Port   4 Avenue   5 Deck   6 Beacons   Drag / scroll to look")
 print("T Sunset   N Time   W Weather   B Power   Q Quality   L Language   R Re-enter   Space Pause   Esc Quit")
 root.window_input.connect(_event)
 root.focus_exited.connect(_suspend)
 root.focus_entered.connect(_resume)
 root.close_requested.connect(_stop)
 if touring:
  await _preview()
  _stop()
  return
 while not stopping:
  await process_frame
  if stopping or suspended:continue
  _animate(minf(g.get_process_delta_time(),.067))

func _suspend():
 if touring or stopping:return
 suspended=true
 pointer=-1
 g.clear_inputs()

func _resume():
 suspended=false

func _stop():
 if stopping:return
 stopping=true
 finish("Traffic preview")

func _animate(dt):
 if suspended or stopping:return
 if menu_seconds>0.:
  menu_seconds=maxf(0.,menu_seconds-dt)
  if menu_seconds==0.:f.show(g,"photo")
  return
 if frozen:return
 if lapse>=0.:
  lapse+=dt*10.
  minutes=mini(1200,int(lapse))
  if minutes>=1200:lapse=-1.
 step(dt)

func _key(code):
 if code==KEY_ESCAPE:
  _stop()
  return
 if menu_seconds>0.:
  f.show(g,"photo")
  menu_seconds=0.
 match code:
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:select_view(code-KEY_1)
  KEY_N:
   lapse=-1.
   minutes=TIMES[(TIMES.find(minutes)+1)%TIMES.size()]
  KEY_T:
   frozen=false
   outage=false
   lapse=1020.
   minutes=1020
  KEY_W:sky=(sky+1)%SKIES.size()
  KEY_B:outage=not outage
  KEY_Q:rebuild((f.quality+1)%3)
  KEY_L:
   f.menu(g)
   f.command(g,"language")
   menu_seconds=1.8
   return
  KEY_R:reenter()
  KEY_SPACE:frozen=not frozen
 step(0.)

func _event(e):
 if stopping or touring or suspended:return
 if e is InputEventKey and e.pressed and not e.echo:_key(e.keycode)
 elif e is InputEventMouseButton and e.device!=-1:
  if e.button_index==MOUSE_BUTTON_LEFT:
   pointer=-2 if e.pressed else -1
   last=e.position
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   scale_fov=clampf(scale_fov*(.9 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.111),.28,2.)
   step(0.)
 elif e is InputEventScreenTouch and (pointer==-1 or pointer==e.index):
  pointer=e.index if e.pressed and not e.canceled else -1
  last=e.position
 elif (e is InputEventMouseMotion and pointer==-2) or (e is InputEventScreenDrag and e.index==pointer):
  var delta=e.position-last
  last=e.position
  pan+=Vector2(-delta.x,delta.y)*.002*scale_fov
  pan.y=clampf(pan.y,-.8,.65)
  step(0.)

func _preview():
 for key in [KEY_1,KEY_2,KEY_3,KEY_T,KEY_6,KEY_W,KEY_B,KEY_B,KEY_L,KEY_4,KEY_5,KEY_Q,KEY_Q,KEY_R,KEY_1]:
  if stopping:return
  _key(key)
  for i in (60 if key==KEY_T else 4):
   await process_frame
   if stopping:return
   layer.root.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
   _animate(.33 if key==KEY_T else 1./30.)
  check(f.active and layer.root.get_parent()==f.stage,"mounted after "+OS.get_keycode_string(key))
  if key==KEY_T:check(minutes==1200 and layer.city.visible,"sunset completes at the port")
  if key==KEY_L:check(g.language.chinese,"preview language")
  if key==KEY_1:check(layer.bridge.visible,"bridge from wheel")
 # Feed actual touch and key objects into the same window signals used by
 # the manual preview. No OS-level gestures or keyboard events are injected.
 touring=false
 var down=InputEventScreenTouch.new()
 down.index=5
 down.position=g.view*.5
 down.pressed=true
 root.window_input.emit(down)
 var move=InputEventScreenDrag.new()
 move.index=5
 move.position=down.position+Vector2(54,12)
 root.window_input.emit(move)
 check(pointer==5 and pan.length()>.08,"touch drag pans lens")
 var before=layer.elapsed
 var angle=pan
 root.focus_exited.emit()
 move.position+=Vector2(40,20)
 root.window_input.emit(move)
 _animate(.2)
 check(suspended and pointer==-1 and pan==angle and layer.elapsed==before,"focus loss cancels drag and freezes time")
 root.focus_entered.emit()
 root.window_input.emit(move)
 check(not suspended and pan==angle,"stale drag ignored on return")
 _press(KEY_SPACE)
 _animate(.1)
 check(layer.elapsed==before,"freeze")
 _press(KEY_SPACE)
 _animate(.1)
 check(layer.elapsed>before,"resume")
 _press(KEY_ESCAPE)
 check(stopping and not f.active and not is_instance_valid(layer.root),"exit releases preview")

func _press(code):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 root.window_input.emit(event)

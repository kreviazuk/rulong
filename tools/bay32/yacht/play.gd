extends SceneTree

# Godot -s tools/bay32/yacht/play.gd -- --smoke --coast [--zh] [--voice]
# WASD / arrows, Enter to launch or dock, V camera, P pause, Esc back,
# L language, N daylight, 1/2/3 quality. On the street Enter reopens at #27.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Activity=preload("res://scripts/features/bay32/yacht/main.gd")
const Nav=preload("res://scripts/features/bay32/yacht/navigation.gd")
const Local=preload("res://tools/bay32/yacht/preview.tres")
const COUNTER="screen/coast/quay:27"
const KEYS=[KEY_W,KEY_S,KEY_A,KEY_D,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]
const SIZE=Vector2(1000,500)
const MOUSE=99

var g
var f
var h=Desk.new()
var game
var book
var keys={}
var live=false
var voice=false
var spoken=[]
var choosing=false
var selection=""
var owner=-1
var hot={}

class Surface extends Control:
 func _input(event):
  get_tree().handle(event)
 func _process(dt):
  get_tree().advance(dt)
 func _draw():
  get_tree().paint()
 func _notification(what):
  if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT] and is_inside_tree():
   get_tree().background()

func _init():
 run.call_deferred()

func run():
 if not setup(true):return
 print("Yacht | WASD / arrows | V view | Enter launch / dock | P pause | Esc back | L language | N day/night | 1/2/3 detail")
 print("At Harbor Dash, Enter to sail again or Esc to quit.")

func setup(interactive):
 # Main._ready reads local save files unless --smoke is present. Reject
 # unsafe invocation before instantiating any part of the town.
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  printerr("Use -- --smoke --coast to run the isolated yacht preview")
  quit(2)
  return false
 live=interactive
 voice=live and "--voice" in args and DisplayServer.get_name()!="headless" and AudioServer.get_driver_name()!="Dummy"
 seed(3207)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 if "--zh" in args:g.toggle_language()
 f=g.venues.coast
 f.point=f.guide.goal(f.stage.district,27)
 f.guide.frame_stop(f,27)
 f.stage.update(0.,f.point,f.heading,false,true)
 h.sim=g.sim
 h.s=g.s
 h.key="bay32_yacht"
 h.ui=Surface.new()
 h.ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
 h.ui.set_meta("maple_language",g.language)
 g.ui.get_parent().add_child(h.ui)
 h.ui.set_process(live)
 h.ui.set_process_input(live)
 root.size_changed.connect(layout)
 layout()
 board()
 return true

func layout():
 var area=root.get_visible_rect().size
 h.ui.position=(area-SIZE)*.5
 h.ui.size=SIZE
 h.ui.queue_redraw()

func board():
 if game!=null or g.page!=f.PAGE or f.mode!="walk" or f.primary(g)!="quay:27":return
 g.clear_inputs()
 f.next_point=null
 g.set_process(false)
 g.ui.hide()
 f.stage.set_rendering(false)
 game=Activity.new()
 if book==null:book=game.book
 else:game.book=book
 h.time=0.
 h.game=game
 game.speaker=speak
 if voice:game.stop_speaker=DisplayServer.tts_stop
 game.start(h)
 game.mount(h,g)
 h.ui.show()
 h.ui.queue_redraw()

func ashore():
 if game==null:return
 keys.clear()
 game.release()
 game=null
 h.game=null
 h.ui.hide()
 f.stage.set_rendering(true)
 g.ui.show()
 g.ui.queue_redraw()
 g.set_process(live)
 if voice:DisplayServer.tts_stop()
 if live:print("Harbor Dash | Enter to sail again | Esc to quit")

func speak(line):
 if not live:spoken.append(line)
 if not voice:return
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if not voices.is_empty():DisplayServer.tts_speak(line,voices[0],80,1.,.9,0,true)

func paint():
 if choosing:
  draw_counter()
  return
 if game==null:return
 var corner=h.ui.position
 h.box(-corner.x,-corner.y,SIZE.x+corner.x*2.,SIZE.y+corner.y*2.,"0d2b3b")
 game.draw(h)

func advance(dt):
 if game==null:return
 h.step(dt)
 if game.phase=="closed":ashore()
 else:h.ui.queue_redraw()

func background():
 keys.clear()
 owner=-1
 selection=""
 if game!=null:
  game.suspend()
  h.ui.queue_redraw()
  if voice:DisplayServer.tts_stop()

func handle(event):
 var pressed=event is InputEventKey and event.pressed and not event.echo
 if game==null:
  if choosing:
   choose(event,pressed)
   return
  if g.page==f.PAGE and f.mode=="walk" and pressed:
   if event.keycode==KEY_ESCAPE:
    quit()
    return
   if event.keycode==KEY_ENTER and f.primary(g)=="quay:27":
    board()
    return
  # Use the single existing nearby action, including its press/release
  # validation. All other street events still belong to the original game.
  if event is InputEventScreenTouch or (event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT):
   if event is InputEventScreenTouch and event.canceled and g.pressed_on==COUNTER:
    g.clear_inputs()
    return
   var id=event.index if event is InputEventScreenTouch else MOUSE
   if not event.pressed and id==g.tap_id and not g.dragged and g.pressed_on==COUNTER and g.get_hit(event.position)==COUNTER and f.primary(g)=="quay:27":
    counter(true)
    return
  g._input(event)
  return
 if event is InputEventKey and not event.echo and event.keycode in KEYS:
  if event.pressed and game.phase=="sail":keys[event.keycode]=true
  else:keys.erase(event.keycode)
  game.set_axes(int(keys.has(KEY_W) or keys.has(KEY_UP))-int(keys.has(KEY_S) or keys.has(KEY_DOWN)),
    int(keys.has(KEY_D) or keys.has(KEY_RIGHT))-int(keys.has(KEY_A) or keys.has(KEY_LEFT)))
 elif pressed:
  match event.keycode:
   KEY_ESCAPE:game.back(h)
   KEY_L:g.toggle_language()
   KEY_N:game.night=not game.night
   KEY_1,KEY_2,KEY_3:game.quality=event.keycode-KEY_1
   KEY_P:game.command(h,"resume" if game.phase=="paused" else "pause")
   KEY_V:game.command(h,"view")
   KEY_ENTER:
    var action={"chart":"launch","sail":"dock","moored":"again","paused":"resume"}
    if action.has(game.phase):game.command(h,action[game.phase])
 elif event is InputEventScreenTouch:
  pointer("cancel" if event.canceled else ("down" if event.pressed else "up"),event.index,event.position)
 elif event is InputEventScreenDrag:
  pointer("move",event.index,event.position)
 elif event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT:
  pointer("down" if event.pressed else "up",MOUSE,event.position)
 elif event is InputEventMouseMotion and event.device!=-1 and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
  pointer("move",MOUSE,event.position)
 if game.phase!="sail":keys.clear()
 if game.phase=="closed":ashore()
 else:h.ui.queue_redraw()

func pointer(kind,id,point):
 game.touch(h,kind,point-h.ui.position,id)

# This second-level choice is local to the preview. Its race button dispatches
# the unmodified production action, while sailing mounts a private Desk.
func counter(open):
 choosing=open
 selection=""
 owner=-1
 hot.clear()
 g.clear_inputs()
 g.pressed_on=""
 g.set_process(live and not open)
 h.ui.visible=open
 h.ui.queue_redraw()

func draw_counter():
 var area=root.get_visible_rect().size
 h.box(-h.ui.position.x,-h.ui.position.y,area.x,area.y,"051a2991")
 h.box(243,84,514,332,"0923365f",26)
 h.box(243,78,514,332,Nav.DEEP,26)
 Nav.text(h,Nav.L.line(h,"Lantern Quay")+"    /    27",500,111,18,Nav.MINT)
 Nav.button(h,self,"board",Nav.L.line(h,"Free sailing"),269,139,462,59)
 Nav.text(h,Local.line(h,"Rescue a swimmer or explore the wreck"),500,218,15,Nav.PAPER,445)
 Nav.button(h,self,"race",Local.line(h,"Harbor Dash"),269,248,462,59,Nav.TEAL,Nav.PAPER)
 Nav.text(h,Local.line(h,"Race through the gates"),500,327,15,Nav.PAPER,445)
 Nav.button(h,self,"back",Local.line(h,"Back"),410,349,180,44,"324f63",Nav.PAPER,16)

func choose(event,pressed):
 if pressed and event.keycode in [KEY_ESCAPE,KEY_ENTER]:
  counter(false)
  if event.keycode==KEY_ENTER:board()
  return
 if not (event is InputEventScreenTouch or (event is InputEventMouseButton and event.device!=-1 and event.button_index==MOUSE_BUTTON_LEFT)):return
 var id=event.index if event is InputEventScreenTouch else MOUSE
 var p=event.position-h.ui.position
 if event.pressed and owner<0:
  for key in hot:
   if hot[key].has_point(p):
    owner=id
    selection=key
    return
 elif id==owner and not event.pressed:
  var selected=selection
  owner=-1
  selection=""
  if event is InputEventScreenTouch and event.canceled:return
  if hot.has(selected) and hot[selected].has_point(p):
   counter(false)
   if selected=="board":board()
   elif selected=="race":g.activate(COUNTER)

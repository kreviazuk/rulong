extends RefCounted

const Rules=preload("res://scripts/features/quay/dash_rules.gd")
const Harbor=preload("res://scripts/features/quay/dash_harbor.gd")
const UI=preload("res://scripts/features/quay/dash_ui.gd")
const FIELD=Rect2(0,0,1000,450)

var race=Rules.new()
var scene=Harbor.new()
var score:int:
 get:return race.score
var done:bool:
 get:return race.done

var held=false
var _launch_pressed=false
var _window:Window
var _released=false

func mount(_h,g):
 if is_instance_valid(scene.host):release()
 _released=false
 scene.mount(g)
 if g is Node and g.is_inside_tree():
  _window=g.get_window()
  _window.focus_exited.connect(suspend)

func release():
 if is_instance_valid(_window) and _window.focus_exited.is_connected(suspend):
  _window.focus_exited.disconnect(suspend)
 _window=null
 scene.release()
 restart()
 _released=true

func restart():
 suspend()
 race.restart()

# The desk pauses the clock by withholding tick. A lost pointer must also
# disarm Launch, even if the next event after resume is a release over it.
func suspend():
 held=false
 _launch_pressed=false
 race.steering=0.

func input(_h,kind,p):
 if _released or done:return
 if kind=="cancel" or not FIELD.has_point(p):
  suspend()
  return
 if kind=="up":
  var launch=_launch_pressed and UI.START.has_point(p)
  suspend()
  if launch:race.launch()
  return
 if kind=="down":
  held=race.racing
  _launch_pressed=not held and UI.START.has_point(p)
 elif kind=="move":
  if _launch_pressed and not UI.START.has_point(p):_launch_pressed=false
 else:return
 if held:race.steering=UI.steer(p)

func tick(_h,dt):
 if _released or not race.racing:return
 race.tick(dt)
 if done:suspend()

func draw(h):
 if _released:return
 if is_instance_valid(scene.host):scene.render(h,race)
 else:h.box(0,0,1000,450,"258c9f")
 UI.draw(h,race)

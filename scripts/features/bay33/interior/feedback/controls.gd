extends RefCounted

var pressed=""
var first=Vector2.ZERO
var last=Vector2.ZERO
var tile=-1
var drag=false
var carrying=false
var yard_guard=0.

func cancel():
 pressed=""
 tile=-1
 drag=false
 carrying=false

func _in_use(m):
 return m.mode=="walk" and (m.tour.action_time>0. or m.tour.requested)

func _button_at(m,p):
 for id in m.hot:
  if m.hot[id].has_point(p):return id
 return ""

# Pick a tall piece by its silhouette, except for a deliberate tap on a
# cell centre. Placement always uses the ground plane, never the silhouette.
func _tile(m,p):
 var ground=m.stage.pick(p)
 if m.mode=="edit" and m.item>0 and m.source<0:return ground
 if ground>=0 and m.stage.project(ground).distance_to(p)<10.:return ground
 return m.stage.hit(p)

func _move(h,m,p):
 if not drag and first.distance_to(p)>7.:
  drag=true
  if m.mode=="edit":
   if pressed.begins_with("item:"):carrying=m.command(h,pressed)
   elif pressed=="scene" and tile>=0:carrying=m.choose(tile)
 if carrying:
  var at=m.stage.pick(p)
  if at!=m.hover:m.sample(at)
 elif drag and pressed=="scene":m.stage.turn(p-last)
 last=p

func input(h,m,kind,p):
 if kind=="down":
  cancel()
  first=p
  last=p
  pressed=_button_at(m,p)
  if pressed=="" and not m.prompt and m.field.has_point(p):
   pressed="scene"
   tile=_tile(m,p)
  return
 if pressed=="":return
 if kind=="move":
  _move(h,m,p)
  return
 if kind!="up":return
 # Some touchscreens coalesce moves. A long release must never turn into
 # a tap on Confirm, even if the game did not receive any motion events.
 if first.distance_to(p)>7. or drag:_move(h,m,p)
 var action=pressed
 var slot=tile
 var drop=carrying
 var tap=not drag
 cancel()
 if drop:
  var at=m.stage.pick(p)
  if at<0:m.sample(-1)
  else:m.drop(at)
 elif tap and action=="scene":
  if m.field.has_point(p):
   if slot>=0:m.command(h,"cell:"+str(slot))
   elif m.mode=="edit":m.command(h,"cancel")
 elif tap and action==_button_at(m,p):
  # The courtyard shortcut replaces Confirm. Do not turn a second tap
  # on the old receipt into an immediate exit from the finished room.
  if action=="yard" and m.elapsed<yard_guard:return
  if action=="use" and (not m.item or _in_use(m)):return
  if m.command(h,action) and action=="commit":yard_guard=m.elapsed+.36

func key(h,m,e):
 var op=""
 match e.keycode:
  KEY_R:op="rotate"
  KEY_DELETE,KEY_BACKSPACE:op="remove"
  KEY_Z:op="redo" if e.shift_pressed else "undo"
  KEY_Y:op="redo"
  KEY_1:op="level:0"
  KEY_2:op="level:1"
  KEY_3:op="level:2"
  KEY_V:op="view"
  KEY_SPACE:op="use" if m.mode=="walk" else "walk"
  KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
   if e.pressed and pressed=="" and not m.prompt:
    m.stage.turn(Vector2(int(e.keycode==KEY_RIGHT)-int(e.keycode==KEY_LEFT),
     int(e.keycode==KEY_DOWN)-int(e.keycode==KEY_UP))*23.)
   return true
  _:return false
 if op=="use" and (not m.item or _in_use(m)):return true
 if pressed=="" and not m.prompt and e.pressed and not e.echo:m.command(h,op)
 return true

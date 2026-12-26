extends RefCounted

const Rules=preload("res://scripts/features/quay/glass_rules.gd")
const Art=preload("res://scripts/features/quay/glass_art.gd")
const UI=preload("res://scripts/features/quay/glass_ui.gd")
const FIELD=Rect2(0,0,1000,450)
const ORDER_COUNT=24

var rules=Rules.new()
var art=Art.new()
var ui=UI.new()
var score=0
var done=false
var phase="intro"
var review=false
var retry_left=true
var order_id=-1
var shape_id=0
var want_color=0
var want_base=0
var color_id=-1
var base_id=-1
var angle=0.
var elapsed=0.
var lit_time=0.
var pressed=""
var drag=0.
var held=0.

var _mounted=false
var _origin=Vector2.ZERO
var _start_angle=0.

func mount(h,g):
 if _mounted:release()
 art.mount(g)
 var minutes=h.s.get("time",720) if h.s is Dictionary else 720
 art.set_night(typeof(minutes) in [TYPE_INT,TYPE_FLOAT] and (minutes>=1140 or minutes<360))
 _mounted=true
 restart()

func release():
 if not _mounted:return
 _mounted=false
 art.release()
 _clear_round()
 order_id=-1
 shape_id=0
 want_color=0
 want_base=0
 rules.reset(shape_id)

func _clear_round():
 pressed=""
 _origin=Vector2.ZERO
 _start_angle=0.
 drag=0.
 held=0.
 phase="intro"
 elapsed=0.
 lit_time=0.
 score=0
 done=false
 review=false
 retry_left=true
 color_id=-1
 base_id=-1
 angle=0.

func restart():
 _clear_round()
 # A private random start and a step coprime to 24 visit every order once
 # per cycle. Consecutive orders always change both silhouette and colour.
 if order_id<0:
  var rng=RandomNumberGenerator.new()
  rng.randomize()
  set_order(rng.randi_range(0,ORDER_COUNT-1))
 else:
  set_order((order_id+17)%ORDER_COUNT)

func set_order(id):
 if phase!="intro" or not id is int or id<0 or id>=ORDER_COUNT:return
 order_id=id
 shape_id=id%3
 want_color=int(id/3)%4
 want_base=int(id/12)
 rules.reset(shape_id)
 if _mounted:art.sync(self)

func draw(h):
 if not _mounted:return
 art.draw(h)
 ui.draw(h,self)

func tick(_h,dt):
 if not _mounted or done or phase=="intro":return
 if typeof(dt) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(dt) or dt<=0.:return
 dt=minf(60.,dt)
 elapsed+=dt
 if phase=="preview":lit_time+=dt
 if pressed=="hold" or pressed=="slide":
  held=minf(60.,held+dt)
  rules.update(held,drag)
 if phase!="finish":art.sync(self)

func can_deliver():
 # A quick second tap on the light switch must not hand the lamp over.
 return phase=="preview" and lit_time>=Rules.LIGHT_TIME

# Capture one gesture. A second press invalidates the first rather than
# letting the next release spend the retry or hand over a lamp.
func input(_h,kind,p):
 if not _mounted or done:return
 if kind=="cancel" or not p is Vector2 or not p.is_finite() or not FIELD.has_point(p):
  _cancel()
 elif kind=="down":
  if pressed!="":
   _cancel()
  else:
   pressed=ui.hit(self,p)
   _origin=p
   _start_angle=angle
 elif pressed!="" and (kind=="move" or kind=="up"):
  _move(p)
  if kind=="up":_accept()
 else:return
 art.sync(self)

func _move(p):
 match pressed:
  "turn":
   angle=wrapf(_start_angle+(p.x-_origin.x)*.013,-PI,PI)
  "slide":
   drag=clampf((p.x-_origin.x)/180.,0.,1.)
   rules.update(held,drag)
  _:
   if ui.hit(self,p)!=pressed:_cancel()

func _cancel():
 if pressed=="turn":
  angle=_start_angle
 elif pressed=="hold" or pressed=="slide":
  rules.cancel()
  held=0.
  drag=0.
 pressed=""

func _step(next_phase):
 phase=next_phase
 review=false
 held=0.
 drag=0.
 if phase!="finish":rules.begin(phase)

func _accept():
 if (pressed=="hold" and held<.06) or (pressed=="slide" and drag<.03):
  _cancel()
  return
 var action=pressed
 pressed=""
 match action:
  "start":_step("heat")
  "hold","slide":
   rules.update(held,drag)
   rules.commit()
   review=true
  "retry":
   if review and retry_left:
    retry_left=false
    _step(phase)
  "next":
   if not review:return
   match phase:
    "heat":_step("blow")
    "blow":_step("shape")
    "shape":_step("finish")
  "color0","color1","color2","color3":
   color_id=int(action.right(1))
  "base0","base1":
   base_id=int(action.right(1))
  "light":
   if phase=="finish" and color_id>=0 and base_id>=0:
    lit_time=0.
    phase="preview"
  "edit":
   phase="finish"
   lit_time=0.
  "deliver":
   if not can_deliver():return
   score=rules.points(color_id==want_color,base_id==want_base)
   done=true
   phase="done"

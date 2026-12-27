extends RefCounted

# This translation belongs only to the street. Don't add it to the global
# TranslationServer or change the language of a saved English exercise.
const ZH = preload("res://assets/coast/bay32/street/feedback/replies.tres")
const LINES = {
 "chat":["Ask about coffee","Try the latte. Mine has a tiny leaf!","Next time I'm getting an iced one."],
 "walk":["Where to?","One more lap, then we eat!","We took the long way for the view."],
 "chess":["Ask who's ahead","One win each. Watch that rook!","I won the last game. This one? Hmm."],
 "sketch":["Ask about the sketch","See that sail? It won't stay still!","Just one last stripe on the lighthouse."],
 "rain":["Wait out the rain?","Just until the rain lets up a bit.","My shoes are wet enough already!"]
}

var _noticed = false
var _who = -1
var _remaining = 0.

func reset():
 _noticed = false
 _who = -1
 _remaining = 0.

func _text(g,event,index):
 var source = LINES[event.kind][index]
 return str(ZH.get_message(source)) if g.language.chinese else source

func label(g,event):
 return _text(g,event,0)

func reply(g,_f,event,index):
 _noticed = true
 _who = index
 _remaining = 1.25
 # At the café only the first walker is holding the latte.
 var choice = index if event.kind == "chat" else posmod(int(g.s.day)+index-1,2)
 g.notice(_text(g,event,1+choice))

func _approach(f,event):
 if f.mode != "walk" or f.stage.travel != "walk" or f.guide.destination >= 0:return
 var best = 2.65
 for i in event.actors.size():
  var p = event.actors[i].pos
  var distance = f.point.distance_to(p)
  if distance >= best or not f.stage.cam.is_position_in_frustum(Vector3(p.x,1.,p.y)):continue
  _who = i
  best = distance
 if _who >= 0:
  _noticed = true
  _remaining = .9

func update(_g,f,event,dt):
 if dt <= 0.:return
 var active = event.phase == "live"
 if active and not _noticed and event.blend > .5:_approach(f,event)
 # Only one person acknowledges an arrival. Fade into the normal pose during
 # pack-up or a change of speaker, letting the rig keep its hands on the props.
 for i in event.actors.size():
  var actor = event.actors[i]
  var wave = active and i == _who and _remaining > .32
  actor.wave = move_toward(actor.get("wave",0.),1. if wave else 0.,dt*(4. if wave else 3.3))
 _remaining = maxf(0.,_remaining-dt)

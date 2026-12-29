extends RefCounted

# Keep the room, tour stop or OPD deck in place until the activity returns.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Pitstop=preload("pitstop/main.gd")
const Patisserie=preload("patisserie/main.gd")
const Library=preload("library/main.gd")
const Dubbing=preload("dubbing/main.gd")
const Sentences=preload("sentences/main.gd")

var enabled=false
var ui
var game
var kind=""
var desk
var _root
var _saved={}
var _pauses={}
var _speaking=false
var _completed=false

func attach(g):
 if g.testing and g.has_meta("bay35_indoor_trial"):return
 enabled=true
 g.venues.add_action("bakery","patisserie",Patisserie.entry_label(g),_cake,_cake_available)

func busy()->bool:
 return game!=null

func _cake_available(g):
 g.venues.actions.bakery.patisserie.label=Patisserie.entry_label(g)
 return g.sim.is_solo() and g.StoreHours.closed(g,4)==""

func _cake(g):
 open(g,"patisserie")

func available(g,code)->bool:
 if not enabled or not g.sim.is_solo() or not _pauses.is_empty():return false
 if g.experiences.busy() or g.workshop.busy() or g.quest.hunt:return false
 if code=="patisserie":
  return g.page=="site" and g.site_expanded and g.room==4 and g.site==4 and _cake_available(g)
 if code=="sentences":
  var park=g.venues.word_park
  return g.page==park.PAGE and park.mode=="preview" and park.book.course=="" \
   and not park.cards.is_empty() and g.quest.pauses.is_empty()
 var visit=g.venues.visit
 if g.page!=visit.PAGE or not visit.active() or g.room!=visit.selected_room:return false
 match code:
  "pitstop":return g.room==7 and g.site==7 and visit.focus<0 and visit.floor_plan.stops.size()==5
  "dubbing":return g.room==13 and visit.focus<0
  "library":return g.room==9 and visit.focus==0 and visit.floor_plan.nearest(g.pos)==0 \
   and visit.floor_plan.stops[0].en=="Loan desk"
 return false

func open(g,code):
 if not available(g,code):return
 if code=="pitstop" and g.venues.passport!=null and not g.venues.passport.require_gate(g,code,open.bind(g,code)):return
 _completed=false
 _root=g
 ui=g.ui
 kind=code
 _saved={"page":g.page,"room":g.room,"life":g.sim,"visible":ui.visible,
  "disabled":g.get_viewport().disable_3d,"focus":g.focus}
 g.clear_inputs()
 g.pressed_on=""
 g.hitboxes.clear()
 g.focus=-1
 if kind!="sentences":g.get_viewport().disable_3d=true
 if kind in ["library","dubbing"]:ui.hide()
 match code:
  "patisserie":
   desk=Desk.new()
   desk.sim=g.sim
   desk.s=g.s
   desk.ui=ui
   desk.begin(Patisserie,{"patisserie_exit":close,"patisserie_speak":speak})
   game=desk.game
   game.mount(desk,g)
  "sentences":
   game=Sentences.new()
   game.start(g)
   if not game.mount(g,g):
    release(g)
    return
  _:
   game={"library":Library,"dubbing":Dubbing,"pitstop":Pitstop}[code].new()
   game.start(self)
   game.mount(self,g)
 ui.queue_redraw()

func speak(line:String)->bool:
 if not game or game.muted or game.paused or _root.testing or DisplayServer.get_name()=="headless":return false
 var learning=_root.venues.learning
 if learning and (learning.cafe_voice.active or learning.voice.pending!=""):return false
 if not _speaking and DisplayServer.tts_is_speaking():return false
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty():return false
 DisplayServer.tts_speak(line,voices[0],80,1.,.9,0,true)
 _speaking=true
 return true

func silence():
 if _speaking:DisplayServer.tts_stop()
 _speaking=false

func pitstop_voice(line:String):
 if line.is_empty():silence()
 else:speak(line)

func close_dubbing():
 close()

func close():
 if game:release(_root)

# Results belong to this mount only. Keep an accepted job even if the player
# browses another order before leaving. A preview or a free cake is not a sale.
func _record_result():
 if _completed or not game:return
 match kind:
  "patisserie":
   if game.phase!="result" or not game.result.get("ok",false):return
   if game.mode=="order":_completed=true
   elif game.mode=="challenge":_completed=game.scores.count(100)==Patisserie.ROUND_SIZE
  "pitstop":_completed=game.view.get("phase")=="result" and game.view.passed
  "library":_completed=game.phase=="end" and game.shift.done()
  "dubbing":_completed=game.qualified

func _finish(g):
 _record_result()
 if game and (game.closed if kind=="pitstop" else game.leaving):release(g)

func back(g)->bool:
 if not game:return false
 if not _pauses.is_empty():return true
 if kind in ["library","dubbing"]:
  if not game.back():release(g)
 else:game.back()
 _finish(g)
 return true

func capture_input(g,e)->bool:
 if not game:return false
 if not _pauses.is_empty():
  g.get_viewport().set_input_as_handled()
  return true
 # The dubbing editor and buttons need native GUI events after _input.
 if kind=="library":g.get_viewport().set_input_as_handled()
 game.capture_input(g,g.venues.coast,e)
 _finish(g)
 return true

func tick(g,dt)->bool:
 if not game:return false
 if g.page!=_saved.page or g.room!=_saved.room or g.sim!=_saved.life:
  release(g)
  return true
 if not _pauses.is_empty():return true
 if _speaking and (game.muted or not DisplayServer.tts_is_speaking()):silence()
 if desk:desk.step(dt)
 else:game.tick(g if kind=="sentences" else self,dt)
 _finish(g)
 if game and kind=="library":game.draw(self)
 if game and ui.visible:ui.queue_redraw()
 return true

func draw(g)->bool:
 if not game:return false
 if not ui.visible:return true
 ui.draw_set_transform(Vector2.ZERO)
 match kind:
  "patisserie":game.draw(desk)
  "pitstop":game.draw(self)
  "sentences":game.draw(g)
 return true

func suspend(what):
 var first=_pauses.is_empty()
 _pauses[what]=true
 if first and game:
  silence()
  game.suspend()

func resume(what):
 if _pauses.is_empty():return
 if what==0:_pauses.clear()
 elif what==Node.NOTIFICATION_APPLICATION_RESUMED:_pauses.erase(Node.NOTIFICATION_APPLICATION_PAUSED)
 elif what==Node.NOTIFICATION_WM_WINDOW_FOCUS_IN:_pauses.erase(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 if _pauses.is_empty() and game:game.resume()

func release(g):
 if not game:return
 var retiring=game
 var finished_kind=kind
 _record_result()
 var earned=_completed and g.sim==_saved.life
 _completed=false
 game=null
 silence()
 retiring.release()
 desk=null
 g.get_viewport().disable_3d=_saved.disabled
 ui.visible=_saved.visible
 g.focus=_saved.focus
 g.clear_inputs()
 g.pressed_on=""
 g.hitboxes.clear()
 ui.queue_redraw()
 _root=null
 ui=null
 kind=""
 _saved.clear()
 if earned and g.venues!=null and g.venues.passport!=null:
  g.venues.passport.settle(g,finished_kind)

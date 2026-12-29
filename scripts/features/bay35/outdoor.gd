extends RefCounted

const Bus=preload("res://scripts/features/bay35/bus/main.gd")
const Baggage=preload("res://scripts/features/bay35/baggage/main.gd")
const Climb=preload("res://scripts/features/bay35/climb/main.gd")
const ROV=preload("res://scripts/features/bay35/rov/main.gd")
const Beacon=preload("res://scripts/features/bay35/beacon/main.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const MENUS=["station35","summit35","island35"]
var game
var key=""
var ui
var _desk
var _views=[]
var _focus=-1
var _session
var _beacon_street
var _root
var _speaking=false
var _background=false
var _unfocused=false
var _completed=false
var _radio=false

func busy()->bool:
 return game!=null

func enabled(g):
 return not (g.testing and g.has_meta("bay35_outdoor_trial"))

func _eligible(g,f):
 return enabled(g) and f.integrated and f.active and is_instance_valid(f.stage) and g.room<0 \
  and g.sim.is_solo() and not g.sim.choosing and g.sim.source!="blocked" \
  and f.guide.destination<0 and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened

func on_island(g,f):
 return g.page==f.PAGE and f.mode=="walk" and _eligible(g,f) and f.point.distance_to(f.guide.goal(f.stage.district,18))<=2.25

func _beach(g):
 var f=g.venues.coast
 return g.page==f.PAGE and f.mode=="walk" and _eligible(g,f) and f.patrol.location(g,f) and not f.patrol.aboard and f.patrol.near_console(f)

func launch_beach(g):
 if _beach(g):_start(g,"rov",ROV)

func can_dive(g):
 if _beach(g):return true
 var p=g.venues.pastimes
 return g.page==p.PAGE and p.outside and p.mode=="fish" and not p.fishing and _eligible(g,g.venues.coast) and p.location(g,"fish")

func fishing(g,op):
 if op!="rov:station":return false
 if can_dive(g):_start(g,"rov",ROV)
 return true

func menu(g,f):
 var id=14 if f.mode=="station35" else (20 if f.mode=="summit35" else 18)
 g.panel(428,160 if id==18 else 228,g.Life.ZH[14] if id==14 else f.guide.NAMES[id],"compass",f.CMD+"back")
 if id==14:
  g.button(31,78,366,56,Bus.station_label(g),f.CMD+"bus:hall",g.MINT,"",19,true)
  g.button(31,145,366,56,Bus.entry_label(g),f.CMD+"bus:board",g.GOLD,"",19,true)
 elif id==20:
  g.button(31,78,366,56,g.venues.sun.label(g,f),f.CMD+"climb:postcard",g.MINT)
  g.button(31,145,366,56,Climb.entry_label(g),f.CMD+"climb:enter",g.GOLD,"",19,true)
 else:
  g.button(31,78,366,56,Beacon.entry_label(g),f.CMD+"beacon:enter",g.GOLD,"",19,true)

func command(g,f,op):
 if g.page!=f.PAGE:return false
 if f.mode=="airport" and op=="baggage:open":
  if _eligible(g,f) and f.transport.near(g,f):_start(g,"baggage",Baggage)
  return true
 # Recheck the original street action after closing the choice panel.
 # A story, destination or visitor still has priority over the activity.
 if f.mode in MENUS:
  var previous=f.mode
  if op not in ["bus:hall","bus:board","climb:postcard","climb:enter","beacon:enter"]:return true
  f.show(g,"walk")
  if not _eligible(g,f):return true
  var action=f.action(g)
  if previous=="station35" and action=="door:14" and g.nearest()==14:
   if op=="bus:hall":f._enter(g,14)
   elif op=="bus:board":_start(g,"bus",Bus)
  elif previous=="summit35" and action=="sun" and Climb.can_enter(g):
   if op=="climb:postcard":g.venues.sun.enter(g,f)
   elif op=="climb:enter":_start(g,"climb",Climb)
  elif previous=="island35" and op=="beacon:enter" and action=="beacon:island":
   _start(g,"beacon",Beacon)
  return true
 if f.mode!="walk" or op not in ["door:14","sun","beacon:island"] or not _eligible(g,f) or f.action(g)!=op:return false
 if op=="door:14" and g.nearest()==14:f.show(g,"station35")
 elif op=="sun" and Climb.can_enter(g):f.show(g,"summit35")
 elif op=="beacon:island":f.show(g,"island35")
 else:return false
 return true

func _reset(g):
 g.clear_inputs()
 g.hitboxes.clear()
 g.pressed_on=""
 g.dragged=false
 g.ui.queue_redraw()

func _start(g,name_,script):
 if g.experiences.busy() or g.workshop.busy() or g.quest.hunt or _background or _unfocused:return
 # Revalidate the physical launch point after a lesson or a license exam.
 var f=g.venues.coast
 if not _eligible(g,f):return
 match name_:
  "bus":
   if g.page!=f.PAGE or f.mode!="walk" or f.action(g)!="door:14" or g.nearest()!=14:return
  "beacon":
   if not on_island(g,f) or f.action(g)!="beacon:island":return
  "rov":
   if not can_dive(g):return
 if g.venues.passport!=null and not g.venues.passport.require_gate(g,name_,_start.bind(g,name_,script)):return
 _completed=false
 _radio=false
 key=name_
 ui=g.ui
 _session=g.sim
 _root=g
 _focus=g.focus
 g.focus=-1
 _reset(g)
 # Retain the real scene, including the fishing view, while the activity
 # owns drawing, input and simulation. Restore the exact previous modes.
 for v in g.find_children("*","SubViewport",true,false):
  if not v.is_queued_for_deletion():
   _views.append([v,v.render_target_update_mode])
   v.render_target_update_mode=SubViewport.UPDATE_DISABLED
 if key=="beacon":
  # The lighthouse uses a lights desk. It has no street host of its own.
  if not f.outdoors._paused:
   _beacon_street=f.outdoors
   _beacon_street.suspend()
  _desk=Desk.new()
  _desk.sim=g.sim
  _desk.s=g.s
  _desk.ui=ui
  _desk.begin(script,{})
  game=_desk.game
  game.speaker=speak
  game.stop_speaker=stop_speech
  game.mount(_desk,g)
 else:
  game=script.new()
  game.start(self)
  if key=="rov" and _beach(g) and f.patrol.RADIO not in g.s.today:game.choose_radio()
  if key!="rov":game.speaker=speak
  if key in ["bus","baggage"]:game.stop_speaker=stop_speech
  game.mount(self,g)
 _check_exit(g)

func speak(line):
 if line.is_empty() or not is_instance_valid(_root) or _root.testing or DisplayServer.get_name()=="headless":return
 var learning=_root.venues.learning
 if learning and (learning.cafe_voice.active or learning.voice.pending!=""):return
 if not _speaking and DisplayServer.tts_is_speaking():return
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty():return
 DisplayServer.tts_speak(line,voices[0],80,1.,.9,0,true)
 _speaking=true

func stop_speech():
 if _speaking:DisplayServer.tts_stop()
 _speaking=false

# Only a full run in the current visit counts. Practice climbs, abandoned
# shifts and an ROV that resurfaced without its target do not qualify.
func _record_result():
 if not game:return
 if key=="rov" and game.s.get("phase")=="report" and game.s.mission in game.s.cargo and "radio" in game.s.cargo:_radio=true
 if _completed:return
 match key:
  "bus":_completed=game.shift.phase=="done" and game.shift.onboard==0 and game.shift.delivered==game.shift.GROUPS.size()
  "baggage":_completed=not game._completed.is_empty()
  "climb":_completed=not game.m.get("best",{}).is_empty()
  "rov":_completed=game.s.get("phase")=="report" and game.s.mission in game.s.cargo
  "beacon":_completed=game.completed.max()>0

func _check_exit(g):
 _record_result()
 if game.leaving:release(g)
 else:g.ui.queue_redraw()

func draw(g)->bool:
 if not busy():return false
 g.origin=Vector2.ZERO
 if _desk:
  ui.draw_set_transform(((g.view-Vector2(1000,500))*.5).round())
  game.draw(_desk)
  ui.draw_set_transform(Vector2.ZERO)
 else:game.draw(self)
 return true

func tick(g,dt)->bool:
 if not busy():return false
 var f=g.venues.coast
 if g.sim!=_session or not g.sim.is_solo() or not f.active or not is_instance_valid(f.stage) \
  or (not can_dive(g) if key=="rov" else g.page!=f.PAGE or f.mode!=("airport" if key=="baggage" else "walk")):
  release(g)
  return true
 if _background or _unfocused:return true
 if _speaking and not DisplayServer.tts_is_speaking():_speaking=false
 if _desk:_desk.step(dt)
 else:game.tick(self,dt)
 _check_exit(g)
 return true

func back(g)->bool:
 if not busy():return false
 if not _background and not _unfocused:
  game.back()
  _check_exit(g)
 return true

func capture_input(g,e)->bool:
 if not busy():
  # A cancelled touch must not confirm a boarding or launch request.
  if e is InputEventScreenTouch and e.canceled and e.index==g.tap_id and g.pressed_on.get_file() in ["bus:board","climb:enter","beacon:enter","baggage:open","rov:station"]:
   g.clear_inputs()
   g.pressed_on=""
   return true
  return false
 g.get_viewport().set_input_as_handled()
 if _background or _unfocused:return true
 if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_B:return back(g)
 game.capture_input(g,g.venues.coast,e)
 _check_exit(g)
 return true

func suspend(what):
 if what==Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=true
 else:_background=true
 if busy():
  stop_speech()
  game.suspend()

func resume(what):
 if what in [0,Node.NOTIFICATION_WM_WINDOW_FOCUS_IN]:_unfocused=false
 if what in [0,Node.NOTIFICATION_APPLICATION_RESUMED]:_background=false
 if _beacon_street and not _beacon_street._paused:_beacon_street.suspend()
 if busy() and not _unfocused and not _background:game.resume()

func release(g):
 if not busy():return
 var finished_key=key
 _record_result()
 var earned=_completed and g.sim==_session
 _completed=false
 game.release()
 game=null
 if _beacon_street:
  _beacon_street.resume()
  _beacon_street=null
 _desk=null
 _session=null
 stop_speech()
 _root=null
 key=""
 ui=null
 for pair in _views:
  if is_instance_valid(pair[0]) and not pair[0].is_queued_for_deletion():pair[0].render_target_update_mode=pair[1]
 _views.clear()
 g.focus=_focus
 _reset(g)
 if earned and g.venues!=null and g.venues.passport!=null:
  var radio=finished_key=="rov" and _radio
  g.venues.passport.settle(g,finished_key,g.venues.coast.patrol.RADIO if radio else "")
  if radio and g.venues.coast.patrol.tracking(g):
   g.notice("电台已找回，救援艇能追踪红船了。" if g.language.chinese else "Radio recovered. The rescue boat can track the red skiff.")

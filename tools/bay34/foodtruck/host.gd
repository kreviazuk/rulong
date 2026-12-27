extends Node

# Temporary wiring on the one main.tscn instance. The other three games and
# the festival's command, pause, record and prize paths still run unchanged.
const Truck=preload("res://scripts/features/bay34/foodtruck/main.gd")
const ACTION="foodtruck:open"
var g
var f
var ui
var sim
var s
var market
var active
var manual=false
var last_line=""
var receipt={}
var deposits={}
var calls=0
var writes=0
var scratch
var slot=""

func install(game,interactive,temp):
 g=game
 f=g.venues.coast
 ui=g.ui
 sim=g.sim
 s=g.s
 market=g.venues.festival
 scratch=temp
 slot=sim.path
 manual=interactive
 g.add_child(self)
 g.venues.screens.festival.run=_paint
 g.venues.screens.festival.close=_back
 g.venues.screens.festival.command=_command
 g.venues.inputs.push_front(self)
 set_process(manual)

func speak_foodtruck(text:String)->String:
 last_line=text
 # Automated checks never even enumerate the device's voices.
 if not manual or "--voice" not in OS.get_cmdline_user_args():return "silent"
 if not active or active.paused or not active.overlay.begins_with("read:"):return "silent"
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty():return "unavailable"
 DisplayServer.tts_speak(text,voices[0],80,1.,.9,0,true)
 return "requested"

func eligible():
 return g.page==market.PAGE and market.id=="night" and not market.paused and not market.stage.done and market.stage.game.mode=="street"

func _paint(game):
 if active:
  active.draw(self)
  return
 market.draw(game)
 if eligible():
  # Replace just the header hint, above the original 1000x450 playing field.
  g.card(g.rect(232,0,371,50),Color("12313e"),0,0)
  g.button(286,3,258,43,Truck.title(game),market.C+ACTION,g.GOLD,"",19,true)

func _command(game,op):
 if active:return
 if op!=ACTION:
  market.command(game,op)
  return
 if not eligible():return
 market.suspend()
 game.clear_inputs()
 game.hitboxes.clear()
 game.set_process(false)
 active=Truck.new()
 active.start(self)
 active.mount(self,g)
 ui.queue_redraw()

func _back(game):
 if active:active.command(self,"back")
 else:market.back(game)

func close_foodtruck():
 if not active:return
 active.release()
 active=null
 g.clear_inputs()
 market.cancel()
 market.paused=false
 g.hitboxes.clear()
 g.set_process(manual)
 ui.queue_redraw()

func capture_input(game,e):
 if not active:return false
 active.capture_input(game,f,e)
 return true

func _process(delta):
 if active:
  g.view=g.get_viewport().get_visible_rect().size
  active.tick(self,minf(.067,delta))
  ui.queue_redraw()

func focus_changed(what):
 if not active:return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  active.suspend()
 elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
  active.resume()
 ui.queue_redraw()

func _notification(what):
 if manual:focus_changed(what)

# Until a common economy broker exists, the isolated life receives only the
# confirmed net change. Never create an unregistered extension in Life.
func settle_foodtruck(request:Dictionary)->bool:
 calls+=1
 if not active or active.phase!="review" or request.get("id","") in deposits:return false
 if not str(request.get("id","")).begins_with("foodtruck:"):return false
 var shop=active.shop
 if not shop.done() or not shop.audit() or request.get("ledger")!=shop.ledger:return false
 if request.get("income")!=shop.income or request.get("cost")!=shop.cost or request.get("net")!=shop.income-shop.cost:return false
 if request.get("served")!=shop.served or request.get("refunded")!=shop.refunded or request.get("rush")!=active.rush:return false
 if not sim.local or sim.path!=slot or sim.source!="primary" or sim.fallback or not sim.valid(s):return false
 if not FileAccess.file_exists(slot) or FileAccess.file_exists(slot+".writing"):return false
 var file=JSON.new()
 if file.parse(FileAccess.get_file_as_string(slot))!=OK or not file.data is Dictionary:return false
 if file.data.get("version")!=1 or not file.data.get("state") is Dictionary or not sim.valid(file.data.state):return false
 if file.data.state!=JSON.parse_string(JSON.stringify(s)):return false
 var old=s.cash
 if old+request.net<0:return false
 var dirty=sim.dirty
 var saved=sim.saved
 s.cash+=request.net
 sim.dirty=true
 writes+=1
 sim.save()
 if not sim.saved:
  s.cash=old
  sim.dirty=dirty
  sim.saved=saved
  return false
 receipt=request.duplicate(true)
 deposits[request.id]=request.net
 return true

func _exit_tree():
 if active:active.release()
 active=null
 if sim!=null:sim.local=false
 if scratch and slot==scratch.get_path_absolute()+".json":
  for suffix in ["",".bak",".writing"]:
   if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
 scratch=null

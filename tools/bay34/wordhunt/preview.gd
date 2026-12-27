extends Node

# Preview-only connection on the existing Word Park page. The game still owns
# the coast gate, card list, quiz, picture viewer and command dispatch.
const Hunt=preload("res://scripts/features/bay34/wordhunt/main.gd")
const OPEN="screen/word_park/wordhunt:open"
var g
var sim
var park
var hunt
var automated=false
var voice=false
var was_testing=true
var previous_ui
var handlers

class Preview extends "res://scripts/features/word_park_ui.gd":
 func heading(game,f,title_text,icon):
  if f.mode!="preview":
   super.heading(game,f,title_text,icon)
   return
  # Reserve a column in the header, even with a long localized level title.
  super.heading(game,f,"",icon)
  game.txt(title_text,69,34,24,game.INK,0,345)
  game.button(423,12,160,46,Hunt.entry_label(game),OPEN,game.GOLD,"",17,true)

func attach(game,auto):
 g=game
 sim=g.sim
 park=g.venues.word_park
 automated=auto
 voice=not auto and "--voice" in OS.get_cmdline_user_args() and not sim.local
 previous_ui=park.ui
 park.ui=Preview.new()
 handlers=g.venues.screens.word_park
 g.venues.screens.word_park={"run":_draw_page,"command":_command,"close":_back}
 g.add_child(self)

func _command(game,op):
 if hunt:return
 if op!="wordhunt:open":
  handlers.command.call(game,op)
 elif park.mode=="preview":
  g.clear_inputs()
  g.hitboxes.clear()
  g.focus=-1
  g.set_process(false)
  g.set_process_input(false)
  # Manual opt-in only, after disabling world input and ticking. Keep the
  # smoke session, RAM-only life and blank language path throughout.
  was_testing=g.testing
  if voice:g.testing=false
  hunt=Hunt.new()
  hunt.start(self)
  hunt.mount(self,g)
  g.ui.queue_redraw()

func _back(game):
 if hunt:hunt.back()
 else:handlers.close.call(game)

func _draw_page(game):
 if hunt:hunt.draw(self)
 else:handlers.run.call(game)

func _input(event):
 if not hunt:return
 hunt.capture_input(g,g.venues.coast,event)
 get_viewport().set_input_as_handled()

func _process(dt):
 if not hunt:return
 g.view=get_viewport().get_visible_rect().size
 hunt.tick(self,minf(.067,dt))
 if hunt.leaving:leave()
 g.ui.queue_redraw()

func leave():
 if not hunt:return
 hunt.release()
 g.testing=was_testing
 hunt=null
 g.clear_inputs()
 g.set_process_input(true)
 g.set_process(true)

func _notification(what):
 if not hunt:return
 # Other development windows can take desktop focus during automated shots.
 # Both application lifecycle notifications stay live in all modes.
 if what==NOTIFICATION_APPLICATION_PAUSED or (not automated and what==NOTIFICATION_WM_WINDOW_FOCUS_OUT):
  hunt.suspend()
 elif what==NOTIFICATION_APPLICATION_RESUMED or (not automated and what==NOTIFICATION_WM_WINDOW_FOCUS_IN):
  hunt.resume()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:leave()

func detach():
 leave()
 park.ui=previous_ui
 g.venues.screens.word_park=handlers

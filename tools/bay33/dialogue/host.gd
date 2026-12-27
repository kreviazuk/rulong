extends Node
# Wiring for the isolated test instance only. Other learning commands, including
# every counter, continue through the original screen and checkout callbacks.
const Bridge=preload("res://tools/bay33/dialogue/voice.gd")
const LEARN="screen/learning/"
const PLACES=["Cafe","Harbor"]
var main
var voice=Bridge.new()
var place=PLACES[0]
var manual=false
var paused=false
var from_hub=false
var reject_save=false
var saved_data={}
var writes=0

func install(g,interactive):
 manual=interactive
 g.add_child(self)
 var v=g.venues
 main=load("res://scripts/features/bay33/dialogue/main.gd").new()
 voice.plugin.missing="--missing" in OS.get_cmdline_user_args()
 v.learning.voice=voice
 v.add_screen("dialogue",_draw,_back,_dispatch)
 v.screens.learning.run=_learn_draw
 v.screens.learning.command=_learn_command
 v.screens.learning.close=_learn_back
 v.inputs.push_front(self)
 v.tickers.append(self)
 main.voice=voice
 main.simulated=true
 main.persist=_persist
 main.attach(g,v.coast)

func _persist(data):
 writes+=1
 if reject_save:return false
 # Stand in for the future extension write, never edit g.s or a user slot.
 saved_data=JSON.parse_string(JSON.stringify(data))
 return true

func _learn_draw(g):
 var learn=g.venues.learning
 learn.paint(g)
 if learn.mode!="contacts":return
 # Use the header's subtitle space; leave every original resident card live.
 g.card(g.rect(256,10,400,49),Color("fffcf4"),10,0)
 for i in PLACES.size():
  var selected=place==PLACES[i]
  g.button(261+i*126,12,119,46,["Café","South Harbor St"][i],LEARN+"dialogue:"+PLACES[i],
   g.TEAL if selected else g.PALE,"",16)
 g.button(518,12,132,46,g.language.next_label(),LEARN+"dialogue:language",g.MINT,"",17,true)

func _learn_back(g):
 var learn=g.venues.learning
 if learn.mode=="contacts" and from_hub:
  from_hub=false
  learn.hub(g)
 else:learn.back(g)

func _learn_command(g,op):
 var learn=g.venues.learning
 if learn.mode=="hub" and op=="chat":
  from_hub=true
  learn.from_contacts=true
  learn.show(g,"contacts")
  return
 if learn.mode=="contacts":
  if op=="dialogue:language":
   g.toggle_language()
   return
  if op.begins_with("dialogue:") and op.get_slice(":",1) in PLACES:
   place=op.get_slice(":",1)
   g.ui.queue_redraw()
   return
  if op.begins_with("npc:"):
   var id=op.trim_prefix("npc:")
   if id.is_valid_int() and int(id) in range(16 if g.sim.has_child() else 15):
    main.open(g,g.venues.coast,{"npc":int(id),"place":place})
   return
 learn.command(g,op)

func _draw(g):main.draw(g,g.venues.coast)
func _back(g):main.back(g,g.venues.coast)
func _dispatch(g,op):main.command(g,g.venues.coast,op)
func tick(g,dt):
 if not paused:main.tick(g,g.venues.coast,dt)

func capture_input(g,e):
 if paused:return true
 if main.capture_input(g,g.venues.coast,e):return true
 if manual and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
  if g.page==g.venues.coast.PAGE and g.venues.coast.mode=="walk":
   get_tree().quit()
   return true
 return false

func suspend():
 paused=true
 get_parent().clear_inputs()
 main.suspend()

func resume():
 paused=false
 main.resume()

func _notification(what):
 if main==null or not manual:return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:suspend()
 if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:resume()

func _exit_tree():
 if main!=null:main.release()

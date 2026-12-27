extends Node

# Trial adapter only. The 0.33 registry rejects ':' in identifiers, so its
# existing restaurant/shop handler invokes the scoped florist:open command.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Studio=preload("res://scripts/features/bay34/florist/main.gd")
const DeskPanel=preload("res://scripts/features/bay34/florist/feedback/panel.gd")
const Book=preload("res://scripts/features/bay34/florist/rules/book.gd")
const PAGE="screen/florist"
const ENTRY="ext/florist/workbench"
var desk
var saved=""
var writes=0
var fail_save=false
var automated=false
var _background=false
var _unfocused=false
var _restore={}

func install(g,auto):
 if not g.testing or g.slots!=null or g.sim.local:return false
 automated=auto
 saved=JSON.stringify(Book.empty_data())
 g.add_child(self)
 set_process(false)
 g.venues.inputs.push_front(self)
 if not g.venues.add_screen("florist",draw,leave,command):return false
 return g.venues.add_action("florist","workbench",DeskPanel.entry(g.language.chinese),open,available)

func available(g):
 return g.sim.is_solo() and g.StoreHours.closed(g,10)==""

func open(g):
 command(g,"florist:open")

func command(g,op):
 if op!="florist:open" or desk!=null or g.page!="site" or not g.site_expanded:return
 if g.room!=10 or g.site!=10 or not available(g) or not g.testing or g.sim.local:return
 var copy=JSON.parse_string(saved)
 if not Book.valid(copy,g.s):return
 _restore={"page":g.site_page,"expanded":g.site_expanded,"focus":g.focus,
  "running":g.is_processing(),"disabled":g.get_viewport().disable_3d}
 g.set_process(false)
 g.get_viewport().disable_3d=true
 g.display(PAGE)
 desk=Desk.new()
 desk.key=Book.KEY
 desk.ui=g.ui
 desk.sim=g.sim
 desk.s=g.s
 # Desk.open would eagerly add a key to the player's life. Keep the
 # candidate extension entirely in a separate, round-tripped JSON buffer.
 desk.begin(Studio,{"florist_store":copy,"florist_save":save_copy,"florist_exit":leave.bind(g)})
 desk.game.mount(desk,g)
 set_process(not automated)
 _sync_focus()

func save_copy(candidate):
 if desk==null or fail_save or desk.sim.local or desk.sim.source=="blocked":return false
 if not Book.valid(candidate,desk.s):return false
 var encoded=JSON.stringify(candidate)
 if not Book.valid(JSON.parse_string(encoded),desk.s):return false
 saved=encoded
 writes+=1
 return true

func leave(g):
 if desk==null:return
 set_process(false)
 desk.game.release()
 desk=null
 g.get_viewport().disable_3d=_restore.disabled
 g.display("site")
 g.site_page=_restore.page
 g.site_expanded=_restore.expanded
 g.focus=_restore.focus
 g.venues.actions.florist.workbench.label=DeskPanel.entry(g.language.chinese)
 g.set_process(_restore.running)

func _notification(what):
 match what:
  NOTIFICATION_APPLICATION_PAUSED:_background=true
  NOTIFICATION_APPLICATION_RESUMED:_background=false
  NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=not automated
  NOTIFICATION_WM_WINDOW_FOCUS_IN:_unfocused=false
  _:return
 _sync_focus()

func _sync_focus():
 if desk==null:return
 if _background or _unfocused:desk.game.suspend()
 else:desk.game.resume()

func capture_input(g,e):
 if desk==null or g.page!=PAGE:return false
 if not desk.game.paused:desk.game.capture_input(g,g.venues.coast,e)
 return true

func _process(dt):
 if desk==null:return
 var g=get_parent()
 g.view=get_viewport().get_visible_rect().size
 desk.step(dt)
 g.ui.queue_redraw()

func draw(g):
 if desk==null:return
 g.ui.draw_set_transform(Vector2.ZERO)
 desk.game.draw(desk)

func _exit_tree():
 if desk!=null:
  desk.game.release()
  desk=null

extends Node

# Only the visitors router and the new save key are private to this preview.
# Keep the real game scene, UI canvas, Coast, apartment and Lights desks.
const Visitors=preload("res://scripts/features/bay33/visitors/main.gd")
const Book=preload("res://scripts/features/bay33/visitors/rules/book.gd")
const STORIES=["visit","wedding","help"]
const SOURCES=["home","family","phone"]
const VisitorLabels=preload("res://scripts/features/bay33/visitors/feedback/panel.gd")
const LABELS=["At the door","Weddings","Help out","Next day"]
const KEYS=[KEY_1,KEY_2,KEY_3,KEY_T,KEY_L]
var g
var f
var m
var snapshot=""
var manual=false
var paused=false
var dock={}
var pressed=-1
var finger=-1
var saves=0

func boot(tree,interactive,at_home=true):
 seed(3318)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 g.sim.s.cash=1290
 g.sim.buy_home(g.sim.apartment_quote())
 g.sim.extension_state("seasons").seed=3318
 for id in g.sim.Lights.Residents.IDS:g.sim.reward(id,12)
 tree.root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 if "--zh" in OS.get_cmdline_user_args():g.toggle_language()
 f=g.venues.coast
 if at_home:
  # Allow Coast to submit and finish its first texture uploads before the
  # apartment releases the street. No input or visitor polling until then.
  if DisplayServer.get_name()!="headless":
   for i in 3:
    g._process(.01)
    await tree.process_frame
    RenderingServer.force_draw(false)
  f.enter_home(g)
 manual=interactive
 g.add_child(self)
 set_process(manual)
 set_process_input(manual)
 g.ui.draw.disconnect(g.paint)
 g.ui.draw.connect(paint)
 mount()

func mount(data={}):
 m=Visitors.new()
 m.attach(g,f)
 m.data=data
 m.persist=store_snapshot
 g.ui.queue_redraw()

# Simulate registration in an in-memory JSON image. The real life is always
# validated with the unmodified 0.32 schema and never sees the proposed key.
func store_snapshot(sim,data):
 if sim.local or not sim.valid(sim.s) or not Book.valid(data,sim.s):return false
 var copy=sim.s.duplicate(true)
 var lights=copy.extensions.get_or_add("lights",{})
 if lights.has("bay33_visitors"):return false
 lights.bay33_visitors=data
 snapshot=JSON.stringify(copy)
 saves+=1
 return true

func reload_snapshot():
 var record=JSON.parse_string(snapshot)
 if not record is Dictionary:return false
 var lights=record.get("extensions",{}).get("lights",{})
 var data=lights.get("bay33_visitors")
 if not Book.valid(data,record):return false
 lights.erase("bay33_visitors")
 if not g.sim.valid(record):return false
 # Mirror Life's JSON load while preserving references to the root dictionary.
 m.release()
 for key in record:
  g.s[key]=int(record[key]) if g.s.get(key) is int else record[key]
 mount(data)
 return true

func _process(dt):
 if paused:return
 if not m.busy():g._process(dt)
 else:g.view=g.get_viewport().get_visible_rect().size
 m.tick(g,f,clampf(dt,.0001,.067))
 g.ui.queue_redraw()

func _can_preview():
 if g.page!=f.PAGE or m.busy() or not f.active:return false
 if f.mode=="home":return f.home.mode=="roam" and not f.home.editor.trial
 return f.mode=="walk" and not f.stroll.active() and f.guide.destination<0 and not f.commons.on_site

func paint():
 dock.clear()
 if not m.busy():g.paint()
 else:g.hitboxes.clear()
 g.origin=Vector2.ZERO
 if _can_preview():
  # A compact demo strip; keep the stick and apartment actions unobstructed.
  var available=Book.next_event(g.sim,m.data)
  var buttons=[0,1,2,3,4]
  if available.is_empty():buttons=[3,4]
  elif available.phase in ["reply","expired"]:buttons=[0,3,4]
  elif available.rescheduled:buttons=[STORIES.find(available.story),3,4]
  var wide=109.*(buttons.size()-1)+64.
  var x=roundf((g.view.x-wide)*.5-16.)
  var y=g.view.y-70.
  for pair in g.hitboxes:
   if pair[0].intersects(g.rect(x,y,wide,44.).grow(5)):
    y-=58.
    break
  for i in buttons:
   var w=64. if i==4 else 105.
   var text=g.language.next_label() if i==4 else LABELS[i]
   var color=g.GOLD if i==3 and available.is_empty() else g.NAVY
   if i==0 and available.get("phase")=="reply":text="Read reply"
   if i==0 and available.get("phase")=="expired":text="Invitations"
   if i<4:text=VisitorLabels.label(g,text)
   dock[i]=g.rect(x,y,w,44.)
   g.button(x,y,w,44.,text,"",color,"",16,true)
   x+=w+4
 m.draw(g,f)

func _pick(p):
 for i in dock:
  if dock[i].has_point(p):return i
 return -1

func select(index):
 if not _can_preview():return
 if index==4:g.toggle_language()
 elif index==3:
  if m.panel=="notice":m.back(g,f)
  if g.sim.sleep_at(1):store_snapshot(g.sim,m.data)
 else:
  if m.panel=="notice" and m.event.story==STORIES[index]:m.command(g,f,"visitors:open")
  else:m.open(g,f,{"source":SOURCES[index],"story":STORIES[index]})
 g.ui.queue_redraw()

func _input(e):
 if paused:return
 if m.capture_input(g,f,e):
  if m.busy():
   finger=-1
   pressed=-1
  return
 if m.busy():return
 if _can_preview() and e is InputEventKey and e.pressed and not e.echo:
  if e.keycode in KEYS:
   select(KEYS.find(e.keycode))
   return
 var touch=e is InputEventScreenTouch
 var mouse=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1
 if touch or mouse:
  var id=e.index if touch else 99
  if e.pressed and finger<0 and _can_preview():
   pressed=_pick(e.position)
   if pressed>=0:
    finger=id
    return
  if finger==id:
   var target=pressed
   finger=-1
   pressed=-1
   if not e.canceled and target==_pick(e.position):select(target)
   return
 elif (e is InputEventScreenDrag and e.index==finger) or (e is InputEventMouseMotion and finger==99):
  return
 g._input(e)

func focus_lost():
 paused=true
 finger=-1
 pressed=-1
 g.clear_inputs()
 m.suspend()

func focus_restored():
 m.resume()
 paused=false

func _notification(what):
 if not manual or m==null:return
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:focus_lost()
 elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:focus_restored()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:shutdown()

func shutdown():
 if g.is_queued_for_deletion():return
 manual=false
 set_process(false)
 set_process_input(false)
 m.release()
 if g.venues.lights.opened:g.venues.lights.release(g)
 f.close(g)
 g.queue_free()

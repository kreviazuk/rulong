extends RefCounted

# Social features share the active household, but never keep references to a
# previous slot. The journal owns a temporary HUD, visitors a non-modal alert
# or a modal sheet, and the dialogue screen uses the existing voice bridge.
const Faces = preload("res://assets/coast/friend_portraits.png")
const Visitors = preload("visitors/main.gd")
const Dialogue = preload("dialogue/main.gd")
const Journal = preload("journal/main.gd")
var visitors = Visitors.new()
var dialogue = Dialogue.new()
var journal = Journal.new()
var _life
var _generation = -1
var _pauses = {}

func attach(g,f):
 _sync(g,f)

func _sync(g,f):
 if not g.sim.is_solo() or g.sim.source == "blocked":
  if _life != null:release()
  return false
 var generation = g.s.extensions.get("daily",{}).get("archive",[]).size()
 if is_same(_life,g.s) and generation == _generation:return true
 if _life != null:release()
 _life = g.s
 _generation = generation
 visitors = Visitors.new()
 visitors.attach(g,f)
 visitors.persist = _visit_save
 dialogue = Dialogue.new()
 dialogue.attach(g,f)
 dialogue.persist = _dialogue_save.bind(g.sim)
 dialogue.memory_data = g.s.extensions.get("lights",{}).get(Dialogue.Book.KEY,{}).duplicate(true)
 return true

# Commit related changes together. Keep Desk.data and all other live
# extension references intact, including after an interrupted save.
func _commit(sim,updates):
 if not is_same(sim.s,_life) or sim.source == "blocked" or sim.choosing:return false
 var ext = sim.s.extensions
 var existed = ext.has("lights")
 var town = ext.get_or_add("lights",{})
 var old = town.duplicate()
 var dirty = sim.dirty
 for key in updates:town[key] = updates[key].duplicate(true)
 if sim.valid(sim.s):
  sim.dirty = true
  sim.save()
  if not sim.local or sim.saved:return true
 town.assign(old)
 if not existed:ext.erase("lights")
 sim.dirty = dirty
 return false

func _visit_save(sim,value):
 return _commit(sim,{Visitors.Book.KEY:value})

func _dialogue_save(value,sim):
 return _commit(sim,{Dialogue.Book.KEY:value})

func _journal_save(phone,book,sim):
 return _commit(sim,{"phone":phone,Journal.Book.KEY:book})

# The phone and journal share a single ten-image roll. A failed legacy
# camera save must preserve both the oldest frame and its caption.
func keep_photo(h,row):
 var town = h.s.extensions.get("lights",{})
 if not is_same(_life,h.s) or not is_same(town.get("phone"),h.data):return false
 var phone = h.data.duplicate(true)
 var updates = {"phone":phone}
 if town.has(Journal.Book.KEY):
  updates[Journal.Book.KEY] = Journal.Book.insert_legacy(town[Journal.Book.KEY],phone.album,row)
 phone.album.push_front(row)
 if phone.album.size()>Journal.Phone.CAP:phone.album.pop_back()
 if not _commit(h.sim,updates):return false
 h.data = town.phone
 return true

func directory_available(g):
 var screen = g.venues.screen_for(Dialogue.PAGE)
 return g.sim.is_solo() and g.venues.coast.active and (screen.is_empty() or screen.run.get_object() == self)

func open(g,f,key):
 if not _sync(g,f) or busy():return false
 match key:
  "visitors":
   if visitors.open(g,f):return true
   g.notice("No visitors yet. Try again during the day.")
  "dialogue":
   if not directory_available(g):return false
   if g.venues.screen_for(Dialogue.PAGE).is_empty():g.venues.add_screen("dialogue",_draw_chat,_close_chat,_chat_command)
   if visitors.panel == "notice":visitors.back(g,f)
   var learn = g.venues.learning
   learn.from_contacts = g.page == learn.PAGE and learn.mode == "contacts"
   if not learn.from_contacts:
    learn.origin = g.page
    learn.suspended = {}
   learn.show(g,"dialogue")
   return true
  "journal":return open_journal(g,f,"camera",0)
 return false

func open_journal(g,f,page,index):
 if not _sync(g,f) or busy():return false
 if visitors.panel == "notice":visitors.back(g,f)
 return journal.open(g,f,{"page":page,"index":index,"managed":true,"persist":_journal_save.bind(g.sim)})

func contacts(g):
 var f = g.venues.coast
 if is_instance_valid(f.stage):
  g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 g.panel(926,466,"Neighborhood English","chat")
 g.txt("Pick a friend · Memories stay on this device",829,35,17,g.TEAL,2,455)
 var slot = 0
 var tile = Faces.get_width()/5
 for npc in 20:
  if npc == 15 or Dialogue.Book.resident(g.s,npc) < 1:continue
  var x = 19+(slot%5)*179
  var y = 70+(slot/5)*95
  var name = g.Life.PEOPLE[npc+1]
  var color = g.MINT if g.s.friends.get(str(npc+1),0)>0 else g.PAPER
  var box = g.rect(x,y,171,85)
  g.card(box,color,15,3)
  var face = Rect2(g.origin + Vector2(x+9,y+10),Vector2(64,64))
  g.ui.draw_texture_rect_region(Faces,face,Rect2(slot%5*tile,slot/5*tile,tile,tile))
  g.txt(name,x+117,y+42,19,g.INK,1,90)
  g.hit(box,"screen/learning/talk:"+str(npc))
  slot += 1

func talk(g,npc):
 var f = g.venues.coast
 if npc == 15 or not _sync(g,f) or busy():return
 var place = "Cafe" if g.room == 0 or f.at_cafe() else "Harbor"
 if not dialogue.open(g,f,{"npc":npc,"place":place}):
  g.notice("Please finish your current conversation.")

func _draw_chat(g):
 dialogue.draw(g,g.venues.coast)

func _close_chat(g):
 dialogue.back(g,g.venues.coast)

func _chat_command(g,op):
 dialogue.command(g,g.venues.coast,"dialogue:"+op)

func busy():
 return visitors.busy() or journal.page != "" or dialogue.state.phase != "closed"

func tick(g,f,dt):
 if not _sync(g,f):return false
 if journal.page != "":return journal.tick(g,f,dt)
 if dialogue.state.phase != "closed":
  dialogue.tick(g,f,dt)
  return true
 visitors.tick(g,f,dt)
 return visitors.busy()

func capture_input(g,f,e):
 if journal.page != "":return journal.capture_input(g,f,e)
 if dialogue.state.phase != "closed":return dialogue.capture_input(g,f,e)
 return visitors.capture_input(g,f,e)

func back(g,f):
 if journal.page != "":return journal.back(g,f)
 if visitors.busy():return visitors.back(g,f)
 return false

func suspend(what):
 _pauses[what] = true
 if visitors.panel != "":visitors.suspend()
 dialogue.suspend()
 journal.suspend()

func resume(what):
 _pauses.erase(Node.NOTIFICATION_APPLICATION_PAUSED if what == Node.NOTIFICATION_APPLICATION_RESUMED else Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 if not _pauses.is_empty():return
 visitors.resume()
 dialogue.resume()
 journal.resume()

func release():
 visitors.release()
 dialogue.release()
 journal.release()
 _life = null
 _generation = -1
 _pauses.clear()

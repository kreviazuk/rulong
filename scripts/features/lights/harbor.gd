extends RefCounted

# Both boats launch from the existing Quay desk. A trip has its own clock
# and never writes the race passport, street position or a new map stop.
const Desk=preload("res://scripts/features/lights/desk.gd")
const Yacht=preload("res://scripts/features/bay32/yacht/main.gd")
const Liner=preload("res://scripts/features/bay32/liner/main.gd")
const SAIL=Yacht.Logbook.KEY
const CRUISE=Liner.Voyage.KEY
const DIRECTIONS={KEY_W:Vector2.UP,KEY_UP:Vector2.UP,KEY_S:Vector2.DOWN,KEY_DOWN:Vector2.DOWN,
 KEY_A:Vector2.LEFT,KEY_LEFT:Vector2.LEFT,KEY_D:Vector2.RIGHT,KEY_RIGHT:Vector2.RIGHT}

static func offer(lights):
 var h=lights.desk
 if h.key!="quay":return ""
 var hall=h.game
 if lights.quay_id==32 and hall.mode=="lobby":return "liner"
 if lights.quay_id==27 and hall.mode=="play" and hall.code=="dash":
  if hall.game.get("race") and not hall.game.race.racing:return "yacht"
 return ""

static func label(h,op):
 if op=="yacht":return Yacht.Nav.L.line(h,"Free sailing")
 var title="Ocean liner"
 return Liner.Chart.WORDS.get_meta("labels")[title] if h.ui.get_meta("maple_language").chinese else title

static func board(lights,g,op):
 var c=g.venues.coast
 if not lights.opened or lights.finger>=0 or op!=offer(lights) or g.page!=lights.PAGE:return
 if not c.active or g.room>=0 or c.mode!="walk" or c.primary(g)!="quay:"+str(lights.quay_id):return
 if not g.sim.is_solo() or not is_same(g.s,g.sim.s):return
 if not lights.require_boarding(g,op,lights.command.bind(g,op)):return
 var h=Desk.new()
 h.key=SAIL if op=="yacht" else CRUISE
 h.sim=g.sim
 h.s=g.s
 var saved=g.s.extensions.lights.get(h.key,{})
 # Bind weak references so a discarded preview cannot pay on a later visit.
 var publish=commit.bind(weakref(h),weakref(g))
 if h.key==SAIL:
  h.game=Yacht.new()
  if not h.game.book.open(saved,h.s.cash):return
  h.game.book.commit=publish
  h.game.speaker=g.speak
  if not g.testing:h.game.stop_speaker=DisplayServer.tts_stop
  h.game.toggle_language=g.toggle_language
  h.game.start(h)
 else:
  if not Liner.valid(saved,h.s):return
  h.begin(Liner,saved)
  h.game.voyage.commit=publish
 lights.close_page()
 lights.desk=h
 h.game.mount(h,g)
 g.display(lights.PAGE)

# JSON decodes numbers as floats, while both activities normalize to ints.
# Compare scalar fields after validation instead of typed dictionary hashes.
static func _matches(saved,before):
 if saved.size()!=before.size():return false
 for key in before:
  if not saved.has(key) or saved[key]!=before[key]:return false
 return true

# Publish the receipt and payment together, restoring both on write failure.
# Keep the live household dictionary and all references into it intact.
static func commit(before,after,cost,desk_ref,game_ref):
 var h=desk_ref.get_ref()
 var g=game_ref.get_ref()
 if not h or not g or h!=g.venues.lights.desk or g.page!=g.venues.lights.PAGE:return false
 var sim=h.sim
 if not sim or sim!=g.sim or not is_same(sim.s,h.s) or not is_same(sim.s,g.s):return false
 if sim.source=="blocked" or sim.choosing or not sim.is_solo():return false
 var records=h.s.extensions.lights
 var old=records.get(h.key,{})
 if h.key==SAIL:
  if not Yacht.valid(old,h.s) or not Yacht.valid(after,h.s):return false
  if not _matches(Yacht.initial() if old.is_empty() else old,before):return false
  if cost!=(Yacht.Logbook.PRICE if after.owned and not before.owned else 0):return false
  if h.game.book.cash!=h.s.cash:return false
 elif h.key==CRUISE:
  if cost!=0 or not Liner.valid(old,h.s) or not Liner.valid(after,h.s) or not _matches(old,before):return false
 else:return false
 var existed=records.has(h.key)
 var balance=h.s.cash
 var dirty=sim.dirty
 if not sim.pay(cost):return false
 records[h.key]=after.duplicate()
 sim.save()
 if sim.saved and (not sim.local or not sim.dirty):return true
 if existed:records[h.key]=old
 else:records.erase(h.key)
 h.s.cash=balance
 sim.dirty=dirty
 return false

static func key_input(g,h,e):
 if not DIRECTIONS.has(e.keycode):return false
 if e.echo:return true
 var walking=h.game.phase=="sail" if h.key==SAIL else h.game.mode=="walk"
 if e.pressed and walking:g.held[e.keycode]=DIRECTIONS[e.keycode]
 else:g.held.erase(e.keycode)
 var axis=Vector2.ZERO
 for key in g.held:
  if DIRECTIONS.has(key):axis+=DIRECTIONS[key]
 if h.key==SAIL:h.game.set_axes(-axis.y,axis.x)
 else:h.game.move_axis=axis.limit_length()
 return true

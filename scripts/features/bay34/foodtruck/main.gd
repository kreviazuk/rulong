extends RefCounted

# The market owns the original booth and keeps it suspended while this
# activity is mounted. The only bridge to the wallet is a closing receipt.
const Shop = preload("res://scripts/features/bay34/foodtruck/rules/shop.gd")
const Stage = preload("res://scripts/features/bay34/foodtruck/art/stage.gd")
const Hud = preload("res://scripts/features/bay34/foodtruck/feedback/panel.gd")
const Canvas = preload("res://scripts/features/festival/stage.gd")
const ROWS = 6
const Pier = preload("res://scripts/features/breakwater/story.gd")
var field = Rect2(0, 0, 1000, 500)
var hot = {}
var shop = Shop.new()
var stage = Stage.new()
var panel = Hud.new()
var phase = "setup"
var rush = false
var menu = [0, 1, 2]
var units = 3
var quality = 1
var zh = false
var paused = false
var overlay = ""
var voice_status = ""
var error = ""
var page = 0
var clock = 0.0
var _canvas = Canvas.new()
var _host
var _root
var _expires = 0.0
var _receipt = {}
var _closing_time = 0.0
var _sending = false
var _leaving = true

static func title(g):
 return String(Hud.ZH.get_message("Food Truck")) if g.language.chinese else "Food Truck"

func start(h):
 release()
 _host = weakref(h)
 _leaving = false
 paused = false
 clock = 0.0
 _reset()

func _reset():
 shop = Shop.new()
 _receipt.clear()
 _closing_time = 0.0
 _sending = false
 phase = "setup"
 overlay = ""
 menu = [0, 1, 2]
 rush = false
 units = 3
 page = 0
 error = ""
 _cancel()

func mount(_h, g):
 if _leaving or _root != null:return
 _root = g
 quality = clampi(int(g.venues.coast.quality), 0, 2)
 zh = g.language.chinese
 field = _bounds()
 stage.start(g, self)
 stage.resize(field, quality)
 stage.update(self, 0.0)
 _render()

func _bounds():
 var size = _root.get_viewport().get_visible_rect().size
 return Rect2(Vector2(roundf(500.0 - size.x * 0.5), 0), size)

func _layout():
 var next = _bounds()
 var detail = clampi(int(_root.venues.coast.quality), 0, 2)
 zh = _root.language.chinese
 if field == next and detail == quality:return
 _cancel()
 field = next
 quality = detail
 stage.resize(field, quality)
 _render()

func _cancel():
 panel.cancel()
 hot.clear()

func _render():
 if is_instance_valid(stage.viewport):
  var frozen = paused or _leaving or overlay != ""
  stage.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if frozen else SubViewport.UPDATE_ALWAYS

func suspend():
 paused = true
 _stop_voice()
 _cancel()
 _render()

func resume():
 if _leaving:return
 paused = false
 _cancel()
 _render()

func release():
 if _leaving:return
 _leaving = true
 suspend()
 stage.clear()
 stage = Stage.new()
 _canvas.ui = null
 _host = null
 _root = null

func draw(h):
 if _leaving or not is_instance_valid(_root):return
 _layout()
 hot.clear()
 _canvas.ui = h.ui
 h.ui.draw_set_transform(-field.position)
 if is_instance_valid(stage.viewport):
  h.ui.draw_texture_rect(stage.viewport.get_texture(), field, false)
 panel.draw(_canvas, self)
 h.ui.draw_set_transform(Vector2.ZERO)
 _canvas.ui = null

func tick(_h, dt):
 if _leaving or paused or overlay != "" or not is_finite(dt) or dt <= 0.0:return
 clock += dt
 if clock >= _expires:error = ""
 if phase in ["open", "closing"]:
  shop.tick(dt)
  if not shop.accepting:phase = "closing"
  if shop.done():
   # Keep the last guest and their actual meal in view until they walk away.
   _closing_time += dt
   if _closing_time >= Shop.DEPARTURE:
    phase = "review"
    _cancel()
    error = ""
    _receipt = {
     "id": "foodtruck:%d:%d" % [get_instance_id(), Time.get_ticks_usec()],
     "income": shop.income, "cost": shop.cost, "net": shop.net,
     "served": shop.served, "refunded": shop.refunded, "rush": rush,
     "ledger": shop.ledger.duplicate(true)
    }
 if is_instance_valid(_root):stage.update(self, dt)

# Only served tickets count. The audited till stays unchanged; tips and
# the net till balance are posted together against a single receipt ID.
func market_rate() -> int:
 if not is_instance_valid(_root) or not _root.get("s") is Dictionary:return 0
 return Pier.market_bonus(_root.s)

func market_tip() -> int:
 return market_rate() * shop.served

func market_label() -> String:
 if market_rate()==0:return ""
 return Pier.market_title(_root.s,zh)

func service_day() -> int:
 return int(_root.s.day) if is_instance_valid(_root) else 1

func prep_cost():
 var amount = 0
 for dish in menu:amount += Shop.COST[dish] * units
 return amount

# Customer tenders may still be refunded in full. Restocking may use
# proceeds from completed orders, but never an open customer's deposit.
func available_cash():
 var funds = _root.s.cash + shop.net
 for ticket in shop.orders:
  if not ticket.is_empty():funds -= ticket.tender
 return funds

func pages():
 return maxi(1, ceili(float(shop.ledger.size()) / ROWS))

func _fail(code):
 error = code
 _expires = clock + 2.5
 return false

func _settle(h):
 if not shop.done() or not shop.audit() or _receipt.is_empty() or _receipt.ledger != shop.ledger:
  return _fail("audit")
 if not h.has_method("settle_foodtruck"):return _fail("save")
 # A failed request keeps exactly the same ID and itemized bill for retry.
 _sending = true
 var ok = h.settle_foodtruck(_receipt.duplicate(true))
 _sending = false
 if not ok:return _fail("save")
 phase = "paid"
 _cancel()
 return true

func _stop_voice():
 if voice_status == "requested":DisplayServer.tts_stop()
 voice_status = ""

func _listen(h):
 if not overlay.begins_with("read:"):return false
 var order = shop.orders[int(overlay.right(1))]
 if order.is_empty():return false
 var line = panel.spoken(order)
 _stop_voice()
 # Use the existing English output in the game. The preview host has an
 # explicit, opt-in device adapter because the smoke build mutes g.speak.
 if h.has_method("speak_foodtruck"):voice_status = h.speak_foodtruck(line)
 elif is_instance_valid(_root) and not _root.testing:
  _root.say_english(line)
  voice_status = "requested"
 else:voice_status = "silent"
 return true

func _modal(name):
 _stop_voice()
 overlay = name
 _cancel()
 _render()
 return true

func _close(h):
 if not h.has_method("close_foodtruck"):return false
 suspend()
 h.close_foodtruck()
 return true

func command(h, id: String):
 if _leaving or paused or _sending or h != _host.get_ref():return false
 var ok = _dispatch(h, id)
 # Project the new griddle and handover targets before the next input,
 # even when several pointers land within one simulation step.
 if ok and not paused and overlay == "" and is_instance_valid(_root):
  stage.update(self, 0.0)
 return ok

func _dispatch(h, id):
 if id.begins_with("foodtruck:"):id = id.trim_prefix("foodtruck:")
 error = ""
 if overlay != "":
  if id == "listen":return _listen(h)
  if id == "back":return _modal("")
  if id == "leave" and overlay == "exit":return _close(h)
  return false
 if id == "back":
  if phase in ["paid", "setup"]:return _close(h)
  if phase == "prep":
   phase = "setup"
   _cancel()
   return true
  return _modal("exit")
 if id == "language":
  if not is_instance_valid(_root):return false
  _root.toggle_language()
  zh = _root.language.chinese
  _cancel()
  return true
 match phase:
  "setup":
   match id:
    "practice", "rush":rush = id == "rush"
    "dish:0", "dish:1", "dish:2":
     var dish = int(id.right(1))
     if dish in menu:
      if menu.size() == 1:return _fail("menu")
      menu.erase(dish)
     else:
      menu.append(dish)
      menu.sort()
    "prepare":
     phase = "prep"
     _cancel()
    _:return false
  "prep":
   match id:
    "less":units = maxi(1, units - 1)
    "more":units = mini(Shop.CAPACITY, units + 1)
    "open":
     if is_instance_valid(_root) and prep_cost() > available_cash():return _fail("budget")
     if not shop.begin(rush, menu, units, service_day()):return _fail("menu")
     phase = "open"
     _cancel()
    _:return false
  "open", "closing":
   if id == "stop":
    if not shop.accepting:return false
    shop.stop()
    phase = "closing"
   else:return _work(id)
  "review", "paid":
   match id:
    "next":page = mini(pages() - 1, page + 1)
    "prev":page = maxi(0, page - 1)
    "settle":
     if phase == "review":return _settle(h)
     return false
    "again":
     if phase != "paid":return false
     _reset()
    _:return false
  _:return false
 return true

func _work(id):
 var fields = id.split(":")
 if fields.size() < 2 or fields[1] not in ["0", "1"]:return false
 var slot = int(fields[1])
 var order = shop.orders[slot]
 if order.is_empty():return false
 var cmd = fields[0]
 var value = 0
 if cmd in ["pack", "serve"]:
  if fields.size() != 3 or fields[2] not in ["0", "1", "2", "3", "4"]:return false
  value = int(fields[2])
 elif fields.size() != 2:return false
 elif cmd == "read":return _modal(id)
 elif cmd in ["cook", "restock"]:value = order.dish
 if cmd == "restock" and is_instance_valid(_root) and Shop.COST[value] > available_cash():return _fail("funds")
 var reason = shop.act(cmd, slot, value)
 if reason != "":return _fail(reason)
 if cmd == "serve" and is_instance_valid(_root):stage.served(slot, order.duplicate(true))
 return true

# Some activity hosts only supply the original single logical pointer.
func input(h, kind, p):
 if _leaving or paused:return
 panel.input(h, self, kind, p, -2)

func capture_input(g, _f, e):
 if _leaving or _root != g:return false
 var h = _host.get_ref()
 if h == null or paused:return true
 var origin = field.position
 if e is InputEventScreenTouch:
  var kind = "cancel" if e.canceled else ("down" if e.pressed else "up")
  panel.input(h, self, kind, e.position + origin, e.index)
 elif e is InputEventScreenDrag:
  panel.input(h, self, "move", e.position + origin, e.index)
 elif e is InputEventMouseButton and e.device != -1 and e.button_index == MOUSE_BUTTON_LEFT:
  panel.input(h, self, "down" if e.pressed else "up", e.position + origin, -1)
 elif e is InputEventMouseMotion and e.device != -1:
  panel.input(h, self, "move", e.position + origin, -1)
 elif e is InputEventKey and e.pressed and not e.echo:
  if e.keycode in [KEY_ESCAPE, KEY_B]:command(h, "back")
  else:panel.key(h, self, e.keycode)
 return true

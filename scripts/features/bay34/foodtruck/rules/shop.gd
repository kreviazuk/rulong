extends RefCounted

# A shift runs entirely on the truck's own till. Customers hand over a note
# up front. Change goes out at handover, or the whole note goes back if they
# leave. Only the reconciled final balance is eligible for settlement.
const PRICE = [12, 9, 7]
const COST = [4, 3, 2]
const CAPACITY = 8
const BUY_LIMIT = 16
const DEPARTURE = 2.5
# Rotating regulars place larger orders if there is a choice. Portions
# are paid for at the ordinary unit price, with no extra bonus or tip.
const FULL_MENU = [[0,1],[1,2],[2,2],[0,2],[2,1],[0,1]]
const WITH_SPECIAL = [[0,2],[1,2],[0,1],[1,1],[0,2],[1,1]]
const OTHER_PAIR = [[0,1],[1,2],[0,1],[1,1],[0,2],[1,1]]

var orders = [{}, {}]
var stock = [0, 0, 0]
var ledger = []
var income = 0
var cost = 0
var net = 0
var served = 0
var refunded = 0
var wasted = 0
var rush = false
var accepting = false
var menu = []
var queue = []
var _opened = false
var _delay = [0.0, 0.0]
var _purchased = [0, 0, 0]
var _scraps = [0, 0, 0]
var _initial = 0

var _day = 1

static func special(day:int) -> int:
 return posmod(day-1,PRICE.size())

# Both the chalkboard and the audit use the same deterministic demand.
# Never reroll the queue on a refund, a menu edit or a payment retry.
static func request(day:int, dishes:Array, index:int) -> Array:
 if dishes.size() == 1:return [dishes[0],1]
 var favorite = special(day)
 var layout = OTHER_PAIR
 var first = (day-1)%2
 if favorite in dishes:
  first = dishes.find(favorite)
  layout = FULL_MENU if dishes.size() == 3 else WITH_SPECIAL
 var seat = layout[index]
 var direction = 1 if (day-1)%6 < 3 else -1
 return [dishes[posmod(first+direction*seat[0],dishes.size())],seat[1]]

static func forecast(day:int, dishes:Array, peak:bool) -> Array:
 var portions = [0,0,0]
 for i in (6 if peak else 4):
  var pair = request(day,dishes,i)
  portions[pair[0]] += pair[1]
 return portions

func begin(peak: bool, dishes: Array, units: int, day:int=1) -> bool:
 if day < 1 or _opened or dishes.is_empty() or units < 1 or units > CAPACITY:
  return false
 for dish in dishes:
  if not dish is int or dish < 0 or dish >= PRICE.size() or dishes.count(dish) != 1:
   return false
 _day = day
 _opened = true
 _initial = units
 rush = peak
 menu = dishes.duplicate()
 for dish in menu:
  _buy(dish, units, "prep")
 queue = range(1, 7 if rush else 5)
 accepting = true
 _seat()
 return true

func _ticket(id: int) -> Dictionary:
 var pair = request(_day,menu,id-1)
 var dish = pair[0]
 var qty = pair[1]
 var guest = posmod(_day+id-2,6)+1
 var price = PRICE[dish] * qty
 var tender = ceili(price / 5.0) * 5
 var onion = guest in [1, 3, 6]
 var cheese = guest in [3, 4, 5]
 return {
  "id": id, "dish": dish, "qty": qty, "guest":guest, "bag": guest in [1, 4, 5],
  "onion": onion, "cheese": cheese, "original_onion": onion, "original_cheese": cheese,
  "changed": false, "change_at": [3.0, 5.0, 0.0, 0.0, 4.0, 3.0][guest - 1],
  "step": "empty", "add_onion": false, "add_cheese": false,
  "wait": 0.0, "limit": 90.0 if rush else 160.0, "heat": 0.0,
  "turn": 2.0 if rush else 2.5, "burn": 7.0 if rush else 12.0,
  "price": price, "tender": tender, "change": tender - price
 }

func _seat():
 for slot in 2:
  if queue.is_empty() or not orders[slot].is_empty() or _delay[slot] > 0.0:
   continue
  var order = _ticket(queue.pop_front())
  orders[slot] = order
  _entry("cash", order, order.tender)
 accepting = not queue.is_empty()

func stop():
 accepting = false
 queue.clear()

func done() -> bool:
 return _opened and not accepting and orders[0].is_empty() and orders[1].is_empty()

# Split at handovers and timeouts so arrival order is independent of frame rate.
func tick(dt: float):
 if not _opened or not is_finite(dt):
  return
 while dt > 0.0 and not done():
  var span = dt
  for slot in 2:
   var order = orders[slot]
   if not order.is_empty():
    span = minf(span, order.limit - order.wait)
   elif _delay[slot] > 0.0:
    span = minf(span, _delay[slot])
  for slot in 2:
   var order = orders[slot]
   if order.is_empty():
    _delay[slot] = maxf(0.0, _delay[slot] - span)
    continue
   order.wait += span
   if order.wait >= order.limit:
    _leave(slot, "timeout")
    continue
   if not order.changed and order.change_at > 0.0 and order.wait >= order.change_at:
    order.changed = true
    if order.guest in [1, 6]:
     order.onion = false
    else:
     order.cheese = not order.cheese
   if order.step in ["front", "back", "ready"]:
    order.heat += span
    if order.heat >= order.burn:
     order.step = "burnt"
    elif order.step == "back" and order.heat >= order.turn:
     order.step = "ready"
  dt -= span
  _seat()

func act(cmd: String, slot: int, value: int = 0) -> String:
 if not _opened or done():
  return "closed"
 if cmd == "restock":
  if value not in menu:
   return "dish"
  if stock[value] >= CAPACITY or _purchased[value] >= BUY_LIMIT:
   return "full"
  _buy(value, 1, "restock")
  return ""
 if slot < 0 or slot > 1:
  return "invalid"
 var order = orders[slot]
 if order.is_empty():
  return "empty"
 match cmd:
  "cook":
   if order.step != "empty":return "step"
   if value != order.dish:return "dish"
   if stock[value] < order.qty:return "stock"
   stock[value] -= order.qty
   order.step = "front"
  "flip":
   if order.step != "front":return "step"
   if order.heat < order.turn:return "early"
   order.step = "back"
   order.heat = 0.0
  "onion", "cheese":
   if order.step not in ["front", "back", "ready"]:return "step"
   order["add_" + cmd] = not order["add_" + cmd]
  "pack":
   if order.step != "ready":return "step"
   if order.change_at > 0.0 and not order.changed:return "early"
   if order.onion != order.add_onion or order.cheese != order.add_cheese:return "toppings"
   if value != int(order.bag):return "bag"
   order.step = "packed"
  "serve":
   if order.step != "packed":return "step"
   if value != order.change:return "change"
   _leave(slot, "change")
  "discard":
   if order.step == "empty":return "step"
   _waste(order)
   order.step = "empty"
   order.heat = 0.0
   order.add_onion = false
   order.add_cheese = false
  "refund":
   _leave(slot, "refund")
  _:
   return "invalid"
 return ""

func _buy(dish: int, qty: int, kind: String):
 stock[dish] += qty
 _purchased[dish] += qty
 _entry(kind, {"id": 0, "dish": dish, "qty": qty}, -COST[dish] * qty)

func _entry(kind: String, order: Dictionary, amount: int):
 ledger.append({"kind": kind, "id": order.id, "dish": order.dish, "qty": order.qty, "amount": amount})
 if order.id == 0:
  cost -= amount
 else:
  income += amount
 net += amount

func _waste(order: Dictionary):
 if order.step != "empty":
  wasted += order.qty
  _scraps[order.dish] += order.qty

func _leave(slot: int, kind: String):
 var order = orders[slot]
 if kind == "change":
  served += 1
  _entry(kind, order, -order.change)
 else:
  refunded += 1
  _waste(order)
  _entry(kind, order, -order.tender)
 orders[slot] = {}
 _delay[slot] = DEPARTURE

# Replay the receipt instead of trusting the displayed counters. Reconcile
# each dish with leftovers and discarded portions as well as completed sales.
func audit() -> bool:
 if not _opened or menu.is_empty() or ledger.size() < menu.size():
  return false
 var open = {}
 var bought = [0, 0, 0]
 var used = _scraps.duplicate()
 var expenses = 0
 var till = 0
 var arrivals = 0
 var sales = 0
 var returns = 0
 for i in ledger.size():
  var row = ledger[i]
  if not row is Dictionary or not row.get("amount") is int or not row.get("qty") is int:
   return false
  var dish = row.get("dish")
  var id = row.get("id")
  var kind = row.get("kind")
  if not dish is int or dish not in menu or not id is int:
   return false
  if i < menu.size():
   if kind != "prep" or dish != menu[i] or row.qty != _initial:return false
  elif kind == "prep":
   return false
  if id == 0:
   if kind != "prep" and (kind != "restock" or row.qty != 1):return false
   if row.amount != -row.qty * COST[dish]:return false
   bought[dish] += row.qty
   if bought[dish] > BUY_LIMIT:return false
   expenses -= row.amount
   continue
  if kind == "cash":
   arrivals += 1
   if id != arrivals or id > (6 if rush else 4) or open.size() >= 2:return false
   open[id] = _ticket(id)
  if not open.has(id):return false
  var order = open[id]
  if dish != order.dish or row.qty != order.qty:return false
  match kind:
   "cash":
    if row.amount != order.tender:return false
   "change":
    if row.amount != -order.change:return false
    sales += 1
    used[dish] += order.qty
    open.erase(id)
   "refund", "timeout":
    if row.amount != -order.tender:return false
    returns += 1
    open.erase(id)
   _:
    return false
  till += row.amount
 for order in orders:
  if order.is_empty():continue
  if not open.erase(order.id):return false
  if order.step != "empty":used[order.dish] += order.qty
 for dish in stock.size():
  if stock[dish] < 0 or bought[dish] != stock[dish] + used[dish]:return false
 return open.is_empty() and bought == _purchased and sales == served and returns == refunded \
  and till == income and expenses == cost and net == till - expenses

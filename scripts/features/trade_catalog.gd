extends RefCounted

const SHOPS = [0, 2, 4, 7, 10, 11]
const MENU = {
 0: ["Maple Café", "Maple Café", "S $4 · M $5 · L $6", "Small drinks are $4, medium $5 and large $6. Hot or iced?"],
 2: ["Fresh Market", "Fresh Market", "Meal kit for two  $12", "Our meal kits serve two and cost $12 each."],
 4: ["Honey Bakery", "Honey Bakery", "Roll $5 · Three $12", "Fresh bread rolls are $5 each, or three for $12."],
 7: ["Auto Garage", "Auto Garage", "Bicycle  $180", "We have a sturdy bicycle for $180."],
 10: ["Flower Shop", "Flower Shop", "Bouquet  $8", "Fresh bouquets are $8 each."],
 11: ["Sunset Diner", "Sunset Diner", "Dinner $16 · +45", "Our dinner special is $16. Would you like to try it?"]
}

const _QTY_EN = {1: "One", 2: "Two", 3: "Three"}
const _SIZES = {"small": [4, "Small"], "medium": [5, "Medium"], "large": [6, "Large"]}
const _TEMPS = {"hot": "Hot", "iced": "Iced"}
const _SUGARS = {"regular sugar": "Regular", "less sugar": "Less", "no sugar": "None"}
const _DRINKS = {"coffee": "Coffee", "tea": "Tea", "mocha": "Mocha", "latte": "Latte", "cappuccino": "Cappuccino", "americano": "Americano"}
const _ICED_DRINKS = {"cold brew": "Cold brew"}
const _THANKS = {
 0: ["Thanks! Enjoy your order and have a lovely day.", "Enjoy your drink!"],
 2: ["Thanks! Hope you enjoy cooking at home.", "Happy cooking!"],
 4: ["Thanks! Enjoy your warm bread from the oven.", "Enjoy the fresh rolls!"],
 7: ["Thanks! Enjoy your new bicycle and ride safely.", "Ride safely!"],
 10: ["Thanks! Hope these fresh flowers brighten your day.", "Enjoy your flowers!"],
 11: ["Thanks! Enjoy your dinner!", "Bon appétit!"]
}

static func _label(qty: int, item: String) -> String:
 return "%s %s" % [_QTY_EN[qty], item if qty == 1 else item + "s"]

static func _pack(npc: int, qty: int, cost: int, item: String, sugar: String, summary: String, question: String, label: String) -> Dictionary:
 var th: Array = _THANKS[npc]
 return {
  "npc": npc, "qty": qty, "cost": cost, "item": item, "sugar": sugar,
  "summary": summary, "question": question, "thanks": th[0], "thanks_zh": th[1], "label": label
 }

static func _cafe(qty: int, p: Dictionary) -> Dictionary:
 var drink = p.get("drink")
 var size = p.get("size")
 var temp = p.get("temp")
 var sugar = p.get("sugar")
 if typeof(drink) != TYPE_STRING:
  return {}
 if typeof(size) != TYPE_STRING or not _SIZES.has(size):
  return {}
 if typeof(temp) != TYPE_STRING or not _TEMPS.has(temp):
  return {}
 var name_zh: String = _DRINKS.get(drink, "")
 if temp == "iced" and _ICED_DRINKS.has(drink): name_zh = _ICED_DRINKS[drink]
 if name_zh.is_empty(): return {}
 if typeof(sugar) != TYPE_STRING or not _SUGARS.has(sugar):
  return {}
 var sz: Array = _SIZES[size]
 var cost: int = int(sz[0]) * qty
 var item: String = "%s %s %s" % [size, temp, drink]
 var label: String = _label(qty, item)
 var summary: String = "%d × %s %s %s (%s sugar), $%d" % [qty, sz[1], _TEMPS[temp], name_zh, _SUGARS[sugar], cost]
 var question: String = "%s with %s for $%d. Is that right?" % [label, sugar, cost]
 return _pack(0, qty, cost, item, sugar, summary, question, label)

static func quote(npc: int, p: Dictionary) -> Dictionary:
 if not MENU.has(npc):
  return {}
 var kind = p.get("kind")
 if typeof(kind) != TYPE_STRING or (kind != "buy" and kind != "price"):
  return {}
 var raw_qty = p.get("qty")
 if typeof(raw_qty) != TYPE_INT:
  return {}
 var qty: int = raw_qty
 if qty < 1 or qty > 3 or ((npc == 7 or npc == 11) and qty != 1):
  return {}
 if npc == 0:
  return _cafe(qty, p)
 var item: String = ""
 var cost: int = 0
 var summary: String = ""
 if npc == 2:
  item = "meal kit"
  cost = 12 * qty
  summary = "Meal kits × %d (%d servings), $%d" % [qty, qty * 2, cost]
 elif npc == 4:
  item = "bread roll"
  cost = 12 if qty == 3 else 5 * qty
  summary = "Rolls × %d%s, $%d" % [qty, " (deal)" if qty == 3 else "", cost]
 elif npc == 7:
  item = "bicycle"
  cost = 180
  summary = "Bicycle × 1, $180"
 elif npc == 10:
  item = "bouquet"
  cost = 8 * qty
  summary = "Bouquets × %d, $%d" % [qty, cost]
 else:
  item = "dinner"
  cost = 16
  summary = "Dinner × 1 (+45 energy), $16"
 var label: String = _label(qty, item)
 var question: String = "%s for $%d. Is that right?" % [label, cost]
 return _pack(npc, qty, cost, item, "", summary, question, label)

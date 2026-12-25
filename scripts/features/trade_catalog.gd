extends RefCounted

const SHOPS = [0, 2, 4, 7, 10, 11]
const MENU = {
 0: ["枫叶咖啡馆", "Maple Café", "小 $4 · 中 $5 · 大 $6", "Small drinks are $4, medium $5 and large $6. Hot or iced?"],
 2: ["生鲜超市", "Fresh Market", "双人食材包  $12", "Our meal kits serve two and cost $12 each."],
 4: ["蜂蜜面包房", "Honey Bakery", "餐包 $5 · 三个 $12", "Fresh bread rolls are $5 each, or three for $12."],
 7: ["海湾车行", "Auto Garage", "自行车  $180", "We have a sturdy bicycle for $180."],
 10: ["花艺小铺", "Flower Shop", "鲜花  $8 一束", "Fresh bouquets are $8 each."],
 11: ["日落餐厅", "Sunset Diner", "晚餐 $16 · 体力 +45", "Our dinner special is $16. Would you like to try it?"]
}

const _QTY_EN = {1: "One", 2: "Two", 3: "Three"}
const _SIZES = {"small": [4, "小杯"], "medium": [5, "中杯"], "large": [6, "大杯"]}
const _TEMPS = {"hot": "热", "iced": "冰"}
const _SUGARS = {"regular sugar": "正常糖", "less sugar": "少糖", "no sugar": "无糖"}
const _DRINKS = {"coffee": "咖啡", "tea": "茶", "mocha": "摩卡", "latte": "拿铁", "cappuccino": "卡布奇诺", "americano": "美式"}
const _ICED_DRINKS = {"cold brew": "冷萃咖啡"}
const _THANKS = {
 0: ["Thanks! Enjoy your order and have a lovely day.", "谢谢惠顾！祝您慢用，今天愉快。"],
 2: ["Thanks! Hope you enjoy cooking at home.", "谢谢惠顾！祝您在家做饭愉快。"],
 4: ["Thanks! Enjoy your warm bread from the oven.", "谢谢惠顾！趁热享用新鲜面包卷吧。"],
 7: ["Thanks! Enjoy your new bicycle and ride safely.", "谢谢惠顾！祝您骑行平安愉快。"],
 10: ["Thanks! Hope these fresh flowers brighten your day.", "谢谢惠顾！愿鲜花为您带来好心情。"],
 11: ["Thanks! Enjoy your dinner!", "谢谢惠顾！祝您用餐愉快，体力满满。"]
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
 var summary: String = "%d × %s%s%s（%s），共 $%d" % [qty, sz[1], _TEMPS[temp], name_zh, _SUGARS[sugar], cost]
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
  summary = "%d 套食材包（共 %d 份），$%d" % [qty, qty * 2, cost]
 elif npc == 4:
  item = "bread roll"
  cost = 12 if qty == 3 else 5 * qty
  summary = "%d 个餐包%s，$%d" % [qty, "（特价）" if qty == 3 else "", cost]
 elif npc == 7:
  item = "bicycle"
  cost = 180
  summary = "1辆自行车，$180"
 elif npc == 10:
  item = "bouquet"
  cost = 8 * qty
  summary = "鲜花 %d 束，$%d" % [qty, cost]
 else:
  item = "dinner"
  cost = 16
  summary = "1份晚餐（恢复45体力），$16"
 var label: String = _label(qty, item)
 var question: String = "%s for $%d. Is that right?" % [label, cost]
 return _pack(npc, qty, cost, item, "", summary, question, label)

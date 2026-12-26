extends RefCounted

const KEY="festival"
const NUM=preload("res://scripts/features/learning_book.gd")
const Path=preload("res://scripts/features/life_path.gd")
# Permanent keys, independent of the order of the illustrated tickets.
const GAMES={
 "mini":preload("res://scripts/features/festival/mini.gd"),
 "hide":preload("res://scripts/features/festival/hide.gd"),
 "gull":preload("res://scripts/features/festival/gull.gd"),
 "kart":preload("res://scripts/features/festival/kart.gd"),
 "tide":preload("res://scripts/features/festival/tide.gd"),
 "auction":preload("res://scripts/features/festival/auction.gd"),
 "cart":preload("res://scripts/features/festival/cart.gd"),
 "golf":preload("res://scripts/features/festival/golf.gd"),
 "night":preload("res://scripts/features/festival/night.gd"),
 "ghost":preload("res://scripts/features/festival/ghost.gd")
}
const TICKETS={
 "mini":["迷你四驱车","改装赛车，挑战海湾杯","cf543e"],
 "hide":["全镇躲猫猫","和街坊轮流藏与找","387952"],
 "gull":["海鸥大盗","抢走零食，逃回鸟窝","297e9c"],
 "kart":["环岛卡丁车","漂移过弯，争夺冠军","ab5131"],
 "tide":["赶海与水族馆","翻礁石，把海洋带回家","157779"],
 "auction":["仓库寻宝","看货竞价，经营旧货铺","98503c"],
 "cart":["疯狂购物车","冲下长坡，飞向海边","8a516a"],
 "golf":["迷你高尔夫","绕过机关，挑战一杆进洞","287854"],
 "night":["夜市游乐场","逛灯火，赢摊位奖品","8b4067"],
 "ghost":["鬼屋探险","闯老旅舍，救出小幽灵","554780"]
}

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var book=ext[KEY]
 if not book is Dictionary or not Path.is_solo(s):return false
 for id in book:
  if not GAMES.has(id):return false
  var row=book[id]
  if not row is Dictionary or row.size()!=3:return false
  if not NUM.integer(row.get("best"),0,999999999) or not NUM.integer(row.get("rounds"),0,999999999):return false
  if row.rounds==0 and row.best>0:return false
  if not row.get("data") is Dictionary or not GAMES[id].valid(row.data):return false
 return true

static func read(s,id):
 return s.extensions.get(KEY,{}).get(id,{"best":0,"rounds":0,"data":{}})

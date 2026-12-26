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
 "mini":["Mini 4WD","Tune up for the Bay Cup","cf543e"],
 "hide":["Hide & Seek","Hide or seek around town","387952"],
 "gull":["Snack Snatcher","Fly snacks back to your nest","297e9c"],
 "kart":["Island Karts","Drift your way to victory","ab5131"],
 "tide":["Tide Pools","Fill your home aquarium","157779"],
 "auction":["Storage Auction","Bid on lots and resell finds","98503c"],
 "cart":["Cart Chaos","Race downhill to the sea","8a516a"],
 "golf":["Mini Golf","Bank a hole in one","287854"],
 "night":["Night Market","Play for prizes after dark","8b4067"],
 "ghost":["Haunted Inn","Bring the little ghosts home","554780"]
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

extends RefCounted

# One accession record per physical copy. A slot belongs to one call number
# even when that book is checked out. Neither carts nor readers own books.
const CATALOG = [
 ["A", 2, "LEE", "Tidepool Atlas"],
 ["A", 2, "MOE", "The Moth Window"],
 ["A", 5, "FOX", "Salt Ferns"],
 ["A", 10, "FEN", "A Pocket of Fog"],
 ["A", 10, "KIM", "Cloud Harbor"],
 ["A", 14, "RAY", "After the Herons"],
 ["A", 16, "WU", "Gardens at Low Tide"],
 ["A", 25, "IVY", "The Dune Almanac"],
 ["B", 7, "SUN", "Lantern Bay", 1, 1],
 ["B", 7, "SUN", "Lantern Bay", 1, 2],
 ["B", 7, "SUN", "Lantern Bay", 2, 1],
 ["B", 7, "TAN", "The Vanishing Jetty"],
 ["B", 8, "KAY", "Midnight on Pier Six"],
 ["B", 11, "EVE", "Letters from a Ferry"],
 ["B", 20, "BEE", "An Otter in Boots"],
 ["B", 27, "HAN", "A Train for the Moon"],
 ["C", 2, "ASH", "Ink and Driftwood"],
 ["C", 4, "POE", "Paper Waves"],
 ["C", 9, "LIN", "Seven Brass Bells"],
 ["C", 10, "DAY", "Painting the Breakwater"],
 ["C", 10, "ROE", "Sea Glass Studio"],
 ["C", 12, "YU", "Kites over Maple Hill"],
 ["C", 19, "ONG", "The Indigo Loom"],
 ["C", 24, "FOX", "Small Town Sketchbook"],
]
# The first two holds are served in both shifts. The spoken follow-up
# distinguishes the volume, copy, author, or ticket from a nearby match.
const HOLDS = [
 ["Mina", "203", "b01",
  "I'm looking for a guide to tide pools. Did it come back tonight?",
  "It's the atlas by Lee, in section A. My pickup number is 203."],
 ["Theo", "416", "b11",
  "Do you have Lantern Bay by Sun? Someone left it at the start of A.",
  "I reserved the second volume, not the second copy. My number is 416."],
 ["Jo", "461", "b10",
  "I'm here for Lantern Bay too. I haven't read the first part yet.",
  "Volume one, copy two, please. My pickup number is 461."],
 ["Luca", "320", "b08",
  "I need a book about dunes for a field trip. Could you check the returns?",
  "The almanac by Ivy, at the end of A. I'm number 320."],
 ["Uma", "302", "b13",
  "I put a hold on a mystery about a pier. I think it's in B.",
  "It's Midnight on Pier Six by Kay. My pickup number is 302."],
 ["Ellis", "708", "b20",
  "I'm painting a breakwater. There are two books marked C ten.",
  "I'd like the one by Day, please. My number is 708."],
 ["Aya", "780", "b21",
  "Is my sea glass book in? I remember seeing it in section C.",
  "Roe wrote it. It sits just after the painting book. My number is 780."],
 ["Ben", "914", "b03",
  "I'm trying to identify a fern I found by the shore.",
  "It's Salt Ferns by Fox, in section A. My pickup number is 914."],
]
const RETURNS = ["b01", "b05", "b18", "b08", "b13", "b22"]

var books := {}
var requests := []
var hand := ""
var origin := ""
var reader := 0
var errors := 0
var rush := false

func reset(is_rush: bool) -> void:
 rush = is_rush
 books.clear()
 requests.clear()
 hand = ""
 origin = ""
 reader = 0
 errors = 0
 var ordered := []
 for i in CATALOG.size():
  var row: Array = CATALOG[i]
  var b := {
   "id":"b%02d" % (i + 1), "section":row[0], "number":row[1], "author":row[2],
   "title":row[3], "volume":row[4] if row.size() > 4 else 1,
   "copy":row[5] if row.size() > 5 else 1, "code":"%s %02d %s" % row.slice(0, 3),
   "hold":-1, "scanned":false
  }
  ordered.append(b)
  books[b.id] = b
 ordered.sort_custom(less)
 var next := {}
 for b in ordered:
  var index: int = next.get(b.section, 0)
  b.home = b.section + str(index)
  b.loc = b.home
  next[b.section] = index + 1
 for i in (RETURNS.size() if rush else 3):
  books[RETURNS[i]].loc = "cart"
 # A reader left the second volume in the gap belonging to the returned atlas.
 books.b11.loc = books.b01.home
 for i in (HOLDS.size() if rush else 2):
  var row: Array = HOLDS[i]
  books[row[2]].hold = i
  requests.append({"name":row[0], "ticket":row[1], "book":row[2],
   "line":row[3], "detail":row[4], "asked":false, "served":false})

func less(a: Dictionary, b: Dictionary) -> bool:
 if a.section != b.section: return a.section < b.section
 if int(a.number) != int(b.number): return int(a.number) < int(b.number)
 if a.author != b.author: return a.author < b.author
 if int(a.volume) != int(b.volume): return int(a.volume) < int(b.volume)
 return int(a.copy) < int(b.copy)

func counts() -> Dictionary:
 var result := {"cart":0, "shelf":0, "desk":0, "out":0, "hand":0}
 for book in books.values():
  var key: String = book.loc if result.has(book.loc) else "shelf"
  result[key] += 1
 return result

func audit() -> bool:
 if books.size() != CATALOG.size() or requests.size() != (HOLDS.size() if rush else 2):
  return false
 if reader < 0 or reader >= requests.size(): return false
 var homes := {}
 var occupied := {}
 var tickets := {}
 for id in books:
  var b: Dictionary = books[id]
  if id != b.id or homes.has(b.home): return false
  homes[b.home] = true
 for i in requests.size():
  var r: Dictionary = requests[i]
  if tickets.has(r.ticket) or not books.has(r.book) or books[r.book].hold != i: return false
  if r.served and not r.asked: return false
  tickets[r.ticket] = true
 if hand != "" and not books.has(hand): return false
 if hand == "" and origin != "": return false
 for b in books.values():
  if (b.loc == "hand") != (b.id == hand): return false
  if b.hold != -1:
   if b.hold < 0 or b.hold >= requests.size(): return false
   var r: Dictionary = requests[b.hold]
   if r.book != b.id or r.served != (b.loc == "out"): return false
  var place: String = origin if b.loc == "hand" else b.loc
  if place == "out" or place == "desk":
   if b.hold == -1 or (place == "out" and b.id == hand): return false
  elif place != "cart":
   if not homes.has(place) or occupied.has(place): return false
   occupied[place] = true
 return true

func done() -> bool:
 if hand != "" or books.is_empty(): return false
 for b in books.values():
  if b.loc != ("out" if b.hold != -1 else b.home): return false
 return audit()

func _miss(reason: String) -> String:
 errors += 1
 return reason

func _put(location: String, result: String) -> String:
 books[hand].loc = location
 hand = ""
 origin = ""
 return result

func act(verb: String, arg: String = "") -> String:
 if requests.is_empty(): return "invalid"
 if done(): return "complete"
 var r: Dictionary = requests[reader]
 match verb:
  "take":
   if hand != "": return "busy"
   if not books.has(arg): return "invalid"
   if books[arg].loc == "out": return "served_already"
   origin = books[arg].loc
   hand = arg
   books[arg].loc = "hand"
   return "taken"
  "reader":
   if not arg.is_valid_int() or int(arg) < 0 or int(arg) >= requests.size(): return "invalid"
   if requests[int(arg)].served: return "served_already"
   reader = int(arg)
   return "reader"
  "ask":
   if r.served: return "served_already"
   r.asked = true
   return "asked"
 if hand == "": return "empty"
 var b: Dictionary = books[hand]
 match verb:
  "undo":
   return _put(origin, "returned")
  "scan":
   b.scanned = true
   return "reserved" if b.hold != -1 else "scanned"
  "desk":
   if b.hold == -1: return _miss("not_held")
   return _put("desk", "desk")
  "place":
   if b.hold != -1: return "on_hold"
   for other in books.values():
    if other.loc == arg: return "occupied"
   if arg != b.home: return _miss("wrong_slot")
   return _put(arg, "placed")
  "give":
   if r.served: return "served_already"
   if not r.asked: return "ask_first"
   if hand != r.book: return _miss("wrong_book")
   if origin != "desk": return "desk_first"
   if arg != r.ticket: return _miss("wrong_ticket")
   r.served = true
   for i in requests.size():
    if not requests[i].served:
     reader = i
     break
   return _put("out", "served")
 return "invalid"

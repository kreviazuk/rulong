extends RefCounted

# Both 0.21.0 filenames may hold the player's life. Read the old preference
# only as a tie breaker. Family files and the selector are never written.
const Life=preload("res://scripts/life.gd")
var primary
var other
var selector

func _init(base):
 primary=base
 other=base.trim_suffix(".json")+"-second.json"
 selector=base+".active"

func open_life():
 var second=FileAccess.file_exists(selector) and FileAccess.get_file_as_string(selector)=="2"
 var empty=null
 var blocked=null
 for path in ([other,primary] if second else [primary,other]):
  var game=Life.new(true,path,true)
  if game.is_solo():return game
  if game.source=="blocked":blocked=game
  if game.source=="new" and (empty==null or path==primary):empty=game
 # An unreadable file could be the missing life. Never mask it with a new one.
 if blocked!=null:return blocked
 if empty==null:
  # Even two unexpectedly occupied slots must remain intact.
  var unavailable=Life.new(false)
  unavailable.source="blocked"
  return unavailable
 if not empty.choose_start("solo") or not empty.saved:empty.source="blocked"
 return empty

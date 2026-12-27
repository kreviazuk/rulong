extends "res://scripts/features/lights/lights.gd"

# Exercise the same toolbar, lifecycle and input as the release. Replace
# only the desk writer to count settlements and inject I/O failures.
class PreviewDesk extends Desk:
 const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
 var fail_save=false
 var writes=0
 var saved_json=""

 static func valid(life,record):
  return record is Dictionary and life.valid(record)

 func save_interior():
  if sim.local or sim.choosing or sim.source=="blocked" or not is_same(s,sim.s):return false
  if not valid(sim,s):return false
  var encoded=JSON.stringify(s)
  var decoded=JSON.parse_string(encoded)
  if fail_save or not decoded is Dictionary or not valid(sim,decoded):return false
  saved_json=encoded
  writes+=1
  return true

func inject(g):
 assert(g.testing and not g.sim.local and g.slots==null)
 var v=g.venues
 var old=v.lights
 for list in [v.modules,v.tickers,v.inputs]:
  list[list.find(old)]=self
 v.screens.erase("lights")
 register(v)

func command(g,op):
 if op!="interior":return super.command(g,op)
 if g.page==PAGE and g.sim.is_solo() and not g.sim.local:
  Life33.open(self,g,op,PreviewDesk)

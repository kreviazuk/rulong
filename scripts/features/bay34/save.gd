extends RefCounted

const Fossil=preload("res://scripts/features/bay34/fossil/rules/book.gd")
const Flowers=preload("res://scripts/features/bay34/florist/rules/book.gd")
const Garden=preload("res://scripts/features/bay34/greenhouse/rules/garden.gd")
const Cases=preload("res://scripts/features/bay34/mystery/rules/book.gd")
const Receipt=preload("res://scripts/features/bay34/foodtruck/rules/receipt.gd")
const BOOKS={Fossil.KEY:Fossil,Flowers.KEY:Flowers,Garden.KEY:Garden,Cases.KEY:Cases,Receipt.KEY:Receipt}

static func valid(key,value,s):
 if not BOOKS.has(key) or not BOOKS[key].valid(value,s):return false
 return key!=Garden.KEY or not value.trial

# Publish the checkpoint and its cash movement together. Keep existing references
# to other activities intact, including a Lights desk already on the return stack.
static func commit(g,key,value,delta=0):
 var sim=g.sim
 if not is_same(g.s,sim.s) or sim.source=="blocked" or sim.choosing or not sim.is_solo():return false
 if not delta is int or (delta!=0 and key!=Receipt.KEY) or sim.s.cash+delta<0:return false
 if not valid(key,value,sim.s):return false
 var ext=sim.s.extensions
 var existed=ext.has("lights")
 var town=ext.get_or_add("lights",{})
 var old=town.duplicate()
 var dirty=sim.dirty
 var cash=sim.s.cash
 town[key]=value.duplicate(true)
 sim.s.cash+=delta
 if sim.valid(sim.s):
  sim.dirty=true
  sim.save()
  if not sim.local or sim.saved:return true
 town.assign(old)
 if not existed:ext.erase("lights")
 sim.s.cash=cash
 sim.dirty=dirty
 return false

extends RefCounted

# The same feature can contribute dialogue at more than one location.
func register(venues):
 venues.add_greeting("home","meals.ready",at_home)
 venues.add_greeting("market","meals.shopping",at_market)

func at_home(game):
 if game.sim.tasks.missing().is_empty():
  if not game.sim.has_child():return ["The kitchen is ready for you!","Kitchen · ready"]
  return ["Ruby's waiting in the kitchen!","Ruby's · waiting · kitchen"]
 return []

func at_market(game):
 if not game.s.cart.is_empty():
  return ["Ready to check out?","Your cart has "+str(game.s.cart.size())+" items. Check out?"]
 if game.s.food.is_empty():return []
 var need=game.sim.tasks.missing()
 if need.is_empty():return ["You've got everything!","You've · got · everything"]
 var item=game.sim.tasks.GOODS[need[0]]
 return ["Still looking for "+item[3]+"?","Still looking for "+item[1]+"?"]

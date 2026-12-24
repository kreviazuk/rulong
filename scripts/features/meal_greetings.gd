extends RefCounted

# The same feature can contribute dialogue at more than one location.
func register(venues):
 venues.add_greeting("home","meals.ready",at_home)
 venues.add_greeting("market","meals.shopping",at_market)

func at_home(game):
 if game.sim.tasks.missing().is_empty():
  if not game.sim.has_child():return ["The kitchen is ready for you!","食材齐了，可以去厨房做饭了！"]
  return ["Ruby's waiting in the kitchen!","食材齐了，Ruby 在厨房等你！"]
 return []

func at_market(game):
 if not game.s.cart.is_empty():
  return ["Ready to check out?","购物车里有 "+str(game.s.cart.size())+" 件商品，结账吗？"]
 if game.s.food.is_empty():return []
 var need=game.sim.tasks.missing()
 if need.is_empty():return ["You've got everything!","可以回公寓做饭了！"]
 var item=game.sim.tasks.GOODS[need[0]]
 return ["Still looking for "+item[3]+"?","还在找"+item[1]+"吗？"]

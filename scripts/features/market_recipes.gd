extends RefCounted

const Catalog=preload("res://scripts/features/market_catalog.gd")

# Each dish uses one unit of each ingredient. Keep the shared kitchen's
# rotating menu, preparation progress and rewards independent of home meals.
const RECIPES=[
 {"en":"Steak and potatoes","zh":"Steak & potatoes","items":["steak","potato","salt"],"energy":48,
  "line":"Season the steak with salt and serve it with roast potatoes.","cn":"Salt steak. Add roast potatoes."},
 {"en":"Chicken and broccoli","zh":"Chicken stir-fry","items":["chicken","broccoli","olive_oil"],"energy":42,
  "line":"Stir-fry the chicken and broccoli in olive oil.","cn":"Stir-fry chicken and broccoli in olive oil."},
 {"en":"Beef and eggplant","zh":"Braised eggplant","items":["beef","eggplant","soy_sauce"],"energy":39,
  "line":"Brown the beef and simmer it with eggplant and soy sauce.","cn":"Brown beef. Add eggplant and soy sauce."},
 {"en":"Bacon butter corn","zh":"Bacon corn","items":["bacon","butter","corn"],"energy":33,
  "line":"Sauté the corn in butter and sprinkle crispy bacon on top.","cn":"Top buttered corn with crisp bacon."},
 {"en":"Bell pepper pizza","zh":"Pepper pizza","items":["pizza","pepper","cheese"],"energy":44,
  "line":"Top the pizza with sliced peppers and cheese, then bake it.","cn":"Bake pizza with peppers and cheese."},
 {"en":"Sausage sandwich","zh":"Sausage baguette","items":["sausages","baguette","mustard"],"energy":38,
  "line":"Fill a warm baguette with grilled sausages and mustard.","cn":"Fill a warm baguette with sausage and mustard."},
 {"en":"Shrimp fried rice","zh":"Shrimp fried rice","items":["shrimp","rice","peas"],"energy":45,
  "line":"Stir-fry the cooked rice with shrimp and peas.","cn":"Fry rice, shrimp and peas together."},
 {"en":"Fish and chips","zh":"Fish & chips","items":["fish","fries","ketchup"],"energy":42,
  "line":"Fry the fish and serve it with fries and ketchup.","cn":"Serve fried fish with fries and ketchup."},
 {"en":"Honey mustard nuggets","zh":"Honey mustard bites","items":["nuggets","honey","mustard"],"energy":34,
  "line":"Mix honey and mustard for a dip to go with baked nuggets.","cn":"Dip baked chicken in honey mustard."},
 {"en":"Dumpling platter","zh":"Dumplings & cucumber","items":["dumplings","cucumber","soy_sauce"],"energy":36,
  "line":"Serve boiled dumplings with sliced cucumber and soy sauce.","cn":"Serve with cucumber and soy sauce."},
 {"en":"Strawberry waffles","zh":"Berry waffles","items":["waffles","jam","strawberries"],"energy":32,
  "line":"Spread jam on toasted waffles and add fresh strawberries.","cn":"Top warm waffles with jam and strawberries."},
 {"en":"Tomato salmon pasta","zh":"Salmon pasta","items":["pasta","tomato","salmon"],"energy":46,
  "line":"Toss the pasta with diced tomato and flaked cooked salmon.","cn":"Mix pasta, tomato and cooked salmon."},
 {"en":"Breakfast crepes","zh":"Breakfast crêpes","items":["flour","eggs","milk"],"energy":33,
  "line":"Whisk flour, eggs and milk together and cook thin crepes.","cn":"Mix flour, milk and eggs. Cook in thin layers."},
 {"en":"Banana oatmeal","zh":"Banana oats","items":["banana","oats","sugar"],"energy":28,
  "line":"Stir mashed banana and a little sugar into hot oatmeal.","cn":"Stir banana and sugar into hot oats."},
 {"en":"Egg drop noodles","zh":"Egg drop noodles","items":["noodles","eggs","corn"],"energy":32,
  "line":"Simmer the noodles with corn and stir in a beaten egg.","cn":"Cook noodles and corn. Stir in beaten egg."},
 {"en":"Tuna melt","zh":"Tuna melt","items":["bread","tuna","cheese"],"energy":37,
  "line":"Top the bread with tuna and cheese and toast until golden.","cn":"Toast bread topped with tuna and cheese."}
]

static func choices(g,id)->Array:
 var ready=[]
 var later=[]
 for i in RECIPES.size():
  if id not in RECIPES[i].items:continue
  if missing(g,i).is_empty():ready.append(i)
  else:later.append(i)
 return ready+later

static func missing(g,index)->Array:
 var need=[]
 if index not in range(RECIPES.size()):return need
 var bag=g.s.extensions.get(Catalog.KEY,{}).get("bag",{})
 for id in RECIPES[index].items:
  if Catalog.owned(g.s,id)<1 or (not bag.has(id) and not g.sim.tasks.can_return(id)):
   need.append(id)
 return need

static func cook(g,index)->String:
 if index not in range(RECIPES.size()):return "Pick a dish first"
 if g.room!=1:return "Cook at home"
 if g.Life.Daily.full(g.sim):return "Energy full. Save for later."
 # Recheck the entire recipe before deducting anything. A duplicate in the
 # shopping bag is usable even when the shared kitchen has reserved its copy.
 var need=missing(g,index)
 if not need.is_empty():
  var name=Catalog.item(need[0]).zh
  if need[0] in g.s.food:return name+" · Kitchen reserved"
  return "Need "+name
 var bag=g.s.extensions.get(Catalog.KEY,{}).get("bag",{})
 var dish=RECIPES[index]
 for id in dish.items:
  if bag.has(id):Catalog._deduct(bag,id)
  else:g.s.food.erase(id)
 var gain=mini(dish.energy,100-g.s.energy)
 g.sim.advance(15,-gain)
 g.Life.Daily.benefit(g.sim,{"hunger":52,"fun":6},"cooking")
 g.sim.event("I made "+dish.en.to_lower()+" at home.")
 g.sim.save()
 if gain==0:return dish.zh+"  ·  Fullness %d"%g.Life.Daily.value(g.s,"hunger")
 return dish.zh+"  ·  Energy +%d"%gain

extends RefCounted

const Catalog=preload("res://scripts/features/market_catalog.gd")

# Each dish uses one unit of each ingredient. Keep the shared kitchen's
# rotating menu, preparation progress and rewards independent of home meals.
const RECIPES=[
 {"en":"Steak and potatoes","zh":"牛排配土豆","items":["steak","potato","salt"],"energy":48,
  "line":"Season the steak with salt and serve it with roast potatoes.","cn":"用盐给牛排调味，配上烤土豆。"},
 {"en":"Chicken and broccoli","zh":"西兰花炒鸡肉","items":["chicken","broccoli","olive_oil"],"energy":42,
  "line":"Stir-fry the chicken and broccoli in olive oil.","cn":"用橄榄油翻炒鸡肉和西兰花。"},
 {"en":"Beef and eggplant","zh":"肉末烧茄子","items":["beef","eggplant","soy_sauce"],"energy":39,
  "line":"Brown the beef and simmer it with eggplant and soy sauce.","cn":"炒香牛肉末，加入茄子和酱油焖煮。"},
 {"en":"Bacon butter corn","zh":"培根黄油玉米","items":["bacon","butter","corn"],"energy":33,
  "line":"Sauté the corn in butter and sprinkle crispy bacon on top.","cn":"用黄油炒玉米，撒上酥脆的培根。"},
 {"en":"Bell pepper pizza","zh":"彩椒芝士披萨","items":["pizza","pepper","cheese"],"energy":44,
  "line":"Top the pizza with sliced peppers and cheese, then bake it.","cn":"在披萨上铺好彩椒片和奶酪，放入烤箱烤。"},
 {"en":"Sausage sandwich","zh":"芥末香肠法棍","items":["sausages","baguette","mustard"],"energy":38,
  "line":"Fill a warm baguette with grilled sausages and mustard.","cn":"在热法棍里夹入烤香肠，挤上芥末酱。"},
 {"en":"Shrimp fried rice","zh":"虾仁青豆炒饭","items":["shrimp","rice","peas"],"energy":45,
  "line":"Stir-fry the cooked rice with shrimp and peas.","cn":"将煮好的米饭与虾仁、青豆一起翻炒。"},
 {"en":"Fish and chips","zh":"炸鱼薯条","items":["fish","fries","ketchup"],"energy":42,
  "line":"Fry the fish and serve it with fries and ketchup.","cn":"把鱼炸好，配上薯条和番茄酱。"},
 {"en":"Honey mustard nuggets","zh":"蜂蜜芥末鸡块","items":["nuggets","honey","mustard"],"energy":34,
  "line":"Mix honey and mustard for a dip to go with baked nuggets.","cn":"用蜂蜜和芥末酱调成蘸汁，配烤鸡块。"},
 {"en":"Dumpling platter","zh":"水饺配黄瓜","items":["dumplings","cucumber","soy_sauce"],"energy":36,
  "line":"Serve boiled dumplings with sliced cucumber and soy sauce.","cn":"把煮好的水饺装盘，配上黄瓜片和酱油。"},
 {"en":"Strawberry waffles","zh":"草莓华夫饼","items":["waffles","jam","strawberries"],"energy":32,
  "line":"Spread jam on toasted waffles and add fresh strawberries.","cn":"在烤热的华夫饼上涂果酱，放上新鲜草莓。"},
 {"en":"Tomato salmon pasta","zh":"番茄三文鱼意面","items":["pasta","tomato","salmon"],"energy":46,
  "line":"Toss the pasta with diced tomato and flaked cooked salmon.","cn":"将意面与番茄丁、熟三文鱼片拌匀。"},
 {"en":"Breakfast crepes","zh":"早餐薄饼","items":["flour","eggs","milk"],"energy":33,
  "line":"Whisk flour, eggs and milk together and cook thin crepes.","cn":"把面粉、鸡蛋和牛奶搅匀，摊成薄饼。"},
 {"en":"Banana oatmeal","zh":"香蕉燕麦粥","items":["banana","oats","sugar"],"energy":28,
  "line":"Stir mashed banana and a little sugar into hot oatmeal.","cn":"在热燕麦粥里拌入香蕉泥和少许糖。"},
 {"en":"Egg drop noodles","zh":"玉米蛋花面","items":["noodles","eggs","corn"],"energy":32,
  "line":"Simmer the noodles with corn and stir in a beaten egg.","cn":"面条和玉米一起煮，再淋入打散的蛋液。"},
 {"en":"Tuna melt","zh":"金枪鱼芝士吐司","items":["bread","tuna","cheese"],"energy":37,
  "line":"Top the bread with tuna and cheese and toast until golden.","cn":"在面包上铺金枪鱼和奶酪，烤到表面金黄。"}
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
 if index not in range(RECIPES.size()):return "请先选一道菜"
 if g.room!=1:return "请回公寓厨房做饭"
 if g.Life.Daily.full(g.sim):return "体力已满，留到下次吧"
 # Recheck the entire recipe before deducting anything. A duplicate in the
 # shopping bag is usable even when the shared kitchen has reserved its copy.
 var need=missing(g,index)
 if not need.is_empty():
  var name=Catalog.item(need[0]).zh
  if need[0] in g.s.food:return name+"已留给共享厨房"
  return "还缺"+name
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
 if gain==0:return dish.zh+"  ·  饱腹 %d"%g.Life.Daily.value(g.s,"hunger")
 return dish.zh+"  ·  体力 +%d"%gain

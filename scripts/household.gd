extends RefCounted

# All IDs stored in a save are stable product keys, independent of shelf order.
const GOODS={
 "eggs":["Eggs","鸡蛋",4,"some eggs"],"milk":["Milk","牛奶",3,"some milk"],
 "cheese":["Cheese","奶酪",5,"some cheese"],"butter":["Butter","黄油",4,"some butter"],
 "yogurt":["Yogurt","酸奶",3,"some yogurt"],"apple":["Apple","苹果",2,"an apple"],
 "banana":["Banana","香蕉",2,"a banana"],"orange":["Orange","橙子",2,"an orange"],
 "tomato":["Tomato","番茄",2,"a tomato"],"potato":["Potato","土豆",2,"a potato"],
 "carrot":["Carrot","胡萝卜",2,"a carrot"],"chicken":["Chicken","鸡肉",6,"some chicken"],
 "fish":["Fish","鱼",7,"some fish"],"rice":["Rice","大米",4,"some rice"],
 "pasta":["Pasta","意面",4,"some pasta"],"bread":["Bread","面包",3,"a loaf of bread"],
 "juice":["Orange juice","橙汁",3,"some orange juice"],"water":["Water","水",1,"a bottle of water"]}
const AISLES=[
 ["Dairy & Eggs","乳品蛋类",["milk","cheese","eggs","butter","yogurt"]],
 ["Produce","新鲜果蔬",["carrot","apple","orange","tomato","potato","banana"]],
 ["Bread & Drinks","面包饮品",["water","juice","bread"]],
 ["Meat & Staples","肉类及主食",["rice","chicken","pasta","fish"]]]
# Dish, Chinese title, shopping list, prep instructions, cook/finish, child, reply.
const MENUS=[
 ["French toast","法式吐司",["eggs","milk","bread"],"Dip the bread in the egg and milk mixture.","把面包浸入牛奶蛋液。","Fry the toast until golden on both sides.","把吐司两面煎至金黄。","Can I have a slice, please?","可以给我一片吗？","Of course. Here's a slice for you."],
 ["Chicken pasta","番茄鸡肉意面",["chicken","tomato","pasta"],"Dice the tomato on the board.","在砧板上把番茄切丁。","Cook the chicken through and add the pasta.","把鸡肉煮熟，再放入意面。","Can I help set the table?","我能帮忙摆餐具吗？","Sure! Please bring two forks."],
 ["Fruit bowl","水果酸奶碗",["apple","banana","yogurt"],"Cut the apple and banana into small pieces.","把苹果和香蕉切成小块。","Spoon the yogurt over the fruit at the table.","在餐桌上把酸奶浇到水果上。","May I have some more fruit?","能再给我一些水果吗？","Sure. There's some apple left."],
 ["Fish and potatoes","黄油土豆煎鱼",["fish","butter","potato"],"Cut the potato into thin slices.","把土豆切成薄片。","Cook the fish and potatoes in butter.","用黄油煎熟鱼和土豆。","Can you check for bones?","能帮我看看有没有鱼刺吗？","Of course. I'll check your piece."],
 ["Carrot congee","胡萝卜粥",["carrot","rice","water"],"Peel the carrot and chop it finely.","胡萝卜去皮后切碎。","Simmer the rice and carrot in water.","加水，小火熬煮米和胡萝卜。","Is it too hot to eat?","现在吃会不会太烫了？","Let's let it cool for a minute."],
 ["Cheese toast","番茄奶酪吐司",["bread","cheese","tomato"],"Slice the tomato and grate the cheese.","把番茄切片，刨一些奶酪。","Toast the bread until the cheese melts.","烤到面包上的奶酪融化。","Could you cut mine in half?","可以帮我把吐司对半切吗？","Sure. Here are your two halves."],
 ["Fruit punch","鲜果特饮",["orange","apple","juice"],"Slice the orange and dice the apple.","橙子切片，苹果切丁。","Mix the fruit and juice at the table.","在餐桌上把水果和橙汁混合。","Can we share this with a friend?","可以和朋友一起分享吗？","Yes! Let's get another glass."]]
const KITCHEN=[["Fridge","冰箱"],["Cutting board","砧板"],["Stove","灶台"],["Table","餐桌"],["Sink","水池"],["Ruby","露比"]]
# Frozen v0.2 save mapping. This is historical data, never extend it with new jobs.
# Each row lists the jobs in their original order and the original spot sequence.
const LEGACY_JOBS={
 "0":[["cafe.birthday","02"],["cafe.muffin","201"],["cafe.receipt","12"]],
 "3":[["inn.early_checkin","12"],["inn.luggage","012"],["inn.postcard","20"]],
 "4":[["bakery.picnic","201"],["bakery.gift_box","01"],["bakery.restock","12"]],
 "5":[["clinic.waiting_room","120"],["clinic.teddy","20"],["clinic.next_visit","01"]],
 "6":[["school.illustration","10"],["school.storybook","20"],["school.tidy_up","012"]],
 "7":[["garage.bell","21"],["garage.keys","10"],["garage.tools","021"]],
 "8":[["bank.vault","01"],["bank.visitors","210"],["bank.umbrella","12"]],
 "9":[["library.mystery","01"],["library.book_return","21"],["library.dinosaurs","102"]],
 "10":[["florist.teacher","01"],["florist.window","21"],["florist.photos","120"]],
 "11":[["diner.syrup","12"],["diner.tea","021"],["diner.reservation","20"]],
 "12":[["post.birthday","01"],["post.gift","21"],["post.pickup_slips","10"]],
 "13":[["museum.gold","201"],["museum.tail","01"],["museum.riddle","12"]],
 "14":[["station.beach","012"],["station.lost_bag","21"],["station.transfer","10"]]}
var s
var jobs
var family=true
func _init(state):
 s=state
 jobs=JSON.parse_string(FileAccess.get_file_as_string("res://data/errands.json"))
 s.merge({"food":[],"cart":[],"dishes":0,"prep":0,"local_jobs":{},"waypoint":{},"job_progress":{},"shop_started":false})
# Dialogue can change with the household without changing a task's ID, steps or rewards.
func configure(has_child):
 if family==has_child:return
 family=has_child
 if family:
  jobs=JSON.parse_string(FileAccess.get_file_as_string("res://data/errands.json"))
  return
 for task in jobs["0"].jobs:
  if task.id=="cafe.birthday":
   task.steps[1][3]="It's a birthday surprise for our guest!"
   task.end="I surprised a guest with a birthday treat."
 for task in jobs["5"].jobs:
  if task.id=="clinic.teddy":
   task.steps[0][1]="Look for a lost teddy bear in the waiting area."
   task.steps[0][2]="在候诊区找找丢失的小熊。"
   task.steps[1][1]="Bring it to Chloe by the exam bed."
   task.steps[1][2]="把小熊交给检查床旁的克洛伊。"
   task.end="I found a lost teddy bear at the clinic."
func valid(r):
 for k in ["cart","food"]:
  var items=r.get(k,[])
  if not (items is Array) or items.size()>(6 if k=="cart" else GOODS.size()):return false
  var seen={}
  for item in items:
   if not item is String or not GOODS.has(item) or seen.has(item):return false
   seen[item]=true
 for item in r.get("cart",[]):
  if item in r.get("food",[]):return false
 for k in ["prep","dishes"]:
  var num=r.get(k,0)
  if not (num is int or num is float) or num<0 or int(num)!=num or (k=="prep" and num>6):return false
 if int(r.get("prep",0)) in [1,2]:
  for item in MENUS[int(r.get("dishes",0))%MENUS.size()][2]:
   if item not in r.get("food",[]):return false
 return _valid_jobs(r)

func _natural(n):
 return (n is int or n is float) and n>=0 and int(n)==n

func _valid_jobs(r):
 var progress=r.get("job_progress",{})
 var totals=r.get("local_jobs",{})
 var waypoints=r.get("waypoint",{})
 if not (progress is Dictionary and totals is Dictionary and waypoints is Dictionary):return false
 for store in [totals,waypoints]:
  for key in store:
   if not _natural(store[key]) or not (LEGACY_JOBS.has(key) or progress.has(key)):return false
 # Check against the original route, not the length of a replacement task.
 for key in waypoints:
  if not progress.has(key):
   var old=LEGACY_JOBS[key]
   var n=int(totals.get(key,0))
   if waypoints[key]>=old[n%old.size()][1].length():return false
 for key in progress:
  var p=progress[key]
  if not (key is String and key.is_valid_int() and p is Dictionary):return false
  if not (p.get("finished") is Array and p.get("history") is Array):return false
  if not (p.get("last") is String and p.get("active") is String):return false
  if p.history.size()!=int(waypoints.get(key,0)) or p.history.is_empty()!=p.active.is_empty():return false
  if p.finished.size()>int(totals.get(key,0)):return false
  if p.finished.is_empty():
   if p.last!="" or totals.get(key,0)>0:return false
  elif p.last not in p.finished:return false
  var seen={}
  for id in p.finished:
   if not id is String or id.is_empty() or seen.has(id):return false
   seen[id]=true
  for target in p.history:
   if not _natural(target):return false
 return true

func menu():return MENUS[s.dishes%MENUS.size()]
func missing(with_cart=false):
 var need=[]
 if s.prep>=3:return need
 for item in menu()[2]:
  if item not in s.food and (not with_cart or item not in s.cart):need.append(item)
 return need
func need_text(need):
 var parts=[]
 for item in need:parts.append(GOODS[item][3])
 if parts.size()<=1:return "".join(parts)
 var last=parts.pop_back()
 return ", ".join(parts)+" and "+last
func aisle_for(item):
 for i in AISLES.size():
  if item in AISLES[i][2]:return i
 return -1
func total():
 var cost=0
 for item in s.cart:cost+=GOODS[item][2]
 return cost
func take(item):
 if not GOODS.has(item) or item in s.cart or item in s.food or s.cart.size()>=6:return false
 s.cart.append(item)
 return true
func checkout(sim,bank):
 var amount=total()
 if amount==0:return false
 if bank:
  if s.bank<amount:return false
  s.bank-=amount
 elif not sim.pay(amount):return false
 s.food.append_array(s.cart)
 s.cart.clear()
 sim.advance(12)
 sim.event("I paid for my groceries at the checkout.")
 sim.save()
 return true
func can_return(item):return item in s.food and not (s.prep in [1,2] and item in menu()[2])
func return_item(sim,item):
 if not can_return(item):return false
 s.food.erase(item)
 sim.Market.refill(s,item)
 s.cash+=GOODS[item][2]
 sim.save()
 return true
func cold_dish():return s.dishes%MENUS.size() in [2,6]
func target():return [0,0,1,3 if cold_dish() else 2,3,5 if family else 3,4][s.prep]
func kitchen_line():
 var dish=menu()
 if not family:
  match s.prep:
   0:return ["Open the fridge to start making "+dish[0].to_lower()+".","打开冰箱，准备做"+dish[1]+"。"]
   5:return ["Sit down at the table and enjoy your meal.","在餐桌旁坐下，尝尝自己的手艺吧。"]
   6:return ["Wash the dishes in the sink.","去水池里洗碗。"]
 return [
  ["Open the fridge. Let's make "+dish[0].to_lower()+"!","打开冰箱，一起做"+dish[1]+"！"],
  ["Take out "+need_text(dish[2])+".","拿出"+"、".join(dish[2].map(func(item):return GOODS[item][1]))+"。"],
  [dish[3],dish[4]],[dish[5],dish[6]],["Bring the dish to the table, please.","请把做好的餐点端到桌上。"],
  [dish[7],dish[8]],["Let's wash the dishes in the sink.","一起到水池洗碗吧。"]][s.prep]
func cook_step(sim,spot):
 if spot!=target() or not missing().is_empty():return false
 if s.prep==2:
  for item in menu()[2]:
   s.food.erase(item)
   sim.Market.refill(s,item)
 if s.prep==6:
  var dish=menu()[0].to_lower()
  sim.event("Ruby and I made "+dish+" together." if family else "I made "+dish+" in the shared kitchen.")
  s.prep=0
  s.dishes+=1
  s.shop_started=false
  s.xp+=30
  if family:sim.reward(16,5)
  sim.reward(3,1)
  sim.advance(8,-40)
  sim.Daily.benefit(sim,{"hunger":52,"fun":10},"cooking",2)
 else:
  sim.advance([2,2,8,12,2,6][s.prep])
  s.prep+=1
  if s.prep==4 and cold_dish():s.prep=5
 sim.save()
 return true
# local_jobs still counts all plays. First-clear rewards instead follow permanent IDs.
func done(i):return int(s.local_jobs.get(str(i),0))
func count_for(i):return jobs[str(i)].jobs.size() if jobs.has(str(i)) else 0
func total_jobs():
 var total=0
 for room in jobs.values():total+=room.jobs.size()
 return total

func _progress(i):
 var key=str(i)
 if s.job_progress.has(key):return s.job_progress[key]
 # Decode the old ordinal only when this venue is used. Commit on a successful action.
 var p={"finished":[],"last":"","active":"","history":[]}
 var old=LEGACY_JOBS.get(key,[])
 if old.is_empty():return p
 var n=done(i)
 for j in mini(n,old.size()):p.finished.append(old[j][0])
 if n>0:p.last=old[(n-1)%old.size()][0]
 var waypoint=int(s.waypoint.get(key,0))
 if waypoint>0:
  var prior=old[n%old.size()]
  p.active=prior[0]
  for j in waypoint:p.history.append(int(prior[1][j]))
 return p

func cleared(i):
 if count_for(i)==0:return 0
 var finished=_progress(i).finished
 var result=0
 for task in jobs[str(i)].jobs:
  if task.id in finished:result+=1
 return result

func completed():
 var total=0
 for key in jobs:total+=cleared(key)
 return total

func job(i):
 if count_for(i)==0:return {}
 var options=jobs[str(i)].jobs
 var p=_progress(i)
 var next_index=0
 var new_task=null
 for index in options.size():
  var task=options[index]
  if task.id==p.active:return task
  if new_task==null and task.id not in p.finished:new_task=task
  if task.id==p.last:next_index=(index+1)%options.size()
 # Finish a started replay first, then offer unplayed content ahead of the next replay.
 return new_task if new_task!=null else options[next_index]

func first_time(i):
 return count_for(i)>0 and job(i).id not in _progress(i).finished

func stage(i):
 var p=_progress(i)
 if p.active.is_empty():return 0
 var task=job(i)
 if task.is_empty() or task.id!=p.active:return 0
 # Only resume a shared prefix. A shortened route still needs a real final tap.
 var prefix=0
 for j in mini(p.history.size(),task.steps.size()-1):
  if int(task.steps[j][0])!=int(p.history[j]):break
  prefix+=1
 return prefix

func held_model(i):
 var step=stage(i)
 if step==0:return ""
 var carry=job(i).get("carry",[])
 return carry[step-1] if step<=carry.size() else ""

func task_step(sim,i,spot):
 var task=job(i)
 if task.is_empty():return false
 var step=stage(i)
 if int(task.steps[step][0])!=spot:return false
 var key=str(i)
 var p=_progress(i)
 s.job_progress[key]=p
 sim.advance(3)
 if step+1==task.steps.size():
  s.waypoint.erase(key)
  s.local_jobs[key]=done(i)+1
  p.active=""
  p.last=task.id
  p.history.clear()
  sim.event(task.end)
  if task.id not in p.finished:
   p.finished.append(task.id)
   sim.reward(i+1,3)
   s.cash+=8
   s.pay+=8
   s.xp+=15
 else:
  p.active=task.id
  p.history.resize(step)
  p.history.append(int(spot))
  s.waypoint[key]=step+1
 sim.save()
 return true

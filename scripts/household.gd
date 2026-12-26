extends RefCounted

# All IDs stored in a save are stable product keys, independent of shelf order.
const GOODS={
 "eggs":["Eggs","Eggs",4,"some eggs"],"milk":["Milk","Milk",3,"some milk"],
 "cheese":["Cheese","Cheese",5,"some cheese"],"butter":["Butter","Butter",4,"some butter"],
 "yogurt":["Yogurt","Yogurt",3,"some yogurt"],"apple":["Apple","Apple",2,"an apple"],
 "banana":["Banana","Banana",2,"a banana"],"orange":["Orange","Orange",2,"an orange"],
 "tomato":["Tomato","Tomato",2,"a tomato"],"potato":["Potato","Potato",2,"a potato"],
 "carrot":["Carrot","Carrot",2,"a carrot"],"chicken":["Chicken","Chicken",6,"some chicken"],
 "fish":["Fish","Fish",7,"some fish"],"rice":["Rice","Rice",4,"some rice"],
 "pasta":["Pasta","Pasta",4,"some pasta"],"bread":["Bread","Bread",3,"a loaf of bread"],
 "juice":["Orange juice","Orange juice",3,"some orange juice"],"water":["Water","Water",1,"a bottle of water"]}
const AISLES=[
 ["Dairy & Eggs","Dairy & eggs",["milk","cheese","eggs","butter","yogurt"]],
 ["Produce","Produce",["carrot","apple","orange","tomato","potato","banana"]],
 ["Bread & Drinks","Bread & drinks",["water","juice","bread"]],
 ["Meat & Staples","Meat & Staples",["rice","chicken","pasta","fish"]]]
# Dish, Chinese title, shopping list, prep instructions, cook/finish, child, reply.
const MENUS=[
 ["French toast","French toast",["eggs","milk","bread"],"Dip the bread in the egg and milk mixture.","Dip · bread · mixture","Fry the toast until golden on both sides.","Fry · toast · sides","Can I have a slice, please?","Slice","Of course. Here's a slice for you."],
 ["Chicken pasta","Chicken pasta",["chicken","tomato","pasta"],"Dice the tomato on the board.","Dice · tomato · board","Cook the chicken through and add the pasta.","Cook · chicken · pasta","Can I help set the table?","Help · set · table","Sure! Please bring two forks."],
 ["Fruit bowl","Fruit bowl",["apple","banana","yogurt"],"Cut the apple and banana into small pieces.","Cut · apple · pieces","Spoon the yogurt over the fruit at the table.","Spoon · yogurt · table","May I have some more fruit?","More · fruit","Sure. There's some apple left."],
 ["Fish and potatoes","Fish and potatoes",["fish","butter","potato"],"Cut the potato into thin slices.","Cut · potato · slices","Cook the fish and potatoes in butter.","Cook · fish · butter","Can you check for bones?","Check · bones","Of course. I'll check your piece."],
 ["Carrot congee","Carrot porridge",["carrot","rice","water"],"Peel the carrot and chop it finely.","Peel · carrot · finely","Simmer the rice and carrot in water.","Simmer · rice · water","Is it too hot to eat?","Too · hot · eat","Let's let it cool for a minute."],
 ["Cheese toast","Cheese toast",["bread","cheese","tomato"],"Slice the tomato and grate the cheese.","Slice · tomato · cheese","Toast the bread until the cheese melts.","Toast · bread · melts","Could you cut mine in half?","Cut · mine · half","Sure. Here are your two halves."],
 ["Fruit punch","Fruit cooler",["orange","apple","juice"],"Slice the orange and dice the apple.","Slice · orange · apple","Mix the fruit and juice at the table.","Mix · fruit · table","Can we share this with a friend?","Share · friend","Yes! Let's get another glass."]]
const KITCHEN=[["Fridge","Fridge"],["Cutting board","Cutting board"],["Stove","Stove"],["Table","Table"],["Sink","Sink"],["Ruby","Ruby"]]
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
   task.steps[0][2]="Look for the lost bear in the waiting room."
   task.steps[1][1]="Bring it to Chloe by the exam bed."
   task.steps[1][2]="Give the bear to Chloe by the exam table."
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
   0:return ["Open the fridge to start making "+dish[0].to_lower()+".","Open the fridge to make "+dish[1]+"."]
   5:return ["Sit down at the table and enjoy your meal.","Sit · down · meal"]
   6:return ["Wash the dishes in the sink.","Wash · dishes · sink"]
 return [
  ["Open the fridge. Let's make "+dish[0].to_lower()+"!","Open the fridge to cook together · "+dish[1]+"!"],
  ["Take out "+need_text(dish[2])+".","Take "+", ".join(dish[2].map(func(item):return GOODS[item][1]))+"."],
  [dish[3],dish[4]],[dish[5],dish[6]],["Bring the dish to the table, please.","Bring · dish · table"],
  [dish[7],dish[8]],["Let's wash the dishes in the sink.","Wash · dishes · sink"]][s.prep]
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

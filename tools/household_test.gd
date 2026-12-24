extends SceneTree

# Run with: godot --headless --audio-driver Dummy -s tools/household_test.gd -- --smoke
const Life = preload("res://scripts/life.gd")
var failures = 0
var checks = 0
var slot = ""
var upgrade_venue = -1

func check(condition, message):
 checks += 1
 if not condition:
  failures += 1
  printerr("FAIL ", message)

func test_errands():
 var life = Life.new(false)
 var t = life.tasks
 var s = life.s
 var count = 0
 var unique = 0
 for entry in t.jobs.values():unique += entry.jobs.size()
 check(unique > 0 and t.total_jobs() == unique and t.completed() == 0, "new town")
 # Play each job twice, including an incorrect tap before every correct one.
 for lap in 2:
  for room in t.jobs:
   var place = int(room)
   var size = t.jobs[room].jobs.size()
   check(t.count_for(place) == size, "venue job count")
   for index in size:
    s.time = 480.0
    var task = t.jobs[room].jobs[index]
    var label = task.title
    check(t.job(place) == task and t.done(place) == lap * size + index, label + " order")
    for j in task.steps.size():
     var item = int(task.steps[j][0])
     var before = s.duplicate(true)
     check(t.stage(place) == j, label + " waypoint")
     var num_spots = t.jobs[room].spots.size()
     var wrong = (item+1)%num_spots if num_spots > 1 else -1
     check(not t.task_step(life, place, wrong) and s == before, label + " wrong tap")
     check(t.task_step(life, place, item), label + " correct tap")
     check(s.time == before.time + 3, label + " clock")
     var reward = 1 if lap == 0 and j == task.steps.size()-1 else 0
     check(s.cash == before.cash + 8*reward and s.pay == before.pay + 8*reward, label + " pay")
     check(s.xp == before.xp + 15*reward and life.greet(place+1) == min(100, before.friends.get(str(place+1),0) + 3*reward), label + " xp and friendship")
     count += 1
    check(t.stage(place) == 0 and task.end in s.today, label + " journal")
  check(t.completed() == unique and s.cash == 500+8*unique and s.pay == 8*unique and s.xp == 15*unique, "unique rewards lap %d" % lap)
  check(s.done.size() == unique and s.today.size() == unique and s.waypoint.is_empty(), "unique journal")
 print("Errands: ", unique, " tasks, ", count/2, " steps and one full replay")

func test_checkout():
 var life = Life.new(false)
 var t = life.tasks
 var s = life.s
 s.shop_started = true
 var stock = []
 for n in t.AISLES.size():
  for item in t.AISLES[n][2]:
   check(t.aisle_for(item) == n and not item in stock and t.GOODS.has(item), "shelf " + item)
   stock.append(item)
 check(stock.size() == 18 and t.GOODS.size() == 18 and t.aisle_for("unknown") == -1, "all groceries")
 check(not t.take("unknown") and not t.checkout(life, false), "invalid product / empty cart")
 for key in ["milk","eggs","bread","apple","water","rice"]:
  check(t.take(key), "add " + key)
 check(not t.take("juice") and s.cart.size() == 6, "cart limit")
 s.cart.clear()
 check(t.take("milk") and not t.take("milk") and t.total() == 3, "unique cart")
 check(t.missing(true) == ["eggs","bread"] and t.missing() == ["eggs","milk","bread"], "unpaid milk")
 for card in [false,true]:
  s.cash = 20 if card else 2
  s.bank = 2 if card else 20
  var before = s.duplicate(true)
  check(not t.checkout(life,card) and s == before, "insufficient selected balance")
 var kai = life.greet(3)
 s.bank = 3
 check(t.checkout(life,true) and s.cash == 20 and s.bank == 0 and s.cart.is_empty(), "exact debit payment")
 check(not t.take("milk") and not t.checkout(life,true), "no repeat payment")
 check(t.missing() == ["eggs","bread"] and life.quest()[0] == 2, "partial purchase")
 check(not t.cook_step(life,0) and s.prep == 0 and s.food == ["milk"], "cannot cook incomplete list")
 check(t.return_item(life,"milk") and s.cash+s.bank == 23 and s.food.is_empty(), "full refund")
 check(not t.return_item(life,"milk") and s.cash+s.bank == 23, "no repeat refund")
 check(t.take("apple") and t.checkout(life,false) and t.return_item(life,"apple") and s.cash == 23, "cash refund")
 check(life.greet(3) == kai, "no friendship gain by buying and refunding")

func test_meals():
 var life = Life.new(false)
 var t = life.tasks
 var s = life.s
 check(t.MENUS.size() == 7, "menu size")
 for i in 7:
  var dish = t.MENUS[i]
  var label = dish[0]
  var amount = 0
  s.shop_started = true
  s.energy = 34
  check(t.menu() == dish and t.missing() == dish[2] and dish[2].size() == 3, label + " list")
  for key in dish[2]:
   amount += t.GOODS[key][2]
   check(t.take(key), label + " add " + key)
  check(t.total() == amount and t.missing(true).is_empty() and not t.cook_step(life,0), label + " unpaid")
  var old_cash = s.cash
  check(t.checkout(life,false) and s.cash == old_cash-amount and life.quest()[0] == 1, label + " purchased")
  var cold = i in [2,6]
  var route = [0,0,1,3,5,4] if cold else [0,0,1,2,3,5,4]
  for spot in route:
   var before = s.duplicate(true)
   check(t.target() == spot and not t.kitchen_line()[0].is_empty(), label + " instruction")
   check(not t.cook_step(life,(spot+1)%6) and before == s, label + " wrong object")
   if s.prep in [1,2]:
    check(not t.return_item(life,dish[2][0]) and before == s, label + " reserved")
   check(t.cook_step(life,spot), label + " cook")
   check(s.food == (dish[2] if before.prep < 2 else []), label + " ingredients")
  check(s.dishes == i+1 and s.prep == 0 and not s.shop_started and s.energy == 74, label + " complete")
  check(life.greet(3) == i+1, label + " shopkeeper reward")
  check(s.xp == 30*(i+1) and life.greet(16) == 5*(i+1), label + " family reward")
  check(not t.cook_step(life,4) and s.dishes == i+1, label + " no double completion")
 check(t.menu() == t.MENUS[0], "cycle menu")
 print("Kitchen: all seven meals, including two cold dishes")

func reopen():
 # The only load path is the unique, prechecked scratch slot.
 var restored = Life.new(true,slot)
 check(restored.path == slot and not restored.fallback, "primary scratch save reopened")
 if upgrade_venue >= 0:
  restored.tasks.jobs[str(upgrade_venue)].jobs = [upgrade_task()]
 return restored

func upgrade_task():
 # Independent fixture so a catalog of only one-step jobs can still test resume.
 return {"id":"test.checkpoint","title":"测试","end":"I made a delivery.","steps":[
  [0,"Pick up the bag.","取包。","Ready!"],
  [1,"Find the desk.","找柜台。","Right here!"],
  [0,"Put the bag back.","放回包。","Thanks!"]]}

func test_upgrade():
 var old = Life.new(false)
 var record = old.s.duplicate(true)
 for key in ["food","cart","dishes","prep","local_jobs","waypoint","shop_started","job_progress"]:
  record.erase(key)
 record.cash = 131
 record.bank = 90
 record.employed = true
 record.rent = 7
 record.book = {"2-4":1}
 record.talk = 1
 record.bike = true
 record.meals = 2
 var file = FileAccess.open(slot, FileAccess.WRITE)
 if file == null:
  check(false, "cannot create scratch save")
  return
 file.store_string(JSON.stringify({"version":1,"state":record}))
 file.close()
 var life = reopen()
 check(life.s.cash == 131 and life.s.bank == 90 and life.s.employed and life.housed(), "legacy economy")
 check(life.s.book.has("2-4") and life.s.talk == 1 and life.s.bike and life.s.meals == 2, "legacy progress")
 check(life.tasks.completed() == 0 and life.s.cart.is_empty() and life.s.food.is_empty() and life.s.prep == 0, "legacy defaults")
 var place = int(life.tasks.jobs.keys()[0])
 upgrade_venue = place
 life.tasks.jobs[str(place)].jobs = [upgrade_task()]
 var task = life.tasks.job(place)
 life.s.shop_started = true
 check(life.tasks.take("eggs") and life.tasks.task_step(life,place,int(task.steps[0][0])), "start two activities")
 life = reopen()
 check(life.tasks.stage(place) == 1 and life.s.cart == ["eggs"] and life.s.shop_started, "restore cart and waypoint")
 for j in range(1,task.steps.size()):
  check(life.tasks.task_step(life,place,int(task.steps[j][0])), "resume errand")
 for key in ["milk","bread","water"]:
  check(life.tasks.take(key), "resume shopping")
 check(life.tasks.checkout(life,false) and life.s.cash == 128, "charge once after reload")
 for spot in [0,0,1,2,3,5,4]:
  life = reopen()
  if life.s.prep in [1,2]:
   check(not life.tasks.can_return("milk") and life.tasks.can_return("water"), "saved ingredient reservation")
  check(life.tasks.cook_step(life,spot) and life.saved, "resume kitchen step")
 life = reopen()
 check(life.s.food == ["water"] and life.s.dishes == 1 and life.s.cash == 128, "preserve unused food")
 check(life.tasks.done(place) == 1 and life.tasks.completed() == 1 and life.s.xp == 45, "persist rewards")
 var damaged = life.s.duplicate(true)
 damaged.cart = ["water"]
 check(not life.valid(damaged), "reject duplicate stock")
 damaged.cart = []
 damaged.waypoint = {str(place):999}
 check(not life.valid(damaged), "reject invalid waypoint")
 damaged.waypoint.clear()
 damaged.prep = 1
 # Godot JSON decodes numbers as floats, even for integer step indices.
 life.save()
 file = FileAccess.open(slot, FileAccess.WRITE)
 if file == null:
  check(false, "cannot write malformed scratch save")
  return
 file.store_string(JSON.stringify({"version":1,"state":damaged}))
 file.close()
 var recovered = Life.new(true,slot)
 check(recovered.fallback and recovered.s.prep == 0 and recovered.s.dishes == 1, "reject missing reserved ingredients and restore backup")
 check(recovered.s.food == ["water"] and recovered.s.cash == 128 and recovered.tasks.done(place) == 1, "restore backup without losing progress")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 slot = "user://household-qa-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
 var suffixes = ["",".bak",".writing"]
 for suffix in suffixes:
  if FileAccess.file_exists(slot+suffix):
   printerr("Scratch slot collision")
   quit(2)
   return
 test_errands()
 test_checkout()
 test_meals()
 test_upgrade()
 var dir = DirAccess.open("user://")
 for suffix in suffixes:
  if FileAccess.file_exists(slot+suffix):
   check(dir.remove(slot+suffix) == OK and not FileAccess.file_exists(slot+suffix), "scratch cleanup")
 print("Household tests: ", checks, " checks, failures=", failures)
 quit(1 if failures else 0)

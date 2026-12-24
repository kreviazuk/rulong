extends RefCounted

# Stable indices are shared by the little archipelago, the floor plans and the
# journey map. A deed records the highest attained tier, never a spendable sum.
const Plan=preload("res://scripts/features/decor_layout.gd")
const GOALS=[50,100,300,500,1000,3000,5000]
const NAMES=["海盐客厅","阳光花园","海景别墅","落日餐厅","新城区","海外旅行","私人岛屿"]
const INTRO=[
 ["Can we put a piano in our living room?","咱们可以在客厅摆一架钢琴吗？"],
 ["What would you like to grow in our garden?","你想在花园里种什么？"],
 ["Our puppy loves playing by the sea.","我们的小狗就喜欢在海边玩。"],
 ["Shall we open a little restaurant by the bay?","我们在海湾边开家小餐厅好吗？"],
 ["What shops are there in the new district?","新城区都有哪些店？"],
 ["Have you ever been on a plane?","你坐过飞机吗？"],
 ["Imagine having an island all to ourselves!","想象一下，有一座只属于我们的小岛！"]]
const PLACES=["挑家具，给客厅换一套新配色","播种浇水，第二天就能收菜","收养小狗，陪 Ruby 在海边过夜","听客人点餐，招帮手，用自家收成加菜","逛商业街，和店员用英语交谈","登上国际航班，去远方看看","听 Ruby 的线索寻找六种贝壳"]
const ROOMS=[["bookshelf","globe","lamp"],["sofa","desk","piano"],["tank","canvas","bear"]]
const AREA=["左边","中间","右边"]
const SEEDS=[["Tomatoes","番茄"],["Carrots","胡萝卜"],["Strawberries","草莓"]]
const DISHES=[["Tomato soup","番茄汤"],["Fish and rice","鱼排饭"],["Berry tart","莓果挞"]]
const ORDERS=[
 ["Could I have the tomato soup, please?","麻烦来一份番茄汤。",0,5],
 ["I'd love some fish with rice on the side.","我想吃鱼，配一份米饭。",1,7],
 ["Which dessert has fresh berries on top?","哪道甜点上面有新鲜的莓果？",2,9],
 ["May I have a bowl of something hot?","能给我来碗热汤吗？",0,13],
 ["I'd like the tart to share with a friend.","我想和朋友分着吃那份水果挞。",2,11],
 ["What do you serve with steamed rice?","你们家哪道菜配白米饭？",1,3],
 ["Something sweet with a crisp crust, please.","请来一份外皮酥脆的甜点。",2,15],
 ["I'd like the soup, but no bread, thanks.","我要一份汤，不用面包，谢谢。",0,6],
 ["Do you have a seafood dish?","有海鲜做的菜吗？",1,10]]
const RESPONSES=["Here's your soup. Careful, it's hot!","Here's your fish and rice. Enjoy!","Here's your berry tart. Enjoy!"]
const ACTIONS=[["Feed","喂食"],["Fetch","抛球"],["Brush","梳毛"]]
const PETS=["Honey","Pepper"]
const CARE=[
 ["His bowl is empty. Can you feed him?","他的碗空了。你能喂喂他吗？"],
 ["Let's throw the ball and see if he brings it back!","咱们把球扔出去，看他会不会叼回来！"],
 ["His fur is a mess. Could you brush it?","他的毛都乱了，能给他梳梳吗？"]]
const CLUES=[
 ["Look under the striped umbrella.","找找条纹遮阳伞下面。",0],
 ["I saw one beside the little boat.","我在小船旁边看见一个。",2],
 ["Try the sand in front of our hut.","找找小屋前面的沙子。",1],
 ["The waves left one near the boat.","海浪把一枚贝壳冲到了小船旁边。",2],
 ["Check the shady spot on the left.","看看左边那块阴凉的地方。",0],
 ["Look between the umbrella and the boat.","在遮阳伞和小船之间找找看。",1]]
const SHELLS=["日出螺","青瓷贝","樱花贝","紫罗兰贝","珊瑚螺","珍珠贝"]

static func read(s):return s.extensions.get("estate",{})
static func owned(s,i):
 return i>=0 and i<GOALS.size() and read(s).get("deed",0)>=GOALS[i]
static func milestone(total):
 var tier=0
 for n in GOALS:
  if n<=total:tier=n
 return tier
static func save(sim):
 sim.dirty=true
 sim.save()

static func unlock(sim,total):
 var tier=milestone(total)
 if tier<=read(sim.s).get("deed",0):return false
 if not owned(sim.s,0):
  var decor=Plan.state(sim)
  for group in ROOMS:
   for item in group:
    if item not in decor.owned:decor.owned.append(item)
 sim.extension_state("estate").deed=tier
 save(sim)
 return true

static func furnishing(s,index):
 return ROOMS[index][int(read(s).get("items",[0,0,0])[index])]
static func furnish(sim,index,n):
 if not owned(sim.s,0) or not number(index,0,2) or not number(n,0,2):return false
 var data=read(sim.s)
 var pieces=data.get("items",[0,0,0])
 pieces[index]=n
 data.items=pieces
 sim.event("Ruby and I picked out furniture for our living room." if sim.with_ruby() else "I picked out furniture for my living room.")
 save(sim)
 return true
static func theme(s):return int(read(s).get("theme",0))
static func repaint(sim):
 if not owned(sim.s,0):return false
 read(sim.s).theme=(theme(sim.s)+1)%3
 save(sim)
 return true
static func enough(sim,cost):return sim.s.time+cost<=1439
static func plot(s,i):return read(s).get("plots",{}).get(str(i),{})
static func phase(s,i):
 var bed=plot(s,i)
 if bed.is_empty():return 0
 if bed.watered==0:return 1
 return 2 if bed.watered==s.day else 3
static func basket(s):return int(read(s).get("basket",0))
static func garden(sim,i,action,crop=-1):
 var s=sim.s
 if not owned(s,1) or not number(i,0,2) or not enough(sim,5):return false
 var d=read(s)
 var current=phase(s,i)
 match action:
  "sow":
   if current!=0 or not number(crop,0,2):return false
   if not d.has("plots"):d.plots={}
   d.plots[str(i)]={"crop":crop,"watered":0}
   sim.event("We planted some "+SEEDS[crop][0].to_lower()+" in our garden." if sim.with_ruby() else "I planted some "+SEEDS[crop][0].to_lower()+" in my garden.")
  "water":
   if current!=1:return false
   plot(s,i).watered=s.day
   sim.event("I watered our seedlings with Ruby." if sim.with_ruby() else "I watered my seedlings.")
  "pick":
   if current!=3:return false
   d.plots.erase(str(i))
   d.basket=basket(s)+1
   d.harvested=int(d.get("harvested",0))+1
   if sim.with_ruby():sim.reward(16,1)
   sim.event("Ruby and I picked our first ripe produce of the day." if sim.with_ruby() else "I picked a basket of fresh produce.")
  "sell":
   if basket(s)<1:return false
   d.basket=basket(s)-1
   s.cash+=5
   sim.event("I sold a basket of fresh produce.")
  _:return false
 sim.advance(5)
 save(sim)
 return true

static func pet(s):return int(read(s).get("pet",-1))
static func needs(s):return (s.day+pet(s)-1)%3
static func cared(s):return read(s).get("care",0)==s.day
static func adopt(sim,n):
 if not owned(sim.s,2) or pet(sim.s)!=-1 or n not in [0,1]:return false
 read(sim.s).pet=n
 sim.event(("Ruby and I adopted a puppy named " if sim.with_ruby() else "I adopted a puppy named ")+PETS[n]+".")
 save(sim)
 return true
static func care(sim,n):
 if not owned(sim.s,2) or pet(sim.s)<0 or cared(sim.s) or needs(sim.s)!=n or not enough(sim,10):return false
 var d=read(sim.s)
 d.care=sim.s.day
 d.bond=int(d.get("bond",0))+1
 var lines=["I fed our puppy.","We played fetch on the lawn.","We brushed our puppy's fur."] if sim.with_ruby() else ["I fed my puppy.","I played fetch with my puppy.","I brushed my puppy's fur."]
 sim.event(lines[n])
 if sim.with_ruby():sim.reward(16,1)
 sim.advance(10)
 save(sim)
 return true
static func sleep(sim):
 if not owned(sim.s,2):return false
 sim.event("We spent the night in our villa by the sea." if sim.with_ruby() else "I spent the night in my villa by the sea.")
 # The private villa is its own lodging, separate from the apartment and inn.
 return sim.sleep_at(-1)

static func staff(s):return read(s).get("staff",false)
static func served(s):
 return int(read(s).get("orders",0)) if read(s).get("service",0)==s.day else 0
static func capacity(s):return 4 if staff(s) else 3
static func request(s,offset=0):return ORDERS[posmod((s.day-1)*3+served(s)+offset,ORDERS.size())]
static func hire(sim):
 if not owned(sim.s,3) or staff(sim.s) or not sim.pay(60):return false
 read(sim.s).staff=true
 sim.event("I hired a helper for our seaside restaurant.")
 save(sim)
 return true
static func earnings(s):
 return 14+(4 if staff(s) else 0)+(6 if basket(s)>0 else 0)
static func serve(sim,n):
 var s=sim.s
 if not owned(s,3) or served(s)>=capacity(s) or not enough(sim,15):return 0
 var ticket=request(s)
 if ticket[2]!=n:return 0
 var d=read(s)
 var amount=earnings(s)
 if basket(s)>0:d.basket=basket(s)-1
 d.orders=served(s)+1
 d.service=s.day
 d.sales=int(d.get("sales",0))+amount
 s.cash+=amount
 sim.advance(15)
 sim.reward(ticket[3],1)
 sim.event("I served "+DISHES[n][0].to_lower()+" at Sunset Kitchen.")
 save(sim)
 return amount

static func shells(s):return int(read(s).get("shells",0))
static func finds(s):
 var d=read(s)
 if d.get("beach_day",0)!=s.day:return 0
 return int(d.get("finds",0))
static func clue(s):return CLUES[shells(s)%CLUES.size()]
static func dig(sim,n):
 var s=sim.s
 if not owned(s,6) or finds(s)>=3 or clue(s)[2]!=n or not enough(sim,5):return false
 var d=read(s)
 d.finds=finds(s)+1
 d.beach_day=s.day
 d.shells=shells(s)+1
 sim.advance(5)
 if sim.with_ruby():sim.reward(16,1)
 sim.event("We looked for seashells on our island." if sim.with_ruby() else "I looked for seashells on my island.")
 save(sim)
 return true

static func number(n,lo,hi):
 return (n is int or n is float) and is_finite(n) and n>=lo and n<=hi and n==int(n)
static func valid(data,day):
 if not data is Dictionary:return false
 if data.is_empty():return true
 if not number(data.get("deed"),50,5000) or int(data.deed) not in GOALS:return false
 var items=data.get("items",[0,0,0])
 if not items is Array or items.size()!=3:return false
 for id in items:
  if not number(id,0,2):return false
 if not number(data.get("theme",0),0,2):return false
 var plots=data.get("plots",{})
 if not plots is Dictionary or plots.size()>3:return false
 for i in plots:
  var record=plots[i]
  if i not in ["0","1","2"] or not record is Dictionary:return false
  if not number(record.get("crop"),0,2) or not number(record.get("watered"),0,day):return false
 var harvested=data.get("harvested",0)
 if not number(harvested,0,day*3) or not number(data.get("basket",0),0,harvested):return false
 if data.deed<100 and (not plots.is_empty() or harvested>0):return false
 var puppy=data.get("pet",-1)
 var stamp=data.get("care",0)
 if not number(puppy,-1,1) or not number(stamp,0,day):return false
 if not number(data.get("bond",0),1 if stamp>0 else 0,stamp) or (stamp>0 and puppy<0) or (data.deed<300 and puppy>=0):return false
 var hired=data.get("staff",false)
 if not hired is bool:return false
 var service=data.get("service",0)
 var covers=data.get("orders",0)
 var sales=data.get("sales",0)
 if not number(service,0,day) or not number(covers,0,4 if hired else 3):return false
 if not number(sales,0,service*4*24) or (service==0)!=(covers==0) or sales<14*covers:return false
 if data.deed<500 and (service>0 or hired):return false
 var last=data.get("beach_day",0)
 var found=data.get("finds",0)
 if not number(last,0,day) or not number(found,0,3) or (last==0)!=(found==0):return false
 if not number(data.get("shells",0),found,last*3) or (data.deed<5000 and last>0):return false
 return true

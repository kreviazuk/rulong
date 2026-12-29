extends RefCounted

# Dialogue and the new night market rules follow the actual decisions.
# The dates keep the next-day visit separate from the three choices.
const KEY="breakwater"
const XP=30
const MIA=1
const BOND=3

static func _whole(n)->bool:
 return (n is int or n is float) and is_finite(n) and n>=0 and n==int(n)

static func valid(s)->bool:
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var record=ext[KEY]
 if not record is Dictionary or not record.get("choices") is Array:return false
 if record.choices.size()>3:return false
 for k in record:
  if k not in ["choices","settled","visited"]:return false
 for value in record.choices:
  if not _whole(value) or value>1:return false
 # The earlier draft stored choices alone. Read its endings as day one.
 if record.choices.size()<3:return not record.has("settled") and not record.has("visited")
 var day=s.get("day",1)
 var settled=record.get("settled",1)
 if not _whole(day) or not _whole(settled) or settled<1 or settled>day:return false
 if not record.has("visited"):return true
 return _whole(record.visited) and record.visited>settled and record.visited<=day

static func progress(s)->Array:
 var out=[]
 if valid(s):
  for value in s.get("extensions",{}).get(KEY,{}).get("choices",[]):
   out.append(int(value))
 return out

static func step(s)->int:
 return progress(s).size()

static func revisited(s)->bool:
 return step(s)==3 and s.extensions[KEY].has("visited")

static func due(s)->bool:
 return step(s)==3 and not revisited(s) and s.day>s.extensions[KEY].get("settled",1)

static func outcome(s)->int:
 var path=progress(s)
 if path.size()!=3:return -1
 return path[0] if path[2]==0 else 2+path[1]

static func market_bonus(s)->int:
 var result=outcome(s)
 return 0 if result<0 else [3,3,2,4][result]

static func market_title(s,zh)->String:
 var result=outcome(s)
 if result<0:return ""
 return [["Mia opens first","米娅先开摊"],["Family stalls","老摊留守"],["Seasonal lease","一季之约"],["One stall, one vote","一摊一票"]][result][int(zh)]

static func memory(s)->Array:
 match outcome(s):
  0:return ["Remember that impossible postmark? I opened first today. The first coffee is yours.",
   "记得那个未来的邮戳吗？今天我第一个出摊。第一杯咖啡，给你。"]
  1:return ["Rook's mum kept her stall. She baked me a pie, so I'm buying your coffee.",
   "铁哨妈妈保住了摊子，给我烤了个派。今天我请你喝咖啡。"]
  2:return ["I've circled the first day of winter. We'll talk rent again then. Coffee's on me.",
   "入冬那天我画了个红圈，咱们到时再谈摊租。这杯咖啡我请。"]
  3:return ["We voted to give Holt a soup cart. He wants my recipe! Here's your coffee.",
   "我们投票分给霍尔特一辆汤车，他还来找我要食谱呢！这是你的咖啡。"]
 return ["",""]

static func _commit(sim,record:Dictionary,visit:bool)->bool:
 var s=sim.s
 var previous=s.extensions.get(KEY)
 var dirty=sim.dirty
 var xp=s.xp
 var diary_size=[s.today.size(),s.done.size()]
 var before=[s.friends.get("1"),s.met.get("1"),s.get("coffee")]
 s.extensions[KEY]=record
 if visit:
  sim.reward(MIA,BOND)
  s.coffee=int(s.get("coffee",0))+1
  sim.event("Mia saved me a coffee after the night market dispute.")
 elif record.choices.size()==3:
  s.xp+=XP
  sim.event(ending(s)[0])
 if sim.valid(s):
  sim.dirty=true
  sim.save()
  if not sim.local or sim.saved:return true
 # The reference held by the active life and all other modules stays intact.
 if previous==null:s.extensions.erase(KEY)
 else:s.extensions[KEY]=previous
 s.xp=xp
 s.today.resize(diary_size[0])
 s.done.resize(diary_size[1])
 if visit:
  if before[0]==null:s.friends.erase("1")
  else:s.friends["1"]=before[0]
  if before[1]==null:s.met.erase("1")
  else:s.met["1"]=before[1]
  if before[2]==null:s.erase("coffee")
  else:s.coffee=before[2]
 sim.dirty=dirty
 return false

static func choose(sim,expected:int,id:int)->bool:
 if expected not in [0,1,2] or id not in [0,1]:return false
 if sim.source=="blocked" or sim.choosing or not valid(sim.s) or not sim.is_solo():return false
 var path=progress(sim.s)
 if path.size()!=expected:return false
 path.append(id)
 var record={"choices":path}
 if path.size()==3:record.settled=int(sim.s.day)
 return _commit(sim,record,false)

static func visit(sim)->bool:
 if sim.source=="blocked" or sim.choosing or not sim.is_solo() or not due(sim.s):return false
 var record=sim.s.extensions[KEY].duplicate(true)
 record.visited=int(sim.s.day)
 return _commit(sim,record,true)

static func intro(s)->Array:
 var path=progress(s)
 match path.size():
  0:return ["One whistle and Mia's night market stall shuts down. Pay the Club or I blow it.",
   "我一吹哨，米娅的夜市摊就得收。替她给潮线会交钱，还是听个响？"]
  1:
   if path[0]==0:return ["I used tomorrow's stamp on purpose. Holt wants every stall. I hoped someone would notice.",
    "明天的邮戳是我故意盖的。霍尔特想独占夜市，我盼着有人看出破绽。"]
   return ["That's my receipt. Holt paid her rent, then made me fake the notices. Her cart was next.",
    "收据是我开的。霍尔特付了她的租金，又逼我伪造通知，不然就赶她走。"]
  2:
   if path[1]==0:return ["Yes, I signed that letter. I paid to rebuild this pier. Why shouldn't I own every stall?",
    "信是我签的。重修栈桥的钱是我出的，凭什么摊位不能全归我？"]
   return ["Vera talked? When the storm took this pier, I paid for every plank. Where was she?",
    "薇拉开口了？风暴卷走栈桥时，每块木板都是我出的钱。她那时在哪儿？"]
 return ["",""]

static func options(s)->Array:
 var path=progress(s)
 match path.size():
  0:return [
   ["I won't pay. Show me the order.","我不交。拿收摊令来。"],
   ["What's in it for you, Rook?","铁哨，你能捞到什么好处？"]]
  1:return [
   ["Show me Holt's instructions.","给我看霍尔特的指令。"],
   ["Will you speak up for the vendors?","你愿意替摊主们作证吗？"]]
  2:
   if path[1]==0:return [
    ["I'll read your letter at the hearing.","我要在听证会上念这封信。"],
    ["Call off the evictions. Then we'll talk.","先别赶人，我们再谈。"]]
   return [
    ["Vera will testify at the hearing.","薇拉会在听证会上作证。"],
    ["Let the vendors vote on every lease.","每份租约都得由摊主们投票。"]]
 return []

static func reaction(s)->Array:
 var path=progress(s)
 match path.size():
  1:
   if path[0]==0:return ["Here. Vera stamped it at the post office. Hang on. How can it be dated tomorrow?",
    "拿去。邮局那边的薇拉盖的章。等等，这怎么是明天的日子？"]
   return ["Holt pays my mum's stall rent. Take the receipt. Vera at the post office signed it.",
    "霍尔特替我妈交摊租。给你收据，上面是邮局那边的薇拉签的字。"]
  2:
   if path[1]==0:return ["His letter says to clear the whole market. He's at South Pier, counting his new stalls.",
    "他亲笔写的，要我清空整个夜市。他就在南港栈桥，忙着数他的新摊位呢。"]
   return ["I'll tell them I forged the orders. Take my statement. Holt's waiting at South Pier.",
    "我会承认收摊令是我伪造的。拿好我的证词，霍尔特就在南港栈桥。"]
  3:
   if path[2]==0:return ["A public hearing? Fine. Save me a front row seat. I want to see who takes my place.",
    "公开听证？好啊，前排给我留个位。我倒要看看，谁来坐我的位子。"]
   if path[1]==0:return ["One season. Leave the carts where they are. Come winter, we'll talk rent again.",
    "我让一季。摊车都留在原地，入冬再跟我谈租金。"]
   return ["All right. One vote per stall. And if I want a vote, I suppose I'll need a cart.",
    "行，一摊一票。看来我想投票，也得先去推辆摊车了。"]
 return ["",""]

static func evidence(s)->Array:
 var path=progress(s)
 match path.size():
  1:return ["Tomorrow's postmark","明天的邮戳"] if path[0]==0 else ["Rent receipt","摊租收据"]
  2:return ["Holt's letter","霍尔特的亲笔信"] if path[1]==0 else ["Vera's statement","薇拉的证词"]
  3:
   if path[2]==0:return ["Open hearing","公开听证"]
   return ["A season's truce","一季之约"] if path[1]==0 else ["One stall, one vote","一摊一票"]
 return ["",""]

static func ending(s)->Array:
 var path=progress(s)
 if path.size()!=3:return ["",""]
 if path[2]==0:
  if path[0]==0:return ["The postmark proved the orders were fake. Holt lost the pier lease. Mia opened first.",
   "邮戳证实收摊令是假的。霍尔特失去栈桥租约，米娅第一个开了摊。"]
  return ["Rook showed the rent receipt. Holt lost the pier lease. Rook's mum kept her stall.",
   "铁哨出示了摊租收据。霍尔特失去栈桥租约，铁哨的妈妈保住了摊位。"]
 if path[1]==0:return ["The carts stayed. Mia circled the first day of winter on her calendar in red.",
  "摊车暂时保住了。米娅拿起红笔，在日历上圈出了入冬的第一天。"]
 return ["The vendors took over the market. Their first vote gave Holt a tiny soup cart.",
  "摊主们接管了夜市。第一次投票，他们给了霍尔特一辆卖汤的小推车。"]

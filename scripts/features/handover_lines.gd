extends RefCounted

const Book=preload("res://scripts/features/handover_book.gd")
const AFTER={"start":"brief","deli":"tess_note","travel":"finn_note","solve":"truth",
 "reserve":"plan","deliver":"plan","thanks":"boat"}
const CLUES={
 "tess":["A dozen is twelve. How many is half?","一打是十二个，半打呢？"],
 "finn":["Ten past nine means after nine.","九点过十分，已经过九点了。"],
 "reason":["Compare the closing time with the last ferry.","对照一下熟食收摊和末班船到港的时间。"]}
const LINES={
 "meet":["Just handing over the till. Do I know you?","我正交班呢。我们见过吗？"],
 "recognize":["The missing millionaire? That's me. I traded my suit for an apron.","失踪的富翁？就是我。我换下了西装，系上了围裙。"],
 "before":["See that new cashier? I know him from the ferry. Ask him about his pin.","看见那位新收银员了吗？我在渡轮上见过他。去问问他那枚徽章吧。"],
 "brief":["I came to check something our reports missed. Talk to Tess and Finn.","我来查一件报表上看不出来的事。去问问 Tess 和 Finn 吧。"],
 "tess":["We close the deli at nine. Reed asked me to keep half a dozen bentos aside.","熟食区晚上九点收摊。Reed 请我留出半打便当。"],
 "finn":["I showed Reed the timetable. The last ferry docks at ten past nine at night.","我给 Reed 看了时刻表。末班渡轮在晚上九点过十分靠岸。"],
 "tess_note":["Six boxes, all with different names. I pack up at nine every night.","六盒便当，每盒都写了不同的名字。我每晚九点收摊。"],
 "finn_note":["The crew can't leave until everyone is off the boat. That's after 9:10 p.m.","船员得等乘客都下船才能走。那已经是晚上九点十分以后了。"],
 "reason":["Think of the six names and the last ferry. Why did I take this job?","想想那六个名字和末班渡轮。我为什么来这儿打工？"],
 "truth":["Our report said 'sold out'. It never counted the six people who went home hungry.","报表上只写了「售完」，却没算上那六个饿着肚子回家的人。"],
 "choice":["I worked one shift and saw the empty shelf myself. How can we get them supper?","我来上了一班，亲眼看到了空货架。怎样才能让他们吃上晚饭呢？"],
 "boat":["They folded their note into a little boat. It's yours to keep.","他们把谢信折成了一只小船。你收好吧。"]}
const ENDINGS=[
 ["I'll put their names on the bags. Come back tomorrow and see how it went.","我会在袋子上写好名字。明天再来看看结果吧。"],
 ["I'll meet the boat with a cart. Come back tomorrow and see how it went.","我会推着小车去接船。明天再来看看结果吧。"]]
const LETTERS=[
 ["Six bags with our names on them. For once, nobody had to race the clock. Thank you!","六份晚饭，写着我们的名字。终于不用跟时间赛跑了。谢谢你！"],
 ["Reed was waiting on the pier with six hot meals. We ate under the stars. Thank you!","Reed 带着六份热饭在码头等我们。我们在星空下一起吃了晚饭。谢谢你！"]]
const GO=[
 ["to_reed",["Walk to Reed at the counter","去收银台找 Reed"]],
 ["to_tess",["Find Tess at the deli","去熟食区找 Tess"]],
 ["to_finn",["Find Finn in Travel","去旅行杂货区找 Finn"]]]
const LEAVE=["close",["See you later.","回头见。"]]

static func entry(p,who,day):
 if who==1:return "before" if not p.started else ("tess_note" if p.deli else "tess")
 if who==2:return "before" if not p.started else ("finn_note" if p.travel else "finn")
 if not p.started:return "meet"
 if p.thanks:return "boat"
 if p.ending>=0:return "letter" if day>p.day else "plan"
 if p.solved:return "truth"
 return "reason" if p.deli and p.travel else "brief"

static func speech(scene,p):
 if scene=="plan":return ENDINGS[p.ending]
 if scene=="letter":return LETTERS[p.ending]
 return LINES[scene]

static func answer(op):
 return [op,Book.ANSWERS[op]]

static func options(scene,p):
 match scene:
  "meet":return [["recognize",["Wait, you own Bay Ferries!","等等，你是海湾渡轮公司的老板！"]],LEAVE]
  "recognize":return [answer("start"),LEAVE]
  "before":return [GO[0],LEAVE]
  "brief":
   var routes=[]
   if not p.deli:routes.append(GO[1])
   if not p.travel:routes.append(GO[2])
   return routes
  "tess":return [
   ["miss2",["He only needs two bento boxes.","他只要两盒便当。"]],
   answer("deli"),
   ["miss12",["He asked for a full dozen.","他要了整整一打。"]]]
  "finn":return [
   ["miss50",["It gets in at 8:50 p.m.","晚上八点五十分到。"]],
   ["miss9",["It docks at nine sharp.","九点整靠岸。"]],
   answer("travel")]
  "tess_note","finn_note":
   var next=0 if p.deli and p.travel else (2 if p.deli else 1)
   return [GO[next],LEAVE]
  "reason":return [
   ["miss_job",["You wanted to hire a new cook.","你想招个新厨师。"]],
   answer("solve"),
   ["miss_sell",["You wanted to sell ferry tickets.","你想在店里卖船票。"]]]
  "truth":
   if p.thanks:return [["boat",["Back to the paper boat","回到纸船纪念"]]]
   return [["choice",["Let's make a plan.","我们一起想个办法吧。"]]]
  "choice":return [answer("reserve"),answer("deliver")]
  "plan":return [["close",["I'll stop by tomorrow.","我明天再来。"]]]
  "letter":return [LEAVE] if p.thanks else [answer("thanks")]
  "boat":return [["letter",["Read the crew's note again","重读船员的谢信"]],
   ["truth",["Why did you work here, Reed?","Reed，你当时为什么来打工？"]]]
 return []

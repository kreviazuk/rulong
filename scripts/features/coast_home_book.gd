extends RefCounted

const ACTS = [
 {
  "id": "meal", "label": "准备早餐", "name": "Make Breakfast",
  "lines": [
   ["Ruby, can you pour milk for breakfast?", "Ruby，能帮忙倒杯牛奶吗？", "Yes, I can pour milk into our cups.", "好呀，我来把牛奶倒进杯子里。", "I'll fold my clean shirts right now.", "Let's put the wooden blocks away now."],
   ["Do you want toast and eggs this morning?", "你今天早上想吃吐司和鸡蛋吗？", "I'd love some toast and a fried egg.", "我想吃点吐司和一个煎蛋。", "I've already made my bed.", "Let's read that funny picture book next."],
  ],
 },
 {
  "id": "dishes", "label": "一起洗碗", "name": "Wash Dishes",
  "lines": [
   ["Can you rinse these dishes at the sink?", "你能去水槽把餐具冲一下吗？", "Sure, I'll rinse them one at a time.", "好，我一个个冲。", "I'll fluff the pillow on my bed.", "Let me match these clean socks by color."],
   ["Can you dry the clean dishes with me?", "你能和我一起把洗好的碗盘擦干吗？", "Sure, I'll dry them with a towel.", "好呀，我用毛巾擦干。", "I want toast and milk for breakfast today.", "Let's turn the page of our book."],
  ],
 },
 {
  "id": "toys", "label": "收拾玩具", "name": "Tidy Toys",
  "lines": [
   ["Where do these wooden blocks belong, Ruby?", "Ruby，这些木积木应该放哪里呀？", "They go in my toy box.", "它们要放进我的玩具箱里。", "Please put the spoons beside the kitchen sink.", "I can fold my pants on the chair."],
   ["Ready to tidy your toys before we go?", "出门前准备好收拾你的玩具了吗？", "Okay, I'll tidy all my toys right now.", "好吧，我现在就把所有玩具收拾好。", "I'll smooth the sheet on my bed.", "Could you pass me the milk, please?"],
  ],
 },
 {
  "id": "story", "label": "一起读绘本", "name": "Read a Book",
  "lines": [
   ["Which picture book shall we read together?", "我们一起读哪本图画书呢？", "Let's read the one about the little whale.", "我们读那本讲小鲸鱼的吧。", "I'll stack the clean plates by the sink.", "Let me put the plush toys away first."],
   ["Ruby, what do you see in this picture?", "Ruby，你在这张图画里看到了什么？", "Look, a whale is jumping over the waves!", "看，鲸鱼跃出海面啦！", "My clean socks are neatly folded in pairs.", "I'll eat my eggs and toast soon."],
  ],
 },
 {
  "id": "bed", "label": "整理床铺", "name": "Make the Bed",
  "lines": [
   ["Can you pull your blanket up straight, Ruby?", "Ruby，你能把被子拉平拉直吗？", "I'll pull it up to my pillow.", "我把被子拉到枕头边。", "I can wash the plastic cups with soap.", "Let's read another page of this story."],
   ["Have you made your bed yet this morning?", "你今天早上整理好自己的床了吗？", "Yes, my pillow and bed look neat now.", "整理好了，我的枕头和床很整齐。", "All my toy trains are in the box.", "I am folding clean shirts for the drawer."],
  ],
 },
 {
  "id": "laundry", "label": "折叠衣服", "name": "Fold Clothes",
  "lines": [
   ["Would you help me fold these clean clothes?", "你能帮我叠这些干净衣服吗？", "I can fold my clean shirts neatly.", "我能把干净的衬衫叠整齐。", "I'll put my pillow on the bed.", "I'd like some milk with my toast."],
   ["Can you match up these clean socks?", "你能把这些干净的袜子配对吗？", "I found a matching pair of socks.", "我找到了一双配对的袜子。", "I am scrubbing the bowls in the sink.", "Let's open the picture book right now."],
  ],
 },
]

static func row(s, i: int) -> Array:
 if s == null or i < 0 or i >= ACTS.size():
  return []
 var lines = ACTS[i].lines
 return lines[posmod(int(s.day) - 1, lines.size())]

static func done(s, i: int) -> bool:
 if s == null or i < 0 or i >= ACTS.size():
  return false
 var ext = s.get("extensions")
 if not (ext is Dictionary):
  return false
 var h = ext.get("hearth", {})
 if not (h is Dictionary) or not h.has(ACTS[i].id):
  return false
 var v = h.get(ACTS[i].id, 0)
 return (v is int or v is float) and v == s.day

static func total(s) -> int:
 var n = 0
 for i in range(ACTS.size()):
  if done(s, i):
   n += 1
 return n

static func finish(g, i: int) -> bool:
 if g == null or g.s == null or i < 0 or i >= ACTS.size() or done(g.s, i) or not g.sim.with_ruby():
  return false
 var act = ACTS[i]
 var alt = posmod(int(g.s.day) - 1, act.lines.size())
 var line = act.lines[alt]
 g.sim.extension_state("hearth")[act.id] = g.s.day
 g.sim.dirty = true
 if not g.venues.learning.earn(g, "hearth-" + act.id + "-" + str(alt), line[2], line[3]):
  g.sim.save()
 return true

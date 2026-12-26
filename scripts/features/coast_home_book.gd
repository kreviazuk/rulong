extends RefCounted

const ACTS = [
 {
  "id": "meal", "label": "Make breakfast", "name": "Make Breakfast",
  "lines": [
   ["Ruby, can you pour milk for breakfast?", "Ruby, could you pour some milk?", "Yes, I can pour milk into our cups.", "Sure! I'll fill the glass.", "I'll fold my clean shirts right now.", "Let's put the wooden blocks away now."],
   ["Do you want toast and eggs this morning?", "Want eggs and toast this morning?", "I'd love some toast and a fried egg.", "I'd like toast and a fried egg.", "I've already made my bed.", "Let's read that funny picture book next."],
  ],
 },
 {
  "id": "dishes", "label": "Wash dishes", "name": "Wash Dishes",
  "lines": [
   ["Can you rinse these dishes at the sink?", "Could you rinse the dishes at the sink?", "Sure, I'll rinse them one at a time.", "Okay. I'll rinse one at a time.", "I'll fluff the pillow on my bed.", "Let me match these clean socks by color."],
   ["Can you dry the clean dishes with me?", "Will you help me dry the dishes?", "Sure, I'll dry them with a towel.", "Yes! I'll use a towel.", "I want toast and milk for breakfast today.", "Let's turn the page of our book."],
  ],
 },
 {
  "id": "toys", "label": "Put toys away", "name": "Tidy Toys",
  "lines": [
   ["Where do these wooden blocks belong, Ruby?", "Ruby, where do the blocks go?", "They go in my toy box.", "They belong in my toy box.", "Please put the spoons beside the kitchen sink.", "I can fold my pants on the chair."],
   ["Ready to tidy your toys before we go?", "Ready to tidy up before we go?", "Okay, I'll tidy all my toys right now.", "Okay, I'll put everything away.", "I'll smooth the sheet on my bed.", "Could you pass me the milk, please?"],
  ],
 },
 {
  "id": "story", "label": "Read together", "name": "Read a Book",
  "lines": [
   ["Which picture book shall we read together?", "What picture book shall we read?", "Let's read the one about the little whale.", "The one about the little whale!", "I'll stack the clean plates by the sink.", "Let me put the plush toys away first."],
   ["Ruby, what do you see in this picture?", "Ruby, what's in this picture?", "Look, a whale is jumping over the waves!", "The whale is jumping out of the sea!", "My clean socks are neatly folded in pairs.", "I'll eat my eggs and toast soon."],
  ],
 },
 {
  "id": "bed", "label": "Make the bed", "name": "Make the Bed",
  "lines": [
   ["Can you pull your blanket up straight, Ruby?", "Ruby, could you straighten the blanket?", "I'll pull it up to my pillow.", "I'll pull it up to the pillow.", "I can wash the plastic cups with soap.", "Let's read another page of this story."],
   ["Have you made your bed yet this morning?", "Did you make your bed this morning?", "Yes, my pillow and bed look neat now.", "Yes! My pillow and bed are tidy.", "All my toy trains are in the box.", "I am folding clean shirts for the drawer."],
  ],
 },
 {
  "id": "laundry", "label": "Fold laundry", "name": "Fold Clothes",
  "lines": [
   ["Would you help me fold these clean clothes?", "Can you help fold the clean clothes?", "I can fold my clean shirts neatly.", "I can fold the shirts neatly.", "I'll put my pillow on the bed.", "I'd like some milk with my toast."],
   ["Can you match up these clean socks?", "Can you match up these socks?", "I found a matching pair of socks.", "I found a matching pair!", "I am scrubbing the bowls in the sink.", "Let's open the picture book right now."],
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

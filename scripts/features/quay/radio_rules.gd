extends RefCounted

# Local calls only. Portrait IDs refer to the Desk atlas, never to save data.
const MARKS=["star","moon","heart"]
const CALLS=[
 {
  "kind":"mug","caller":"Mia","face":1,"places":["Bakery","Diner"],
  "broadcast":"Mia left her mug at the %s while sketching ideas for latte art.",
  "reply":"Look for a little %s. I tried drawing one in milk foam this morning.",
  "wrong":"That's someone else's mug. Could you check the design and the tag again?",
  "thanks":"My lucky mug! Stop by tomorrow and I'll draw a tiny fox in your latte."
 },
 {
  "kind":"flask","caller":"Ivy","face":18,"places":["Park","Station"],
  "broadcast":"Ivy set her flask down at the %s to tie a shoelace and ran off without it.",
  "reply":"There's a %s on mine. It's my running club's badge.",
  "wrong":"That one belongs to another runner. Let's take a second look.",
  "thanks":"That's it! I ran five miles today and you just saved me five more."
 },
 {
  "kind":"satchel","caller":"June","face":13,"places":["Post Office","Market"],
  "broadcast":"June left her satchel at the %s. It's full of hand-drawn maps.",
  "reply":"Look for a %s on the back. I use that symbol for home on all my maps.",
  "wrong":"That's a lovely bag, but it isn't mine. Could you check both clues?",
  "thanks":"All my maps are safe! I'll put the radio booth on the next one."
 },
 {
  "kind":"camera","caller":"Kai","face":3,"places":["Gallery","Park"],
  "broadcast":"The photo club took duck pictures at the %s. Kai left his camera there.",
  "reply":"Turn it around. I put a %s on the back so I could tell mine apart.",
  "wrong":"Close! A few of us have that model. Can you check again?",
  "thanks":"That's mine! Look at this shot. The duck was posing like a movie star."
 },
 {
  "kind":"book","caller":"Rosa","face":10,"places":["Library","Inn"],
  "broadcast":"Rosa left her mystery book at the %s with just one chapter to go.",
  "reply":"There's a %s on the back cover. The thief leaves that mark.",
  "wrong":"That one's from the same series. Let's go over the evidence again.",
  "thanks":"Case closed! Now I can finally find out who stole the lighthouse key."
 },
 {
  "kind":"cap","caller":"Louis","face":5,"places":["Bakery","Market"],
  "broadcast":"Louis dropped his cap at the %s while carrying a tray of turtle buns.",
  "reply":"There's a %s on my cap. My sister stitched it on for opening day.",
  "wrong":"That's a different cap. Could you take another look for me?",
  "thanks":"My favorite cap! There's a turtle bun with your name on it."
 }
]

# Shuffle with the game's private generator, including in seeded replays.
static func _shuffle(values:Array,rng:RandomNumberGenerator):
 for i in range(values.size()-1,0,-1):
  var j=rng.randi_range(0,i)
  var temp=values[i]
  values[i]=values[j]
  values[j]=temp

static func deal(rng:RandomNumberGenerator)->Array:
 var indices=range(CALLS.size())
 _shuffle(indices,rng)
 var reports=[]
 for i in 3:
  reports.append(make_case(indices[i],rng))
 return reports

static func make_case(index:int,rng:RandomNumberGenerator)->Dictionary:
 if index<0 or index>=CALLS.size():return {}
 var call=CALLS[index]
 var places=call.places.duplicate()
 var marks=MARKS.duplicate()
 _shuffle(places,rng)
 _shuffle(marks,rng)
 # Each clue alone leaves two candidates. Only one satisfies both.
 var items=[
  {"kind":call.kind,"place":places[0],"mark":marks[0]},
  {"kind":call.kind,"place":places[1],"mark":marks[0]},
  {"kind":call.kind,"place":places[0],"mark":marks[1]}
 ]
 _shuffle(items,rng)
 return {
  "index":index,"kind":call.kind,"caller":call.caller,"face":call.face,
  "place":places[0],"mark":marks[0],"items":items,
  "broadcast":call.broadcast%places[0],"reply":call.reply%marks[0],
  "wrong":call.wrong,"thanks":call.thanks
 }

static func matches(report:Dictionary,item:Dictionary)->bool:
 for key in ["kind","place","mark"]:
  if not report.has(key) or report[key]!=item.get(key):return false
 return true

static func points(mistakes:int)->int:
 return 100-25*clampi(mistakes,0,3)

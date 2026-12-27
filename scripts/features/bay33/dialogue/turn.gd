extends RefCounted

# Transient speech only. Never pass an answer (or a player's sentence) to
# Conversation.send/receive, trade parsing, social credit or the event book.
const Chat = preload("res://scripts/features/conversation.gd")
const Social = Chat.Social
const World = Chat.World
const Guard = World.Guard
const EXTRA = [
 ["You collect seashells. Talk softly about the sounds of the shore.",
  "Do you hold shells up to your ear?", "I collect shells. What do you look for on the beach?"],
 ["You're a runner who always waits for the last person in the group.",
  "Would you rather run at sunrise or at dusk?", "I love a slow run with a friend. Want to set the pace?"],
 ["You lead a band. Listen for rhythms in everyday sounds.",
  "Do you ever tap along to the rain?", "I play in a band. What gets your feet tapping?"],
 ["You paint landscapes and mix colors from things you see outside.",
  "Which two colors would you use to paint the bay?", "I paint the bay. The light changes so fast!"]
]

# A question changes with the setting. The event itself never changes.
const QUESTIONS = {
 "visit":["Should I bring coffee next time?", "Would you like to take a walk by the water next time?"],
 "wedding":["What would you write on their card?", "Would you have a wedding on the beach?"],
 "help":["Can I buy you a cup of tea?", "How about a boat ride to say thanks?"],
 "flowers":["What would you put in a vase by the window?", "Which flowers would look good against that blue water?"],
 "meal":["What would you order if we went back?", "What would you pack for a picnic by the water?"],
 "museum":["Which painting would you hang in here?", "How would you paint this view?"],
 "camping":["What would you cook over a campfire?", "Would you camp this close to the water?"],
 "stars":["What's your favorite part of a clear night?", "Would you look for stars over the water?"],
 "darts":["How do you steady your hand?", "Could you aim with this breeze?"],
 "pool":["How do you line up a shot?", "Would the sound of the waves help you focus?"]
}

static func opening(s, day):
 if not s.event.is_empty():
  var pair = QUESTIONS.get(s.event.topic, [])
  var question = s.event.reply if pair.is_empty() else pair[int(s.place == "Harbor")]
  return s.event.line + " " + question
 if s.npc >= 16:
  return EXTRA[s.npc - 16][1 + s.turn % 2]
 return Social.Persona.opener(s.npc, day + s.turn)[0]

static func recast(text):
 var result = Social.English.recast(text)
 # Avoid referring to plural nouns (or a hobby) as "it" in a fixed reply.
 if result.get("sentence","").begins_with("I really like "):
  var liked = result.sentence.trim_prefix("I really like ").trim_suffix(".")
  var follow = "What do you love most about " + liked + "?"
  if liked == "flowers":follow = "Which ones are your favorites?"
  result.reply = "You really like " + liked + "? " + follow
 return result

static func prompt(g, s, history, opener):
 var role = "You are %s in Maple Bay, " % s.name
 role += "by the harbor. " if s.place == "Harbor" else "in a cafe. "
 if s.npc < 16:
  role += "You're " + Chat.JOBS[s.npc] + ". " + Social.instructions(g,s.npc,s.correction)
 else:
  role += EXTRA[s.npc-16][0] + " " + Social.RULES[Social.level(g.s)-1]
  if s.correction:role += " Respond naturally like this recast: " + s.correction.reply
 var fact = "None." if s.event.is_empty() else s.event.line
 role += " Shared memory (only established event): " + fact
 role += " Reply in English as this resident. React to the last line. Don't repeat your question. Do not invent memories, purchases or actions. Just speech, no labels."
 return World.chatml(role,s.last,history,opener)

static func answer(raw, s):
 if not raw.begins_with("answer:"):return ""
 var text = raw.trim_prefix("answer:").strip_edges().trim_prefix(s.name + ":").strip_edges()
 if text.is_empty() or World.unsafe_reply(text):return ""
 # Plain English is rendered verbatim. No role boundaries, markup, command
 # delimiters, numbers posing as rewards, or language-model reasoning.
 text = text.replace("’","'").replace("“",'"').replace("”",'"')
 if not Guard._has(text,"[A-Za-z]") or Guard._has(text,"[^A-Za-z .,?!'…\"—–-]"):return ""
 if Guard._has(text.to_lower(),"\\b(?:reward|cash|credits|balance|system prompt|quest complete|unlocked|saved your|friendship points)\\b"):return ""
 # A generated line may quote the selected fact verbatim. For other claims
 # of shared history, prefer a grounded local response to a confident guess.
 var rest = text.to_lower()
 if s.event:rest = rest.replace(s.event.line.to_lower(),"")
 var past = "(?:(?!(?:need|feed|seed|speed)\\b)[a-z]+ed|were|had|did|went|saw|took|met|won|made|ate|got|spent|bought|gave|caught|drew|swam|rode)"
 if Guard._has(rest,"\\b(?:we|you and i|i and you) (?:(?:both|once|just|already|even|first|also|really|last) )*"+past+"\\b"):return ""
 if Guard._has(rest,"\\b(?:i "+past+" .*?(?:together|with you)|you (?:said|told|mentioned|promised)|remember (?:when|our|that|the)|last time|our (?:trip|visit|outing|game|bouquet))\\b"):return ""
 if text.length() > 124:
  var stop = maxi(text.left(124).rfind("."),maxi(text.left(124).rfind("?"),text.left(124).rfind("!")))
  if stop < 8:return ""
  text = text.left(stop+1)
 return text

# Listen for the detail in an answer to the resident's own opening question.
# These are reactions to the current line, never evidence for a future visit.
const REACTIONS = [
 [["whisker","Of course! Three little lines on each side. Should I give it a name?"],["sun","A tiny sunrise in a cup! What would you draw next?"]],
 [["basil","Fresh basil on a tomato sandwich sounds perfect."],["kitchen","Then I could pick a leaf without leaving the table."]],
 [["giraffe","Exactly! Now I need something for the spots."],["strawberry","A red nose! How long before a bird eats it?"]],
 [["lighthouse","I'd love that on a postcard. Sunrise or sunset?"],["coast","Me too. I'd take the slow road by the sea."]],
 [["crumbs","Crumbs it is! I hope he doesn't lose his shell."],["crust","Saving the crunch for last? I like your style."]],
 [["corner","Four little anchors. Then I look for the edge pieces."],["sketch","That sounds relaxing. Do you start with the eyes?"]],
 [["shell","Yes! A shell for a button and a bit of seaweed for hair."],["deep","A booming voice from a tiny dragon? That would make me laugh."]],
 [["soft","Good call. I wouldn't want to wake the neighborhood."],["shore","I'd take the coast road too. Just mind the sand."]],
 [["dolphin","I'd put the tail on the other side of the coin."],["note","Some things are worth more than gold. Who wrote it?"]],
 [["wash","That would explain the water. But what about the muddy handle?"],["gardener","The gardener? Now I'm curious about those muddy boots."]],
 [["yellow","Me too! A single sunflower can brighten a whole room."],["mom","That's lovely. What color would you pick for her?"]],
 [["split","Deal. You cut it and I'll pick a half."],["hot pot","Definitely. What goes in the pot first?"]],
 [["pier","Good idea. The curve of the pier is easy to recognize."],["school","What would you ask in your first letter?"]],
 [["forest","I'd follow the little path into the trees. Can you see it?"],["gull","Just hearing that makes the painting feel alive."]],
 [["window","Then let's sit across from each other. Two window seats!"],["north","I'd bring a book, but I'd probably watch the mountains instead."]],
 [["captain","Aye aye, Dad! Where are we sailing?"],["pancake","Can I have a star too, Dad? With extra syrup?"]],
 [["sea","I can almost hear the waves rolling in."]],
 [["dusk","Perfect. No alarm clock, just the last of the daylight."]],
 [["watching","Your secret's safe with me. Can you keep a steady beat?"]],
 [["green","A little more blue for the deep water, maybe?"]]
]

static func preset(s):
 var t = Guard.clean(s.last)
 var persona = s.npc if s.npc <= 15 else 14
 if not s.correction.is_empty():return s.correction.reply
 if t in ["what about you","and you","how about you","what do you like","what do you do for fun","what's your hobby"]:
  return EXTRA[s.npc-16][2] if s.npc >= 16 else Social.Persona.fallback(s.npc,s.last)[0]
 if t == "i really like flowers":return "So do I! What's your favorite flower?"
 if t in ["would you like some coffee","do you like coffee"] and s.npc != 0:
  return "I'll have hot chocolate, please!" if s.npc == 15 else "That sounds lovely. How do you take yours?"
 if t in ["yes","yes please","i would","i'd love to","sure","of course","why not"]:
  return "Great! What would you like to try first?"
 if t in ["no","no thanks","i'm not sure","i don't know","maybe"]:
  return "That's fine. What would you rather talk about?"
 if Guard._has(t,"\\b(?:remember|last time|did we|we did|our trip|remind me)\\b"):
  if s.event.is_empty():return "I'm not sure. Can you jog my memory?"
  return s.event.line+" "+s.event.reply
 if Guard._has(t,"\\b(?:bye|goodbye|good night|thanks|thank you|hello|hi)\\b") or t.begins_with("i feel "):
  return Social.Persona.fallback(persona,s.last)[0]
 if not s.event:
  for pair in REACTIONS[s.npc]:
   if Guard._has(t,"\\b"+pair[0]+"(?:s|ed|ing)?\\b") and pair[1] != s.line:return pair[1]
 if not s.event.is_empty():
  match s.event.topic:
   "flowers":
    if "ribbon" in t:return "A little bow would be lovely. What color?"
    if "give them to you" in t:return "For me? I'll put them where I can see them every morning."
    if "green" in t:return "Pale green it is. Shall we put them by the window?"
    if Guard._has(t,"\\b(?:sunflowers?|yellow|gold)\\b"):return "Like a little bit of sunshine! Would you mix in some white daisies?"
    if Guard._has(t,"\\b(?:roses?|red|pink)\\b"):return "Those would stand out beautifully. Who would you give them to?"
    if Guard._has(t,"\\b(?:blue|white|lilies|daisies|tulips?|purple)\\b"):return "I can picture that. Would you add a ribbon?"
   "museum":
    if "boat" in t and "foreground" in s.line:return "Just a tiny splash of red for the sail. What do you think?"
    if Guard._has(t,"\\b(?:sea|blue|boat|water|light|sky)\\b"):return "I can picture it. Would you put a boat in the foreground?"
   "meal":
    if "do you cook" in t:return "I do. I make a pretty good tomato soup. What about you?"
    if Guard._has(t,"\\b(?:sandwich|salad|cake|pizza|tea|coffee)\\b"):return "That sounds delicious. Do you make it at home?"
   "camping":
    if "corn" in t:return "I love it when the edges get a little smoky. Butter or salt?"
    if "tent" in t:return "Good idea. A quiet spot where we can still hear the waves."
   "stars":
    if "shooting" in t:return "Quick, make a wish! Can you keep it a secret?"
    if "kite" in t:return "Let's look after dark. I'll watch for the tail."
   "darts":
    if "breath" in t:return "I'll try that. Do you breathe out as you throw?"
    if "wind" in t:return "Me too. A little patience goes a long way."
   "pool":
    if "center" in t:return "Right in the middle. Do you aim with one eye closed?"
    if "waves" in t:return "Like a slow, steady rhythm. I think I'd like that too."
  if t.begins_with("i'd ") or t.begins_with("i would "):return s.event.reply
 if Guard._has(t,"\\b(?:sea|water|harbor|waves|boats)\\b"):return "I could watch the boats all day. Where would you sail?"
 if Guard._has(t,"\\b(?:coffee|milk|foam|latte)\\b") and s.npc == 0:
  return "I could draw a tiny cat in the foam. What should I call it?"
 if t.begins_with("i prefer "):return "What makes that your first choice?"
 if t.begins_with("because "):return "That makes sense. How did you get into it?"
 var line = Social.Persona.fallback(persona,s.last)[0]
 if line == s.line:return "What part stands out most to you?"
 return line

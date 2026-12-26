extends RefCounted

const Guard=preload("res://scripts/features/trade_guards.gd")

# The order of branches and details is part of the saved story.
const START={
 "en":"A cab to the flower shop, please! I want to ask the florist out. My legs won't move!",
 "zh":"Take me to the florist! I'm too nervous to walk there and ask her out.",
 "options":[
  {"en":"Let's practice what to say.","zh":"Let's rehearse the invitation.","hint":"practice"},
  {"en":"I'll walk with you.","zh":"Let's go there together on foot.","hint":"walk together"},
  {"en":"Hop in. I'll drive you there.","zh":"Get in. I'll give you a ride.","hint":"drive you"}
 ]
}
const TURNS=[
 {
  "en":"I got as far as 'Would you like...' and then my mind went blank. What comes next?",
  "zh":"My mind went blank. How do I finish the question?",
  "options":[
   {"en":"Would you like to get coffee with me?","zh":"How about coffee together?","hint":"get coffee"},
   {"en":"Would you like to go for a walk?","zh":"Want to go for a walk together?","hint":"for a walk"}
  ]
 },
 {
  "en":"Okay, one foot in front of the other. How do I stop thinking about my feet?",
  "zh":"One foot at a time. How do I stop thinking about walking?",
  "options":[
   {"en":"Let's count our steps.","zh":"Count with me.","hint":"count steps"},
   {"en":"Sing a song with me.","zh":"Let's sing together.","hint":"sing together"}
  ]
 },
 {
  "en":"I wrote 'Dinner tonight?' on this card. What should I draw next to it?",
  "zh":"I wrote a dinner invitation. What should I draw?",
  "options":[
   {"en":"Draw a little heart.","zh":"Add a little heart.","hint":"a heart"},
   {"en":"How about a smiley face?","zh":"Draw a happy face.","hint":"smiley face"}
  ]
 }
]
const ARRIVALS=[
 [
  {"en":"Would you like to get coffee with me? Hey, I made it to the end! Here goes.","zh":"I managed to ask about coffee! Time to ask her."},
  {"en":"Would you like to go for a walk? I can say it now. Wish me luck!","zh":"I can ask her for a walk now. Wish me luck!"}
 ],
 [
  {"en":"I lost count when she waved at me. I'm going to ask her out!","zh":"She waved and I lost count. Here goes!"},
  {"en":"Wait, she's singing along! I'll ask her out after this verse.","zh":"She's singing too! I'll ask after this verse."}
 ],
 [
  {"en":"The cab turned and my heart came out crooked. I'll give her the card anyway!","zh":"The cab turned and my heart came out crooked. I'll give it to her anyway!"},
  {"en":"I drew a smiley face. Now we both have the same grin. Here I go!","zh":"I drew a smile. Now I'm smiling too. Time to give her the card!"}
 ]
]
const REUNIONS=[
 [
  {"en":"She said yes to coffee! This time she asked me if I'd like a second cup.","zh":"She said yes to coffee! She even asked me about a refill."},
  {"en":"She took my hand on our walk. Funny how easy it was to put one foot forward.","zh":"She held my hand. Taking a step felt so easy."}
 ],
 [
  {"en":"She said yes! We counted on the way back. She took two steps for every one of mine.","zh":"She said yes! She took two steps for each of mine."},
  {"en":"She asked me out first! We're going to sing together on Friday.","zh":"She asked me first! We'll sing together on Friday."}
 ],
 [
  {"en":"She drew a crooked heart next to mine. We spent half of dinner drawing more.","zh":"She drew a crooked heart too. We kept drawing at dinner."},
  {"en":"She drew a second smiley and wrote 'Yes!' We kept the card on our dinner table.","zh":"She added a smile and said yes! We kept the card on the table."}
 ]
]

static func turn(branch:int=-1)->Dictionary:
 if branch==-1:return START
 return TURNS[branch] if branch>=0 and branch<TURNS.size() else {}

static func arrival(branch:int,detail:int)->Dictionary:
 if branch<0 or branch>=ARRIVALS.size() or detail<0 or detail>=ARRIVALS[branch].size():return {}
 return ARRIVALS[branch][detail]

static func reunion(branch:int,detail:int)->Dictionary:
 if branch<0 or branch>=REUNIONS.size() or detail<0 or detail>=REUNIONS[branch].size():return {}
 return REUNIONS[branch][detail]

# Match complete replies only. A negative or two competing suggestions should
# keep the conversation on the same question.
const REPLIES=[
 [
  "(?:(?:lets|let us|we can|we could|shall we|can we|you can) )?(?:practice|practise|rehearse)(?: it| that| the invitation| what to say)?(?: with me| together)?(?: first)?",
  "(?:(?:lets|let us|shall we|we can|we could) (?:walk|go on foot)(?: there| to the flower shop)?(?: together)?|(?:ill|i will|i can|let me) walk (?:with you|you there|you to the flower shop)|walk(?: with me| together)?)",
  "(?:(?:hop in|get in|jump in) )?(?:ill|i will|i can|let me) (?:drive|take) you(?: there| to the flower shop)?|(?:hop in|get in|jump in|lets take a (?:cab|taxi)|ill give you a ride)"
 ],
 [
  "(?:(?:would you like(?: to)?|do you want(?: to)?|want to|lets|shall we|how about) )?(?:(?:get|grab|have|getting|grabbing|having) )?(?:some |a |a cup of )?coffee(?: with me| together)?",
  "(?:(?:would you like(?: to)?|do you want(?: to)?|want to|lets|shall we|how about) )?(?:go for a walk|take a walk|going for a walk|a walk|walk)(?: with me| together)?"
 ],
 [
  "(?:(?:lets|we can|shall we|try) )?(?:count|counting)(?: our| your| the)? steps(?: together)?",
  "(?:(?:lets|we can|shall we|try) )?(?:sing|singing)(?: a song| something)?(?: with me| together)?"
 ],
 [
  "(?:(?:how about|what about|you can|you could|you should|maybe) )?(?:draw |drawing |add )?(?:a )?(?:little |small )?heart",
  "(?:(?:how about|what about|you can|you could|you should|maybe) )?(?:draw |drawing |add )?(?:a )?(?:little |small )?(?:smiley face|smiling face|happy face|smiley|smile)"
 ]
]

static func _words(text:String)->String:
 return Guard.clean(text).replace("'","")

static func match_reply(branch:int,text:String)->int:
 var question=turn(branch)
 if question.is_empty() or text.length()>120 or Guard._has(text,"[^A-Za-z'’‘ .,!?，。！？、…-]"):return -1
 var words=Guard._sub(_words(text),"^(?:(?:sure|ok|okay|yes|ben|please) )+","")
 words=Guard._sub(words," (?:please|ben|thanks|thank you)$","")
 for i in range(question.options.size()):
  if words==_words(question.options[i].en):return i
  if Guard._has(words,"^(?:"+REPLIES[branch+1][i]+")$"):return i
 return -1

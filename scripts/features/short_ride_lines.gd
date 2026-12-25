extends RefCounted

const Guard=preload("res://scripts/features/trade_guards.gd")

# The order of branches and details is part of the saved story.
const START={
 "en":"A cab to the flower shop, please! I want to ask the florist out. My legs won't move!",
 "zh":"我想打车去花店！我想约花店的她出去，可紧张得走不动了！",
 "options":[
  {"en":"Let's practice what to say.","zh":"我们先练练怎么开口。","hint":"practice"},
  {"en":"I'll walk with you.","zh":"我陪你走过去。","hint":"walk together"},
  {"en":"Hop in. I'll drive you there.","zh":"上车吧，我送你去。","hint":"drive you"}
 ]
}
const TURNS=[
 {
  "en":"I got as far as 'Would you like...' and then my mind went blank. What comes next?",
  "zh":"我说到「你愿意……」就什么都想不起来了。接下来怎么说？",
  "options":[
   {"en":"Would you like to get coffee with me?","zh":"你愿意和我喝杯咖啡吗？","hint":"get coffee"},
   {"en":"Would you like to go for a walk?","zh":"你愿意一起散个步吗？","hint":"for a walk"}
  ]
 },
 {
  "en":"Okay, one foot in front of the other. How do I stop thinking about my feet?",
  "zh":"好，左脚，右脚。怎么才能不一直想着我的脚呢？",
  "options":[
   {"en":"Let's count our steps.","zh":"我们来数脚步吧。","hint":"count steps"},
   {"en":"Sing a song with me.","zh":"和我一起唱首歌吧。","hint":"sing together"}
  ]
 },
 {
  "en":"I wrote 'Dinner tonight?' on this card. What should I draw next to it?",
  "zh":"我在卡片上写了「今晚一起吃饭吗？」旁边画点什么好？",
  "options":[
   {"en":"Draw a little heart.","zh":"画一颗小爱心。","hint":"a heart"},
   {"en":"How about a smiley face?","zh":"画个笑脸怎么样？","hint":"smiley face"}
  ]
 }
]
const ARRIVALS=[
 [
  {"en":"Would you like to get coffee with me? Hey, I made it to the end! Here goes.","zh":"你愿意和我喝杯咖啡吗？我说完了！好，我去问她。"},
  {"en":"Would you like to go for a walk? I can say it now. Wish me luck!","zh":"你愿意一起散个步吗？我会说了。祝我好运！"}
 ],
 [
  {"en":"I lost count when she waved at me. I'm going to ask her out!","zh":"她朝我一招手，我就忘了数到几了。我要去约她了！"},
  {"en":"Wait, she's singing along! I'll ask her out after this verse.","zh":"等等，她也跟着唱起来了！唱完这段我就去约她。"}
 ],
 [
  {"en":"The cab turned and my heart came out crooked. I'll give her the card anyway!","zh":"车一转弯，我的爱心就画歪了。还是把卡片送给她吧！"},
  {"en":"I drew a smiley face. Now we both have the same grin. Here I go!","zh":"我画了个笑脸。现在我和它笑得一模一样。我要去送卡片啦！"}
 ]
]
const REUNIONS=[
 [
  {"en":"She said yes to coffee! This time she asked me if I'd like a second cup.","zh":"她答应喝咖啡了！这次换她问我愿不愿意再来一杯。"},
  {"en":"She took my hand on our walk. Funny how easy it was to put one foot forward.","zh":"散步时她牵起了我的手。原来往前走一步这么容易。"}
 ],
 [
  {"en":"She said yes! We counted on the way back. She took two steps for every one of mine.","zh":"她答应了！回来时我们一起数脚步。我走一步，她走两步。"},
  {"en":"She asked me out first! We're going to sing together on Friday.","zh":"她先开口约了我！周五我们要一起去唱歌。"}
 ],
 [
  {"en":"She drew a crooked heart next to mine. We spent half of dinner drawing more.","zh":"她在我的爱心旁也画了一颗歪歪的心。晚饭吃到一半，我们还在画。"},
  {"en":"She drew a second smiley and wrote 'Yes!' We kept the card on our dinner table.","zh":"她又画了个笑脸，写上「好呀！」吃晚饭时卡片一直摆在桌上。"}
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

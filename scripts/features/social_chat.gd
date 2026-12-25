extends RefCounted

# Chat IDs are zero-based. Friendship points and dart partners use Life.PEOPLE IDs.
const English=preload("res://scripts/features/social_english.gd")
const Persona=preload("res://scripts/features/social_persona.gd")
const LEVELS=["自动","短句","日常","进阶"]
const RULES=["Use very common words and one sentence of at most 10 words.",
 "Use everyday English, at most 16 words. Ask a short follow-up when useful.",
 "Use natural conversational English, contractions and occasional idioms, at most 22 words."]
const RELATIONS=["初识","熟人","朋友","知己"]

static func memory(s,npc):
 return s.extensions.get("learning",{}).get("people",{}).get(str(npc),{})

static func stats(s):
 return s.extensions.get("learning",{}).get("chat_progress",{})

static func tier(g,npc):
 var points=g.sim.greet(npc+1)
 return 3 if points>=40 else (2 if points>=15 else (1 if points>=4 else 0))

static func level(s):
 var data=stats(s)
 var manual=int(data.get("mode",0))
 if manual>0:return manual
 var ease=int(data.get("ease",0))
 return 3 if ease>=9 else (2 if ease>=3 else 1)

static func level_label(s):
 return ("自动·" if stats(s).get("mode",0)==0 else "")+LEVELS[level(s)]

static func cycle(g):
 var data=g.sim.extension_state("learning").get_or_add("chat_progress",{})
 data.mode=(int(data.get("mode",0))+1)%4
 g.sim.dirty=true
 g.sim.save()

static func remember(m,text,day):
 var facts=English.facts(text)
 for key in facts:
  m[key]=facts[key]
  if key in ["event","plan"]:m[key+"_day"]=day

# Separate daily credit from erasable facts. Clearing a name should never
# allow another reward. A cancelled generation is not a completed exchange.
static func complete(g,npc,text,corrected):
 var learning=g.sim.extension_state("learning")
 var data=learning.get_or_add("chat_progress",{})
 var days=data.get_or_add("days",{})
 var id=str(npc)
 var count=0
 for part in text.split(" ",false):
  if part.length()>0 and part[0].to_lower()>="a" and part[0].to_lower()<="z":count+=1
 if count==0:return false
 var ease=int(data.get("ease",0))
 if corrected:ease=maxi(0,ease-2)
 elif count>=5 and (ease<6 or count>=8):ease=mini(12,ease+1)
 data.ease=ease
 var first=days.get(id,0)!=g.s.day
 if first:
  days[id]=g.s.day
  g.sim.reward(npc+1,1)
 g.sim.dirty=true
 g.sim.save()
 return first

static func opener(g,npc):
 var m=memory(g.s,npc)
 var day=int(g.s.day)
 var last=stats(g.s).get("days",{}).get(str(npc),0)
 if last<day:
  if m.get("plan_day",-1)==day-1:
   return ["Did you get to "+m.plan.replace("my bike","your bike")+"?","你昨天说的计划，今天实现了吗？"]
  if m.get("event_day",-1)==day-1:
   return ["How did it feel to "+m.event.replace("my bike","your bike")+"?","昨天聊到的那件事，感觉怎么样？"]
  var darts=g.s.extensions.get("darts",{})
  if darts.get("who",-1)==npc+1 and darts.get("played",-1)==day-1:
   return ["You scored %d yesterday! Up for another round?"%int(darts.score),"昨天你得了 %d 分！还想再来一局吗？"%int(darts.score)]
  if m.has("like") and m.get("day",day)<day and (day-int(m.day)==1 or day%3==0):
   if m.like in ["climbing","rock climbing","bouldering","swimming","running","hiking","fishing","cycling","camping","skiing"]:
    return ["Did you go "+m.like+" yesterday?","昨天去做你喜欢的运动了吗？"]
   return ["What do you like most about "+m.like+"?","之前你说过喜欢这个，最喜欢哪一点呢？"]
  if m.has("job") and day%2==0:
   return ["What's the best part of being "+m.job+"?","这份工作最让你开心的是什么？"]
 var pair=Persona.opener(npc,day)
 if npc!=15 and m.has("name") and m.name.length()<=18:
  return ["Hi, "+m.name+"! "+pair[0],"嗨，"+m.name+"！"+pair[1]]
 return pair

static func instructions(g,npc,corrected):
 var familiarity=["You just met.","You know each other a little.","You are friends.","You are close friends."][tier(g,npc)]
 if npc==15:familiarity="You are talking to your dad."
 var guide=Persona.style(npc)+" "+familiarity+" "+RULES[level(g.s)-1]
 if corrected.is_empty():
  guide+=" If needed, naturally model better English in your reply. Never lecture."
 else:
  guide+=" Respond naturally like this recast: "+corrected.reply
 return guide

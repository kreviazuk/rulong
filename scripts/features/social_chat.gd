extends RefCounted

# Chat IDs are zero-based. Friendship points and dart partners use Life.PEOPLE IDs.
const English=preload("res://scripts/features/social_english.gd")
const Persona=preload("res://scripts/features/social_persona.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Story=preload("res://scripts/features/friend_story_book.gd")
const Dates=preload("res://scripts/features/first_date_book.gd")
const Picnic=preload("res://scripts/features/picnic_book.gd")
const THANKS=[
 ["Your birthday card made me smile.","Birthday · card · smile"],
 ["Your sunflowers brightened up my kitchen.","Sunflowers · brightened · kitchen"],
 ["I'd love another slice of that strawberry cake!","Love · another · cake"]]
const LEVELS=["Auto","Short","Everyday","Advanced"]
const RULES=["Use very common words and one sentence of at most 10 words.",
 "Use everyday English, at most 16 words. Ask a short follow-up when useful.",
 "Use natural conversational English, contractions and occasional idioms, at most 22 words."]
const RELATIONS=["Just met","Acquaintance","Friends","Close friend"]

static func memory(s,npc):
 return s.extensions.get("learning",{}).get("people",{}).get(str(npc),{})

static func stats(s):
 return s.extensions.get("learning",{}).get("chat_progress",{})

static func tier(g,npc):
 var points=g.sim.greet(npc+1)
 return 3 if points>=40 else (2 if points>=15 else (1 if points>=4 else 0))

static func relation(g,npc):
 if npc==15:return "Family"
 var date=Dates.active(g.s)
 if date.get("step")=="dating" and date.who==npc+1:return Dates.relationship(g.s)
 if npc+1 in g.s.get("extensions",{}).get("daily",{}).get("parents",[]):return "Family"
 return RELATIONS[tier(g,npc)]

static func level(s):
 var data=stats(s)
 var manual=int(data.get("mode",0))
 if manual>0:return manual
 var ease=int(data.get("ease",0))
 return 3 if ease>=9 else (2 if ease>=3 else 1)

static func level_label(s):
 return ("Auto ·" if stats(s).get("mode",0)==0 else "")+LEVELS[level(s)]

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
static func complete(g,npc,text,corrected,opening=""):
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
  # A topic change or a more urgent opener leaves the thank-you for later.
  var thanks=picnic_memory(g.s,npc+1)
  if not thanks.is_empty() and thanks[0]==(opener(g,npc)[0] if opening=="" else opening):
   Picnic.recall(g.sim,npc+1)
  days[id]=g.s.day
  g.sim.reward(npc+1,1)
 g.sim.dirty=true
 g.sim.save()
 return first

static func picnic_memory(s,who):
 var gift=Picnic.memory(s,who)
 return THANKS[gift] if gift>=0 and not Picnic.recalled(s,who) else []

static func outing_memory(who,outing):
 # A return visit after a favorite has its own personal story. Otherwise
 # recall the favorite we just did instead of repeating a generic thank-you.
 if outing.get("previous")==Friends.Lines.favorite(who):
  return Friends.Returns.reply(who,int(outing.previous),int(outing.index))
 return Friends.Lines.memory(who,int(outing.kind))

static func opener(g,npc):
 var m=memory(g.s,npc)
 var day=int(g.s.day)
 var last=stats(g.s).get("days",{}).get(str(npc),0)
 if last<day:
  if npc>=0 and npc<15:
   var offer=Friends.offer(g.s)
   if offer.get("who")==npc+1 and not offer.seen:
    return Friends.Returns.invite(npc+1,offer.previous,offer.index)
   var outing=Friends.record(g.s,npc+1)
   if outing.get("day",-1)==day-1:
    return outing_memory(npc+1,outing)
  if m.get("plan_day",-1)==day-1:
   return ["Did you get to "+m.plan.replace("my bike","your bike")+"?","Did you follow through on yesterday's plan?"]
  if m.get("event_day",-1)==day-1:
   return ["How did it feel to "+m.event.replace("my bike","your bike")+"?","How do you feel about what we discussed yesterday?"]
  var darts=g.s.extensions.get("darts",{})
  if darts.get("who",-1)==npc+1 and darts.get("played",-1)==day-1:
   return ["You scored %d yesterday! Up for another round?"%int(darts.score),"You scored %d yesterday! Another round?"%int(darts.score)]
  if m.has("like") and m.get("day",day)<day and (day-int(m.day)==1 or day%3==0):
   if m.like in ["climbing","rock climbing","bouldering","swimming","running","hiking","fishing","cycling","camping","skiing"]:
    return ["Did you go "+m.like+" yesterday?","Did you play your favorite sport yesterday?"]
   return ["What do you like most about "+m.like+"?","You said you liked this. What's your favorite part?"]
  if m.has("job") and day%2==0:
   return ["What's the best part of being "+m.job+"?","What makes you happiest at work?"]
  # A morning preview leaves the letter unread, just like an invitation.
  if npc>=0 and npc<15 and g.s.get("time",720)<720 and Story.phase(g.s,npc+1)=="update" and Story.unread(g.s,npc+1):
   var choice=int(Story.record(g.s,npc+1).choice)
   return Story.Lines.get_story(npc+1).paths[choice].after
  var thanks=picnic_memory(g.s,npc+1)
  if not thanks.is_empty():return thanks
 var pair=Persona.opener(npc,day)
 if npc!=15 and m.has("name") and m.name.length()<=18:
  return ["Hi, "+m.name+"! "+pair[0],"Hi, "+m.name+"!"+pair[1]]
 return pair

static func instructions(g,npc,corrected):
 var familiarity=["You just met.","You know each other a little.","You are friends.","You are close friends."][tier(g,npc)]
 if npc==15:familiarity="You are talking to your dad."
 elif npc>=0 and npc<15 and g.s.has("extensions") and Friends.eligible(g.s,npc+1):
  # A different resident's active date is private. Never infer a relationship
  # from high friendship points, an old photograph or a planned outing.
  match Dates.phase(g.s,npc+1):
   "dating":
    familiarity={"living":"You live with your partner, the player.","engaged":"You and the player are engaged.","married":"You and the player are married."}.get(Dates.household(g.s),"You and the player are dating. Keep it gentle.")
   "accepted","booked":familiarity="You agreed to a date with the player. You are still friends."
   "decide":familiarity="You went on a date together. You are still friends until you both decide."
   "friends":familiarity="You chose to stay friends. Keep it platonic."
   _:familiarity+=" Keep it platonic."
  if npc+1 in g.s.extensions.get("daily",{}).get("parents",[]):familiarity="You are a parent of the player."
 var guide=Persona.style(npc)+" "+familiarity+" "+RULES[level(g.s)-1]
 if corrected.is_empty():
  guide+=" If needed, naturally model better English in your reply. Never lecture."
 else:
  guide+=" Respond naturally like this recast: "+corrected.reply
 return guide

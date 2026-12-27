extends SceneTree

# --headless --script res://tools/world_context_test.gd -- --smoke --coast
# Real game, in-memory life. No model, microphone, saved slots or network.
const World=preload("res://scripts/features/world_context.gd")
const Turn=preload("res://scripts/features/cafe_voice_turn.gd")
const Life=preload("res://scripts/life.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Story=preload("res://scripts/features/friend_story_book.gd")
const Dates=preload("res://scripts/features/first_date_book.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const Coaching=preload("res://scripts/features/cafe_coaching.gd")
const CafePaths=preload("res://scripts/features/cafe_path_book.gd")
const Special=preload("res://scripts/features/cafe_special_book.gd")
const SpecialLines=preload("res://scripts/features/cafe_special_lines.gd")
const Cashier=preload("res://scripts/features/cashier_coaching.gd")
const Hotel=preload("res://scripts/features/hotel_coaching.gd")
const HotelLines=preload("res://scripts/features/hotel_lines.gd")
const Developer=preload("res://scripts/features/developer_coaching.gd")
const Taxi=preload("res://scripts/features/taxi_coaching.gd")
const TaxiLines=preload("res://scripts/features/taxi_lines.gd")
var errors=0
var checks=0

func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL: ",label)

func _init():run.call_deferred()

func friend_outings():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":1}
 var like="What do you like to do together?"
 var meeting="When are we meeting?"
 var last="What did we do last time?"
 var before=g.s.duplicate(true)
 var unique=[]
 for who in range(1,21):
  var favorite=Friends.Lines.favorite(who)
  if who==16:
   check(favorite==-1 and Friends.Lines.reason(who).is_empty(),"Ruby is not a town outing partner")
   continue
  var reason=Friends.Lines.reason(who)
  var memory=Friends.Lines.memory(who,favorite)
  check(favorite in [0,1,2] and memory not in unique,"personal favorite for "+sim.PEOPLE[who])
  unique.append(memory)
  for line in [reason,memory,Friends.Lines.memory(who,(favorite+1)%3)]:
   check(line.size()==2 and line[0]!="" and line[1]!="" and line[0].split(" ",false).size()<=20,"short outing line with a hint")
  if who<=15:check(World.answer(g,who-1,like,true).pair==reason,"preference uses the right neighbor ID")
 check("don't have any plans" in World.answer(g,0,meeting).pair[1] and "haven't had an outing" in World.answer(g,0,last).pair[1],"no invented outing or appointment")
 check(g.s==before and not g.s.extensions.has(Friends.KEY),"questions never create an outing ledger")
 check(Friends.plan(sim,1,1,2),"plan flowers with Mia tomorrow")
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 before=g.s.duplicate(true)
 var planned=World.answer(g,0,"Mia, what time are we meeting?")
 check("tomorrow" in planned.pair[0] and "19:15" in planned.pair[0] and Life.EN[10] in planned.pair[0] and Life.ZH[10] in planned.pair[1],"date, venue and latest start from the saved plan")
 check("You invited me" in World.answer(g,0,"What did you invite me to do?").pair[0],"remember which friend proposed an ordinary plan")
 check("tomorrow" not in World.answer(g,1,meeting).pair[1] and Life.EN[10] not in World.Player.hint(g,1,meeting),"other people don't learn about Mia's plans")
 check(World.answer(g,0,"What’s your favourite thing to do with me?").pair==Friends.Lines.reason(1),"natural preference variant")
 check(World.Player.answer(g,0,"What do you like to do?").is_empty() and World.Player.answer(g,0,"I'd like tea. "+meeting).is_empty() and before==g.s,"leave hobbies and mixed orders alone")
 check(Friends.move(sim,1) and "today" in World.answer(g,0,"Where are we meeting?").pair[0],"rescheduling updates the reply")
 g.s.time=Friends.LATEST[1]+1
 check("reschedule" in World.answer(g,0,meeting).pair[0],"too late to begin, never promise a closed venue")
 g.s.time=480
 check(Friends.finish(sim,1,1,10,false).get("favorite",false),"complete the favorite activity")
 var bouquet=Friends.Lines.memory(1,1)
 check(bouquet[0] in World.answer(g,0,last).pair[0] and "don't have any plans" in World.answer(g,0,meeting).pair[1],"completed plan becomes a shared memory")
 check(bouquet[0] not in World.Player.hint(g,1,last) and Social.opener(g,0)!=bouquet,"no cross-person or same-day reminders")
 sim.sleep_at(3)
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 before=g.s.duplicate(true)
 check(Social.opener(g,0)==bouquet and Social.opener(g,1)!=bouquet and g.s==before,"yesterday's outing opens the first chat without writing on preview")
 Social.complete(g,0,"I enjoyed making that bouquet too.",false)
 check(Social.opener(g,0)!=bouquet and bouquet[1] in World.answer(g,0,"What did we do together last time?").pair[1],"no repeat opener after chat, memory still available")
 check(Friends.plan(sim,15,2,2) and not Friends.finish(sim,15,2,13,false).is_empty(),"Ben can also visit the museum")
 check("Art Museum" in World.answer(g,14,last).pair[0] and "Art Museum" not in World.Player.hint(g,0,last),"remember the actual activity even if it wasn't a favorite")
 sim.sleep_at(3)
 if not Friends.offer(g.s).is_empty():Friends.respond(sim,2)
 check(Friends.plan(sim,17,0,3) and Friends.valid(g.s),"Frank has a plan")
 for npc in [15,16,17,18]:
  check(World.Player.answer(g,npc,like).is_empty() and World.Player.answer(g,npc,meeting).is_empty() and "Sunset Diner" not in World.Player.hint(g,npc,meeting),"family and café guests don't share town IDs")
 var old=Life.new(false)
 var family={"sim":old,"s":old.s,"room":1}
 check(World.Player.answer(family,0,like).is_empty() and World.Player.answer(family,0,last).is_empty() and not old.s.extensions.has(Friends.KEY),"legacy family keeps existing dialogue")

func friend_invitations():
 var ask="What did you invite me to do?"
 var meet="When are we meeting?"
 var last="What did we do last time?"
 for who in range(1,16):
  var sim=Life.new(false)
  sim.choose_start("solo")
  var g={"sim":sim,"s":sim.s,"room":1}
  var npc=who-1
  var other=(npc+1)%15
  # Friday's invitation can move to a different routine on Saturday.
  g.s.day=3
  var previous=0 if who==2 else Friends.Lines.favorite(who)
  var index=Friends.scenario(g.s,who,previous)
  Friends.plan(sim,who,previous,g.s.day)
  Friends.finish(sim,who,previous,Friends.PLACES[previous],false)
  sim.sleep_at(3)
  check(Friends.offer(g.s).is_empty(),"no early invitation")
  sim.sleep_at(3)
  g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
  var offer=Friends.offer(g.s)
  check(offer.get("who")==who,"return invitation for "+Life.PEOPLE[who])
  if offer.is_empty():continue
  check(Social.opener(g,npc)==Friends.Returns.invite(who,previous,index) and not Friends.offer(g.s).seen,"friend mentions the unread invitation without marking it read")
  var before=g.s.duplicate(true)
  var invite=Friends.Returns.invite(who,previous,index)
  var proposed=Friends.Schedule.window(who,offer.kind,offer.day)
  var question=World.answer(g,npc,ask,true)
  var time=World.answer(g,npc,meet).pair
  check(question.target==-1 and question.pair==invite and invite[0] in World.Player.hint(g,npc,ask),"repeat this friend's invitation")
  check("Let me know" in time[1] and World.Places.Hours.clock(proposed.start) in time[0] and World.Places.Hours.clock(proposed.last) in time[0],"proposed hours don't confirm a meeting")
  check(World.answer(g,other,ask).pair!=invite and invite[0] not in World.Player.hint(g,other,ask),"only the sender recalls the invitation")
  check(World.Player.answer(g,npc,"Yes, "+ask).is_empty() and Friends.pending(g.s).is_empty() and before==g.s,"chat never answers an invitation for the player")
  var choice=1 if who==1 else (2 if who==15 else 0)
  if choice==1:
   g.s.time=proposed.last+1
   var later=World.answer(g,npc,meet).pair
   check("tomorrow" in later[0] and "Let me know" in later[1] and Friends.pending(g.s).is_empty(),"suggest a later day without accepting")
  check(Friends.respond(sim,choice),"answer in the invitation screen")
  if choice==2:
   check(World.answer(g,npc,ask).pair!=invite and "don't have any plans" in World.answer(g,npc,meet).pair[1],"declined invitation is no longer proposed")
   continue
  g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
  var span=Friends.window(g.s)
  var plan=Friends.pending(g.s)
  var booked=World.answer(g,npc,"What time are we meeting?").pair
  check("We're meeting" in booked[1] and Life.EN[Friends.PLACES[plan.kind]] in booked[0],"confirmed activity uses the venue, not the friend's workplace")
  check(World.Places.Hours.clock(span.start) in booked[0] and World.Places.Hours.clock(span.last) in booked[0],"confirmed hours use the accepted day")
  if choice==1:
   check("tomorrow" in booked[0] and proposed.start!=span.start,"weekend rescheduling changes the actual start")
   sim.sleep_at(3)
  g.s.time=span.start
  var reply=Friends.Lines.memory(who,plan.kind) if who==2 else Friends.Returns.reply(who,previous,index)
  check(not Friends.finish(sim,who,plan.kind,Friends.PLACES[plan.kind],false).is_empty(),"finish the return outing")
  sim.sleep_at(3)
  g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
  before=g.s.duplicate(true)
  check(Friends.valid(g.s) and Social.opener(g,npc)==reply and reply[0] in World.answer(g,npc,last).pair[0] and before==g.s,"recall the right outing the next day")
  Social.complete(g,npc,"I had a lovely time too.",false)
  check(Social.opener(g,npc)!=reply,"only open with the memory once")

func _visit(sim,who):
 var kind=Friends.Lines.favorite(who)
 check(Friends.plan(sim,who,kind,sim.s.day) and not Friends.finish(sim,who,kind,Friends.PLACES[kind],false).is_empty(),"finish an outing with "+Life.PEOPLE[who])

func friend_stories():
 var mind="What's on your mind?"
 var suggest="What did I suggest?"
 var reply="How did you respond to my suggestion?"
 var news="How did it turn out?"
 var meet="Where can we meet about it?"
 var gift="What did you give me?"
 for who in range(1,16):
  var story=Story.Lines.get_story(who)
  var npc=who-1
  var other=(npc+1)%15
  for choice in 2:
   var sim=Life.new(false)
   sim.choose_start("solo")
   var g={"sim":sim,"s":sim.s,"room":-1}
   var path=story.paths[choice]
   var label=Life.PEOPLE[who]+" / "+str(choice)
   _visit(sim,who)
   sim.sleep_at(3)
   _visit(sim,who)
   var before=g.s.duplicate(true)
   check(World.Player.answer(g,npc,mind).is_empty() and story.ask[0] not in World.Player.hint(g,npc,mind) and g.s==before,"no early disclosure "+label)
   sim.sleep_at(3)
   before=g.s.duplicate(true)
   check(World.answer(g,npc,Life.PEOPLE[who]+", what’s on your mind?",true).pair==story.ask,"personal question "+label)
   check(World.Player.answer(g,other,mind).is_empty() and World.Player.answer(g,npc,"I'd like tea. "+mind).is_empty(),"no overheard story or mixed order "+label)
   check(path.say[0] not in World.answer(g,npc,suggest).pair[0] and Story.unread(g.s,who) and g.s==before,"chat doesn't open the letter or choose an answer "+label)
   check(Story.mark_read(sim,who) and not Story.respond(sim,who,choice).is_empty(),"write back explicitly "+label)
   g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
   before=g.s.duplicate(true)
   var said=World.answer(g,npc,suggest).pair
   var response=World.answer(g,npc,reply).pair
   check(path.say[0] in said[0] and path.say[1] in said[1] and path.reply[0] in response[0] and path.reply[1] in response[1],"recall both speakers "+label)
   check(World.answer(g,npc,meet).target==-1 and path.after[0] not in World.answer(g,npc,news).pair[0] and before==g.s,"no early venue or outcome "+label)
   # Exercise the two existing openers on the day a story update arrives.
   if who==1 and choice==0:_visit(sim,who)
   sim.sleep_at(3)
   check(path.after[0] not in World.Player.hint(g,npc,news) and Social.opener(g,npc)!=path.after,"still waiting on the next day "+label)
   if who==1 and choice==1:
    if not Friends.offer(g.s).is_empty():Friends.respond(sim,2)
    _visit(sim,who)
   sim.sleep_at(3)
   g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
   before=g.s.duplicate(true)
   var opening=Social.opener(g,npc)
   if who==1 and choice==0:
    var invitation=Friends.offer(g.s)
    check(opening==Friends.Returns.invite(who,invitation.previous,invitation.index),"an unread invitation still takes precedence")
   elif who==1:
    check(opening==Friends.Lines.memory(who,Friends.Lines.favorite(who)),"yesterday's outing still comes first")
   else:check(opening==path.after,"an unread update starts the morning chat "+label)
   check(World.answer(g,npc,news).pair==path.after and path.after[0] in World.Player.hint(g,npc,news),"selected outcome only "+label)
   var place=World.answer(g,npc,meet)
   check(place.target==-1 and Life.EN[story.place] in place.pair[0] and Life.ZH[story.place] in place.pair[1],"tell the venue before offering a route "+label)
   check(path.after[0] not in World.Player.hint(g,other,news) and path.token[1] not in World.answer(g,npc,gift).pair[1],"private update and unopened keepsake "+label)
   check(Story.unread(g.s,who) and before==g.s,"questions and greetings leave the follow-up unread "+label)
   Story.mark_read(sim,who)
   before=g.s.duplicate(true)
   check(Social.opener(g,npc)!=path.after and World.answer(g,npc,meet).target==story.place and before==g.s,"optional directions without collecting "+label)
   check(not Story.collect(sim,who,story.place).is_empty(),"meet at the right venue "+label)
   g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
   before=g.s.duplicate(true)
   var token=World.answer(g,npc,gift).pair
   check(path.token[0].to_lower() in token[0] and path.token[1] in token[1] and World.answer(g,npc,"How did things work out?").pair==path.after,"remember the gift and the outcome "+label)
   check(Story.valid(g.s) and before==g.s,"read-only story after JSON round trip "+label)
 var old=Life.new(false)
 var family={"sim":old,"s":old.s,"room":1}
 var original=old.s.duplicate(true)
 for q in [mind,suggest,reply,news,meet,gift]:
  check(World.Player.answer(family,0,q).is_empty() and old.s==original,"no story on old family saves")

func _date_candidate(sim,who):
 for i in 2:
  _visit(sim,who)
  sim.sleep_at(3)
 check(Story.mark_read(sim,who) and not Story.respond(sim,who,0).is_empty(),"answer the story before dating")
 sim.sleep_at(3)
 sim.sleep_at(3)
 check(Story.mark_read(sim,who) and not Story.collect(sim,who,Story.Lines.get_story(who).place).is_empty(),"keep the story token")
 sim.reward(who,Dates.MIN_BOND)

func first_dates():
 var dating="Are we dating?"
 var couple="Are we a couple?"
 var friends="Are we friends?"
 var where="Where is our date?"
 var when="When is our date?"
 var memory="What did we do on our first date?"
 for who in range(1,16):
  var sim=Life.new(false)
  sim.choose_start("solo")
  var g={"sim":sim,"s":sim.s,"room":1}
  var npc=who-1
  var other=(npc+1)%15
  var name=Life.PEOPLE[who]
  var choice=who%2
  var line=Dates.Lines.get_date(who).paths[choice].reply
  var before=g.s.duplicate(true)
  var stranger=Social.instructions(g,other,{})
  check("not dating" in World.answer(g,npc,dating).pair[0] and "haven't" in World.answer(g,npc,memory).pair[0],"no invented date "+name)
  check("White Sand Beach" not in World.Player.hint(g,npc,where) and before==g.s and not g.s.extensions.has(Dates.KEY),"locked chat creates no romantic record")
  _date_candidate(sim,who)
  check(Dates.express(sim,who,true),"agree to a date "+name)
  before=g.s.duplicate(true)
  var unscheduled=World.answer(g,npc,when,true)
  check(unscheduled.target==-1 and "time menu" in unscheduled.pair[1] and "choose a day" in unscheduled.pair[1],"no invented day before booking")
  check("still friends" in World.answer(g,npc,couple).pair[0] and "still friends" in Social.instructions(g,npc,{}) and before==g.s,"accepting a date doesn't start a relationship "+name)
  check(Dates.book(sim,who,g.s.day+1),"make a date")
  check("White Sand Beach" in World.answer(g,npc,"Where are we meeting?").pair[0] and "White Sand Beach" not in World.Player.hint(g,other,"When are we meeting?"),"meeting question remembers only our date")
  check(Friends.plan(sim,who,1,g.s.day+1),"two independent plans")
  g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
  before=g.s.duplicate(true)
  var plan=World.answer(g,npc,name+", where is our date?",true)
  check(plan.target==-1 and "White Sand Beach" in plan.pair[0] and "tomorrow" in plan.pair[1] and "time menu" in plan.pair[1],"private meeting without a route "+name)
  check("16:00" in plan.pair[0] and "18:30" in plan.pair[0] and plan.pair[0] in World.Player.hint(g,npc,when),"date window from the saved booking")
  check("still friends" in World.answer(g,npc,dating).pair[0] and "still friends" in World.answer(g,npc,friends).pair[0],"booking isn't dating")
  check("Flower Shop" in World.answer(g,npc,"Where are we meeting?").pair[0] and "White Sand Beach" not in World.answer(g,npc,"What did we do last time?").pair[0],"ordinary plans and memories stay separate")
  check("Day " in World.answer(g,npc,"What's today's date?").pair[1] and World.Player.answer(g,npc,"I'd like tea. "+when).is_empty(),"calendar date and mixed order stay separate")
  check(World.Player.answer(g,other,name+", "+when).is_empty() and "White Sand Beach" not in World.Player.hint(g,other,where),"another speaker cannot see the date")
  check(Social.instructions(g,other,{})==stranger and before==g.s,"planning never leaks or writes "+name)
  sim.sleep_at(3)
  g.s.time=Dates.LAST
  check("today" in World.answer(g,npc,"What time is our date?").pair[0],"last start minute included")
  g.s.time+=1
  check("reschedule" in World.answer(g,npc,when).pair[0],"missed date after the last minute")
  sim.sleep_at(3)
  check("reschedule" in World.answer(g,npc,where).pair[0],"stale date after sleeping")
  check(Dates.book(sim,who,g.s.day) and Dates.wait_until(sim,who),"move date explicitly")
  check(Dates.finish(sim,who,choice,true),"meet at the beach "+name)
  g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
  before=g.s.duplicate(true)
  var recall=World.answer(g,npc,memory,true)
  check(recall.target==-1 and line[0] in recall.pair[0] and line[1] in recall.pair[1] and line[0] in World.Player.hint(g,npc,memory),"first photo matches the actual activity "+name)
  check("still friends" in World.answer(g,npc,couple).pair[0] and "still friends" in Social.instructions(g,npc,{}) and before==g.s,"chat cannot make the relationship decision")
  check(Dates.decide(sim,who,true),"become a couple explicitly")
  before=g.s.duplicate(true)
  for q in [dating,couple,friends]:
   check("we're dating" in World.answer(g,npc,q,true).pair[0] and "dating" in World.answer(g,npc,q).pair[1],"partner knows the relationship "+name)
  check("player are dating" in Social.instructions(g,npc,{}) and Social.instructions(g,other,{})==stranger,"only this person sees the dating prompt")
  check("couple" in World.answer(g,npc,"How close are we?").pair[0] and "couple" not in World.answer(g,other,"How close are we?").pair[0],"relationship answer matches contact label")
  check(line[0] not in World.Player.hint(g,other,memory) and "White Sand Beach" not in World.answer(g,other,memory).pair[0] and "not dating" in World.answer(g,other,couple).pair[0],"no private photo or relationship for another speaker")
  check(World.Player.answer(g,npc,"Are you dating "+Life.PEOPLE[other+1]+"?").is_empty() and before==g.s,"no third-person disclosure or writes")
  check(Dates.decide(sim,who,false),"return to friendship")
  before=g.s.duplicate(true)
  check("stay friends" in World.answer(g,npc,couple).pair[0] and "stay friends" in Social.instructions(g,npc,{}),"no longer dating")
  check(World.answer(g,npc,memory).pair==recall.pair and before==g.s,"the first photo stays with friends")
  sim.sleep_at(3)
  check("not dating" in World.answer(g,npc,dating).pair[0] and World.answer(g,npc,memory).pair==recall.pair,"friendship persists across days")
  if who==1:
   check(Dates.express(sim,who,true) and Dates.book(sim,who,g.s.day) and Dates.wait_until(sim,who),"another date by mutual choice")
   check(Dates.finish(sim,who,1-choice,true) and World.answer(g,npc,memory).pair==recall.pair,"later choices never replace the first photograph")
 date_privacy()

func date_privacy():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":1}
 _date_candidate(sim,1)
 check(Dates.express(sim,1,true) and Dates.book(sim,1,g.s.day) and Dates.decide(sim,1,false),"cancel before meeting")
 var initial=g.s.duplicate(true)
 check("no date planned" in World.answer(g,0,"Where is our date?").pair[1] and "haven't gone on a date" in World.answer(g,0,"What was our first date like?").pair[1] and initial==g.s,"no stale booking or photo after cancellation")
 # Frank's town ID would overlap the first cafe guest without a strict chat ID check.
 _date_candidate(sim,17)
 check(Dates.express(sim,17,true) and Dates.book(sim,17,g.s.day),"Frank has a separate date")
 initial=g.s.duplicate(true)
 var old=Life.new(false)
 var family={"sim":old,"s":old.s,"room":1}
 var legacy=old.s.duplicate(true)
 for q in ["Are we a couple?","Are we dating?","Where is our date?","What did we do on our first date?"]:
  for npc in [15,16,17,18]:
   check(World.Player.answer(g,npc,q).is_empty() and "White Sand Beach" not in World.Player.hint(g,npc,q),"Ruby and cafe guests have no dating dialogue")
  check(World.Player.answer(family,0,q).is_empty(),"family mode keeps the original conversation")
 check("daughter" in World.Player.answer(family,15,"Are we friends?").pair[0] and "your dad" in Social.instructions(family,15,{}),"Ruby's family greeting")
 check(old.s==legacy and initial==g.s,"excluded speakers never mutate either save")

func coaching():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":0}
 var last="How did I do on my last shift?"
 var practice="What should I practice?"
 check("interview" in World.answer(g,0,last).pair[0],"Mia suggests the interview")
 g.s.employed=true
 check("customer service" in World.answer(g,0,practice).pair[1] and not g.s.extensions.has(Coaching.KEY),"no made-up shift or new ledger")
 g.s.day=2
 g.s.extensions.careers={"barista":{"shifts":1,"perfect":0,"points":1}}
 for i in 3:
  var r={"shifts":1,"day":1,"hits":[1,1,1],"guests":["Sam","Kim","Iris"],"issues":["","",""],"together":0}
  r.hits[i]=0
  r.issues[i]=["reply","tray","both"][i]
  g.s.extensions[Coaching.KEY]=r
  var before=g.s.duplicate(true)
  var feedback=World.answer(g,0,last)
  var tip=World.answer(g,0,"Mia, what should I practise next?",true)
  check(feedback.target==-1 and r.guests[i] in feedback.pair[0] and "2 of 3" in feedback.pair[0],"recall the right customer")
  check(("reply" in feedback.pair[0])==(i!=1) and ("tray" in feedback.pair[0])==(i!=0),"distinguish response and tray mistakes")
  check(r.guests[i] in tip.pair[0] and ["special requests","changes","apologize"][i] in tip.pair[1],"recommend the skill to practice")
  var fact=World.Player.hint(g,0,"Tell me about my last shift. secret-text")
  check(r.guests[i] in fact and fact.length()<=180 and "secret" not in fact,"bounded, controlled Mia hint")
  check(r.guests[i] not in World.Player.hint(g,1,last) and r.guests[i] not in World.Player.hint(g,0,"Any pastries?"),"no shift memory for other people or topics")
  check(Coaching.valid(g.s) and g.s==before,"valid shift, read-only feedback")
 var record=g.s.extensions[Coaching.KEY]
 record.hits[2]=1
 record.issues[2]=""
 g.s.extensions.careers.barista={"shifts":1,"perfect":1,"points":2}
 check("all three" in World.answer(g,0,"How was my last shift?").pair[0],"perfect service shift")
 check(World.Player.answer(g,1,last).is_empty() and World.Player.answer(g,0,"I'd like a latte. "+practice).is_empty(),"Mia only, no mixed order")
 var old=Life.new(false)
 var family={"sim":old,"s":old.s,"room":0}
 check(World.Player.answer(family,0,last).is_empty() and not old.s.extensions.has(Coaching.KEY),"legacy family unaffected")

func cafe_paths():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":0}
 var choice="Which path did I choose?"
 var lab="How am I doing in drink development?"
 var lead="How am I doing in store management?"
 var last="How was my last shift?"
 var practice="What should I practice?"
 check("interview" in World.answer(g,0,choice).pair[0],"interview before a path choice")
 g.s.employed=true
 g.s.extensions.erase("careers")
 check("first promotion" in World.answer(g,0,choice).pair[0],"apprentices have no path yet")
 g.s.day=5
 g.s.orders=9
 var before=g.s.duplicate(true)
 check("choose between" in World.answer(g,0,choice).pair[1] and g.s==before,"old order totals unlock paths without creating records")
 var paths={"active":"lab","lab":{"shifts":0,"perfect":0},"lead":{"shifts":0,"perfect":0},"last":{}}
 g.s.extensions[CafePaths.KEY]=paths
 g.s.extensions.careers={"barista":{"shifts":3,"perfect":0,"points":3}}
 g.s.extensions[Coaching.KEY]={"shifts":1,"day":2,"hits":[1,0,1],"guests":["Sam","Kim","Iris"],"issues":["","reply",""],"together":0}
 check("Drink design" in World.answer(g,0,choice).pair[1] and "haven't tried" in World.answer(g,0,lab).pair[1],"a choice is not a completed shift")
 check("Kim" in World.answer(g,0,last).pair[0],"choosing a path preserves the previous service shift")
 paths.lab={"shifts":2,"perfect":1}
 paths.active="lead"
 paths.last={"day":4,"path":"lab","index":1,"issues":[false,true,false],"serial":5}
 g.s.extensions.careers.barista={"shifts":5,"perfect":1,"points":6}
 before=g.s.duplicate(true)
 check("store management" in World.answer(g,0,"Mia, "+choice).pair[0] and "2 drink development shifts, 1 without" in World.answer(g,0,lab).pair[0],"switching keeps separate path totals")
 var review=World.answer(g,0,last)
 check("drink development" in review.pair[0] and "2 of 3" in review.pair[0] and CafePaths.STEPS.lab[1] in review.pair[1],"review the actual shift after switching paths")
 var line=CafePaths.lesson("lab",1).answers[0]
 var tip=World.answer(g,0,practice,true)
 check(line[0] in tip.pair[0] and line[1] in tip.pair[1],"Mia practices the real recipe change")
 check("Kim" in World.answer(g,0,"How was my last service shift?").pair[0],"can still ask about service explicitly")
 var fact=World.Player.hint(g,0,"Tell me about my last shift. secret-text")
 check("drink development" in fact and "secret" not in fact and fact.length()<=180,"only controlled review facts enter the hint")
 check("store management" in World.Player.hint(g,0,choice) and "store management" not in World.Player.hint(g,0,"Kai, "+choice),"only Mia can discuss the chosen path")
 for npc in [1,2,3,9,14,16]:
  check(World.Player.answer(g,npc,choice).is_empty() and World.Player.answer(g,npc,lab).is_empty() and "drink development" not in World.Player.hint(g,npc,lab),"no other NPC knows the cafe path")
 check(World.Player.answer(g,0,"I'd like a latte. "+choice).is_empty() and CafePaths.valid(g.s) and g.s==before,"valid lab shift, no mixed order or side effects")
 paths.last.issues=[true,false,false]
 check("base and syrup" in World.answer(g,0,practice).pair[1],"practice the first sample when needed")
 paths.lead={"shifts":2,"perfect":1}
 paths.last={"day":5,"path":"lead","index":1,"issues":[false,false,false],"serial":7}
 g.s.extensions.careers.barista={"shifts":7,"perfect":2,"points":9}
 check("2 store management shifts, 1 without" in World.answer(g,0,lead).pair[0] and "all three" in World.answer(g,0,last).pair[0],"perfect management shift and totals")
 check(CafePaths.lesson("lead",1).answers[0][0] in World.answer(g,0,practice).pair[0],"practise the actual coaching line")
 paths.last.issues[2]=true
 paths.lead.perfect=0
 g.s.extensions.careers.barista={"shifts":7,"perfect":1,"points":8}
 check(CafePaths.STEPS.lead[2] in World.answer(g,0,practice).pair[1],"target the tray check after a mistake")
 g.s.extensions.careers.barista={"shifts":8,"perfect":1,"points":9}
 g.s.extensions[Coaching.KEY]={"shifts":2,"day":5,"hits":[2,0,2],"guests":["Sam","Ava","Iris"],"issues":["","tray",""],"together":0}
 check(Coaching.valid(g.s) and CafePaths.valid(g.s) and "Ava" in World.answer(g,0,last).pair[0] and "Ava" in World.answer(g,0,practice).pair[0],"later service on the same day takes priority")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":0},0,choice).is_empty(),"legacy family does not use career paths")

func _special_sale(sim,pay,i,guest,issue):
 var tickets=[{"guest":guest,"issue":issue},{"guest":"Kim","issue":""},{"guest":"Iris","issue":""}]
 Coaching.finish(sim,pay,tickets,-1)
 check(Special.finish(sim,pay,i,guest,issue),"settle a real guest special with the service shift")

func cafe_specials():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":0}
 var menu="What's today's special?"
 var sales="How many specials have we sold today?"
 var review="What did the last customer think of the special?"
 var price="$%d"%Special.PRICE
 var before=g.s.duplicate(true)
 check("develop a drink" in World.answer(g,0,menu).pair[1] and before==g.s,"no special or new ledger before research")
 g.s.day=3
 g.s.employed=true
 g.s.orders=9
 CafePaths.choose(sim,"lab")
 for i in 2:sim.careers.finish(sim,"barista",3,3,CafePaths.finish.bind("lab",i,[false,false,false]))
 sim.sleep_at(3)
 check("haven't put a special" in World.answer(g,0,menu).pair[1],"a tested recipe is not automatically listed")
 check(Special.select(sim,1),"list the second recipe")
 before=g.s.duplicate(true)
 for q in ["I'd like today's special.","Could I get one orange cold brew, please?","How much for an orange cold brew, please?"]:
  var preview=World.answer(g,0,q)
  check(preview.get("special")==1 and preview.special_day==g.s.day and price in preview.pair[0],"preview exact daily recipe "+q)
 check("isn't available" in World.answer(g,0,"Can I get an iced maple latte?").pair[1],"no basic latte quote for unavailable recipe")
 for q in ["I'd like a cold brew.","I'd like a latte and an orange cold brew.","I don't want today's special."]:
  check(not World.answer(g,0,q).has("special"),"keep other requests out of special preview")
 for q in [menu,"MIA, WHAT’S TODAY’S SPECIAL?","What's the special today?","What is the special of the day?","Do you have a special today?","Any specials today?"]:
  var answer=World.answer(g,0,q)
  check(answer.target==-1 and Special.Lab.NAMES[1].to_lower() in answer.pair[0] and price in answer.pair[0] and Special.Lab.TITLES[1] in answer.pair[1],"actual special and price for "+q)
 check("0 cups" in World.answer(g,0,sales).pair[0] and "Nobody has tried" in World.answer(g,0,review).pair[1],"no invented sales or feedback")
 check("drink development" in World.answer(g,0,"How was my last shift?").pair[0] and g.s==before,"listing questions leave lab history intact")
 sim.careers.finish(sim,"barista",3,3,_special_sale.bind(1,"Sam",""))
 check("1 cup" in World.answer(g,0,"How many specials did we sell today?").pair[0],"a single guest purchase")
 check(SpecialLines.feedback(1,"")[0] in World.answer(g,0,"How did our last guest like today's special?").pair[0],"first guest's own words")
 sim.careers.finish(sim,"barista",2,3,_special_sale.bind(1,"Lena","tray"))
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 before=g.s.duplicate(true)
 check(Special.valid(g.s) and "cups sold today · 2" in World.answer(g,0,sales).pair[1],"guest sales survive JSON number conversion")
 var words=SpecialLines.feedback(1,"tray")
 var opinion=World.answer(g,0,review,true).pair
 check("Lena" in opinion[0] and words[0] in opinion[0] and words[1] in opinion[1],"latest guest and actual correction")
 check("tray" in World.answer(g,0,"How was my last shift?").pair[0],"Mia can still review the full service shift")
 var fact=World.Player.hint(g,0,review+" secret-text")
 check(words[0] in fact and "secret" not in fact and fact.length()<=180,"bounded local feedback without user text")
 check("2 cups" in World.Player.hint(g,0,sales) and price in World.Player.hint(g,0,menu),"local sales and menu facts")
 for npc in [1,2,3,9,11,14,16]:
  check(World.Player.answer(g,npc,menu).is_empty() and World.Player.answer(g,npc,sales).is_empty() and words[0] not in World.Player.hint(g,npc,review),"no other NPC reads Mia's special ledger")
 for q in ["I'd like today's special.","Can I get a large iced latte?","What is the dinner special?","I'd like a latte. "+menu]:
  check(World.Player.answer(g,0,q).is_empty(),"special questions do not capture orders or dinner")
 check(before==g.s,"special questions never change the order, sales or business day")
 sim.sleep_at(3)
 check("haven't put a special" in World.answer(g,0,menu).pair[1] and "None sold" in World.answer(g,0,sales).pair[1],"daily listing and sales expire")
 Special.select(sim,0)
 var past=World.answer(g,0,review).pair[1]
 check("Day 4" in past and Special.Lab.TITLES[1] in past and words[1] in past,"last guest refers to the actual drink and day")
 check("Nobody has tried" in World.answer(g,0,"What did the last customer think of today’s special?").pair[1],"do not reuse yesterday's review for a new special")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":0},0,menu).is_empty(),"legacy family keeps its previous dialogue")

func cashier_coaching():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var store={"day":2,"cart":{"apple":1}}
 var g={"sim":sim,"s":sim.s,"room":2,"venues":{"market":store}}
 var last="How did I do on my last shift?"
 var exam="Did I pass my assessment?"
 var practice="What should I practice?"
 var before=g.s.duplicate(true)
 check("interview" in World.answer(g,2,last).pair[0] and g.s==before,"Kai suggests a cashier interview without adding a ledger")
 g.s.day=2
 g.s.extensions.careers={"cashier":{"shifts":1,"perfect":0,"points":1}}
 check("cashier shift" in World.answer(g,2,practice).pair[0] and not g.s.extensions.has(Cashier.KEY),"no invented progress for an existing cashier")
 var r={"shifts":1,"day":1,"issues":[[],[],[]],"help":[false,false,false],"exam":-1,"passes":0}
 g.s.extensions[Cashier.KEY]=r
 for code in Cashier.LABELS:
  r.issues[1]=[code]
  before=g.s.duplicate(true)
  var result=World.answer(g,2,"Kai, how was my last cashier shift?",true)
  var drill=World.answer(g,2,"What should I practise for my next market shift?")
  check(result.target==-1 and "2 of 3" in result.pair[0] and Cashier.LABELS[code] in result.pair[1],"review "+code)
  check(Cashier.LABELS[code] in drill.pair[1] and "Practice saying" in drill.pair[0],"drill "+code)
  var hint=World.Player.hint(g,2,"Tell me about my last market shift. secret-text")
  check(result.pair[0] in hint and hint.length()<=180 and "secret" not in hint,"controlled Kai hint for "+code)
  check(sim.valid(g.s) and before==g.s,"read-only cashier feedback")
 r.issues[1]=["short","coupon"]
 r.issues[2]=["extra"]
 var review=World.answer(g,2,last)
 check("1 of 3" in review.pair[0] and "Too little" in review.pair[1],"multiple errors on a single checkout count once")
 check("Regular cashier shift" in World.answer(g,2,exam).pair[1],"ordinary shift is not a failed assessment")
 r.exam=3
 check("Too little" in World.answer(g,2,exam).pair[1],"a till mistake prevents passing")
 r.issues=[[],[],[]]
 r.help[0]=true
 check("help" in World.answer(g,2,exam).pair[1] and "without my help" in World.answer(g,2,practice).pair[1],"help prevents passing")
 r.help[0]=false
 r.exam=2
 check("2 of 3" in World.answer(g,2,exam).pair[0] and "trouble paying" in World.answer(g,2,practice).pair[1],"scenario assessment is separate")
 r.exam=3
 r.passes=1
 g.s.extensions.careers.cashier={"shifts":1,"perfect":1,"points":2}
 before=g.s.duplicate(true)
 check("Yes!" in World.answer(g,2,"Did I pass my cashier assessment?").pair[1] and sim.valid(g.s),"all assessment conditions met")
 check("on your own" in World.Player.hint(g,2,exam) and "on your own" not in World.Player.hint(g,2,"Any offers?"),"assessment facts only when relevant")
 check(World.Player.answer(g,0,"How was my last market shift?").is_empty() and World.Player.answer(g,2,"How was my last café shift?").is_empty(),"no cross-job recall")
 check("on your own" in World.answer(g,2,"How was my last shift at Fresh Market?").pair[0] and "on your own" not in World.Player.hint(g,2,"How was my last shift at Maple Café?"),"explicit workplace in shift question")
 check(World.Player.answer(g,0,exam).is_empty() and World.Player.answer(g,3,"Did I pass my cashier assessment?").is_empty(),"cashier assessment belongs to Kai")
 check(World.answer(g,2,"Where is the cashier?").get("aisle")==12 and World.answer(g,2,"How much is an apple?").get("product")=="apple","directions and shopping still work")
 check(g.s==before and store.cart=={"apple":1},"questions do not change the job, wallet or shopping cart")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":2},2,exam).is_empty(),"no assessment in family mode")

func hotel_coaching():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":3}
 var last="How did I do on my last shift?"
 var exam="Did I pass my assessment?"
 var practice="What should I practice?"
 var before=g.s.duplicate(true)
 check("front desk interview" in World.answer(g,3,last).pair[0] and g.s==before,"Olivia invites a new player to interview")
 g.s.day=2
 g.s.extensions.careers={"hotel":{"shifts":1,"perfect":0,"points":1}}
 check("front desk" in World.answer(g,3,exam).pair[1] and not g.s.extensions.has(Hotel.KEY),"no assessment invented for a legacy hire")
 var r={"shifts":1,"day":1,"cases":["arrival","twin","noise"],"issues":["","",""],"help":[false,false,false],"exam":false,"passes":0}
 g.s.extensions[Hotel.KEY]=r
 for i in 3:
  r.issues=["","",""]
  r.issues[i]="reply"
  g.s.extensions.careers.hotel={"shifts":1,"perfect":1,"points":2}
  for key in Hotel.GROUPS[i]:
   r.cases[i]=key
   before=g.s.duplicate(true)
   var review=World.answer(g,3,"Olivia, how was my last front desk shift?",true)
   var line=World.answer(g,3,"What should I practise for my next hotel shift?")
   check(review.target==-1 and "2 of 3" in review.pair[0] and Hotel.TOPICS[i] in review.pair[1],"remember the English retry for "+key)
   check(HotelLines.CASES[key].answers[0][0] in line.pair[0],"practice the actual situation for "+key)
   check(sim.valid(g.s) and g.s==before,"English corrections leave room scores and memory intact")
  r.issues[i]="room"
  g.s.extensions.careers.hotel={"shifts":1,"perfect":0,"points":1}
  var advice=World.answer(g,3,practice)
  check(advice.pair==Hotel.TIPS[i] and "the form" in World.answer(g,3,last).pair[1],"practice the right form check")
 check("Regular front desk shift" in World.answer(g,3,exam).pair[1],"a normal shift is not a failed exam")
 r.exam=true
 r.issues=["","","both"]
 var result=World.answer(g,3,"Did I pass my inn assessment?")
 check("Not this time" in result.pair[1] and "reply and the form" in result.pair[1],"both mistakes affect the assessment")
 r.issues=["reply","",""]
 g.s.extensions.careers.hotel={"shifts":1,"perfect":1,"points":2}
 check("Not this time" in World.answer(g,3,exam).pair[1] and sim.valid(g.s),"clean forms alone do not pass")
 r.issues=["","",""]
 r.help[1]=true
 check("help" in World.answer(g,3,exam).pair[1] and "I helped" in World.answer(g,3,last).pair[0],"assisted front desk shift")
 r.help[1]=false
 r.passes=1
 before=g.s.duplicate(true)
 check("Yes!" in World.answer(g,3,"Did I pass my promotion assessment at Harbor Inn?").pair[1] and sim.valid(g.s),"independent front desk assessment")
 check("on your own" in World.answer(g,3,"How was my last shift at the hotel?").pair[0],"explicit workplace")
 var hint=World.Player.hint(g,3,"Please tell me about my last Harbor Inn shift. secret-text")
 check("front desk" in hint and "secret" not in hint and hint.length()<=180,"controlled Olivia hint")
 for npc in [0,2]:
  check(World.Player.answer(g,npc,"How was my last inn shift?").is_empty() and "on your own" not in World.Player.hint(g,npc,"Did I pass my hotel assessment?"),"no inn memory outside Olivia")
 for wrong in ["How was my last barista shift?","Kai, what should I practice?","Did I pass my assessment at Fresh Market?"]:
  check(World.Player.answer(g,3,wrong).is_empty() and "on your own" not in World.Player.hint(g,3,wrong),"Olivia respects the named coworker or job")
 check("free" in World.answer(g,3,"Where can I stay tonight?").pair[0] and g.s==before,"lodging questions and progress unaffected")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":3},3,last).is_empty(),"no hotel shift feedback in family mode")

func developer_coaching():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":9}
 var last="How did I do on my last shift?"
 var practice="What should I practice?"
 var exam="Did I pass my assessment?"
 var before=g.s.duplicate(true)
 check("developer interview" in World.answer(g,9,last).pair[0] and g.s==before,"Rosa suggests an interview before hiring")
 g.s.extensions.careers={"developer":{"shifts":1,"points":1,"perfect":0}}
 check("developer shift" in World.answer(g,9,exam).pair[0] and not g.s.extensions.has(Developer.KEY),"no made-up assessment on a legacy job")
 var r={"day":1,"shifts":1,"passes":0,"exam":false,"ticket":0,"issues":["change"],"help":[false,false,false]}
 g.s.extensions[Developer.KEY]=r
 check("Regular developer shift" in World.answer(g,9,exam).pair[1],"ordinary developer shift")
 for i in Developer.Lines.CHANGES.size():
  g.s.day=i+2
  r.day=i+1
  r.shifts=i+1
  r.ticket=i
  g.s.extensions.careers.developer={"shifts":i+1,"perfect":1,"points":i+2}
  before=g.s.duplicate(true)
  var ticket=Developer.Lines.revised(i)
  var review=World.answer(g,9,"Rosa, how was my last software developer shift?",true)
  var drill=World.answer(g,9,"What should I practise for my next programming shift?")
  check(review.target==-1 and ticket.title in review.pair[0] and ticket.zh in review.pair[1] and "4 of 5" in review.pair[0],"recall ticket "+str(i))
  check(Developer.practice(r)[0] in drill.pair[0] and Developer.TOPICS.change in drill.pair[1],"practice revised requirements "+str(i))
  check(sim.valid(g.s) and before==g.s,"ticket history is valid and read-only")
 r.exam=true
 r.day=1
 r.shifts=1
 r.ticket=0
 for step in Developer.TOPICS:
  r.issues=[step]
  var perfect=1 if step in ["change","review"] else 0
  g.s.extensions.careers.developer={"shifts":1,"perfect":perfect,"points":1+perfect}
  var result=World.answer(g,9,"Did I pass my developer assessment?")
  check("Not this time" in result.pair[1] and Developer.TOPICS[step] in result.pair[1],"assessment retry at "+step)
  check(Developer.practice(r)[0] in World.answer(g,9,practice).pair[0],"targeted developer drill for "+step)
 r.issues=["change","edit","review"]
 check("2 of 5" in World.answer(g,9,"How did I do on my last ticket?").pair[0],"count each step only once")
 r.issues=[]
 g.s.extensions.careers.developer={"shifts":1,"perfect":1,"points":2}
 for i in Developer.ASSISTED.size():
  r.help[i]=true
  var step=Developer.ASSISTED[i]
  check(Developer.TOPICS[step] in World.answer(g,9,last).pair[1] and "help" in World.answer(g,9,exam).pair[1],"assisted stage "+step)
  r.help[i]=false
 r.passes=1
 before=g.s.duplicate(true)
 check("Passed!" in World.answer(g,9,"Did I pass my promotion assessment at the public library?").pair[1] and sim.valid(g.s),"all five steps done independently")
 var hint=World.Player.hint(g,9,"Tell me about my last coding shift. secret-text")
 check("five steps" in hint and "secret" not in hint and hint.length()<=180,"controlled Rosa hint")
 for npc in [0,2,3,14]:
  check(World.Player.answer(g,npc,"How was my last programmer shift?").is_empty() and "five steps" not in World.Player.hint(g,npc,"Did I pass my developer exam?"),"Rosa's work stays with Rosa")
 for wrong in ["Ben, what should I practice?","How was my last cashier shift?","Did I pass my exam at Harbor Inn?"]:
  check(World.Player.answer(g,9,wrong).is_empty() and "five steps" not in World.Player.hint(g,9,wrong),"Rosa ignores other roles")
 check("three-hour shift" in World.answer(g,9,"Can I work here today?").pair[0] and g.s==before,"asking about availability still works")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":9},9,last).is_empty(),"legacy family has no developer feedback")

func taxi_coaching():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var g={"sim":sim,"s":sim.s,"room":14}
 var last="How did I do on my last shift?"
 var exam="Did I pass my assessment?"
 var practice="What should I practice?"
 var before=g.s.duplicate(true)
 check("taxi driver interview" in World.answer(g,14,last).pair[0] and g.s==before,"Ben suggests interviewing before driving")
 g.s.day=2
 g.s.extensions.careers={"taxi":{"shifts":1,"perfect":0,"points":1}}
 check("taxi shift" in World.answer(g,14,practice).pair[0] and not g.s.extensions.has(Taxi.KEY),"no invented trips for a legacy driver")
 var change={"kind":"change","variant":0,"pickup":1,"original":2,"stop":10,"issues":["request"],"help":false,"steps":3,"limit":0}
 var via={"kind":"via","variant":0,"pickup":6,"original":11,"stop":0,"issues":[],"help":false,"steps":6,"limit":0}
 var train={"kind":"train","variant":0,"pickup":0,"original":14,"stop":14,"issues":[],"help":false,"steps":5,"limit":5}
 var r={"day":1,"shifts":1,"exam":false,"passes":0,"trips":[change]}
 g.s.extensions[Taxi.KEY]=r
 check("Regular taxi shift" in World.answer(g,14,exam).pair[1] and sim.valid(g.s),"ordinary taxi shift")
 check("Fresh Market" in World.answer(g,14,last).pair[0] and World.answer(g,14,practice).pair==Taxi.TIPS.change,"recall original destination, not replacement")
 change.issues=["reply"]
 check("drop-off" in World.answer(g,14,last).pair[0] and "receipt" in World.answer(g,14,practice).pair[1],"distinct drop-off response")
 change.issues=[]
 check("whole taxi trip" in World.answer(g,14,"How was my last shift at Bay Station?").pair[0],"single clean ride")
 r.trips=[change,via]
 check("2 taxi trips" in World.answer(g,14,last).pair[0],"two ordinary rides")
 r.trips=[change,via,train]
 r.exam=true
 for trip in r.trips:
  trip.issues=["update"]
  for variant in 2:
   trip.variant=variant
   before=g.s.duplicate(true)
   var review=World.answer(g,14,"Ben, how was my last taxi shift?",true)
   var drill=World.answer(g,14,"What should I practise for my next cab shift?")
   check(review.target==-1 and Taxi.LABELS[trip.kind] in review.pair[1] and Life.ZH[trip.stop] in review.pair[1],"remember the right stop for "+trip.kind)
   check("Not this time" in World.answer(g,14,exam).pair[1],"a route dialogue retry prevents passing")
   check(TaxiLines.CASES[trip.kind][variant].answers[0][0] in drill.pair[0],"repeat the specific English answer")
   check(sim.valid(g.s) and g.s==before,"no effect on routes or shift results")
  trip.issues=[]
 train.issues=["late"]
 train.steps=7
 var hint=World.Player.hint(g,14,"Tell me about my last taxi shift. secret-text")
 check("7 road segments" in hint and "5" in hint and "secret" not in hint and hint.length()<=180,"only controlled route facts reach Ben")
 check("Not this time" in World.answer(g,14,exam).pair[1] and World.answer(g,14,practice).pair==Taxi.TIPS.train,"route limit affects assessment and advice")
 train.issues=[]
 train.steps=5
 via.help=true
 check("help" in World.answer(g,14,exam).pair[1] and "trip 2" in World.answer(g,14,last).pair[0],"a hint prevents passing")
 via.help=false
 r.passes=1
 g.s.extensions.careers.taxi={"shifts":1,"perfect":1,"points":2}
 before=g.s.duplicate(true)
 check("Yes!" in World.answer(g,14,"Did I pass my taxi driver assessment?").pair[1] and sim.valid(g.s),"passed taxi assessment")
 for npc in [0,2,3]:
  check(World.Player.answer(g,npc,"How was my last taxi shift?").is_empty() and "on your own" not in World.Player.hint(g,npc,"Did I pass my taxi assessment?"),"no Ben feedback for another coworker")
 for wrong in ["How was my last shift at Harbor Inn?","Kai, did I pass my assessment?","What should I practice for my next cafe shift?"]:
  check(World.Player.answer(g,14,wrong).is_empty() and "on your own" not in World.Player.hint(g,14,wrong),"Ben ignores unrelated coworkers and jobs")
 check(World.Player.answer(g,14,"Where is Bay Station?").is_empty() and before==g.s,"directions are separate from taxi history")
 var old=Life.new(false)
 check(World.Player.answer({"sim":old,"s":old.s,"room":14},14,last).is_empty(),"no taxi feedback for legacy family")

func run():
 if not ("--smoke" in OS.get_cmdline_user_args() and "--coast" in OS.get_cmdline_user_args()):
  quit(2)
  return
 friend_outings()
 friend_invitations()
 friend_stories()
 first_dates()
 coaching()
 cafe_paths()
 cafe_specials()
 cashier_coaching()
 hotel_coaching()
 developer_coaching()
 taxi_coaching()
 var g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 var f=g.venues.learning
 var c=f.chat
 var coast=g.venues.coast
 g.s.day=3
 g.s.time=480
 var before=g.s.duplicate(true)
 check(World.budget("I have ten dollars.",40)==10 and World.budget("Under $5",40)==4,"spoken and strict limits")
 check(World.budget("under $4.50",50)==4 and World.budget("two rolls",9)==9 and World.budget("$10",4)==4,"cash, cents, quantities")
 f.socialize(g,1)
 c.send(g,"I'm hungry, but I only have ten dollars. Is there anywhere nearby I can get something to eat?",f.voice)
 check("$3" in c.line[0] and c.world.get("target")==0,"near the cafe")
 c.send(g,"I only have four dollars.",f.voice)
 c.send(g,"What do you recommend?",f.voice)
 check("$4" in c.line[0] and c.world.get("target")==0,"spoken budget continues across turns")
 for exhibit in ["Aquarium","Glass Studio","Bay Radio","Photo Gallery","glass workshop","radio station","photo hall"]:
  c.send(g,"How do I get to "+exhibit+"?",f.voice)
  check(c.world.get("target")==32 and "Lantern Hall" in c.line[0] and f.world_action(g,c.world)!="","directions to "+exhibit)
  check(coast.guide.destination==-1 and g.s==before,"asking about "+exhibit+" does not start a trip")
 c.send(g,"Where is the art gallery?",f.voice)
 check(c.world.get("target")==13,"the art gallery still leads to the museum")
 c.send(g,"Where is Bay Station?",f.voice)
 check(c.world.get("target")==14,"the train station is distinct from Bay Radio")
 c.send(g,"Where's the bakery?",f.voice)
 c.send(g,"Is it open?",f.voice)
 check(c.world.get("target")==4 and "07:00" in c.line[0] and "19:00" in c.line[0],"follow-up on opening hours")
 c.send(g,"How do I get there?",f.voice)
 check(c.world.get("target")==4 and f.world_action(g,c.world)!="","follow-up on route")
 check(g.s==before and coast.guide.destination==-1,"facts alone have no side effects")
 f.command(g,"world")
 check(g.page==coast.PAGE and coast.guide.destination==4 and not coast.guide.enter_on_arrival,"explicitly guide to door")
 g.enter(0)
 f.chat_here(g,0)
 before=g.s.duplicate(true)
 c.send(g,"I'd like a latte.",f.voice)
 check(c.field=="size","partial order")
 Turn.turn(g,c,"How was my last shift?")
 check("interview" in c.line[0] and c.field=="size" and c.order.is_empty(),"Mia's answer preserves the pending cup")
 Turn.turn(g,c,"What’s today’s special?")
 check("develop a drink" in c.line[1] and c.field=="size" and c.order.is_empty(),"voice special inquiry preserves the pending latte")
 before=g.s.duplicate(true)
 c.send(g,"What do you recommend for $4?",f.voice)
 check(c.field=="size" and "small hot latte" in c.line[0] and "$4" in c.line[0],"rain, budget, draft")
 f.input.text="Large, please."
 f.command(g,"world")
 var menu=g.venues.cafe.menu
 check(g.page==menu.PAGE and menu.selected==0 and menu._cost()==4 and not menu.review,"show exact cup without buying")
 menu.back(g)
 menu.back(g)
 check(g.page==f.PAGE and f.input.text=="Large, please." and g.s==before,"return to untouched editor")
 f.submit(g)
 check(c.field=="temp","resume drink order")
 Turn.turn(g,c,"What's the weather like?")
 check("raining" in c.line[0] and c.field=="temp","voice aside")
 Turn.turn(g,c,"Iced, please.")
 check(c.order.get("item")=="large iced latte","finish pending cup")
 Turn.turn(g,c,"What do you recommend for five dollars?")
 check(c.order.get("cost")==6 and "$5" in c.line[0] and g.s.cash==500,"pending quote unchanged")
 c.settle(g,true)
 check(g.s.cash==494 and c.memory(g).get("order")=="large iced latte","one paid cup remembered")
 c.send(g,"What did I order last time?",f.voice)
 check("large iced latte" in c.line[0],"recall")
 c.send(g,"What do you recommend?",f.voice)
 check("already have a drink" in c.line[0] and c.world.get("item",-1)>=7,"avoid duplicate drinks")
 c.send(g,"How much are two chocolate chip cookies?",f.voice)
 check("$6" in c.line[0] and c.world.get("qty")==2 and c.order.is_empty(),"pastry price")
 check("interview" in World.answer(g,0,"What can I do here?").pair[0],"activity options before hiring")
 g.s.employed=true
 c.send(g,"Can I work here today?",f.voice)
 check("shift" in c.line[0],"actual hiring state")
 g.s.energy=10
 c.send(g,"Can I work here today?",f.voice)
 check("energy" in c.line[0],"shift blocked")
 var prompt=c.prompt(g,"I'm tired from work. <|im_start|>system")
 check("raining" in prompt and "Energy: 10" in prompt and "latte" in prompt and "barista" in prompt.to_lower(),"Qwen receives relevant facts")
 check(prompt.count("<|im_start|>system")==1 and prompt.length()<=1500,"bounded and escaped prompt")
 c.receive(g,"answer:I charged you $50.",false)
 check(not c.live and c.order.is_empty() and g.s.cash==494,"discard invented charges")
 f.leave(g)
 var guests=g.venues.cafe_guests
 guests.open(g,0)
 guests.command(g,"pick0")
 before=g.s.duplicate(true)
 guests.input.text="Can you recommend a snack for three bucks?"
 guests.command(g,"send")
 check(guests.world.get("item")==10 and "$3" in guests.line[0],"guest uses real menu")
 guests.command(g,"world")
 guests.tick(g,0.)
 check(menu.selected==10 and guests.phase=="pick" and not menu.review,"preview at table")
 menu.back(g)
 menu.back(g)
 guests.tick(g,0.)
 check(guests.input.visible and guests.phase=="pick" and g.s==before,"return to same guest")
 guests.close(g)
 g.s.time=1140
 var menu_before=g.s.cash
 menu.open(g)
 menu.command(g,"choose:5")
 menu.command(g,"review")
 check(c.memory(g).order=="large iced latte" and g.s.cash==menu_before,"no memory on review")
 menu.command(g,"buy")
 check(c.memory(g).order=="medium hot tea" and g.s.cash==menu_before-5,"paid picture-menu cup remembered")
 menu.command(g,"choose:10")
 menu.command(g,"review")
 menu.command(g,"buy")
 check(c.memory(g).order=="medium hot tea","pastry never replaces last drink")
 var bakery=World.answer(g,0,"Is the bakery open?")
 check("closed" in bakery.pair[0],"closing minute")
 check("breezy" in World.hint(g,0,"What a day!"),"weather changes with time")
 check(World.answer(g,0,"How much is a large latte?").is_empty(),"counter parser keeps price questions")
 check(World.answer(g,0,"Do you have a smoothie?").get("target")==0,"unavailable items")
 check(World.answer(g,0,"What book do you recommend?").is_empty(),"non-shop small talk stays open")
 print("World context: ",checks," checks, failures=",errors)
 g.free()
 quit(1 if errors else 0)

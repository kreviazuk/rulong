extends RefCounted

const Places=preload("res://scripts/features/world_places.gd")
const Guard=preload("res://scripts/features/trade_guards.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Story=preload("res://scripts/features/friend_story_book.gd")
const Dates=preload("res://scripts/features/first_date_book.gd")
const Guests=preload("res://scripts/features/cafe_guest_book.gd")
const Coaching=preload("res://scripts/features/cafe_coaching.gd")
const CafePaths=preload("res://scripts/features/cafe_path_book.gd")
const Special=preload("res://scripts/features/cafe_special_book.gd")
const SpecialLines=preload("res://scripts/features/cafe_special_lines.gd")
const Cashier=preload("res://scripts/features/cashier_coaching.gd")
const CashierLines=preload("res://scripts/features/cashier_lines.gd")
const Hotel=preload("res://scripts/features/hotel_coaching.gd")
const HotelLines=preload("res://scripts/features/hotel_lines.gd")
const Developer=preload("res://scripts/features/developer_coaching.gd")
const Taxi=preload("res://scripts/features/taxi_coaching.gd")
const TaxiLines=preload("res://scripts/features/taxi_lines.gd")
const Menu=preload("res://scripts/features/cafe_items.gd")
const Catalog=preload("res://scripts/features/trade_catalog.gd")
const COWORKERS={
 0:{"name":"mia","role":"barista|(?:customer )?service|counter","place":"(?:maple )?cafe?"},
 2:{"name":"kai","role":"cashier|checkout","place":"(?:fresh )?market|supermarket"},
 3:{"name":"olivia","role":"(?:hotel|(?:harbor )?inn) front desk|reception|receptionist","place":"hotel|(?:harbor )?inn|front desk"},
 9:{"name":"rosa","role":"(?:software )?(?:developer|engineer|programmer)|coding|programming","place":"(?:public )?library"},
 14:{"name":"ben","role":"(?:taxi|cab)(?: driver)?|driving","place":"(?:bay |train )?station|taxi stand"}
}
const DEVELOPER_STEPS={
 "brief":"the initial request","change":"the revised requirements","edit":"the code and tests",
 "review":"the boundary check","report":"the status update"
}
const TAXI_CHANGES={"change":"switching to %s","via":"a stop at %s","train":"a direct route to %s"}
const HOTEL_TASKS=["check-in","the booking change","the room change"]
const HOTEL_FIXES={
 "reply":["your English reply","your reply"],
 "room":["the registration form","the form"],
 "both":["your reply and the form","your reply and the form"]
}
const CASHIER_ERRORS={
 "missing":"missed an item","extra":"scanned an extra item","coupon":"missed a coupon",
 "short":"gave too little change","over":"gave too much change"
}
const PATH_NAMES={"lab":"drink development","lead":"store management"}
const STORY_QUESTIONS={
 "ask":"what(?:'s| is) on your mind|is (?:something|anything) on your mind|what did you want to ask me|what do you need my help with",
 "say":"what did i suggest(?: to you)?|what was my suggestion|what advice did i give you|do you remember (?:my suggestion|what i suggested)",
 "reply":"how did you (?:reply|respond)(?: to (?:my suggestion|my advice|my idea|me))?|what did you (?:say|write) back|what was your reply",
 "after":"how did (?:it|that|things) (?:turn out|work out|go)|did my (?:idea|suggestion) work|what happened next|any news about (?:it|my idea)",
 "place":"where (?:can|could|should|shall|will) we meet (?:about (?:it|that)|to talk about (?:it|that))|where can i meet you about (?:it|that)|where are we meeting about (?:it|that)",
 "token":"what (?:gift |keepsake |souvenir )?did you give me|do you remember what you gave me"
}
const PATH_STEPS={
 "lab":["making the sample","listening to feedback","adjusting the recipe"],
 "lead":["prioritizing orders","coaching the new hire","checking the tray"]
}
const DRILLS=[
 ["Practice taking orders like %s's. Repeat any special requests.","For an order like %s's, repeat special requests."],
 ["For changes like %s's, repeat what stays and what changes.","For %s's order, repeat the changes and what stays."],
 ["Practice fixing orders like %s's. Apologize and offer to put it right.","For %s's order, apologize and offer to fix it."]
]
const FIXES={
 "reply":["rephrased your reply","rephrased your reply"],
 "tray":["fixed the tray","remade the tray"],
 "both":["rephrased your reply and fixed the tray","changed your answer and the tray"]
}

static func _reply(en,zh):
 return {"pair":[en,zh],"target":-1}

static func _is(t,pattern):
 return Guard._has(t,"^(?:"+pattern+")$")

# CareerProgress.data() creates the extension on legacy saves. Keep this read-only.
static func _hired(g,key):
 if key=="barista":return g.s.get("employed",false)
 return g.sim.careers.jobs.has(key) and g.s.get("extensions",{}).get("careers",{}).get(key) is Dictionary

static func job_for(g):
 var key=g.s.get("extensions",{}).get("careers",{}).get("current","barista")
 if not _hired(g,key):key="barista"
 return g.sim.careers.jobs[key] if _hired(g,key) else {}

static func _site(g,npc):
 var room=g.get("room")
 if room!=null and room>=0:return room
 if npc>=16:return 0
 var here=Places.locate(g).here
 if here>=0:return here
 return npc if npc<15 else -1

static func _work(g,site):
 if site<0 or site>=g.sim.KEY.size():return {}
 var c=g.sim.careers
 for key in c.jobs:
  var job=c.jobs[key]
  if job.place!=g.sim.KEY[site]:continue
  if not _hired(g,key):
   if g.sim.late():return _reply("Come back tomorrow for a job interview.","Come back tomorrow for a job interview.")
   return _reply("You'll need to interview for the %s job first."%job.en.to_lower(),"Pass the %s interview first."%job.title)
  var reason=c.blocked()
  if reason=="":
   return _reply("Yes, you can start a three-hour shift as a %s."%job.en.to_lower(),"Yes, a %s shift lasts three hours."%job.title)
  if g.s.shift>=2:return _reply("You've already worked both shifts today. Come back tomorrow.",reason+".")
  if g.s.time>1200:return _reply("It's too late to start a shift. Come back tomorrow.",reason+".")
  return _reply("You need 18 energy to work. Try eating or resting first.",reason+".")
 return _reply("There aren't any shifts here. You can try Maple Café.","There aren't any shifts here. You can try Maple Café.")

static func _guest_met(g,npc):
 return g.s.has("extensions") and not Guests.read(g.s,npc-16).is_empty()

static func _special(s,q,context):
 # Only questions about the special belong here. Leave orders to the counter.
 q=Guard._re(Guard.PRICE_PRE).sub(q.trim_suffix(" mia"),"")
 if context and Guard._has(q,"\\b(?:yesterday|tomorrow|last week)\\b"):return {}
 var item="(?:today'?s|(?:the|our|your)(?: daily)?) (?:drink )?special(?: drink)?"
 var guest="(?:the|our|your) (?:last|most recent) (?:customer|guest)"
 var opinion="(?:what did "+guest+" (?:think (?:of|about)|say about)|(?:how )?did "+guest+" like) "+item
 var sales="how many (?:specials|cups of "+item+"|of "+item+"s?) (?:have (?:we|you) sold|did (?:we|you) sell|(?:we|you)(?:'ve| have) sold|have been sold)"
 var menu="(?:what(?:'s| is)|how much is|about) "+item+"(?: of the day)?|what "+item+" is|what(?:'s| is) on special"
 menu+="|(?:do (?:we|you) have|is there) a (?:drink )?special|(?:(?:do (?:we|you) have|are there) )?any specials"
 var topic=""
 for entry in [["feedback",opinion],["sales",sales],["menu",menu]]:
  var question="(?:"+entry[1]+")(?: today| for today| so far today| so far)?"
  if _is(q,question) or (context and Guard._has(q,"\\b"+question+"\\b")):
   topic=entry[0]
   break
 if topic=="":return {}
 if not Special.unlocked(s,0):
  if not s.employed:return _reply("No special yet. Interview with me first if you'd like to develop a drink.","No special yet. Interview with me first if you'd like to develop a drink.")
  return _reply("We have no special yet. Finish a drink development shift to unlock one.","We have no special yet. Finish a drink development shift to unlock one.")
 var index=int(Special.current(s))
 # A new listing must never inherit the previous day's customer feedback.
 if topic=="feedback":
  var last=Special.last(s)
  if not last.is_empty() and (last.day==s.day or "today" not in q):
   var i=int(last.index)
   var words=SpecialLines.feedback(i,last.issue)
   var en="" if last.day==s.day else "On day %d, "%int(last.day)
   var zh="" if last.day==s.day else "Day %d, "%int(last.day)
   return _reply(en+"%s tried the %s and said, “%s”"%[last.guest,Special.Lab.NAMES[i].to_lower(),words[0]],zh+"%s tried the %s and said “%s”"%[last.guest,Special.Lab.TITLES[i],words[1]])
 if index<0 and topic=="sales":return _reply("We haven't sold any specials today. None are on the menu.","No special on sale today. None sold.")
 if index<0:return _reply("We haven't put a special on the menu today.","We haven't put a special on the menu today.")
 if topic=="feedback":return _reply("No one's tried today's special yet.","Nobody has tried the special yet.")
 var drink=Special.Lab.NAMES[index].to_lower()
 var title=Special.Lab.TITLES[index]
 if topic=="sales":
  var n=int(Special.sold(s))
  return _reply("We've sold %d %s of the %s today."%[n,"cup" if n==1 else "cups",drink],"%s cups sold today · %d"%[title,n])
 return special_menu(s,index)

static func special_menu(s,index):
 var name=Special.Lab.NAMES[index].to_lower()
 var title=Special.Lab.TITLES[index]
 var result=_reply("Today's special is the %s. It's $%d."%[name,Special.PRICE],"Today's special is %s at $%d."%[title,Special.PRICE])
 result.special=index
 result.special_day=s.day
 return result

static func _cafe_path(g,q,context):
 var path="(?:(?:career|barista|cafe?) )?path"
 var choice="(?:which|what) "+path+" (?:did i (?:choose|pick)|am i on)|what(?:'s| is) my (?:current )?"+path
 var progress="(?:how am i doing|how did i do|what(?:'s| is) my progress) (?:in|with|on) "
 var key=""
 for id in PATH_NAMES:
  var question=progress+PATH_NAMES[id]
  if _is(q,question) or (context and Guard._has(q,"\\b"+question+"\\b")):key=id
 if key=="" and not _is(q,choice) and not (context and Guard._has(q,"\\b(?:"+choice+"|about my "+path+")\\b")):return {}
 if not g.s.employed:return _reply("Come interview with me at Maple Café first.","Come interview with me at Maple Café first.")
 if not CafePaths.unlocked(g.sim):return _reply("You can choose a path after your first promotion.","You can choose a path after your first promotion.")
 var r=CafePaths.read(g.s)
 if r.is_empty():return _reply("You can choose between drink development and store management.","You can choose between drink development and store management.")
 if key=="":return _reply("You're on the %s path."%PATH_NAMES[r.active],"You chose %s."%CafePaths.TITLES[r.active])
 var total=r[key].shifts
 var perfect=r[key].perfect
 if total==0:return _reply("You haven't worked a %s shift yet."%PATH_NAMES[key],"You haven't tried a %s shift yet."%CafePaths.TITLES[key])
 return _reply("You've completed %d %s %s, %d without a single mistake."%[total,PATH_NAMES[key],"shift" if total==1 else "shifts",perfect],"%s shifts · %d completed, %d perfect."%[CafePaths.TITLES[key],total,perfect])

static func _path_feedback(last,practice):
 var path=last.path
 var i=last.issues.find(true)
 if practice:
  if i==0:
   if path=="lab":return _reply("Practice making the sample. Check the base drink and syrup before you mix.","Check the base and syrup before mixing.")
   return _reply("Practice prioritizing orders. Decide which one needs your attention first.","Practice prioritizing orders. Decide which one needs your attention first.")
  var line=CafePaths.lesson(path,int(last.index)).answers[0]
  var step=i if i>=0 else 1
  return _reply("Practice %s. Try saying, “%s”"%[PATH_STEPS[path][step],line[0]],"Practice %s. Say “%s”"%[CafePaths.STEPS[path][step],line[1]])
 if i<0:return _reply("You got all three steps right on your first try in %s!"%PATH_NAMES[path],"Last %s shift, all three were right on your first try!"%CafePaths.TITLES[path])
 var right=last.issues.count(false)
 return _reply("In %s, you got %d of 3 right the first time. Let's review %s."%[PATH_NAMES[path],right,PATH_STEPS[path][i]],"Last %s shift, %d correct on the first try. Review %s."%[CafePaths.TITLES[path],right,CafePaths.STEPS[path][i]])

static func _coaching(s,practice,service):
 # Switching paths doesn't change the last shift. A later service shift does.
 var last=CafePaths.read(s).get("last",{})
 var job=s.get("extensions",{}).get("careers",{}).get("barista",{})
 if not service and not last.is_empty() and last.serial==job.get("shifts",-1):
  return _path_feedback(last,practice)
 var r=Coaching.read(s)
 if r.is_empty():
  if not s.employed:return _reply("Come interview with me at Maple Café first.","Come interview with me at Maple Café first.")
  return _reply("Try a customer service shift at Maple Café first.","Try a customer service shift at Maple Café first.")
 var i=Coaching.recommend(r)
 var guest=r.guests[i]
 if practice:return _reply(DRILLS[i][0]%guest,DRILLS[i][1]%guest)
 var right=r.issues.count("")
 if right==3:
  return _reply("You got all three right on the first try, even the order for %s!"%guest,"Three perfect orders last time, including the one for %s!"%guest)
 var fix=FIXES[r.issues[i]]
 return _reply("You got %d of 3 right the first time. For %s, you %s."%[right,guest,fix[0]],"%d right at first. For %s, you %s."%[right,guest,fix[1]])

static func _ordinary_shift(en,zh,passes):
 var history="You haven't passed an assessment yet." if passes==0 else "You've passed the assessment %d %s."%[passes,"time" if passes==1 else "times"]
 return _reply("That was a regular %s shift. "%en+history,"Regular %s shift. Assessments passed · %d."%[zh,passes])

static func _cashier(g,topic):
 var r=Cashier.read(g.s)
 if r.is_empty():
  if not _hired(g,"cashier"):return _reply("Come to Fresh Market for a cashier interview first.","Interview at Fresh Market first.")
  return _reply("Work a cashier shift at Fresh Market first. I'll give you feedback afterward.","Work a cashier shift at Fresh Market first. I'll give you feedback afterward.")
 var issue=Cashier.first_issue(r)
 if topic=="assessment":
  if r.exam<0:return _ordinary_shift("cashier","cashier",r.passes)
  if Cashier.passed(r):
   return _reply("Yes! You got all three questions and all three checkouts right on your own.","Yes! You got all three questions and all three checkouts right on your own.")
  if r.exam<3:
   return _reply("Not this time. You got %d of 3 questions right on your first try. You need all three."%r.exam,"Not this time. You got %d right. All three must be right on the first try."%r.exam)
  if issue!="":
   return _reply("Not this time. You %s. All three checkouts need to be error-free."%CASHIER_ERRORS[issue],"An issue with %s. All three checkouts must be perfect."%Cashier.LABELS[issue])
  return _reply("Not this time. You need to handle all three checkouts without my help.","Not this time. You need to handle all three checkouts without my help.")
 if topic=="practice":
  if issue!="":
   var pair=CashierLines.COMPLAINTS[issue].answers[0]
   return _reply("Practice saying, \"%s\""%pair[0],"Practice your reply for %s. %s"%[Cashier.LABELS[issue],pair[1]])
  if r.exam>=0 and r.exam<3:
   return _reply("Practice explaining what you'd do if a customer had trouble paying.","Practice explaining what you'd do if a customer had trouble paying.")
  if true in r.help:return _reply("Try checking the items and counting out the change without my help.","Try checking the items and counting out the change without my help.")
  return _reply("Try listening without subtitles. Repeat each item before scanning it.","Try listening without subtitles. Repeat each item before scanning it.")
 if issue!="":
  var right=0
  for mistakes in r.issues:
   if mistakes.is_empty():right+=1
  return _reply("You got %d of 3 checkouts right the first time. You %s."%[right,CASHIER_ERRORS[issue]],"%d perfect checkouts. First issue · %s."%[right,Cashier.LABELS[issue]])
 if true in r.help:return _reply("All three checkouts were correct. I helped you along the way.","All three checkouts were correct. I helped you along the way.")
 return _reply("You handled all three checkouts on your own without a mistake!","You handled all three checkouts on your own without a mistake!")

static func _hotel(g,topic):
 var r=Hotel.read(g.s)
 if r.is_empty():
  if not _hired(g,"hotel"):return _reply("Come to Harbor Inn for a front desk interview first.","Interview at Harbor Inn first.")
  return _reply("Work a front desk shift at Harbor Inn first. Then we can go over it together.","Work a front desk shift at Harbor Inn first. Then we can go over it together.")
 var i=Hotel.recommend(r)
 var issue=r.issues[i]
 if topic=="practice":
  if issue=="room":return _reply(Hotel.TIPS[i][0],Hotel.TIPS[i][1])
  var pair=HotelLines.CASES[r.cases[i]].answers[0]
  return _reply("Practice saying, \"%s\""%pair[0],"Practice %s. %s"%[Hotel.TOPICS[i],pair[1]])
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("front desk","front desk",r.passes)
  if Hotel.passed(r):
   return _reply("Yes! You handled all three guests on your own, with no mistakes.","Yes! You handled all three guests on your own, with no mistakes.")
  if issue=="":
   return _reply("Not this time. All three guests need to be served without my help.","Not this time. All three guests need to be served without my help.")
 if issue!="":
  var fix=HOTEL_FIXES[issue]
  var en="Not this time." if topic=="assessment" else "You got %d of 3 right the first time."%r.issues.count("")
  var zh="Not this time. " if topic=="assessment" else "%d right on the first try. "%r.issues.count("")
  return _reply("%s You corrected %s during %s."%[en,fix[0],HOTEL_TASKS[i]],"%sDuring %s you corrected %s."%[zh,Hotel.TOPICS[i],fix[1]])
 if true in r.help:return _reply("All three guests were taken care of. I helped along the way.","All three guests were taken care of. I helped along the way.")
 return _reply("You handled all three guests at the front desk perfectly on your own!","You handled all three guests at the front desk perfectly on your own!")

static func _developer(g,topic):
 var r=Developer.read(g.s)
 if r.is_empty():
  if not _hired(g,"developer"):return _reply("Come to the public library for a developer interview first.","Interview for a developer job at the library first.")
  return _reply("Finish a developer shift at the library first. We'll review your ticket together.","Finish a developer shift at the library first. We'll review your ticket together.")
 var step=Developer.recommend(r)
 if topic=="practice":
  var pair=Developer.practice(r)
  return _reply("Practice saying, \"%s\""%pair[0],"Practice %s. %s"%[Developer.TOPICS[step],pair[1]])
 var ticket=Developer.Lines.revised(int(r.ticket))
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("developer","developer",r.passes)
  if Developer.passed(r):
   return _reply("Yes! You got all five steps of \"%s\" right on your own."%ticket.title,"Passed! All five steps of “%s” were perfect."%ticket.zh)
 var en="Not this time. " if topic=="assessment" else ""
 var zh="Not this time. " if topic=="assessment" else ""
 if not r.issues.is_empty():
  if topic=="review":
   en="You got %d of 5 steps right on the first try. "%(5-r.issues.size())
   zh="%d correct on the first try. "%(5-r.issues.size())
  return _reply(en+"On \"%s\" you revisited %s."%[ticket.title,DEVELOPER_STEPS[step]],zh+"On “%s” you retried %s."%[ticket.zh,Developer.TOPICS[step]])
 if true in r.help:
  return _reply(en+"On \"%s\" I helped you with %s."%[ticket.title,DEVELOPER_STEPS[step]],zh+"On “%s” you asked for help with %s."%[ticket.zh,Developer.TOPICS[step]])
 return _reply("You finished all five steps of \"%s\" without a hint or a retry!"%ticket.title,"You did all five steps of “%s” perfectly on your own!"%ticket.zh)

static func _taxi(g,topic):
 var r=Taxi.read(g.s)
 if r.is_empty():
  if not _hired(g,"taxi"):return _reply("Come to Bay Station for a taxi driver interview first.","Interview for a cab job at the station first.")
  return _reply("Work a taxi shift at Bay Station first. Then we can go over your trips.","Work a taxi shift at Bay Station first. Then we can go over your trips.")
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("taxi","taxi",r.passes)
  if Taxi.passed(r):
   return _reply("Yes! You handled all three trips on your own and stayed within the route limit.","Yes! You handled all three trips on your own and stayed within the route limit.")
 var i=Taxi.recommend(r)
 var trip=r.trips[i]
 var issue="" if trip.issues.is_empty() else trip.issues[0]
 if topic=="practice":
  if issue in ["request","late"]:return _reply(Taxi.TIPS[trip.kind][0],Taxi.TIPS[trip.kind][1])
  if issue=="reply":
   return _reply("Listen for the last question. If they ask for a receipt, say, \"Sure, here it is.\"","Listen for the last question. If they ask for a receipt, say, \"Sure, here it is.\"")
  var pair=TaxiLines.CASES[trip.kind][int(trip.variant)].answers[0]
  return _reply("Practice saying, \"%s\""%pair[0],"Practice your reply for %s. %s"%[Taxi.LABELS[trip.kind],pair[1]])
 var en="Not this time. " if topic=="assessment" else ""
 var zh="Not this time. " if topic=="assessment" else ""
 zh+="Ride %d · %s · "%[i+1,Taxi.LABELS[trip.kind]]
 match issue:
  "request":
   return _reply(en+"You had to recheck the first destination, %s."%g.sim.spoken_place(int(trip.original)),zh+"You confirmed the original destination, %s."%g.sim.ZH[int(trip.original)])
  "update":
   var stop=int(trip.stop)
   var request=TAXI_CHANGES[trip.kind]%g.sim.spoken_place(stop)
   return _reply(en+"You tried another reply about %s."%request,zh+"You answered the request for %s again."%g.sim.ZH[stop])
  "late":
   return _reply(en+"You took %d road segments to Bay Station. The limit was %d."%[trip.steps,trip.limit],zh+"You took %d legs. The limit was %d."%[trip.steps,trip.limit])
  "reply":
   return _reply(en+"You needed another try to answer the passenger at drop-off.",zh+"You needed another try to answer the passenger at drop-off.")
 if trip.help:
  return _reply(en+"I helped on trip %d. Try handling the next one on your own."%(i+1),zh+"You had help. Try on your own next time.")
 if r.trips.size()==1:return _reply("You handled the whole taxi trip on your own without a mistake!","You handled the whole taxi trip on your own without a mistake!")
 return _reply("You handled all %d taxi trips on your own without a mistake!"%r.trips.size(),"All %d rides were perfect on your own!"%r.trips.size())

# Direct questions must stand alone. Hints can mention a shift within a
# longer question, but only for the colleague and workplace being addressed.
static func _coworker(g,npc,t,context=false):
 if not COWORKERS.has(npc) or not Guard._has(t,"\\b(?:shift|ticket|assessment|exam|practi[cs]e|path|development|management|specials?)\\b"):return {}
 if not g.sim.is_solo():return {}
 var person=COWORKERS[npc]
 var q=t.trim_prefix(person.name+" ")
 if context:
  for id in COWORKERS:
   if id==npc:continue
   var other=COWORKERS[id]
   if Guard._has(q,"\\b(?:%s|%s|%s)\\b"%[other.name,other.role,other.place]):return {}
 if npc==0 and Guard._has(q,"\\bspecials?\\b"):
  var special=_special(g.s,q,context)
  if not special.is_empty():return special
 if Guard._has(q,"\\b(?:path|drink development|store management)\\b"):
  if npc!=0:return {}
  return _cafe_path(g,q,context)
 var role="(?:(?:"+person.role+"|"+person.place+") )?"
 var site="(?: at (?:the )?(?:"+person.place+"))?(?! at )"
 var shift=role+"shift"+site
 var last="my last "+(role+"(?:shift|ticket)"+site if npc==9 else shift)
 var drill="what (?:should|can|could) i practi[cs]e(?: next| for my next "+shift+")?"
 var topic=""
 if npc!=0:
  var test="(?:my|the) "+role+"(?:promotion )?(?:assessment|exam)"+site
  var assessment=Guard._has(q,"\\b"+test+"\\b") if context else _is(q,"(?:did i pass |have i passed )"+test)
  if assessment:topic="assessment"
 if topic=="":
  var practice=Guard._has(q,"\\b"+drill+"(?: please)?$") if context else _is(q,drill)
  if practice:topic="practice"
 if topic=="":
  var review=Guard._has(q,"\\b"+last+"\\b") if context else _is(q,"(?:how was |how did i do (?:on|during) )"+last+"|how did "+last+" go")
  if not review:return {}
  topic="review"
 match npc:
  0:return _coaching(g.s,topic=="practice",Guard._has(q,"\\b(?:service|counter) shift\\b"))
  2:return _cashier(g,topic)
  3:return _hotel(g,topic)
  9:return _developer(g,topic)
  14:return _taxi(g,topic)
 return {}

static func _meeting(g,who,invitation=false):
 var plan=Friends.pending(g.s)
 var proposed=plan.get("who")!=who
 if proposed:
  # A confirmed outing takes priority. Otherwise a shared date is more
  # relevant to “Where are we meeting?” than an unanswered invitation.
  if not invitation:
   var phase=Dates.phase(g.s,who)
   if phase in ["accepted","booked"]:return _date_plan(g.s,phase)
  plan=Friends.offer(g.s)
  if plan.get("who")!=who:
   if invitation:return _reply("I haven't sent you a new invitation.","I haven't sent you a new invitation.")
   return _reply("We don't have any plans together yet.","We don't have any plans together yet.")
  if invitation:
   return {"pair":Friends.Returns.invite(who,int(plan.previous),int(plan.index)),"target":-1}
 var id=Friends.PLACES[plan.kind]
 var place=("the " if id==13 else "")+g.sim.EN[id]
 var action=["have a meal","arrange flowers","see an exhibit"][plan.kind]
 if invitation and not plan.has("previous"):
  return _reply("You invited me to %s at %s this time!"%[action,place],"You invited me to %s for %s!"%[g.sim.ZH[id],Friends.TITLES[plan.kind]])
 # A proposed time isn't a booking. Only the response screen accepts it.
 var day=plan.day
 if proposed and not Friends.available(g.sim,plan,day):
  day+=1
  if not Friends.available(g.sim,plan,day):
   return _reply("Neither day works for my invitation. Let's find another time.","Neither day works for my invitation. Let's find another time.")
 var span=Friends.Schedule.window(who,plan.kind,day) if proposed else Friends.window(g.s)
 var today=day==g.s.day
 var latest=span.get("last",Friends.LATEST[plan.kind])
 if today and g.s.time>latest:
  return _reply("It's too late to meet at %s today. Can we reschedule?"%place,"Too late for %s today. Another day?"%g.sim.ZH[id])
 var start=Places.Hours.clock(span.get("start",Friends.OPEN))
 var end=Places.Hours.clock(latest)
 var date_en="today" if today else "tomorrow"
 var date="today" if today else "tomorrow"
 if proposed:
  return _reply("Could we %s at %s %s? Let me know if %s to %s works for you."%[action,place,date_en,start,end],
   "Want to meet %s at %s for %s? Start between %s and %s. Let me know!"%[date,g.sim.ZH[id],Friends.TITLES[plan.kind],start,end])
 return _reply("We're meeting at %s %s to %s. We can start between %s and %s."%[place,date_en,action,start,end],
  "We're meeting %s at %s for %s, between %s and %s."%[date,g.sim.ZH[id],Friends.TITLES[plan.kind],start,end])

static func _story(g,who,topic):
 var phase=Story.phase(g.s,who)
 if phase=="locked":
  # "What did I suggest?" isn't a request for a shop recommendation.
  if topic=="say":return _reply("I haven't asked for your advice yet.","I haven't asked you for advice yet.")
  return {}
 var story=Story.Lines.get_story(who)
 if phase=="ready":
  if topic=="ask":return {"pair":story.ask,"target":-1}
  return _reply("I'd love to hear what you think first. Can you write back?","I'd love to hear what you think first. Can you write back?")
 var r=Story.record(g.s,who)
 var path=story.paths[int(r.choice)]
 if topic=="say":return _reply("You said, “%s”"%path.say[0],"You said “%s”"%path.say[1])
 if topic=="reply" or (phase=="waiting" and topic=="ask"):
  return _reply("I replied, “%s”"%path.reply[0],"I replied “%s”"%path.reply[1])
 if phase=="waiting":
  return _reply("I'm still working on it. I'll let you know how it goes.","I'm still working on it. I'll let you know how it goes.")
 if topic in ["ask","after"]:return {"pair":path.after,"target":-1}
 var room=int(story.place)
 var place=("the " if room in [5,7,9,10,12,13] else "")+g.sim.EN[room]
 if phase=="kept":
  return _reply("I gave you the %s at %s."%[path.token[0].to_lower(),place],"At %s I gave you %s."%[g.sim.ZH[room],path.token[1]])
 if topic=="token":return _reply("I have something for you. I'll give it to you in person.","I saved a little gift for our next meeting.")
 if r.read==0:return _reply("Read my message first, then meet me at %s."%place,"Read my reply before meeting me at %s."%g.sim.ZH[room])
 if g.sim.late():return _reply("It's late. Let's meet at %s tomorrow."%place,"It's late. See you tomorrow at %s."%g.sim.ZH[room])
 var answer=_reply("Meet me at %s. I've got something for you."%place,"Meet me at %s for a gift."%g.sim.ZH[room])
 if g.room!=room:answer.target=room
 return answer

static func _date_plan(s,phase):
 # Only the current speaker's booked date has a day. A chat reply never
 # supplies a navigation target, changes the appointment or advances time.
 if phase=="accepted":
  return _reply("We've picked White Sand Beach. Let's choose a day in the time menu.","We've picked White Beach. Let's choose a day in the time menu.")
 if phase!="booked":return _reply("We don't have a date scheduled.","We have no date planned.")
 var day=int(Dates.active(s).day)
 if day<s.day or (day==s.day and s.time>Dates.LAST):
  return _reply("We missed our date at White Sand Beach. Let's reschedule in the time menu.","We missed our date at White Beach. Let's reschedule in the time menu.")
 var start=Places.Hours.clock(Dates.START)
 var end=Places.Hours.clock(Dates.LAST)
 var today=day==s.day
 return _reply("We're meeting at White Sand Beach %s. We can start between %s and %s. Check the time menu."%["today" if today else "tomorrow",start,end],
  "Meet %s at White Beach, between %s and %s. Tap Beach Date in the time menu."%["today" if today else "tomorrow",start,end])

static func _date(g,who,q):
 var phase=Dates.phase(g.s,who)
 var household=Dates.household(g.s) if phase=="dating" else ""
 if _is(q,"are we (?:still |already )?married|when did we get married|when was our wedding"):
  if household!="married":return _reply("We're not married.","We aren't married.")
  var day=g.s.extensions.neighborhood.family.wedding
  return _reply("We got married on day %d!"%day,"We married on Day %d!"%day)
 if _is(q,"do we have (?:a baby|a child|children|kids)|what(?:'s| is) our (?:baby|child)'s name"):
  if household=="married":
   var f=g.s.extensions.neighborhood.family
   if f.born:return _reply("Our child's name is %s."%f.name,"Our child's name is %s."%f.name)
   if f.due:return _reply("We're expecting a baby!","We're expecting a baby!")
  return _reply("We don't have any children together.","We don't have any children together.")
 if _is(q,"are we engaged") and household not in ["engaged","married"]:
  return _reply("We're not engaged.","We're not engaged.")
 if _is(q,"are we engaged|do we live together"):
  if household=="":return _reply("We don't live together.","We live apart.")
  return _relation(g,who-1)
 var friends=_is(q,"are we (?:still |close )?friends")
 if friends or _is(q,"are we (?:still |officially )?(?:dating(?: each other)?|a couple|in a relationship)(?: now| yet)?"):
  match phase:
   "dating":
    if household!="":return _relation(g,who-1)
    if friends:return _reply("Yes, we're friends and we're dating, too.","Yes, we're friends and we're dating, too.")
    return _reply("Yes, we're dating. We're a couple.","Yes, we're dating. We're a couple.")
   "accepted","booked":
    return _reply("We're still friends. We've agreed to a date, but we're not a couple yet.","We're still friends. We've agreed to a date, but we're not a couple yet.")
   "decide":
    return _reply("We're still friends. We've had a date and haven't decided whether to be a couple.","We're still friends. We've had a date and haven't decided whether to be a couple.")
   "friends":
    return _reply("We've decided to stay friends. We're not dating.","We've decided to stay friends. We're not dating.")
  if friends:return _relation(g,who-1)
  return _reply("No, we're not dating.","No, we're not dating.")
 if _is(q,"(?:when|where|when and where|where and when)(?:'s| is) our (?:first |next |beach )?date|what (?:day|time) is our (?:first |next )?date|(?:where|when|what time) are we meeting for our (?:first )?date"):
  return _date_plan(g.s,phase)
 if _is(q,"what did we do on our first date|where did we go (?:on|for) our first date|what was our first date like|do you remember our first date"):
  # A second outing may have a different choice. Only the original photograph
  # is kept, including when the pair later choose to stay friends.
  var photo=Dates.memory(g.s,who)
  if phase=="locked" or photo.is_empty():return _reply("We haven't been on a date together.","We haven't gone on a date yet.")
  var line=Dates.Lines.get_date(who).paths[int(photo.choice)].reply
  return _reply("Remember White Sand Beach? "+line[0],"Remember White Beach? "+line[1])
 return {}

static func _friend(g,npc,t):
 # Only 0..14 are town neighbors in conversation. 15 is Ruby, and
 # 16..18 are separate café guests, not the neighbors with those IDs.
 if npc<0 or npc>=15:return {}
 var who=npc+1
 if not g.s.has("extensions") or not Friends.eligible(g.s,who):return {}
 var person=Places.Life.PEOPLE[who].to_lower()
 var q=Guard._re(Guard.PRICE_PRE).sub(t.trim_prefix(person+" ").trim_suffix(" "+person),"")
 if Guard._has(q,"\\b(?:date|dating|couple|relationship|friends|married|wedding|engaged|baby|child|children|kids|live together)\\b"):
  var date=_date(g,who,q)
  if not date.is_empty():return date
 for topic in STORY_QUESTIONS:
  if _is(q,STORY_QUESTIONS[topic]):return _story(g,who,topic)
 if not Guard._has(q,"\\b(?:together|with me|meet|meeting|plans?|last time|outing|invite|invitation|inviting)\\b"):return {}
 var prefer="what (?:do you (?:like|love|prefer) to do|would you like to do|do you (?:like|enjoy|love) doing)|what(?:'s| is) your favou?rite thing to do"
 if _is(q,"(?:"+prefer+") (?:together|with me)"):
  return {"pair":Friends.Lines.reason(who),"target":-1}
 if _is(q,"what did you invite me (?:to do|to|for)|what are you inviting me (?:to do|to|for)|what(?:'s| is| was) your invitation (?:for|about)|did you invite me(?: out)?"):
  return _meeting(g,who,true)
 var meet="(?:when|where|what time|what day) (?:are we meeting|do we meet|can we meet|will we meet|are we getting together)(?: up| next)?"
 if _is(q,meet+"|when(?:'s| is) our next outing|do we have (?:any )?plans(?: together)?|what are our plans"):
  return _meeting(g,who)
 if not _is(q,"(?:what did we do|where did we go)(?: together)? last time(?: we (?:met|hung out))?|what did we do the last time we met|(?:do you remember|what was) our last outing"):return {}
 var r=Friends.record(g.s,who)
 if r.is_empty():return _reply("We haven't had an outing together yet. Shall we plan one?","We haven't had an outing together yet. Shall we plan one?")
 var kind=int(r.kind)
 var line=Social.outing_memory(who,r)
 var place=Friends.PLACES[kind]
 var action=["ate at","arranged flowers at","saw an exhibit at the"][kind]
 return _reply("We %s %s. "%[action,g.sim.EN[place]]+line[0],"We went to %s for %s. "%[g.sim.ZH[place],Friends.TITLES[kind]]+line[1])

static func _relation(g,npc):
 if npc==15:return _reply("Of course, Dad! I'm your daughter, Ruby.","Of course, Dad! I'm your daughter, Ruby.")
 if npc>=16:
  if _guest_met(g,npc):
   return _reply("Yes, we've chatted here at the café.","Yes, we've chatted here at the café.")
  return _reply("I think this is our first chat. I'm %s."%Guests.GUESTS[npc-16].name,"I think it's our first chat. I'm %s."%Guests.GUESTS[npc-16].name)
 if npc+1 in g.s.get("extensions",{}).get("daily",{}).get("parents",[]):return _reply("Of course! You're my child.","Of course. You're my child.")
 if Dates.phase(g.s,npc+1)=="dating":
  match Dates.household(g.s):
   "married":return _reply("We're married and live together.","We're married and living together.")
   "engaged":return _reply("We're engaged and live together.","We're engaged and living together.")
   "living":return _reply("We're a couple and live together.","We're dating and living together.")
  return _reply("Of course! We're a couple.","Of course! We're a couple.")
 var tier=Social.tier(g,npc) if g.s.has("friends") else 0
 match tier:
  3:return _reply("Of course! We're close friends.","Of course! We're close friends.")
  2:return _reply("Yes, we're friends!","Yes, we're friends!")
  1:return _reply("We've met a few times. Good to see you!","We've met a few times. Good to see you!")
 if g.s.get("met",{}).get(str(npc+1),false):return _reply("We've met, but we're still getting to know each other.","We've met. We're getting to know each other.")
 return _reply("I think we've just met. Nice to meet you!","I think we've just met. Nice to meet you!")

# Only recall a completed drink order. Rebuild it from the menu rather than
# passing memory text, cups, sugar choices or unrelated personal notes to Qwen.
static func _order(s):
 if not s.has("extensions"):return {}
 var item=Social.memory(s,0).get("order","")
 if not item is String:return {}
 var parts=item.split(" ",true,2)
 if parts.size()!=3:return {}
 var quote=Catalog.quote(0,{"kind":"price","qty":1,"size":parts[0],"temp":parts[1],"drink":parts[2],"sugar":"regular sugar"})
 if quote.is_empty():return {}
 var drink=Catalog._ICED_DRINKS.get(parts[2],"")
 if drink=="":drink=Catalog._TEMPS[parts[1]]+Catalog._DRINKS[parts[2]]
 return _reply("Last time you ordered a "+quote.item.replace("iced cold brew","cold brew")+".","Your last order was "+Catalog._SIZES[parts[0]][1]+" "+drink+".")

static func _bag(s):
 var en=[]
 var zh=[]
 var pastries=Menu.total(s) if s.has("extensions") else 0
 var items=[[s.get("coffee",0),"drink"," drink"],[pastries,"pastry"," pastry"],
  [s.get("bread",0),"bread roll"," roll"],[s.get("meals",0),"meal kit"," meal kit"],
  [s.get("flowers",0),"bouquet"," bouquet"]]
 for row in items:
  var n=int(row[0])
  if n<=0:continue
  var noun=row[1] if n==1 else ("pastries" if row[1]=="pastry" else row[1]+"s")
  en.append("%d %s"%[n,noun])
  zh.append("%d %s"%[n,noun])
 if en.is_empty():return _reply("Your bag is empty.","Your bag is empty.")
 var last=en.pop_back()
 return _reply("You've got "+("" if en.is_empty() else ", ".join(en)+" and ")+last+".","You have "+", ".join(zh)+".")

static func _home(g,stay):
 if g.s.has("extensions") and g.sim.owns_home():return _reply("You own a home at Bayview Apartments.","You own a bayview apartment.")
 if g.s.get("rent",0)>=g.s.day:
  return _reply("Your rent at Bayview Apartments is paid through day %d."%g.s.rent,"Your rent is paid through Day %d."%g.s.rent)
 if not stay:return _reply("You don't have an apartment yet. Try Harbor Inn tonight.","You don't have an apartment yet. Try Harbor Inn tonight.")
 if g.s.day<=3:return _reply("You can stay at Harbor Inn for free tonight.","You can stay at Harbor Inn for free tonight.")
 if g.s.cash<24:return _reply("Ask Harbor Inn about emergency accommodation tonight.","Ask Harbor Inn about emergency accommodation tonight.")
 return _reply("You can stay at Harbor Inn for $24 tonight.","You can stay at Harbor Inn for $24 tonight.")

static func _delivery(g):
 var id=int(g.s.get("route",-1))
 if id<0:return _reply("You don't have a delivery right now.","You don't have a delivery right now.")
 if id>=g.sim.EN.size():return {}
 return _reply("Your parcel goes to "+g.sim.spoken_place(id)+".","Deliver your parcel to "+g.sim.ZH[id]+".")

static func answer(g,npc:int,text:String)->Dictionary:
 if npc<0 or npc>18:return {}
 var t=Guard._re(Guard.HELLO).sub(Guard.clean(text),"")
 t=Guard._re(Guard.PRICE_PRE).sub(t,"")
 t=Guard._sub(t,"(?: (?:please|thanks|thank you))+$","")
 var s=g.s
 var feedback=_coworker(g,npc,t)
 if not feedback.is_empty():return feedback
 var friend=_friend(g,npc,t)
 if not friend.is_empty():return friend
 if _is(t,"what(?:'s| is) my (?:current )?(?:job|occupation)|what do i do for (?:work|a living)|where do i work"):
  var job=job_for(g)
  if job.is_empty():
   var job_name=Social.memory(s,npc).get("job","")
   if job_name!="":return _reply("You told me you're "+job_name+". How's work?","You mentioned this job. How's it going?")
   return _reply("You don't have a job in town yet. You can interview at Maple Café.","You don't have a job in town yet. You can interview at Maple Café.")
  var id=g.sim.KEY.find(job.place)
  return _reply("In Maple Bay you work as a %s at %s."%[job.en.to_lower(),g.sim.spoken_place(id)],"In Maple Bay, you work at %s as a %s."%[g.sim.ZH[id],job.title])
 if g.room==0 and _is(t,"what can (?:we|i) do here|what is there to do here"):
  if s.employed:return _reply("Order a drink, meet the guests or check if you can start a shift.","Order a drink, meet the guests or check if you can start a shift.")
  return _reply("Try a pastry, chat with the guests or interview for a barista job.","Try a pastry, chat with the guests or interview for a barista job.")
 if _is(t,"(?:can|could|may) i (?:work here|apply for a job here|(?:start|work|take) (?:a|my|another) shift(?: here)?)(?: today| now| right now)?"):
  return _work(g,_site(g,npc))
 if _is(t,"how many shifts (?:did i work|have i worked|have i done)(?: today)?|how much (?:did i earn|have i earned) today|what (?:did i do|have i done) today"):
  # Today's pay includes deliveries and other paid tasks, not just shifts.
  var n=int(s.get("shift",0))
  var d=int(s.get("posts",0))
  var pay=int(s.get("pay",0))
  return _reply("Today you worked %d %s and delivered %d %s. Total earnings: $%d."%[n,"shift" if n==1 else "shifts",d,"parcel" if d==1 else "parcels",pay],"Today · %d shifts, %d deliveries, $%d earned."%[n,d,pay])
 if _is(t,"how much (?:money|cash) (?:do i have|have i got)(?: left| on me)?|what(?:'s| is) my (?:cash|bank) balance|how much (?:money )?do i have in (?:the bank|my account)"):
  var cash=int(s.get("cash",0))
  var bank=int(s.get("bank",0))
  if "bank" in t or "account" in t:return _reply("You have $%d in the bank."%bank,"Your savings total $%d."%bank)
  if "cash" in t or "on me" in t:return _reply("You have $%d in cash."%cash,"You've got $%d in cash."%cash)
  return _reply("You have $%d in cash and $%d in the bank."%[cash,bank],"Cash $%d, bank $%d."%[cash,bank])
 if _is(t,"what(?:'s| is| do i have| have i got) in my (?:bag|backpack|inventory)|what am i carrying"):return _bag(s)
 if _is(t,"how much energy do i have(?: left)?|what(?:'s| is) my energy(?: level)?|how tired am i"):
  return _reply("Your energy is %d out of 100."%s.energy,"Energy %d / 100."%s.energy)
 if _is(t,"where can i (?:stay|sleep)(?: tonight)?|do i have a place to stay"):return _home(g,true)
 if _is(t,"where do i live|do i (?:own a home|have an apartment)|is my rent paid|when (?:is my rent due|does my lease end)"):return _home(g,false)
 if _is(t,"(?:do i have|am i on) a delivery|am i delivering (?:anything|a parcel|a package)|where (?:does (?:my|this|the) (?:parcel|package) go|do i deliver (?:my|this|the) (?:parcel|package)|am i delivering (?:it|this))"):return _delivery(g)
 if _is(t,"do we know each other|have we met(?: before)?|do you remember me|are we (?:close )?friends|how (?:well do we know each other|close are we)"):return _relation(g,npc)
 if npc==0 and _is(t,"what did i (?:order|get|have|drink) last time|what(?: was| is|'s) my last order|do you remember (?:my last order|what i ordered last time)"):
  var last=_order(s)
  return last if not last.is_empty() else _reply("I don't have a previous drink order for you yet.","I don't have a previous drink order for you yet.")
 return {}

static func hint(g,npc:int,text:String)->String:
 if npc<0 or npc>18:return ""
 var t=Guard.clean(text)
 var s=g.s
 var facts=[]
 # For open-ended follow-ups, only pass the same verified shift facts as in chat.
 var feedback=_coworker(g,npc,t,true)
 if not feedback.is_empty():return "For the player: "+feedback.pair[0]
 var friend=_friend(g,npc,t)
 if not friend.is_empty():return "For the player: "+friend.pair[0]
 if npc==0 and (g.room==0 or Guard._has(t,"\\b(?:last (?:order|time|drink)|usual|same again|ordered before)\\b")):
  var order=_order(s)
  if not order.is_empty():facts.append(order.pair[0])
 if Guard._has(t,"\\b(?:job|work|working|shifts?|interview|career|wages)\\b"):
  var job=job_for(g)
  if not job.is_empty():facts.append("Town job: %s."%job.en.to_lower())
  facts.append("Shifts today: %d."%s.get("shift",0))
  var work=_work(g,_site(g,npc))
  if not work.is_empty():facts.append(work.pair[0])
 if Guard._has(t,"\\b(?:parcel|package|deliver|delivery|delivering)\\b"):
  var delivery=_delivery(g)
  if not delivery.is_empty():facts.append(delivery.pair[0])
  facts.append("Delivered today: %d."%s.get("posts",0))
 if Guard._has(t,"\\b(?:my (?:lease|home|rent|apartment)|where can i stay|sleep tonight)\\b"):
  facts.append(_home(g,true).pair[0])
 if Guard._has(t,"\\b(?:tired|energy|exhausted|rest|hungry|shift|sleepy)\\b"):
  facts.append("Energy: %d/100."%s.energy)
 if Guard._has(t,"\\bmy (?:bag|backpack|inventory)\\b"):
  facts.append(_bag(s).pair[0])
 if Guard._has(t,"\\b(?:my (?:cash|money|wallet|budget)|can i afford)\\b"):
  facts.append("Cash: $%d."%s.cash)
 if Guard._has(t,"\\b(?:friends?|remember me|met before|know each other|relationship)\\b"):
  facts.append(_relation(g,npc).pair[0])
 # Select activity markers only. Never put the player's diary in a prompt.
 if npc==0 or Guard._has(t,"\\b(?:today|earlier|lately|busy|day)\\b"):
  var today=s.get("today",[])
  if g.sim.careers.jobs.barista.diary in today:facts.append("Worked a cafe shift today.")
  if "I picked up pastries at Maple Café." in today:facts.append("Bought pastries today.")
  if "I had dinner at Sunset Diner." in today:facts.append("Had dinner at Sunset Diner today.")
 var result=""
 for fact in facts:
  var part=("For the player: " if result=="" else " ")+fact
  if result.length()+part.length()<=180:result+=part
 return result

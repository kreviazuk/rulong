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
 "reply":["your English reply","英文回应"],
 "room":["the registration form","入住单"],
 "both":["your reply and the form","英文回应和入住单"]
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
 ["Practice taking orders like %s's. Repeat any special requests.","练练点单。碰到 %s 那样的客人，记得复述特别要求。"],
 ["For changes like %s's, repeat what stays and what changes.","练练应对改口。像 %s 那单，复述哪些要换，哪些保留。"],
 ["Practice fixing orders like %s's. Apologize and offer to put it right.","练练售后处理。像 %s 那单，先道歉，再说明怎么补救。"]
]
const FIXES={
 "reply":["rephrased your reply","换了个英文说法"],
 "tray":["fixed the tray","重新配了餐"],
 "both":["rephrased your reply and fixed the tray","改了回答，也重新配了餐"]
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
   if g.sim.late():return _reply("Come back tomorrow for a job interview.","明天再来面试吧。")
   return _reply("You'll need to interview for the %s job first."%job.en.to_lower(),"你得先通过%s面试。"%job.title)
  var reason=c.blocked()
  if reason=="":
   return _reply("Yes, you can start a three-hour shift as a %s."%job.en.to_lower(),"可以，%s的班次是三小时。"%job.title)
  if g.s.shift>=2:return _reply("You've already worked both shifts today. Come back tomorrow.",reason+"。")
  if g.s.time>1200:return _reply("It's too late to start a shift. Come back tomorrow.",reason+"。")
  return _reply("You need 18 energy to work. Try eating or resting first.",reason+"。")
 return _reply("There aren't any shifts here. You can try Maple Café.","这里没有班次，可以去枫叶咖啡馆看看。")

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
  if not s.employed:return _reply("No special yet. Interview with me first if you'd like to develop a drink.","还没有特饮。想参与饮品研发，先来找我面试吧。")
  return _reply("We have no special yet. Finish a drink development shift to unlock one.","还没有特饮。完成一班饮品研发就能解锁第一款。")
 var index=int(Special.current(s))
 # A new listing must never inherit the previous day's customer feedback.
 if topic=="feedback":
  var last=Special.last(s)
  if not last.is_empty() and (last.day==s.day or "today" not in q):
   var i=int(last.index)
   var words=SpecialLines.feedback(i,last.issue)
   var en="" if last.day==s.day else "On day %d, "%int(last.day)
   var zh="" if last.day==s.day else "第 %d 天，"%int(last.day)
   return _reply(en+"%s tried the %s and said, “%s”"%[last.guest,Special.Lab.NAMES[i].to_lower(),words[0]],zh+"%s 喝了%s后说「%s」"%[last.guest,Special.Lab.TITLES[i],words[1]])
 if index<0 and topic=="sales":return _reply("We haven't sold any specials today. None are on the menu.","今天没上架特饮，售出 0 杯。")
 if index<0:return _reply("We haven't put a special on the menu today.","今天还没上架特饮。")
 if topic=="feedback":return _reply("No one's tried today's special yet.","还没有客人尝过今天的特饮。")
 var drink=Special.Lab.NAMES[index].to_lower()
 var title=Special.Lab.TITLES[index]
 if topic=="sales":
  var n=int(Special.sold(s))
  return _reply("We've sold %d %s of the %s today."%[n,"cup" if n==1 else "cups",drink],"今天的%s已售出 %d 杯。"%[title,n])
 return special_menu(s,index)

static func special_menu(s,index):
 var name=Special.Lab.NAMES[index].to_lower()
 var title=Special.Lab.TITLES[index]
 var result=_reply("Today's special is the %s. It's $%d."%[name,Special.PRICE],"今天的特饮是%s，每杯 $%d。"%[title,Special.PRICE])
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
 if not g.s.employed:return _reply("Come interview with me at Maple Café first.","先来枫叶咖啡馆找我面试吧。")
 if not CafePaths.unlocked(g.sim):return _reply("You can choose a path after your first promotion.","升为咖啡师后就能选发展方向了。")
 var r=CafePaths.read(g.s)
 if r.is_empty():return _reply("You can choose between drink development and store management.","你还没选方向，可以选饮品研发或门店管理。")
 if key=="":return _reply("You're on the %s path."%PATH_NAMES[r.active],"你目前选的是%s。"%CafePaths.TITLES[r.active])
 var total=r[key].shifts
 var perfect=r[key].perfect
 if total==0:return _reply("You haven't worked a %s shift yet."%PATH_NAMES[key],"你还没上过%s班。"%CafePaths.TITLES[key])
 return _reply("You've completed %d %s %s, %d without a single mistake."%[total,PATH_NAMES[key],"shift" if total==1 else "shifts",perfect],"%s共上了 %d 班，有 %d 班三项都一次做对。"%[CafePaths.TITLES[key],total,perfect])

static func _path_feedback(last,practice):
 var path=last.path
 var i=last.issues.find(true)
 if practice:
  if i==0:
   if path=="lab":return _reply("Practice making the sample. Check the base drink and syrup before you mix.","练练试配新品。调制前先核对基底和糖浆。")
   return _reply("Practice prioritizing orders. Decide which one needs your attention first.","练练高峰排单。先判断哪一单最需要处理。")
  var line=CafePaths.lesson(path,int(last.index)).answers[0]
  var step=i if i>=0 else 1
  return _reply("Practice %s. Try saying, “%s”"%[PATH_STEPS[path][step],line[0]],"练练%s。试着说「%s」"%[CafePaths.STEPS[path][step],line[1]])
 if i<0:return _reply("You got all three steps right on your first try in %s!"%PATH_NAMES[path],"上次%s班，三步都是一次做对！"%CafePaths.TITLES[path])
 var right=last.issues.count(false)
 return _reply("In %s, you got %d of 3 right the first time. Let's review %s."%[PATH_NAMES[path],right,PATH_STEPS[path][i]],"上次%s班有 %d 项一次做对。一起复习一下%s吧。"%[CafePaths.TITLES[path],right,CafePaths.STEPS[path][i]])

static func _coaching(s,practice,service):
 # Switching paths doesn't change the last shift. A later service shift does.
 var last=CafePaths.read(s).get("last",{})
 var job=s.get("extensions",{}).get("careers",{}).get("barista",{})
 if not service and not last.is_empty() and last.serial==job.get("shifts",-1):
  return _path_feedback(last,practice)
 var r=Coaching.read(s)
 if r.is_empty():
  if not s.employed:return _reply("Come interview with me at Maple Café first.","先来枫叶咖啡馆找我面试吧。")
  return _reply("Try a customer service shift at Maple Café first.","先在枫叶咖啡馆完成一班「接待顾客」吧。")
 var i=Coaching.recommend(r)
 var guest=r.guests[i]
 if practice:return _reply(DRILLS[i][0]%guest,DRILLS[i][1]%guest)
 var right=r.issues.count("")
 if right==3:
  return _reply("You got all three right on the first try, even the order for %s!"%guest,"上次接待的三单都一次做对了，包括 %s 那单！"%guest)
 var fix=FIXES[r.issues[i]]
 return _reply("You got %d of 3 right the first time. For %s, you %s."%[right,guest,fix[0]],"上次有 %d 单一次做对。%s 那单你%s。"%[right,guest,fix[1]])

static func _ordinary_shift(en,zh,passes):
 var history="You haven't passed an assessment yet." if passes==0 else "You've passed the assessment %d %s."%[passes,"time" if passes==1 else "times"]
 return _reply("That was a regular %s shift. "%en+history,"上次是普通%s班，累计通过考核 %d 次。"%[zh,passes])

static func _cashier(g,topic):
 var r=Cashier.read(g.s)
 if r.is_empty():
  if not _hired(g,"cashier"):return _reply("Come to Fresh Market for a cashier interview first.","先来生鲜超市面试收银员吧。")
  return _reply("Work a cashier shift at Fresh Market first. I'll give you feedback afterward.","先在生鲜超市上一班收银，下班我帮你复盘。")
 var issue=Cashier.first_issue(r)
 if topic=="assessment":
  if r.exam<0:return _ordinary_shift("cashier","收银",r.passes)
  if Cashier.passed(r):
   return _reply("Yes! You got all three questions and all three checkouts right on your own.","通过了！三道情境题和三笔收银都独立完成，一次无误。")
  if r.exam<3:
   return _reply("Not this time. You got %d of 3 questions right on your first try. You need all three."%r.exam,"这次没通过。情境题有 %d 题一次答对，三题都要一次答对。"%r.exam)
  if issue!="":
   return _reply("Not this time. You %s. All three checkouts need to be error-free."%CASHIER_ERRORS[issue],"这次没通过。收银时出现了%s，三笔都要一次无误。"%Cashier.LABELS[issue])
  return _reply("Not this time. You need to handle all three checkouts without my help.","这次没通过。考核要求三笔收银都不向我求助。")
 if topic=="practice":
  if issue!="":
   var pair=CashierLines.COMPLAINTS[issue].answers[0]
   return _reply("Practice saying, \"%s\""%pair[0],"练练%s时的回应。%s"%[Cashier.LABELS[issue],pair[1]])
  if r.exam>=0 and r.exam<3:
   return _reply("Practice explaining what you'd do if a customer had trouble paying.","练练情境题，说说顾客付款遇到困难时你会怎么做。")
  if true in r.help:return _reply("Try checking the items and counting out the change without my help.","试着独立核对商品，再把零钱数给顾客。")
  return _reply("Try listening without subtitles. Repeat each item before scanning it.","试试只听英语，每听到一件商品，先复述再扫码。")
 if issue!="":
  var right=0
  for mistakes in r.issues:
   if mistakes.is_empty():right+=1
  return _reply("You got %d of 3 checkouts right the first time. You %s."%[right,CASHIER_ERRORS[issue]],"上次有 %d 笔收银一次无误。最先遇到的问题是%s。"%[right,Cashier.LABELS[issue]])
 if true in r.help:return _reply("All three checkouts were correct. I helped you along the way.","三笔收银都没出错，其中有我帮忙的。")
 return _reply("You handled all three checkouts on your own without a mistake!","三笔收银都是你独立完成的，一次也没出错！")

static func _hotel(g,topic):
 var r=Hotel.read(g.s)
 if r.is_empty():
  if not _hired(g,"hotel"):return _reply("Come to Harbor Inn for a front desk interview first.","先来港湾旅舍面试前台吧。")
  return _reply("Work a front desk shift at Harbor Inn first. Then we can go over it together.","先来港湾旅舍上一班前台，下班我们一起复盘。")
 var i=Hotel.recommend(r)
 var issue=r.issues[i]
 if topic=="practice":
  if issue=="room":return _reply(Hotel.TIPS[i][0],Hotel.TIPS[i][1])
  var pair=HotelLines.CASES[r.cases[i]].answers[0]
  return _reply("Practice saying, \"%s\""%pair[0],"练练%s。%s"%[Hotel.TOPICS[i],pair[1]])
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("front desk","前台",r.passes)
  if Hotel.passed(r):
   return _reply("Yes! You handled all three guests on your own, with no mistakes.","通过了！三位客人的英语接待和入住单都是独立一次完成的。")
  if issue=="":
   return _reply("Not this time. All three guests need to be served without my help.","这次没通过。考核要求三次接待都独立完成，不向我求助。")
 if issue!="":
  var fix=HOTEL_FIXES[issue]
  var en="Not this time." if topic=="assessment" else "You got %d of 3 right the first time."%r.issues.count("")
  var zh="这次没通过。" if topic=="assessment" else "上次有 %d 单一次完成。"%r.issues.count("")
  return _reply("%s You corrected %s during %s."%[en,fix[0],HOTEL_TASKS[i]],"%s%s时你改了%s。"%[zh,Hotel.TOPICS[i],fix[1]])
 if true in r.help:return _reply("All three guests were taken care of. I helped along the way.","三次接待都没出错，其中有我帮忙的。")
 return _reply("You handled all three guests at the front desk perfectly on your own!","上次前台班的三位客人都是你独立接待的，一次也没出错！")

static func _developer(g,topic):
 var r=Developer.read(g.s)
 if r.is_empty():
  if not _hired(g,"developer"):return _reply("Come to the public library for a developer interview first.","先来公共图书馆面试程序员吧。")
  return _reply("Finish a developer shift at the library first. We'll review your ticket together.","先去图书馆完成一张开发工单，我们再一起复盘。")
 var step=Developer.recommend(r)
 if topic=="practice":
  var pair=Developer.practice(r)
  return _reply("Practice saying, \"%s\""%pair[0],"练练%s。%s"%[Developer.TOPICS[step],pair[1]])
 var ticket=Developer.Lines.revised(int(r.ticket))
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("developer","开发",r.passes)
  if Developer.passed(r):
   return _reply("Yes! You got all five steps of \"%s\" right on your own."%ticket.title,"通过了！《%s》的五个步骤都是你独立一次做对的。"%ticket.zh)
 var en="Not this time. " if topic=="assessment" else ""
 var zh="这次没通过。" if topic=="assessment" else ""
 if not r.issues.is_empty():
  if topic=="review":
   en="You got %d of 5 steps right on the first try. "%(5-r.issues.size())
   zh="有 %d 步一次做对。"%(5-r.issues.size())
  return _reply(en+"On \"%s\" you revisited %s."%[ticket.title,DEVELOPER_STEPS[step]],zh+"《%s》的%s环节你重试了。"%[ticket.zh,Developer.TOPICS[step]])
 if true in r.help:
  return _reply(en+"On \"%s\" I helped you with %s."%[ticket.title,DEVELOPER_STEPS[step]],zh+"《%s》的%s环节你向我求助了。"%[ticket.zh,Developer.TOPICS[step]])
 return _reply("You finished all five steps of \"%s\" without a hint or a retry!"%ticket.title,"《%s》的五个步骤都是你独立一次完成的！"%ticket.zh)

static func _taxi(g,topic):
 var r=Taxi.read(g.s)
 if r.is_empty():
  if not _hired(g,"taxi"):return _reply("Come to Bay Station for a taxi driver interview first.","先来海滨车站面试出租车司机吧。")
  return _reply("Work a taxi shift at Bay Station first. Then we can go over your trips.","先在海滨车站跑一班出租车，下班后我们一起复盘。")
 if topic=="assessment":
  if not r.exam:return _ordinary_shift("taxi","出租车",r.passes)
  if Taxi.passed(r):
   return _reply("Yes! You handled all three trips on your own and stayed within the route limit.","通过了！三单都独立完成，赶车那单也没超出路段限制。")
 var i=Taxi.recommend(r)
 var trip=r.trips[i]
 var issue="" if trip.issues.is_empty() else trip.issues[0]
 if topic=="practice":
  if issue in ["request","late"]:return _reply(Taxi.TIPS[trip.kind][0],Taxi.TIPS[trip.kind][1])
  if issue=="reply":
   return _reply("Listen for the last question. If they ask for a receipt, say, \"Sure, here it is.\"","练练下车回应。比如乘客要收据，可以说“好的，给您”。")
  var pair=TaxiLines.CASES[trip.kind][int(trip.variant)].answers[0]
  return _reply("Practice saying, \"%s\""%pair[0],"练练%s时的回应。%s"%[Taxi.LABELS[trip.kind],pair[1]])
 var en="Not this time. " if topic=="assessment" else ""
 var zh="这次没通过。" if topic=="assessment" else ""
 zh+="第 %d 单%s时，"%[i+1,Taxi.LABELS[trip.kind]]
 match issue:
  "request":
   return _reply(en+"You had to recheck the first destination, %s."%g.sim.spoken_place(int(trip.original)),zh+"你重新确认了原目的地%s。"%g.sim.ZH[int(trip.original)])
  "update":
   var stop=int(trip.stop)
   var request=TAXI_CHANGES[trip.kind]%g.sim.spoken_place(stop)
   return _reply(en+"You tried another reply about %s."%request,zh+"你重新回应了乘客去%s的要求。"%g.sim.ZH[stop])
  "late":
   return _reply(en+"You took %d road segments to Bay Station. The limit was %d."%[trip.steps,trip.limit],zh+"你走了 %d 段路，超出了 %d 段的限制。"%[trip.steps,trip.limit])
  "reply":
   return _reply(en+"You needed another try to answer the passenger at drop-off.",zh+"你重答了乘客下车前的问题。")
 if trip.help:
  return _reply(en+"I helped on trip %d. Try handling the next one on your own."%(i+1),zh+"你向我求助了。下次试试独立完成。")
 if r.trips.size()==1:return _reply("You handled the whole taxi trip on your own without a mistake!","上次那单出租车你独立完成，一次也没出错！")
 return _reply("You handled all %d taxi trips on your own without a mistake!"%r.trips.size(),"上次 %d 单出租车都是你独立完成的，一次也没出错！"%r.trips.size())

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
   if invitation:return _reply("I haven't sent you a new invitation.","我还没给你发新的邀请。")
   return _reply("We don't have any plans together yet.","咱们还没约好下一次活动。")
  if invitation:
   return {"pair":Friends.Returns.invite(who,int(plan.previous),int(plan.index)),"target":-1}
 var id=Friends.PLACES[plan.kind]
 var place=("the " if id==13 else "")+g.sim.EN[id]
 var action=["have a meal","arrange flowers","see an exhibit"][plan.kind]
 if invitation and not plan.has("previous"):
  return _reply("You invited me to %s at %s this time!"%[action,place],"这次是你约我去%s%s呀！"%[g.sim.ZH[id],Friends.TITLES[plan.kind]])
 # A proposed time isn't a booking. Only the response screen accepts it.
 var day=plan.day
 if proposed and not Friends.available(g.sim,plan,day):
  day+=1
  if not Friends.available(g.sim,plan,day):
   return _reply("Neither day works for my invitation. Let's find another time.","今天和明天都不方便，咱们下次再约吧。")
 var span=Friends.Schedule.window(who,plan.kind,day) if proposed else Friends.window(g.s)
 var today=day==g.s.day
 var latest=span.get("last",Friends.LATEST[plan.kind])
 if today and g.s.time>latest:
  return _reply("It's too late to meet at %s today. Can we reschedule?"%place,"今天来不及去%s了。咱们改天约好吗？"%g.sim.ZH[id])
 var start=Places.Hours.clock(span.get("start",Friends.OPEN))
 var end=Places.Hours.clock(latest)
 var date_en="today" if today else "tomorrow"
 var date="今天" if today else "明天"
 if proposed:
  return _reply("Could we %s at %s %s? Let me know if %s to %s works for you."%[action,place,date_en,start,end],
   "我想约你%s去%s%s，%s 到 %s 都能开始。等你答复哦。"%[date,g.sim.ZH[id],Friends.TITLES[plan.kind],start,end])
 return _reply("We're meeting at %s %s to %s. We can start between %s and %s."%[place,date_en,action,start,end],
  "咱们约好%s去%s%s，%s 到 %s 都可以开始。"%[date,g.sim.ZH[id],Friends.TITLES[plan.kind],start,end])

static func _story(g,who,topic):
 var phase=Story.phase(g.s,who)
 if phase=="locked":
  # "What did I suggest?" isn't a request for a shop recommendation.
  if topic=="say":return _reply("I haven't asked for your advice yet.","我还没找你出过主意呢。")
  return {}
 var story=Story.Lines.get_story(who)
 if phase=="ready":
  if topic=="ask":return {"pair":story.ask,"target":-1}
  return _reply("I'd love to hear what you think first. Can you write back?","我想先听听你的想法，能给我回个信吗？")
 var r=Story.record(g.s,who)
 var path=story.paths[int(r.choice)]
 if topic=="say":return _reply("You said, “%s”"%path.say[0],"你当时说「%s」"%path.say[1])
 if topic=="reply" or (phase=="waiting" and topic=="ask"):
  return _reply("I replied, “%s”"%path.reply[0],"我当时回你「%s」"%path.reply[1])
 if phase=="waiting":
  return _reply("I'm still working on it. I'll let you know how it goes.","还在试呢，有消息我就告诉你。")
 if topic in ["ask","after"]:return {"pair":path.after,"target":-1}
 var room=int(story.place)
 var place=("the " if room in [5,7,9,10,12,13] else "")+g.sim.EN[room]
 if phase=="kept":
  return _reply("I gave you the %s at %s."%[path.token[0].to_lower(),place],"我在%s把%s送给你了。"%[g.sim.ZH[room],path.token[1]])
 if topic=="token":return _reply("I have something for you. I'll give it to you in person.","我给你留了件小东西，见面再给你。")
 if r.read==0:return _reply("Read my message first, then meet me at %s."%place,"先看看我的回信，再来%s找我吧。"%g.sim.ZH[room])
 if g.sim.late():return _reply("It's late. Let's meet at %s tomorrow."%place,"有点晚了，明天在%s见吧。"%g.sim.ZH[room])
 var answer=_reply("Meet me at %s. I've got something for you."%place,"来%s找我吧，有东西要给你。"%g.sim.ZH[room])
 if g.room!=room:answer.target=room
 return answer

static func _date_plan(s,phase):
 # Only the current speaker's booked date has a day. A chat reply never
 # supplies a navigation target, changes the appointment or advances time.
 if phase=="accepted":
  return _reply("We've picked White Sand Beach. Let's choose a day in the time menu.","地点定在白沙滩，日子还没定。去时间菜单点「约好时间」吧。")
 if phase!="booked":return _reply("We don't have a date scheduled.","咱们目前没有约会安排。")
 var day=int(Dates.active(s).day)
 if day<s.day or (day==s.day and s.time>Dates.LAST):
  return _reply("We missed our date at White Sand Beach. Let's reschedule in the time menu.","咱们错过了白沙滩之约。去时间菜单里重新约一天吧。")
 var start=Places.Hours.clock(Dates.START)
 var end=Places.Hours.clock(Dates.LAST)
 var today=day==s.day
 return _reply("We're meeting at White Sand Beach %s. We can start between %s and %s. Check the time menu."%["today" if today else "tomorrow",start,end],
  "%s白沙滩见，%s 到 %s 都能开始。时间菜单里点「白沙滩之约」。"%["今天" if today else "明天",start,end])

static func _date(g,who,q):
 var phase=Dates.phase(g.s,who)
 var household=Dates.household(g.s) if phase=="dating" else ""
 if _is(q,"are we (?:still |already )?married|when did we get married|when was our wedding"):
  if household!="married":return _reply("We're not married.","咱们没有结婚。")
  var day=g.s.extensions.neighborhood.family.wedding
  return _reply("We got married on day %d!"%day,"我们在第 %d 天结婚了！"%day)
 if _is(q,"do we have (?:a baby|a child|children|kids)|what(?:'s| is) our (?:baby|child)'s name"):
  if household=="married":
   var f=g.s.extensions.neighborhood.family
   if f.born:return _reply("Our child's name is %s."%f.name,"咱们的孩子叫 %s。"%f.name)
   if f.due:return _reply("We're expecting a baby!","我们正等着宝宝到来呢！")
  return _reply("We don't have any children together.","我们没有一起养育孩子。")
 if _is(q,"are we engaged") and household not in ["engaged","married"]:
  return _reply("We're not engaged.","咱们还没有订婚。")
 if _is(q,"are we engaged|do we live together"):
  if household=="":return _reply("We don't live together.","我们没有住在一起。")
  return _relation(g,who-1)
 var friends=_is(q,"are we (?:still |close )?friends")
 if friends or _is(q,"are we (?:still |officially )?(?:dating(?: each other)?|a couple|in a relationship)(?: now| yet)?"):
  match phase:
   "dating":
    if household!="":return _relation(g,who-1)
    if friends:return _reply("Yes, we're friends and we're dating, too.","当然，咱们是朋友，也在交往。")
    return _reply("Yes, we're dating. We're a couple.","对，咱们已经在交往了。")
   "accepted","booked":
    return _reply("We're still friends. We've agreed to a date, but we're not a couple yet.","咱们答应了一起去约会，目前还是朋友，还没成为情侣。")
   "decide":
    return _reply("We're still friends. We've had a date and haven't decided whether to be a couple.","咱们约会过了，现在还是朋友。要不要交往还没决定。")
   "friends":
    return _reply("We've decided to stay friends. We're not dating.","咱们决定继续做朋友，没有在交往。")
  if friends:return _relation(g,who-1)
  return _reply("No, we're not dating.","咱们没有在交往。")
 if _is(q,"(?:when|where|when and where|where and when)(?:'s| is) our (?:first |next |beach )?date|what (?:day|time) is our (?:first |next )?date|(?:where|when|what time) are we meeting for our (?:first )?date"):
  return _date_plan(g.s,phase)
 if _is(q,"what did we do on our first date|where did we go (?:on|for) our first date|what was our first date like|do you remember our first date"):
  # A second outing may have a different choice. Only the original photograph
  # is kept, including when the pair later choose to stay friends.
  var photo=Dates.memory(g.s,who)
  if phase=="locked" or photo.is_empty():return _reply("We haven't been on a date together.","咱们还没有约会过。")
  var line=Dates.Lines.get_date(who).paths[int(photo.choice)].reply
  return _reply("Remember White Sand Beach? "+line[0],"还记得白沙滩吗？"+line[1])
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
 if r.is_empty():return _reply("We haven't had an outing together yet. Shall we plan one?","咱们还没一起出去玩过。找天约一下吧？")
 var kind=int(r.kind)
 var line=Social.outing_memory(who,r)
 var place=Friends.PLACES[kind]
 var action=["ate at","arranged flowers at","saw an exhibit at the"][kind]
 return _reply("We %s %s. "%[action,g.sim.EN[place]]+line[0],"上次咱们去%s%s。"%[g.sim.ZH[place],Friends.TITLES[kind]]+line[1])

static func _relation(g,npc):
 if npc==15:return _reply("Of course, Dad! I'm your daughter, Ruby.","当然啦，爸爸！我是你女儿 Ruby。")
 if npc>=16:
  if _guest_met(g,npc):
   return _reply("Yes, we've chatted here at the café.","认识，我们在咖啡馆聊过天。")
  return _reply("I think this is our first chat. I'm %s."%Guests.GUESTS[npc-16].name,"我们好像是第一次聊天。我叫 %s。"%Guests.GUESTS[npc-16].name)
 if npc+1 in g.s.get("extensions",{}).get("daily",{}).get("parents",[]):return _reply("Of course! You're my child.","当然啦，你是我的孩子。")
 if Dates.phase(g.s,npc+1)=="dating":
  match Dates.household(g.s):
   "married":return _reply("We're married and live together.","我们已经结婚，住在一起。")
   "engaged":return _reply("We're engaged and live together.","我们已经订婚，住在一起。")
   "living":return _reply("We're a couple and live together.","我们是恋人，住在一起。")
  return _reply("Of course! We're a couple.","当然啦，咱们在交往。")
 var tier=Social.tier(g,npc) if g.s.has("friends") else 0
 match tier:
  3:return _reply("Of course! We're close friends.","当然啦，我们是知己。")
  2:return _reply("Yes, we're friends!","认识，我们是朋友呀！")
  1:return _reply("We've met a few times. Good to see you!","我们有过几面之缘，很高兴见到你！")
 if g.s.get("met",{}).get(str(npc+1),false):return _reply("We've met, but we're still getting to know each other.","我们见过，还在慢慢熟悉。")
 return _reply("I think we've just met. Nice to meet you!","我们好像刚认识，很高兴见到你！")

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
 return _reply("Last time you ordered a "+quote.item.replace("iced cold brew","cold brew")+".","你上次点的是"+Catalog._SIZES[parts[0]][1]+drink+"。")

static func _bag(s):
 var en=[]
 var zh=[]
 var pastries=Menu.total(s) if s.has("extensions") else 0
 var items=[[s.get("coffee",0),"drink","杯饮料"],[pastries,"pastry","份点心"],
  [s.get("bread",0),"bread roll","个面包"],[s.get("meals",0),"meal kit","份快捷食材"],
  [s.get("flowers",0),"bouquet","束花"]]
 for row in items:
  var n=int(row[0])
  if n<=0:continue
  var noun=row[1] if n==1 else ("pastries" if row[1]=="pastry" else row[1]+"s")
  en.append("%d %s"%[n,noun])
  zh.append("%d %s"%[n,row[2]])
 if en.is_empty():return _reply("Your bag is empty.","你的背包是空的。")
 var last=en.pop_back()
 return _reply("You've got "+("" if en.is_empty() else ", ".join(en)+" and ")+last+".","你背包里有"+"、".join(zh)+"。")

static func _home(g,stay):
 if g.s.has("extensions") and g.sim.owns_home():return _reply("You own a home at Bayview Apartments.","你在海景公寓有自己的房子。")
 if g.s.get("rent",0)>=g.s.day:
  return _reply("Your rent at Bayview Apartments is paid through day %d."%g.s.rent,"海景公寓的房租已付到第 %d 天。"%g.s.rent)
 if not stay:return _reply("You don't have an apartment yet. Try Harbor Inn tonight.","你还没有公寓，今晚可以去港湾旅舍。")
 if g.s.day<=3:return _reply("You can stay at Harbor Inn for free tonight.","今晚可以免费住港湾旅舍。")
 if g.s.cash<24:return _reply("Ask Harbor Inn about emergency accommodation tonight.","今晚可以向港湾旅舍申请应急住宿。")
 return _reply("You can stay at Harbor Inn for $24 tonight.","今晚可以花 $24 住港湾旅舍。")

static func _delivery(g):
 var id=int(g.s.get("route",-1))
 if id<0:return _reply("You don't have a delivery right now.","你现在没有待送的包裹。")
 if id>=g.sim.EN.size():return {}
 return _reply("Your parcel goes to "+g.sim.spoken_place(id)+".","你的包裹要送到"+g.sim.ZH[id]+"。")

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
   if job_name!="":return _reply("You told me you're "+job_name+". How's work?","你跟我提过这份工作。最近怎么样？")
   return _reply("You don't have a job in town yet. You can interview at Maple Café.","你在镇上还没入职，可以去枫叶咖啡馆面试。")
  var id=g.sim.KEY.find(job.place)
  return _reply("In Maple Bay you work as a %s at %s."%[job.en.to_lower(),g.sim.spoken_place(id)],"在枫叶湾，你在%s当%s。"%[g.sim.ZH[id],job.title])
 if g.room==0 and _is(t,"what can (?:we|i) do here|what is there to do here"):
  if s.employed:return _reply("Order a drink, meet the guests or check if you can start a shift.","可以点饮料、认识客人，也能看看现在能不能上班。")
  return _reply("Try a pastry, chat with the guests or interview for a barista job.","可以尝点心、找客人聊天，或来面试咖啡师。")
 if _is(t,"(?:can|could|may) i (?:work here|apply for a job here|(?:start|work|take) (?:a|my|another) shift(?: here)?)(?: today| now| right now)?"):
  return _work(g,_site(g,npc))
 if _is(t,"how many shifts (?:did i work|have i worked|have i done)(?: today)?|how much (?:did i earn|have i earned) today|what (?:did i do|have i done) today"):
  # Today's pay includes deliveries and other paid tasks, not just shifts.
  var n=int(s.get("shift",0))
  var d=int(s.get("posts",0))
  var pay=int(s.get("pay",0))
  return _reply("Today you worked %d %s and delivered %d %s. Total earnings: $%d."%[n,"shift" if n==1 else "shifts",d,"parcel" if d==1 else "parcels",pay],"你今天上了 %d 班，送了 %d 件包裹，总收入 $%d。"%[n,d,pay])
 if _is(t,"how much (?:money|cash) (?:do i have|have i got)(?: left| on me)?|what(?:'s| is) my (?:cash|bank) balance|how much (?:money )?do i have in (?:the bank|my account)"):
  var cash=int(s.get("cash",0))
  var bank=int(s.get("bank",0))
  if "bank" in t or "account" in t:return _reply("You have $%d in the bank."%bank,"你的银行存款是 $%d。"%bank)
  if "cash" in t or "on me" in t:return _reply("You have $%d in cash."%cash,"你有 $%d 现金。"%cash)
  return _reply("You have $%d in cash and $%d in the bank."%[cash,bank],"你有 $%d 现金，银行里还有 $%d。"%[cash,bank])
 if _is(t,"what(?:'s| is| do i have| have i got) in my (?:bag|backpack|inventory)|what am i carrying"):return _bag(s)
 if _is(t,"how much energy do i have(?: left)?|what(?:'s| is) my energy(?: level)?|how tired am i"):
  return _reply("Your energy is %d out of 100."%s.energy,"你的体力是 %d / 100。"%s.energy)
 if _is(t,"where can i (?:stay|sleep)(?: tonight)?|do i have a place to stay"):return _home(g,true)
 if _is(t,"where do i live|do i (?:own a home|have an apartment)|is my rent paid|when (?:is my rent due|does my lease end)"):return _home(g,false)
 if _is(t,"(?:do i have|am i on) a delivery|am i delivering (?:anything|a parcel|a package)|where (?:does (?:my|this|the) (?:parcel|package) go|do i deliver (?:my|this|the) (?:parcel|package)|am i delivering (?:it|this))"):return _delivery(g)
 if _is(t,"do we know each other|have we met(?: before)?|do you remember me|are we (?:close )?friends|how (?:well do we know each other|close are we)"):return _relation(g,npc)
 if npc==0 and _is(t,"what did i (?:order|get|have|drink) last time|what(?: was| is|'s) my last order|do you remember (?:my last order|what i ordered last time)"):
  var last=_order(s)
  return last if not last.is_empty() else _reply("I don't have a previous drink order for you yet.","我这里还没有你上次点的饮品记录。")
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

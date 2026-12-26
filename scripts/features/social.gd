extends RefCounted

# A thread is a snapshot, so editing the invitation catalog leaves old conversations readable.
const NAME="social"
const MAX_THREADS=48
const MSG="screen/messages"
const CAL="screen/calendar"
const THREAD="screen/thread"
const EVENT_ICONS={"cafe":"cup","market":"cash","home":"house","library":"book","school":"book","station":"map"}
const COLLEAGUES={
 "barista":["Café","The guests loved your coffee.","Guests · loved · coffee"],
 "cashier":["Market","Your line moved so quickly today!","Line · moved · today"],
 "hotel":["Hotel","Thanks for helping our guests settle in.","Helping · guests · settle"],
 "taxi":["Taxi","The passengers asked me to thank you.","Passengers · asked"],
 "developer":["Dev Team","Your work made the app easier to use.","Work · made · use"]}
const REPLIES=[
 ["I'd love to. I'll come by today!","Love · by · today"],
 ["Could we meet tomorrow instead?","Meet · tomorrow · instead"],
 ["Thanks, but I can't make it this time.","Can't · time"]]
const NOTES=[
 ["Thanks! I'm glad to be part of the team.","Glad · part · team"],
 ["Thanks! Is there anything I can improve?","Anything · improve"]]
# Catalog rows contain sender, venue, subject, English and hint invitation, English and hint
# outcome, a diary sentence, and optionally the condition used by _eligible.
var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://data/social.json"))
var followups=JSON.parse_string(FileAccess.get_file_as_string("res://data/followups.json"))
var selected=-1
var cursor=0
var agenda_day=0
var agenda_page=0
var return_page="phone"
var origin_page=MSG
var clock_stamp=-1
var social_cache={}
var orders={}

# A live order has its own saved progress, so it stays available even if
# routine social messages have pushed an older conversation out of the inbox.
func link_orders(open:Callable,label:Callable,badge:Callable):
 orders={"open":open,"label":label,"badge":badge}

func register(venues):
 venues.add_app("messages","Messages","envelope",open_messages)
 venues.add_badge("messages",unread)
 venues.add_app("calendar","Calendar","planner",open_calendar)
 venues.add_screen("messages",draw_messages,close_list,command)
 venues.add_screen("calendar",draw_calendar,close_list,command)
 venues.add_screen("thread",draw_thread,close_thread,command)
 for key in venues.keys:
  venues.add_action(key,"social","Meet friends  ·  Check plans",meet_here,has_appointment)
  venues.add_greeting(key,"social",greeting)
 venues.occurred.connect(observe)

func _state(game):
 var state=game.sim.extension_state(NAME)
 if not state.get("inbox") is Array:
  state["inbox"]=[]
  state["serial"]=0
 if not state.get("milestones") is Dictionary:state["milestones"]={}
 if not state.get("visits") is Dictionary:state["visits"]={}
 return state

func _send(game,state,template,fields,kind="invite"):
 state.serial=int(state.get("serial",0))+1
 var record={
  "id":state.serial,"template":template,"sender":fields[0],"venue":fields[1],
  "subject":fields[2],"en":fields[3],"zh":fields[4],"kind":kind,
  "day":game.s.day,"when":game.sim.time_label(),"due":game.s.day,
  "stage":"new","seen":false,"choice":-1}
 if kind=="invite":
  record["finish"]=fields[5]
  record["finish_zh"]=fields[6]
  record["diary"]=fields[7]
 state.inbox.push_front(record)
 if state.inbox.size()>MAX_THREADS:state.inbox.pop_back()
 game.sim.dirty=true

func _eligible(game,row):
 if row[0]=="Ruby" and not game.sim.has_child():return false
 if row.size()<9:return true
 match row[8]:
  "friend":return game.sim.greet(game.Life.PEOPLE.find(row[0]))>=6
  "cooked":return game.s.dishes>0
  "bike":return game.s.bike
  "rented":return game.sim.housed()
  "rain":return game.sim.weather()=="Light rain"
  "evening":return game.s.time>=1020
 return false

func _invite(game,state):
 var recent={}
 var busy={}
 if game.venues.friend_plans!=null:
  var plans=game.Life.FriendBook
  for outing in [plans.pending(game.s),plans.offer(game.s)]:
   if not outing.is_empty():busy[game.Life.PEOPLE[outing.who]]=true
 for item in state.inbox:
  if item.kind!="invite":continue
  if recent.size()<7:recent[item.template]=true
  if int(item.due)>=game.s.day:busy[item.sender]=true
 var pool=[]
 for key in catalog:
  var row=catalog[key]
  if key=="welcome" or recent.has(key) or busy.has(row[0]) or not _eligible(game,row):continue
  # Favour personal, weather-specific or time-specific requests.
  var weight=4 if row.size()>8 else (2 if game.sim.greet(game.Life.PEOPLE.find(row[0]))>=6 else 1)
  for n in weight:pool.append(key)
 if pool.is_empty():return
 var key=pool.pick_random()
 _send(game,state,key,catalog[key])

func _career(game,event,details):
 var job=details.get("job","")
 if not COLLEAGUES.has(job):return
 var state=_state(game)
 var key=event+"."+job
 var service=details.get("coaching",{})
 var revisit=event=="shift_completed" and followups.has(job) and (service.has("review") or details.get("correct",0)<details.get("total",0))
 if event=="shift_completed":key+=(".review." if revisit else ".")+str(game.s.day)
 # A prior review from another shift can share this date and job.
 # Replaying the same receipt must still be a no-op.
 if revisit and service.has("review"):
  key+=(".path." if service.has("path") else ".service.")+str(int(service.shift))
 var level=int(details.get("level",1))
 if event=="promoted":key+="."+str(level)
 if state.milestones.has(key):return
 state.milestones[key]=game.s.day
 var office=game.sim.careers.jobs[job].place
 var person=game.Life.PEOPLE[game.Life.KEY.find(office)+1]
 var contact=[person,office]+COLLEAGUES[job]
 var note=[contact[0],contact[1],contact[2]+"  ·  After work",contact[3],contact[4]]
 if event=="hired":note=[contact[0],contact[1],contact[2]+"  ·  New job","Welcome to the team! We're glad you're here.","Welcome · team · here"]
 if event=="promoted":
  var ranks=game.sim.careers.jobs[job].ranks
  var title=ranks[clampi(level,0,ranks.size()-1)]
  note=[contact[0],contact[1],"Promotion  ·  "+title,"Congratulations on your promotion! You earned it.","Congratulations · promotion · earned"]
 if revisit:
  var exercise=service.get("review",followups[job])
  note[2]=contact[2]+"  ·  Shift review"
  note[3]=exercise.ask[0]
  note[4]=exercise.ask[1]
  _send(game,state,key,note,"note")
  state.inbox.front().exercise=exercise.duplicate(true)
 else:_send(game,state,key,note,"note")
 game.sim.save()

func _sync(game):
 var state=_state(game)
 var stamp=game.s.day*24+int(game.s.time/60)
 if stamp==clock_stamp and is_same(social_cache,state):return state
 social_cache=state
 clock_stamp=stamp
 var updated=false
 var day=game.s.day
 if int(state.get("date",0))!=day:
  for record in state.inbox:
   if record.kind=="invite" and record.stage in ["new","booked"] and record.due<day:
    record.stage="expired"
    record.seen=true
  for key in state.milestones.keys():
   if key.begins_with("shift_completed.") and int(state.milestones[key])<day:state.milestones.erase(key)
  if not state.get("introduced",false):
   _send(game,state,"welcome",catalog.welcome)
   state.introduced=true
  state.date=day
  _invite(game,state)
  updated=true
 if game.s.time>=1020 and state.get("evening",0)!=day:
  state.evening=day
  _invite(game,state)
  updated=true
 if updated:game.sim.save()
 return state

func observe(game,_place,event,details):
 match event:
  "clock_changed","day_started":
   _sync(game)
  "hired","shift_completed","promoted":
   _sync(game)
   _career(game,event,details)

func unread(game)->int:
 var n=0
 if not orders.is_empty():n+=orders.badge.call(game)
 for record in _messages(game):
  if not record.seen:n+=1
 return n

# A return invitation is a view of the outing, never a second payable visit.
func _messages(game):
 var inbox=_sync(game).inbox
 if game.venues.friend_plans==null:return inbox
 var row=game.venues.friend_plans.calendar_item(game)
 var rows=[row] if row.get("returning",false) else []
 var read_stories=[]
 if game.venues.friend_stories!=null:
  for item in game.venues.friend_stories.messages(game):
   if item.seen:read_stories.append(item)
   else:rows.append(item)
 if read_stories.is_empty():return rows+inbox
 # Unfinished stories stay close to today's messages, above the old archive.
 var first_old=inbox.find_custom(func(item):return item.day<game.s.day)
 if first_old<0:return rows+inbox+read_stories
 return rows+inbox.slice(0,first_old)+read_stories+inbox.slice(first_old)

func _clashes(game,record,day):
 if game.venues.friend_plans==null:return false
 var p=game.Life.FriendBook.pending(game.s)
 if not p.has("previous") or p.day!=day or game.Life.PEOPLE[p.who]!=record.sender:return false
 game.notice("You have plans with "+record.sender+" that day. Pick another.")
 return true

func _current(game):
 for record in _sync(game).inbox:
  if record.id==selected:return record
 return {}

func _appointment(game):
 if game.room<0:return {}
 var venue=game.venues.key_at(game.room)
 for r in _sync(game).inbox:
  if r.venue==venue and r.stage=="booked" and r.due==game.s.day:return r
 return {}

func has_appointment(game):return not _appointment(game).is_empty()

func greeting(game):
 var record=_appointment(game)
 if record.is_empty():return []
 if game.Life.PEOPLE[game.room+1]!=record.sender:
  return [record.sender+" is waiting for you!",record.sender+" is waiting here."]
 if int(_state(game).visits.get(record.sender,0))>0:
  return ["Great to see you again, Alex!","Great · see · alex"]
 return ["I'm so glad you could make it!","Glad"]

func meet_here(game):
 var record=_appointment(game)
 if not record.is_empty():_select(game,int(record.id))

func _reply(game,record,choice):
 if record.stage!="new" or choice<0:return
 var note=record.kind=="note"
 if choice>=(2 if note else 3):return
 if not note and record.due!=game.s.day:return
 if not note and choice<2 and _clashes(game,record,game.s.day+choice):return
 var person=game.Life.PEOPLE.find(record.sender)
 record.choice=choice
 record.seen=true
 if note:
  record.stage="answered"
  game.sim.reward(person,1)
  if choice==1 or record.has("exercise"):game.s.xp+=5
 elif choice==2:
  record.stage="declined"
 else:
  record.stage="booked"
  record.due=game.s.day+choice
  game.sim.reward(person,1)
 game.sim.save()

func _meet(game,record):
 if record.stage!="booked" or game.s.day!=record.due or game.venues.key_at(game.room)!=record.venue:return
 if game.s.time>1424:
  game.notice("Not enough time today. Try tomorrow." if record.choice==0 else "Less than 15 min left. Meet another day.")
  return
 record.stage="met"
 var state=_state(game)
 state.visits[record.sender]=int(state.visits.get(record.sender,0))+1
 game.sim.reward(game.Life.PEOPLE.find(record.sender),5)
 game.s.xp+=15
 game.sim.advance(15)
 game.sim.event(record.diary)
 game.sim.save()
 game.venues.emit_event(game,"social_visit",{"sender":record.sender,"id":record.template})

func _select(game,id):
 selected=id
 var record=_current(game)
 if record.is_empty():return
 origin_page=game.page
 if not record.seen:
  record.seen=true
  game.sim.save()
 game.display(THREAD)

func open_messages(game):
 _sync(game)
 cursor=0
 return_page=game.page
 game.display(MSG)
func open_calendar(game):
 _sync(game)
 agenda_day=game.s.day
 agenda_page=0
 return_page=game.page
 game.display(CAL)
func close_list(game):game.display(return_page)
func close_thread(game):game.display(origin_page)
func _agenda(game):
 var rows=[]
 if game.venues.first_date!=null:
  var date=game.venues.first_date.calendar_item(game)
  if date.get("due",-1)==agenda_day:rows.append(date)
 if game.venues.friend_plans!=null:
  var plan=game.venues.friend_plans.calendar_item(game)
  if plan.get("due",-1)==agenda_day:rows.append(plan)
 for item in _sync(game).inbox:
  if item.kind=="invite" and item.due==agenda_day:rows.append(item)
 return rows

func command(game,op):
 if game.page==CAL and op=="first_date" and game.venues.first_date!=null:
  if game.venues.first_date.calendar_item(game).get("due",-1)==agenda_day:game.venues.first_date.open(game)
  return
 if game.page==MSG and op.begins_with("story:") and game.venues.friend_stories!=null:
  var key=op.trim_prefix("story:")
  if key.is_valid_int() and game.Life.FriendStory.phase(game.s,int(key)) in ["ready","update"]:
   game.venues.friend_stories.open(game,int(key))
  return
 if game.page in [CAL,MSG] and op=="outing" and game.venues.friend_plans!=null:
  game.venues.friend_plans.open(game)
  return
 if game.page==CAL and op=="season":
  game.venues.seasons.open(game,agenda_day)
  return
 if game.page==MSG and op=="orders" and not orders.is_empty():
  orders.open.call(game)
  return
 if game.page==THREAD:
  var message=_current(game)
  if message.is_empty():return
  if op.begins_with("preview:") and message.stage=="new":
   var value=op.trim_prefix("preview:")
   var lines=_options(message)
   if value.is_valid_int() and int(value)>=0 and int(value)<lines.size():game.say_english(lines[int(value)][0])
   return
  match op:
   "yes":_reply(game,message,0)
   "later":_reply(game,message,1)
   "skip":_reply(game,message,2)
   "go":
    if message.stage=="booked" and message.due==game.s.day:game.navigate(game.Life.KEY.find(message.venue))
   "meet":_meet(game,message)
   "defer":
    if message.stage=="booked" and message.due==game.s.day and message.choice==0:
     if _clashes(game,message,game.s.day+1):return
     message.due=game.s.day+1
     message.choice=1
     game.sim.save()
   "listen":game.say_english(message.en)
   "mine":
    if message.choice>=0:game.say_english(_mine(message)[0])
   "answer":
    if message.stage!="new":game.say_english(_outcome(message)[0])
   "calendar":
    agenda_day=clampi(int(message.due),game.s.day,game.s.day+6)
    agenda_page=0
    if origin_page=="site":return_page="site"
    game.display(CAL)
  return
 var args=op.split(":")
 if args[0]=="open" and args.size()==2 and args[1].is_valid_int():
  _select(game,int(args[1]))
 elif args[0]=="day" and args.size()==2 and args[1].is_valid_int():
  agenda_day=game.s.day+clampi(int(args[1]),0,6)
  agenda_page=0
  game.focus=-1
 elif op=="listen":
  var items=_agenda(game) if game.page==CAL else _messages(game)
  var idx=(agenda_page*3 if game.page==CAL else cursor*4)
  if idx<items.size():game.say_english(items[idx].en)
 elif op=="calendar":
  agenda_day=game.s.day
  agenda_page=0
  game.display(CAL)
 elif op=="list":
  cursor=0
  game.display(MSG)
 elif op in ["next","prev"]:
  var d=1 if op=="next" else -1
  if game.page==CAL:agenda_page=posmod(agenda_page+d,maxi(1,ceili(_agenda(game).size()/3.0)))
  else:cursor=posmod(cursor+d,maxi(1,ceili(_messages(game).size()/4.0)))
  game.focus=-1

func _options(r):
 if r.has("exercise"):return r.exercise.options
 return NOTES if r.kind=="note" else REPLIES
func _mine(r):
 return _options(r)[int(r.choice)]

func _outcome(r):
 match r.stage:
  "met":return [r.finish,r.finish_zh]
  "booked":
   if int(r.choice)==1:return ["Tomorrow works for me. See you then!","Tomorrow · works · see"]
   return ["Great! I'll save you a spot.","Great · save · spot"]
  "declined":return ["No worries. Maybe another time!","No · worries · time"]
  "answered":
   if r.has("exercise"):return r.exercise.feedback[int(r.choice)]
   if int(r.choice)==1:return ["Ask a teammate to show you their routine.","Ask · teammate · routine"]
   return ["See you at work!","See you at work!"]
 return ["Let's try again another day.","Try · again · day"]

func _status(game,r):
 match r.stage:
  "update":return "Meet" if r.seen else "Update"
  "met":return "Met up"
  "booked":return "Today" if game.s.day==r.due else "Tomorrow"
  "declined":return "Declined"
  "answered":return "Replied"
  "expired":return "Expired"
 return "Unread" if not r.seen else "Reply due"

func _pager(game,prefix,index,count):
 if count<2:return
 game.button(495,390,116,46,"Previous",prefix+"/prev")
 game.txt("%d / %d"%[index+1,count],652,412,16,game.SLATE,1,72)
 game.button(694,390,116,46,"Next",prefix+"/next")

func _venue(game,item):
 if item.kind=="first_date":return "White Beach"
 return game.Life.ZH[game.Life.KEY.find(item.venue)]

func _row(game,prefix,item,y,h):
 var active=item.stage=="booked"
 var bg=game.MINT if active else (game.PAPER if item.seen else game.WHITE)
 var action="/outing"
 if item.kind=="friend_story":action="/story:"+str(item.who)
 elif item.kind=="first_date":action="/first_date"
 elif item.kind!="outing":action="/open:"+str(int(item.id))
 game.button(23,y,788,h,"",prefix+action,bg)
 game.pic("envelope" if item.kind=="friend_story" else EVENT_ICONS.get(item.venue,"chat"),54,y+h*.5,34)
 game.txt(item.sender,82,y+18,19,game.TEAL,0,109)
 game.txt(item.subject,195,y+18,17,game.INK,0,310)
 var stamp="Day %d  %s"%[int(item.day),item.when] if item.day else item.when
 game.txt(stamp,656,y+18,14,game.SLATE,2,150)
 var sub=item.en if prefix==MSG else _venue(game,item)+"  ·  "+item.en
 game.txt(sub,82,y+h-17,16,game.SLATE,0,574)
 var chip=game.TEAL if active else (game.PALE if item.seen else game.GOLD)
 game.card(game.rect(678,y+h*.5-17,116,34),chip,14,0)
 game.txt(_status(game,item),736,y+h*.5-1,16,game.WHITE if active else game.INK,1,100)

func draw_messages(game):
 var rows=_messages(game)
 var count=maxi(1,ceili(rows.size()/4.0))
 cursor=posmod(cursor,count)
 game.panel(834,454,"Messages  ·  %d unread"%unread(game),"envelope")
 if not orders.is_empty():
  var text=orders.label.call(game)
  if text!="":game.button(378,13,226,44,text,MSG+"/orders",game.GOLD if orders.badge.call(game)>0 else game.PAPER,"parcel",16)
 game.button(615,13,144,44,"Calendar",MSG+"/calendar",game.MINT,"book",17)
 for idx in mini(4,rows.size()-cursor*4):
  _row(game,MSG,rows[cursor*4+idx],73+idx*77,68)
 game.txt("Reply to an invitation and arrange a time to meet.",28,412,17,game.SLATE,0,455)
 _pager(game,MSG,cursor,count)

func draw_calendar(game):
 agenda_day=clampi(agenda_day,game.s.day,game.s.day+6)
 var rows=_agenda(game)
 var count=maxi(1,ceili(rows.size()/3.0))
 agenda_page=posmod(agenda_page,count)
 game.panel(834,454,"Calendar","planner")
 game.txt(game.sim.day_label()+"    "+game.sim.time_label(),139,34,18,game.TEAL,0,289)
 game.button(459,13,144,44,"Seasons",CAL+"/season",game.GOLD,"book",17)
 game.button(615,13,144,44,"Messages",CAL+"/list",game.MINT,"chat",17)
 var climate=game.Life.Climate
 var booked={}
 if game.venues.friend_plans!=null:
  var plan=game.Life.FriendBook.pending(game.s)
  if not plan.is_empty():booked[plan.day]=1
 if game.venues.first_date!=null:
  var date=game.venues.first_date.calendar_item(game)
  if not date.is_empty():booked[date.day]=booked.get(date.day,0)+1
 for item in _state(game).inbox:
  if item.stage=="booked":
   var due=int(item.due)
   booked[due]=booked.get(due,0)+1
 for dx in 7:
  var d=game.s.day+dx
  var x=23+dx*113
  var season=climate.season(d)
  var festival=climate.weekend(d)
  var fill=game.MINT if booked.has(d) else (Color("ffe1cd") if festival else game.PAPER)
  game.button(x,70,106,85,"",CAL+"/day:"+str(dx),game.GOLD if d==agenda_day else fill)
  game.txt("Today" if dx==0 else game.Life.DAYS[(d-1)%7],x+53,89,18,game.INK,1,70)
  game.txt(climate.SEASONS[season]+"  ·  "+climate.forecast(d),x+53,114,15,game.SLATE,1,98)
  game.txt(climate.FESTIVALS[season] if festival else "Day %d"%d,x+53,137,15,game.TEAL,1,98)
  if booked.has(d):
   game.ui.draw_circle(game.origin+Vector2(x+90,88),11,game.TEAL,true,-1,true)
   game.txt(booked[d],x+90,87,14,game.WHITE,1,18)
 var book=game.Life.SeasonBook
 var event=book.entries[book.today(game.s,agenda_day)]
 var place=game.Life.ZH[game.Life.KEY.find(event.place)]
 game.txt("Day %d   ·   Invites & Plans"%agenda_day,27,177,17,game.INK,0,278)
 var detail=event.title+"    ·    "+place if game.sim.has_child() else "Forecast    ·    "+climate.forecast(agenda_day)
 game.txt(detail,806,177,16,game.TEAL,2,484)
 if rows.is_empty():
  game.card(game.rect(23,199,788,182),game.PAPER,15,0)
  game.pic("chat",417,241,46)
  game.txt("No plans for this day.",417,285,21,game.TEAL,1)
  game.txt("Try asking to meet tomorrow when an invitation arrives.",417,322,17,game.SLATE,1)
 for idx in mini(3,rows.size()-agenda_page*3):
  _row(game,CAL,rows[agenda_page*3+idx],198+idx*64,57)
 game.txt("Check for invitations each morning and at 17:00.",28,412,17,game.SLATE,0,450)
 _pager(game,CAL,agenda_page,count)

func _bubble(game,lines,y,op,mine=false):
 var x=84 if mine else 23
 game.card(game.rect(x,y,727,75),game.MINT if mine else game.PAPER,16,2)
 game.txt(lines[0],x+18,y+(23 if game.s.cn else 37),19,game.INK,0,628)
 if game.s.cn:game.txt(lines[1],x+18,y+52,16,game.SLATE,0,628)
 game.button(x+659,y+12,54,51,"",THREAD+"/"+op,game.WHITE,"sound")

func draw_thread(game):
 var r=_current(game)
 if r.is_empty():
  game.panel(500,150,"Message archived","chat")
  return
 game.panel(834,454,r.sender+"  ·  "+r.subject,"chat")
 game.txt("Day %d  %s     Bond %d"%[int(r.day),r.when,game.sim.greet(game.Life.PEOPLE.find(r.sender))],750,34,16,game.SLATE,2,257)
 _bubble(game,[r.en,r.zh],71,"listen")
 var detail=_venue(game,r)
 if r.kind=="invite":detail+="   ·   Day %d  %s   ·   15 min to meet"%[int(r.due),game.Life.DAYS[(int(r.due)-1)%7]]
 game.txt(detail,30,171,17,game.SLATE,0,570)
 game.txt(_status(game,r),799,171,17,game.TEAL,2,144)
 if r.stage=="new":
  var options=_options(r)
  for i in options.size():
   var y=196+80*i
   var op=["yes","later","skip"][i]
   game.button(23,y,715,69,"",THREAD+"/"+op,game.MINT if i==0 else game.PAPER)
   game.button(748,y,63,69,"",THREAD+"/preview:"+str(i),game.PAPER,"sound")
   game.txt(options[i][0],45,y+(22 if game.s.cn else 34),19,game.INK,0,590)
   if game.s.cn:game.txt(options[i][1],45,y+49,16,game.SLATE,0,590)
   game.txt("Send",692,y+34,17,game.TEAL,1,78)
  if r.has("exercise"):game.txt("Listen to both replies and pick one. Earn 5 XP for a review.",32,396,17,game.TEAL,0,742)
  elif r.kind=="note":game.txt("Reply to grow closer. Ask for advice to gain 5 XP.",32,396,17,game.SLATE,0,742)
  return
 if r.choice>=0:_bubble(game,_mine(r),196,"mine",true)
 _bubble(game,_outcome(r),284 if r.choice>=0 else 196,"answer")
 if r.stage=="booked" and r.due==game.s.day:
  if r.choice==0:game.button(23,380,204,53,"Move to tomorrow",THREAD+"/defer",game.PAPER)
  if game.venues.key_at(game.room)==r.venue:
   game.button(489,380,322,53,"Meet up  ·  15 min",THREAD+"/meet",game.GOLD,"chat")
  else:game.button(489,380,322,53,"Go to "+_venue(game,r),THREAD+"/go",game.GOLD,"map")
 else:
  if r.stage=="met":game.txt("Met up   ·   Bond +5   ·   XP +15",28,407,18,game.TEAL)
  elif r.stage=="answered":game.txt("Reply sent   ·   Bond +1"+("   ·   XP +5" if r.choice==1 or r.has("exercise") else ""),28,407,18,game.TEAL)
  elif r.stage=="booked":game.txt("It's a date! Get directions from the calendar tomorrow.",28,407,18,game.TEAL)
  game.button(592,380,219,53,"Calendar",THREAD+"/calendar",game.MINT,"book")

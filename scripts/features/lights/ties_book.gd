extends RefCounted

# A personal journal per generation. Only people involved have a record.
# NPC IDs are permanent. Family guests use the existing birth-order slots.
const Weekend=preload("res://scripts/features/lights/ties_weekend.gd")
const B=preload("res://scripts/features/lights/bonds_book.gd")
const V=B.V
const N=V.N
const R=V.Residents
const Num=V.Num
const Kids=B.Kids
const Counter=preload("res://scripts/features/lights/shopfront_book.gd")
const M=preload("res://scripts/features/lights/moving_book.gd")
const Fund=preload("res://scripts/features/lights/bequest.gd")
const IDS=V.IDS
const KEY="ties"
const FAVORS=[
 ["My parcel is too plain. Can you wrap it?","Ribbon","Compass","Water"],
 ["The mint is drooping in my window.","Ribbon","Compass","Water"],
 ["I lost the way north. Bring a little help?","Ribbon","Compass","Water"]]
const MEALS=["Pie","Pasta","Soup"]
const PLAY=["Cards","Stories","Songs"]
const NOTE=["the lost library card","a recipe for jam","the ferry timetable"]
const WHY=["I wanted to renew your book.","I wanted to make jam with you.","I was planning our trip together."]

static func read(s):return s.get("extensions",{}).get("lights",{}).get(KEY,{})
static func fresh():return {"people":{},"dinner":{},"event":{}}
static func blank():
 return {"chat":0,"secret":0,"helper":0,"rumor":0,"hurt":0,"invite":0,"declined":0,"since":0,"favor":0,
  "week":0,"played":0,"mode":0,"tries":0,"hits":0,"won":0,"lost":0,"teams":0,"truce":false}

static func profile(s,id):return read(s).get("people",{}).get(str(int(id)),blank())
static func row(h,id):return h.data.people.get_or_add(str(int(id)),blank())
static func person(sim,id):
 if id==0:return "You"
 if id<21:return sim.PEOPLE[int(id)]
 var kids=Kids.profiles(sim.s)
 return V.Legacy.display(kids[int(id)-21].name) if kids.size()>int(id)-21 else "Family"

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=3+int(d.has("weekend")) or not Weekend.valid(d.get("weekend",{}),s):return false
 if not d.get("people") is Dictionary or not d.get("dinner") is Dictionary or not d.get("event") is Dictionary:return false
 var fields=blank()
 for k in d.people:
  if not k is String or not k.is_valid_int() or str(int(k))!=k or not V.D._adult(int(k)):return false
  var r=d.people[k]
  if not r is Dictionary or r.size()!=fields.size() or not r.has_all(fields.keys()) or not r.truce is bool:return false
  for key in ["chat","hurt","invite","declined","since","favor","week","played","won","lost","teams"]:
   if not Num.integer(r[key],0,s.day):return false
  if not Num.integer(r.secret,0,6) or not Num.integer(r.helper,0,20):return false
  if r.helper!=0 and (not V.D._adult(r.helper) or r.helper==int(k)):return false
  if (r.helper>0)!=(r.secret>=5):return false
  if not Num.integer(r.rumor,0,4) or (r.rumor==3)!=(r.hurt>0):return false
  if r.since and (r.invite==0 or r.since<r.invite):return false
  if r.invite and r.declined>=r.invite:return false
  if r.favor and (not r.since or r.favor<r.since):return false
  if r.week and (not r.since or r.since+7*r.week>s.day):return false
  if not Num.integer(r.mode,0,2) or not Num.integer(r.tries,0,2) or not Num.integer(r.hits,0,r.tries):return false
  if not r.mode and r.tries:return false
  if r.won+r.lost+r.teams+int(r.mode>0)>r.played:return false
  if (r.truce or r.teams or r.mode==2) and r.won+r.lost<2:return false
 var a=d.dinner
 if not a.is_empty():
  if a.size()!=7 or not Num.integer(a.get("day"),1,s.day) or not a.get("read") is bool:return false
  if a.read and a.day==s.day:return false
  if not V.D._adult(a.get("a")) or not (V.D._adult(a.get("b")) or Num.integer(a.get("b"),21,23)) or a.a==a.b:return false
  if not Num.integer(a.get("score"),0,3) or not a.get("away") is bool or (a.away and a.b<21):return false
  if not a.get("wishes") is Array or a.wishes.size()!=3:return false
  if a.wishes.any(func(v):return not v is bool) or a.wishes.count(true)!=a.score:return false
  if a.b>=21 and (not Kids.valid(Kids.stored(s),s) or Kids.profiles(s).size()<=int(a.b)-21):return false
 var e=d.event
 if not e.is_empty():
  if e.size()!=4 or not Num.integer(e.get("day"),1,s.day) or not Num.integer(e.get("scene"),0,2):return false
  if not Num.integer(e.get("option"),0,2) or not V.D._adult(e.get("who")):return false
 return true

static func can(h,minutes,cash=0):
 if not h.sim.is_solo() or h.sim.source=="blocked":return false
 if h.s.time+minutes>1439:
  h.toast("Too late tonight. Come back tomorrow.")
  return false
 if h.s.cash<cash:
  h.toast("You need $%d in cash."%cash)
  return false
 return true

static func finish(h,id,minutes,line,points=0,trust=0,cost=0):
 if cost:h.sim.pay(cost)
 if minutes:h.sim.advance(minutes)
 if points or trust:
  V._change(h.sim,id,points,trust)
  B.record(h.sim,id,"grudge" if trust<0 else "shared",line,trust)
  V._record(h.sim,id,"Bay Ties",line)
 h.sim.event(person(h.sim,id)+"  ·  "+line)
 h.save()
 h.toast(line)
 return true

static func chat(h,id):
 if profile(h.s,id).chat==h.s.day or not can(h,10):return false
 row(h,id).chat=int(h.s.day)
 return finish(h,id,10,["We swapped books on the pier.","We watered the mint.","We raced to the corner.","We traded recipes.","We looked for seals."][V.personality(h.s,id)],3,3)

# Secret stages: told, consent granted/refused, kept, shared, betrayed.
static func secret(h,id,action,other=0):
 var r=profile(h.s,id)
 if action=="listen":
  if r.secret or not can(h,10):return false
  if V.profile(h.s,id).trust<3 and h.sim.greet(id)<4:
   h.toast("Chat first. Reach 3 trust or 4 friendship.")
   return false
  row(h,id).secret=1
  return finish(h,id,10,"A secret between us.",1,1)
 if not (r.secret in [1,2,3]) or not can(h,5):return false
 if action=="ask" and r.secret==1:
  r.secret=2 if V.profile(h.s,id).trust>=7 and not B.unresolved(h.s,id) else 3
  return finish(h,id,5,"Yes. Please ask one friend." if r.secret==2 else "Please keep it between us.",0,1)
 if action=="keep":
  r.secret=4
  return finish(h,id,5,"You kept my secret. Thank you.",2,3)
 if action!="tell" or not V.D._adult(other) or other==id:return false
 var ok=r.secret==2
 r.helper=int(other)
 r.secret=5 if ok else 6
 var name=person(h.sim,other)
 var response="I thought this was private."
 if ok:
  response=["I can read the first chapter.","I'll bring a stamp.","I'll ask the shelter.","I'll cover breakfast.","Let's tune up that old car."][V.personality(h.s,id)]
  V._change(h.sim,other,1,1)
 V._record(h.sim,other,"A secret from "+person(h.sim,id),response)
 return finish(h,id,5,name+" offered to help." if ok else "I never said you could tell "+name+".",int(ok)*3,4 if ok else -6)

# A bystander knows only the envelope. A real love note cannot be dismissed
# as this unrelated misunderstanding, and its relationship repair stays in Bonds.
static func witness(id):return IDS[(IDS.find(int(id))+1)%IDS.size()]
static func recipient(id):return IDS[(IDS.find(int(id))+2)%IDS.size()]
static func rumor(h,id,action):
 var r=profile(h.s,id)
 if B.person(h.s,id).envy>0:return false
 if r.rumor==0 and action=="hear" and can(h,5):
  row(h,id).rumor=1
  return finish(h,witness(id),5,"I saw an envelope. I couldn't see inside.")
 if r.rumor==1 and action=="check" and can(h,10):
  r.rumor=2
  return finish(h,recipient(id),10,"It was "+NOTE[id%3]+"!")
 if r.rumor in [1,2] and action=="blame" and can(h,5):
  r.rumor=3
  r.hurt=int(h.s.day)
  return finish(h,id,5,"It hurt to hear you brush me off.",0,-3)
 if r.rumor==2 and action=="explain" and can(h,15):
  r.rumor=4
  return finish(h,id,15,"Thanks for clearing that up.",2,3)
 if r.rumor==3 and h.s.day>r.hurt and action=="mend" and can(h,30):
  r.rumor=4
  r.hurt=0
  var past=B.row(h.sim,id)
  past.grudge=maxi(0,int(past.grudge)-3)
  return finish(h,id,30,"You showed up for me. We made peace.",1,3)
 return false

static func request(s,id):return (int(s.day)+id)%3
static func friendship(h,id,action,n=-1):
 var r=profile(h.s,id)
 var today=int(h.s.day)
 if not r.since:
  if action=="invite" and (B.unresolved(h.s,id) or B.affection(h.sim,id)<6):return false
  if action=="invite" and r.invite==0 and r.declined<today and can(h,5):
   row(h,id).invite=today
   return finish(h,id,5,"Would you like to be best friends?")
  if not r.invite or action not in ["accept","pass"]:return false
  if action=="pass":
   r.invite=0
   r.declined=today
   return finish(h,id,0,"Let's stay friends. No pressure.")
  if B.unresolved(h.s,id) or B.affection(h.sim,id)<6:
   h.toast("Reach 6 affection and settle any arguments first.")
   return false
  r.since=today
  return finish(h,id,0,"It's official. Best friends!",3,3)
 if B.unresolved(h.s,id):return false
 if action=="help" and r.favor!=today and n==[0,2,1][request(h.s,id)] and can(h,20):
  r.favor=today
  return finish(h,id,20,"You always know just what to bring.",2,2)
 var week=(today-int(r.since))/7
 if action=="week" and r.week<week and can(h,35,5):
  r.week=week
  V.Daily.benefit(h.sim,{"fun":20,"social":18},"painting",2)
  return finish(h,id,35,"We painted the bay together. Happy friend day!",4,4,5)
 return false

# Pay for the round before sailing. Each stroke is stored before the next one.
static func race(h,id,action):
 var r=profile(h.s,id)
 if r.mode or r.played==h.s.day:return false
 if action not in ["solo","team","peace"]:return false
 if action!="solo" and r.won+r.lost<2:return false
 if action=="peace":
  if r.truce or not can(h,15):return false
  r.truce=true
  r.played=int(h.s.day)
  return finish(h,id,15,"We shook hands and retired the rivalry.",3,4)
 if not can(h,20):return false
 r=row(h,id)
 r.mode=1 if action=="solo" else 2
 if r.mode==1:r.truce=false
 r.played=int(h.s.day)
 h.sim.advance(20)
 h.save()
 return true

static func stroke(h,id,hit):
 var r=profile(h.s,id)
 if not r.mode:return false
 r.tries+=1
 r.hits+=int(hit)
 if r.tries<3:
  h.save()
  return true
 var success=r.hits>=2
 var line=""
 if r.mode==2:
  r.teams+=1
  line="We brought the mail boat home!" if success else "We missed the tide. Let's train together."
 elif success:
  r.won+=1
  line="You won! Next time I'll take the inside lane."
 else:
  r.lost+=1
  line="I crossed first! A rematch tomorrow?"
 var team=r.mode==2
 r.mode=0
 r.tries=0
 r.hits=0
 V.Daily.benefit(h.sim,{"fun":10},"sport",2 if success else 1)
 return finish(h,id,0,line,3 if success else 1,4 if team and success else 1)

static func needs_space(s,a,b):
 if b>=21:return false
 var i=R.pos(R.world(s),a)
 if i>=0 and R.peer(s,a)==b:return R.world(s).links[i/2].fight>0
 return B.unresolved(s,a) or B.unresolved(s,b) or minf(V.profile(s,a).trust,V.profile(s,b).trust)<3

static func dinner(h,a,b,separate,meal,game):
 var s=h.s
 var d=h.data.dinner
 if d and (not d.read or d.day==s.day):return false
 var children=Kids.profiles(s)
 if a==b or not V.D._adult(a) or not (V.D._adult(b) or Num.integer(b,21,20+children.size())):return false
 if not Num.integer(meal,0,2) or not Num.integer(game,0,2) or not separate is bool:return false
 if not can(h,60,8+meal*2):return false
 var wishes=[needs_space(s,a,b)==separate,meal==a%3,game==b%3]
 var score=wishes.count(true)
 var away=b>=21 and children[b-21].get("away",false)
 h.data.dinner={"day":int(s.day),"a":a,"b":b,"away":away,"score":score,"wishes":wishes,"read":false}
 V.Daily.benefit(h.sim,{"fun":5*score,"social":20,"hunger":22},"cooking",1+score)
 return finish(h,a,60,"Dinner is over. Check the post tomorrow.",0,0,8+meal*2)

static func mail(h):
 var d=h.data.dinner
 if d.is_empty() or d.read or d.day>=h.s.day:return false
 d.read=true
 var b=int(d.b)
 if b>=21:
  var children=Kids.profiles(h.s)
  if b-21<children.size():Kids.add_bond(h.s,children[b-21].name,1+int(d.score))
 else:
  V._change(h.sim,b,1+int(d.score),1+int(d.score))
  V._record(h.sim,b,"Dinner with "+person(h.sim,d.a),feedback(d)[1])
 return finish(h,int(d.a),0,feedback(d)[0],1+int(d.score),1+int(d.score))

static func feedback(d):
 var food="I loved the "+MEALS[int(d.a)%3].to_lower()+"!" if d.wishes[1] else "Let's have "+MEALS[int(d.a)%3].to_lower()+" next time."
 var fun="Those "+PLAY[int(d.b)%3].to_lower()+" made my day!" if d.wishes[2] else "How about "+PLAY[int(d.b)%3].to_lower()+" next time?"
 var seat="The seats were perfect." if d.wishes[0] else "Let's switch seats next time."
 return [food+" "+seat,fun]

# Help is optional. Quotes are rechecked against the active home, move or shop.
# A cash payment and a fund withdrawal are alternatives, never two charges.
const MINUTES=[[45,15,15],[40,20,20],[35,15,15]]
const FEES=[[0,16,16],[0,24,24],[0,12,12]]
const RESULTS=[["We fixed the freezer together.","A mechanic repaired the freezer."],
 ["We saved the sign, but used one item.","The crew fixed the sign and restocked one item."],
 ["We covered the van. Packing can continue.","The moving crew handed over the keys."]]

static func incident(h,id,scene,option,shop):
 var s=h.s
 if scene not in [0,1,2] or option not in [0,1,2] or h.data.event.get("day")==s.day:return false
 var cost=FEES[scene][option]
 var minutes=MINUTES[scene][option]
 var pot=Fund.read(s)
 if option==2 and pot.get("pot",0)<cost:
  h.toast("Not enough in the family fund.")
  return false
 if not can(h,minutes,0 if option==2 else cost):return false
 if scene==1:
  var store=Counter.stores(s).get(str(shop),{})
  if store.is_empty():return false
  var next=int(store.stock)+(-1 if option==0 else 1)
  if next<0 or next>20+10*store.tier:
   h.toast("Check your stock. Pick the other repair.")
   return false
  store.stock=next
  store.style=maxi(1,store.style)
 elif scene==2:
  var moving=M.read(s)
  var o=moving.get("offer",{})
  if o.is_empty() or not R.active(s) or not M.available(h.sim,o.who):return false
  if option==0:
   var mover=M.person(s,o.who)
   mover.money=mini(999999,int(mover.money)+8)
  elif not M.settle(h.sim,moving,false):return false
 else:
  V.Daily.benefit(h.sim,{"fun":7},"cooking",2)
  s.meals+=1
 if option==2:
  pot.pot-=cost
  Fund.note(pot,s.day,1,cost)
 h.data.event={"day":int(s.day),"scene":scene,"option":option,"who":id}
 var helped=option==0
 return finish(h,id,minutes,RESULTS[scene][int(not helped)],2 if helped else 0,2 if helped else 0,cost if option==1 else 0)

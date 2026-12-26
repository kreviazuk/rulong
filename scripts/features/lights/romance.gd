extends RefCounted
# The fixed relationship slots drive homes and schedules. Sentiment belongs
# to two people and follows them even if their usual companions change.
const Num=preload("res://scripts/features/learning_book.gd")
const WHY={
 "new":"They are still getting to know each other.",
 "coffee":"A long chat brought them closer.",
 "date":"They decided to start dating.",
 "rivals":"They argued over a friendly competition.",
 "bills":"Money worries led to a disagreement.",
 "silence":"They have not been making time for each other.",
 "peace":"They apologized and made a fresh start.",
 "split":"They broke up after too many disagreements.",
 "again":"They decided to give it another chance.",
 "married":"They got married by the sea.",
 "baby":"They welcomed a baby into the family.",
 "ask":"You encouraged them to talk things through.",
 "wait":"You suggested a little time apart.",
 "slow":"They gave each other room to breathe.",
 "friends":"They would rather stay friends for now.",
 "help":"You helped them clear the air.",
 "spark":"Their shared hobby brought them closer."
}
const PAPER="fffaf0"
const GREEN="226f67"
const INK="234552"
const GOLD="ffcb72"
const MINT="c4ead9"
const PEACH="ffc3ab"
const COOL=3

static func key(a,b):
 return str(mini(a,b)*100+maxi(a,b))

static func valid(rows,s,ids):
 if not rows is Dictionary or rows.size()>171:return false
 var tips=0
 for code in rows:
  if not code is String or not code.is_valid_int() or code.length()>4:return false
  var a=int(code)/100
  var b=int(code)%100
  if a not in ids or b not in ids or a>=b or code!=key(a,b):return false
  var r=rows[code]
  if not r is Dictionary or r.size()!=6 or not r.has_all(["spark","strain","split","when","why","peak"]):return false
  if not Num.integer(r.spark,0,100) or not Num.integer(r.strain,0,100) or not Num.integer(r.peak,25,100):return false
  if not Num.integer(r.when,1,s.day) or not Num.integer(r.split,0,r.when) or not WHY.has(r.why):return false
  if r.why in ["ask","wait"] and s.day==r.when:tips+=1
 return tips<=1

static func bond(sim,a,b):
 return sim.Lights.Circles.strength(sim.s,a,b)

static func nature(sim,id):
 return sim.Lights.Residents.number(sim.s,id)%5

static func common(sim,a,b):
 var t=sim.Lights.Town
 var d=t.read(sim.s)
 return not d.is_empty() and t.SKILL[t.person(d,a).goal]==t.SKILL[t.person(d,b).goal]

static func record(sim,a,b,save=false):
 var d=sim.Lights.Residents.world(sim.s)
 var code=key(a,b)
 var old=d.get("romance",{}).get(code)
 if old!=null:return old
 var n=nature(sim,a)
 var m=nature(sim,b)
 var affinity=8+int(n==m)*6+int(4 in [n,m])*7+int(common(sim,a,b))*7
 var value=bond(sim,a,b)
 var r={"spark":mini(82,value/2+affinity),"strain":0,"split":0,"when":int(sim.s.day),"why":"new","peak":maxi(25,value)}
 if save:d.get_or_add("romance",{})[code]=r
 return r

static func note(r,s,why,affection,stress):
 r.spark=clampi(int(r.spark)+affection,0,100)
 r.strain=clampi(int(r.strain)+stress,0,100)
 r.when=int(s.day)
 r.why=why

static func names(sim,a,b):
 return sim.PEOPLE[a]+" and "+sim.PEOPLE[b]

static func cooling(r,day):
 return r.split>0 and day-r.split<COOL

static func reserved(sim,id):
 var lights=sim.s.extensions.lights
 var feelings=lights.get("bonds",{})
 return sim.Lights.Residents.protected(sim.s,id) or id in [feelings.get("crush",-1),feelings.get("offer",-1)] or sim.greet(id)>=6

static func can_date(sim,a,b):
 var s=sim.s
 var residents=sim.Lights.Residents
 for id in [a,b]:
  if reserved(sim,id) or residents.attached(s,id)>0:return false
  var other=residents.peer(s,id)
  if other<0:continue
  var l=residents.world(s).links[residents.pos(residents.world(s),id)/2]
  if l.fight or cooling(record(sim,id,other),s.day):return false
 return not cooling(record(sim,a,b),s.day)

static func say(sim,a,b,line):
 sim.Lights.Residents.bulletin(sim,names(sim,a,b)+" "+line)

static func start(sim,a,b,link,r):
 link.phase=1
 link.fight=0
 link.since=int(sim.s.day)
 var again=r.split>0
 r.split=0
 note(r,sim.s,"again" if again else "date",12,-24)
 say(sim,a,b,"got back together." if again else "started dating.")

static func split(sim,a,b,link,r):
 link.phase=0
 link.since=int(sim.s.day)
 link.trust=maxi(12,int(link.trust)-22)
 link.fight=int(sim.s.day)
 r.split=int(sim.s.day)
 note(r,sim.s,"split",-32,0)
 say(sim,a,b,"broke up after a rough patch.")

# Only swap two uncommitted social slots. Preserve every existing friendship
# as it moves to or from the sparse circle, including former partners.
static func match_friends(sim,d,a,b):
 var residents=sim.Lights.Residents
 var i=residents.pos(d,a)
 var j=residents.pos(d,b)
 if i==18:
  i=j
  j=18
 var net=sim.extension_state("lights").get_or_add("circles",{})
 var slots=[i/2]
 if j<18:slots.append(j/2)
 for ix in slots:
  var u=int(d.order[ix*2])
  var v=int(d.order[ix*2+1])
  var trust=int(d.links[ix].trust)
  var past=record(sim,u,v,true)
  net[key(u,v)]={"bond":trust,"peak":maxi(int(past.peak),trust),"met":0,"changed":int(sim.s.day)}
 var previous=d.order[i^1]
 d.order[i^1]=d.order[j]
 d.order[j]=previous
 for ix in slots:
  var u=int(d.order[ix*2])
  var v=int(d.order[ix*2+1])
  var code=key(u,v)
  var old=net.get(code,{})
  d.links[ix]={"trust":int(old.get("bond",25)),"fight":0,"phase":0,"since":int(sim.s.day)}
  if not old.is_empty():
   var state=record(sim,u,v,true)
   state.peak=maxi(int(state.peak),int(old.peak))
  net.erase(code)
 start(sim,a,b,d.links[i/2],record(sim,a,b,true))

static func tip(r,s):
 return r.why if r.when==s.day-1 and r.why in ["ask","wait"] else ""

# Invitations are resolved the next morning, before assigning the day's
# activities. Introductions give friends a chance to decline.
static func promised(d,s):
 var out={}
 if d.help!=s.day-1:return out
 for code in d.get("romance",{}):
  if tip(d.romance[code],s)=="":continue
  out[int(code)/100]=int(code)%100
  out[int(code)%100]=int(code)/100
  break
 return out

static func introductions(sim,d,plans):
 var s=sim.s
 var best=[]
 var score=-1
 var net=sim.Lights.Circles.read(s)
 for code in net:
  var f=net[code]
  var a=int(code)/100
  var b=int(code)%100
  if plans.get(a,b)!=b or plans.get(b,a)!=a:continue
  var r=d.get("romance",{}).get(code)
  var advice="" if r==null else tip(r,s)
  if advice=="wait":
   note(r,s,"slow",0,-20)
   continue
  if advice!="ask" and (f.bond<50 or f.met!=s.day-1):continue
  if not can_date(sim,a,b):
   if advice=="ask":note(r,s,"friends",0,0)
   continue
  var state=record(sim,a,b,true)
  if advice=="ask":
   sim.Lights.Circles.influence(sim,a,b,10)
   note(state,s,"help",22,-20)
  else:note(state,s,"spark" if common(sim,a,b) else "coffee",9,-5)
  var appeal=int(f.bond)+int(state.spark)-int(state.strain)
  if f.bond<45 or appeal<100 or cooling(state,s.day):
   if advice=="ask":
    note(state,s,"friends",0,0)
    say(sim,a,b,"enjoyed the introduction but stayed friends.")
   continue
  if advice=="ask":appeal+=200
  if appeal>score:
   best=[a,b]
   score=appeal
 if not best.is_empty():match_friends(sim,d,best[0],best[1])

static func overnight(sim,d):
 var s=sim.s
 var residents=sim.Lights.Residents
 var plans=promised(d,s)
 introductions(sim,d,plans)
 for i in 9:
  var l=d.links[i]
  var a=int(d.order[i*2])
  var b=int(d.order[i*2+1])
  var r=record(sim,a,b,true)
  var safe=residents.protected(s,a) or residents.protected(s,b)
  if safe and l.phase:
   l.phase=0
   l.since=s.day
   note(r,s,"friends",-16,-24)
  if l.since==s.day:continue
  var same_hobby=common(sim,a,b)
  var advice=tip(r,s)
  var traits=[nature(sim,a),nature(sim,b)]
  var roll=residents.number(s,int(s.day)*401+a*23+b*11)
  var short_on_money=mini(d.people[residents.IDS.find(a)].money,d.people[residents.IDS.find(b)].money)<35
  var argue=6+4*int(2 in traits)+5*int(short_on_money)+3*int(traits[0]!=traits[1])
  if advice=="wait":
   note(r,s,"slow",0,-32)
   if l.fight and s.day-l.fight>=1:l.fight=0
   say(sim,a,b,"enjoyed a quiet day apart.")
   continue
  if advice=="ask":
   l.fight=0
   l.trust=mini(100,int(l.trust)+11)
   note(r,s,"help",17,-36)
   say(sim,a,b,"talked things through with your help.")
  elif l.fight:
   if s.day-l.fight>=3:
    l.fight=0
    note(r,s,"peace",5,-20)
    say(sim,a,b,"are talking again.")
   else:
    note(r,s,"silence",-7,8)
    if l.phase==1 and r.strain>=60:split(sim,a,b,l,r)
   continue
  elif roll%100<argue and not cooling(r,s.day):
   l.fight=int(s.day)
   l.trust=maxi(0,int(l.trust)-12)
   note(r,s,"bills" if short_on_money else "rivals",-12,34+9*int(short_on_money))
   if l.phase==1 and (r.strain>=60 or l.trust<23):split(sim,a,b,l,r)
   else:say(sim,a,b,"disagreed about money." if short_on_money else "fell out over a game.")
   continue
  else:
   l.trust=mini(100,int(l.trust)+3+roll%6)
   var spark=2+3*int(same_hobby)+int(traits[0]==traits[1])+2*int(4 in traits)
   var calm=6+4*int(1 in traits)
   if r.strain>=30 and l.phase==1 and roll%4==0:
    note(r,s,"silence",-7,12)
    if r.strain>=60:split(sim,a,b,l,r)
    continue
   if r.strain>=30:note(r,s,"peace",spark,-calm)
   else:note(r,s,"spark" if same_hobby else "coffee",spark,-calm)
  if safe or l.phase==3:continue
  var days=int(s.day-l.since)
  if l.phase==0:
   if plans.get(a,b)!=b or plans.get(b,a)!=a:continue
   if not can_date(sim,a,b):continue
   var chance=13+8*int(4 in traits)+5*int(same_hobby)+5*int(r.split>0)
   if advice!="ask" and (days<3 or roll%100>=argue+chance or l.trust<60 or r.spark<48):continue
   if r.strain>=40 or l.trust<45 or r.spark<39:
    if advice=="ask":note(r,s,"friends",0,0)
    continue
   start(sim,a,b,l,r)
  elif l.phase==1 and days>=7 and r.spark>=70 and l.trust>=76 and r.strain<20 and roll%13==0:
   l.phase=2
   l.since=s.day
   note(r,s,"married",8,-15)
   say(sim,a,b,"married by the sea.")
  elif l.phase==2 and days>=5 and l.trust>=65 and r.strain<30 and roll%6==0:
   l.phase=3
   l.since=s.day
   note(r,s,"baby",6,-10)
   say(sim,a,b,"had a baby.")

static func contacts(h,a):
 var residents=h.sim.Lights.Residents
 var peer=residents.peer(h.s,a)
 var list=h.sim.Lights.Circles.friends(h.s,a)
 if peer>0:
  list.erase(peer)
  list.push_front(peer)
 return list

static func blocked(h,a,b):
 var d=h.data
 var s=h.s
 var r=h.sim.Lights.Residents
 if not d.on:return "Turn schedules back on first."
 if d.help==s.day:return "One intervention per day. Come back tomorrow."
 if s.time+25>1439:return "It's late. Try again tomorrow."
 if b<0:return "Wait until they have a friend to introduce."
 if r.protected(s,a) or r.protected(s,b):return "This relationship belongs to your household."
 if r.peer(s,a)==b and r.attached(s,a)==b:return ""
 if r.attached(s,a)>0 or r.attached(s,b)>0:return "One of them is already in a relationship."
 if reserved(h.sim,a) or reserved(h.sim,b):return "Their connection to you comes first."
 if cooling(record(h.sim,a,b),s.day):return "Give them three days after a breakup."
 return ""

static func advise(h,a,b,wait):
 var message=blocked(h,a,b)
 if message!="":return h.toast(message)
 var r=record(h.sim,a,b,true)
 note(r,h.s,"wait" if wait else "ask",0,0)
 h.data.help=h.s.day
 h.sim.advance(25)
 h.sim.Daily.benefit(h.sim,{"social":12,"fun":5})
 var text=names(h.sim,a,b)+(" will take a little time apart." if wait else " heard your advice.")
 h.sim.Lights.Residents.bulletin(h.sim,text)
 h.sim.event(text)
 h.save()
 h.toast("Check Love Lives tomorrow.")

static func input(h,p,other):
 var a=h.sim.Lights.Residents.IDS[h.game.index]
 var list=contacts(h,a)
 if list.is_empty():return -1
 var index=maxi(0,list.find(other))
 if Rect2(456,92,57,59).has_point(p):return list[posmod(index-1,list.size())]
 if Rect2(906,92,57,59).has_point(p):return list[(index+1)%list.size()]
 if Rect2(459,366,246,58).has_point(p):advise(h,a,list[index],false)
 if Rect2(719,366,247,58).has_point(p):advise(h,a,list[index],true)
 return list[index]

static func draw(h,a,other):
 var s=h.s
 var residents=h.sim.Lights.Residents
 var list=contacts(h,a)
 h.box(442,78,540,360,PAPER,20)
 if list.is_empty():
  h.face(a,712,198,136)
  h.text(h.sim.PEOPLE[a]+" is spending time alone.",712,292,22,INK,486)
  h.text("Friends appear at 30 points.",712,339,18,GREEN)
  return
 var idx=maxi(0,list.find(other))
 var b=list[idx]
 var r=record(h.sim,a,b)
 var fixed=residents.peer(s,a)==b
 var l=h.data.links[residents.pos(h.data,a)/2] if fixed else {}
 var dating=fixed and l.phase>0
 var status=residents.status(s,a) if fixed else "Friends"
 if fixed and r.split and not dating:status="Taking a break" if cooling(r,s.day) else "Former couple"
 if dating and l.phase==1 and r.strain>=30:status="Drifting apart"
 var blocked_msg=blocked(h,a,b)
 var pending=r.when==s.day and r.why in ["ask","wait"]
 var txt=WHY[r.why]
 if r.why=="new" and dating:txt="They have built a life together." if l.phase>=2 else "They are getting to know each other."
 if fixed and l.fight and not pending and r.why=="new":txt="A disagreement has put things on hold."
 h.box(455,90,514,129,"1f5260",17)
 for i in 2:
  var x=573+276*i
  h.dot(x,139,41,GOLD if i==0 else PEACH)
  h.face([a,b][i],x,139,78)
  h.text(h.sim.PEOPLE[[a,b][i]],x,197,17,PAPER,136)
 h.text(status,711,134,19,"ffdc92",180)
 h.text("Trust %d"%bond(h.sim,a,b),711,166,17,"baeddf",165)
 if list.size()>1:
  h.btn(459,95,52,53,"<",MINT,INK,22)
  h.btn(910,95,52,53,">",MINT,INK,22)
  h.text("%d / %d"%[idx+1,list.size()],711,199,14,PAPER,95)
 for k in 2:
  var x=467+k*253
  var n=int([r.spark,r.strain][k])
  h.text(["Spark","Tension"][k]+"   %d"%n,x+113,244,18,INK)
  h.box(x,261,228,11,"e9e3d6",5)
  h.box(x,261,2.28*n,11,["db6b6f","e99a40"][k],5)
 h.text(txt,711,301,18,INK,487)
 var traits=residents.TRAITS[nature(h.sim,a)]+"  +  "+residents.TRAITS[nature(h.sim,b)]
 var shared="Shared hobby" if common(h.sim,a,b) else "Different interests"
 var detail=traits+"    ·    "+shared
 if blocked_msg!="":detail="Check back tomorrow." if pending else blocked_msg
 h.text(detail,711,335,16,GREEN,485)
 var left="Help them talk" if dating or (fixed and l.fight) else ("Reconnect" if r.split else "Suggest a date")
 h.btn(459,366,246,58,left+"  ·  25m",GOLD if blocked_msg=="" else "e8e4d9",INK,17)
 h.btn(719,366,247,58,"Give space  ·  25m",MINT if blocked_msg=="" else "e8e4d9",INK,17)

extends RefCounted

const T=preload("res://scripts/features/lights/living_town.gd")
const C=preload("res://scripts/features/lights/circles.gd")
const Night=preload("res://scripts/features/coast_night.gd")
const Ride=preload("res://scripts/features/short_ride_book.gd")
const R=T.R
const Num=T.Num
const KEY="sidewalk"
# Each pop-up has a host, a maker and a helper. The task left over
# determines which skill the player uses. Site numbers are saved as-is.
const POP={
 2:["The fruit exchange","Too many pears in my garden!","Can we trade for apples?",["Find traders","Press cider","Pack crates"],["music","cooking","sport"],"We swapped the last pear for a whole jar of honey."],
 9:["Books on wheels","Our cart has room for a few books.","Let's start a traveling library.",["Read aloud","Draw covers","Sort returns"],["music","painting","coding"],"A reader returned a book with a new ending tucked inside."],
 13:["Portraits in a minute","We need faces for this gallery.","One minute for each portrait?",["Find models","Sketch faces","Run the timer"],["music","painting","coding"],"The last sitter brought a dog. We framed both portraits."],
 4:["Midnight bread","The late shift misses fresh bread.","Could we bake one more batch?",["Take orders","Knead dough","Plan deliveries"],["music","cooking","coding"],"The last bus driver came back for a warm roll and a chat."],
 3:["A rainy day at the inn","Rain washed out our picnic.","How about a chess tournament?",["Call matches","Carve pawns","Track scores"],["music","painting","coding"],"Our youngest player beat the champion in sixteen moves."],
 11:["Soup by the pier","Soup for the people on the pier?","I have a pot the size of a boat.",["Play for guests","Season soup","Carry bowls"],["music","cooking","sport"],"A fisherman left us his secret recipe for chowder."],
 10:["A garden for everyone","These seedlings need a home.","Let's plant them along the bay.",["Find gardeners","Paint signs","Dig beds"],["music","painting","sport"],"The children named every sunflower after a neighbor."],
 7:["Downhill derby","My little racer needs a pit crew.","I bet we can beat the record.",["Start the race","Tune motors","Set the course"],["music","coding","sport"],"The slowest racer won a prize for its seashell wheels."],
 14:["Greetings from the bay","We have an hour until the train.","Let's send postcards to strangers.",["Collect stories","Print cards","Sort addresses"],["music","painting","coding"],"A traveler took our last postcard all the way to the hills."],
 6:["The three-legged race","A school race for grown-ups?","Only if we tie our shoes together!",["Lead the cheers","Make medals","Coach runners"],["music","painting","sport"],"The teachers fell over laughing just shy of the finish line."]
}
const HINTS=["Let me talk to people.","Let me make something.","I'll keep things running."]
const HOURS=[600,780,900,1020,1140,1200]
const OUTCOMES=["Still in the works","Free for everyone","Sold out","The crew took it from here"]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not T.read(s) is Dictionary or T.read(s).is_empty() or not R.world(s) is Dictionary or R.world(s).is_empty():return false
 if d.size()!=9 or not d.has_all(["day","a","b","at","score","job","slot","end","stamps"]):return false
 if not Num.integer(d.day,1,s.day) or not Num.integer(d.at,2,14) or not POP.has(int(d.at)):return false
 if not R.Date._adult(d.a) or not R.Date._adult(d.b) or d.a>=d.b:return false
 if not Num.integer(d.score,0,2) or not Num.integer(d.job,0,2) or not Num.integer(d.end,0,3):return false
 if not Num.integer(d.slot,-1,4) or int(d.slot) not in [-1,1,4]:return false
 if not d.stamps is Dictionary or d.stamps.size()>POP.size():return false
 for key in d.stamps:
  if not key is String or not key.is_valid_int() or not POP.has(int(key)) or str(int(key))!=key:return false
  var card=d.stamps[key]
  if not card is Dictionary or card.size()!=7 or not card.has_all(["day","a","b","job","score","end","visits"]):return false
  if not Num.integer(card.day,2,s.day) or not Num.integer(card.visits,1,card.day-1):return false
  if not R.Date._adult(card.a) or not R.Date._adult(card.b) or card.a>=card.b:return false
  if not Num.integer(card.job,0,2) or not Num.integer(card.score,0,2) or not Num.integer(card.end,1,2):return false
 if d.day==s.day and (d.slot!=-1 or d.end):return false
 if d.end in [1,2]:
  if d.slot<0 or not has_stamp(d,int(d.at)):return false
  var last=d.stamps[str(int(d.at))]
  if last.day!=d.day+1 or last.a!=d.a or last.b!=d.b or last.job!=d.job or last.score!=d.score or last.end!=d.end:return false
 return true

static func has_stamp(d,place):
 return d.get("stamps",{}).has(str(int(place)))

static func pending(d):
 return not d.is_empty() and d.end==0

static func same(d,id,other):
 return not d.is_empty() and d.a==mini(id,other) and d.b==maxi(id,other)

static func reunion(s,id,other):
 var d=read(s)
 return same(d,id,other) and pending(d) and d.day+1==s.day and d.slot==T.period(s.time) and s.time<1200

static func live(s,id):
 var town=T.read(s)
 if not R.active(s) or town.is_empty() or id not in R.IDS or s.time<480 or s.time>=1200:return -1
 if town.day!=s.day or town.slot!=T.period(s.time):return -1
 var p=T.person(town,id)
 if p.action not in [2,4] or not p.partner or not POP.has(int(p.at)):return -1
 var other=int(p.partner)
 var q=T.person(town,other)
 if q.partner!=id or q.at!=p.at or q.action!=p.action or id==other:return -1
 var night=Night.current(s.time)
 if night>=0 and Night.Lines.ROWS[night].who in [id,other]:return -1
 if 15 in [id,other] and Ride.target(s)>=0:return -1
 if T.engaged(s,id) or T.engaged(s,other):return -1
 return other

static func opening(s):
 var d=read(s)
 return pending(d) and reunion(s,int(d.a),int(d.b)) and live(s,int(d.a))==d.b

static func notice(s):
 var label=T.notice(s)
 if label!="Kitchen fire" and opening(s):return "Pop-up open"
 return label

static func groups(s):
 var out=[]
 for id in R.IDS:
  var peer=live(s,id)
  if peer<=id:continue
  if reunion(s,id,peer):out.push_front(id)
  else:out.append(id)
 return out

static func role(s,id):
 var p=T.person(T.read(s),id)
 if p.energy<30:return 2
 if p.social<35:return 0
 var nature=R.number(s,id)%5
 if nature==0:return 1
 if nature==1:return 2
 if nature==4:return 0
 return (int(p.goal)+int(p.at)+nature)%3

static func preferences(s,a,b):
 var x=role(s,a)
 var y=role(s,b)
 if x==y:
  var next=(x+1+R.number(s,a*53+b*11+int(s.day))%2)%3
  # A good friend can happily take a different part.
  if C.strength(s,a,b)>=C.CLOSE or int(s.day)%2:y=next
  else:x=next
 return [x,y]

static func matches(s,a,b,roles):
 var targets=preferences(s,a,b)
 return int(targets[0]==roles[0])+int(targets[1]==roles[1])

static func setup(sim,a,b,roles):
 var s=sim.s
 if not R.Date._adult(a) or not R.Date._adult(b) or a>=b or live(s,a)!=b:return ""
 if not roles is Array or roles.size()!=3:return ""
 for i in 3:
  if i not in roles:return ""
 var old=read(s)
 if pending(old) or old.get("day",0)==s.day:return ""
 var at=int(T.person(T.read(s),a).at)
 var row=POP[at]
 var good=matches(s,a,b,roles)
 var job=int(roles[2])
 var stats={"day":int(s.day),"a":a,"b":b,"at":at,"score":good,"job":job,"slot":-1,"end":0,"stamps":old.get("stamps",{})}
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 d.clear()
 d.merge(stats)
 var pref=preferences(s,a,b)
 for i in 2:
  var id=[a,b][i]
  var fit=roles[i]==pref[i]
  var msg=row[0]+"  ·  "+row[3][roles[i]]
  sim.reward(id,2 if fit else 1)
  sim.Lights.Bonds.remember(sim,id,"shared" if fit else "grudge",msg,2 if fit else -1)
 var change=C.influence(sim,a,b,[-3,2,7][good])
 var summary=row[0]+"  ·  "+sim.PEOPLE[a]+" and "+sim.PEOPLE[b]
 T.note(sim,T.read(s),a,summary+" will try to meet again tomorrow at "+sim.EN[at]+".")
 sim.Daily.benefit(sim,{"fun":8+good*4,"social":10},row[4][job],1+good)
 sim.advance(20,2)
 return "Friendship %+d   ·   %s practice"%[change,row[4][job].capitalize()]

# Finish automatically when a gathering ends. Shifts and appointments
# always win. A pair that is busy at ten gets one more chance at five.
static func round_at(sim,town,s,index,locked):
 var d=read(s)
 if not pending(d) or d.day>=s.day:return
 if d.day+1<s.day or index==5 or (d.slot>=0 and d.slot<index):
  d.end=3
  if d.slot<0:
   T.note(sim,town,int(d.a),POP[int(d.at)][0]+"  ·  We couldn't find time to meet.")
   return
  var update=sim.PEOPLE[d.a]+" and "+sim.PEOPLE[d.b]+" finished "+POP[int(d.at)][0]+" together."
  T.note(sim,town,int(d.a),update)
  C.influence(sim,int(d.a),int(d.b),1+int(d.score))
  return
 if index not in [1,4] or d.slot>=0:return
 var ids=[int(d.a),int(d.b)]
 var night=Night.current(s.time)
 if night>=0 and Night.Lines.ROWS[night].who in ids:return
 if 15 in ids and Ride.target(s)>=0:return
 for id in ids:
  if id in locked or T.engaged(s,id) or T.person(town,id).action!=6:return
  var booked=C.Plans.pending(s)
  if booked.get("day")==s.day and booked.who==id:return
  if C.Plans.conflict(sim,id,s.day):return
  if index==4 and town.invite.get("later",false) and town.invite.who==id:return
 for id in ids:
  var p=T.person(town,id)
  p.action=2
  p.partner=ids[1] if id==ids[0] else ids[0]
  p.at=int(d.at)
  locked.append(id)
 d.slot=index
 T.note(sim,town,ids[0],POP[int(d.at)][0]+" is on at "+sim.EN[d.at]+" until "+Night.clock(HOURS[index])+".")

static func finish(sim,id,other,choice):
 var s=sim.s
 if not R.Date._adult(id) or not R.Date._adult(other):return ""
 if choice not in [1,2] or not reunion(s,id,other) or live(s,id)!=other:return ""
 var d=read(s)
 var row=POP[int(d.at)]
 if T.person(T.read(s),id).at!=d.at:return ""
 d.end=choice
 var key=str(int(d.at))
 var visits=int(d.stamps.get(key,{}).get("visits",0))+1
 d.stamps[key]={"day":int(s.day),"a":int(d.a),"b":int(d.b),"job":int(d.job),"score":int(d.score),"end":choice,"visits":visits}
 var reward=8+int(d.score)*5
 var tip=false
 for n in [int(d.a),int(d.b)]:
  if choice==1:
   T.reach(sim,T.read(s),n,2)
   sim.reward(n,2)
  else:
   var r=R.world(s).people[R.IDS.find(n)]
   r.money=mini(999999,int(r.money)+reward)
  sim.Lights.Bonds.remember(sim,n,"gratitude",row[0]+"  ·  "+OUTCOMES[choice],3 if choice==1 else 1)
 if choice==1:
  C.influence(sim,id,other,4)
  sim.Daily.benefit(sim,{"social":20,"fun":14})
 else:
  tip=not T.read(s).trustee
  T.Cases.receive(sim,T.read(s),reward)
 T.note(sim,T.read(s),id,row[0]+"  ·  "+row[5])
 R.bulletin(sim,row[0]+" at "+sim.EN[d.at]+"  ·  "+OUTCOMES[choice])
 sim.advance(25,2)
 return "Both wishes advanced   ·   Bond +2 each" if choice==1 else ("Each earned $%d"%reward if tip else "Your share went to the trustee")

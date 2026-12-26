extends RefCounted

const Romance=preload("res://scripts/features/lights/romance.gd")
const Neighborhood=preload("res://scripts/features/neighborhood_book.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const Date=preload("res://scripts/features/first_date_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const IDS=Date.ADULTS
const JOBS=["Barista","Horticulturist","Buyer","Receptionist","Baker","Caregiver","Teacher","Technician","Accountant","Editor","Florist","Chef","Mail carrier","Curator","Driver"]
const HOMES=["Old Town Loft","Ocean Apartment","Hill Cottage","Garden House"]
const SPEND=["added a houseplant","bought a sofa","bought a dream bike","bought a used car"]
const PLANS=["Plant mint by the window","A room with a sea view","Put on a solo art show","Lead the racing club","Open a shop with an old friend"]
const SECRETS=["I write a mystery novel over lunch","I keep an unsent postcard","I want to adopt the ginger cat on the pier","I took breakfast to the keeper for six months","I won a Mini 4WD race as a kid"]
const SPOTS=[2,9,13,4,3,11,10,7,14,6]
const VERBS=["Shop","Read","See art","Buy bread","Play chess","Grab a snack","Pick flowers","See cars","Shoot","Run"]
const TRAITS=["Shy","Kind","Competitive","Homebody","Romantic"]
var index=0
var logs=false
var love=false
var other_id=-1
var offset=0

static func world(s):
 return s.get("extensions",{}).get("lights",{}).get("residents",{})

static func active(s):
 return world(s).get("on",false)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.has("romance") and not Romance.valid(d.romance,s,IDS):return false
 if d.size()!=7+int(d.has("romance")) or not d.get("on") is bool or not Num.integer(d.get("day"),1,s.day) or not Num.integer(d.get("help"),0,s.day):return false
 if not d.get("news") is Array or d.news.size()>36:return false
 for text in d.news:
  if not text is String or text.length()>96:return false
 if not d.get("people") is Array or d.people.size()!=19 or not d.get("order") is Array or d.order.size()!=19:return false
 var seen=[]
 for id in d.order:
  if not Date._adult(id) or int(id) in seen:return false
  seen.append(int(id))
 for r in d.people:
  if not r is Dictionary or r.size()!=6:return false
  for k in ["job","level","money","home","items","worked"]:
   if not Num.integer(r.get(k),0,{"job":14,"level":3,"money":999999,"home":3,"items":9999,"worked":99999}[k]):return false
 if not d.get("links") is Array or d.links.size()!=9:return false
 for link in d.links:
  if not link is Dictionary or link.size()!=4:return false
  if not Num.integer(link.get("trust"),0,100) or not Num.integer(link.get("phase"),0,3):return false
  if not Num.integer(link.get("fight"),0,s.day) or not Num.integer(link.get("since"),1,s.day):return false
 return true

static func number(s,id):
 return posmod(hash("%d-%d"%[s.extensions.get("seasons",{}).get("seed",29),id]),999983)

static func setup(sim):
 var d=sim.extension_state("lights").get_or_add("residents",{})
 if not d.is_empty():return
 var queue=IDS.duplicate()
 queue.sort_custom(func(a,b):return number(sim.s,a)<number(sim.s,b))
 d.merge({"day":sim.s.day,"help":0,"on":true,"news":[],"people":[],"links":[],"order":queue})
 for id in IDS:
  d.people.append({"job":(id-1)%15,"level":0,"money":42+number(sim.s,id)%120,"home":id%2,"items":0,"worked":0})
 for j in 9:d.links.append({"trust":17+j*4,"phase":0,"fight":0,"since":sim.s.day})
 bulletin(sim,"Town News is live! Check back tomorrow.")
 sim.dirty=true

static func pos(d,id):
 # The order is saved as JSON and may contain floats.
 for i in d.get("order",[]).size():
  if int(d.order[i])==id:return i
 return -1

static func peer(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18:return -1
 return int(d.order[i^1])

static func protected(s,id):
 if Date.active(s).get("who")==id:return true
 for x in Daily.read(s).get("parents",[]):
  if x==id:return true
 return false

static func status(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18:return "Solo"
 var pair=d.links[i/2]
 if pair.fight:return "Quarreling"
 if pair.phase and not protected(s,id) and not protected(s,peer(s,id)):
  return ["","Dating","Newlyweds","New parents"][pair.phase]
 return "Best friends" if pair.trust>=66 else ("Close friends" if pair.trust>=35 else "Acquaintances")

static func bulletin(sim,line):
 var news=world(sim.s).news
 news.push_front("Day %d    %s"%[sim.s.day,line])
 if news.size()>36:news.pop_back()

static func checkin(sim):
 var s=sim.s
 if not active(s):return
 var d=world(s)
 if d.day>=s.day:return
 d.day=s.day
 for i in 19:
  var r=d.people[i]
  var id=IDS[i]
  var name=sim.PEOPLE[id]
  var roll=number(s,id+int(s.day)*41)
  var work=(int(s.day)-2)%7<5
  if work:
   r.money=mini(999999,int(r.money)+32+int(r.level)*14)
   r.worked=mini(99999,int(r.worked)+1)
  r.money=maxi(0,int(r.money)-13-int(r.home)*3)
  if work and r.worked>=3 and r.level<3 and roll%4<2:
   r.worked=0
   r.level+=1
   bulletin(sim,name+(" opened a studio" if r.level==3 else " was promoted to "+title(r)))
  elif work and r.worked>=5 and roll%6==0:
   r.job=(int(r.job)+1+roll%12)%15
   r.level=0
   r.worked=0
   bulletin(sim,name+" switched jobs to "+title(r))
  if r.money>=210 and r.home<3 and roll%3==0 and sim.Lights.Moving.read(s).is_empty():
   r.money-=155
   r.home+=1
   bulletin(sim,name+" moved to "+HOMES[r.home])
  elif r.money>=85 and roll%7==0:
   var k=mini(int(r.items),3)
   var cost=[27,61,84,165][k]
   if r.money>=cost:
    r.money-=cost
    r.items=mini(9999,int(r.items)+1)
    bulletin(sim,name+" "+SPEND[k])
 Romance.overnight(sim,d)
 var solo=int(d.order[18])
 bulletin(sim,sim.PEOPLE[solo]+" is going solo today · "+VERBS[(9+int(s.day))%10])
 sim.dirty=true

static func date_guest(s):
 var a=Date.active(s)
 if a.get("step")=="booked" and a.day==s.day and s.time>=Date.START and s.time<=Date.LAST:return int(a.who)
 return -1

static func attached(s,id):
 var d=world(s)
 var i=pos(d,id)
 if i<0 or i>=18 or d.links[i/2].phase==0:return -1
 return peer(s,id)

static func new_date(sim,id):
 var s=sim.s
 var other=attached(s,id)
 if other<0:return
 var d=world(s)
 var link=d.links[pos(d,id)/2]
 link.phase=0
 link.since=s.day
 var r=Romance.record(sim,id,other,true)
 Romance.note(r,s,"friends",-24,-30)
 bulletin(sim,sim.PEOPLE[id]+" and "+sim.PEOPLE[other]+" chose to stay friends.")

static func outing(g,id):
 var s=g.s
 var d=world(s)
 if not active(s) or id not in IDS:return []
 var person=d.people[IDS.find(id)]
 if s.time>=780 and s.time<900 and (int(s.day)-1)%7<5:
  return [g.Life.KEY[person.job],title(person)+" on duty"]
 if s.time<900 or s.time>=1020:return []
 var i=pos(d,id)
 var pair=peer(s,id)
 var idx=(i/2+int(s.day))%10
 var companion=""
 if pair>0 and d.links[i/2].fight==0 and pair not in [Neighborhood.visitor(s),Neighborhood.guest(s),Neighborhood.villa_visitor(s),date_guest(s)]:
  companion="With "+g.Life.PEOPLE[pair]+" · "
 elif i%2:idx=(idx+5)%10
 return [g.Life.KEY[SPOTS[idx]],companion+VERBS[idx]]

static func title(r):
 return ["Junior ","Senior ","Head ","Independent "][r.level]+JOBS[r.job]

func start(h):
 h.sim.Lights.Town.open(h.sim)
 h.save()

func tick(_h,_dt):pass

func help_out(h,romance):
 var d=h.data
 var s=h.s
 var id=IDS[index]
 var other=peer(s,id)
 if not d.on:return h.toast("Turn neighbor schedules back on first")
 if d.help==s.day:return h.toast("Already played matchmaker today")
 if other<0:return h.toast("They'd like some time alone. Try another neighbor.")
 var link=d.links[pos(d,id)/2]
 if romance and (link.phase!=0 or link.fight or link.trust<35 or protected(s,id) or protected(s,other)):
  return h.toast("Both friends need to be single. Check their status.")
 if romance and Romance.cooling(Romance.record(h.sim,id,other),s.day):return h.toast("Give them three days after a breakup.")
 if s.time+25>1439:return h.toast("Too late. Invite tomorrow.")
 var pair=Romance.record(h.sim,id,other,true)
 var text="shared tea and a chat"
 if romance:
  link.phase=1
  link.since=s.day
  text="started dating thanks to you"
  Romance.note(pair,s,"again" if pair.split else "date",18,-28)
  pair.split=0
 elif link.fight:
  link.fight=0
  text="made up with your help"
  Romance.note(pair,s,"help",8,-30)
 else:Romance.note(pair,s,"coffee",5,-8)
 link.trust=mini(100,int(link.trust)+15)
 d.help=s.day
 h.sim.advance(25)
 h.sim.reward(id,1)
 h.sim.reward(other,1)
 Daily.benefit(h.sim,{"fun":9,"social":26})
 var line=h.sim.PEOPLE[id]+" and "+h.sim.PEOPLE[other]+" "+text
 bulletin(h.sim,line)
 h.sim.event(line)
 h.save()
 h.toast(line)

func input(h,kind,p):
 if kind!="down":return
 if Rect2(20,14,174,50).has_point(p):
  logs=not logs
  love=false
  offset=0
 elif Rect2(204,14,184,50).has_point(p):
  love=not love
  logs=false
  other_id=-1
 elif Rect2(770,14,210,50).has_point(p):
  h.data.on=not h.data.on
  h.data.day=h.s.day
  h.sim.Lights.Town.paused(h.sim)
  if h.data.on:h.sim.Lights.Moving.resume(h.sim)
  h.save()
 elif logs:
  if Rect2(647,378,150,54).has_point(p):offset=maxi(0,offset-6)
  if Rect2(810,378,160,54).has_point(p) and offset+6<h.data.news.size():offset+=6
 else:
  for i in 19:
   if seat(i).has_point(p):
    index=i
    other_id=-1
    return
  if love:
   other_id=Romance.input(h,p,other_id)
   return
  if Rect2(459,366,246,58).has_point(p):help_out(h,false)
  if Rect2(719,366,247,58).has_point(p):help_out(h,true)

func seat(i):
 return Rect2(19+103*(i%4),78+72*(i/4),96,68)

func draw(h):
 var s=h.s
 var d=h.data
 h.box(0,0,1000,450,"f6ebd7")
 h.btn(20,14,174,50,"Neighbors" if logs else "Town News","237269","ffffff")
 h.btn(204,14,184,50,"Profiles" if love else "Love Lives","f9baab","224656")
 var advice="Select a neighbor, then a friend" if love else "Around town"
 h.text(advice if love or not d.news.size() else d.news[0],580,38,17,"244456",356)
 h.btn(770,14,210,50,"Schedules  ·  On" if d.on else "Schedules  ·  Off","c5ebd8" if d.on else "fffdf7")
 if logs:
  h.box(19,79,961,282,"fffdf7",18)
  for j in mini(6,d.news.size()-offset):
   h.dot(55,103+j*46,6,"e77951")
   h.text(d.news[j+offset],500,103+j*46,19,"153d4b",810)
  h.text("Updated overnight. Keeps the last 36 stories.",290,404,16,"497877",524)
  h.btn(647,378,150,54,"Previous","fffdf7")
  h.btn(810,378,160,54,"Next","fffdf7")
  return
 for i in 19:
  var r=seat(i)
  var c=r.get_center()
  h.box(r.position.x,r.position.y,96,68,"ffcd6a" if i==index else "fffdf7",13)
  h.face(IDS[i],c.x,c.y-11,44)
  h.text(h.sim.PEOPLE[IDS[i]],c.x,c.y+21,14)
 var id=IDS[index]
 if love:return Romance.draw(h,id,other_id)
 var a=d.people[index]
 var other=peer(s,id)
 var label=status(s,id)
 var seed_id=number(s,id)
 h.box(442,78,540,360,"fffdf6",20)
 h.box(456,90,511,136,"205360",17)
 h.dot(528,158,51,"ffda93")
 h.face(id,528,158,102)
 h.text(h.sim.PEOPLE[id]+"  ·  "+TRAITS[seed_id%5],760,118,22,"fff6d9")
 h.text(title(a)+"   /   "+HOMES[a.home],761,157,18,"bcf6e0")
 h.text("Cash $%d   ·   Bought %d items"%[a.money,a.items],761,193,17,"ffdb99")
 if other>0:
  var link=d.links[pos(d,id)/2]
  h.face(other,507,267,58)
  h.text(h.sim.PEOPLE[other]+"   ·   "+label+"   /   Trust %d"%link.trust,742,266,19)
 else:h.text("Enjoying a day alone",707,263,19)
 var clue=SECRETS[seed_id%5] if h.sim.greet(id)>=4 else "Wish  ·  "+PLANS[seed_id%5]+"   Bond 4 reveals a secret"
 h.text(clue,710,321,17,"9a5440",488)
 h.btn(459,366,246,58,("Mediate" if label=="Quarreling" else "Invite for tea")+" · 25 min","cbece1")
 h.btn(719,366,247,58,"Set up date · 25m")

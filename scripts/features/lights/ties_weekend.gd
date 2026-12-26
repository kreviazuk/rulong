extends RefCounted
# The invitation is derived from the original beach photo and this weekend's
# timetable. A reply belongs to this relationship, even after a later breakup.
const Friends=preload("res://scripts/features/friend_book.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
const B=preload("res://scripts/features/lights/bonds_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const A=preload("res://scripts/features/lights/visit_art.gd")
const D=Walk.N.Date
const Num=Walk.Num
const DESTINATIONS=[15,16,17,18]
const NAMES=["the park","White Beach","Flower Island Park","Lighthouse Island"]
const INVITES=["Let's follow the maple leaves.","Shall we go back to the beach?","I know a quiet path among the flowers.","We could watch the boats from the bridge."]

static func valid(r,s):
 if not r is Dictionary:return false
 if r.is_empty():return true
 if r.size()!=4 or not D._adult(r.get("who")) or not Num.integer(r.get("day"),1,s.day):return false
 if not Num.integer(r.get("since"),1,r.day) or r.get("reply") not in ["go","pass","sunday"]:return false
 var dow=(int(r.day)-1)%7
 return dow==5 or (dow==6 and r.reply!="sunday")

static func reserved(sim,id):
 var s=sim.s
 if Walk.route(s) or Walk.blocked(s,id,"")!="" or Walk.read(s).get("today")==s.day:return true
 if Friends.pending(s).get("day")==s.day or Friends.conflict(sim,id,s.day):return true
 if sim.Lights.Calls.active(s)>0 or B.unresolved(s,id):return true
 var town=s.extensions.get("lights",{})
 if town.get("commons",{}).get("end",-1)==0 or town.get("sidewalk",{}).get("end",-1)==0:return true
 if not town.get("cinema",{}).get("active",{}).is_empty():return true
 var picnic=s.extensions.get("picnic",{})
 if picnic.get("state") in ["booked","playing"] and picnic.get("day")==s.day:return true
 for msg in s.extensions.get("social",{}).get("inbox",[]):
  if msg.get("kind")=="invite" and msg.get("stage")=="booked" and msg.get("due")==s.day:return true
 return false

static func offer(sim):
 if not sim.is_solo() or sim.source=="blocked":return {}
 var s=sim.s
 var day=int(s.day)
 var dow=(day-1)%7
 if dow<5:return {}
 var id=Walk.N.partner(s)
 if id<=0:return {}
 var r=s.extensions.get("lights",{}).get("ties",{}).get("weekend",{})
 var since=int(D.active(s).asked)
 if r.get("who")==id and r.since==since and r.day>=day-(dow-5):
  if r.reply!="sunday" or day==r.day:return {}
 var photo=D.memory(s,id)
 if not photo or day<=photo.day or reserved(sim,id):return {}
 var choice=int(photo.choice)
 var frame=int(photo.get("frame",0))
 var slot=Friends.Schedule.window(id,(frame+choice)%3,day)
 if s.time>slot.last:return {}
 var period=sim.Lights.Town.period(maxf(s.time,slot.start))
 for key in ["me","p"+str(id)]:
  if sim.Lights.Routines.due(s,key,period) not in [0,3,4,8]:return {}
 var i=(choice*2+frame+(day-1)/7)%4
 return {"who":id,"since":since,"day":day,"site":DESTINATIONS[i],"index":i,
  "title":D.Lines.get_date(id).paths[choice].title,"photo":int(photo.day),"frame":frame,"slot":slot}

static func answer(h,letter,reply):
 if not letter or letter!=offer(h.sim):return false
 var day=int(h.s.day)
 var id=int(letter.who)
 if reply=="wait":
  if h.s.time>=letter.slot.start:return false
  h.sim.advance(letter.slot.start-h.s.time)
  h.save()
  return true
 if reply=="sunday" and ((day-1)%7!=5 or Friends.pending(h.s).get("day")==day+1 or Friends.conflict(h.sim,id,day+1)):return false
 if reply not in ["go","sunday","pass"]:return false
 if reply=="go" and (h.s.time<letter.slot.start or not h.action.is_valid()):return false
 var old=h.data.get("weekend",{})
 h.data.weekend={"who":id,"since":letter.since,"day":day,"reply":reply}
 if reply=="go":
  var lead=int(Walk.N.family(h.s).get("who")==id)
  if not Walk.begin(h.sim,id,letter.site,"",lead):
   h.data.weekend=old
   return false
  # Departure releases the desk. All rewards stay with Walk.finish.
  h.action.call("depart",letter.site)
  return true
 h.sim.event(h.sim.PEOPLE[id]+(" will ask me for a walk on Sunday." if reply=="sunday" else " and I chose a quiet weekend."))
 h.save()
 h.toast("See you Sunday!" if reply=="sunday" else "Another weekend, then.")
 return true

static func draw(h,g,o):
 var name=h.sim.PEOPLE[o.who]
 var c=[A.PAPER,Art.BLUE,"ffe1d6"][o.frame]
 A.card(h,20,24,398,398,c)
 h.box(35,39,368,292,"ffbe91",12)
 h.dot(330,105,42,"ffebac")
 for i in 5:
  var x=71+i*62
  h.oval(x+6,167,40,14+11*sin(i*2.),"729c8f")
 h.box(35,168,368,110,"5fb5bd")
 for i in 24:
  h.oval(56+fposmod(i*47+h.time*4,330),178+i%6*13,8,1.6,"fff2beaa")
 h.box(35,256,368,75,"f1cb97",9)
 for i in 18:h.oval(47+i*20,257+sin(h.time+float(i)/4)*3,11,6,"fff1cf")
 A.person(h,0,161,267,"2a6480",h.time)
 A.person(h,o.who,279,267,"b84238",h.time)
 Art.heart(h,220,159+sin(h.time*2)*2,1.5)
 if o.frame==1:
  for i in 15:
   for x in [24,406]:h.box(x,57+i*18,8,10,A.PEACH,2)
 if o.frame==2:
  Art.heart(h,66,71,1.)
  Art.heart(h,372,71,1.)
 h.text(o.title,219,359,23,A.PAPER if o.frame==1 else Art.BLUE,357)
 h.text("White Beach  ·  Day %d"%o.photo,219,391,17,A.PAPER if o.frame==1 else A.TEAL)
 A.card(h,432,24,549,398)
 A.letter(h,497,82)
 h.text("Weekend mail from "+name,728,82,24,A.INK,377)
 h.text("Remember our first photo?",706,141,22,A.SEA,490)
 h.text(INVITES[o.index],706,176,20,A.SEA,488)
 h.box(453,204,508,80,"f4e7d0",12)
 h.text("Walk to "+NAMES[o.index]+" together",707,227,21,A.INK,478)
 h.text("Today  ·  "+Friends.Schedule.label(o.slot)+"  ·  25 min at the stop",707,262,17,A.RUST,486)
 var early=h.s.time<o.slot.start
 var saturday=(o.day-1)%7==5
 g.button(h,454,301,244 if saturday else 505,52,"Wait until "+Friends.Schedule._clock(o.slot.start) if early else "I'd love to! Let's go.", "weekend","wait" if early else "go",A.GOLD)
 if saturday:g.button(h,710,301,249,52,"How about Sunday?","weekend","sunday",A.MINT)
 g.button(h,454,363,244,45,"Read later","later",null,A.BLUE)
 g.button(h,710,363,249,45,"Maybe next weekend","weekend","pass","f5decb")

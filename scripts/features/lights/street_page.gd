extends RefCounted

const E=preload("res://scripts/features/lights/street_events.gd")
const Art=preload("res://scripts/features/lights/visit_art.gd")
const Paper=preload("res://scripts/features/lights/walk_art.gd")
const R=E.R
const INK=Art.SEA
const GREEN="246d66"
const GOLD=Art.GOLD
const MINT=Art.MINT
const PAPER=Art.PAPER
var album=false
var memory=-1
var wait_to=0
var offset=0
var scroll=0

func back():
 if wait_to:
  wait_to=0
  return true
 if memory>=0:
  memory=-1
  return true
 if album:
  album=false
  return true
 return false

func command(h,f,op,v):
 match op:
  "find":
   if E.live(h.s,v)>0:h.action.call("find_pair",v)
  "flip":offset=v
  "recall":memory=v
  "album":album=not album
  "focus":
   scroll=0
   f.who=v
  "scroll":scroll=v
  "wait":wait_to=v
  "later":
   var to=wait_to
   wait_to=0
   if to<=h.s.time or to>1140:return
   h.sim.advance(to-h.s.time)
   h.save()
   offset=0
   h.toast("Town schedules updated")

func draw(h,f):
 var s=h.s
 var groups=E.groups(s)
 var book=E.read(s)
 var active=R.active(s)
 var slot=E.T.period(s.time)
 var end=E.HOURS[slot]
 Art.card(h,15,71,542,359)
 h.text("On the street",139,105,22,INK,210)
 if active and end<1200:
  f.button(h,337,83,204,44,"Wait until "+E.Night.clock(end),"wait",end,MINT,17)
 elif active:h.text("Back at 08:00",434,105,18,GREEN)
 if groups.is_empty():
  Art.potted(h,286,210)
  h.text("All quiet for now" if active else "Schedules paused",286,266,23,INK,510)
  var hint="Look for friends at 08:00, 10:00, 15:00 and 17:00."
  if not active:hint="Switch on schedules in Around Town to see friends here."
  h.text(hint,286,305,17,GREEN,510)
 offset=offset if offset<groups.size() else 0
 for j in mini(3,groups.size()-offset):
  var a=groups[offset+j]
  var p=E.T.person(h.data,a)
  var b=int(p.partner)
  var y=138+78*j
  var returning=E.reunion(s,a,b)
  h.box(27,y,517,71,"fbe1b1" if returning else "e2f1e8",13)
  for i in 2:
   var id=[a,b][i]
   h.face(id,56+49*i,y+34,49)
   f.hot.append([Rect2(31+49*i,y+7,48,56),"focus",id])
  h.text(h.sim.PEOPLE[a]+" & "+h.sim.PEOPLE[b],258,y+21,19,INK,232)
  h.text(h.sim.EN[p.at]+"  ·  until "+E.Night.clock(end),258,y+49,16,GREEN,232)
  f.button(h,386,y+10,146,48,"Rejoin" if returning else "Walk over","find",a,GREEN if returning else GOLD)
 if groups.size()>3:
  f.button(h,29,374,73,44,"<","flip",maxi(0,offset-3))
  h.text("Group %d to %d of %d"%[offset+1,mini(offset+3,groups.size()),groups.size()],285,396,17,INK)
  f.button(h,467,374,73,44,">","flip",offset+3 if offset+3<groups.size() else 0)
 elif not groups.is_empty():
  h.text("Pick a face to see friends. Walk over to join in.",285,396,16,INK,496)
 Art.card(h,572,71,413,359)
 if album:stamps(h,f,book)
 else:network(h,f,book)
 if memory>=0:
  f.hot.clear()
  postcard(h,f,book)
 elif wait_to>0:
  f.hot.clear()
  h.box(0,0,1000,450,"143746b0")
  Art.card(h,203,101,594,240)
  h.text("Wait until "+E.Night.clock(wait_to)+"?",500,153,26,INK)
  h.text("Time passes for everyone, including your household.",500,208,18,INK,556)
  f.button(h,223,255,263,57,"Stay here","wait",0)
  f.button(h,504,255,272,57,"Let time pass","later",null,GOLD)

func network(h,f,book):
 var who=f.who
 var ix=R.IDS.find(who)
 f.button(h,585,85,50,51,"<","focus",R.IDS[posmod(ix-1,19)])
 f.button(h,921,85,50,51,">","focus",R.IDS[(ix+1)%19])
 h.face(who,679,110,62)
 h.text(h.sim.PEOPLE[who]+"'s circle",812,110,21,INK,196)
 var friends=E.C.friends(h.s,who)
 if scroll>=friends.size():scroll=0
 if friends.is_empty():
  h.text("Just getting to know people",779,199,19,GREEN,375)
  h.text("Friends appear at 30 points.",779,232,17,INK,372)
 for n in mini(3,friends.size()-scroll):
  var id=friends[scroll+n]
  var bond=E.C.strength(h.s,who,id)
  var y=148+n*50
  h.box(587,y,382,46,"e2f1e8",11)
  h.face(id,613,y+23,44)
  h.text(h.sim.PEOPLE[id],694,y+23,17,INK,110)
  h.box(755,y+19,130,9,"c4dbcb",4)
  h.box(755,y+19,1.3*bond,9,GREEN if bond<60 else "db8248",4)
  h.text(str(bond),923,y+23,18,INK,72)
  f.hot.append([Rect2(587,y,382,46),"focus",id])
 var summary="Plan a pop-up with two friends."
 if not book.is_empty():
  summary=E.POP[int(book.at)][0]+"  ·  "+E.OUTCOMES[book.end]
  if book.end==3 and book.slot==-1:summary="No time to meet  ·  Try a new group"
  if E.pending(book):
   var t="Tomorrow at 10:00" if book.day==h.s.day else "Today at 10:00"
   if book.day<h.s.day and h.s.time>=600:t="Try 17:00" if h.s.time<1020 else "Check back later"
   if E.reunion(h.s,int(book.a),int(book.b)) and E.live(h.s,int(book.a))==book.b:t="Open now"
   summary=h.sim.EN[book.at]+"  ·  "+t
 h.text(summary,778,326,17,GREEN,380)
 f.button(h,587,357,180,55,"Stamps  ·  %d/10"%count(book),"album",null,GOLD,17)
 if friends.size()>3:f.button(h,779,357,190,55,"More friends","scroll",scroll+3 if scroll+3<friends.size() else 0)
 else:f.button(h,779,357,190,55,"View schedule","tab",1)

func count(d):
 var n=0
 for at in R.SPOTS:n+=int(E.has_stamp(d,at))
 return n

func stamps(h,f,d):
 h.text("Pop-up passport   ·   %d / 10"%count(d),778,105,21,INK,356)
 for i in 10:
  var x=626+(i%5)*76
  var y=164+(i/5)*95
  var at=R.SPOTS[i]
  if E.has_stamp(d,at):
   Paper.stamp(h,x,y,i)
   f.hot.append([Rect2(x-35,y-33,70,81),"recall",at])
  else:
   h.dot(x,y,28,"f3e3ce")
   h.dot(x,y,24,PAPER)
   h.text("%02d"%(i+1),x,y,18,"987356")
  h.text(["Market","Library","Gallery","Bakery","Inn","Diner","Flowers","Garage","Station","School"][i],x,y+44,14,INK,74)
 h.text("Tap a stamp to relive opening day." if count(d) else "Come back on opening day for a stamp.",778,336,17,GREEN,375)
 f.button(h,601,366,355,48,"Friends","album",null,MINT)

func postcard(h,f,d):
 var at=memory
 var card=d.stamps[str(at)]
 var row=E.POP[at]
 h.box(0,0,1000,450,"153746b0")
 Art.card(h,95,39,810,363)
 Paper.vignette(h,114,60,323,h.time,at)
 for i in 2:
  var x=205+142*i
  var y=177+sin(h.time*1.6+i)*2.
  h.dot(x,y,61,PAPER)
  h.dot(x,y,56,[GOLD,MINT][i])
  h.face([card.a,card.b][i],x,y,104)
 h.text(h.sim.PEOPLE[card.a]+" & "+h.sim.PEOPLE[card.b],275,263,21,INK,300)
 h.text("Day %d    ·    %s"%[card.day,h.sim.EN[at]],275,302,18,GREEN,310)
 h.box(158,330,234,44,"ffe7bd",14)
 h.text("Openings here   %d"%card.visits,275,352,18,INK,220)
 h.line(457,66,457,374,"e3d9c5",2)
 Paper.stamp(h,829,100,R.SPOTS.find(at))
 h.text(row[0],617,95,22,INK,271)
 h.text(E.OUTCOMES[card.end],617,130,17,GREEN,266)
 Paper.lines(h,row[5],682,203,19,19,INK)
 h.text(row[3][card.job]+"   ·   %d/2 roles matched"%card.score,682,276,17,GREEN,380)
 f.button(h,516,322,333,56,"Back to stamps","recall",-1,GOLD)

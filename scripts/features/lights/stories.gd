extends RefCounted

const Ink=preload("res://scripts/features/lights/visit_art.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const Night=preload("res://scripts/features/coast_night.gd")
const T=preload("res://scripts/features/lights/living_town.gd")
const Art=preload("res://scripts/features/lights/walk_art.gd")
const R=T.R
const Cases=T.Cases
const INK="193e4c"
const PAPER="fff9ea"
const GREEN="246d66"
const PEACH="ffd3b7"
const GOLD="ffcd68"
const MINT="bce9d6"
const RED="ae4531"
var street=preload("res://scripts/features/lights/street_page.gd").new()
var tab=0
var who=1
var page=0
var hot=[]
var pending={}
var option=-1
var result=""
var result_id=0
var seen={}

func start(h):
 var d=T.open(h.sim)
 if not d.invite.is_empty():who=int(d.invite.who)
 if street.E.opening(h.s) and T.notice(h.s)!="Kitchen fire":
  tab=4
  who=int(street.E.read(h.s).a)
 elif not Cases.ready(d,h.s.day).is_empty():tab=2
 elif d.invite.is_empty():tab=1
 h.save()

func tick(_h,_dt):pass

func focus(id):
 if R.Date._adult(id):
  tab=1
  who=int(id)

func clear():
 result=""
 option=-1
 pending={}

func back(_h):
 if tab==4 and street.back():return true
 if option<0 and result=="":return false
 clear()
 return true

func command(h,op,value):
 var s=h.s
 var d=h.data
 match op:
  "tab":
   clear()
   tab=value
   page=0
   street.album=false
   street.offset=0
   street.scroll=0
  "who":who=value
  "page":page=value
  "more":
   h.action.call(value,who)
   return
  "answer":
   if d.invite.is_empty():return
   result_id=int(d.invite.who)
   result=T.reply(h.sim,value)
   h.save()
  "aid":
   h.toast(T.help(h.sim,who))
   h.save()
  "pay":
   h.toast(T.pay_debt(h.sim))
   h.save()
  "power":
   var w=R.world(s)
   w.on=not w.on
   w.day=s.day
   T.paused(h.sim)
   h.save()
   h.toast("Schedules resumed" if w.on else "Schedules paused. No missed promises.")
  "choose":
   if seen.is_empty() or not d.events.has(seen):return
   var issue=Cases.restrict(h.sim,d,seen,value)
   if issue!="":return h.toast(issue)
   pending=seen
   option=value
  "confirm":
   if option<0 or pending.is_empty():return
   result_id=int(pending.who)
   result=Cases.decide(h.sim,d,pending,option)
   h.save()
   option=-1
   pending={}
   page=0
  "close":clear()
  _:
   if tab==4:street.command(h,self,op,value)

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if b[0].has_point(p):
   command(h,b[1],b[2])
   break

func button(h,x,y,w,height,label,op,value=null,bg=MINT,size=18):
 h.btn(x,y,w,height,label,bg,PAPER if bg in [INK,GREEN,RED] else INK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func draw(h):
 hot.clear()
 var d=h.data
 var ready=Cases.ready(d,h.s.day)
 h.box(0,0,1000,450,"f3e8d3")
 for i in 5:
  var caption=["Invitations","Around Town","Turning Points","Journal","Street Life"][i]
  button(h,15+195*i,10,190,47,caption,"tab",i,GREEN if i==tab else PAPER,18)
  if (i==0 and not d.invite.is_empty()) or (i==2 and not ready.is_empty()):
   h.dot(190+i*195,23,6,"f18b55")
  if i==4 and street.E.pending(street.E.read(h.s)):h.dot(970,23,6,"f18b55")
 match tab:
  0:inbox(h,d)
  1:town(h,d)
  2:stories(h,d,ready)
  3:journal(h,d)
  4:street.draw(h,self)
 if result!="" or option>=0:popup(h)

func popup(h):
 hot.clear()
 h.box(0,0,1000,450,"102d3bbd")
 h.box(162,67,676,314,PAPER,22)
 var id=result_id if option<0 else pending.who
 h.dot(500,118,40,"f2c596")
 h.face(id,500,118,75)
 if option<0:
  var lines=lines_for(result,52)
  for i in lines.size():h.text(lines[i],500,197+i*31,21,INK,623)
  button(h,329,302,342,54,"Continue","close",null,GOLD)
  return
 var a=Cases.choice(pending.key,option)
 h.text(a[0]+"?",500,179,23,INK,620)
 var cost=caption(a,h.data)
 h.text(cost,500,219,19,GREEN,620)
 var warn={"relief":"A trustee will take your next three story payouts.",
  "layoff":"You will leave your job and keep your qualifications.",
  "rehire":"This becomes your current job.",
  "loan":"You will owe $96. Pay in installments from the Journal.",
  "damage":"You will need to repair your cooker."}
 h.text(warn.get(a[4],"Your choice will be remembered."),500,257,17,RED,622)
 button(h,198,300,287,54,"Go back","close",null,MINT)
 button(h,508,300,290,54,"Confirm","confirm",null,GOLD)

func lines_for(value,n):
 var lines=[""]
 for word in value.split(" "):
  if word=="":continue
  if lines[-1].length()+word.length()>n:lines.append("")
  lines[-1]+=("" if lines[-1]=="" else " ")+word
 return lines

func portrait(h,id,heading,sub):
 h.box(16,74,367,357,PAPER,19)
 Art.vignette(h,25,83,349,h.time,int(id))
 h.dot(199,221,65,PAPER)
 h.dot(199,221,59,GOLD)
 h.face(id,199,221,113)
 if tab==2 and not seen.is_empty():
  var key=seen.key
  var y=244+sin(h.time*2.)*2
  h.dot(261,y,34,PAPER)
  h.dot(261,y,29,"ffe7b1")
  if key in ["crate","gift","inherit","offer","truce","bills","terms"]:Ink.letter(h,261,y)
  elif key in ["sick","supper","smoke","recipe","stall"]:Ink.mug(h,261,y,h.time)
  else:Ink.gift(h,261,y,2 if key in ["collision","race"] else (4 if key in ["feud","duet","festival"] else 0))
 h.text(h.sim.PEOPLE[id],199,311,25,INK,333)
 h.text(heading,199,353,19,GREEN,335)
 h.text(sub,199,392,17,INK,335)

func inbox(h,d):
 var a=d.invite
 if a.is_empty():
  portrait(h,who,"No plans for now","Invitations arrive in the morning")
  h.text("Make your own plans",684,165,28,INK)
  h.text("Find a neighbor or take a walk by the sea.",687,214,18,GREEN,540)
  button(h,449,271,480,60,"Visit a neighbor","more","visits",GOLD)
  button(h,449,348,480,60,"Check today's schedules","tab",1)
  return
 who=int(a.who)
 var p=T.person(d,who)
 portrait(h,who,R.TRAITS[R.number(h.s,who)%5],"Bond %d   ·   Wishes granted %d"%[h.sim.greet(who),p.wins])
 h.box(400,74,584,357,PAPER,19)
 h.text("Meet after 17:00" if a.later else "An invitation for today",692,114,22,GREEN)
 h.text(T.ASK[a.goal],692,167,24,INK,542)
 h.text("Help with a wish  ·  "+T.GOALS[a.goal],692,215,17,GREEN,540)
 button(h,420,252,267,66,"Join in  ·  30 min","answer","join",GOLD)
 button(h,698,252,267,66,"Take a walk instead","more","visit_walk")
 button(h,420,341,267,60,"Meet later" if not a.later else "View their day","answer" if not a.later else "tab","later" if not a.later else 1)
 button(h,698,341,267,60,"Call to decline","answer","pass",PEACH)

func town(h,d):
 var active=R.active(h.s)
 for i in 19:
  var id=R.IDS[i]
  var x=16+(i%5)*88
  var y=72+(i/5)*75
  h.box(x,y,82,70,GOLD if id==who else PAPER,13)
  h.face(id,x+41,y+23,46)
  h.text(h.sim.PEOPLE[id],x+41,y+56,15,INK,75)
  hot.append([Rect2(x,y,82,70),"who",id])
 button(h,16,378,435,52,"Schedules  ·  On" if active else "Schedules  ·  Off","power",null,GREEN if active else PEACH)
 h.box(465,72,519,358,PAPER,19)
 var p=T.person(d,who)
 var r=R.world(h.s).people[R.IDS.find(who)]
 h.face(who,525,125,82)
 h.text(h.sim.PEOPLE[who]+"  ·  "+R.TRAITS[R.number(h.s,who)%5],754,107,21,INK,371)
 var status="Schedules paused"
 if active:
  var at=Clock.at({"s":h.s,"Life":h.sim},who)
  var shift=Night.current(h.s.time)
  if shift>=0 and Night.Lines.ROWS[shift].who==who:
   var row=Night.Lines.ROWS[shift]
   at=[h.sim.KEY[row.place],row.activity]
  status=h.sim.EN[h.sim.KEY.find(at[0])]+"  ·  "+at[1] if not at.is_empty() else "Busy with plans"
 h.text(status,754,143,17,GREEN,392)
 h.text("Energy %d      Social %d      Cash $%d"%[p.energy,p.social,r.money],722,193,17,INK,480)
 h.text(R.status(h.s,who)+"  ·  "+R.title(r),722,223,17,GREEN,482)
 h.box(481,248,486,99,"e4f1dc",15)
 h.text(T.GOALS[p.goal],724,272,20,INK,471)
 for n in T.NEED[p.goal]:h.box(501+int(450/T.NEED[p.goal])*n,296,int(450/T.NEED[p.goal])-4,9,GREEN if n<p.progress else "b1ccb4",4)
 h.text("Wish %d / %d   ·   Fulfilled %d   ·   Favors %d"%[p.progress,T.NEED[p.goal],p.wins,p.help],724,325,16,GREEN,472)
 button(h,481,363,229,52,"Help out  ·  20 min","aid",null,GOLD)
 button(h,720,363,247,52,"Heart to Heart","more","bonds")

func caption(a,d):
 var txt="%d min"%a[1]
 if a[2]<0:txt+="  ·  $%d"%(-a[2])
 if a[2]>0:txt+="  ·  "+("To trustee" if d.trustee else "+$%d"%a[2])
 return txt

func stories(h,d,ready):
 seen={}
 if ready.is_empty():
  portrait(h,who,"A quiet moment","The day is yours.")
  h.text("Coming up tomorrow" if d.events.size() else "No loose ends",686,139,26,INK,550)
  for i in mini(5,d.events.size()):
   h.text(Cases.CASES[d.events[i].key][0],686,192+i*30,19,GREEN,533)
  if not d.events.size():h.text("Meet a neighbor or let another day unfold.",686,222,17,GREEN,530)
  button(h,479,355,422,58,"Read the journal","tab",3,GOLD)
  return
 page=mini(page,ready.size()-1)
 seen=ready[page]
 var id=int(seen.who)
 var row=Cases.CASES[seen.key]
 portrait(h,id,"Day %d   ·   Story %d of %d"%[seen.due,page+1,ready.size()],"Your choice can change tomorrow.")
 h.box(400,74,584,357,PAPER,19)
 h.text(row[0],692,120,26,INK,434)
 if ready.size()>1:
  button(h,413,95,53,49,"<","page",posmod(page-1,ready.size()))
  button(h,918,95,53,49,">","page",(page+1)%ready.size())
 for i in 2:h.text(Cases.format_line(row[i+1],h.sim,id),692,174+33*i,18,GREEN,550)
 for i in 2:
  var a=row[3+i]
  var y=249+86*i
  if Cases.EXTRA.has(seen.key):
   y=233+64*i
   h.box(419,y,547,56,GOLD if not i else MINT,15)
   h.text(a[0],600,y+28,19,INK,337)
   h.text(caption(a,d),866,y+28,16,INK,183)
   hot.append([Rect2(419,y,547,56),"choose",i])
  else:
   h.box(419,y,547,72,GOLD if not i else MINT,15)
   h.text(a[0],691,y+22,21,INK,525)
   h.text(caption(a,d),691,y+51,16,INK,525)
   hot.append([Rect2(419,y,547,72),"choose",i])
 if Cases.EXTRA.has(seen.key):
  var unlocked=Cases.unlocked(h.sim,seen)
  var extra=Cases.choice(seen.key,2)
  var clue=Cases.requirement(h.sim,seen)
  if Cases.EXTRA[seen.key][0]=="bond" and h.sim.Lights.Bonds.unresolved(h.s,id):clue="Make up first"
  h.box(419,361,547,56,GREEN if unlocked else "eee6d9",15)
  h.text(extra[0],600,389,19,PAPER if unlocked else "756654",337)
  h.text(caption(extra,d) if unlocked else clue,866,389,16,PAPER if unlocked else RED,183)
  hot.append([Rect2(419,361,547,56),"choose",2])

func journal(h,d):
 h.box(16,73,968,283,PAPER,16)
 if d.log.is_empty():h.text("Your town's stories will appear here.",500,211,21,GREEN)
 for i in mini(5,d.log.size()-page):
  var entry=d.log[page+i]
  var y=102+i*56
  h.face(entry[0],52,y,46)
  h.text("Day %d"%entry[1],133,y,16,GREEN,87)
  var lines=lines_for(entry[2],81)
  for j in lines.size():h.text(lines[j],570,y+(j-(lines.size()-1)*.5)*21,16,INK,786)
 h.text("Community fund  %d / 3"%d.fund,143,398,18,GREEN,247)
 var text="Savings  $%d"%h.s.bank
 if d.trustee:text="Trustee  ·  %d payouts left"%d.trustee
 if d.debt:button(h,284,372,361,54,"Pay $%d  ·  Debt $%d"%[mini(24,int(d.debt)),d.debt],"pay",null,GOLD)
 else:h.text(text,451,398,18,INK,320)
 button(h,675,372,148,54,"Newer","page",maxi(0,page-5))
 button(h,834,372,148,54,"Older","page",page+5 if page+5<d.log.size() else page)

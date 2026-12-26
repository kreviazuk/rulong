extends RefCounted

const Art=preload("res://scripts/features/lights/family_art.gd")
const Work=preload("res://scripts/features/lights/vitality_work.gd")
const Body=Work.Body
const ROUTINE=Rect2(387,370,579,51)
const LEFT=Rect2(270,371,334,52)
const RIGHT=Rect2(623,371,343,52)
const YES=Rect2(516,266,208,54)
const NO=Rect2(277,266,222,54)
const BLUE=Art.BLUE
const GREEN=Art.GREEN
const CREAM=Art.SHELL
const GOLD=Art.GOLD
const MINT="c6edde"
const BRICK="aa4939"
const CORAL="ef8d69"

static func tab_at(i):return Rect2(17+i*195,12,187,47)
static func act_at(i):return Rect2(387+(i%2)*295,135+(i/2)*76,284,67)
static func job_at(i):return Rect2(16,75+i*73,224,65)
static func meet_at(i):return Rect2(270+i*236,142,224,174)

static func button(h,r,label,paint=GOLD,ink=BLUE,size=18):
 h.btn(r.position.x,r.position.y,r.size.x,r.size.y,label,paint,ink,size)

static func draw(h,v):
 h.box(0,0,1000,450,Art.PAPER)
 if v.tab==4 and v.on_duty.mode!="lobby":
  v.on_duty.draw(h)
  return
 for i in 5:
  button(h,tab_at(i),["Wellbeing","Workmates","Projects","Journal","On Shift"][i],GREEN if v.tab==i else CREAM,CREAM if v.tab==i else BLUE,19)
 match v.tab:
  0:wellbeing(h,v)
  1,2,4:work(h,v)
  3:journal(h,v)
 if v.confirm:
  h.box(0,0,1000,450,"102738b3")
  h.box(238,112,524,237,CREAM,22)
  h.text("Leave "+h.sim.careers.jobs[v.key].title+"?",500,154,25,BLUE,480)
  h.text("The current project will end.",500,200,18,BRICK)
  h.text("Reapply later with your old rank and pay.",500,229,17,GREEN)
  button(h,NO,"Stay on")
  button(h,YES,"Resign",BRICK,CREAM)

static func bar(h,x,y,w,key,label,value,color=MINT):
 h.text(label,x+39,y,16,key,86)
 h.box(x+90,y-7,w-133,14,"ffffff46",7)
 h.box(x+90,y-7,(w-133)*value/100.,14,color,7)
 h.text("%d"%value,x+w-16,y,17,key,38)

static func wellbeing(h,v):
 var b=h.data.body
 var age=h.sim.Daily.age(h.s)
 var stage="Young adult" if age<35 else ("Adult" if age<60 else "Senior")
 h.box(16,74,340,360,BLUE,19)
 coast(h,b,age,v.motion)
 h.text("%s   ·   %s, %d"%[h.sim.Daily.name_of(h.s),stage,age],185,278,19,CREAM,310)
 for i in 4:
  bar(h,32,309+i*32,307,CREAM,["Build","Muscle","Stress","Energy"][i],[b.build,b.muscle,b.stress,h.s.energy][i],[GOLD,MINT,CORAL,"8cdbf0"][i])
 h.box(370,74,614,360,CREAM,19)
 var status=Body.AILMENTS[b.cause]
 if b.sick:status+="  ·  %d day%s left"%[b.sick,"s" if b.sick>1 else ""]
 elif b.stress>=70:status="Stressed  ·  Take a break"
 h.text(status,528,103,19,BRICK if b.sick or b.stress>=70 else GREEN,285)
 h.text("Training %d / 3   ·   Meals %d"%[b.sessions,b.meals],820,103,17,BLUE,264)
 var subtitles=["Build -8","Muscle +10","Hunger +60","Hunger +35","Stress -20","Recovery"]
 for i in 6:
  var r=act_at(i)
  var x=r.position.x
  var y=r.position.y
  var paint=[MINT,MINT,"ffdc99","ffdc99","cce5f0","cce5f0"][i]
  if (i<=1 and (b.sessions>=3 or b.sick)) or (i==4 and b.rests>=2) or (i==5 and not b.sick):paint="e4e8df"
  h.btn(x,y,284,67,"",paint)
  h.text(v.ACTIVITIES[i],x+142,y+21,19,BLUE)
  var price="  ·  $%d"%v.COST[i] if v.COST[i] else ("  ·  %d energy"%v.exercise_cost(h,i) if i<=1 else "")
  h.text("%dm  ·  %s"%[v.TIME[i],subtitles[i]]+price,x+142,y+46,15,BLUE,265)
 var prompt="Pick a routine  ·  New goal every day"
 if b.routine:prompt=Body.ROUTINES[b.routine]+"  ·  %d-day streak  ·  "%b.streak+("Done today" if b.met else "Change")
 button(h,ROUTINE,prompt,BLUE,CREAM)

# A live paper portrait mirrors the 3D build and exercise on the same screen.
static func coast(h,b,age,motion):
 h.box(23,81,326,175,"a3dfdf",13)
 h.dot(296,118,22,"fff2bb")
 for i in 4:
  h.oval(77+i*69,169,53,28+sin(i*4.)*14,"61ad8a")
 h.box(23,166,326,72,"4fa8bc")
 for i in 9:h.line(43+i*34,186+sin(h.time+i)*6,62+i*34,186+sin(h.time+i)*6,"b2ded9",2)
 h.box(23,215,326,44,"ecc593",10)
 h.box(23,209,326,9,"fff2ce")
 h.oval(186,239,58,8,"75543742")
 var jog=motion==0
 var lift=motion==1
 var beat=sin(h.time*(9. if jog else 4.))
 var y=239.-absf(beat)*(6. if jog else 1.5)
 var width=24.+(float(b.build)-50.)*.13+(float(b.muscle)-25.)*.05
 var skin="f6bf91"
 var coat="d86043"
 var hair=Color("673a32").lerp(Color("d8d6c9"),clampf((age-48.)/30.,0.,1.))
 for side in [-1,1]:
  var foot=186+side*15+(side*beat*21 if jog else 0.)
  var height=238-maxf(0.,beat*side)*14 if jog else 238
  h.line(186+side*12,y-39,foot,height-7,"34445a",15)
  h.oval(foot,height-4,13,7,"633c36")
  var hand=186+side*(width+15)
  var hand_y=y-48-(beat*side*14 if jog else 0.)
  if lift:hand_y=y-72-24*beat
  h.line(186+side*(width-5),y-65,hand,hand_y,coat,13+b.muscle*.08)
  h.dot(hand,hand_y,8,skin)
  if lift:
   h.line(hand-14,hand_y,hand+14,hand_y,BLUE,5)
   for dx in [-11,11]:h.box(hand+dx-4,hand_y-10,8,20,BLUE,3)
 h.box(186-width,y-75,width*2,40,coat,14)
 h.box(187-width,y-44,width*2-2,5,"ffcf8d",2)
 h.oval(186,y-95,39,36,hair)
 h.oval(186,y-90,35,29,skin)
 for i in 5:h.oval(160+13*i,y-112+sin(i*2.)*3,12,13,hair)
 for side in [-1,1]:
  var eye=186+side*14
  if b.sick or motion==4 or fposmod(h.time,3.)<.14:h.line(eye-5,y-88,eye+5,y-88,"462735",3)
  else:
   h.oval(eye,y-88,5,7,"472637")
   h.dot(eye-1,y-91,2,CREAM)
  h.oval(186+side*23,y-80,6,3,"ed8466")
  h.line(186,y-72,186+side*6,y-69 if b.sick else y-75,"824639",2.7)
 if b.sick:
  h.dot(99,129,18,CREAM)
  h.box(96,117,6,24,BRICK,2)
  h.box(87,126,24,6,BRICK,2)

static func work(h,v):
 var k=v.key
 var o=Work.read(h.s,k)
 var c=h.sim.careers
 var hired=Work.hired(h.s,k)
 var people=Work.PEOPLE[k]
 for i in 5:
  var slot=job_at(i)
  var id=Work.KEYS[i]
  var y=slot.position.y
  var r=Work.read(h.s,id)
  var active=Work.hired(h.s,id)
  button(h,slot,"",BLUE if id==k else CREAM)
  var label="Apply" if not active else ("Working" if id==Work.job(h.s) else "On staff")
  if r.get("status",0):label=Work.OFF[r.status]
  if r.get("due",0):label="Pitch by day %d"%r.due
  if r.get("warning",0):label="Warning  ·  Day %d"%r.warning
  h.text(c.jobs[id].title,128,y+21,18,CREAM if id==k else BLUE,208)
  h.text(label,128,y+45,15,GOLD if id==k else BRICK,208)
 h.box(253,74,730,360,CREAM,18)
 var venue=h.sim.EN[h.sim.KEY.find(c.jobs[k].place)]
 h.text(venue+"   ·   $%d base"%c.base(k),444,105,20,BLUE,336)
 h.text((c.promoted(k)+"   ·   " if hired else "")+Work.TITLES[o.rank],790,105,18,GREEN,340)
 if v.tab==4:
  v.on_duty.lobby(h,v)
  return
 if v.tab==2:
  project(h,v,k,o,hired,venue)
  return
 for i in 3:
  var x=meet_at(i).position.x
  h.box(x,142,224,174,["f9e4bc","d4f0df","ffd7c0"][i],14)
  h.face(people[i],x+112,179,71)
  h.text(h.sim.PEOPLE[people[i]]+"  ·  "+["Boss","Teammate","Rival"][i],x+112,226,17,BLUE,204)
  h.text("Trust %d"%[o.boss,o.team,o.rival][i],x+112,250,16,BLUE)
  h.btn(x+6,269,212,43,["Ask for advice" if not o.warning else "Appeal  ·  Trust 40","Share lunch","Call a truce"][i],GREEN if o.meeting!=h.s.day else "758b89",CREAM,17)
 var msg="One meeting per day  ·  25 min" if o.meeting!=h.s.day else "Meeting done. Come back tomorrow."
 if not hired:msg="Interview at "+venue+" or get a referral with 60 teammate trust."
 if o.warning:msg="Work a good shift by day %d or appeal to your boss to keep your job."%o.warning
 h.text(msg,617,343,17,BRICK if o.warning else BLUE,690)
 button(h,LEFT,"Resign" if hired else "Ask for referral  ·  35 min","f5d9c5" if hired else MINT)
 button(h,RIGHT,"See project")

static func project(h,v,k,o,hired,venue):
 h.box(270,138,696,176,BLUE,17)
 h.text(Work.title(k,o),618,165,22,GOLD,655)
 if not hired:
  h.text("Join the team to enter the competition.",618,220,19,CREAM,650)
  h.text("Interview at "+venue+" or ask for a referral.",618,266,17,MINT,640)
  button(h,RIGHT,"Meet the team")
  return
 if not o.due:
  h.text("Lead a project  ·  Two shifts and a pitch over three days",618,211,18,CREAM,650)
  h.text("Work together for trust or go solo for a head start and more stress.",618,247,17,MINT,650)
  h.text("Miss the deadline and your job is at risk.",618,284,17,GOLD,650)
  h.text("Wins %d   ·   Losses %d   ·   Current project raise +$%d per shift"%[o.wins,o.lost,Work.REWARD[o.rank]],618,343,17,BLUE,670)
  button(h,LEFT,"Team up  ·  20 min",MINT)
  button(h,RIGHT,"Go solo  ·  20 min")
  return
 var rival=Work.PEOPLE[k][2]
 h.face(0,339,235,74)
 h.face(rival,891,235,74)
 bar(h,404,214,420,CREAM,"You",o.score,MINT)
 bar(h,404,251,420,CREAM,h.sim.PEOPLE[rival],o.other,CORAL)
 h.text("Shifts %d / 2   ·   Pitch by day %d   ·   "%[o.shifts,o.due]+("Team" if o.style==1 else "Solo"),618,288,18,GOLD)
 if o.shifts==1 and not o.choice:
  var scene=Work.dilemma(k,o)
  h.text(scene[0]+"   ·   15 min before your next shift",618,342,17,BLUE,680)
  button(h,LEFT,scene[1]+"   ·   Team",MINT)
  button(h,RIGHT,scene[2]+"   ·   Solo")
  return
 if o.shifts<2:
  h.text("Work at "+venue+". Start by 13:00 for full points. Rivals gain 4 each night.",618,343,17,BLUE,687)
  h.text("Win a raise and a cash bonus",437,397,18,GREEN,324)
  button(h,RIGHT,"Talk to the team")
  return
 h.text("Beat %d points. Team credit builds trust. Solo credit pays $15 more."%o.other,618,341,17,BLUE,684)
 button(h,LEFT,"Share credit   ·   %d pts"%Work.projected(o,true),MINT)
 button(h,RIGHT,"Take credit   ·   %d pts"%Work.projected(o,false))

static func journal(h,v):
 h.box(16,76,968,274,CREAM,18)
 for i in mini(6,h.data.notes.size()-v.offset):
  h.dot(52,101+i*45,6,CORAL if i%2==0 else GREEN)
  h.text(h.data.notes[v.offset+i],511,101+i*45,18,BLUE,866)
 h.text("Page %d / %d"%[v.offset/6+1,maxi(1,(h.data.notes.size()+5)/6)],133,397,18,BLUE)
 button(h,LEFT,"Newer",CREAM)
 button(h,RIGHT,"Older",MINT)

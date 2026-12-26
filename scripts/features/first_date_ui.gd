extends RefCounted

const Book=preload("res://scripts/features/first_date_book.gd")
const Cards=preload("res://scripts/features/friend_story_ui.gd")
const C="screen/first_date/"
const WINE=Color("823750")
const ROSE=Color("eb676c")
const BLUSH=Color("ffded7")
const PEACH=Color("fff0d8")
const FRAME=[Color("fffdf7"),Color("244957"),Color("ffe1d6")]
const STYLES=["White paper","Ocean film","Peach stationery"]
const TITLES={"ready":"Share feelings","friends":"Our friendship","accepted":"Set a time","reschedule":"Change day",
 "booked":"White Beach date","beach":"Beach date","photo":"Take a photo","decide":"After the date",
 "memory":"First date","dating":"Dating","busy":"Good friends","end":"Just friends"}

static func heart(g,x,y,r,color):
 var pts=PackedVector2Array()
 for i in 48:
  var a=TAU*i/48.
  var d=sin(a)
  var h=13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a)
  pts.append(g.origin+Vector2(x+r*d*d*d,y-r*(h+2.)/16.))
 g.ui.draw_colored_polygon(pts,color)
 g.ui.draw_circle(g.origin+Vector2(x-r*.48,y-r*.48),r*.16,Color("ffffffb0"),true,-1,true)

static func menu(g,cmd,id):
 var box=g.rect(612,124,248,113)
 g.card(box,WINE,19,4)
 var step=Book.active(g.s).get("step","")
 var heading="Dates & feelings"
 var hint="Who do you want to open up to?"
 if id:
  heading=Book.relationship(g.s) if step=="dating" else TITLES[step]
  var name=g.Life.PEOPLE[id]
  match step:
   "booked":
    var a=Book.active(g.s)
    var today=a.day==g.s.day
    if a.day<g.s.day or (today and g.s.time>Book.LAST):hint="With "+name+" · Reschedule"
    else:hint=name+("  ·  Today" if today else "  ·  Tomorrow")+" 16:00"
   "dating":hint="With "+name+" · First photo"
   "accepted":hint=name+" said yes!"
   "decide":hint="Hear "+name+" out"
 g.txt("White Beach   /   Sunset",631,146,15,BLUSH)
 g.txt(heading,631,175,22,g.WHITE)
 g.txt(hint,631,210,16,g.GOLD,0,215)
 heart(g,816,171,24,ROSE)
 heart(g,799,185,12,g.GOLD)
 g.hit(box,cmd)

static func directory(g,f):
 var ids=f.candidates(g)
 var rows=ceili(ids.size()/5.)
 var cols=mini(ids.size(),5)
 var w=maxi(480,32+cols*179)
 g.panel(w,82+96*rows,"Dates & feelings","chat")
 g.txt("Choose a friend",w-86,34,17,WINE,2,185)
 for i in ids.size():
  var id=ids[i]
  var x=(w-cols*179)/2+4+179*(i%5)
  var y=67+96*(i/5)
  var box=g.rect(x,y,171,88)
  var special=Book.active(g.s).get("who")==id
  g.card(box,BLUSH if special else g.PAPER,15,2)
  g.card(g.rect(x+7,y+7,70,74),Cards.MATS[(id-1)%4],12,0)
  Cards.portrait(g,id,x+7,y+11,70)
  g.txt(g.Life.PEOPLE[id],x+84,y+20,19,g.INK,0,81)
  g.txt("Bond  %d"%g.sim.greet(id),x+84,y+44,15,g.SLATE,0,81)
  g.txt(f.label(g,id),x+84,y+67,15,WINE,0,81)
  g.hit(box,C+"who:"+str(id))

static func draw(g,f):
 if f.mode=="list":
  directory(g,f)
  return
 var name=g.Life.PEOPLE[f.who]
 var points=g.sim.greet(f.who)
 var m=Book.memory(g.s,f.who)
 g.panel(926,466,name+"    ·    "+(Book.relationship(g.s) if f.mode=="dating" else TITLES[f.mode]),"chat")
 g.txt("Bond  %d"%points,513,34,17,WINE,2,98)
 if f.mode in ["ready","friends","busy","dating"] and not m.is_empty():
  g.button(532,12,185,46,"First date photo",C+"memory",BLUSH,"book",16)
 elif f.mode in ["ready","friends","busy","dating"] and f.candidates(g).size()>1:
  g.button(532,12,185,46,"Friends",C+"list",g.PAPER,"chat",17)
 else:g.txt("Day %d    %s"%[g.s.day,g.sim.time_label()],713,34,17,g.SLATE,2,180)
 g.button(730,12,113,46,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
 if f.mode in ["photo","memory","decide","dating"]:
  var photo=m if f.mode=="memory" else Book.active(g.s)
  var style=f.finish_frame if f.mode=="photo" else int(photo.frame)
  var choice=f.activity if f.mode=="photo" else int(photo.choice)
  var title=f.lines().paths[choice].title
  photograph(g,f,style,title,int(photo.day))
 else:
  g.card(g.rect(18,68,348,378),g.PAPER,17,2)
  f.stage.draw(g,25,75,334,321)
  if f.mode=="beach":g.txt("White Beach",192,420,17,g.INK,1,318)
  else:
   var story=Book.Stories.Lines.get_story(f.who)
   var token=story.paths[int(Book.Stories.record(g.s,f.who).choice)].token[1]
   g.txt("Shared memories    ·    "+token,192,420,17,WINE,1,318)
 if f.mode=="memory":
  Cards.speech(g,f,f.lines().ask,68,"ask",false,C)
  Cards.speech(g,f,f.lines().paths[int(m.choice)].say,172,"mine",true,C)
  Cards.speech(g,f,f.primary(g),276,"listen",false,C)
  g.txt("White Beach    ·    "+g.Life.Daily.name_of(g.s)+" & "+name,384,418,17,WINE,0,298)
  g.button(702,390,205,55,"Keep photo",C+"back",g.GOLD,"book",18)
  return
 Cards.speech(g,f,f.primary(g),68,"listen",f.mode=="end",C)
 match f.mode:
  "ready","beach","decide":respond(g,f,points)
  "accepted","reschedule":schedule(g,f)
  "booked":booked(g,f)
  "photo":camera(g,f)
  "end":confirm(g,f,name)
  _:relationship(g,f,name)

static func respond(g,f,points):
 Cards.answer_rows(g,f,f.answers(),C)
 var hint="Tap to preview, then send to confirm"
 var label="Choose a line"
 var chosen=f.preview>=0
 if f.mode=="ready":
  if points<Book.MIN_BOND:hint="Reach bond %d before dating"%Book.MIN_BOND
  var other=g.Life.Lights.Residents.attached(g.s,f.who)
  if points>=Book.MIN_BOND and other>0 and f.preview==0:hint="Accepting ends the relationship with "+g.Life.PEOPLE[other]+" today."
  if chosen:label="Share feelings" if f.preview==0 else "Stay friends"
 elif f.mode=="beach":
  hint="Both are fine. Pick your favorite."
  if chosen:label="Reply & pose"
 else:
  hint="Ready to date "+g.Life.PEOPLE[f.who]+" now?"
  if chosen:label="Ask to date" if f.preview==0 else "Stay friends"
 g.txt(hint,385,417,16,g.SLATE,0,297)
 g.button(694,390,213,55,label,C+"send" if chosen else "",g.GOLD if chosen else g.PALE,"chat",18)

static func schedule(g,f):
 g.txt("When shall we meet at White Beach?",385,193,20,WINE)
 g.txt("30 min   ·   Free",903,193,16,g.SLATE,2,235)
 for i in 2:
  var day=int(g.s.day)+i
  var selected=day==f.day
  var current=Book.active(g.s).day==day
  var late=i==0 and g.s.time>Book.LAST
  var x=382+i*269
  var box=g.rect(x,217,256,111)
  g.card(box,BLUSH if selected else g.PAPER,16,2,ROSE if selected else null,2)
  g.txt(("Tomorrow" if i else "Today")+"   ·   Day %d"%day,x+128,247,20,WINE if selected else g.INK,1)
  var when="Booked" if current else ("Too late" if late else "16:00 – 18:30")
  g.txt(when,x+128,292,18,g.SLATE,1)
  if not current:g.hit(box,C+("tomorrow" if i else "today"))
 g.txt("Meet during this window. Your date goes on the calendar.",644,357,16,g.SLATE,1,505)
 if f.mode=="accepted":g.button(382,390,203,55,"Stay friends",C+"end",g.PAPER,"",17)
 else:g.button(382,390,203,55,"Keep current date",C+"back",g.PAPER,"",17)
 g.button(598,390,309,55,"Meet "+("Today" if f.day==g.s.day else "Tomorrow")+" at 4 pm",C+"book",g.GOLD,"planner",18)

static func booked(g,f):
 var a=Book.active(g.s)
 var today=a.day==g.s.day
 var missed=a.day<g.s.day or (today and g.s.time>Book.LAST)
 var wait=today and g.s.time<Book.START
 g.card(g.rect(382,177,525,195),WINE,18,3)
 g.txt("WHITE SAND BEACH",406,208,16,BLUSH)
 g.txt("Day %d  ·  16:00 – 18:30"%a.day,406,251,25,g.WHITE,0,460)
 g.txt("White Beach   ·   30 min   ·   Free",406,290,17,BLUSH)
 var hint="Ready! Follow Coast Avenue to the beach."
 if missed:hint="Missed the date. Pick another day."
 elif not today:hint="See you tomorrow! Enjoy your day."
 elif wait:hint="Wait until 4 pm or come back later."
 g.txt(hint,406,342,17,g.GOLD,0,478)
 heart(g,855,213,17,ROSE)
 g.button(382,390,133,55,"Cancel date",C+"end",g.PAPER,"",17)
 if missed:
  g.button(527,390,380,55,"Reschedule",C+"move",g.GOLD,"planner",18)
  return
 g.button(527,390,118,55,"Change",C+"move",g.MINT,"",17)
 if wait:g.button(658,390,249,55,"Wait until 16:00",C+"wait",g.GOLD,"sun",18)
 elif today:g.button(658,390,249,55,"Start date" if f.at_beach(g) else "White Beach",C+"go",g.GOLD,"compass",18)
 else:g.button(658,390,249,55,"See you tomorrow",C+"done",g.GOLD,"",18)

static func photograph(g,f,index,title,day):
 var blue=index==1
 var ink=g.WHITE if blue else WINE
 g.card(g.rect(18,68,348,378),FRAME[index],9,5)
 f.stage.draw(g,30,80,324,312)
 if blue:
  for i in 18:
   for x in [21,357]:g.card(g.rect(x,83+17*i,6,10),PEACH,2,0)
 elif index==2:
  for x in [37,334]:
   heart(g,x,92,13,WINE)
   heart(g,x+9,101,8,ROSE)
 g.txt(title,41,418,20,ink,0,202)
 g.txt("Day %d"%day,341,418,16,ink,2,95)

static func camera(g,f):
 g.txt("Pick a frame",385,193,19,WINE)
 g.txt(g.Life.Daily.name_of(g.s)+"  &  "+g.Life.PEOPLE[f.who],902,193,17,g.SLATE,2,249)
 for i in 3:
  var x=382+i*178
  var box=g.rect(x,219,169,111)
  var selected=f.finish_frame==i
  g.card(box,FRAME[i],15,2,g.GOLD if selected else null,3)
  heart(g,x+84,251,16,ROSE if i!=1 else g.GOLD)
  g.txt(STYLES[i],x+84,301,17,g.WHITE if i==1 else WINE,1)
  g.hit(box,C+"frame:"+str(i))
 var first=Book.memory(g.s,f.who).is_empty()
 g.txt("Your first photo stays in the album." if first else "Your original photo stays in the album.",644,358,16,g.SLATE,1,505)
 g.button(382,390,188,55,"Switch activity",C+"back",g.PAPER,"",17)
 g.button(582,390,325,55,"Take photo  ·  30 min",C+"snap",g.GOLD,"",18)

static func confirm(g,f,name):
 var dating=Book.active(g.s).step=="dating"
 g.card(g.rect(382,178,525,195),PEACH,16,2)
 g.txt("Go back to being friends with "+name+" again?" if dating else "Cancel the date and stay friends?",645,232,21,WINE,1,501)
 g.txt("Keep your bond, keepsakes and photos.",645,284,17,g.SLATE,1,493)
 g.txt("You can share your feelings again tomorrow.",645,325,17,g.SLATE,1,493)
 g.button(382,390,243,55,"Go back",C+"back",g.MINT,"",18)
 g.button(638,390,269,55,"Stay friends",C+"confirm",g.GOLD,"",18)

static func relationship(g,f,name):
 var dating=f.mode=="dating"
 g.card(g.rect(382,178,525,195),WINE if dating else PEACH,16,2)
 heart(g,644,220,21,ROSE if dating else g.GOLD)
 var title=g.Life.Daily.name_of(g.s)+"   &   "+name if dating else "With "+name+" · Still friends"
 g.txt(title,644,276,23,g.WHITE if dating else WINE,1,495)
 var message="You can still go out, talk and revisit old stories."
 if dating:message="Plan home life together in My Life." if Book.household(g.s)!="" else "You're officially dating!"
 elif f.slow:message="Spend more time together. Your bond won't drop today."
 elif f.mode=="busy":message="You're dating someone else. You can still go out as friends."
 g.txt(message,644,328,17,BLUSH if dating else g.SLATE,1,493)
 var can_end=dating and Book.household(g.s)==""
 if can_end:g.button(382,390,210,55,"Back to friends",C+"end",g.PAPER,"",17)
 g.button(606 if can_end else 382,390,301 if can_end else 525,55,"Back to town" if f.origin=="screen/coast" else "Back",C+"done",g.GOLD,"",18)

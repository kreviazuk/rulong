extends RefCounted

const Book=preload("res://scripts/features/friend_story_book.gd")
const UI=preload("res://scripts/features/friend_plans_ui.gd")
const Art=preload("res://scripts/features/friend_keepsakes.gd")
const FACES=preload("res://assets/coast/friend_portraits.png")
const MATS=[Color("d8efe8"),Color("ffe3c2"),Color("deebfd"),Color("f7dfeb")]
const C="screen/friend_stories/"
const PLUM=Color("604261")
const PINK=Color("ffd9cb")
const PAPER=Color("fff2d6")

static func menu(g,cmd,unread):
 var box=g.rect(612,0,248,113)
 g.card(box,PLUM,19,4)
 g.txt("Neighbor mail",631,22,15,PINK)
 g.txt("Friends' Stories",631,51,21,g.WHITE,0,150)
 var label="Go out twice to unlock a story"
 for id in Book.Friends.read(g.s).get("records",{}):
  var state=Book.phase(g.s,int(id))
  if unread and Book.unread(g.s,int(id)):
   label=g.Life.PEOPLE[int(id)]+(" has news" if state=="update" else " wants your advice")
   break
  if state!="locked":label="Read letters and browse keepsakes"
 g.txt(label,631,86,16,g.GOLD,0,213)
 Art.letter(g,811,43,.67,unread)
 g.hit(box,cmd)

static func portrait(g,id,x,y,size):
 var index=id-1 if id<16 else id-2
 if id==0:index=19
 var tile=FACES.get_width()/5
 var region=Rect2(index%5*tile,index/5*tile,tile,tile)
 g.ui.draw_texture_rect_region(FACES,g.rect(x,y,size,size),region)

static func directory(g):
 var active=[]
 var others=[]
 var total=0
 var states={}
 for id in Book.Lines.STORIES:
  states[id]=Book.phase(g.s,id)
  if states[id]=="kept":total+=1
  if states[id]=="locked":others.append(id)
  else:active.append(id)
 var ids=active+others
 g.panel(926,466,"Friends' Stories","envelope")
 g.txt("Tap to invite. After two outings and 6 bond, expect mail the next day.",842,34,17,g.TEAL,2,531)
 for i in ids.size():
  var id=ids[i]
  var state=states[id]
  var locked=state=="locked"
  var unread=Book.unread(g.s,id)
  var r=Book.record(g.s,id)
  var x=19+i%5*179
  var y=68+i/5*96
  var box=g.rect(x,y,171,88)
  var bg=PLUM if unread else (g.PAPER if locked else PAPER)
  g.card(box,bg,15,2)
  var name=g.Life.PEOPLE[id]
  if locked:
   var visits=int(Book.Friends.record(g.s,id).get("visits",0))
   var points=g.sim.greet(id)
   g.card(g.rect(x+7,y+7,70,74),MATS[(id-1)%4],12,0)
   portrait(g,id,x+7,y+11,70)
   g.txt(name,x+84,y+20,19,g.INK,0,81)
   g.txt("Bond  %d"%points,x+84,y+44,15,g.SLATE,0,81)
   var progress="Mail tomorrow" if visits>=2 and points>=6 else "Outings  %d/2"%mini(2,visits)
   g.txt(progress,x+84,y+67,15,g.TEAL,0,81)
   g.hit(box,C+"who:"+str(id))
   continue
  var title=Book.Lines.get_story(id).title
  var caption=""
  if state=="kept":
   var path=Book.Lines.get_story(id).paths[int(r.choice)]
   Art.draw(g,id,r.choice,x+36,y+44,.51)
   caption=path.token[1]
  else:
   Art.letter(g,x+35,y+44,.51,unread)
   if state=="waiting":caption="Reply on day %d"%int(r.day+2)
   elif state=="update":caption="Follow-up" if unread else "Meet"
   else:caption="New mail" if unread else "Reply due"
  g.txt(name,x+71,y+19,19,g.WHITE if unread else g.INK,0,93)
  g.txt(title,x+71,y+43,15,PINK if unread else g.SLATE,0,93)
  g.txt(caption,x+71,y+67,15,g.GOLD if unread else g.TEAL,0,93)
  g.hit(box,C+"who:"+str(id))
 g.card(g.rect(735,356,171,88),g.NAVY,16,2)
 portrait(g,0,739,367,68)
 g.txt("My keepsakes",855,381,16,g.MINT,1)
 g.txt("%d / %d"%[total,ids.size()],855,415,21,g.GOLD,1)

static func draw(g,f):
 if not f.guests.is_empty():
  g.panel(508,316,g.Life.ZH[g.room]+"   ·   Who first?","chat")
  for i in f.guests.size():
   var id=f.guests[i]
   var label=g.Life.PEOPLE[id]+"   ·   "+Book.Lines.get_story(id).title
   g.button(20,72+i*78,468,63,label,C+"who:"+str(id),g.GOLD if Book.unread(g.s,id) else g.PAPER,"envelope",19)
  return
 if not f.who:
  directory(g)
  return
 var state=Book.phase(g.s,f.who)
 var name=g.Life.PEOPLE[f.who]
 g.panel(926,466,name+"   ·   "+f.story.title,"envelope")
 g.txt("Bond  %d"%g.sim.greet(f.who),537,34,17,g.TEAL,2,102)
 g.button(556,12,163,46,"Friends' Stories",C+"list",g.PAPER,"book",17)
 g.button(733,12,110,46,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
 g.card(g.rect(18,68,348,378),g.PAPER,17,2)
 f.stage.draw(g,25,75,334,321)
 var place=f.story.place
 g.txt(g.Life.EN[place],192,420,17,g.INK,1,316)
 if state=="ready":
  choose(g,f)
  return
 var r=Book.record(g.s,f.who)
 var path=f.story.paths[int(r.choice)]
 if state=="waiting" or f.history:
  speech(g,f,f.story.ask,68,"ask")
  speech(g,f,path.say,172,"say",true)
  speech(g,f,path.reply,276,"reply")
  if state=="waiting":
   g.txt("Day %d. Check in with %s"%[int(r.day+2),name],386,418,17,g.TEAL,0,312)
   g.button(709,389,198,56,"Keep letter",C+"done",g.GOLD,"envelope",18)
  else:
   g.button(382,390,199,55,"Back to story",C+"history",g.GOLD,"envelope",18)
   g.txt("Day %d  ·  Reply to %s"%[r.day,name],895,418,17,g.TEAL,2,305)
  return
 speech(g,f,path.after,68,"after")
 g.button(382,390,199,55,"Review the chat",C+"history",g.PAPER,"book",17)
 var here=g.room==place
 if state=="update":
  g.card(g.rect(382,178,525,196),PAPER,17,2)
  Art.letter(g,467,275,1.25,true)
  g.txt(name+" left you a keepsake",561,225,21,PLUM,0,325)
  g.txt("Meet at "+g.Life.ZH[place]+" ·   10 min",561,276,18,g.INK,0,326)
  g.txt("Free  ·  Any day before 11 PM",561,320,16,g.SLATE,0,326)
  if here:g.button(596,390,311,55,"Meet and collect",C+"keep",g.GOLD,"chat",18)
  else:g.button(596,390,311,55,"Meet "+name+" at "+g.Life.EN[place],C+"go",g.GOLD,"compass",18)
 else:
  g.card(g.rect(382,178,525,196),PLUM,17,2)
  g.card(g.rect(395,191,168,170),PAPER,13,0)
  Art.draw(g,f.who,r.choice,479,276,1.53)
  g.txt("Day %d   ·   Gift from %s"%[r.kept,name],587,221,16,PINK,0,297)
  g.txt(path.token[0],587,275,23,g.WHITE,0,239)
  if f.cn and path.token[1]!=path.token[0]:g.txt(path.token[1],587,322,19,g.GOLD,0,229)
  g.button(836,250,53,53,"",C+"token",g.GOLD,"sound")
  g.button(593,390,154,55,"Keep it",C+"done",g.MINT,"envelope",16)
  g.button(759,390,148,55,g.venues.first_date.label(g,f.who),C+"date",g.GOLD,"",17)

static func speech(g,f,pair,y,cmd,mine=false,prefix=C):
 g.card(g.rect(382,y,525,96),g.PAPER if mine else g.NAVY,16,2)
 UI.sentence(g,pair[0],615,y+(34 if f.cn else 48),436,18,g.INK if mine else g.WHITE)
 if f.cn:g.txt(pair[1],615,y+77,16,g.SLATE if mine else g.MINT,1,436)
 g.button(844,y+24,49,48,"",prefix+cmd,g.MINT if mine else g.GOLD,"sound")

static func answer_rows(g,f,lines,prefix):
 for i in 2:
  var y=175+i*105
  var selected=f.preview==i
  var box=g.rect(382,y,525,94)
  var line=lines[i]
  g.card(box,g.MINT if selected else g.PAPER,15,2,g.TEAL if selected else null,2)
  g.card(g.rect(395,y+29,36,36),g.TEAL if selected else g.PALE,18,0)
  g.txt(["A","B"][i],413,y+46,18,g.WHITE if selected else PLUM,1)
  UI.sentence(g,line[0],645,y+(33 if f.cn else 47),401,18,g.INK)
  if f.cn:g.txt(line[1],645,y+74,16,g.TEAL,1,401)
  g.pic("sound",875,y+47,28)
  g.hit(box,prefix+"preview:"+str(i))

static func choose(g,f):
 speech(g,f,f.story.ask,68,"ask")
 answer_rows(g,f,[f.story.paths[0].say,f.story.paths[1].say],C)
 var ready=f.preview>=0
 g.txt("Your reply shapes the story" if ready else "Tap to listen before you reply",385,417,16,g.SLATE,0,299)
 g.button(694,390,213,55,("Send reply  "+["A","B"][f.preview]) if ready else "Choose a line",C+"send" if ready else "",g.GOLD if ready else g.PALE,"envelope",18)

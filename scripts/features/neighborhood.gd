extends RefCounted

const Book=preload("res://scripts/features/neighborhood_book.gd")
const PAGE="screen/neighborhood"
const C=PAGE+"/"
const Cards=preload("res://scripts/features/friend_story_ui.gd")
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const JADE=Color("174f55")
const CORAL=Color("a54942")
var stage=preload("res://scripts/features/neighborhood_stage.gd").new()
var reason=""
var mode=""
var who=0
var action=""
var inside=false
var child=0

static func valid(s):return Book.valid(s)
static func child_age(s):return Book.child_age(s)

func register(v):
 v.neighborhood=self
 v.add_screen("neighborhood",draw,close,command)

func open(g):
 if not g.sim.is_solo() or g.page!=g.venues.daily.PAGE:return
 inside=false
 show(g,"list")

func at_home(g):
 if not g.sim.is_solo() or not g.sim.housed() or g.venues.coast.mode!="home":return
 who=Book.guest(g.s)
 if who<0:return
 inside=true
 show(g,"person")

func close(g):
 if mode in ["confirm","done"]:
  show(g,"person")
  return
 if mode=="person" and not inside:
  show(g,"list")
  return
 stage.release()
 mode=""
 if inside:g.venues.coast.home.cancel(g)
 else:g.venues.daily.resume(g)

func show(g,state):
 mode=state
 reason=""
 if mode=="list":stage.release()
 else:
  if mode=="person":action=""
  stage.show_pair(g,who,action,mode=="done")
 g.display(PAGE)

func tick(g,dt):
 if g.page==PAGE:stage.tick(g,dt)

func choices(s):
 var opts=["visit","invite"]
 var f=Book.family(s)
 if f.get("who")==who:
  opts=["talk","share",Book.milestone(s)]
  if f.step!="married":opts.append("apart")
 else:
  if Book.visitor(s)==who:opts=["talk","bye"]
  if Book.partner(s)==who:opts.append("live")
 return opts

func command(g,op):
 if not g.sim.is_solo() or g.page!=PAGE:return
 if op=="back":
  close(g)
  return
 if mode=="list" and op.begins_with("who:"):
  var token=op.substr(4)
  if not token.is_valid_int() or int(token) not in Book.Date.ADULTS:return
  who=int(token)
  show(g,"person")
  return
 if mode=="person" and op in choices(g.s):
  reason=Book.blocked(g.sim,who,op)
  if reason!="":return
  action=op
  child=0
  show(g,"confirm")
  return
 if op=="home" and mode in ["done","person"] and Book.guest(g.s)==who and g.sim.housed():
  stage.release()
  mode=""
  var coast=g.venues.coast
  if coast.mode=="home":coast.home.cancel(g)
  else:coast.enter_home(g)
  return
 if mode not in ["confirm","done"]:return
 if op=="listen":
  g.speak(Book.ACTIVITIES[action][4 if mode=="done" else 2])
  return
 if mode!="confirm":return
 if action=="baby" and op in ["name:0","name:1","name:2","name:3"]:
  child=int(op.right(1))
 elif op=="yes" and action in choices(g.s):
  if not Book.finish(g.sim,who,action,Book.CHILDREN[child]):return
  g.venues.update_clock(g)
  show(g,"done")

func directory(g):
 g.panel(926,466,"Family & Friends","chat")
 g.txt(g.sim.time_label()+"   ·   Pick a neighbor to see their plans or visit.",839,34,17,g.TEAL,2,490)
 var n=g.venues.people.neighbors
 var partner=Book.partner(g.s)
 for i in Book.Date.ADULTS.size():
  var id=Book.Date.ADULTS[i]
  var x=19+i%5*179
  var y=68+i/5*96
  var box=g.rect(x,y,171,88)
  var special=id==partner or id==Book.visitor(g.s)
  g.card(box,Cards.PAPER if special else g.PAPER,15,2,g.GOLD if special else null,2)
  g.card(g.rect(x+7,y+7,65,74),Cards.MATS[i%4],12,0)
  Cards.portrait(g,id,x+7,y+13,65)
  g.txt(g.Life.PEOPLE[id],x+80,y+20,18,g.INK,0,85)
  var location=n.place(g,id)
  g.txt(g.Life.ZH[g.Life.KEY.find(location)],x+80,y+45,15,g.SLATE,0,85)
  var label=n.activity(g,id)
  if id==partner:label=Book.Date.relationship(g.s)
  g.txt(label,x+80,y+68,15,CORAL if special else g.TEAL,0,84)
  g.hit(box,C+"who:"+str(id))
 g.button(735,356,171,87,"My Life",C+"back",g.MINT,"house",17)

func overview(g):
 var s=g.s
 var f=Book.family(s)
 var n=g.venues.people.neighbors
 var title=g.Life.ZH[g.Life.KEY.find(n.place(g,who))]+"   ·   "+n.activity(g,who)
 g.card(g.rect(383,68,524,132),JADE,17,2)
 g.txt(title,402,94,20,g.WHITE,0,485)
 var other=Clock.Residents.peer(s,who) if Clock.Residents.active(s) else Clock.partner(s.day,who)
 var status="15:00   "+Clock.friendship(s,who)
 if other>0:status+="   ·   "+g.Life.PEOPLE[other]
 if Book.visitor(s)>0 and Book.visitor(s) in [other,who]:status="A friend is visiting today."
 if Book.villa_visitor(s)==who:status="Visiting your new home by the sea"
 g.txt(status,402,135,17,g.MINT,0,480)
 var hint="Home at "+n.Night.clock(Clock.home_time(who))
 if f.get("who")==who:
  hint="Moved in on Day %d"%f.since
  if not f.wedding:hint+="   ·   Home at 19:00"
  if f.wedding:hint+="   ·   Married Day %d"%f.wedding
  if f.due:hint+="   ·   "+("Baby due Day %d"%f.due if not f.born else f.name+"  Age %d   Bond %d"%[Book.child_age(s),Book.child_bond(s)])
  if f.born and not Book.child_at_home(s):hint+="  ·  Home weekends"
 elif Book.visitor(s)==who:hint="Visiting until "+n.Night.clock(Book.data(s).until)
 g.txt(hint,402,173,16,g.GOLD,0,484)
 var opts=choices(s)
 var home=Book.guest(s)==who and g.sim.housed()
 g.txt(reason if reason!="" else "Pick an activity to hear a line. Confirm to start.",386,224,16,CORAL if reason!="" else g.SLATE,0,521)
 for j in opts.size():
  var op=opts[j]
  var row=Book.ACTIVITIES[op]
  var ready=Book.blocked(g.sim,who,op)==""
  var x=383+267*(j%2)
  var y=247+67*(j/2)
  g.button(x,y,257,56,row[0]+"  ·  %d min"%row[1],C+op,(g.GOLD if j>1 else g.MINT) if ready else g.PALE,"",17)
 if home:g.button(383,390,252,55,"Go home",C+"home",g.GOLD,"house",17)
 g.button(650 if home else 383,390,257 if home else 524,55,"Stay home" if inside else "Other neighbors",C+"back",g.PAPER,"",17)

func dialogue(g):
 var done=mode=="done"
 var row=Book.ACTIVITIES[action]
 var line=4 if done else 2
 g.card(g.rect(383,68,524,132),JADE,17,2)
 g.txt(row[line],403,107,20,g.WHITE,0,422)
 g.txt(row[line+1],403,158,17,g.MINT,0,425)
 g.button(838,100,54,61,"",C+"listen",g.GOLD,"sound")
 var text="%d min    ·    Feeling happier"%row[1] if done else "Ready for "+row[0]+"? This takes %d min."%row[1]
 if done and action=="invite":text="Your guest is here for three hours. Go say hello!"
 if done and action=="baby":text="On Day %d, welcome %s."%[Book.family(g.s).due,Book.family(g.s).name]
 if done and action=="birth":text="Welcome, "+Book.family(g.s).name+"! Growth  ·  "+Book.Years.NAMES[Book.Years.choice(g.s)]
 g.txt(text,386,240,18,g.INK,0,514)
 if action=="baby" and not done:
  for i in Book.CHILDREN.size():
   g.button(383+i*133,286,124,59,Book.CHILDREN[i],C+"name:"+str(i),g.GOLD if child==i else g.PAPER,"",17)
 else:
  var note="Saved to today's diary." if done else "Listen to your line first."
  if not done and action=="wed":note="Marriage is for life. Having children is your choice."
  if not done and action=="share":note="Use a meal kit to fill up and practice cooking."
  if not done and action=="apart":note="Live apart and end your engagement. Keep dating and keep your photos."
  g.txt(note,386,297,17,g.SLATE,0,508)
 var home=done and Book.guest(g.s)==who and g.sim.housed()
 if done and not home:
  g.button(383,390,524,55,"Save memory",C+"back",g.GOLD)
  return
 g.button(383,390,198,55,"Keep talking" if done else "Maybe later",C+"back",g.PAPER)
 g.button(593,390,314,55,"Go home" if home else "Confirm · "+row[0],C+("home" if home else "yes"),g.GOLD)

func draw(g):
 if mode=="list":
  directory(g)
  return
 var label="Neighbor Life" if action=="" else Book.ACTIVITIES[action][0]
 if action=="" and who==Book.partner(g.s):label=Book.Date.relationship(g.s)
 g.panel(926,466,g.Life.PEOPLE[who]+"    ·    "+label,"chat")
 g.txt("Day %d    %s    ·    Bond %d"%[g.s.day,g.sim.time_label(),g.sim.greet(who)],834,34,17,g.TEAL,2,372)
 g.card(g.rect(18,68,348,378),g.PAPER,17,2)
 stage.draw(g,25,75,334,321)
 var caption=Book.Daily.name_of(g.s)+"   &   "+g.Life.PEOPLE[who]
 if stage.child_actor!=null and stage.child_actor.body.visible:caption+="   &   "+Book.family(g.s).name
 g.txt(caption,192,421,19,JADE,1,310)
 if mode=="person":overview(g)
 else:dialogue(g)

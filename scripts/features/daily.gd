extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
const Events=preload("res://scripts/features/daily_events.gd")
const Skills=preload("res://scripts/features/daily_skills.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const UI=preload("res://scripts/features/daily_ui.gd")
const PAGE="screen/daily"
const C=PAGE+"/"
var from_home=false
var mode=""
var selected=0
var message=""
var task=0
var step=0
var order=[]
var draft={}
var names=[]
var album=-1

func register(v):
 v.daily=self
 v.add_screen("daily",draw,back,command)

func menu(g,cmd):
 var y=124 if g.venues.first_date.candidates(g).is_empty() else 248
 var box=g.rect(612,y,248,113)
 g.card(box,Color("24566a"),19,4)
 var news_line=g.Life.Lights.Street.notice(g.s)
 var route=g.Life.Lights.Walk.route(g.s)
 if not route.is_empty() or g.s.extensions.get("lights",{}).get("build",{}).get("owned",false):
  g.pic("house",645,y+27,34)
  g.txt("My Life"+("  ·  "+news_line if news_line!="" else ""),749,y+26,19,g.WHITE,1,186)
  g.hit(g.rect(612,y,248,52),cmd)
  if route.is_empty():
   var news=g.Life.Lights.Hearth.Visits.notice(g.s)
   g.button(619,y+55,234,50,"Home  ·  "+news if news!="" else "Home Life",g.venues.coast.CMD+"hearth_fast",g.GOLD,"",17)
   return
  var dest=g.venues.coast.guide.NAMES[int(route.site)]
  g.button(619,y+55,234,50,"Resume with "+g.Life.PEOPLE[int(route.who)]+"  ·  "+dest,g.venues.coast.CMD+"walk_continue",g.GOLD,"",17)
  return
 g.txt(Book.name_of(g.s)+"   /   "+Book.mood(g.s),631,y+22,15,g.MINT,0,169)
 g.txt("My Life",631,y+51,22,g.WHITE)
 var invite=g.venues.picnic.summary(g)
 if invite=="" and news_line!="":invite="Life Stories  ·  "+news_line
 var stroll=g.Life.Lights.Walk
 var mail=stroll.read(g.s)
 if invite=="" and g.Life.Lights.Residents.active(g.s) and g.s.day not in [int(mail.get("passed",0)),int(mail.get("today",0))]:
  invite=g.Life.PEOPLE[stroll.invitation(g.s)[0]]+" invited you for a walk"
 g.txt(invite if invite!="" else "Needs · Skills · Family · Hobbies",631,y+86,16,g.GOLD if invite!="" else g.CREAM,0,211)
 g.pic("house",811,y+46,44)
 if Book.read(g.s).get("response",0)!=g.s.day:g.ui.draw_circle(g.origin+Vector2(835,y+22),6.,g.CORAL)
 g.hit(box,cmd)

func open(g):
 var c=g.venues.coast
 if not g.sim.is_solo() or g.page!=c.PAGE or c.mode not in ["walk","home"]:return
 from_home=c.mode=="home"
 resume(g)

func resume(g):
 show(g,"home")

func show(g,what):
 mode=what
 message=""
 g.display(PAGE)

func back(g):
 if mode=="practice":
  show(g,"skills")
  return
 if mode=="confirm":
  show(g,"legacy")
  return
 if mode!="home":
  resume(g)
  return
 var c=g.venues.coast
 if c.mode=="home":c.home.cancel(g)
 else:c.show(g,"walk")

func select_profile(g):
 var a=Book.read(g.s)
 draft={"name":Book.name_of(g.s),"nature":int(a.get("nature",0)),"wish":int(a.get("wish",0))}
 names=Book.NAMES.duplicate()
 if draft.name not in names:names.append(draft.name)
 show(g,"profile")

func choose(g,op,id):
 if op=="wardrobe":
  g.venues.wardrobe.open(g)
 elif op in ["prev","next"]:
  draft.name=names[posmod(names.find(draft.name)+(1 if op=="next" else -1),names.size())]
 elif op=="nature" and id in range(Book.TRAITS.size()):draft.nature=id
 elif op=="wish" and id in range(Book.DREAMS.size()):draft.wish=id
 elif op=="save":
  Book.state(g.sim).merge(draft,true)
  g.sim.save()
  resume(g)
  message="Profile updated"

func start_practice(g,job):
 var error=Skills.available(g.sim,selected,job)
 if error!="":
  message=error
  return
 task=2 if job else posmod(int(g.s.day)+Book.points(g.s,Book.SKILLS[selected]),2)
 order=[1,2,3]
 order.shuffle()
 if order==[1,2,3]:order=[2,3,1]
 step=0
 show(g,"practice")

func practice(g,op,id):
 var lines=Skills.PROJECTS[selected][task]
 if op=="tip":
  g.speak(lines[step+1])
  message=Skills.WORDS[selected][task]
  return
 if op!="do" or id not in order:return
 if id!=step+1:
  message="Check the order or tap Hear hint."
  return
 step+=1
 message=""
 if step<3:return
 var outcome=Skills.finish(g.sim,selected,task)
 show(g,"skills")
 message=outcome

func command(g,op):
 if not g.sim.is_solo():return
 if op=="back":
  back(g)
  return
 var parts=op.split(":")
 var id=-1
 if parts.size()==2 and parts[1].is_valid_int():
  op=parts[0]
  id=int(parts[1])
 match mode:
  "home":
   match op:
    "lights":g.venues.lights.open(g)
    "people":g.venues.neighborhood.open(g)
    "hobbies":g.venues.pastimes.open(g)
    "profile":select_profile(g)
    "legacy":
     album=Book.read(g.s).get("archive",[]).size()-1
     show(g,"legacy")
    "picnic":g.venues.picnic.open(g)
    "event":
     if Events.today(g.s)[0]==Events.BIRTHDAY_PICNIC and not g.Life.Picnic.current(g.s).is_empty():g.venues.picnic.open(g)
     else:show(g,"event")
    "skills":
     selected=0
     show(g,"skills")
    "need":
     if id in range(Book.NEEDS.size()):
      selected=id
      show(g,"care")
    "claim":
     if Book.claim(g.sim):message="Wish granted! +30 XP"
  "profile":choose(g,op,id)
  "care":
   if op=="act":
    var result=Events.care(g.sim,selected)
    if result=="":
     resume(g)
     message=Book.LABELS[selected]+"Restored to "+str(Book.value(g.s,Book.NEEDS[selected]))
    else:message=result
  "event":
   if op=="listen":g.speak(Events.ROWS[Events.today(g.s)[0]][1])
   if op in ["yes","no"]:message=Events.respond(g.sim,op=="yes")
  "skills":
   if op=="pick" and id in range(Book.SKILLS.size()):
    selected=id
    message=""
   elif op in ["practice","gig"]:start_practice(g,op=="gig")
  "practice":practice(g,op,id)
  "legacy":
   var total=Book.read(g.s).get("archive",[]).size()
   if total>0 and op in ["prev","next"]:album=posmod(album+(1 if op=="next" else -1),total)
   if op=="pass" and Legacy.blocked(g.s)=="":show(g,"confirm")
  "confirm":
   if op=="inherit":
    if not Legacy.inherit_home(g.sim):
     message="Can't pass on yet. Check your save and family status."
     return
    var coast=g.venues.coast
    if not from_home:g.venues.dawn.refresh(g,coast)
    g.venues.wardrobe.apply_coast(g,coast.home.stage if from_home else coast.stage)
    resume(g)
    message=Book.name_of(g.s)+" starts a new life."

func draw(g):
 UI.draw(g,self)

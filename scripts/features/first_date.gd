extends RefCounted

const Book=preload("res://scripts/features/first_date_book.gd")
const UI=preload("res://scripts/features/first_date_ui.gd")
const PAGE="screen/first_date"
const SAY=[
 ["I like you. Want to go on a date with me?","Date"],
 ["I'm glad we're friends. Let's keep it that way.","Glad · friends · way"]]
const TOGETHER=[
 ["I loved our date. Do you want to be a couple?","Loved · date · couple"],
 ["I really value you, and I'd rather stay friends.","Really · value · friends"]]
const YES=["Yes, I'd love that! You just made my whole week.","Yes · love · week"]
const FRIENDS=["Thank you for telling me. I'm glad we're friends.","Telling · glad · friends"]
const SLOW=["Can we take things slowly? I'd like to know you better first.","Things · slowly · first"]
const ASK=["I love spending time with you. What's on your mind?","Love · spending · mind"]
const CHANGE=["I'd like us to go back to being friends.","Back · being · friends"]
const CANCEL=["Can we call off our date and stay friends?","Call · off · friends"]
var shore=preload("res://scripts/features/first_date_stage.gd").new()
var street=preload("res://scripts/features/coast_neighbor_portrait.gd").new()
var stage
var origin=""
var mode=""
var who=0
var preview=-1
var activity=-1
var finish_frame=0
var day=0
var cn=true
var slow=false
var after=0.

func register(v):
 v.first_date=self
 v.add_screen("first_date",draw,close,command)

func candidates(g):
 var ids=[]
 for key in g.s.extensions.get(Book.Stories.KEY,{}):
  if Book.phase(g.s,int(key))!="locked":ids.append(int(key))
 return ids

func label(g,id):
 match Book.phase(g.s,id):
  "dating":return Book.relationship(g.s)
  "accepted","booked":return "White Beach date"
  "decide":return "After the date"
  "friends","busy":return "Good friends" if Book.memory(g.s,id).is_empty() else "Date photo"
 return "Share feelings"

func menu(g,cmd):
 var ids=candidates(g)
 if ids.is_empty():return
 UI.menu(g,cmd,int(Book.active(g.s).get("who",0)))

func calendar_item(g):
 var a=Book.active(g.s)
 if a.get("step")!="booked" or a.day<g.s.day:return {}
 return {"kind":"first_date","stage":"booked","sender":g.Life.PEOPLE[int(a.who)],"subject":"White Beach date",
         "venue":"beach","day":int(a.day),"due":int(a.day),"seen":true,"when":"16:00–18:30",
         "en":"Let's meet at White Sand Beach for our date."}

func open(g,id=0):
 if g.page==PAGE or not g.sim.is_solo():return
 if id==0:
  var ids=candidates(g)
  if ids.is_empty():return
  id=int(Book.active(g.s).get("who",ids[0] if ids.size()==1 else 0))
 elif Book.phase(g.s,id)=="locked":return
 origin=g.page
 if origin=="screen/friend_stories":g.venues.friend_stories.stage.release()
 elif origin=="screen/neighbors":g.venues.people.neighbors.stage.release()
 cn=g.s.cn
 slow=false
 who=id
 resume(g)

func resume(g):
 var state=Book.phase(g.s,who)
 if who==0:show(g,"list")
 elif state=="locked":leave(g)
 else:show(g,state)

func show(g,next):
 mode=next
 preview=-1
 if mode in ["accepted","reschedule"]:
  day=int(g.s.day)+int(g.s.time>Book.LAST)
  if mode=="reschedule" and Book.active(g.s).day==day:day=int(g.s.day)+1
 if mode=="list":release()
 else:
  var beach=mode in ["beach","photo","decide","dating","memory"]
  var current=shore if beach else street
  if stage!=current:release()
  stage=current
  var place="beach" if beach else g.Life.KEY[Book.Stories.Lines.get_story(who).place]
  stage.compose(g,place,who,"",mode in ["photo","decide","dating","memory"])
  if mode in ["decide","memory"]:stage.tick(g,.35)
 g.display(PAGE)

func release():
 if stage!=null:stage.release()
 stage=null

func tick(g,dt):
 if g.page==PAGE and stage!=null and mode not in ["decide","memory"]:stage.tick(g,dt)

func leave(g):
 release()
 mode=""
 if origin=="screen/friend_stories":
  var stories=g.venues.friend_stories
  stories.show(g,stories.who)
 elif origin=="screen/neighbors":g.venues.people.neighbors.show(g,"profile")
 else:g.display(origin)

func close(g):
 if mode=="photo":
  var choice=activity
  show(g,"beach")
  preview=choice
 elif mode in ["end","reschedule","memory"]:resume(g)
 else:leave(g)

func at_beach(g):
 var c=g.venues.coast
 return g.room<0 and c.active and c.stage!=null and c.point.distance_squared_to(c.stage.district.BEACH)<=16.

func near(g):
 var a=Book.active(g.s)
 return a.get("step")=="booked" and a.day==g.s.day and at_beach(g)

func travel(g):
 var reason=Book.blocked(g.s,who)
 if reason!="":
  g.notice(reason)
  return
 release()
 mode=""
 var c=g.venues.coast
 if g.room>=0:g.leave_room()
 if not c.active:c.open(g)
 c.guide.clear()
 c.show(g,"walk")
 if at_beach(g):meet(g)
 else:c.guide.start(g,c,c.guide.BEACH,false,"first_date")

# Only the player's date route auto-opens the scene. A free walk or a
# regular map route to the beach leaves the decision on the walk HUD.
func meet(g):
 var c=g.venues.coast
 if g.page!=c.PAGE or not near(g):return
 c.guide.clear()
 origin=c.PAGE
 who=int(Book.active(g.s).who)
 cn=g.s.cn
 if Book.blocked(g.s,who)!="":
  show(g,"booked")
  return
 show(g,"beach")
 g.speak(lines().ask[0])

func lines():return Book.Lines.get_date(who)

func answers():
 match mode:
  "ready":return SAY
  "beach":return [lines().paths[0].say,lines().paths[1].say]
  "decide":return TOGETHER
 return []

func primary(g):
 match mode:
  "ready":return ASK
  "accepted","reschedule","booked":return lines().yes
  "beach":return lines().ask
  "photo":return lines().paths[activity].reply
  "decide":return lines().paths[int(Book.active(g.s).choice)].reply
  "dating":return YES
  "memory":return lines().paths[int(Book.memory(g.s,who).choice)].reply
  "end":return CHANGE if Book.phase(g.s,who)=="dating" else CANCEL
 return SLOW if slow else FRIENDS

func send(g):
 if preview<0:return
 var positive=preview==0
 if mode=="ready":
  if not Book.express(g.sim,who,positive):return
  slow=positive and Book.phase(g.s,who)=="friends"
 elif mode=="decide":
  if not Book.decide(g.sim,who,positive):return
 elif mode=="beach":
  if not at_beach(g) or Book.blocked(g.s,who)!="":return
  activity=preview
  finish_frame=0
  after=g.time+.32
  show(g,"photo")
  g.speak(primary(g)[0])
  return
 else:return
 resume(g)
 after=g.time+.32
 g.speak(primary(g)[0])

func command(g,op):
 if not g.sim.is_solo():return
 if mode=="list":
  if not op.begins_with("who:") or not op.substr(4).is_valid_int():return
  var id=int(op.substr(4))
  if id not in candidates(g):return
  who=id
  slow=false
  resume(g)
  return
 var state=Book.phase(g.s,who)
 if state=="locked":return
 if op=="cn":cn=not cn
 elif op=="done":leave(g)
 elif op=="listen":g.speak(primary(g)[0])
 elif op=="back":close(g)
 elif op=="list":
  who=0
  show(g,"list")
 elif op=="memory" and mode in ["ready","dating","friends","busy"] and not Book.memory(g.s,who).is_empty():show(g,"memory")
 elif op=="mine" and mode=="memory":g.speak(lines().paths[int(Book.memory(g.s,who).choice)].say[0])
 elif op=="ask" and mode=="memory":g.speak(lines().ask[0])
 elif op=="end" and mode==state and state in ["booked","accepted","dating"] and Book.household(g.s)=="":show(g,"end")
 elif mode=="end" and op=="confirm":
  if Book.decide(g.sim,who,false):
   slow=false
   resume(g)
   g.speak(primary(g)[0])
 elif mode in ["ready","beach","decide"]:
  if op in ["preview:0","preview:1"]:
   preview=int(op.right(1))
   g.speak(answers()[preview][0])
  elif op=="send":send(g)
 elif mode in ["accepted","reschedule"]:
  if op in ["today","tomorrow"]:
   var target=int(g.s.day)+int(op=="tomorrow")
   if target==g.s.day and g.s.time>Book.LAST:g.notice("Too late today. Pick tomorrow.")
   elif Book.active(g.s).day!=target:
    day=target
    after=0.
  elif op=="book" and g.time>=after and Book.book(g.sim,who,day):
   after=g.time+.32
   show(g,"booked")
 elif mode=="booked":
  if op=="move":
   if g.s.time>Book.LAST and Book.active(g.s).day>g.s.day:g.notice("Tomorrow is the earliest time left.")
   else:
    after=0.
    show(g,"reschedule")
  elif op=="wait" and g.time>=after and Book.wait_until(g.sim,who):
   g.venues.update_clock(g)
   show(g,"booked")
  elif op=="go":travel(g)
 elif mode=="photo":
  if op in ["frame:0","frame:1","frame:2"]:
   finish_frame=int(op.right(1))
   after=0.
  elif op=="snap" and g.time>=after and Book.finish(g.sim,who,activity,at_beach(g),finish_frame):
   g.venues.update_clock(g)
   show(g,"decide")

func draw(g):UI.draw(g,self)

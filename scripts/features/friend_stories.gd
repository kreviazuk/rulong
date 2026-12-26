extends RefCounted

const Book=preload("res://scripts/features/friend_story_book.gd")
const UI=preload("res://scripts/features/friend_story_ui.gd")
const PAGE="screen/friend_stories"
var stage=preload("res://scripts/features/coast_neighbor_portrait.gd").new()
var origin=""
var who=0
var story={}
var preview=-1
var history=false
var cn=true
var walking=-1
var guests=[]
var by_place={}

func register(v):
 v.friend_stories=self
 v.add_screen("friend_stories",draw,close,command)
 v.occurred.connect(arrive)
 for id in Book.Lines.STORIES:
  by_place.get_or_add(Book.Lines.get_story(id).place,[]).append(id)
 for place in by_place:
  v.add_action(v.key_at(place),"friend_story","Catch up with a friend",open_here,here.bind(place))

# Only friends with shared outings can have a letter. The walk HUD calls this
# every frame, so skip the catalog, story text and people with no history.
func has_mail(g):
 for key in Book.Friends.read(g.s).get("records",{}):
  if Book.unread(g.s,int(key)):return true
 return false

func messages(g):
 var rows=[]
 for key in Book.Friends.read(g.s).get("records",{}):
  var id=int(key)
  var state=Book.phase(g.s,id)
  if state not in ["ready","update"]:continue
  var row=Book.Lines.get_story(id)
  var r=Book.record(g.s,id)
  var update=state=="update"
  var item={"kind":"friend_story","who":id,"sender":g.Life.PEOPLE[id],"venue":g.Life.KEY[row.place],
            "stage":state,"seen":not Book.unread(g.s,id),"subject":("Follow-up" if update else "A secret")+"  ·  "+row.title,
            "en":row.paths[int(r.choice)].after[0] if update else row.ask[0],
            "when":g.Life.ZH[row.place] if update else "Friends' letters","day":r.day+2 if update else 0}
  rows.append(item)
 return rows

func here(g,place):
 return g.room==place and by_place.get(place,[]).any(func(id):return Book.phase(g.s,id)=="update")

func open_here(g):
 var ids=by_place.get(g.room,[]).filter(func(id):return Book.phase(g.s,id)=="update")
 if ids.size()==1:open(g,ids[0])
 elif ids.size()>1:
  open(g)
  guests=ids

func open(g,id=0):
 if g.page==PAGE or not g.sim.is_solo():return
 if id!=0 and Book.phase(g.s,id)=="locked":return
 origin=g.page
 if origin=="screen/neighbors":g.venues.people.neighbors.stage.release()
 walking=-1
 cn=g.s.cn
 show(g,id)

func show(g,id):
 guests=[]
 who=id
 history=false
 preview=-1
 if who==0:
  stage.release()
  story={}
 else:
  story=Book.Lines.get_story(who)
  Book.mark_read(g.sim,who)
  stage.compose(g,g.Life.KEY[story.place],who,"",Book.phase(g.s,who)=="kept")
 g.display(PAGE)

func close(g):
 stage.release()
 if origin=="screen/neighbors":g.venues.people.neighbors.show(g,"profile")
 else:g.display(origin)

func tick(g,dt):
 if g.page==PAGE:stage.tick(g,dt)
 if walking>=0 and g.auto_id!=walking:walking=-1

func travel(g):
 if g.room==story.place:return
 if g.sim.late():
  g.notice("Too late. Go tomorrow. Your friend will wait.")
  return
 stage.release()
 if origin=="screen/neighbors":g.venues.people.neighbors.close(g)
 walking=story.place
 g.navigate(walking)

func arrive(g,_place,event,_data):
 if event!="entered" or walking<0:return
 var dest=walking
 walking=-1
 if g.room!=dest or Book.phase(g.s,who)!="update":return
 origin="site"
 show(g,who)

func command(g,op):
 if not g.sim.is_solo():return
 if who==0:
  if not op.begins_with("who:") or not op.substr(4).is_valid_int():return
  var id=int(op.substr(4))
  if not Book.Friends.eligible(g.s,id):return
  if not guests.is_empty() and id not in guests:return
  if Book.phase(g.s,id)=="locked":
   if Book.Friends.record(g.s,id).get("visits",0)>=2 and g.sim.greet(id)>=6:
    g.notice(g.Life.PEOPLE[id]+" will write tomorrow.")
    return
   # The directory has already released the stage. Keep the original
   # return page when handing off to an existing outing or invitation.
   g.display(origin)
   var plans=g.venues.friend_plans
   if origin=="screen/friend_plans":
    if not Book.Friends.pending(g.s).is_empty():plans.booked(g)
    elif Book.Friends.offer(g.s).get("who")==id:plans.read_letter(g)
    else:plans.choose(g,id)
   else:plans.open(g,id)
  else:show(g,id)
  return
 var state=Book.phase(g.s,who)
 var r=Book.record(g.s,who)
 if op=="list":show(g,0)
 elif op=="date" and state=="kept" and not history:g.venues.first_date.open(g,who)
 elif op=="cn":cn=not cn
 elif op=="ask":g.speak(story.ask[0])
 elif state=="ready":
  if op in ["preview:0","preview:1"]:
   preview=int(op.right(1))
   g.speak(story.paths[preview].say[0])
  elif op=="send" and preview>=0:
   var result=Book.respond(g.sim,who,preview)
   if result.is_empty():return
   g.display(PAGE)
   g.speak(story.paths[preview].reply[0])
 elif state in ["waiting","update","kept"]:
  var path=story.paths[int(r.choice)]
  if op in ["say","reply"]:g.speak(path[op][0])
  elif op=="after" and state!="waiting":g.speak(path.after[0])
  elif op=="token" and state=="kept":g.speak(path.token[0])
  elif op=="history" and state!="waiting":
   history=not history
   g.display(PAGE)
  elif op=="go" and state=="update" and not history:travel(g)
  elif op=="keep" and state=="update" and not history and g.room==story.place:
   if Book.collect(g.sim,who,g.room).is_empty():
    g.notice("Too late. Try tomorrow.")
    return
   g.venues.update_clock(g)
   show(g,who)
   g.speak(path.token[0])
  elif op=="done":close(g)

func menu(g,cmd):UI.menu(g,cmd,has_mail(g))
func draw(g):UI.draw(g,self)

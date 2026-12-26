extends RefCounted

const Book=preload("res://scripts/features/friend_book.gd")
const Lines=Book.Lines
const Game=preload("res://scripts/features/friend_game.gd")
const Social=preload("res://scripts/features/social_chat.gd")
const UI=preload("res://scripts/features/friend_plans_ui.gd")
const Letter=preload("res://scripts/features/friend_return_ui.gd")
const PAGE="screen/friend_plans"
const C=PAGE+"/"
const INVITES=[
 ["Want to grab a meal at Sunset Diner %s?","Want to grab a meal at Sunset Diner %s?"],
 ["Want to arrange flowers at the flower shop %s?","Want to arrange flowers at the flower shop %s?"],
 ["Feel like seeing the new exhibit at the museum %s?","Feel like seeing the new exhibit at the museum %s?"]]
const YES=[
 ["I'd love to! Let's get a table by the window.","Love · table · window"],
 ["Sure! Let's make a bouquet together.","Sure · bouquet · together"],
 ["Count me in! I hear the landscapes are lovely.","Count · hear · lovely"]]
var stage=preload("res://scripts/features/coast_neighbor_portrait.gd").new()
var mode=""
var origin=""
var who=0
var kind=0
var day=0
var cn=true
var walking=-1
var album_page=0
var game
var scene={}
var result={}
var letter={}
var choice=-1
var feedback=[]
var card_origin=""
var wait_after=0.

func register(v):
 v.friend_plans=self
 v.add_screen("friend_plans",draw,close,command)
 for i in Book.PLACES.size():
  v.add_action(v.key_at(Book.PLACES[i]),"outing","Meet a friend",open,here.bind(i),true)
 v.occurred.connect(arrive)

func here(g,i):
 var p=Book.pending(g.s)
 return not p.is_empty() and p.kind==i and p.day==g.s.day and g.room==Book.PLACES[i]

func label(g,id=0):
 var p=Book.pending(g.s)
 if not p.is_empty():return ("Meet " if p.day==g.s.day else "Tomorrow with ")+g.Life.PEOPLE[p.who]
 var o=Book.offer(g.s)
 return "Invite a friend" if o.is_empty() or id not in [0,o.who] else g.Life.PEOPLE[o.who]+" invites you"

func calendar_item(g):
 var p=Book.pending(g.s)
 var proposed=p.is_empty()
 if proposed:p=Book.offer(g.s)
 if p.is_empty():return {}
 if p.has("previous"):
  var w=Book.Schedule.window(p.who,p.kind,p.day)
  return {"kind":"outing","returning":true,"sender":g.Life.PEOPLE[p.who],"day":p.day,"due":p.day,
          "when":Book.Schedule.label(w),"venue":g.Life.KEY[Book.PLACES[p.kind]],
          "subject":"Invited back  ·  "+Book.TITLES[p.kind],"en":Book.Returns.invite(p.who,p.previous,p.index)[0],
          "stage":"new" if proposed else "booked","seen":p.get("seen",true)}
 return {"kind":"outing","sender":g.Life.PEOPLE[p.who],"day":p.day,"due":p.day,"when":"45 min",
         "venue":g.Life.KEY[Book.PLACES[p.kind]],"subject":Book.TITLES[p.kind],"en":YES[p.kind][0],
         "stage":"booked","seen":true}

func invitation(g):
 var today=day==g.s.day
 return [INVITES[kind][0]%("today" if today else "tomorrow"),INVITES[kind][1]%("Today" if today else "Tomorrow")]

func open(g,id=0):
 if not g.sim.is_solo() or g.page==PAGE:return
 origin=g.page
 walking=-1
 album_page=0
 cn=g.s.cn
 result={}
 feedback=[]
 var o=Book.offer(g.s)
 if not Book.pending(g.s).is_empty():booked(g)
 elif not o.is_empty() and id in [0,o.who]:read_letter(g)
 elif Book.eligible(g.s,id):choose(g,id)
 else:show(g,"list")

func read_letter(g):
 letter=Book.offer(g.s)
 if letter.is_empty():
  booked(g)
  return
 Book.view_offer(g.sim)
 who=letter.who
 kind=letter.kind
 day=letter.day
 choice=-1
 show(g,"letter")
 g.speak(speech(g)[0])

func answer(g):
 if choice<0 or Book.offer(g.s).get("who")!=who:return
 if not Book.respond(g.sim,choice):
  g.notice("No time for that. Pick another reply.")
  return
 feedback=Letter.REPLIES[choice]
 # The send and wait buttons share a corner. A double tap must not skip hours.
 wait_after=g.time+.32
 if choice==2:show(g,"declined")
 else:booked(g)
 g.speak(feedback[0])

func show(g,next):
 mode=next
 if mode in ["list","album"]:stage.release()
 else:stage.compose(g,g.Life.KEY[Book.PLACES[kind]],who,"",mode in ["result","memory"])
 g.display(PAGE)

func choose(g,id):
 who=id
 kind=Lines.favorite(who)
 day=g.s.day if Book.can_plan(g.s,g.s.day,kind) else g.s.day+1
 show(g,"plan")

func booked(g):
 game=null
 var p=Book.pending(g.s)
 if p.is_empty():
  show(g,"list")
  return
 who=p.who
 kind=p.kind
 day=p.day
 show(g,"booked")

func remember(g,id):
 var r=Book.record(g.s,id)
 if r.is_empty():return
 who=id
 day=int(r.day)
 kind=int(r.kind)
 scene=Book.Games.activity(who,kind,posmod(Book.scenario(g.s,who,kind)-1,3),r)
 show(g,"memory")

func close(g):
 if mode=="game":
  booked(g)
  return
 stage.release()
 mode=""
 game=null
 if origin=="screen/neighbors":g.venues.people.neighbors.show(g,"profile")
 else:g.display(origin)

func tick(g,dt):
 if g.page==PAGE:stage.tick(g,dt)
 if walking>=0 and g.auto_id!=walking:walking=-1

func travel(g):
 if Book.blocked(g.s)!="":
  g.notice(Book.blocked(g.s))
  return
 if g.room==Book.PLACES[kind]:
  start(g)
  return
 stage.release()
 mode=""
 if origin=="screen/neighbors":g.venues.people.neighbors.close(g)
 elif origin=="screen/learning":g.venues.learning.leave(g)
 walking=Book.PLACES[kind]
 g.navigate(walking)

func arrive(g,_place,event,_data):
 if event!="entered" or walking<0:return
 var dest=walking
 walking=-1
 if g.room!=dest or not here(g,kind):return
 origin="site"
 start(g)

func start(g):
 if not here(g,kind) or Book.blocked(g.s)!="":
  booked(g)
  return
 var index=Book.scenario(g.s,who,kind)
 scene=Book.Games.activity(who,kind,index,Book.pending(g.s))
 game=Game.new(kind,index,scene)
 show(g,"game")
 g.speak(scene.ask[0])

func finish(g):
 result=Book.finish(g.sim,who,kind,g.room,game.clean)
 game=null
 if result.is_empty():
  booked(g)
  return
 show(g,"result")
 g.speak(speech(g)[0])

func speech(g):
 match mode:
  "letter":return Book.Returns.invite(who,letter.previous,letter.index)
  "declined":return feedback
  "plan":return Lines.reason(who)
  "booked":
   if not Book.window(g.s).is_empty():return feedback if not feedback.is_empty() else Letter.CONFIRMED
   return YES[kind]
  "game":return scene.ask
  "result","memory","card":
   var r=Book.record(g.s,who)
   if r.has("previous"):return Book.Returns.reply(who,r.previous,r.index)
   return scene.reply if mode=="result" else Lines.memory(who,kind)
 return []

func command(g,op):
 if not g.sim.is_solo():return
 if op=="cn":cn=not cn
 elif op=="stories" and mode in ["list","album"]:g.venues.friend_stories.open(g)
 elif op=="listen" and not speech(g).is_empty():g.speak(speech(g)[0])
 elif op=="album" and mode in ["list","booked","plan","result","memory","letter","declined","card"]:show(g,"album")
 elif op=="list" and mode in ["plan","album","result","memory","letter","declined"]:booked(g)
 elif op=="letter" and mode in ["list","album"]:read_letter(g)
 elif mode=="letter":
  if op in ["reply:0","reply:1","reply:2"]:
   choice=int(op.right(1))
   g.speak(Letter.ANSWERS[choice][0])
  elif op=="send":answer(g)
 elif mode=="declined" and op=="done":close(g)
 elif mode=="card" and op=="return":show(g,card_origin)
 elif mode=="album" and op in ["prev","next"]:
  var pages=maxi(1,ceili(Book.read(g.s).get("records",{}).size()/3.))
  album_page=posmod(album_page+(1 if op=="next" else -1),pages)
  g.display(PAGE)
 elif mode in ["list","album"] and op.begins_with("who:") and op.substr(4).is_valid_int():
  var id=int(op.substr(4))
  if not Book.eligible(g.s,id):return
  if mode=="album":remember(g,id)
  elif Book.pending(g.s).is_empty():choose(g,id)
 elif mode=="plan":
  if op=="invite":g.speak(invitation(g)[0])
  elif op in ["kind:0","kind:1","kind:2"]:
   kind=int(op.right(1))
   if not Book.can_plan(g.s,day,kind):day=g.s.day+1
   show(g,"plan")
  elif op in ["today","tomorrow"]:
   var target=g.s.day+int(op=="tomorrow")
   if Book.can_plan(g.s,target,kind):day=target
   else:g.notice("No time today. Try tomorrow.")
  elif op=="send" and Book.plan(g.sim,who,kind,day):
   booked(g)
   g.speak(YES[kind][0])
 elif mode=="booked":
  if op=="later":
   close(g)
   return
  if op=="cancel" and Book.cancel(g.sim):show(g,"list")
  elif op=="move":
   if Book.move(g.sim,g.s.day+int(day==g.s.day)):
    feedback=Letter.REPLIES[int(day==g.s.day)]
    booked(g)
   else:g.notice("No time then. Keeping the original plan.")
  elif op=="wait" and g.time>=wait_after and Book.wait_until(g.sim):
   g.venues.update_clock(g)
   booked(g)
  elif op=="go":travel(g)
 elif mode=="game" and op.begins_with("task:"):
  var first=game.clean
  if game.command(op.substr(5)):finish(g)
  elif first and not game.clean:Book.note_retry(g.sim,who,kind)
 elif mode in ["result","memory"]:
  if op=="ask":g.speak(scene.ask[0])
  elif op=="card" and Book.record(g.s,who).has("previous"):
   card_origin=mode
   show(g,"card")
  elif op=="again" and Book.pending(g.s).is_empty():choose(g,who)
  elif op=="done":close(g)

func draw(g):
 if mode in ["letter","declined","card"]:Letter.draw(g,self)
 else:UI.draw(g,self)

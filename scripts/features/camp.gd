extends RefCounted

const Book=preload("res://scripts/features/camp_book.gd")
const Stage=preload("res://scripts/features/camp_stage.gd")
const UI=preload("res://scripts/features/camp_ui.gd")
const PAGE="screen/camp"
const INVITE=[
 ["Want to camp at Flower Island Park?","Let's pitch a tent at Flower Island Park."],
 ["Shall we camp by the lighthouse?","How about a night near the lighthouse?"]]
const ACCEPT=[
 ["Count me in! I'll bring the skewers.","I'll bring food for the grill!"],
 ["I'm in! Let's listen to the waves.","Yes! I want to hear the sea."]]
const GREEN_START=.46
const GREEN_END=.76
var stage=Stage.new()
var mode=""
var translated=false
var message=""
var who=0
var site=Book.PARK
var step=0
var elapsed=0.
var miss=""
var choice=-1
var card={}
var replay=false

func register(v):
 v.camp=self
 v.add_screen(Book.KEY,draw,back,command)

func label(g):
 var p=Book.pending(g.s)
 if not p.is_empty():return "Camp  ·  "+Book.SITES[p.site][1]
 return "Island Camping" if Book.today(g.s).is_empty() else "Camp  ·  Stars & Photos"

func here(c,id):
 if not c.active or c.mode!="walk" or c.guide.destination>=0 or not is_instance_valid(c.stage):return false
 return c.point.distance_squared_to(c.guide.goal(c.stage.district,id))<2.25*2.25

func near(g,c):
 # Called every walking frame. Life has already validated the loaded plan.
 var id=g.s.extensions.get(Book.KEY,{}).get("pending",{}).get("site",-1)
 return id>=0 and here(c,int(id))

func show(g,next):
 if mode=="":g.venues.coast.stage.set_rendering(false)
 mode=next
 message=""
 g.display(PAGE)

func open(g):
 var c=g.venues.coast
 if not g.sim.is_solo() or not c.active or g.page!=c.PAGE or c.mode!="menu":return
 c.show(g,"walk")
 translated=false
 site=Book.LIGHT if here(c,Book.LIGHT) else Book.PARK
 home(g)

func home(g):
 stage.release()
 var p=Book.pending(g.s)
 if not p.is_empty():
  who=p.who
  site=p.site
  show(g,"booked")
 elif not Book.today(g.s).is_empty():show(g,"album")
 else:show(g,"friends")

func back(g):
 if g.page!=PAGE:return
 match mode:
  "invite":
   stage.release()
   show(g,"friends")
  "cancel":show(g,"booked")
  "memory":
   stage.release()
   show(g,"album")
  "album":
   if Book.today(g.s).is_empty():
    home(g)
    return
   leave(g)
  _:leave(g)

func release(g):
 stage.release()
 mode=""
 var coast=g.venues.coast
 if is_instance_valid(coast.stage):coast.stage.set_rendering(true)

func leave(g):
 release(g)
 g.venues.coast.show(g,"walk")

func preview(g):
 stage.compose(g,who,site,Book.Climate.season(g.s.day),5,Book.light(g.s.time+Book.MINUTES))
 show(g,"invite")

func travel(g):
 var p=Book.pending(g.s)
 if p.is_empty():return
 message=Book.blocked(g.sim)
 if message!="":return
 var c=g.venues.coast
 leave(g)
 if here(c,p.site):enter(g)
 else:c.guide.start(g,c,p.site)

func enter(g):
 var c=g.venues.coast
 if g.page!=c.PAGE or not near(g,c):return
 var error=Book.blocked(g.sim)
 if error!="":
  g.notice(error)
  return
 c.next_point=null
 var p=Book.pending(g.s)
 who=p.who
 site=p.site
 step=p.step
 elapsed=0.
 miss=""
 choice=-1
 replay=false
 stage.compose(g,who,site,Book.Climate.season(g.s.day),step,Book.light(g.s.time+Book.MINUTES))
 show(g,"camp")

func memory(g,id):
 if id<0 or id>=8:return
 card=Book.record(g.s,Book.PARK+id/4,id%4)
 if card.is_empty():return
 who=card.who
 site=card.site
 choice=card.choice
 replay=false
 stage.compose(g,who,site,Book.Climate.season(card.day),5,Book.light(card.minute))
 show(g,"memory")

func lines():
 if mode=="invite":return [INVITE[site-Book.PARK]]
 if mode=="booked":return [ACCEPT[site-Book.PARK]]
 if mode=="camp" and step<4:return [Book.LESSONS[step]]
 var story=Book.Lines.story(who)
 if mode=="camp" or (mode=="memory" and replay):return [story.start,story.ask]
 return [story.choices[choice],story.replies[choice]]

func heat():
 return pingpong(elapsed/2.2,1.)

func ready():
 return heat()>=GREEN_START and heat()<=GREEN_END

func gear(g,index):
 if step>=3:return
 if index!=step:
  miss="gear"
  return
 advance(g)

func advance(g):
 message=Book.advance(g.sim,step)
 if message!="":return
 step+=1
 miss=""
 elapsed=0.
 stage.set_step(step)
 show(g,"camp")

func play(g,op):
 var p=Book.pending(g.s)
 if p.is_empty() or p.who!=who or p.site!=site or p.step!=step or not here(g.venues.coast,site):return
 if step<3 and op in ["gear:0","gear:1","gear:2"]:gear(g,int(op.right(1)))
 elif step==3 and op in ["take","grill"]:
  if ready():advance(g)
  else:miss="early" if heat()<GREEN_START else "late"
 elif step==4:
  if op in ["reply:0","reply:1"]:
   choice=int(op.right(1))
   g.say_english(Book.Lines.story(who).choices[choice][0])
  elif op=="finish" and choice>=0:
   message=Book.finish(g.sim,choice)
   if message!="":return
   card=Book.today(g.s)
   step=5
   stage.set_step(step)
   show(g,"done")

func command(g,op):
 if g.page!=PAGE or not g.sim.is_solo():return
 if mode=="":return
 if op=="back":
  back(g)
  return
 if op=="stars" and mode in ["done","album"]:
  stage.release()
  mode="stars"
  g.venues.stars.open(g)
  return
 if op=="album" and mode in ["friends","booked","done"]:
  stage.release()
  show(g,"album")
  return
 if mode=="friends":
  if op.begins_with("who:") and op.substr(4).is_valid_int():
   var id=int(op.substr(4))
   if Book.Friends.eligible(g.s,id):
    who=id
    preview(g)
  return
 if mode=="album":
  if op.begins_with("card:") and op.substr(5).is_valid_int():memory(g,int(op.substr(5)))
  return
 if mode=="cancel":
  if op=="confirm":
   message=Book.cancel(g.sim)
   if message=="":home(g)
  return
 if op=="translate":translated=not translated
 elif op=="listen":
  var words=[]
  for pair in lines():words.append(pair[0])
  g.say_english(" ".join(words))
 elif mode=="invite":
  if op in ["site:17","site:18"] and site!=int(op.substr(5)):
   site=int(op.substr(5))
   preview(g)
  elif op=="invite":
   message=Book.plan(g.sim,who,site)
   if message=="":home(g)
 elif mode=="booked":
  if op=="go":travel(g)
  elif op=="cancel":show(g,"cancel")
 elif mode=="camp":play(g,op)
 elif mode=="memory" and op=="replay":replay=not replay

func tick(g,dt):
 if mode=="":return
 if mode=="stars" and g.page==g.venues.stars.PAGE:return
 if g.page!=PAGE:
  release(g)
  return
 if stage.viewport==null:return
 stage.tick(dt)
 if mode=="camp" and step==3:elapsed+=dt

func draw(g):
 if mode=="friends":UI.friends(g)
 elif mode=="album":UI.album(g)
 elif mode in ["camp","done","memory"]:UI.scene(g,self)
 else:UI.invite(g,self)

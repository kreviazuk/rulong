extends RefCounted

const Book=preload("res://scripts/features/picnic_book.gd")
const Stage=preload("res://scripts/features/picnic_stage.gd")
const UI=preload("res://scripts/features/picnic_ui.gd")
const PAGE="screen/picnic"
const INVITE=Book.Events.ROWS[Book.LETTER]
const LATER=["Tomorrow works! Same spot in the park.","Tomorrow · works · park"]
const TODAY=["See you at the park! I'll bring the candles.","See · park · candles"]
const PASS=["Thanks! Let's catch up another day.","Catch · another · day"]
const THANKS=[["I love the little note inside your card.","Love · little · card"],
 ["These will look great by my window!","These · look · window"],
 ["You remembered my favorite cake!","Remembered · favorite · cake"]]
const COLORS=[["red","Red"],["blue","Blue"],["yellow","Yellow"]]
const ORDERS=[[0,1,2],[1,2,0],[2,0,1],[0,2,1],[1,0,2],[2,1,0]]
var stage=Stage.new()
var outside=false
var translated=false
var mode=""
var message=""
var order=[]
var step=0

func register(v):
 v.picnic=self
 v.add_screen("picnic",draw,back,command)

func summary(g):
 var p=Book.current(g.s)
 if p.get("state")=="open":return g.Life.PEOPLE[p.who]+" · Birthday invite"
 if p.get("state")=="booked":
  return ("Tomorrow" if p.day>g.s.day else "Today")+" · Park picnic · "+("Choose gift" if p.gift<0 else Book.GIFTS[p.gift])
 return ""

func near(g,c):
 if not c.active or c.mode!="walk" or c.guide.destination>=0 or not is_instance_valid(c.stage):return false
 if c.point.distance_squared_to(c.guide.goal(c.stage.district,c.guide.PARK))>=9.:return false
 var p=Book.current(g.s)
 return p.get("state")=="booked" and p.day==g.s.day

func open(g,at_park=false):
 var c=g.venues.coast
 var p=Book.current(g.s)
 if p.is_empty() or not c.active:return
 if at_park:
  if g.page!=c.PAGE or not near(g,c):return
  c.next_point=null
 elif g.page!=g.venues.daily.PAGE or g.venues.daily.mode!="home":return
 outside=at_park
 translated=false
 if p.state=="done":celebrate(g,p)
 else:show(g,p.state)

func show(g,next):
 mode=next
 message=""
 g.display(PAGE)

func back(g):
 if g.page!=PAGE:return
 if mode=="change":
  show(g,"booked")
  return
 stage.release()
 mode=""
 if outside:g.venues.coast.show(g,"walk")
 else:g.venues.daily.resume(g)

func line(g,p):
 match mode:
  "open","change":return [INVITE[1],INVITE[2]]
  "declined":return PASS
  "booked":return LATER if p.day>g.s.day else TODAY
  "done":return THANKS[p.gift]
  "party":
   var color=COLORS[order[step]]
   var prompt=[["The %s one first, please!","Blow out the %s candle first!"],
    ["Now the %s one!","Now the %s candle!"],
    ["The %s one is last!","Finish with the %s one!"]][step]
   return [prompt[0]%color[0],prompt[1]%color[1]]
 return []

func celebrate(g,p):
 step=0
 order=ORDERS[(p.who+p.day)%ORDERS.size()]
 stage.compose(g,p.who,p.gift)
 if p.state=="done":
  for i in 3:stage.blow(i)
  show(g,"done")
 else:show(g,"party")

func blow(g,index):
 if not near(g,g.venues.coast) or step>=3 or index in order.slice(0,step):return
 if order[step]!=index:
  message="Try again"
  return
 if step==2:
  message=Book.finish(g.sim)
  if message!="":
   stage.release()
   mode="booked"
   g.display(PAGE)
   return
 stage.blow(index)
 step+=1
 message=""
 if step==3:show(g,"done")

func travel(g,p):
 var c=g.venues.coast
 message=Book.check_in(g.sim)
 if message!="":return
 if near(g,c):
  celebrate(g,p)
  return
 if c.mode=="home":c.leave_home(g)
 else:c.show(g,"walk")
 mode=""
 c.guide.start(g,c,c.guide.PARK)

func command(g,op):
 if g.page!=PAGE or not g.sim.is_solo():return
 var p=Book.current(g.s)
 if p.is_empty():return
 if op=="back":
  back(g)
 elif op=="translate":translated=not translated
 elif op=="listen":g.say_english(line(g,p)[0])
 elif mode in ["open","change"] and op in Book.REPLIES:
  message=Book.reply(g.sim,op)
  if message=="":show(g,Book.current(g.s).state)
 elif mode=="booked":
  if op=="change":show(g,"change")
  elif op in ["gift:0","gift:1","gift:2"]:message=Book.gift(g.sim,int(op.right(1)))
  elif op=="go":travel(g,p)
  elif op=="garden" and near(g,g.venues.coast):
   mode=""
   g.venues.coast.show(g,"walk")
   g.venues.pastimes.at_spot(g)
 elif mode=="party" and op in ["blow:0","blow:1","blow:2"]:
  blow(g,int(op.right(1)))

func tick(g,dt):
 if stage.viewport==null:return
 if g.page!=PAGE:stage.release()
 else:stage.tick(dt)

func draw(g):
 var p=Book.current(g.s)
 if p.is_empty():return
 if mode in ["party","done"]:UI.party(g,self,p)
 else:UI.letter(g,self,p)

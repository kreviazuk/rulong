extends RefCounted
const Book=preload("res://scripts/features/estate_book.gd")
const Stage=preload("res://scripts/features/estate_stage.gd")
const PAGE="screen/estate"
var ui=preload("res://scripts/features/estate_ui.gd").new()
var stage
var origin=""
var index=-1
var slot=0
var modal=""
var mode=""
var hide=false
var cn=true
var total=0
var speech=[]
var current_tier=0

static func valid(data,day):return Book.valid(data,day)
func register(v):
 v.estate=self
 v.add_screen("estate",paint,back,command)
func sync(g):
 total=g.venues.learning.count_all(g.s)
 var fresh=Book.unlock(g.sim,total)
 current_tier=Book.GOALS.find(int(Book.read(g.s).get("deed",0)))+1
 if fresh:g.venues.emit_event(g,"estate_unlocked",{"deed":int(Book.read(g.s).deed),"count":total})
 return fresh
func tier():return current_tier
func release():
 if stage:stage.release()
 stage=null
func open(g,region=-1):
 if g.page!=PAGE:origin=g.page
 cn=g.s.cn
 sync(g)
 select(g,region)
func resume(g):
 sync(g)
 rebuild(g)
func tick(g,dt):
 if g.page!=PAGE:
  if stage:release()
  return
 if not stage:resume(g)
 stage.tick(dt)
func paint(g):
 if not stage:rebuild(g)
 ui.paint(g,self)
func select(g,n):
 index=clampi(n,-1,6)
 modal=""
 hide=false
 mode=""
 speech=[]
 slot=0
 rebuild(g)
func rebuild(g,motion="",dish=-1):
 release()
 stage=Stage.new()
 stage.build(g,index,Book.owned(g.s,index),motion,dish)
 g.display(PAGE)
func back(g):
 if hide or modal!="":
  hide=false
  modal=""
  g.display(PAGE)
 elif index>=0:select(g,-1)
 else:
  release()
  if origin=="screen/learning":g.venues.learning.refresh(g)
  g.display(origin)
func info(g):
 var s=g.s
 match index:
  0:return "Apartment furniture added"
  1:return "Harvest  %d baskets"%Book.basket(s)
  2:return "Puppy  ·  %s"%Book.PETS[Book.pet(s)] if Book.pet(s)>=0 else "Free night"
  3:return "Today  %d / %d orders"%[Book.served(s),Book.capacity(s)]
  6:return "Shells  %d / 6"%mini(6,Book.shells(s))
 return "Lifetime pass"
func line(g):
 var s=g.s
 if index<0:return []
 if not Book.owned(s,index):return Book.INTRO[index]
 if not speech.is_empty():return speech
 match index:
  0:
   var where=["on the left","in the middle","on the right"][slot]
   return ["What shall we put "+where+"?","Decorate "+Book.AREA[slot]+"? Pick a spot, then furniture."]
  1:
   match Book.phase(s,slot):
    0:return ["What shall we grow here?","Grow · here"]
    1:return ["The soil is dry. Let's water the seedlings.","Soil · dry · seedlings"]
    2:return ["They'll be ready to pick tomorrow.","They'll · ready · tomorrow"]
    3:return ["Our "+Book.SEEDS[int(Book.plot(s,slot).crop)][0].to_lower()+" are ripe. Let's pick them!","Harvest ready! Sell it or use it at the diner."]
  2:
   if Book.pet(s)<0:return ["Can we take a puppy home?","Puppy · home"]
   if not Book.cared(s):return Book.CARE[Book.needs(s)]
   return ["Can we play with "+Book.PETS[Book.pet(s)]+" again?","Puppy cared for. Play anytime today."]
  3:
   if Book.served(s)>=Book.capacity(s):return ["We're all done for today.","Done · today"]
   var order=Book.request(s)
   var note="  ·  Homegrown basket +$6" if Book.basket(s) else ""
   return [order[0],order[1]+"    15 min"+note]
  4:return ["Let's explore the new district.","Explore · new · district"]
  5:return ["Our flight is ready to board.","Flight · ready · board"]
  6:
   if Book.finds(s)>=3:return ["Let's come back when the tide goes out tomorrow.","Back · tide · tomorrow"]
   return Book.clue(s)
 return []
func say(g):
 var row=line(g)
 if row.size()>0:g.speak(row[0])
func feedback(g,row,motion="",dish=-1):
 speech=row
 rebuild(g,motion,dish)
 say(g)
func have_time(g,cost):
 if Book.enough(g.sim,cost):return true
 g.notice("Too late. Try tomorrow.")
 return false
func mistake(g):
 g.notice("Listen and try another.")
 say(g)
func command(g,op):
 if op=="show" and hide:
  hide=false
  g.display(PAGE)
  return
 if hide:return
 if not modal.is_empty():
  if op=="confirm":confirm(g)
  return
 var cmd=op.get_slice(":",0)
 var field=op.get_slice(":",1)
 var i=int(field) if field.is_valid_int() else -1
 if op=="hide":
  hide=true
  g.display(PAGE)
  return
 if cmd=="place" and i in range(7):
  if index==-1 or (index==1 and i==2 and Book.owned(g.s,2)):select(g,i)
  return
 if index<0:return
 if op=="listen":
  say(g)
  return
 if op=="cn":
  cn=not cn
  return
 if not Book.owned(g.s,index):return
 if cmd=="slot" and i in [0,1,2] and index in [0,1]:
  slot=i
  speech=[]
  g.display(PAGE)
  return
 match index:
  0:
   if cmd=="item" and Book.furnish(g.sim,slot,i):
    var name=Book.Plan.FURNITURE[Book.furnishing(g.s,slot)]
    var where=["on the left","in the middle","on the right"][slot]
    feedback(g,["Let's put the "+name[0].to_lower()+" "+where+".","Put "+name[1]+" on the "+Book.AREA[slot]+"."])
   elif op=="theme" and Book.repaint(g.sim):feedback(g,["I love these colors!","I love these colors!"])
  1:work(g,cmd,i)
  2:
   if op=="sleep":
    modal="sleep"
    g.display(PAGE)
   elif cmd=="adopt" and Book.adopt(g.sim,i):
    feedback(g,["Welcome home, "+Book.PETS[i]+"!","Welcome home! Tap the speaker to replay."],"adopt")
    speech=[]
   elif cmd=="care" and i in [0,1,2] and Book.pet(g.s)>=0:
    var new_task=not Book.cared(g.s)
    if new_task:
     if not have_time(g,10):return
     if not Book.care(g.sim,i):
      mistake(g)
      return
    var responses=[["He ate it all up!","He ate it all up!"],["Good boy! Bring it back!","Good · boy · back"],["His fur is so soft now.","Fur · soft"]]
    var pair=responses[i]
    pair[1]+="   ·   %d days together"%Book.read(g.s).bond
    feedback(g,pair,["feed","fetch","brush"][i])
  3:restaurant(g,cmd,i)
  4,5:
   if op=="depart":
    release()
    g.venues.journey.open(g,8 if index==4 else 9)
  6:
   if cmd=="dig" and i in [0,1,2] and mode=="" and Book.finds(g.s)<3:
    if not have_time(g,5):return
    if not Book.dig(g.sim,i):
     mistake(g)
     return
    mode="found"
    var title=Book.SHELLS[(Book.shells(g.s)-1)%6]
    feedback(g,["What a beautiful shell!","Found "+title+"! %d / 3 today."%Book.finds(g.s)],"find")
   elif op=="next" and mode=="found":
    mode=""
    speech=[]
    rebuild(g)
func confirm(g):
 var choice=modal
 modal=""
 if index==2 and choice=="sleep" and Book.sleep(g.sim):
  g.venues.emit_event(g,"day_started",{"day":g.s.day})
  g.lighting()
  speech=[]
  rebuild(g)
  g.notice("Good morning! Day %d."%g.s.day)
 elif index==3 and choice=="hire":
  if Book.hire(g.sim):
   rebuild(g)
   g.notice("Your helper is here! Take four orders today.")
  else:
   g.display(PAGE)
   g.notice("Not enough cash to hire help.")
func work(g,cmd,i):
 if cmd not in ["sow","water","pick","sell"] or not have_time(g,5):return
 if not Book.garden(g.sim,slot,cmd,i):return
 speech=[]
 if cmd=="sell":
  feedback(g,["We sold a basket of fresh produce.","Sold · basket · produce"])
 else:
  rebuild(g,"harvest" if cmd=="pick" else cmd)
  if cmd=="pick":
   g.speak("That's a whole basket!")
   g.notice("One basket! Sell it or use it at the diner.")
  else:say(g)
func restaurant(g,cmd,i):
 if cmd=="hire" and not Book.staff(g.s):
  modal="hire"
  g.display(PAGE)
  return
 if cmd=="next" and mode=="served":
  speech=[]
  mode=""
  rebuild(g)
  say(g)
  return
 if cmd!="dish" or mode!="" or i not in [0,1,2] or Book.served(g.s)>=Book.capacity(g.s):return
 if not have_time(g,15):return
 var amount=Book.serve(g.sim,i)
 if amount==0:
  mistake(g)
  return
 mode="served"
 g.venues.emit_event(g,"estate_served",{"dish":i,"cash":amount,"served":Book.served(g.s)})
 feedback(g,[Book.RESPONSES[i],"Served "+Book.DISHES[i][1]+". Earned $%d."%amount],"serve",i)

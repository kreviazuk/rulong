extends RefCounted

const Layout=preload("res://scripts/features/coast_home_layout.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const C="screen/coast/"
# Label, minutes, energy drain, needs, skill and diary memory.
const ACTIONS={
 "bed":["Nap",45,-25,{},"","I took a nap."],
 "sofa":["Relax",45,-25,{"fun":10},"","I relaxed on the sofa."],
 "armchair":["Relax",45,-25,{"fun":10},"","I rested in my armchair."],
 "bath":["Bathe",20,-4,{"hygiene":90,"fun":8},"","I took a warm bath."],
 "toilet":["Use",5,0,{"bladder":100},"",""],
 "tv":["Watch",30,-4,{"fun":36},"","I watched a show."],
 "piano":["Play",35,4,{"fun":25},"music","I practised the piano."],
 "canvas":["Paint",40,4,{"fun":24},"painting","I painted a seascape."],
 "computer":["Code",45,6,{"fun":12},"coding","I wrote a computer program."],
 "runner":["Jog",25,10,{"hygiene":-18,"fun":15},"sport","I ran on my treadmill."],
 "bookshelf":["Read",25,0,{"fun":18},"","I read a book at home."],
 "tank":["Watch",10,0,{"fun":9},"","I watched the fish swim."],
 Layout.FOX:["Hug",5,0,{"fun":6},"","I gave my Maple fox plush a hug."],
 "globe":["Explore",20,1,{"fun":12},"","I found a new island on the globe."]}
const COOK=["Cook",45,-40,{"hunger":48,"fun":6},"cooking","I made a meal in my new kitchen."]
const SWATCHES=[["f4dda7","69bcaa","d37194"],["dfa35f","934d35","6eb0a1"]]
var confirm=false
var note=""

func label(id):
 var name="Kitchen" if id=="kitchen" else Layout.english(id)
 var action=ACTIONS.get(id,COOK)
 return "%s · %s · %d min"%[name,action[0],action[1]]

func use(g,id):
 if not g.sim.housed() or id=="":return
 var a=ACTIONS.get(id,COOK)
 if g.s.time+a[1]>=1440:
  g.notice("Too late. Try again tomorrow.")
  return
 if id in ["bed","sofa","armchair"] and g.s.energy>=100:
  g.notice("Your energy is full.")
  return
 if g.s.energy<a[2]:
  g.notice("Rest on the bed or sofa first.")
  return
 if id in ["bath","toilet"]:
  var need="hygiene" if id=="bath" else "bladder"
  if Daily.value(g.s,need)==100:
   g.notice("No need right now.")
   return
 if id in Layout.KITCHEN or id=="kitchen":
  if g.s.energy>=100 and Daily.value(g.s,"hunger")>=100:
   g.notice("You're full. Try later.")
   return
  if g.s.meals>0:g.s.meals-=1
  elif chilled(g.s)>0:g.s.extensions[Layout.UPGRADES].chilled-=1
  else:
   g.notice("Buy a meal kit at Fresh Market first.")
   return
 var energy=g.s.energy
 g.sim.advance(a[1],a[2])
 Daily.benefit(g.sim,a[3],a[4])
 if a[5]!="":g.sim.event(a[5])
 g.sim.save()
 var msg=label(id)
 if a[4]!="":
  msg+="  ·  "+Daily.TITLES[Daily.SKILLS.find(a[4])]+" Lv."+str(Daily.level(g.s,a[4]))
 if id in ["bath","toilet","tv","bookshelf","tank","globe",Layout.FOX]:
  var key="hygiene" if id=="bath" else ("bladder" if id=="toilet" else "fun")
  msg+="  ·  "+Daily.LABELS[Daily.NEEDS.find(key)]+" "+str(Daily.value(g.s,key))
 elif g.s.energy>energy:msg+="  ·  Energy +"+str(g.s.energy-energy)
 g.notice(msg)

func chilled(s):return int(Layout.upgrades(s).get("chilled",0))

func fridge(g,op):
 if not g.sim.housed():return
 var n=chilled(g.s)
 match op:
  "put_food":
   if n>=12:note="The fridge is full.";return
   if g.s.meals<1:note="Pick up ingredients at Fresh Market first.";return
   g.s.meals-=1
   n+=1
   note="One portion stored in the fridge."
  "take_food":
   if n==0:note="The fridge is empty.";return
   g.s.meals+=1
   n-=1
   note="One portion moved to your bag."
  "eat_food":
   if n==0:note="Put some ingredients in the fridge first.";return
   if g.s.time+10>=1440:note="It's too late to cook today.";return
   if Daily.value(g.s,"hunger")==100:note="You're already full.";return
   n-=1
   g.sim.advance(10,-12)
   Daily.benefit(g.sim,{"hunger":28})
   g.sim.event("I had a quick meal from the fridge.")
   note="Meal finished  ·  Fullness %d / 100"%Daily.value(g.s,"hunger")
  _:return
 g.sim.extension_state(Layout.UPGRADES).chilled=n
 g.sim.save()

func command(g,h,op):
 if h.editor.trial or not g.sim.housed():return
 if h.mode=="fridge":
  if h.by_fridge():fridge(g,op)
  return
 if h.mode=="sleep":
  if op=="sleep_now" and h.nearby()=="bed" and g.sim.sleep_at(1):
   h.cancel(g)
   if not g.sim.housed():
    g.venues.coast.leave_home(g)
    g.notice("Renew your lease to stay here.")
   else:g.notice("Good morning! It's Day %d."%g.s.day)
  return
 if h.mode!="design":return
 if op=="more_room":
  if not h.editor.big:confirm=true
  return
 if op=="keep":
  confirm=false
  return
 if confirm and op=="build":
  confirm=false
  note=Layout.change(g.sim,"expanded",1)
  if note=="":
   h.editor.big=true
   h.nav.configure(Layout.blocks(h.editor.items),true)
   h.stage.redecorate(g.s,false)
   h.editor.open(g,h)
   g.notice("Twelve new rows are ready to decorate.")
  return
 if confirm:return
 var parts=op.split(":")
 if parts.size()==2 and parts[0] in ["wall","floor"] and parts[1] in ["0","1","2"]:
  note=Layout.change(g.sim,parts[0],int(parts[1]))
  h.stage.redecorate(g.s,false)

func panel(g,h):
 if h.mode=="sleep":
  g.panel(544,240,"Sleep till morning","moon")
  g.txt("End the day and wake up tomorrow at 8 AM.",272,99,18,g.INK,1,492)
  if not g.sim.owns_home() and g.s.rent==g.s.day:g.txt("Lease ends tonight. Renew tomorrow.",272,135,16,g.CORAL,1,492)
  g.button(22,161,236,56,"Stay up",C+"back",g.PAPER)
  g.button(272,161,250,56,"Good night",C+"sleep_now",g.GOLD)
 elif h.mode=="fridge":
  g.panel(724,340,"Fridge","grocery")
  g.card(g.rect(24,74,676,107),g.PALE,18,0)
  for i in 12:
   var x=48+i*52
   g.card(g.rect(x,91,40,36),g.TEAL if i<chilled(g.s) else g.PAPER,7,0)
   if i<chilled(g.s):g.pic("grocery",x+20,109,26)
  g.txt("Fridge %d / 12    ·    Bag %d    ·    Fullness %d / 100"%[chilled(g.s),g.s.meals,Daily.value(g.s,"hunger")],362,155,18,g.INK,1,640)
  g.txt(note if note!="" else "Cooking uses ingredients from your bag first, then the fridge.",362,211,17,g.TEAL,1,664)
  g.button(24,249,203,64,"Store one",C+"put_food",g.MINT)
  g.button(239,249,203,64,"Take one out",C+"take_food",g.PAPER)
  g.button(454,249,246,64,"Quick meal · 10 min",C+"eat_food",g.GOLD)
 else:design(g,h)

func design(g,h):
 # Leave the window and half of the room visible while changing finishes.
 var w=475
 g.origin=Vector2(g.view.x-w-g.margin,(g.view.y-442)*.5)
 g.card(g.rect(0,0,w,442),Color("fff6e7fc"),21,4)
 g.txt("Remodel",24,35,23,g.INK)
 g.txt("Cash  $%d"%g.s.cash,w-82,35,17,g.TEAL,2,213)
 g.close_btn(w-60,11,C+"back")
 if confirm:
  g.txt("Add a studio",w*.5,144,24,g.TEAL,1,419)
  g.txt("Add about 41 m² and keep your furniture.",w*.5,200,18,g.INK,1,419)
  g.txt("One-time cost  $%d"%Layout.PRICE,w*.5,245,19,g.INK,1,419)
  g.button(22,350,187,62,"Maybe later",C+"keep",g.PAPER)
  g.button(222,350,231,62,"Build studio",C+"build",g.GOLD)
  return
 for row in 2:
  var y=77+row*112
  var field=["wall","floor"][row]
  g.txt(["Wallpaper","Flooring"][row],24,y+9,18,g.TEAL)
  for i in 3:
   var x=22+i*146
   var selected=Layout.upgrades(g.s).get(field,0)==i
   var rect=g.rect(x,y+33,137,61)
   g.card(rect,g.MINT if selected else Color("f2e3cc"),13,1)
   g.ui.draw_circle(g.origin+Vector2(x+23,y+63),13,Color(SWATCHES[row][i]),true,-1,true)
   g.txt([Layout.WALLS,Layout.FLOORS][row][i],x+83,y+63,17,g.INK,1,94)
   if selected:g.txt("✓",x+23,y+63,15,g.WHITE,1,23)
   g.hit(rect,C+field+":"+str(i))
 g.txt(note if note!="" else ("The studio is ready. Walk down to enter." if h.editor.big else "Gain about 41 m² with a studio."),w*.5,322,17,g.TEAL,1,430)
 if h.editor.big:g.button(22,354,430,62,"Decorate",C+"decor_now",g.GOLD)
 else:g.button(22,354,430,62,"Add studio   ·   $%d"%Layout.PRICE,C+"more_room",g.GOLD)

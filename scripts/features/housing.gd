extends RefCounted
const Preview=preload("res://scripts/features/preview.gd")
const PAGE="screen/services"
const DEED="screen/deed"
const EN=[
 ["Are you interested in renting or buying?","Interested · renting · buying","I'd like to buy this apartment.","I'd like to buy the apartment.","I'd like to renew my lease.","I'm just looking for a room for tonight."],
 ["Would you like me to explain the price?","Explain · price","Can my deposit count toward the price?","Will my deposit go toward the purchase price?","Could I pay the deposit next week?","Can I rent a parking space?"],
 ["We'll deduct your deposit and any unused rent.","We'll · deduct · rent","I'd like to check the total before signing.","I'd like to check the total before I sign.","I'd like to move out by Friday.","I'll come back to renew the lease."]]
var preview=Preview.new()
var index=0
var choices=[]
var selected=-1
var quote={}
var show_cn=true
var completed=false
var decor=preload("res://scripts/features/decor.gd").new()
var return_to=""

func register(v):
 v.install(decor)
 v.add_screen("deed",draw_deed,back,reply)
func show(g):
 return_to=g.page
 preview.select(g,"home")
 g.display(PAGE)
func back(g):g.display(PAGE)
func close(g):g.display(return_to)
func command(g,op):
 match op:
  "furnish":
   if g.venues.coast!=null and g.sim.is_solo():g.venues.coast.enter_home(g)
  "lease":
   if g.sim.housed():return
   g.notice(g.sign_lease())
  "buy":
   if g.sim.owns_home():return
   quote=g.sim.apartment_quote()
   show_cn=g.s.cn
   completed=false
   row(g,0)
  "decorate":
   if not g.sim.housed():g.notice("Rent or buy a home first to decorate.");return
   decor.start(g,back)
  "visit":g.navigate(1)
  "listen":g.speak("Welcome home! How would you like to decorate your room?" if g.sim.housed() else "The weekly rent includes utilities.")
func draw(g):
 var cmd=PAGE+"/"
 var own=g.sim.owns_home()
 var paid=g.sim.housed()
 var price=g.sim.apartment_quote()
 var cost=g.s.rate+(0 if g.Life.LEASE_EVENT in g.s.done else 80)
 g.panel(826,456,"My Home   ·   Bayview Apartments","keyring")
 g.txt("Cash $"+str(g.s.cash)+"    Bank $"+str(g.s.bank),746,34,17,g.TEAL,2,324)
 g.card(g.rect(20,72,298,300),Color("afe2df"),18,1)
 g.card(g.rect(20,299,298,73),g.NAVY,17,0)
 g.ui.draw_circle(g.origin+Vector2(77,119),29,g.GOLD,true,-1,true)
 preview.draw(g,169,191,245)
 g.txt("Bayview Apartments",169,319,19,g.WHITE,1,264)
 g.txt(g.sim.lease_label(),169,348,16,g.GOLD,1,262)
 g.card(g.rect(332,72,473,112),g.PAPER,16,1)
 g.txt("Welcome home!" if paid else "The weekly rent includes utilities.",353,98,21,g.TEAL,0,372)
 if paid:g.txt("How would you like to decorate your room?",353,130,18,g.INK,0,373)
 else:g.txt("Weekly rent $"+str(g.s.rate)+"     ·     "+("Deposit paid" if cost==g.s.rate else "First deposit $80"),353,130,17,g.INK)
 g.txt(("How will you decorate?" if paid else "Weekly rent includes utilities.") if g.s.cn else "Arthur   /   Bayview",353,161,15,g.SLATE)
 g.button(740,91,50,48,"",cmd+"listen",g.MINT,"sound")
 if own:
  g.card(g.rect(332,199,473,172),g.PAPER,17,2)
  g.pic("keyring",384,248,56)
  g.txt("Owner   ·   Alex",431,233,23,g.INK)
  g.txt("Bought day %d    ·    Paid $%d"%[g.s.extensions.residence.day,g.s.extensions.residence.price],431,266,17,g.TEAL,0,349)
  g.txt("Yours for life. Change the furniture and colors anytime.",353,327,17,g.SLATE,0,424)
 else:
  g.card(g.rect(332,198,473,112),g.PAPER,16,1)
  g.txt("Buy apartment",352,222,20,g.INK)
  g.txt("$"+str(price.price),782,222,23,g.TEAL,2)
  g.txt("Price $%d    ·    Deposit credit $%d    ·    Rent credit $%d"%[g.sim.DEED_COST,price.deposit,price.unused],352,257,16,g.SLATE,0,431)
  var gap=price.price-g.s.cash-g.s.bank
  g.txt("Short by $%d. Rent first, buy later."%gap if gap>0 else "You have enough. Review the cost before signing.",352,286,15,g.TEAL)
  g.button(332,320,473,51,"Tour & sign",cmd+"buy",g.MINT,"chat",18)
 if g.venues.coast!=null and g.sim.is_solo():
  g.button(20,385,124,52,"Apartment" if g.room!=1 else "Lobby",cmd+"visit",g.PAPER,"map",16)
  g.button(152,385,166,52,"Decorate" if paid else "Try furniture",cmd+"furnish",g.MINT,"house",17)
 else:g.button(20,385,298,52,"Apartment" if g.room!=1 else "Apartment lobby",cmd+"visit",g.PAPER,"map")
 if paid:g.button(332,385,473,52,"Decor   ·   Family challenge" if g.sim.has_child() else "Decor   ·   English challenge",cmd+"decorate",g.GOLD,"house",19)
 else:g.button(332,385,473,52,"Rent a week  $%d   ·   35 min   ·   Decorate"%cost,cmd+"lease",g.GOLD,"house",18)

func row(g,n):
 index=n
 selected=-1
 choices=[3,4,5]
 choices.shuffle()
 g.display(DEED)
func reply(g,op):
 if completed:
  if op=="home":back(g)
  elif op=="listen":g.speak("Here are your keys. Welcome home!")
  return
 if index>=EN.size():
  if op=="listen":g.speak("Please check the total before you sign.")
  elif op=="confirm":
   if not g.sim.buy_home(quote):
    g.notice("Balance or quote changed. Check again.")
    return
   completed=true
   g.venues.emit_event(g,"home_purchased",quote.duplicate(),1)
   g.display(DEED)
  return
 var correct=selected==3
 if op=="listen":g.speak(EN[index][3 if correct else 0])
 elif op=="cn":show_cn=not show_cn
 elif op=="next" and correct:row(g,index+1)
 elif op in ["pick0","pick1","pick2"] and not correct:
  selected=choices[int(op.right(1))]
  g.display(DEED)
func draw_deed(g):
 var cmd=DEED+"/"
 g.panel(776,430,"Home purchase   ·   Arthur","keyring")
 g.button(641,13,53,45,"",cmd+"listen",g.MINT,"sound")
 if completed:
  g.pic("keyring",388,135,92)
  g.txt("Here are your keys. Welcome home!",388,224,27,g.TEAL,1)
  g.txt("You own your Bayview apartment. No more rent!",388,278,19,g.INK,1)
  g.button(23,351,730,57,"My Home",cmd+"home",g.GOLD)
 elif index>=EN.size():
  g.card(g.rect(21,77,734,200),g.PAPER,17,2)
  g.txt("Please check the total before you sign.",42,108,23,g.TEAL)
  g.txt("Price $%d   -   Deposit $%d   -   Unused rent $%d"%[g.sim.DEED_COST,quote.deposit,quote.unused],42,157,18,g.SLATE)
  g.txt("Total due   $"+str(quote.price),42,205,26,g.INK)
  g.txt("Cash $%d, bank $%d    ·    30 min"%[quote.cash,quote.bank],42,247,17,g.SLATE)
  var enough=g.s.bank>=quote.bank
  g.txt("Confirm to stay for good. Furniture and layout stay yours." if enough else "You need $%d more. Work to save up."%(quote.bank-g.s.bank),388,312,18,g.TEAL,1)
  g.button(22,351,275,56,"Not now","back",g.PAPER)
  g.button(308,351,446,56,"Buy for  $"+str(quote.price) if enough else "My Home",cmd+"confirm" if enough else "back",g.GOLD)
 else:
  var prompt=EN[index]
  g.button(506,13,123,45,"Hints "+("On" if show_cn else "Off"),cmd+"cn",g.PAPER)
  g.card(g.rect(21,76,734,95),g.NAVY,15,2)
  g.txt(prompt[0],42,105 if show_cn else 123,22,g.WHITE)
  if show_cn:g.txt(prompt[1],42,145,16,g.MINT)
  g.txt("%d / 3    "%(index+1)+prompt[2],28,200,18,g.TEAL)
  if selected==3:
   g.txt(prompt[3],388,271,24,g.INK,1,698)
   g.button(23,351,274 if index==2 else 730,56,"Check price" if index==2 else "Continue",cmd+"next",g.GOLD)
  else:
   for j in 3:
    var k=choices[j]
    g.button(22,228+j*56,732,49,prompt[k],cmd+"pick"+str(j),Color("ffd3c0") if k==selected else g.PAPER)
   g.txt("Think about the meaning and try again." if selected>=0 else "Pick a line, then repeat it.",388,410,15,g.SLATE,1)

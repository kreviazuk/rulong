extends RefCounted

# Each customer has an independent basket. Only the career module pays the shift.
const Catalog=preload("res://scripts/features/market_catalog.gd")
const Support=preload("res://scripts/features/cashier_support.gd")
const TrainingUI=preload("res://scripts/features/cashier_ui.gd")
const GOODS=preload("res://scripts/household.gd").GOODS
const ID="shift.cashier"
const PAGE="screen/"+ID
const CMD=PAGE+"/"
const CUSTOMERS=3
const NOTES=[1,2,5,10]
const NOTE_COLORS=["bde7c5","b7e1f1","f4cf9e","e8c5e9"]
const MONEY=["zero","one","two","three","four","five","six","seven","eight","nine","ten",
 "eleven","twelve","thirteen","fourteen","fifteen","sixteen","seventeen","eighteen","nineteen"]
var fresh=false
var products=GOODS
var deals={}
var finish=Callable()
var level=0
var correct=0
var guest=0
var stage=""
var line=""
var translation=""
var translated=false
var audio_only=false
var items=[]
var order=[]
var scanned=[]
var notes=[]
var coupon=0
var applied=false
var tender=0
var clean=true
var problem=""
var flash_index=-1
var flash_time=0.
var coach

func register(venues):
 venues.add_screen(ID,paint,close,command)

func start(game,rank:int,on_finish:Callable,assessment=false):
 finish=on_finish
 level=clampi(rank,0,3)
 guest=0
 correct=0
 translated=false
 audio_only=false
 # Freeze today's shelf prices for this shift. Customer baskets do not
 # compete with the player's shopping cart or consume personal stock.
 fresh=game.sim.is_solo() and game.venues.market!=null
 coach=Support.new(assessment) if fresh else null
 deals={}
 if fresh:
  products={}
  for dept in Catalog.departments():
   for row in dept.items:
    var price=Catalog.price(game.s,row.id)
    products[row.id]=[row.en,row.zh,price,Catalog.spoken(row)]
    if price<row.price:deals[row.id]=row.price-price
 else:
  products=GOODS
  game.load_products()
 if fresh and assessment:change_stage(game,"brief")
 else:new_order(game)

func close(game):
 if coach!=null and coach.checking_help:
  coach.command(game,self,"cancel")
  return
 finish=Callable()
 coach=null
 stage=""
 notes=[]
 scanned=[]
 items=[]
 order=[]
 game.display("screen/jobs")

func words(n):
 if n<20:return MONEY[n]
 var tens=["","","twenty","thirty","forty","fifty","sixty","seventy","eighty","ninety"][n/10]
 return tens if n%10==0 else tens+"-"+MONEY[n%10]

func dollars(n):
 return words(n)+(" dollar" if n==1 else " dollars")

func subtotal(which):
 var amount=0
 for item in which:amount+=products[item][2]
 return amount

func due():
 return subtotal(order)-coupon

func change():
 var amount=0
 for note in notes:amount+=note
 return amount

func change_stage(game,next):
 stage=next
 problem=""
 game.display(PAGE)

func new_order(game):
 var candidates=products.keys()
 candidates.shuffle()
 items=candidates.slice(0,[4,5,6,6][level])
 order=items.slice(0,[2,3,3,4][level])
 items.shuffle()
 scanned=[]
 notes=[]
 flash_index=-1
 clean=true
 applied=false
 coupon=mini(subtotal(order)-1,randi_range(1,level)) if level>=2 else 0
 var bill=due()
 tender=(bill/5+1)*5
 if level==1:tender=(bill/10+1)*10
 if level==2:tender=(bill/20+1)*20
 if level==3:tender=bill+randi_range(6,23)
 var names=[]
 var zh=[]
 for item in order:
  names.append(products[item][3])
  zh.append(products[item][1])
 var last=names.pop_back()
 var basket=", ".join(names)+" and "+last
 line=["Could you ring up %s?","I'd like %s, please.","I'll take %s."][guest]%basket
 translation="Order · "+", ".join(zh)+"."
 change_stage(game,"scan")

func confirm_basket(game):
 for item in order:
  if item not in scanned:
   mistake(game,"missing","Missing "+products[item][0]+". Scan it now.",item)
   return
 for item in scanned:
  if item not in order:
   mistake(game,"extra","Extra "+products[item][0]+". Tap again to undo.",item)
   return
 line="Here's "+dollars(tender)+"."
 translation="Paid $"+str(tender)+"."
 if coupon:
  line+=" Could you take "+dollars(coupon)+" off with this coupon?"
  translation+=" Discount $"+str(coupon)+"."
 change_stage(game,"pay")

func mistake(game,code,text,item=""):
 clean=false
 problem=text
 if fresh:coach.complaint(game,self,code,item)

func charge(game):
 if coupon and not applied:
  mistake(game,"coupon","Apply the coupon before giving change.")
  return
 var expected=tender-due()
 if change()!=expected:
  mistake(game,"short" if change()<expected else "over",("Short by " if change()<expected else "Over by ")+"$"+str(abs(change()-expected))+". Adjust the bills before handing them over.")
  return
 if clean:correct+=1
 line="Your total is "+dollars(due())+". Here's "+dollars(expected)+" in change."
 translation="Total $"+str(due())+", change $"+str(expected)+"."
 change_stage(game,"review")

func toggle_audio(game,prompt):
 audio_only=not audio_only
 if audio_only:
  translated=false
  game.say_english(prompt)

func command(game,op):
 if stage=="" or game.page!=PAGE:return
 if fresh and coach.command(game,self,op):return
 if op=="listen":
  game.say_english(line)
  return
 if op=="zh":
  translated=not translated
  return
 if op=="audio":
  toggle_audio(game,line)
  return
 var pieces=op.split(":",true,1)
 var value=int(pieces[1]) if pieces.size()==2 and pieces[1].is_valid_int() else -1
 match stage:
  "scan":
   if op=="confirm":
    if scanned.is_empty():problem="Tap an item to scan"
    else:confirm_basket(game)
   elif pieces[0]=="scan" and value>=0 and value<items.size():
    var key=items[value]
    problem=""
    if key in scanned:
     scanned.erase(key)
     flash_index=-1
    else:
     scanned.append(key)
     if fresh:game.say_english(products[key][0])
     flash_index=value
     flash_time=game.time
  "pay":
   if op=="charge":
    charge(game)
    return
   if op=="undo" and not notes.is_empty():notes.pop_back()
   elif op=="clear":notes=[]
   elif op=="coupon" and coupon:applied=true
   elif pieces[0]=="note" and value in NOTES:
    if change()+value>tender:
     problem="Change can't exceed payment"
     return
    notes.append(value)
   else:return
   problem=""
  "review":
   if op!="next":return
   if fresh and coach.exam>=0:coach.assess(game,self)
   else:advance_guest(game)

func advance_guest(game):
 guest+=1
 if guest<CUSTOMERS:new_order(game)
 else:
  var done=finish
  finish=Callable()
  stage=""
  if done.is_valid():done.call(game,correct,CUSTOMERS)
  else:game.display("screen/jobs")
  coach=null

func paint(g):
 if stage=="":return
 if stage=="brief":
  TrainingUI.brief(g,self)
  return
 if fresh and coach.checking_help:
  TrainingUI.confirm_help(g,self)
  return
 if fresh and not coach.question.is_empty():
  TrainingUI.question(g,self)
  return
 var assessment=fresh and coach.exam>=0
 g.panel(876,468,("Promotion test" if assessment else "Checkout")+"    ·    Guest %d / %d"%[guest+1,CUSTOMERS],"cash")
 g.txt("First try   %d"%correct,492,35,17,g.TEAL,2,138)
 g.button(517,14,131,43,"Show text" if audio_only else "Audio only",CMD+"audio",g.MINT if audio_only else g.PAPER,"",16)
 g.button(658,14,137,43,"Hide hints" if translated else "Hints",CMD+"zh",g.MINT if translated else g.PAPER,"",16)
 g.card(g.rect(20,69,836,82),g.PAPER,14,1)
 var wrap=not audio_only and line.length()>67
 if wrap:
  var br=line.find(" ",line.length()/2)
  g.txt(line.left(br),37,84,18,g.INK,0,733)
  g.txt(line.substr(br+1),37,107,18,g.INK,0,733)
 else:g.txt("Tap the speaker to listen" if audio_only else line,37,94,21,g.INK,0,733)
 var cue={"scan":"Tap each requested item to scan. Tap again to undo.","pay":"Select bills below, then give the change.","review":"Try saying the change due out loud."}[stage]
 g.txt(translation if translated else cue,37,132 if wrap else 128,16,g.SLATE,0,736)
 g.button(783,82,57,54,"",CMD+"listen",g.GOLD,"sound")
 if stage=="scan":draw_belt(g)
 else:draw_till(g)
 draw_receipt(g)
 var note="First try earns full points"
 if stage=="pay":note="Use the receipt to calculate change"
 if stage=="review":note="First try! Service +1" if clean else "Corrected. Keep practicing."
 var action={"scan":["Check items","confirm"],"pay":["Give change","charge"],"review":["Next guest" if guest<2 else "End shift","next"]}[stage]
 if fresh and stage!="review":
  g.button(20,398,137,53,"Ask Kai",CMD+"help",g.MINT,"chat",17)
  if coach.help[guest]:note=coach.hint(self)
  elif assessment:note="Help forfeits the test bonus. Pay stays the same."
  g.txt(problem if problem!="" else note,171,423,17,g.CORAL if problem!="" else g.TEAL,0,351)
 else:
  if assessment:action[0]="Answer Kai"
  g.txt(problem if problem!="" else note,26,423,18,g.CORAL if problem!="" else g.TEAL,0,504)
 g.button(540,398,316,53,action[0],CMD+action[1],g.TEAL,"",20)

func draw_belt(g):
 g.card(g.rect(20,162,512,222),g.NAVY,16,2)
 var cols=2 if items.size()==4 else 3
 var stride=246 if cols==2 else 164
 for i in 6:
  if i>=2*cols:break
  var x=32+(i%cols)*stride
  var y=173+(i/cols)*104
  var w=stride-6
  if i>=items.size():
   for j in 6:g.card(g.rect(x+9+j*24,y+5,11,87),Color("30555a"),5,0)
   continue
  var item=items[i]
  var on=item in scanned
  g.button(x,y,w,97,"",CMD+"scan:"+str(i),g.MINT if on else g.PAPER)
  if fresh:
   g.ui.draw_texture_rect(Catalog.picture(item),g.rect(x+(w-66)*.5,y+3,66,66),false)
   if deals.has(item):
    g.card(g.rect(x+w-44,y+31,38,21),g.GOLD,6,0)
    g.txt("Sale",x+w-25,y+41,13,g.INK,1)
  else:g.icon_product(item,x+w*.5-9,y+34,69)
  g.txt(products[item][0],x+w*.5,y+78,17,g.INK,1,w-10)
  g.txt("$"+str(products[item][2]),x+w-9,y+20,15,g.TEAL,2)
  if on:
   g.ui.draw_circle(g.origin+Vector2(x+18,y+20),12,g.TEAL)
   g.txt(str(scanned.find(item)+1),x+18,y+19,14,g.WHITE,1)
  if flash_index==i and on and g.time-flash_time<.42:
   var py=y+9+(g.time-flash_time)*174
   g.ui.draw_line(g.origin+Vector2(x+7,py),g.origin+Vector2(x+w-7,py),g.CORAL,3,true)

func draw_receipt(g):
 g.card(g.rect(544,162,312,222),g.PAPER,14,2)
 g.txt("Receipt",561,184,17,g.TEAL)
 var saved=0
 for key in scanned:saved+=deals.get(key,0)
 var count=str(scanned.size())+" items"
 if saved>0:count+=" · Saved $%d"%saved
 g.txt(count,835,184,16,g.TEAL if saved>0 else g.SLATE,2,149)
 g.ui.draw_dashed_line(g.origin+Vector2(560,203),g.origin+Vector2(836,203),g.PALE,2,7)
 if scanned.is_empty():g.txt("Scan items",700,262,18,g.SLATE,1)
 var step=20 if scanned.size()>4 else 24
 for i in scanned.size():
  var goods=products[scanned[i]]
  g.txt(goods[0],562,217+i*step,16,g.INK,0,213)
  g.txt("$"+str(goods[2]),835,217+i*step,16,g.INK,2)
 if applied:
  g.txt("Coupon",562,315,16,g.TEAL)
  g.txt("-$"+str(coupon),835,315,16,g.TEAL,2)
 g.card(g.rect(554,335,291,40),g.NAVY,9,0)
 g.txt("Total",566,354,17,g.CREAM)
 g.txt("$"+str(subtotal(scanned)-(coupon if applied else 0)),833,354,22,g.GOLD,2)

func draw_till(g):
 var playing=stage=="pay"
 g.card(g.rect(20,162,512,222),g.NAVY,16,2)
 g.txt("Paid   $"+str(tender),36,189,20,g.CREAM)
 g.txt("Taken   $"+str(change()),516,189,20,g.GOLD,2)
 for i in NOTES.size():
  var x=32+i*123
  var amount=NOTES[i]
  var color=Color(NOTE_COLORS[i])
  g.button(x,219,117,76,"",CMD+"note:"+str(amount) if playing else "",color)
  g.card(g.rect(x+6,225,105,64),color,10,0,Color("719685"),1)
  g.ui.draw_circle(g.origin+Vector2(x+58,257),28,Color(1,1,1,.37))
  g.txt("$"+str(amount),x+58,256,24,g.INK,1)
  var n=notes.count(amount)
  if n>0:g.txt("×"+str(n),x+106,234,14,g.INK,2)
 if playing:
  if coupon:g.button(32,316,202,50,("Applied   " if applied else "Apply   ")+"-$"+str(coupon),"" if applied else CMD+"coupon",g.MINT if applied else g.GOLD)
  else:g.txt("Due $"+str(tender-due()) if level==0 else "Choose bills",41,342,18,g.MINT)
  g.button(244,316,133,50,"Undo bill",CMD+"undo",g.PAPER,"",16)
  g.button(386,316,133,50,"Reset",CMD+"clear",g.PAPER,"",16)
 else:
  g.txt("Paid $%d   −   Total $%d   =   Change $%d"%[tender,due(),change()],276,341,19,g.MINT,1,461)

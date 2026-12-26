extends RefCounted

const Num=preload("res://scripts/features/learning_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const ROOMS=[["Old Town Loft",260,13,"c57652"],["Pier Garden",430,23,"449a86"],["Sea View",690,34,"497bac"]]
const PRICES=["Long-term","Short-term","Holiday"]
var chosen=0
var ask=""

static func valid(rentals,day):
 if not rentals is Dictionary or rentals.size()>3:return false
 for key in rentals:
  if key not in ["0","1","2"]:return false
  var a=rentals[key]
  if not a is Dictionary or a.size()!=6:return false
  if not Num.integer(a.get("start"),1,day) or not Num.integer(a.get("day"),a.start,day):return false
  if not Num.integer(a.get("tier"),0,2) or not Num.integer(a.get("rate"),0,2):return false
  if not Num.integer(a.get("income"),0,99999999) or not Num.integer(a.get("paid"),0,85):return false
  if a.income>85*(a.day-a.start) or a.paid>a.income:return false
 return true

# Predictable demand gives a choice between guaranteed income and a
# higher weekend price. Renovation improves both rates and occupancy.
static func quote(flat,i,day):
 var rate=int(flat.rate)
 var tier=int(flat.tier)
 var booked=rate==0 or ((int(day)-1)%7>=5) or (int(day)+i)%5<5-rate*2+tier
 var gross=ROOMS[i][2]+tier*4+rate*(5+i*3)
 return gross if booked else 0

static func collect(sim,d):
 for key in d.get("rentals",{}):
  var a=d.rentals[key]
  if a.day>=sim.s.day:continue
  var i=int(key)
  a.day=int(sim.s.day)
  a.paid=quote(a,i,sim.s.day)
  a.income=mini(99999999,int(a.income)+a.paid)
  sim.s.bank+=a.paid
  sim.s.pay+=a.paid
  sim.event(ROOMS[i][0]+("   ·   Deposited $%d in rent"%a.paid if a.paid else "   ·   Vacant today. Try a new price."))

func current(h):return h.data.get("rentals",{}).get(str(chosen),{})

func resale(a):return int(ROOMS[chosen][1]*.8)+int(a.tier)*40

func confirm(h):
 var a=current(h)
 if ask=="buy" and a.is_empty():
  if not h.sim.pay(ROOMS[chosen][1]):return h.toast("Save up a bit more first")
  h.data.get_or_add("rentals",{})[str(chosen)]={"start":int(h.s.day),"day":int(h.s.day),"rate":0,"tier":0,"paid":0,"income":0}
  h.sim.event("Bought rental  ·  "+ROOMS[chosen][0])
 elif ask=="sell" and not a.is_empty():
  h.s.cash+=resale(a)
  h.data.rentals.erase(str(chosen))
  h.sim.event("Sold rental  ·  "+ROOMS[chosen][0])
 elif ask=="upgrade" and not a.is_empty() and a.tier<2:
  if not h.sim.pay(80):return h.toast("Renovations cost $80. Save up first.")
  a.tier+=1
 else:return
 h.save()

func input(h,p):
 if ask!="":
  if Art.yes(p):confirm(h)
  ask=""
  return
 for i in 3:
  if Rect2(16,85+i*116,292,105).has_point(p):
   chosen=i
   return
 var a=current(h)
 if a.is_empty():
  if Rect2(515,345,287,61).has_point(p):ask="buy"
  return
 for i in 3:
  if Rect2(337+i*213,225,202,67).has_point(p):
   a.rate=i
   h.save()
 if Rect2(353,345,287,61).has_point(p) and a.tier<2:ask="upgrade"
 if Rect2(657,345,287,61).has_point(p):ask="sell"

func draw(h):
 for i in 3:
  var r=ROOMS[i]
  var y=85+i*116
  var own=h.data.get("rentals",{}).has(str(i))
  h.box(16,y,292,105,Art.GOLD if chosen==i else Art.SHELL,14)
  h.box(36,y+41,64,50,"e8b580",6)
  h.poly([Vector2(29,y+44),Vector2(68,y+12),Vector2(106,y+44)],r[3])
  h.box(47,y+56,16,18,Art.SHELL,3)
  h.box(71,y+60,17,31,r[3],4)
  h.text(r[0],199,y+35,21,Art.BLUE)
  h.text("Owned" if own else "Buy  $%d"%r[1],199,y+74,17,Art.GREEN)
 var a=current(h)
 var row=ROOMS[chosen]
 h.box(323,85,660,337,Art.SHELL,20)
 h.text(row[0]+"    /    Family property",655,117,24,Art.GREEN)
 if a.is_empty():
  h.text("Earn $%d a day on a long lease. Deposited next morning."%row[2],655,184,21,Art.BLUE)
  h.text("Short stays and holiday rates pay more but risk empty weekdays.",655,236,18,Art.WATER)
  h.text("Rental homes pass on to the next generation.",655,281,17,Art.WOOD)
  h.btn(515,345,287,61,"Buy rental  ·  $%d"%row[1],Art.GOLD)
 else:
  h.text("Level %d    Today $%d    Total $%d    Bank $%d"%[a.tier,a.paid,a.income,h.s.bank],652,159,18,Art.BLUE,600)
  h.text("Pick a rate   ·   Estimated rent for the next seven days",655,201,17,Art.WATER)
  for i in 3:
   var forecast=a.duplicate()
   forecast.rate=i
   var total=0
   for n in range(1,8):total+=quote(forecast,chosen,h.s.day+n)
   h.btn(337+i*213,225,202,67,PRICES[i]+"   "+str(total),Art.GOLD if a.rate==i else "cce8d4")
  h.text("Tomorrow $%d   ·   Upgrades boost rent and occupancy"%quote(a,chosen,h.s.day+1),654,317,17,Art.WATER)
  h.btn(353,345,287,61,"Upgrade  ·  $80" if a.tier<2 else "Max level","bae1cd" if a.tier<2 else Art.PAPER)
  h.btn(657,345,287,61,"Sell  ·  Get $%d"%resale(a),Art.PAPER)
 if ask=="buy":Art.confirm(h,"Buy "+row[0]+"?","Pay $%d and collect rent starting tomorrow"%row[1])
 elif ask=="sell":Art.confirm(h,"Sell "+row[0]+"?","Get $%d, stop collecting rent and clear this ledger"%resale(a))
 elif ask=="upgrade":Art.confirm(h,"Renovate "+row[0]+"?","Pay $80 to earn $4 more per occupied day")

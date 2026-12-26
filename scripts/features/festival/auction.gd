extends RefCounted

const Num=preload("res://scripts/features/learning_book.gd")
const Art=preload("res://scripts/features/festival/auction_art.gd")
const NAMES=["Old alarm clock","Desk lamp","Enamel kettle","Wooden sailboat","Film camera","Record player","Sunset vase","Model racer","Brass clock","Sapphire ring","Golden cat","Bay crown"]
const VALUES=[18,24,33,46,63,82,110,144,185,248,360,525]
const HINT=["Light box","Fragile","Brass lock"]
const SITES=["Dock warehouse","Backstage","Lighthouse studio"]
const BOXES=[Vector2(151,165),Vector2(378,143),Vector2(595,171),Vector2(239,314),Vector2(486,307)]
const START=500
const STEP=20
var ids=[]
var kinds=[]
var caps=[]
var seen=-1
var offer=0
var lead=-1
var rival=0
var shop=false
var selected=0
var mode="bid"
var tick_bid=0.
var last_bid=""
var note=""
var site=0
var withdrawn=false


static func valid(d):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not Num.integer(d.get("cash"),0,99999999) or not Num.integer(d.get("won"),0,999999):return false
 if not Num.integer(d.get("catalog"),0,4095) or not d.get("stock") is Array or d.stock.size()!=12:return false
 for i in 12:
  if not Num.integer(d.stock[i],0,9999999):return false
  if d.stock[i]>0 and not (int(d.catalog)&(1<<i)):return false
 if not d.has("lot"):return d.size()==4
 var lot=d.lot
 if d.size()!=5 or not lot is Dictionary or lot.size()!=4:return false
 if not Num.integer(lot.get("price"),20,5000) or not Num.integer(lot.get("site"),0,2):return false
 if not Num.integer(lot.get("mask"),0,31) or not lot.get("ids") is Array or lot.ids.size()!=5:return false
 for i in lot.ids:
  if not Num.integer(i,0,11):return false
 return true

var live=preload("res://scripts/features/festival/auction_stage.gd").new()
func mount(_h,g):live.mount(g)
func release():live.release()

func start(h):
 var d=h.data
 if d.is_empty():
  d.merge({"cash":START,"stock":[0,0,0,0,0,0,0,0,0,0,0,0],"catalog":0,"won":0})
 if d.has("lot"):
  site=int(d.lot.site)
  ids=d.lot.ids.duplicate()
  offer=int(d.lot.price)
  mode="open"
  for i in ids:kinds.append(0 if i<4 else (1 if i<8 else 2))
  return
 site=randi_range(0,2)
 var estimate=0
 for i in 5:
  var level=randi_range(0,99)
  var rarity=2 if level<12 else (1 if level<52 else 0)
  var item=rarity*4+randi_range(0,3)
  ids.append(item)
  # A lock or a fragile label is only a clue, never a guarantee.
  var hint=rarity if randf()>.22 else randi_range(0,2)
  kinds.append(hint)
  estimate+=[30,86,200][hint]
 var factor=clampf(estimate*.76,105,700)
 offer=20*maxi(1,floori(factor*.012))
 caps=[int(factor*randf_range(.57,1.10)),int(factor*randf_range(.67,1.35))]
 last_bid="Opening bid · %d tickets"%offer
 note="Tap a box for one free peek"

func bid(_h,amount):
 offer=amount
 lead=2
 tick_bid=.84
 last_bid="My bid · %d tickets"%offer
 note="Waiting for two bidders…"

func tick(h,dt):
 if tick_bid<=0:return
 tick_bid=maxf(0.,tick_bid-dt)
 if tick_bid>0:return
 for k in 2:
  var j=(rival+k)%2
  if caps[j]>=offer+STEP:
   offer+=STEP
   lead=j
   rival=1-j
   last_bid=("Tao" if j==0 else "Mia")+" bid %d tickets"%offer
   note="Bid again or pass on this lot"
   return
 # Charge once and save the sealed lot BEFORE any reveal. Reopening the
 # cabinet resumes that same lot even if the application was terminated.
 mode="open"
 var d=h.data
 d.cash-=offer
 d.lot={"ids":ids.duplicate(),"site":site,"price":offer,"mask":0}
 h.save()

func opened(h,i):
 return h.done or (int(h.data.lot.mask)&(1<<i))!=0

func total():
 var n=0
 for i in ids:n+=VALUES[i]
 return n

func settle(h,keep):
 var d=h.data
 if not d.has("lot") or d.lot.mask!=31:return
 var value=total()
 for i in ids:
  d.catalog=int(d.catalog)|(1<<int(i))
  if keep:d.stock[i]=mini(9999999,int(d.stock[i])+1)
 if not keep:d.cash=mini(99999999,int(d.cash)+value)
 d.won=mini(999999,int(d.won)+1)
 d.erase("lot")
 var gain=value-offer
 var result="Profit %d"%gain if gain>=0 else "Loss %d"%-gain
 h.finish(maxi(0,gain),("In store" if keep else "Sold")+"  ·  Worth %d tickets, %s tickets"%[value,result])

func resale(h,index):
 # The customer looks for one type of product at a premium on each
 # completed warehouse purchase. Browsing or restarting cannot reroll it.
 var wanted=(int(h.data.won)+3)%12
 return roundi(VALUES[index]*(1.5 if wanted==index else 1.))

func stop(h):
 if mode!="bid" or tick_bid>0:return
 h.data.cash=mini(99999999,int(h.data.cash)+35)
 withdrawn=true
 h.finish(0,"Passed! Dock work earned you 35 tickets.")

func input(h,kind,p):
 if kind!="down" or tick_bid>0:return
 var d=h.data
 if shop:
  if Rect2(767,350,203,62).has_point(p):
   shop=false
  elif Rect2(767,261,203,65).has_point(p) and d.stock[selected]>0:
   d.stock[selected]-=1
   d.cash=mini(99999999,int(d.cash)+resale(h,selected))
   h.save()
  else:
   for j in 12:
    if Art.shelf(j).has_point(p):selected=j
  return
 if mode=="bid":
  if Rect2(765,77,210,50).has_point(p):
   shop=true
   return
  if Rect2(766,365,210,61).has_point(p):
   stop(h)
   return
  for i in 2:
   if Rect2(766,214+i*72,210,60).has_point(p):
    var price=(offer if lead<0 else offer+STEP)+i*40
    if d.cash>=price:bid(h,price)
    else:note="Low on tickets? Sell stock or work at the docks."
    return
  if seen<0:
   for i in 5:
    if Art.crate(BOXES[i]).has_point(p):
     seen=i
     note="Found %s worth %d tickets. The lot includes four more boxes."%[NAMES[ids[i]],VALUES[ids[i]]]
     return
 else:
  if d.lot.mask==31:
   if Rect2(766,225,208,69).has_point(p):settle(h,false)
   elif Rect2(766,315,208,69).has_point(p):settle(h,true)
   return
  for i in 5:
   if Art.crate(BOXES[i]).has_point(p) and not int(d.lot.mask)&(1<<i):
    d.lot.mask=int(d.lot.mask)|(1<<i)
    h.save()
    return

func draw(h):
 var d=h.data
 h.box(0,0,1000,450,"3e3442")
 h.text("Tickets  %d"%d.cash,871,38,23,"ffda83",216)
 if shop:
  Art.store(h,self)
  return
 if live.host:live.show(h,self)
 else:Art.warehouse(h,self)
 if mode=="bid":
  h.btn(765,77,210,50,"My thrift shop","fff1d9")
  h.text(last_bid,870,168,21,"fff4df",223)
  for i in 2:
   var price=(offer if lead<0 else offer+STEP)+i*40
   h.btn(766,214+i*72,210,60,("Bid  " if i==0 else "Jump to  ")+str(price),"ffca52" if d.cash>=price and tick_bid<=0 else "baacab")
  h.btn(766,365,210,61,"Pass & work  +35","b5e2d3")
  h.text(note,370,417,19,"fff6dd",680)
 else:
  var open=0
  var cash=0
  for i in 5:
   if opened(h,i):
    open+=1
    cash+=VALUES[ids[i]]
  h.text("Sold for %d tickets"%offer,870,101,21,"ffefc2")
  h.text("Opened %d / 5"%open,870,153,19,"ffefc2")
  h.text("Worth %d tickets"%cash,870,190,19,"b6f6dd")
  if open==5:
   h.btn(766,225,208,69,"Sell all")
   h.btn(766,315,208,69,"Stock all","b5e2d3")
   h.text("Stock items for better offers. Winning bids fill your catalog.",370,417,18,"fff6dd")
  else:
   h.text("Tap a box to open it",870,279,21,"ffefc2")
   h.text("Resume anytime",870,315,17,"f9c67c")
   h.text("It's all yours! Which box holds the best find?",370,417,19,"fff6dd")

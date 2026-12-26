extends RefCounted

# Money moves out of cash into an optional family envelope. A signed plan
# only takes effect on the validated successor copy in daily_legacy.
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Daily=Legacy.Book
const Num=Daily.Learning
const A=preload("res://scripts/features/lights/visit_art.gd")
const KEY="bequest"
const RATES=[0,10,25]
const SHARES=[0,25,50]
const AMOUNTS=[10,50,100]
const LOG=["Set aside","Returned to wallet","From earnings","Paid to bank","Inheritance payment"]
const MAXIMUM=9999999
var hot=[]
var tab=0
var amount=1
var page=0

static func fresh():
 return {"pot":0,"rate":0,"share":0,"staged":false,"left":0,"due":0,"date":0,"log":[]}

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=8 or not d.has_all(fresh().keys()):return false
 if not d.staged is bool or not Num.integer(d.rate,0,2) or not Num.integer(d.share,0,2):return false
 if not Num.integer(d.pot,0,MAXIMUM) or not Num.integer(d.left,0,MAXIMUM):return false
 if not Num.integer(d.due,0,2) or (d.due==0)!=(d.left==0) or d.left<d.due:return false
 if not Num.integer(d.date,0,s.day) or not d.log is Array or d.log.size()>12:return false
 var last=int(s.day)
 for line in d.log:
  if not line is Array or line.size()!=3 or not Num.integer(line[0],1,last):return false
  if not Num.integer(line[1],0,LOG.size()-1) or not Num.integer(line[2],1,MAXIMUM):return false
  last=int(line[0])
 return true

static func note(d,day,kind,value):
 if value<=0:return
 d.log.push_front([int(day),kind,int(value)])
 if d.log.size()>12:d.log.pop_back()

static func move(sim,value):
 var s=sim.s
 if not sim.is_solo() or sim.source=="blocked" or not Num.integer(value,-MAXIMUM,MAXIMUM) or value==0:return false
 var d=read(s)
 var balance=int(d.get("pot",0))+int(value)
 if balance<0 or balance>MAXIMUM or s.cash<value:return false
 d=sim.extension_state("lights").get_or_add(KEY,{})
 var old=d.duplicate(true)
 var cash=s.cash
 if d.is_empty():d.merge(fresh())
 d.pot=balance
 s.cash-=int(value)
 note(d,s.day,0 if value>0 else 1,absi(value))
 sim.dirty=true
 sim.save()
 if sim.local and not sim.saved:
  d.clear()
  d.merge(old)
  s.cash=cash
  return false
 return true

static func preview(s):
 var d=read(s)
 var kids=[]
 var heir=Legacy.heir(s)
 for child in Legacy.Kids.profiles(s):
  if child.name!=heir:kids.append(child.name)
 var total=int(d.get("pot",0))
 var gift=0 if kids.is_empty() else total*SHARES[int(d.get("share",0))]/100/kids.size()
 var net=total-gift*kids.size()
 var later=(net/3)*2 if d.get("staged",false) else 0
 return {"heir":heir,"total":total,"names":kids,"each":gift,"now":net-later,"later":later}

static func summary(s):
 var p=preview(s)
 if not p.total:return "Keep homes, savings, pets, jobs, diaries and progress."
 var line="Fund to "+p.heir+"    $%d now"%p.now
 if p.later:line+=" + $%d on each of the next 2 days"%(p.later/2)
 if p.each:line+="    ·    Other children   $%d each"%p.each
 return line

static func pass_on(s,candidate,history):
 var old=read(s)
 if old.is_empty():return
 var plan=preview(s)
 var d=fresh()
 d.left=plan.later
 d.due=2 if d.left else 0
 d.date=int(s.day)
 candidate.bank+=plan.now+int(old.left)
 note(d,s.day,3,plan.now)
 note(d,s.day,4,old.left)
 history[KEY]=plan
 candidate.extensions.lights[KEY]=d

# Called once after the clock rolls over, using the previous day's pay.
static func overnight(sim,pay):
 var s=sim.s
 var d=read(s)
 if d.is_empty() or d.date>=s.day:return
 d.date=int(s.day)
 if d.due:
  var part=int(d.left)/int(d.due)
  d.left-=part
  d.due-=1
  s.bank+=part
  note(d,s.day,4,part)
  sim.event("Family Fund  ·  $%d added to savings."%part)
 var saving=mini(int(pay)*RATES[d.rate]/100,mini(int(s.cash)-100,MAXIMUM-int(d.pot)))
 if saving>0:
  s.cash-=saving
  d.pot+=saving
  note(d,s.day,2,saving)
  sim.event("Family Fund  ·  Saved $%d from yesterday's pay."%saving)

func start(_h):pass
func tick(_h,_dt):pass

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var n=b[2]
  hot.clear()
  match b[1]:
   "tab":
    tab=n
    page=0
   "amount":amount=n
   "transfer":
    var value=AMOUNTS[amount] if n>0 else -mini(AMOUNTS[amount],int(h.data.get("pot",0)))
    if move(h.sim,value):h.toast("Family balance   $%d"%h.data.pot)
    else:h.toast("Transfer failed. Check your balance and save.")
   "rate","share","staged":
    if h.data.is_empty():h.data.merge(fresh())
    h.data[b[1]]=n
    h.save()
   "next":page=maxi(0,page+n)
   "album":h.action.call("album",0)
  return

func btn(h,x,y,w,height,label,op,n,bg=A.MINT):
 h.btn(x,y,w,height,label,bg,A.PAPER if bg==A.SEA else A.INK,18)
 hot.append([Rect2(x,y,w,height),op,n])

func draw(h):
 hot.clear()
 var d=h.data if not h.data.is_empty() else fresh()
 h.box(0,0,1000,450,"f1e8d6")
 A.card(h,14,13,326,421,A.SEA)
 var x=177
 h.text("Generation %d   ·   "%(Daily.read(h.s).get("archive",[]).size()+1)+Daily.name_of(h.s),x,45,21,A.PAPER,295)
 # A cedar savings box, stacked coins and a sealed family letter.
 h.oval(x,189,103,14,"173944")
 h.box(x-78,110,156,79,"b56e43",11)
 h.box(x-85,101,170,24,"e59a57",10)
 for i in 2:
  h.box(x-58+i*105,101,12,87,A.GOLD,3)
 A.letter(h,x,94)
 h.box(x-13,119,26,30,A.GOLD,5)
 h.dot(x,130,5,"925535")
 h.box(x-2,132,4,8,"925535")
 for i in 3+mini(6,int(d.pot)/25):
  h.oval(x+73,187-i*5,21,7,"d87d26")
  h.oval(x+73,185-i*5,21,6,"ffde6a")
 h.text("Family Fund",x,226,19,A.MINT)
 h.text("$%d"%d.pot,x,269,40,A.GOLD,299)
 for i in 3:
  h.text(["Wallet","Bank","Still to inherit"][i],98,322+i*40,18,A.PAPER,143)
  h.text("$%d"%[h.s.cash,h.s.bank,d.left][i],248,322+i*40,21,A.PAPER,131)
 A.card(h,354,13,632,421)
 for i in 3:btn(h,368+i*202,25,192,47,["Savings","Inheritance","Records"][i],"tab",i,A.SEA if tab==i else "e6eee5")
 if tab==0:
  h.text("Move money between your wallet and the fund",669,109,21,A.INK,588)
  for i in 3:btn(h,373+i*200,137,190,47,"$%d"%AMOUNTS[i],"amount",i,A.GOLD if amount==i else "f1e8d6")
  btn(h,373,199,288,53,"Set aside","transfer",1)
  var action="Withdraw $%d"%d.pot if d.pot>0 and d.pot<AMOUNTS[amount] else "Withdraw"
  btn(h,675,199,288,53,action,"transfer",-1,A.PEACH)
  h.text("Save a share of each day's pay",669,291,21,A.INK)
  for i in 3:btn(h,373+i*200,316,190,47,["Off","10%","25%"][i],"rate",i,A.SEA if d.rate==i else "e6eee5")
  h.text("Automatic savings leave at least $100 in your wallet.",669,399,17,A.TEAL,575)
 elif tab==1:
  var a=preview(h.s)
  h.text("Heir   ·   "+a.heir+"     /     Choose an adult heir in Family Tree",669,103,19,A.INK,590)
  h.text("Gifts to other children   ·   Split equally if any",669,148,18,A.TEAL)
  for i in 3:btn(h,373+i*200,169,190,43,["None","25%","50%"][i],"share",i,A.GOLD if d.share==i else "f1e8d6")
  btn(h,373,230,288,46,"One deposit","staged",false,A.SEA if not d.staged else "e6eee5")
  btn(h,675,230,288,46,"Over three days","staged",true,A.SEA if d.staged else "e6eee5")
  h.text(a.heir+" gets $%d on handover"%a.now+(" and $%d per day for two days."%(a.later/2) if a.later else "."),669,308,19,A.INK,590)
  var others="No other children. All funds go to the heir."
  if not a.names.is_empty():others=", ".join(a.names)+"   ·   $%d each as a permanent gift"%a.each
  h.text(others,669,337,17,A.RUST,584)
  btn(h,373,363,590,50,"Review in Family Album   ·   Pass on at 70","album",0)
 else:
  var archive=Daily.read(h.s).get("archive",[])
  var lines=[]
  for row in archive:
   var gift=row.memories.get(KEY,{})
   if not gift is Dictionary or not gift.has_all(["each","names","total","now","later"]):continue
   if not Num.integer(gift.now,0,MAXIMUM) or not Num.integer(gift.later,0,MAXIMUM):continue
   if not gift.names is Array or not Num.integer(gift.each,0,MAXIMUM) or not Num.integer(gift.total,1,MAXIMUM):continue
   if gift.names.size()>2 or not gift.names.all(func(n):return n is String and n.length()<=24):continue
   lines.push_front("Day %d   ·   %s left $%d to %s"%[row.day,row.name,int(gift.now)+int(gift.later),row.heir]+("   ·   $%d each to "%gift.each+", ".join(gift.names) if gift.each else ""))
  for row in d.log:lines.append("Day %d   ·   "%row[0]+LOG[row[1]]+"    $%d"%row[2])
  if lines.is_empty():h.text("Transfers and gifts will appear here.",669,239,21,A.TEAL)
  for i in mini(6,lines.size()-page*6):
   if i%2==0:h.box(372,90+i*43,596,43,"eef1e3",9)
   h.text(lines[page*6+i],670,111+i*43,17,A.INK,572)
  if page:btn(h,380,366,196,48,"Newer","next",-1)
  if (page+1)*6<lines.size():btn(h,758,366,196,48,"Older","next",1)

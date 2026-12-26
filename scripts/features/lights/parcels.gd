extends "res://scripts/features/lights/outing_panel.gd"
const SKY="cde9ec"
const MIST="e7f4ee"
const SEA="7ebbc0"
const SAND="ead9b7"
const WOOD="b58463"
const SAGE="7bb396"
const TIERS=["Weathered","Fresh Trim","Bay Jewel"]
const HOMES=[
 {"name":"Clam Pier Nook","desc":"Shingled boathouse over calm shallows","base":240,"reno":90,"rent":14,"step":7,"ten":["Mina","Pip"]},
 {"name":"Cedar Bluff Cabin","desc":"Timber hearth perched above pine coves","base":360,"reno":120,"rent":20,"step":9,"ten":["Otis","Fern"]},
 {"name":"Lantern Point Villa","desc":"Pastel headland villa with cupola light","base":520,"reno":160,"rent":28,"step":12,"ten":["Cleo","Bram"]}
]
var sel=-1
var confirm_sell=false
var pending=""
var tenant=0
var lots=[]
func mount(_h,g):
 for i in 3:
  var lot=preload("res://scripts/features/lights/town_stage.gd").new()
  lot.mount(g)
  lots.append(lot)
func release():
 for lot in lots:lot.release()
 lots.clear()

func start(h):
 sel=-1
 confirm_sell=false
 if h.data.is_empty():
  var list=[]
  for i in 3:
   list.append({"own":0,"tier":0,"rent":0,"bought":0,"paid":0,"tenant":0})
  h.data.merge({"homes":list,"earned":0,"sales":0})
func back(_h):
 hot=[]
 if pending!="":
  pending=""
  return true
 if confirm_sell:
  confirm_sell=false
  return true
 if sel>=0:
  sel=-1
  return true
 return false
static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=3 or not d.get("homes") is Array or d.homes.size()!=3:return false
 if not Num.integer(d.get("earned"),0,mini(999999,(s.day-1)*118)):return false
 if not Num.integer(d.get("sales"),0,mini(9999,s.day*29)):return false
 for it in d.homes:
  if not it is Dictionary or it.size()!=6:return false
  for key in ["own","rent","tenant"]:
   if not Num.integer(it.get(key),0,1):return false
  if not Num.integer(it.get("tier"),0,2) or not Num.integer(it.get("bought"),0,s.day) or not Num.integer(it.get("paid"),0,s.day):return false
  if not it.own:
   if it.tier or it.rent or it.bought or it.paid or it.tenant:return false
  elif not it.bought or it.paid<it.bought:return false
  if not it.rent and (it.tenant or it.paid!=it.bought):return false
 return true

func market_pct(day,idx):
 return clampi(int(round(sin(float(day)*(0.72+float(idx)*0.37)+float(idx)*2.1)*12.0)),-12,12)
func pct_str(p):
 return "+%d%%"%p if p>0 else "%d%%"%p
func quote(day,idx):
 return HOMES[idx]["base"]+int(round(float(HOMES[idx]["base"])*float(market_pct(day,idx))/100.0))
func daily_rent(idx,tier):
 return HOMES[idx]["rent"]+tier*HOMES[idx]["step"]
func due_days(home,day):
 return clampi(day-int(home["paid"]),0,7) if int(home["own"])==1 and int(home["rent"])==1 else 0
func resale_offer(home,day,idx):
 var q=quote(day,idx)
 var tier=clampi(int(home["tier"]),0,2)
 var reno=HOMES[idx]["reno"]
 var offer=int(floor(float(q+tier*int(floor(float(reno)*0.7)))*0.92))
 if day<=int(home["bought"]):
  offer=mini(offer,int(floor(float(q)*0.85))+tier*int(floor(float(reno)*0.5)))
 return clampi(offer,50,850)
func tenant_of(home,day,idx):
 return HOMES[idx].ten[int(home.tenant) if home.rent else tenant]
func draw(h):
 hot=[]
 if h.data.is_empty():
  start(h)
 var t=h.time
 var day=maxi(1,int(h.s.day))
 h.box(0,0,1000,450,SKY)
 h.box(0,88,1000,72,MIST)
 h.oval(910,104,28+sin(t*1.5)*2.5,28+sin(t*1.5)*2.5,"fff4cc66")
 h.dot(910,104,17,"ffe39e")
 for k in 2:
  var cx=fmod(140.0+k*460.0+t*(9.0+k*4.0),1120.0)-60.0
  h.oval(cx,98.0+k*22.0,34,12,MILK)
  h.oval(cx+22,101.0+k*22.0,22,9,MILK)
 h.oval(170,158,190,32,SAGE)
 h.oval(810,162,210,34,MINT)
 h.box(0,154,1000,94,SEA)
 wave(h,20,180,440,t)
 wave(h,520,206,450,t+1.4)
 h.box(0,242,1000,208,SAND)
 h.line(0,242,1000,242,MILK,3)
 var owned=0
 for it in h.data["homes"]:
  owned+=int(it["own"])
 h.box(24,12,952,54,INK,16)
 h.text("BAY REALTY",126,30,21,GOLD,190)
 h.text("Maple Bay Investment Cottages",152,51,12,MINT,240)
 var pills=[[299,142,"Owned   %d / 3"%owned],[450,165,"Rent   $%d"%int(h.data["earned"])],[624,152,"Resales   %d"%h.data.sales],[785,177,"Cash   $%d"%h.s.cash]]
 for p in pills:
  h.box(p[0],20,p[1],38,TEAL,11)
  h.text(p[2],p[0]+p[1]/2,39,15,MILK,p[1]-10)
 if pending!="" and sel>=0:
  preview(h,sel,day)
 elif confirm_sell and sel>=0:
  draw_confirm(h,sel,day)
 elif sel>=0:
  draw_detail(h,sel,day)
 else:
  draw_overview(h,day)
func draw_overview(h,day):
 for i in 3:
  var x=24+i*324
  var cx=x+152
  var home=h.data["homes"][i]
  var own=int(home["own"])
  var tier=int(home["tier"])
  var rent=int(home["rent"])
  var ps=pct_str(market_pct(day,i))
  var days=due_days(home,day)
  var due=days*daily_rent(i,tier)
  h.box(x,78,304,358,INK,18)
  h.box(x+3,81,298,352,MILK,15)
  h.box(x+14,92,276,132,MIST,12)
  if lots:lots[i].parcel(h,self,i,tier,rent,Rect2(x+14,92,276,132))
  else:draw_home(h,i,cx,178,1.0,tier,rent,h.time)
  var tc=CORAL if own==0 else (GOLD if due>0 else (TEAL if rent==1 else MINT))
  var tag="FOR SALE" if own==0 else ("RENT DUE" if due>0 else ("LEASED" if rent==1 else "VACANT"))
  h.box(x+190,98,92,24,tc,8)
  h.text(tag,x+236,110,12,MILK if tc==TEAL else INK,84)
  h.text(HOMES[i]["name"],cx,242,18,INK,274)
  h.text("Market %s today"%ps if own==0 else "%s   ·   Tier %d/2"%[TIERS[tier],tier],cx,264,13,TEAL,274)
  h.box(x+14,278,276,86,PAPER,10)
  if own==0:
   var q=quote(day,i)
   h.text("Quote: $%d"%q,cx,300,18,INK,260)
   h.text("Rent: $%d-$%d/day"%[daily_rent(i,0),daily_rent(i,2)],cx,325,13,TEAL,260)
   h.text("Renovate: $%d / tier"%HOMES[i]["reno"],cx,347,13,INK,260)
   button(h,x+14,376,276,46,"Inspect & Buy ($%d)"%q,"open",i,GOLD,16)
  else:
   h.text("Resale Offer: $%d (%s)"%[resale_offer(home,day,i),ps],cx,300,15,INK,260)
   h.text("Tenant %s   ·   $%d/day"%[tenant_of(home,day,i),daily_rent(i,tier)] if rent==1 else "Vacant   ·   $%d/day potential"%daily_rent(i,tier),cx,325,13,TEAL,260)
   h.text("Collect $%d (%d days)"%[due,days] if due>0 else ("Paid today   ·   Due tomorrow" if rent==1 else "Sign lease for daily rent"),cx,347,13,INK,260)
   button(h,x+14,376,276,46,"Manage   ·   Collect $%d"%due if due>0 else "Manage Cottage","open",i,GOLD if due>0 else TEAL,16)
func draw_detail(h,idx,day):
 var home=h.data["homes"][idx]
 var own=int(home["own"])
 var tier=int(home["tier"])
 var rent=int(home["rent"])
 var ps=pct_str(market_pct(day,idx))
 var days=due_days(home,day)
 var due=days*daily_rent(idx,tier)
 h.box(24,78,440,358,INK,18)
 h.box(27,81,434,352,MILK,15)
 h.box(42,96,404,200,MIST,14)
 if lots:lots[0].parcel(h,self,idx,tier,rent,Rect2(42,96,404,200))
 else:draw_home(h,idx,244,224,1.35,tier,rent,h.time)
 h.text(HOMES[idx]["name"],244,318,22,INK,400)
 h.text(HOMES[idx]["desc"],244,344,14,TEAL,400)
 button(h,42,376,180,46,"All Cottages","close",null,MINT,16)
 h.box(234,376,212,46,PAPER,10)
 h.text("Market: %s today"%ps,340,391,13,INK,200)
 h.text("Condition: %s"%TIERS[tier],340,409,13,TEAL,200)
 h.box(480,78,496,358,INK,18)
 h.box(483,81,490,352,MILK,15)
 h.box(498,96,460,114,PAPER,12)
 if own==0:
  var q=quote(day,idx)
  h.text("Asking Price: $%d (%s vs $%d)"%[q,ps,HOMES[idx]["base"]],728,120,17,INK,440)
  h.text("Rent: $%d/day base   ·   Up to $%d/day"%[daily_rent(idx,0),daily_rent(idx,2)],728,152,14,TEAL,440)
  h.text("Upgrades: 2 tiers ($%d each)   ·   30m closing"%HOMES[idx]["reno"],728,184,13,INK,440)
  h.text("Quotes shift each morning. Rent accrues daily once leased.",728,254,14,TEAL,440)
  button(h,498,292,460,54,"Buy Cottage   ·   $%d (30m)"%q,"buy",idx,GOLD,18)
  h.text("Your current home and any other rentals stay unchanged.",728,382,15,INK,440)
 else:
  var off=resale_offer(home,day,idx)
  h.text("Tier %d/2 (%s)   ·   Rent: $%d/day"%[tier,TIERS[tier],daily_rent(idx,tier)],728,120,16,INK,440)
  h.text("Tenant: %s   ·   Due: $%d (%dd)"%[tenant_of(home,day,idx),due,days] if rent==1 else "Status: Vacant   ·   Lease to start daily rent",728,152,14,TEAL,440)
  h.text("Resale Offer: $%d (%s%s)"%[off,ps,", same-day fee" if day<=int(home["bought"]) else ""],728,184,14,INK,440)
  if tier<2:
   button(h,498,228,222,54,"Renovate   $%d"%HOMES[idx]["reno"],"preview",idx,GOLD,16)
  else:
   h.box(498,228,222,54,PAPER,12)
   h.text("Fully Renovated",609,255,15,TEAL,204)
  if rent==0:
   button(h,736,228,222,54,"Lease to %s (25m)"%tenant_of(home,day,idx),"lease",idx,TEAL,16)
  elif due>0:
   button(h,736,228,222,54,"Collect $%d (15m)"%due,"collect",idx,GOLD,16)
  else:
   h.box(736,228,222,54,PAPER,12)
   h.text("Rent Paid Today",847,255,15,TEAL,204)
  h.box(498,296,460,48,PAPER,10)
  var tip="Collect overdue rent before renovating (7d cap)." if due>0 else ("Bought today: early resale carries a closing penalty." if day<=int(home["bought"]) else "Rent accrues for 7 days. Selling resets upgrades.")
  if not rent:
   button(h,498,292,460,52,"Next applicant   ·   "+HOMES[idx].ten[1-tenant],"tenant",idx,MINT,16)
  else:h.text(tip,728,320,15,INK,440)
  button(h,498,358,460,54,"Review Resale Offer   ·   $%d"%off,"ask_sell",idx,CORAL,17)
func preview(h,idx,_day):
 var home=h.data.homes[idx]
 var level=int(home.tier)
 for i in 2:
  var x=45+i*467
  h.box(x,86,442,232,MILK,17)
  h.box(x+15,99,412,154,MIST,12)
  if lots:lots[i].parcel(h,self,idx,level+i,home.rent,Rect2(x+15,99,412,154))
  else:draw_home(h,idx,x+221,191,1.16,level+i,home.rent,h.time)
  h.text(("Now" if not i else "After")+"   ·   "+TIERS[level+i],x+221,270,20,INK,412)
  h.text("Rent   $%d per day"%daily_rent(idx,level+i),x+221,298,17,TEAL)
 h.text("Upgrades raise future rent and resale value.",500,345,18,INK)
 button(h,145,368,289,56,"Cancel","cancel",null,MINT)
 button(h,464,368,386,56,"Renovate   $%d   ·   40 min"%HOMES[idx].reno,"reno",idx,GOLD)

func draw_confirm(h,idx,day):
 var home=h.data["homes"][idx]
 var off=resale_offer(home,day,idx)
 var due=due_days(home,day)*daily_rent(idx,int(home["tier"]))
 h.box(190,94,620,326,INK,18)
 h.box(194,98,612,318,MILK,15)
 h.box(212,114,576,46,CORAL,12)
 h.text("Confirm Cottage Resale",500,137,20,INK,540)
 h.box(212,174,576,150,PAPER,12)
 h.text("%s (Tier %d/2)"%[HOMES[idx]["name"],int(home["tier"])],500,200,19,INK,540)
 h.text("Net Proceeds: $%d (%s market, after closing fee)"%[off,pct_str(market_pct(day,idx))],500,232,15,TEAL,540)
 var warn="Warning: $%d uncollected rent will be lost!"%due if due>0 else ("Same-day resale includes an early closing penalty." if day<=int(home["bought"]) else "Active lease closes and renovations reset on transfer.")
 h.text(warn,500,266,14,INK,540)
 h.text("Closing takes 20 minutes and cannot be undone.",500,296,13,TEAL,540)
 button(h,212,342,276,54,"Cancel & Keep","cancel_sell",null,MINT,17)
 button(h,512,342,276,54,"Confirm Sale (+$%d)"%off,"sell",idx,CORAL,17)
func draw_home(h,idx,cx,cy,sc,tier,rent,t):
 var lit=GOLD if rent==1 else SKY
 if idx==0:
  h.box(cx-124*sc,cy+14*sc,248*sc,30*sc,SEA,6)
  wave(h,cx-112*sc,cy+28*sc,224*sc,t)
  h.box(cx-70*sc,cy+6*sc,140*sc,8*sc,WOOD)
  h.box(cx-54*sc,cy+14*sc,9*sc,24*sc,WOOD)
  h.box(cx+45*sc,cy+14*sc,9*sc,24*sc,WOOD)
  h.box(cx-48*sc,cy-32*sc,96*sc,38*sc,MINT,4)
  h.poly([Vector2(cx-58*sc,cy-30*sc),Vector2(cx,cy-62*sc),Vector2(cx+58*sc,cy-30*sc)],"4c7d91")
  h.box(cx-34*sc,cy-18*sc,22*sc,24*sc,MILK,4)
  h.dot(cx+18*sc,cy-12*sc,11*sc,INK)
  h.dot(cx+18*sc,cy-12*sc,7*sc,lit)
  h.dot(cx+84*sc,cy+24*sc+sin(t*2.4)*2.5*sc,6*sc,CORAL)
  if tier>=1:
   h.box(cx-38*sc,cy-22*sc,30*sc,6*sc,CORAL,2)
   h.box(cx+4*sc,cy-1*sc,28*sc,6*sc,SAGE,2)
  if tier>=2:
   h.line(cx,cy-62*sc,cx,cy-73*sc,GOLD,2)
   h.dot(cx,cy-73*sc,3.5*sc,GOLD)
 elif idx==1:
  h.oval(cx,cy+24*sc,124*sc,20*sc,SAGE)
  h.box(cx-54*sc,cy+2*sc,108*sc,12*sc,"4c7d91",3)
  h.box(cx-50*sc,cy-34*sc,100*sc,36*sc,WOOD,3)
  h.box(cx+22*sc,cy-60*sc,14*sc,22*sc,"d98066",2)
  for k in 2:
   var dy=fmod(t*12.0+k*8.0,16.0)
   h.dot(cx+29*sc+sin(t+k)*3*sc,cy-62*sc-dy*sc,(3.2+dy*0.14)*sc,MILK)
  h.poly([Vector2(cx-62*sc,cy-32*sc),Vector2(cx,cy-58*sc),Vector2(cx+62*sc,cy-32*sc)],"d98066")
  h.box(cx-10*sc,cy-18*sc,20*sc,22*sc,PAPER,3)
  h.box(cx-38*sc,cy-22*sc,18*sc,14*sc,lit,2)
  h.box(cx+20*sc,cy-22*sc,18*sc,14*sc,lit,2)
  if tier>=1:
   h.poly([Vector2(cx-92*sc,cy+14*sc),Vector2(cx-76*sc,cy-24*sc),Vector2(cx-60*sc,cy+14*sc)],TEAL)
   h.line(cx-52*sc,cy+2*sc,cx+52*sc,cy+2*sc,MILK,2)
  if tier>=2:
   h.box(cx-10*sc,cy-46*sc,20*sc,12*sc,MILK,2)
   h.dot(cx,cy-40*sc,4*sc,GOLD)
 else:
  h.box(cx-124*sc,cy+22*sc,248*sc,22*sc,SEA,6)
  wave(h,cx-112*sc,cy+33*sc,224*sc,t+1.1)
  h.oval(cx,cy+22*sc,96*sc,16*sc,SAND)
  h.box(cx-54*sc,cy-34*sc,108*sc,48*sc,CORAL,5)
  h.box(cx-58*sc,cy-12*sc,116*sc,6*sc,MILK,2)
  h.box(cx-16*sc,cy-54*sc,32*sc,20*sc,MILK,3)
  h.oval(cx,cy-54*sc,20*sc,12*sc,TEAL)
  h.oval(cx,cy-45*sc,(12+sin(t*2.6)*3)*sc,8*sc,"ffcb6888")
  h.dot(cx,cy-45*sc,5*sc,GOLD)
  h.box(cx-11*sc,cy-6*sc,22*sc,20*sc,MILK,6)
  h.box(cx-40*sc,cy-28*sc,18*sc,12*sc,lit,2)
  h.box(cx+22*sc,cy-28*sc,18*sc,12*sc,lit,2)
  if tier>=1:
   h.oval(cx-78*sc,cy-4*sc,10*sc,22*sc,TEAL)
   h.oval(cx+78*sc,cy-4*sc,10*sc,22*sc,TEAL)
  if tier>=2:
   h.box(cx-68*sc,cy-8*sc,14*sc,22*sc,MILK,3)
   h.dot(cx,cy-68*sc,4*sc,GOLD)
func act(h,op,v):
 if op=="cancel":
  pending=""
  return
 if op=="cancel_sell":
  confirm_sell=false
  return
 if confirm_sell and op!="sell":return
 if pending!="" and op!="reno":return
 if op=="close":
  sel=-1
  confirm_sell=false
  return
 if not Num.integer(v,0,2):
  return
 var idx=int(v)
 var home=h.data["homes"][idx]
 var day=maxi(1,int(h.s.day))
 var own=int(home["own"])
 if op!="open" and idx!=sel:return
 if op=="open":
  tenant=(day+idx)%2
  sel=idx
  confirm_sell=false
 elif op=="ask_sell" and own==1:
  sel=idx
  confirm_sell=true
 elif op=="buy" and own==0:
  var cost=quote(day,idx)
  if ready(h,30,cost):
   if not h.sim.pay(cost):return
   home.merge({"own":1,"tier":0,"rent":0,"bought":day,"paid":day},true)
   h.sim.advance(30)
   Daily.benefit(h.sim,{"fun":5})
   h.sim.event("Bought %s at Bay Realty for $%d."%[HOMES[idx]["name"],cost])
   h.save()
   h.toast("Purchased %s!"%HOMES[idx]["name"])
 elif op=="tenant" and own and not home.rent:
  tenant=1-tenant
 elif op=="preview" and own and home.tier<2:
  if due_days(home,day)>0:return h.toast("Collect overdue rent first.")
  pending="preview"
 elif op=="reno" and own==1 and pending=="preview":
  var tier=int(home["tier"])
  var cost=HOMES[idx]["reno"]
  if tier>=2:
   h.toast("Already fully renovated")
  elif due_days(home,day)>0:
   h.toast("Collect overdue rent first")
  elif ready(h,40,cost):
   if not h.sim.pay(cost):return
   home["tier"]=tier+1
   pending=""
   h.sim.advance(40)
   Daily.benefit(h.sim,{"fun":6})
   h.sim.event("Renovated %s to %s."%[HOMES[idx]["name"],TIERS[tier+1]])
   h.save()
   h.toast("Upgraded to %s!"%TIERS[tier+1])
 elif op=="lease" and own==1 and int(home["rent"])==0:
  if ready(h,25,0):
   home["rent"]=1
   home.tenant=tenant
   home["paid"]=day
   h.sim.advance(25)
   Daily.benefit(h.sim,{"fun":4})
   h.sim.event("Leased %s to %s."%[HOMES[idx]["name"],tenant_of(home,day,idx)])
   h.save()
   h.toast("Lease signed! Rent starts tomorrow")
 elif op=="collect" and own==1 and int(home["rent"])==1:
  var days=due_days(home,day)
  if days<=0:
   h.toast("No rent due yet today")
  elif ready(h,15,0):
   var amt=days*daily_rent(idx,int(home["tier"]))
   h.s.pay+=amt
   home["paid"]=day
   h.data["earned"]=mini(999999,int(h.data["earned"])+amt)
   h.s.cash+=amt
   h.sim.advance(15)
   Daily.benefit(h.sim,{"fun":4})
   h.sim.event("Collected $%d rent from %s."%[amt,HOMES[idx]["name"]])
   h.save()
   h.toast("Collected $%d for %d days."%[amt,days])
 elif op=="sell" and confirm_sell and idx==sel and own==1:
  var amt=resale_offer(home,day,idx)
  if ready(h,20,0):
   home.merge({"own":0,"tier":0,"rent":0,"bought":0,"paid":0,"tenant":0},true)
   h.data["sales"]=mini(9999,int(h.data["sales"])+1)
   h.s.cash+=amt
   confirm_sell=false
   sel=-1
   h.sim.advance(20)
   h.sim.event("Sold %s at Bay Realty for $%d."%[HOMES[idx]["name"],amt])
   h.save()
   h.toast("Sold %s for $%d!"%[HOMES[idx]["name"],amt])

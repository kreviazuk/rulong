extends RefCounted

const INK="193d47"
const DARK="13343e"
const PAPER="fff5df"
const MILK="fffdf3"
const GOLD="ffcb5b"
const TEAL="207766"
const PINK="eb7057"
const SEAS=["d5604a","278477","496ca1","a4618a"]
const STYLES=["Red Tea","Lime","Deep Blue","Wisteria"]
const PASTELS=["ffd8be","c4e8d9","cedff4","f4d1e4"]
const SKILL=["Cooking","Music","Art","Fitness","Program"]

static func card(i):return Rect2(16+(i%3)*209,139+(i/3)*145,199,135)
static func slot(i):return Rect2(15+(i%5)*196,82+(i/5)*178,186,168)
static func action(i):return Rect2(397+(i%3)*197,186+(i/3)*69,185,57)
static func option(tool,i):
 match tool:
  0:return Rect2(178+i*220,244,202,78)
  1:return Rect2(169+i*135,236,122,79)
  2:return Rect2(167+(i%5)*135,134+(i/5)*60,128,52)
  4:return Rect2(176+i*166,232,151,76)
  _:return Rect2(335,254,330,73)

static func draw(h,f):
 h.box(0,0,1000,450,"eee2c8")
 h.box(0,0,1000,71,INK)
 var menu=1 if f.mode in ["quote","shops"] else (2 if f.mode=="manage" else 0)
 if f.mode=="rentals":menu=3
 for i in 4:
  h.btn(15+i*162,12,151,48,f.BAR[i],GOLD if i==menu else "34626b",INK if i==menu else PAPER,18)
 h.text("Energy  %d"%h.s.energy,747,36,17,PAPER)
 h.box(815,13,169,46,"12343a",16)
 h.text("Cash   $%d"%h.s.cash,900,36,19,GOLD,158)
 match f.mode:
  "jobs":jobs(h,f)
  "craft":f.craft.draw(h,f.stage)
  "rentals":f.flats.draw(h)
  "brief","shift","result":brief(h,f)
  "shops":shops(h,f)
  "quote":quote(h,f)
  "manage":
   manage(h,f)
   if f.tool>=0:popup(h,f)

static func jobs(h,f):
 for i in 4:
  var active=f.page==i
  h.btn(16+i*157,78,148,46,f.GROUPS[i],SEAS[i] if active else MILK,MILK if active else INK,17)
 for i in 6:
  var n=f.page*6+i
  var role=f.JOBS[n]
  var r=card(i)
  var x=r.position.x
  var y=r.position.y
  h.box(x,y+3,199,135,"b99f7c",17)
  h.box(x,y,199,135,MILK,17)
  h.box(x+10,y+10,54,55,PASTELS[f.page],15)
  h.face(f.STAFF[(n+2)%19],x+37,y+38,48)
  h.text(role[0],x+130,y+28,19,INK,115)
  h.text(SKILL[role[1]]+"  ·  "+f.LEVEL[f.rank_of(h,n)],x+128,y+52,14,SEAS[f.page],114)
  h.text(("★  " if n in f.Craft.JOBS else "")+role[2],x+98,y+86,17,INK,170)
  h.box(x+15,y+109,169,9,"e4daca",4)
  h.box(x+15,y+109,maxi(7,int(h.data.xp[n])*169/9),9,SEAS[f.page],4)
 h.box(652,84,330,334,"1d605d",21)
 h.text("Bay job board",817,114,24,GOLD)
 h.oval(816,211,120,16,"144d4a")
 h.box(719,148,194,64,"934d38",11)
 h.box(710,174,213,46,"c57d4d",10)
 for dx in [-64,64]:
  h.box(813+dx,150,12,70,"865039",3)
  h.box(810+dx,172,18,15,GOLD,3)
 h.box(775,130,83,27,"854e38",12)
 h.box(786,137,61,16,"1d605d",7)
 h.text("★",816,184,28,GOLD)
 h.text("One extra shift per day",817,258,19,PAPER)
 h.text("75 min  ·  9 energy",817,293,18,"a8e4ce")
 h.text("★ means hands-on work",817,323,17,PAPER)
 h.text("Rank up for higher pay",817,350,17,PAPER)
 var label=f.blocked(h)
 h.text(label if label!="" else "Pick a card for today's task",817,391,17,GOLD,300)

static func brief(h,f):
 var role=f.JOBS[f.job]
 var rank=f.rank_of(h,f.job)
 h.box(15,88,339,343,SEAS[f.job/6],20)
 h.text("Coworker",186,121,19,PAPER)
 h.dot(185,206,67,PASTELS[f.job/6])
 var who=f.STAFF[(f.job+2)%19]
 h.face(who,185,206,132)
 h.text(h.sim.PEOPLE[who],185,297,20,PAPER)
 h.text(role[0]+"   ·   "+f.LEVEL[rank],185,344,23,"fff2bb",310)
 var next="Master rank" if rank==3 else "%d more to rank up"%[f.STEPS[rank+1]-int(h.data.xp[f.job])]
 h.text(next,185,383,17,PAPER)
 h.box(368,88,615,343,MILK,20)
 h.text(role[2],672,128,29,INK)
 if f.mode=="shift":
  h.text("Pick in order   ·   %d / 3 done"%f.progress,672,175,19,TEAL)
  for i in 3:
   var k=f.order[i]
   var complete=k<f.progress
   h.btn(380+i*200,242,186,112,("✓  " if complete else "")+role[3+k],"b6e3d6" if complete else GOLD,INK,20)
  h.text(f.message if f.message!="" else "What comes first?",674,390,18,TEAL)
  return
 if f.mode=="result":
  h.text(f.message,678,205,22,TEAL,566)
  h.text(SKILL[role[1]]+" skill improved",678,255,18,INK)
 else:
  h.text("Pay $%d   ·   Lose $3 per mistake, up to $9"%f.wage(h),675,186,19,TEAL)
  h.text("Practice "+SKILL[role[1]]+"    /    75 min    /    9 energy",675,234,18,INK)
  if f.job in f.Craft.JOBS:
   h.btn(392,253,554,63,"★  "+f.Craft.TITLES[f.Craft.JOBS.find(f.job)]+"    ·    Hands-on    ·    Up to $12 extra","b9e5ca")
  else:h.text(f.blocked(h) if f.blocked(h)!="" else "Leave now at no cost in time or energy",675,286,16,"895041")
  h.btn(614,337,329,68,"Start shift",GOLD if f.blocked(h)=="" else "cad5d3")
 h.btn(391,337,203,68,"Job board","d9eade")

static func storefront(h,x,y,s,style,shop,lights):
 var tint=SEAS[style]
 h.oval(x,y+6*s,84*s,10*s,"492f362c")
 h.box(x-65*s,y-79*s,130*s,81*s,"e3b776",int(7*s))
 h.box(x-64*s,y-79*s,123*s,77*s,"ffebc8",int(7*s))
 h.box(x-48*s,y-52*s,53*s,38*s,"48353a",int(6*s))
 h.box(x-44*s,y-48*s,45*s,29*s,"87bfc4",int(4*s))
 for i in 3:
  h.box(x+(-43+i*14)*s,y-(27+i%2*6)*s,12*s,(8+i%2*6)*s,[PINK,GOLD,TEAL][(shop+i)%3],int(3*s))
 h.box(x+13*s,y-56*s,34*s,53*s,"6d4944",int(5*s))
 h.box(x+17*s,y-51*s,26*s,27*s,"99cad0",int(3*s))
 h.dot(x+39*s,y-16*s,2.5*s,GOLD)
 h.box(x-72*s,y-87*s,144*s,19*s,tint,int(6*s))
 for i in 9:
  var stripe=tint if i%2==0 else PAPER
  var x0=x+(i-4)*16*s
  h.box(x0-8*s,y-78*s,16*s,17*s,stripe)
  h.dot(x0,y-61*s,8*s,stripe)
  if lights and i%2:h.dot(x0,y-63*s,3*s,GOLD)
 h.line(x-72*s,y-79*s,x+71*s,y-79*s,"ffffff59",3*s)
 h.box(x-81*s,y-16*s,18*s,19*s,"c77249",int(4*s))
 for j in 4:h.dot(x-(80-j*5)*s,y-(21+j%2*6)*s,7*s,TEAL if j%2 else "68b06e")
 var badge=["Cup","Box","Pie","Hedge","Paw","Toy","Car","Art","Fin","Inn"][shop]
 h.dot(x,y-75*s,17*s,"864735")
 h.dot(x,y-75*s,15*s,GOLD)
 h.text(badge,x,y-75*s,roundi(17*s),INK)
 if lights:h.text("★",x-25*s,y-36*s,roundi(11*s),"fff5be")

static func shops(h,f,owned_stores=null):
 var shops_owned=h.data.stores if owned_stores==null else owned_stores
 for i in 10:
  var r=slot(i)
  var m=r.get_center()
  var x=m.x
  var y=m.y
  var a=shops_owned.get(str(i),{})
  var owned=not a.is_empty()
  h.box(x-93,y-84,186,168,"d0e8d4" if owned else MILK,18)
  storefront(h,x,y+10,.9,int(a.get("style",i%4)),i,owned)
  h.text(f.SHOPS[i][0],x,y+35,19,INK,155)
  h.text("Manage   →" if owned else "Open  $%d"%f.SHOPS[i][2],x,y+65,16,TEAL if owned else "a15533")

static func quote(h,f):
 var item=f.SHOPS[f.shop]
 h.box(15,88,339,343,"95cfc8",18)
 h.dot(278,153,36,"ffea9a")
 h.box(15,281,339,126,"77bca5",8)
 storefront(h,184,313,1.87,0,f.shop,true)
 h.text(item[0]+"  ·  New shop",184,370,22,INK,311)
 h.box(368,88,615,343,MILK,18)
 h.text(item[0],670,128,26,INK)
 h.text("%s    Cost $%d each    Suggested price $%d"%[item[1],item[3],item[4]],670,181,19,TEAL)
 h.text("Includes 8 units and a sign. Takes 30 min and 2 energy.",671,225,17,INK)
 h.text("Open once daily. Hire help and expand.",671,263,17,INK)
 h.text("%s ranks add one guest per level."%f.JOBS[f.SPECIALIST[f.shop]][0],671,301,16,"885240")
 h.btn(390,337,205,68,"Keep looking","d9eade")
 h.btn(610,337,333,68,"Open  -$%d"%item[2],GOLD)

static func manage(h,f):
 var a=f.current(h)
 var item=f.SHOPS[f.shop]
 var sale=f.forecast(h)
 var tier=int(a.tier)
 h.box(14,83,360,349,"fdf2da",17)
 h.text(item[0]+"  ·  "+["Small shop","Popular shop","Chain"][tier],194,112,22,INK,311)
 h.box(29,139,330,164,"9dded8",13)
 h.dot(305,178,24,"fff3bd")
 h.box(29,247,330,55,"87ba7a",8)
 storefront(h,172,273,1.37,int(a.style),f.shop,true)
 if tier==2:storefront(h,291,253,.69,int(a.style),f.shop,true)
 if a.staff:h.face(int(a.staff),70,245,68)
 if a.ad:
  h.box(239,147,102,32,PINK,13)
  h.text("Ad active",290,163,15,MILK)
 h.text(("Staff "+h.sim.PEOPLE[int(a.staff)] if a.staff else "Self-run")+"  ·  Pay $%d"%sale.salary,194,329,18,INK,335)
 h.btn(28,349,332,42,"Shop Counter   ·   %d sold"%a.sold,GOLD,INK,17)
 h.text("Profit $%d  ·  Excludes setup and decor"%a.profit,194,414,15,"81523e",328)
 h.box(388,83,597,89,INK,16)
 h.text("%s  ·  Stock %d/%d     Price $%d    Cost $%d"%[item[1],a.stock,20+tier*10,sale.unit,item[3]],685,108,19,GOLD,550)
 h.text("Visitors %d    Capacity %d    Sales %d    Profit $%d"%[sale.orders,sale.capacity,sale.sold,sale.margin],685,145,18,MILK,550)
 for i in 6:
  var r=action(i)
  h.btn(r.position.x,r.position.y,r.size.x,r.size.y,f.TOOLS[i],MILK,INK,19)
 var delegated=a.get("delegate",false)
 h.btn(402,333,280,65,"Staff in charge  ·  Tap to stop" if delegated else "Let staff run it  ·  $4 per shift","afe2c8" if delegated else MILK,INK,18)
 h.btn(702,333,275,72,"Closed today" if a.day==h.s.day else "Open shop",GOLD if a.day!=h.s.day else "bcd6cf",INK,23)
 var note="Run it for %d min and %d energy. Staff start tomorrow and pause for shortages or losses."%[sale.minutes,sale.drain]
 h.text(f.message if f.message else note,686,427,16,"794f38",581)

static func popup(h,f):
 var a=f.current(h)
 var item=f.SHOPS[f.shop]
 var k=f.tool
 var tier=int(a.tier)
 h.box(0,0,1000,450,"0f2539a1")
 h.box(128,34,754,367,MILK,22)
 h.text(f.TOOLS[k] if k<6 else "May lose money",500,81,23,INK)
 h.btn(757,58,105,47,"Back","e6d8ba")
 if k==2:
  h.text("$9 per shift for 4 extra guests  ·  ★ $12 for 7 extra",464,111,15,TEAL)
  for i in 20:
   var r=option(k,i)
   var who=f.STAFF[i-1] if i else 0
   var label="Just me" if not i else h.sim.PEOPLE[who]+(" ★" if who==item[5] else "")
   var fill=GOLD if who==a.staff else ("d7d6d1" if f.assigned(h,who) else "d6efe1")
   h.btn(r.position.x,r.position.y,r.size.x,r.size.y,label,fill,INK,16)
  h.text("Gray means employed elsewhere",500,382,15,"785142")
  return
 var labels=[]
 var note=""
 match k:
  0:
   for n in [1,5,10]:labels.append("Buy %d  -$%d"%[n,n*item[3]])
   note="Space for %d   ·   Goods keep forever"%(20+10*tier-a.stock)
  1:
   for i in 5:labels.append("Price $%d"%(item[4]+2*(i-2)))
   note="Lower prices attract visitors. Higher prices earn more per sale."
  3:
   note="Bring in 5 extra visitors next shift"
   labels=["Ad active" if a.ad else "Run ad  -$12"]
  4:
   labels=STYLES
   note="New sign $15. The last three attract an extra visitor."
  5:
   var sold=[10,30,30][tier]
   var can=tier<2 and a.sold>=sold
   note="Sold %d / %d   ·   Expand for more visitors, stock and service"%[a.sold,sold]
   labels=["Branch open" if tier==2 else (("Upgrade" if tier==0 else "Add branch")+"  -%d"%f.FEES[tier+1] if can else "Sell more first")]
  6:
   labels=["Open anyway"]
   note="Expect to lose $%d. Open anyway?"%-f.forecast(h).margin
 h.text(note,500,166,20,TEAL,702)
 for i in labels.size():
  var r=option(k,i)
  var bg=SEAS[i] if k==4 else (GOLD if k!=1 or i==a.price+2 else "d6efe1")
  h.btn(r.position.x,r.position.y,r.size.x,r.size.y,labels[i],bg,MILK if k==4 else INK,17)

extends RefCounted

const INK="193d47"
const DARK="13343e"
const PAPER="fff5df"
const MILK="fffdf3"
const GOLD="ffcb5b"
const TEAL="207766"
const PINK="eb7057"
const SEAS=["d5604a","278477","496ca1","a4618a"]
const STYLES=["红茶屋","青柠铺","深蓝湾","紫藤园"]
const PASTELS=["ffd8be","c4e8d9","cedff4","f4d1e4"]
const SKILL=["烹饪","音乐","绘画","运动","编程"]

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
 h.text("精力  %d"%h.s.energy,747,36,17,PAPER)
 h.box(815,13,169,46,"12343a",16)
 h.text("现金   %d"%h.s.cash,900,36,19,GOLD,158)
 match f.mode:
  "jobs":jobs(h,f)
  "craft":f.craft.draw(h)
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
 h.text("海湾招募栏",817,114,24,GOLD)
 h.oval(816,211,120,16,"144d4a")
 h.box(719,148,194,64,"934d38",11)
 h.box(710,174,213,46,"c57d4d",10)
 for dx in [-64,64]:
  h.box(813+dx,150,12,70,"865039",3)
  h.box(810+dx,172,18,15,GOLD,3)
 h.box(775,130,83,27,"854e38",12)
 h.box(786,137,61,16,"1d605d",7)
 h.text("★",816,184,28,GOLD)
 h.text("一天一份兼职，保留原工作",817,258,19,PAPER)
 h.text("75 分钟  ·  9 精力",817,293,18,"a8e4ce")
 h.text("带星号的兼职可以实操",817,323,17,PAPER)
 h.text("每岗独立晋升  ·  影响工资",817,350,17,PAPER)
 var label=f.blocked(h)
 h.text(label if label!="" else "挑一张卡，查看今日任务",817,391,17,GOLD,300)

static func brief(h,f):
 var role=f.JOBS[f.job]
 var rank=f.rank_of(h,f.job)
 h.box(15,88,339,343,SEAS[f.job/6],20)
 h.text("工作搭档",186,121,19,PAPER)
 h.dot(185,206,67,PASTELS[f.job/6])
 var who=f.STAFF[(f.job+2)%19]
 h.face(who,185,206,132)
 h.text(h.sim.PEOPLE[who],185,297,20,PAPER)
 h.text(role[0]+"   ·   "+f.LEVEL[rank],185,344,23,"fff2bb",310)
 var next="已是大师" if rank==3 else "再做 %d 次晋升"%[f.STEPS[rank+1]-int(h.data.xp[f.job])]
 h.text(next,185,383,17,PAPER)
 h.box(368,88,615,343,MILK,20)
 h.text(role[2],672,128,29,INK)
 if f.mode=="shift":
  h.text("先后顺序选三次   ·   已完成 %d / 3"%f.progress,672,175,19,TEAL)
  for i in 3:
   var k=f.order[i]
   var complete=k<f.progress
   h.btn(380+i*200,242,186,112,("✓  " if complete else "")+role[3+k],"b6e3d6" if complete else GOLD,INK,20)
  h.text(f.message if f.message!="" else "哪一步先做？",674,390,18,TEAL)
  return
 if f.mode=="result":
  h.text(f.message,678,205,22,TEAL,566)
  h.text(SKILL[role[1]]+" 技能也获得了练习",678,255,18,INK)
 else:
  h.text("预计收入 %d   ·   答错一次少 3，最多扣 9"%f.wage(h),675,186,19,TEAL)
  h.text("练习"+SKILL[role[1]]+"    /    75 分钟    /    9 精力",675,234,18,INK)
  if f.job in f.Craft.JOBS:
   h.btn(392,253,554,63,"★  "+f.Craft.TITLES[f.Craft.JOBS.find(f.job)]+"实操    ·    最高多赚 12","b9e5ca")
  else:h.text(f.blocked(h) if f.blocked(h)!="" else "退出这份任务不会扣除精力或时间",675,286,16,"895041")
  h.btn(614,337,329,68,"开始兼职",GOLD if f.blocked(h)=="" else "cad5d3")
 h.btn(391,337,203,68,"回招募栏","d9eade")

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
 var badge=["咖","鲜","甜","花","宠","玩","车","藏","鱼","宿"][shop]
 h.dot(x,y-75*s,17*s,"864735")
 h.dot(x,y-75*s,15*s,GOLD)
 h.text(badge,x,y-75*s,roundi(17*s),INK)
 if lights:h.text("★",x-25*s,y-36*s,roundi(11*s),"fff5be")

static func shops(h,f):
 for i in 10:
  var r=slot(i)
  var m=r.get_center()
  var x=m.x
  var y=m.y
  var a=h.data.stores.get(str(i),{})
  var owned=not a.is_empty()
  h.box(x-93,y-84,186,168,"d0e8d4" if owned else MILK,18)
  storefront(h,x,y+10,.9,int(a.get("style",i%4)),i,owned)
  h.text(f.SHOPS[i][0],x,y+35,19,INK)
  h.text("查看经营   →" if owned else "开店  %d"%f.SHOPS[i][2],x,y+65,16,TEAL if owned else "a15533")

static func quote(h,f):
 var item=f.SHOPS[f.shop]
 h.box(15,88,339,343,"95cfc8",18)
 h.dot(278,153,36,"ffea9a")
 h.box(15,281,339,126,"77bca5",8)
 storefront(h,184,313,1.87,0,f.shop,true)
 h.text(item[0]+"  ·  新店筹备",184,370,22,INK)
 h.box(368,88,615,343,MILK,18)
 h.text(item[0],670,128,26,INK)
 h.text("主打%s    进货 %d / 份    建议售价 %d"%[item[1],item[3],item[4]],670,181,19,TEAL)
 h.text("含首批 8 份货和招牌，耗时 30 分钟，精力 -2",671,225,17,INK)
 h.text("每天可营业一次，可雇街坊帮忙、扩建分店",671,263,17,INK)
 h.text("兼职%s每升一级，每班可多接待一人"%f.JOBS[f.SPECIALIST[f.shop]][0],671,301,16,"885240")
 h.btn(390,337,205,68,"再逛逛","d9eade")
 h.btn(610,337,333,68,"确认开店  -%d"%item[2],GOLD)

static func manage(h,f):
 var a=f.current(h)
 var item=f.SHOPS[f.shop]
 var sale=f.forecast(h)
 var tier=int(a.tier)
 h.box(14,83,360,349,"fdf2da",17)
 h.text(item[0]+"  ·  "+["街边小店","人气店铺","连锁分店"][tier],194,112,22,INK)
 h.box(29,139,330,164,"9dded8",13)
 h.dot(305,178,24,"fff3bd")
 h.box(29,247,330,55,"87ba7a",8)
 storefront(h,172,273,1.37,int(a.style),f.shop,true)
 if tier==2:storefront(h,291,253,.69,int(a.style),f.shop,true)
 if a.staff:h.face(int(a.staff),70,245,68)
 if a.ad:
  h.box(239,147,102,32,PINK,13)
  h.text("广告投放中",290,163,15,MILK)
 h.text(("店员 "+h.sim.PEOPLE[int(a.staff)] if a.staff else "亲自当班")+"  ·  工资 %d"%sale.salary,194,329,18,INK,335)
 h.text("累计售出 %d 份"%a.sold,194,365,17,TEAL)
 h.text("营业利润 %d  ·  未扣开店及装修费"%a.profit,194,403,15,"81523e",328)
 h.box(388,83,597,89,INK,16)
 h.text("%s  ·  库存 %d/%d     售价 %d    成本 %d"%[item[1],a.stock,20+tier*10,sale.unit,item[3]],685,108,19,GOLD,550)
 h.text("客流 %d    接待上限 %d    预计卖出 %d    利润 %d"%[sale.orders,sale.capacity,sale.sold,sale.margin],685,145,18,MILK,550)
 for i in 6:
  var r=action(i)
  h.btn(r.position.x,r.position.y,r.size.x,r.size.y,f.TOOLS[i],MILK,INK,19)
 var delegated=a.get("delegate",false)
 h.btn(402,333,280,65,"代管中   ·   点此关闭" if delegated else "委托店员   ·   每班 4 元","afe2c8" if delegated else MILK,INK,18)
 h.btn(702,333,275,72,"今天已打烊" if a.day==h.s.day else "开门营业",GOLD if a.day!=h.s.day else "bcd6cf",INK,23)
 var note="亲自开门 %d 分钟，精力 -%d。托管次日生效，缺货或亏损暂停"%[sale.minutes,sale.drain]
 h.text(f.message if f.message else note,686,427,16,"794f38",581)

static func popup(h,f):
 var a=f.current(h)
 var item=f.SHOPS[f.shop]
 var k=f.tool
 var tier=int(a.tier)
 h.box(0,0,1000,450,"0f2539a1")
 h.box(128,34,754,367,MILK,22)
 h.text(f.TOOLS[k] if k<6 else "本班可能亏损",500,81,23,INK)
 h.btn(757,58,105,47,"返回","e6d8ba")
 if k==2:
  h.text("每班工资 9，可多接待 4 人  ·  ★ 工资 12，多接待 7 人",464,111,15,TEAL)
  for i in 20:
   var r=option(k,i)
   var who=f.STAFF[i-1] if i else 0
   var label="自己来" if not i else h.sim.PEOPLE[who]+(" ★" if who==item[5] else "")
   var fill=GOLD if who==a.staff else ("d7d6d1" if f.assigned(h,who) else "d6efe1")
   h.btn(r.position.x,r.position.y,r.size.x,r.size.y,label,fill,INK,16)
  h.text("灰色为已在其他店铺当班",500,382,15,"785142")
  return
 var labels=[]
 var note=""
 match k:
  0:
   for n in [1,5,10]:labels.append("进 %d 份  -%d"%[n,n*item[3]])
   note="剩余库位 %d   ·   货物不过期"%(20+10*tier-a.stock)
  1:
   for i in 5:labels.append("售价 %d"%(item[4]+2*(i-2)))
   note="降价吸引更多客人，提价增加单件收益"
  3:
   note="下次营业多来 5 位客人"
   labels=["已投放" if a.ad else "投放广告  -12"]
  4:
   labels=STYLES
   note="更换招牌花费 15，后三款多吸引一位顾客"
  5:
   var sold=[10,30,30][tier]
   var can=tier<2 and a.sold>=sold
   note="累计售出 %d / %d   ·   扩建增加客流、库位和接待上限"%[a.sold,sold]
   labels=["已开分店" if tier==2 else (("升级店面" if tier==0 else "开设分店")+"  -%d"%f.FEES[tier+1] if can else "销量不足")]
  6:
   labels=["确认开门"]
   note="预计亏损 %d，仍然要开门营业吗？"%-f.forecast(h).margin
 h.text(note,500,166,20,TEAL,702)
 for i in labels.size():
  var r=option(k,i)
  var bg=SEAS[i] if k==4 else (GOLD if k!=1 or i==a.price+2 else "d6efe1")
  h.btn(r.position.x,r.position.y,r.size.x,r.size.y,labels[i],bg,MILK if k==4 else INK,17)

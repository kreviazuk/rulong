extends RefCounted

# Lifetime records are read from each original game. Annual scores come from
# the actual round-end callbacks, never a copy of an old personal best.
const Num=preload("res://scripts/features/learning_book.gd")
const Pool=preload("res://scripts/features/pool_book.gd")
const Darts=preload("res://scripts/features/dart_record.gd")
const Festival=preload("res://scripts/features/festival/catalog.gd")
const IDS=["lanes","pool","darts","kart","tennis","boxing","skate"]
const NAMES=["Bowling","Eight-ball","Darts","Island Karts","Bay Tennis","Pad Boxing","Boardwalk"]
const CAPS=[30,1,180,999999999,5,400,1200]
const TARGET=[30,1,120,8200,5,180,620]
const MEDALS=["Entry","Bronze","Silver","Gold"]
const PAY=[0,24,54,100]
const CUTS=[0,170,340,505]
const FACES=[1,3,7,10,15,17,20]

static func year(s):return 1+(int(s.day)-1)/28

static func value(id,best):
 return 15+mini(85,int(best)*85/TARGET[id])

static func points(page):
 var total=0
 for k in page.events:total+=value(IDS.find(k),page.events[k][0])
 return total

static func tier(page):
 var score=points(page)
 for i in range(3,0,-1):
  if page.events.size()>=i+2 and score>=CUTS[i]:return i
 return 0

static func standings(page):
 var board=[[0,points(page)]]
 for i in 6:
  var npc=FACES[(int(page.year)+i)%FACES.size()]
  var score=104+76*i+posmod(hash("%d|%d"%[npc,page.year]),70)
  board.append([npc,score])
 board.sort_custom(func(a,b):return a[1]>b[1] if a[1]!=b[1] else a[0]<b[0])
 return board

static func ranking(page):
 var board=standings(page)
 for i in board.size():
  if board[i][0]==0:return i+1
 return 7

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=2 or not d.get("years") is Array or not d.get("records") is Array:return false
 if d.years.size()<1 or d.years.size()>8 or d.records.size()!=3:return false
 for i in 3:
  if not Num.integer(d.records[i],0,CAPS[4+i]):return false
 var end=year(s)+1
 for page in d.years:
  if not page is Dictionary or page.size()!=3 or not Num.integer(page.get("year"),1,end-1):return false
  end=int(page.year)
  if not page.get("events") is Dictionary:return false
  for key in page.events:
   var i=IDS.find(key)
   var row=page.events[key]
   if i<0 or not row is Array or row.size()!=2:return false
   if not Num.integer(row[0],0,CAPS[i]) or not Num.integer(row[1],1,999999):return false
   if i>=4 and row[0]>d.records[i-4]:return false
  if not Num.integer(page.get("paid"),0,tier(page)):return false
 return true

static func page_for(sim):
 var d=sim.extension_state("lights").get_or_add("league",{})
 if d.is_empty():d.merge({"years":[],"records":[0,0,0]})
 var y=year(sim.s)
 if d.years.is_empty() or d.years[0].year!=y:
  if not d.years.is_empty() and d.years[0].events.is_empty():d.years.pop_front()
  d.years.push_front({"year":y,"events":{},"paid":0})
  if d.years.size()>8:d.years.pop_back()
 return d.years[0]

static func record(sim,key,score):
 var i=IDS.find(key)
 if i<0 or not sim.is_solo() or not Num.integer(score,0,CAPS[i]):return false
 var page=page_for(sim)
 var row=page.events.get_or_add(key,[0,0])
 row[0]=maxi(int(row[0]),score)
 row[1]=mini(999999,int(row[1])+1)
 if i>=4:
  var records=sim.s.extensions.lights.league.records
  records[i-4]=maxi(int(records[i-4]),score)
 sim.dirty=true
 return true

static func claim(sim,index):
 if not sim.is_solo() or sim.source=="blocked":return 0
 var pages=sim.s.extensions.get("lights",{}).get("league",{}).get("years",[])
 if index<0 or index>=pages.size():return 0
 var page=pages[index]
 var step=tier(page)
 var prize=PAY[step]-PAY[int(page.paid)]
 if prize<=0:return 0
 page.paid=step
 sim.s.cash+=prize
 sim.event("Bay League   /   Year %d   /   %s medal   /   $%d"%[page.year,MEDALS[step],prize])
 sim.dirty=true
 sim.save()
 return prize

static func career(s,index):
 match index:
  0:
   var d=s.extensions.get("lights",{}).get("lanes",{})
   return "%d pins   /   %d rounds"%[d.get("best",[0])[0],d.get("plays",[0])[0]]
  1:
   var wins=0
   var count=0
   for i in Pool.RIVALS.size():
    var r=Pool.read(s,i)
    count+=int(r.get("played",0))
    wins+=int(r.get("wins",0))
   return "%d wins   /   %d games"%[wins,count]
  2:return "Best throw set   %d"%Darts.read(s).get("best",0)
  3:
   var d=Festival.read(s,"kart")
   return "Best   %d   /   %d races"%[d.best,d.rounds]
 return "Personal best   %d"%s.extensions.lights.league.records[index-4]

static func result(page,i):
 var row=page.events.get(IDS[i],[])
 if row.is_empty():return "No score yet"
 if i==1:return ("Won" if row[0] else "Played")+"   /   %d games"%row[1]
 return "Best %d   /   %d rounds"%[row[0],row[1]]

extends RefCounted

const Plan=preload("res://scripts/features/lights/build_plan.gd")
const Art=preload("res://scripts/features/lights/build_art.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Neighbor=preload("res://scripts/features/neighborhood_book.gd")
const PALE="f8ecd2"
const TEAL="267871"
const INK="183b46"
const MINT="cbeadd"
const GOLD="ffca5d"
const CREAM="fff8e8"
var plan={}
var site=0
var level=0
var design=true
var group=0
var brush=1
var west=false
var erase=false
var pick=-1
var edits=[]
var stroke={}
var painting=false
var previous=-1
var prompt=""
var destination=-1
var person=0
var player=Plan.ENTRY
var walk=Vector2.ZERO
var route=[]
var guest_pos=Vector2.ZERO
var guest_cell=Plan.ENTRY
var guest_path=[]
var next_guest=0.
var companion=""

static func valid(d,s)->bool:
 return Plan.valid(d,s)

func start(h):
 plan=h.data if not h.data.is_empty() else Plan.create(0)
 site=int(plan.style)
 design=not plan.owned
 reset_walk()

func reset_walk():
 pick=-1
 player=Plan.ENTRY
 walk=Art.pos(player)
 route=[]
 guest_cell=Plan.ENTRY
 guest_pos=Art.pos(guest_cell)
 guest_path=[]
 next_guest=0.

func store(h):
 if not is_same(plan,h.data):
  h.data.merge(plan,true)
  plan=h.data
 h.save()

func ripe(h):
 return plan.water>plan.harvest and h.s.day>plan.water

func visiting(h):
 return plan.owned and plan.invite==h.s.day and h.s.time<plan.until

func has_dog(h):
 return not h.s.extensions.get("pastimes",{}).get("dog",{}).is_empty()

func tick(h,dt):
 if design or not plan.owned:return
 if not route.is_empty():
  var target=Art.pos(route[0])
  walk=walk.move_toward(target,440.*dt)
  if walk==target:player=route.pop_front()
 if not visiting(h):return
 if not guest_path.is_empty():
  var target=Art.pos(guest_path[0])
  guest_pos=guest_pos.move_toward(target,274.*dt)
  if guest_pos==target:guest_cell=guest_path.pop_front()
 elif h.time>=next_guest:
  next_guest=h.time+5.
  companion="来看看你的新家"
  var offset=int(h.time*3)+int(plan.host)
  for n in Plan.SIZE:
   var cell=(offset+n*7)%Plan.SIZE
   var object=int(plan.cells[level*Plan.SIZE+cell][1])
   if object==22 and not has_dog(h):continue
   if object not in [2,7,8,9,11,12,13,15,16,17,18,19,21,22,24]:continue
   var trip=Plan.route(plan.cells,level,guest_cell,cell)
   if trip.is_empty() or trip.back()==player:continue
   guest_path=trip
   companion="想"+Plan.USE[object][0]
   break

func kind():
 if erase:return 1
 return (3 if west else 2) if group==1 else (0 if group==0 else 1)

func brush_id():
 if erase:return 0
 return brush if group<2 else 1+(group-2)*8+brush

func label(index):
 if group==0:return Plan.TILES[index]
 if group==1:return Plan.EDGES[index]
 return Plan.STUFF[1+(group-2)*8+index]

func paint(i):
 var idx=level*Plan.SIZE+i
 var field=kind()
 var value=brush_id()
 if i==Plan.ENTRY and field==1 and value>0:return
 var old=plan.cells[idx]
 if old[field]==value:return
 if not stroke.has(idx):stroke[idx]=old.duplicate()
 old[field]=value
 pick=i

func drag(i):
 if previous>=0:
  var a=Vector2(previous%9,previous/9)
  var b=Vector2(i%9,i/9)
  var steps=int(maxf(absf(a.x-b.x),absf(a.y-b.y)))
  for j in range(1,steps):
   var p=a.lerp(b,float(j)/steps).round()
   paint(int(p.x+9*p.y))
 paint(i)
 previous=i

# Only a committed stroke can detach upgrades. Cancel and undo preserve them.
func clear_fittings(h,changed):
 var room=h.s.extensions.get("lights",{}).get("hearth",{})
 var old={}
 if room.is_empty():return old
 for i in changed:
  var before=changed[i]
  var after=plan.cells[i]
  var key=str(i)
  for field in ["turns","quality","locks"]:
   if not room[field].has(key):continue
   if after[1]==before[1] and (field!="locks" or int(before[1]) in [1,29] or after[2]==2 or after[3]==2):continue
   old.get_or_add(field,{})[key]=room[field][key]
   room[field].erase(key)
 return old

func end_paint(h,cancelled):
 painting=false
 previous=-1
 if not stroke.is_empty():
  if cancelled:
   for i in stroke:plan.cells[i]=stroke[i]
  else:
   edits.append([stroke,clear_fittings(h,stroke)])
   if edits.size()>20:edits.pop_front()
   store(h)
 if not h.data.is_empty():plan=h.data
 stroke={}
 pick=-1

func visit_site(h,delta):
 var next=posmod(site+delta,Plan.SITES.size())
 if plan.owned:
  destination=next
  prompt="move"
 elif h.data.is_empty():
  site=next
  plan=Plan.create(site)
 else:
  site=next
  plan.style=site
  store(h)

func quote():
 if prompt=="move":return maxi(35,Plan.SITES[destination][1]-Plan.SITES[site][1]+35)
 return Plan.SITES[site][1]

func confirm(h):
 if prompt=="fresh":
  var prior={}
  for i in plan.cells.size():prior[i]=plan.cells[i]
  plan.cells=Plan.create(site).cells
  clear_fittings(h,prior)
  edits.clear()
  reset_walk()
  store(h)
  prompt=""
  return
 if prompt=="sleep":
  prompt=""
  if not design and plan.owned and item()==1:
   h.sim.event("在"+Plan.SITES[site][0]+"听着海风入睡。")
   if h.sim.sleep_at(4):
    reset_walk()
    h.toast("早安，新的一天开始了")
    store(h)
  return
 if prompt not in ["move","buy"]:return
 if not h.sim.pay(quote()):
  prompt=""
  h.toast("现金不足，可以先免费画好设计图")
  return
 if prompt=="move":
  site=destination
  plan.style=site
 else:
  plan.owned=true
  plan.clean=h.s.day
 design=false
 prompt=""
 reset_walk()
 h.sim.event("搬进了"+Plan.SITES[site][0]+"。")
 store(h)
 h.toast("欢迎回家，点家具靠近，再选择互动")

func item():
 if pick<0:return 0
 return int(plan.cells[level*Plan.SIZE+pick][1])

func broken():
 var tag=Plan.USE[item()][5]
 return tag>0 and plan.wear[tag]>=4

func check_time(h,minutes,cost):
 if h.s.time+minutes>1439:
  h.toast("今天太晚了，点床铺睡到明早吧")
  return false
 if cost>0 and h.s.energy<cost:
  h.toast("太累了，去沙发或床上歇会儿吧")
  return false
 return true

func use(h):
 if design or not plan.owned or not route.is_empty() or pick<0:return
 var id=item()
 var a=Plan.USE[id]
 if broken():
  if not check_time(h,25,3):return
  h.sim.advance(25,3)
  plan.wear[a[5]]=0
  h.toast(Plan.STUFF[id]+"修好啦")
  store(h)
  return
 if not check_time(h,a[1],a[2]):return
 if id==18 and plan.water==h.s.day:
  h.toast("今天浇过水了，明天来摘水果")
  return
 if id in [3,6]:
  if h.s.meals<1:
   h.toast("需要一份食材，去超市买或收获庭院水果")
   return
  h.s.meals-=1
 if id==22 and not has_dog(h):
  h.toast("先去「兴趣爱好」领养一只小狗吧")
  return
 var caption=a[0]
 if id==18:
  if ripe(h):
   h.s.meals+=1
   plan.harvest=plan.water
   caption="收获水果，食材 +1"
  else:plan.water=h.s.day
 var friend=visiting(h) and id in [2,7,9,11,12,13,15,16,17,18,19,20,21,22,24]
 h.sim.advance(a[1],a[2])
 var benefits=a[3].duplicate()
 if friend:
  benefits.social=16
  caption="和 "+h.sim.PEOPLE[int(plan.host)]+" 一起"+caption
  if not plan.bond:
   h.sim.reward(int(plan.host),1)
   plan.bond=true
 if a[5]:plan.wear[a[5]]+=1
 if dirty(h):benefits.fun=int(benefits.get("fun",0))-6
 Daily.benefit(h.sim,benefits,a[4])
 h.sim.event(caption+"。")
 h.toast(caption+"  ·  %d 分钟"%a[1])
 store(h)

func dirty(h):
 return plan.owned and h.s.day-plan.clean>=3

func tidy(h):
 if not dirty(h):
  h.toast("家里很干净")
  return
 if not check_time(h,20,3):return
 plan.clean=h.s.day
 h.sim.advance(20,3)
 Daily.benefit(h.sim,{"fun":12})
 store(h)
 h.toast("打扫干净，娱乐 +12")

func invite(h):
 if visiting(h):
  plan.until=floori(h.s.time)
  store(h)
  return
 if plan.invite==h.s.day:
  h.toast("今天已经接待过朋友啦")
  return
 if h.s.time<480 or h.s.time>=1260:
  h.toast("请在早上八点到晚上九点之间邀请朋友")
  return
 if Neighbor.visitor(h.s)>0:
  h.toast("公寓还有客人，先去陪陪他们吧")
  return
 if not check_time(h,15,1):return
 var who=Plan.FRIENDS[person]
 h.sim.advance(15,1)
 plan.invite=h.s.day
 plan.host=who
 plan.bond=false
 plan.until=minf(1439,ceili(h.s.time)+180)
 h.sim.event(h.sim.PEOPLE[who]+" 来新家做客。")
 store(h)
 next_guest=0.
 guest_cell=Plan.ENTRY
 guest_pos=Art.pos(guest_cell)
 guest_path=[]
 h.toast("朋友会逗留三小时，试试一起看电影")

func approach(h,i):
 var path=Plan.route(plan.cells,level,player,i)
 if path.is_empty():
  h.toast("这里走不通，试试在墙上开扇门或挪开家具")
  return
 pick=i
 walk=Art.pos(player)
 route=path.slice(1)

func input(h,event,p):
 if painting:
  if event in ["move","up"]:
   var i=Art.cell(p)
   if i>=0:drag(i)
   else:previous=-1
  if event in ["up","cancel"]:end_paint(h,event=="cancel")
  return
 if event!="down":return
 if prompt!="":
  if Rect2(273,274,206,60).has_point(p):prompt=""
  elif Rect2(519,274,206,60).has_point(p):confirm(h)
  return
 for j in 3:
  if Rect2(290+j*80,6,75,45).has_point(p):
   reset_walk()
   level=j
   return
 if Rect2(10,6,48,45).has_point(p) or Rect2(224,6,48,45).has_point(p):
  visit_site(h,-1 if p.x<80 else 1)
  return
 if Rect2(710,11,133,48).has_point(p) or Rect2(853,11,134,48).has_point(p):
  if p.x<845:
   design=true
  elif plan.owned:design=false
  else:prompt="buy"
  reset_walk()
  return
 var cell=Art.cell(p)
 if cell>=0:
  if design:
   painting=true
   plan=plan.duplicate(true)
   if cell==Plan.ENTRY and kind()==1 and brush_id()>0:h.toast("请留出入口")
   drag(cell)
  else:approach(h,cell)
  return
 if design:
  for j in 5:
   if Rect2(708+j*57,73,53,46).has_point(p):
    group=j
    brush=1 if group<2 else 0
    erase=false
    return
  for j in 8:
   if tile_button(j).has_point(p):
    brush=j
    erase=false
    return
  if Rect2(710,388,277,49).has_point(p):
   if plan.owned:
    design=false
    reset_walk()
   else:prompt="buy"
  elif Rect2(16,400,125,45).has_point(p):erase=not erase
  elif Rect2(152,400,127,45).has_point(p):
   if group==1:
    erase=false
    west=not west
   else:
    group=1
    brush=2
    erase=false
  elif Rect2(290,400,109,45).has_point(p):
   if edits.is_empty():h.toast("没有可撤销的操作")
   else:
    var item_old=edits.pop_back()
    var prev=item_old[0]
    for field in item_old[1]:h.s.extensions.lights.hearth[field].merge(item_old[1][field],true)
    for j in prev:plan.cells[j]=prev[j]
    level=int(prev.keys()[0])/Plan.SIZE
    store(h)
  elif Rect2(410,400,128,45).has_point(p):prompt="fresh"
  return
 if Rect2(714,213,270,51).has_point(p):use(h)
 elif Rect2(715,276,130,49).has_point(p):tidy(h)
 elif Rect2(854,276,129,49).has_point(p):
  if item()==1 and route.is_empty():prompt="sleep"
  else:
   for j in Plan.SIZE:
    if plan.cells[level*Plan.SIZE+j][1]==1:
     approach(h,j)
     return
   h.toast("这层没有床，换一层或先建一张床")
 elif Rect2(715,373,130,58).has_point(p):invite(h)
 elif Rect2(854,373,129,58).has_point(p) and not visiting(h):
  person=posmod(person+1,Plan.FRIENDS.size())

func tile_button(i):
 return Rect2(710+(i%2)*142,130+(i/2)*55,134,49)

func draw(h):
 Art.house(h,self)
 h.btn(10,6,48,45,"←",CREAM)
 h.box(65,6,152,45,INK,13)
 h.text(Plan.SITES[site][0],141,28,19,CREAM)
 h.btn(224,6,48,45,"→",CREAM)
 for j in 3:
  h.btn(290+j*80,6,75,45,Plan.FLOORS[j],GOLD if level==j else CREAM,INK,16)
 h.box(538,6,147,45,INK,13)
 h.text("现金  %d"%h.s.cash,611,28,17,GOLD,133)
 h.box(698,0,302,450,CREAM)
 h.btn(710,11,133,48,"自由建房",TEAL if design else PALE,CREAM if design else INK)
 h.btn(853,11,134,48,"入住生活",PALE if design else TEAL,INK if design else CREAM)
 if design:tools(h)
 else:living(h)
 if prompt!="":panel(h)

func tools(h):
 for j in 5:
  h.btn(708+j*57,73,53,46,Plan.GROUPS[j],GOLD if j==group else MINT,INK,16)
 for j in 8:
  var r=tile_button(j)
  var x=r.position.x
  var y=r.position.y
  var on=not erase and j==brush
  h.btn(x,y,134,49,"",TEAL if on else PALE)
  if group==0:
   h.box(x+10,y+11,30,26,Art.SURFACE[j],5)
   h.line(x+13,y+21,x+37,y+21,"ffffff91",2)
  elif group==1:
   h.box(x+10,y+13,30,22,Art.EDGE_COL[j] if j>0 else "cd7558",4)
   h.text(["×","墙","门","窗","花","栏","灯","砖"][j],x+25,y+23,15,PAPER_COLOR)
  else:Art.thing(h,1+(group-2)*8+j,x+33,y+26)
  h.text(label(j),x+82 if group<2 else x+94,y+24,17,CREAM if on else INK,69)
 var tool="移除家具" if erase else label(brush)
 if group==1 and not erase:tool+=(" · 左边" if west else " · 上边")
 h.text("已选 "+tool+"   ·   点按或拖动",848,366,16,INK,271)
 h.btn(710,388,277,49,"回家体验" if plan.owned else "购地入住   %d 元"%Plan.SITES[site][1],GOLD)
 h.btn(16,400,125,45,"取消移除" if erase else "移除家具",GOLD if erase else CREAM,INK,16)
 h.btn(152,400,127,45,("改画上边" if west else "改画左边") if group==1 else "安装房门",CREAM,INK,16)
 h.btn(290,400,109,45,"撤销",PALE if edits.is_empty() else MINT,INK,16)
 h.btn(410,400,128,45,"恢复样板",CREAM,INK,16)
 h.box(549,400,133,45,INK,13)
 h.text("免费设计",615,422,16,CREAM)
const PAPER_COLOR="ffffe4"
func living(h):
 var dirty_now=dirty(h)
 h.text("第 %d 天   %s"%( [h.s.day,h.sim.time_label()] ),789,88,18,INK)
 h.text("积灰" if dirty_now else "整洁",945,88,16,"b64636" if dirty_now else TEAL)
 h.box(710,112,277,88,PALE,16)
 var a=Plan.USE[item()]
 var name=Plan.STUFF[item()] if item() else ("休闲散步" if pick>=0 else "欢迎回家")
 var tip="点家具靠近，再选择互动"
 var btn="先选家具或空地"
 if pick>=0:
  tip="正在走近…" if not route.is_empty() else "耗时 %d 分钟"%(25 if broken() else a[1])
  if a[5]>0:tip+="   ·   耐久 %d / 4"%(4-int(plan.wear[a[5]]))
  btn="维修" if broken() else ("采摘水果" if item()==18 and ripe(h) else a[0])
  if not route.is_empty():btn="走近中…"
 h.text(name,848,138,22,INK)
 h.text(tip,848,174,17,TEAL,254)
 h.btn(714,213,270,51,btn,GOLD if route.is_empty() and pick>=0 else MINT)
 h.btn(715,276,130,49,"打扫卫生",MINT)
 h.btn(854,276,129,49,"睡到明早" if item()==1 and route.is_empty() else "去找床",MINT)
 var friend=int(plan.host) if visiting(h) else Plan.FRIENDS[person]
 h.face(friend,740,350,39)
 h.text(h.sim.PEOPLE[friend]+("  "+companion if visiting(h) else "  ·  邀请来家里玩"),873,348,16,INK,212)
 h.btn(715,373,130,58,"送客" if visiting(h) else "邀请",PALE if visiting(h) else GOLD)
 h.btn(854,373,129,58,"做客中" if visiting(h) else "换一位",PALE)
 h.box(14,400,670,45,INK,17)
 for j in 4:
  var k=["energy","hunger","social","fun"][j]
  var val=Daily.value(h.s,k)
  var x=51+j*166
  h.text(["精力","饱腹","社交","娱乐"][j],x,422,15,CREAM)
  h.box(x+28,418,90,9,"416571",4)
  h.box(x+28,418,val*.9,9,GOLD if val<=30 else "8ae4bc",4)

func panel(h):
 h.box(0,0,1000,450,"0c2b3cb5")
 h.box(224,83,552,284,CREAM,26)
 var title=""
 var note=""
 var accept="确定"
 match prompt:
  "buy":
   title="入住"+Plan.SITES[site][0]
   note="含三层地皮和家具。海景公寓与原租约保持不变。"
   accept="支付 %d 元"%quote()
  "move":
   title="搬去"+Plan.SITES[destination][0]
   note="此处地皮将置换为新地皮，保留现有户型和家具。"
   accept="支付 %d 元"%quote()
  "sleep":
   title="睡到明天早上八点？"
   note="今天的来客将回家，未完成的今日邀约可能过期。"
   accept="晚安"
  "fresh":
   title="恢复当前地皮的样板设计？"
   note="将覆盖三层布局并清空撤销记录，保留地皮和耐久。"
   accept="恢复样板"
 h.text(title,500,148,25,INK,509)
 h.text(note,500,212,18,TEAL,514)
 h.btn(273,274,206,60,"取消",PALE)
 h.btn(519,274,206,60,accept,GOLD)

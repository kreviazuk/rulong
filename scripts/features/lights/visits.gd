extends "res://scripts/features/lights/visit_book.gd"

const A=preload("res://scripts/features/lights/visit_art.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
const TABS=["门前小事","找街坊","回忆册"]
var tab=0
var who=1
var panel=""
var page=0
var only=false
var response=""
var event={}
var pause_until=0.

func start(h):
 state(h.sim)
 focus(h,-1)

func focus(h,id=-1):
 event=scene(h.s)
 var guest=visitor(h.s)
 panel=""
 response=""
 only=false
 page=0
 if D._adult(id):
  who=int(id)
  tab=1
 elif not event.is_empty():
  who=int(event.id)
  tab=0
 elif guest>0:
  who=guest
  tab=1
 else:
  who=1
  tab=1
  panel="roster"

func tick(_h,_dt):pass

func log_rows(h):
 if not only:return h.data.log
 return h.data.log.filter(func(r):return r.id==who)

func _tab(h,i):
 panel=""
 response=""
 page=0
 only=false
 if i==1:
  var guest=visitor(h.s)
  if guest>0 and tab!=1:who=guest
  else:panel="roster"
 elif i==0:event=scene(h.s)
 tab=i

func _social(h,op,gift=-1):
 var reason=check_action(h.sim,who,op)
 if reason!="":
  response=reason
  return
 if op in ["game","walk"]:
  if h.action.is_valid():h.action.call("visit_"+op,who)
  return
 if (op=="gift" and gift==-1) or (op=="fight" and panel!="fight"):
  panel=op
  return
 panel=""
 response=interact(h.sim,who,op,gift)
 event=scene(h.s)
 pause_until=h.time+.28

func _pick(h,i):
 var note=respond(h.sim,event,i)
 var after=scene(h.s)
 if event==after:return h.toast(note)
 who=int(event.id)
 response=note
 tab=1
 panel=""
 event=after
 pause_until=h.time+.32
 h.toast(note)

func input(h,kind,p):
 if kind!="down" or h.time<pause_until:return
 for i in 3:
  if Rect2(18+i*154,11,144,49).has_point(p):
   _tab(h,i)
   return
 if Rect2(725,10,256,50).has_point(p) and visitor(h.s)>0:
  focus(h,visitor(h.s))
  return
 if tab==0:
  if event.is_empty():
   if Rect2(495,327,442,66).has_point(p):_tab(h,1)
   return
  if event.choice>=0:
   if Rect2(478,328,477,68).has_point(p):_pick(h,0)
   return
  for i in 2:
   if Rect2(475,216+i*77,481,69).has_point(p):
    _pick(h,i)
    return
  if Rect2(475,371,481,51).has_point(p):_pick(h,2)
  return
 if tab==2:
  if Rect2(20,378,252,56).has_point(p):
   only=not only
   page=0
   return
  var rows=log_rows(h)
  if Rect2(668,378,141,56).has_point(p):page=maxi(0,page-1)
  if Rect2(820,378,156,56).has_point(p):page=mini(page+1,maxi(0,(rows.size()-1)/3))
  for i in 3:
   if i+3*page<rows.size() and Rect2(18,77+i*98,966,89).has_point(p):
    focus(h,rows[i+3*page].id)
    return
  return
 if panel=="roster":
  for i in IDS.size():
   if Rect2(18+i%5*194,76+i/5*91,185,82).has_point(p):
    focus(h,IDS[i])
    return
  return
 if Rect2(18,74,412,357).has_point(p):
  if p.y>270:
   tab=2
   only=true
   page=0
   panel=""
  else:_tab(h,1)
  return
 if panel=="fight":
  if Rect2(477,325,217,68).has_point(p):panel=""
  if Rect2(712,325,240,68).has_point(p):_social(h,"fight")
 elif panel=="gift":
  for i in 6:
   if Rect2(467+i%3*169,169+i/3*126,156,113).has_point(p):
    if i==5:panel=""
    else:_social(h,"gift",i)
    return
 else:
  for i in OPS.size():
   if Rect2(462+i%4*128,184+i/4*81,119,72).has_point(p):
    _social(h,OPS[i])
    return

func draw(h):
 h.box(0,0,1000,450,"f0e7d6")
 for i in 3:
  h.btn(18+i*154,11,144,49,TABS[i],A.TEAL if tab==i else A.PAPER,A.PAPER if tab==i else A.INK)
 if not event.is_empty():h.dot(146,18,6,"ef754a")
 var guest=visitor(h.s)
 if guest>0:
  var end=int(h.s.extensions.lights.build.until if N.villa_visitor(h.s)>0 else N.data(h.s).until)
  h.btn(725,10,256,50,h.sim.PEOPLE[guest]+" 做客到 %02d:%02d"%[end/60,end%60],A.GOLD)
  h.text("点名字陪陪客人",602,35,16,A.TEAL)
 else:h.text("早上、午后和傍晚，各有一件新鲜事",738,35,18,A.SEA,474)
 if tab==0:_door(h)
 elif tab==2:_journal(h)
 elif panel=="roster":_roster(h)
 else:_friend(h)

func _door(h):
 var id=who if event.is_empty() else int(event.id)
 var mail=not event.is_empty() and event.choice>=0
 A.card(h,18,74,413,357)
 A.porch(h,id,event.is_empty(),mail)
 A.card(h,450,74,532,357)
 if event.is_empty():
  h.text("门廊安静了下来",225,314,24,A.SEA)
  h.text("有空去找街坊聊聊吧",225,375,18,A.RUST)
  A.letter(h,714,142)
  h.text("等一阵新的海风",714,207,24,A.SEA)
  h.text("每天 08:00、12:00、18:00 听听门外的动静",714,264,18)
  h.btn(495,327,442,66,"看看街坊",A.MINT)
  return
 var row=SCENES[int(event.scene)]
 var sender=h.sim.PEOPLE[id]
 var window=["晨间敲门","午后小事","晚间小事"][int(event.scene)%3]
 h.text(sender+"  ·  "+("寄来回信" if mail else window),225,309,24,A.SEA)
 h.text("第 %d 天"%((int(event.stamp)-1)/3+1)+"   /   "+row[0],225,354,18,A.RUST,370)
 h.text("点右侧的按钮收下回礼" if mail else "回应后，次日会收到一封回信",225,394,16,A.TEAL)
 if mail:
  var option=row[int(event.choice)+2]
  h.text("还记得那次"+option[0]+"吗？",716,127,24,A.SEA,470)
  Words.lines(h,option[5],716,204,21,20)
  h.line(496,260,938,260,"dec6a4",2.)
  h.text("信封里有  ·  "+gift_label(option[6]),716,291,18,A.RUST)
  h.btn(478,328,477,68,"收下回礼",A.GOLD)
  return
 h.text(row[0],716,112,26,A.SEA)
 Words.lines(h,row[1],715,166,22,19)
 for i in 2:
  var option=row[i+2]
  var price="  ·  $%d"%option[2] if option[2] else ""
  var hint="   ·   %d 分钟"%option[1]+price
  if option.size()>7:
   var block=home_reason(h.sim,id)
   if block!="":hint="   ·   "+block
  h.btn(475,216+i*77,481,69,option[0]+hint,A.GOLD if i==0 else A.MINT)
 h.btn(475,371,481,51,"这次先婉拒", "eee2cd",A.INK,17)

func _roster(h):
 for i in IDS.size():
  var id=IDS[i]
  var x=18+i%5*194
  var y=76+i/5*91
  var c=personality(h.s,id)
  var a=profile(h.s,id)
  var here=visitor(h.s)==id
  A.card(h,x,y,185,82,A.MINT if here else (A.GOLD if id==who else A.PAPER))
  h.dot(x+43,y+41,32,[A.BLUE,"add5ab",A.PEACH,"edcf94","eab5ce"][c])
  h.face(id,x+43,y+41,69)
  h.text(h.sim.PEOPLE[id],x+126,y+28,19,A.INK,94)
  var label="在家做客" if here else ("闹别扭" if a.hurt else Residents.TRAITS[c])
  h.text(label,x+126,y+56,16,A.RUST if a.hurt else A.TEAL)
 h.text("选位朋友聊聊",887,391,18,A.SEA)
 h.text("共 19 位街坊",887,421,16,A.TEAL)

func _friend(h):
 var s=h.s
 var name=h.sim.PEOPLE[who]
 var t=personality(s,who)
 var a=profile(s,who)
 A.card(h,18,74,413,357)
 A.porch(h,who,true)
 h.btn(39,97,92,42,"换人",A.PAPER,A.INK,16)
 h.text(name+"   ·   "+Residents.TRAITS[t]+"   /   "+TASTES[t],223,295,21,A.SEA,377)
 for i in 3:
  var x=97+i*128
  var value=[h.sim.greet(who),a.trust,a.love][i]
  h.text(["友情","信任","爱情"][i]+"  "+("—" if i==2 and not a.since else str(int(value))),x,332,17,A.INK,115)
  h.box(x-51,351,102,10,"eee2cd",5)
  h.box(x-51,351,value*1.02,10,["e59b44","519b82","d96172"][i],5)
 h.text("点这里看我和 "+name+" 的回忆",225,396,17,A.TEAL)
 A.card(h,450,74,532,357)
 if panel=="fight":
  h.text("真的要发脾气吗？",716,151,25,A.RUST)
  h.text("会失去信任，也会影响恋人间的爱情。",716,217,19)
  h.text("等冷静下来，再真诚道歉吧。",716,257,19)
  h.btn(477,325,217,68,"先冷静一下",A.MINT)
  h.btn(712,325,240,68,"说出气话  ·  5 分",A.PEACH)
  return
 if panel=="gift":
  h.text("挑一份小礼物",715,107,23,A.SEA)
  h.text("送给 "+name+"   /   "+TASTES[t]+"   ·   每人每天限一份",715,145,17,A.RUST)
  for i in 6:
   var x=467+i%3*169
   var y=169+i/3*126
   var label=GIFTS[i]+"  $%d"%PRICES[i] if i<5 else "下次再送"
   h.btn(x,y,156,113,"",A.MINT if i==t else ("f1e6cb" if i<5 else A.BLUE))
   if i<5:A.gift(h,x+78,y+41,i)
   h.text(label,x+78,y+(84 if i<5 else 56),17,A.INK,144)
  return
 var message=response
 if message=="":
  var past=latest(s,who)
  if a.hurt:message="上次的事还没说开。我们能聊聊吗？"
  elif not past.is_empty():message="第 %d 天   ·   "%past.day+past.label
  else:message="今天想一起做点什么？"
 Words.lines(h,message,717,129,24,19)
 for i in OPS.size():
  var x=462+i%4*128
  var y=184+i/4*81
  var bg=[A.MINT,A.BLUE,"eee2cb"][i/4]
  if i in [3,8,9]:bg=A.GOLD
  if i==7 or i==10:bg=A.PEACH
  var bye=i==5 and visitor(s)==who
  var done=not bye and used(s,who,i)
  if done:bg="e3e3d9"
  var hint="已聊过" if done else ("%d 分钟"%TIMES[i] if TIMES[i]>0 else "选去处")
  if i==3 and not done:hint="选礼物"
  if i==7 and not a.since:hint="恋人专属"
  if bye:hint="送到门口"
  h.btn(x,y,119,72,"",bg)
  h.text("送客" if bye else LABELS[i],x+60,y+23,18,A.INK)
  h.text(hint,x+60,y+51,15,A.SEA)

func _journal(h):
 var rows=log_rows(h)
 for i in 3:
  var index=i+3*page
  if index>=rows.size():break
  var a=rows[index]
  var y=77+i*98
  var name=h.sim.PEOPLE[int(a.id)]
  A.card(h,18,y,965,89)
  h.dot(66,y+44,35,A.BLUE)
  h.face(a.id,66,y+44,73)
  h.text(name,159,y+27,20,A.SEA,106)
  h.text("第 %d 天"%a.day,159,y+61,16,A.RUST,106)
  h.line(224,y+12,224,y+77,"e7d8bd",2.)
  h.text(a.name+"   ·   "+a.label,585,y+25,20,A.SEA,674)
  h.text(a.text,585,y+61,18,A.INK,682)
  h.text("找我",942,y+44,17,A.TEAL)
 if rows.is_empty():
  A.letter(h,499,172)
  h.text("一起做件小事，就有了第一段回忆",500,249,22,A.SEA)
 h.btn(20,378,252,56,"只看 "+h.sim.PEOPLE[who] if not only else "看全部回忆",A.MINT)
 h.text("共 %d 条   ·   保留最近 %d 条   /   %d 页"%[rows.size(),MAX_LOG,page+1],462,405,17,A.SEA,375)
 h.btn(668,378,141,56,"上一页",A.BLUE)
 h.btn(820,378,156,56,"下一页",A.GOLD)

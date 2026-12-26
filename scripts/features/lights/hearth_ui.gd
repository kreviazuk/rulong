extends RefCounted
const W=preload("res://scripts/features/lights/hearth_sim.gd")
const B=W.B
const A=W.A
const P=W.P
const FamilyArt=preload("res://scripts/features/lights/family_art.gd")
const Art=preload("res://scripts/features/lights/build_art.gd")
const IVORY="fff8e8"
const MILK="f2e9d5"
const SEA="246b64"
const INK="163e48"
const SKY="cde5ec"
const MINT="c6e8d8"
const GOLD="ffcb68"
const CLAY="f2b09b"
const BARS=["ec9457","e3b538","5cabc2","7c9fcb","53b598","d57b8e"]
var hot=[]

func button(h,x,y,w,height,label,op,value=null,color=MINT,size=17):
 h.btn(x,y,w,height,label,color,IVORY if color in [SEA,INK] else INK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func row(h,y,label,op,v=null,bg=MINT,height=43):
 button(h,737,y,241,height,label,op,v,bg)

func half(h,y,left,caption,op,v=null,bg=MINT):
 button(h,737 if left else 861,y,117,42,caption,op,v,bg,16)

func label(h,text,y,color=INK,size=16):
 h.text(text,857,y,size,color,244)

func header(h,text):
 h.text(text,831,31,21,INK,182)
 button(h,929,12,47,39,"×","back",null,MILK,23)
 h.line(739,61,972,61,"e2d7bf",2.)

func portrait(h,person,x,y,size):
 if person.id!=16:h.face(person.id,x,y,size)
 else:FamilyArt.actor(h,x,y+size*.45,person.portrait,size/110.,.4)

func draw(h,g):
 hot.clear()
 var d=h.data
 var k=d.selected
 var w=g.world
 var r=g.current(h)
 h.box(0,0,1000,450,INK)
 if g.stage.texture()!=null and DisplayServer.get_name()!="headless":
  h.ui.draw_texture_rect(g.stage.texture(),Rect2(0,43,710,358),false)
 if g.pick>=0 and g.pick/54==g.level and g.mode in ["rotate","use","move"]:
  var p=g.stage.project(g.pick%54)
  if Rect2(20,19,668,316).has_point(p):
   h.oval(p.x,p.y+44,23,9,"ffd58299")
   h.oval(p.x,p.y+44,15,5,"fff5dcd1")
 for j in 3:
  button(h,2+j*66,0,61,37,P.FLOORS[j],"floor",j,GOLD if j==g.level else IVORY,16)
 button(h,201,0,80,37,"全景" if g.stage.zoomed else "近看","focus",null,SKY,16)
 var event=B.Visits.notice(h.s)
 button(h,287,0,128,37,event if event!="" else "拜访街坊","visit",-1,GOLD if event!="" else MINT,16)
 button(h,422,0,90,37,"家里事","go","log",IVORY,16)
 button(h,519,0,89,37,"平面图","plan",null,MINT,16)
 if w.plan.owned:button(h,615,0,93,37,"布置","go","edit",GOLD,16)
 var idx=0
 var width=mini(126,451/w.members.size())
 for who in w.members:
  var person=w.members[who]
  var x=1+idx*width
  var bg=GOLD if who==k else IVORY
  h.box(x,405,width-4,43,bg,12)
  portrait(h,person,x+20,426,34)
  h.text(person.name,x+width*.5+15,418,16,INK,width-42)
  var actor=d.actors[who]
  var caption="自主" if actor.free else "空闲"
  if not actor.queue.is_empty():caption=A.info(actor.queue[0][1])[1]
  h.text(caption,x+width*.5+15,437,13,SEA,width-40)
  hot.append([Rect2(x,405,width-4,43),"select",who])
  idx+=1
 if w.plan.owned:
  for n in 4:button(h,455+64*n,405,60,40,["暂停","1 倍","2 倍","4 倍"][n],"speed",B.SPEED[n],GOLD if int(d.speed)==B.SPEED[n] else IVORY,16)
 if g.mode=="paint" and g.brush>0:badge(h,"点地板摆放  ·  "+P.STUFF[g.brush])
 elif g.mode=="move":badge(h,"点空地移动  ·  "+P.STUFF[w.plan.cells[g.moving][1]])
 elif g.mode=="edit":badge(h,"点家具旋转、搬动或升级")
 elif g.priority:badge(h,"插队中  ·  点家具优先安排")

 h.box(720,1,275,447,IVORY,19)
 match g.mode:
  "home":home(h,g,r,k)
  "welcome":welcome(h,g)
  "queue":queue(h,g,r)
  "use":actions(h,g,r)
  "family":family(h,g)
  "edit","rotate","paint","move":edit(h,g)
  "trait","goal","profile","confirm":profile(h,g,r)
  "pet","garden","sleep","log":extras(h,g)

func badge(h,text):
 h.box(170,53,370,33,"113f49e4",16)
 h.text(text,355,69,16,IVORY,350)

func welcome(h,g):
 var p=g.world.plan
 var info=P.SITES[p.style]
 h.text("海边的新家",857,39,24,INK)
 h.oval(856,124,88,54,"c8e6d7")
 Art.tree(h,800,138,.98)
 Art.thing(h,2,872,136)
 h.face(0,864,102,80)
 label(h,info[0]+"  ·  三层",201,INK,22)
 label(h,"入住后，家人会在这里生活",237,SEA)
 label(h,"海景公寓和原租约都会保留",262,SEA)
 row(h,297,"购地入住   $%d"%info[1],"buy",null,GOLD,54)
 row(h,367,"换地皮或设计户型","plan",null,MINT,52)

func home(h,g,r,k):
 var person=g.world.members[k]
 var mood=B.mood(h.s,r,k)
 var stats=B.needs(h.s,r,k)
 portrait(h,person,769,45,67)
 h.text(person.name+"  ·  %d 岁"%person.age,888,27,20,INK,172)
 h.text(A.NATURE[r.trait]+"   /   "+A.MOODS[mood],888,56,17,SEA,169)
 hot.append([Rect2(734,8,244,71),"go","profile"])
 for idx in 6:
  var y=94+idx*21
  h.text(B.Daily.LABELS[idx],759,y,15,INK)
  h.box(787,y-4,152,9,"e9dfcb",4)
  h.box(787,y-4,1.52*stats[idx],9,"d66349" if stats[idx]<25 else BARS[idx],4)
  h.text(stats[idx],960,y,14,INK)
 var title="点家具安排活动"
 if not r.queue.is_empty():
  var task=r.queue[0]
  title=A.info(task[1])[1]+"   ·   "+("走近中" if r.progress==0 else "还需 %d 分"%maxi(1,A.cost(task[1],int(r.trait))-r.progress))
 label(h,title,227,SEA,17)
 half(h,249,true,"安排  %d / 6"%r.queue.size(),"go","queue",GOLD)
 half(h,249,false,"自主  "+("开" if r.free else "关"),"auto",null,SEA if r.free else MINT)
 half(h,299,true,"性格与心愿","go","profile")
 half(h,299,false,"亲友往来","visit",0,SKY)
 half(h,349,true,"宠物","go","pet",MILK)
 half(h,349,false,"菜园","go","garden",MILK)
 half(h,399,true,"家人互动","go","family",SKY)
 half(h,399,false,"过夜","go","sleep",GOLD)

func queue(h,g,r):
 header(h,g.world.members[h.data.selected].name+" 的安排")
 if r.queue.is_empty():
  label(h,"今天想做些什么？",141,SEA,20)
  label(h,"点家具安排，点空地走过去",189)
  label(h,"可以连续排六件事",221)
 for i in r.queue.size():
  var y=70+i*48
  var j=r.queue[i]
  var progress=float(r.progress)/A.cost(j[1],int(r.trait)) if i==0 else 0.
  h.box(734,y,147,41,MILK,10)
  h.box(734,y+35,147*minf(progress,1.),6,SEA,3)
  h.text("%d  %s"%[i+1,A.info(j[1])[1]],807,y+19,15,INK,140)
  if i:button(h,886,y,43,40,"上移","up",i,MINT,14)
  button(h,934,y,44,40,"取消","cancel",i,CLAY,14)
 half(h,364,true,"下一项插队","first",null,GOLD)
 half(h,364,false,"清空","clear",null,MILK)
 label(h,"关掉面板仍会继续，离家暂停",429,SEA,14)

func actions(h,g,r):
 var i=g.pick
 var id=int(g.world.plan.cells[i][1])
 header(h,P.STUFF[id]+"  ·  "+P.FLOORS[i/54])
 var quality=int(h.data.quality.get(str(i),0))
 var tag=g.world.wear(i)
 var info=["普通","舒适","精品"][quality]+"    食材 %d"%h.s.meals
 if tag:info+="    耐久 %d/4"%(4-g.world.plan.wear[tag])
 label(h,info,84,SEA)
 var y=108
 var options=A.available(id)
 if tag:
  if g.world.plan.wear[tag]>=4:options=["repair"]
  else:options.erase("repair")
 if id in [17,18]:
  var state=B.plants(h.s,h.data)
  for key in A.FARM:
   if key not in [["sow"],["water"],[],["pick","sell"]][state]:options.erase(key)
 for op in options:
  var a=A.info(op)
  var name=a[1]
  if op=="18" and g.world.plan.water>g.world.plan.harvest and h.s.day>g.world.plan.water:name="收获水果"
  var reason=g.world.reason(h,h.data.selected,[i,op,""],not g.priority)
  row(h,y,name+"   ·   %d 分"%A.cost(op,int(r.trait)),"queue",op,MILK if reason!="" else (GOLD if y==108 else MINT))
  y+=52
 if id in [7,25,32]:row(h,y,"独自挑战翻翻乐","pairs","",SKY)
 if id in [17,18]:row(h,y,"看看菜园","go","garden",SKY)
 if id in [22,30]:row(h,y,"看看宠物","go","pet",SKY)
 if id in [1,29]:row(h,y,"睡到明早","go","sleep",SKY)
 if id in [3,6,31] and h.s.meals<1 and id!=6:row(h,y,"去冰箱补货","find",[6,14],SKY)
 half(h,391,true,"安排  %d / 6"%r.queue.size(),"go","queue",MILK)
 half(h,391,false,"布置","go","rotate",SKY)


func family(h,g):
 var k=h.data.selected
 var people=g.world.members
 if g.partner==k or not people.has(g.partner):
  header(h,"和谁一起玩")
  var y=79
  for who in people:
   if who==k:continue
   row(h,y,people[who].name+"   ·   %d 岁"%people[who].age,"mate",who)
   y+=51
  if people.size()==1:
   label(h,"一个人住，也可以约朋友",112)
   row(h,158,"邀请街坊来家里","visit",0,GOLD)
  else:row(h,y,"约一位朋友","visit",0,GOLD)
  row(h,362,"独自挑战翻翻乐","pairs","",SKY)
  return
 var other=people[g.partner]
 header(h,other.name+"  ·  "+A.MOODS[B.mood(h.s,h.data.actors[g.partner],g.partner)])
 var relative=people[k] if other.id==0 else other
 var value=B.Kids.bond(h.s,relative.name) if relative.id==16 else h.sim.greet(relative.id)
 label(h,"亲密 %d    /    %d 岁"%( [value,other.age] ),87,SEA)
 var y=108
 for op in A.FRIEND:
  if op=="feedbaby" and other.age>=3:continue
  if A.info(op)[7]>people[k].age:continue
  row(h,y,A.info(op)[1],"friend",op,GOLD if op=="hug" else MINT,39)
  y+=47
 if other.age>=3 and people[k].age>=3:row(h,343,"一起玩翻翻乐","pairs",g.partner,GOLD)
 half(h,398,true,"切换到对方","switch",null,SKY)
 if other.id>0 and other.id!=16:half(h,398,false,"一起探险","games",other.id,GOLD)
 else:half(h,398,false,"一起玩桌游","find",[25,7,11,32],GOLD)

func edit(h,g):
 var d=h.data
 if g.mode=="move":
  header(h,"移动家具")
  label(h,"点新的位置即可放下",129,SEA)
  row(h,334,"先不搬了","back")
 elif g.mode=="rotate":
  var cell=g.world.plan.cells[g.pick]
  var item=int(cell[1])
  var key=str(g.pick)
  header(h,P.STUFF[item] if item else P.TILES[cell[0]])
  var y=78
  if item:
   half(h,y,true,"旋转 90°","turn",null,GOLD)
   half(h,y,false,"移动","move")
   y+=53
   var q=int(d.quality.get(key,0))
   if q<2:row(h,y,"升级舒适度   $%d"%(15*(q+1)),"upgrade",null,MINT)
   else:label(h,"精品家具  ·  最高舒适度",y+20,SEA)
   y+=54
   row(h,y,"收起家具","erase",null,CLAY)
   y+=54
  if item in [1,29] or cell[2]==2 or cell[3]==2:
   var person=d.locks.get(key,"")
   var who=g.world.members[d.selected].name
   var title="分床给 " if item in [1,29] else "仅允许通行  ·  "
   row(h,y,"取消专用" if person==d.selected else title+who,"lock",null,SKY)
   if person!="":label(h,"专用  ·  "+B.roster(h.sim,true)[person].name,y+67,SEA)
  row(h,361,"其他布置","go","edit",GOLD)
 elif g.mode=="paint":
  header(h,["起居","兴趣","花园","家用"][g.page]+"家具")
  for j in 8:
   var id=1+g.page*8+j
   var x=736+j%2*124
   var y=75+j/2*70
   button(h,x,y,117,62,"","brush",id,GOLD if g.brush==id else MILK)
   Art.thing(h,id,x+30,y+31)
   h.text(P.STUFF[id],x+86,y+31,16,INK,56)
  for j in 4:button(h,737+j*61,366,55,48,["起居","兴趣","花园","家用"][j],"page",j,SEA if g.page==j else MINT,16)
 else:
  header(h,"布置你的家")
  label(h,"选中床可分配给当前成员",91,SEA)
  row(h,119,"添置家具  ·  32 款","go","paint",GOLD,51)
  row(h,184,"换配色  ·  "+W.COLORS[d.theme],"theme")
  row(h,238,"画墙、门窗和地板","plan",null,SKY)
  row(h,292,"撤销摆放","undo",null,MILK)
  row(h,368,"布置好了","back",null,SEA)

func profile(h,g,r):
 var name=g.world.members[h.data.selected].name
 if g.mode=="confirm":
  header(h,"确认卖房")
  label(h,"卖出可收回 $%d"%g.sale_value(),113,INK,22)
  label(h,"保留户型图、宠物和家庭进度",171,SEA)
  label(h,"清空作物、升级和待办安排",209)
  row(h,278,"继续住在这里","back",null,GOLD)
  row(h,340,"确认卖出住宅","sell",null,CLAY)
 elif g.mode=="trait":
  header(h,"生活习惯")
  for i in 10:
   var x=737+i%2*123
   var y=80+i/2*67
   button(h,x,y,117,59,"","trait",i,GOLD if r.trait==i else MILK)
   h.text(A.NATURE[i],x+59,y+17,17,INK)
   h.text(A.BONUS[i],x+59,y+41,13,SEA,109)
 elif g.mode=="goal":
  header(h,"选择心愿")
  for i in 6:
   var y=72+i*60
   var done=int(r.badges)&(1<<i)
   button(h,737,y,240,53,"","goal",i,GOLD if r.goal==i else MILK)
   h.text(A.GOALS[i]+"  "+("★" if done else "%d / 5"%r.counts[i]),856,y+15,17,INK)
   h.text(A.HINTS[i],856,y+37,14,SEA)
 else:
  header(h,name+" 的心愿")
  var goal=int(r.goal)
  label(h,A.GOALS[goal]+"   %d / 5"%r.counts[goal],100,SEA,21)
  for i in 5:h.dot(787+i*35,135,9,GOLD if i<r.counts[goal] else "e5dcc6")
  label(h,A.HINTS[goal],166,INK)
  label(h,"每项首次完成得 $30",192,SEA,14)
  row(h,220,"更换心愿","go","goal",GOLD)
  row(h,275,"生活习惯  ·  "+A.NATURE[r.trait],"go","trait")
  label(h,A.BONUS[r.trait],343,SEA)
  row(h,374,"查看出售估价","go","confirm",MILK)

func extras(h,g):
 var d=h.data
 if g.mode=="pet":
  var kind=B.pet(h.s,d)
  header(h,"家有萌宠")
  Art.thing(h,30 if kind==1 else 22,856,118)
  if kind==0:
   label(h,"领养一只小伙伴",175,INK,20)
   row(h,225,"领养小猫  ·  奶泡","adopt",true,GOLD)
   row(h,284,"领养小狗  ·  栗子","adopt",false,MINT)
   label(h,"原来养的小狗也会来新家",377,SEA)
  else:
   var dog=B.dog(h.s)
   var name="奶泡" if kind==1 else ["栗子","奶油"][dog.id]
   label(h,name+"   亲密 %d"%(d.bond if kind==1 else dog.bond),180,INK,21)
   label(h,"添粮、梳毛和练习握手",224,SEA)
   row(h,267,"去和它玩","find",[22,30],GOLD)
   row(h,323,"布置宠物角","go","paint",SKY)
   if d.cat and not dog.is_empty():row(h,380,"换小狗来玩" if kind==1 else "换奶泡来玩","pet_swap",null,MILK)
   elif kind==2:label(h,"在「兴趣爱好」还可以遛狗",404,SEA)
 elif g.mode=="garden":
  header(h,"小菜园")
  Art.tree(h,856,136,1.26)
  label(h,W.CROPS[d.crop]+"    "+["等播种","需要浇水","生长中","可以收获"][B.plants(h.s,d)],190,INK,20)
  label(h,"浇水后 %d 天  ·  食材 %d 或 $%d"%[d.crop+1,W.DELIVERY[d.crop],W.VALUE[d.crop]],230,SEA)
  if d.plant==0:row(h,264,"换种子","crop",null,MINT)
  row(h,323,"去花圃或果树","find",[17,18],GOLD)
  label(h,"三层花圃共用一块菜地",402,SEA)
 elif g.mode=="sleep":
  header(h,"结束这一天")
  h.face(0,857,132,84)
  label(h,"睡到明早 08:00",201,INK,22)
  label(h,"家人一起休息，清空今天的安排",239,SEA,15)
  row(h,292,"继续今天","back")
  row(h,356,"晚安，枫叶湾","sleep",null,GOLD,52)
 else:
  header(h,"家里事  ·  %d 件作品"%d.works)
  if d.log.is_empty():label(h,"第一段家庭回忆等你留下",187,SEA)
  for i in 6:
   if g.page*6+i>=d.log.size():break
   var t=d.log[g.page*6+i]
   var split=t.find("   ")
   var y=70+i*52
   h.box(733,y,249,48,MILK,10)
   h.text(t.left(split),857,y+13,13,SEA)
   h.text(t.substr(split+3),857,y+33,16,INK,235)
  if g.page>0:half(h,390,true,"上页","page",g.page-1)
  if g.page*6+6<d.log.size():half(h,390,false,"下页","page",g.page+1)

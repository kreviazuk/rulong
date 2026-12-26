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
 if w.smoke_at>=0 and w.smoke_until>h.time and w.smoke_at/54==g.level and g.mode in ["home","queue"]:
  var events=h.sim.Lights.Town.read(h.s).get("events",[])
  if not events.is_empty() and events[0].key=="smoke":
   var stove=g.stage.project(w.smoke_at%54)
   if Rect2(24,9,600,324).has_point(stove):
    for i in 8:
     var drift=fposmod(h.time*.6+i/8.,1.)
     var x=stove.x+10*sin(drift*3.+i*.9)
     var y=stove.y+21-drift*44
     if y>=55:h.dot(x,y,6+drift*6,Color(.28,.29,.32,(1.-drift)*.62))
    button(h,stove.x+24,maxf(50,stove.y-24),47,44,"!","incident",null,"fc9e73",23)
 for j in 3:
  button(h,2+j*66,0,61,37,P.FLOORS[j],"floor",j,GOLD if j==g.level else IVORY,16)
 button(h,201,0,80,37,"Wide" if g.stage.zoomed else "Follow","focus",null,SKY,16)
 var event=B.Visits.notice(h.s)
 button(h,287,0,128,37,event if event!="" else "Visit neighbors","visit",-1,GOLD if event!="" else MINT,16)
 button(h,422,0,90,37,"Journal","go","log",IVORY,16)
 button(h,519,0,89,37,"Floor plan","plan",null,MINT,16)
 if w.plan.owned:button(h,615,0,93,37,"Decor","go","edit",GOLD,16)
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
  var caption="Auto" if actor.free else "Idle"
  if B.Together.busy(d,who):
   var pair=B.Together.current(d)
   caption="Together" if pair.progress>=0 else "Invitation"
  if not actor.queue.is_empty():caption=A.info(actor.queue[0][1])[1]
  h.text(caption,x+width*.5+15,437,13,SEA,width-40)
  hot.append([Rect2(x,405,width-4,43),"select",who])
  idx+=1
 if w.plan.owned:
  for n in 4:button(h,455+64*n,405,60,40,["Pause","1×","2×","4×"][n],"speed",B.SPEED[n],GOLD if int(d.speed)==B.SPEED[n] else IVORY,16)
 if g.mode=="paint" and g.brush>0:badge(h,"Tap floor to place  ·  "+P.STUFF[g.brush])
 elif g.mode=="move":badge(h,"Tap a spot to move  ·  "+P.STUFF[w.plan.cells[g.moving][1]])
 elif g.mode=="edit":badge(h,"Tap furniture to turn, move or upgrade")
 elif g.mode in ["home","queue","family","use"] and B.Together.ready(w,B.Together.current(d)):
  together(h,w,B.Together.current(d))
 elif g.priority:badge(h,"Tap furniture to put an action first")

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

func together(h,w,p):
 var a=B.Together.ACTIVITIES[p.kind]
 var asking=p.progress<0
 var speaker=B.Together.speaker(p)
 var line=a[1] if asking else (a[2] if speaker==p.by else a[3])
 var span=334 if asking else 440
 var center=98+span*.5
 h.box(37,49,636,61,"123f49f5",16)
 portrait(h,w.members[speaker],68,79,44)
 var title=w.members[speaker].name+" to "+w.members[p.to if speaker==p.by else p.by].name
 h.text(title+"   ·   "+a[0]+"   ·   %d min"%a[5],center,66,15,GOLD,span)
 h.text(line,center,90,17,IVORY,span)
 if asking:
  button(h,446,57,103,45,"Join in","together",true,GOLD)
  button(h,558,57,105,45,"Not now","together",false,MILK)
 else:
  h.box(100,104,436*float(p.progress)/a[5],3,MINT,1)
  button(h,558,57,105,45,"Stop","together",false,MILK)
 # Keep taps on a speech bubble from sending a person to the tile below.
 hot.append([Rect2(37,49,636,61),"bubble",null])

func badge(h,text):
 h.box(170,53,370,33,"113f49e4",16)
 h.text(text,355,69,16,IVORY,350)

func welcome(h,g):
 var p=g.world.plan
 var info=P.SITES[p.style]
 h.text("Your seaside home",857,39,24,INK,244)
 h.oval(856,124,88,54,"c8e6d7")
 Art.tree(h,800,138,.98)
 Art.thing(h,2,872,136)
 h.face(0,864,102,80)
 label(h,info[0]+"  ·  Three floors",201,INK,22)
 label(h,"Move in and watch your family settle in",237,SEA)
 label(h,"Your apartment and lease stay yours",262,SEA)
 row(h,297,"Move in   $%d"%info[1],"buy",null,GOLD,54)
 row(h,367,"Change lot or layout","plan",null,MINT,52)

func home(h,g,r,k):
 var person=g.world.members[k]
 var mood=B.mood(h.s,r,k)
 var stats=B.needs(h.s,r,k)
 portrait(h,person,769,45,67)
 h.text(person.name+"  ·  Age %d"%person.age,888,27,20,INK,172)
 h.text(A.NATURE[r.trait]+"   /   "+A.MOODS[mood],888,56,17,SEA,169)
 hot.append([Rect2(734,8,244,71),"go","profile"])
 for idx in 6:
  var y=81+(idx/2)*43
  var x=737+(idx%2)*124
  h.box(x,y,117,40,MILK,9)
  h.text(B.Daily.LABELS[idx],x+40,y+13,15,INK,68)
  h.text(stats[idx],x+94,y+13,15,INK)
  h.box(x+8,y+26,100,7,"dbd2bb",3)
  if stats[idx]>0:h.box(x+8,y+26,stats[idx],7,"d66349" if stats[idx]<25 else BARS[idx],3)
  hot.append([Rect2(x,y,117,40),"need",idx])
 var title="Tap a need to queue a task"
 if not r.queue.is_empty():
  var task=r.queue[0]
  title=A.info(task[1])[1]+"   ·   "+("Walking" if r.progress==0 else "%d min left"%maxi(1,A.cost(task[1],int(r.trait))-r.progress))
 label(h,title,227,SEA,17)
 half(h,249,true,"Queue  %d / 6"%r.queue.size(),"go","queue",GOLD)
 half(h,249,false,"Auto  "+("On" if r.free else "Off"),"auto",null,SEA if r.free else MINT)
 half(h,299,true,"Traits & wishes","go","profile")
 half(h,299,false,"Friends","visit",0,SKY)
 half(h,349,true,"Pets","go","pet",MILK)
 half(h,349,false,"Garden","go","garden",MILK)
 half(h,399,true,"Family","go","family",SKY)
 half(h,399,false,"Sleep","go","sleep",GOLD)

func queue(h,g,r):
 header(h,g.world.members[h.data.selected].name+" · Queue")
 if r.queue.is_empty():
  label(h,"What's the plan today?",141,SEA,20)
  label(h,"Tap an item to use it or a tile to walk",189)
  label(h,"Queue up to six tasks",221)
 for i in r.queue.size():
  var y=70+i*48
  var j=r.queue[i]
  var progress=float(r.progress)/A.cost(j[1],int(r.trait)) if i==0 else 0.
  h.box(734,y,147,41,MILK,10)
  h.box(734,y+35,147*minf(progress,1.),6,SEA,3)
  h.text("%d  %s"%[i+1,A.info(j[1])[1]],807,y+19,15,INK,140)
  if i:button(h,886,y,43,40,"Up","up",i,MINT,14)
  button(h,934,y,44,40,"Cancel","cancel",i,CLAY,14)
 half(h,364,true,"Put next task first","first",null,GOLD)
 half(h,364,false,"Clear","clear",null,MILK)
 if not r.queue.is_empty() and r.queue[0][1] in g.Cook.RECIPES:
  button(h,345,54,342,50,"Cook along   ·   "+g.Cook.RECIPES[r.queue[0][1]][0],"cook","",GOLD,18)
 var why=g.world.motive.get(h.data.selected,"")
 label(h,"Auto  ·  "+why if why!="" else "Manual queues pause when out.",429,SEA,14)

func actions(h,g,r):
 var i=g.pick
 var id=int(g.world.plan.cells[i][1])
 header(h,P.STUFF[id]+"  ·  "+P.FLOORS[i/54])
 var quality=int(h.data.quality.get(str(i),0))
 var tag=g.world.wear(i)
 var info=["Basic","Cozy","Deluxe"][quality]+"    Food %d"%h.s.meals
 if tag:info+="    Wear %d/4"%(4-g.world.plan.wear[tag])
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
  if op=="18" and g.world.plan.water>g.world.plan.harvest and h.s.day>g.world.plan.water:name="Pick fruit"
  var reason=g.world.reason(h,h.data.selected,[i,op,""],not g.priority)
  row(h,y,name+"   ·   %d min"%A.cost(op,int(r.trait)),"queue",op,MILK if reason!="" else (GOLD if y==108 else MINT))
  y+=47 if id in [3,31] else 52
 if id in [3,31] and not options.has("repair"):
  row(h,y,"Cook along   ·   "+("Soup" if id==3 else "Cookies"),"cook",str(id),SEA)
  y+=47
  if h.s.meals>=1:
   row(h,y,"Cook along   ·   Cake","cook","bake",SKY)
   y+=47
  if h.s.meals>=2:row(h,y,"Cook along   ·   Family stew","cook","party",MINT)
 if id in [7,25,32]:row(h,y,"Match pairs solo","pairs","",SKY)
 if id in [17,18]:row(h,y,"See garden","go","garden",SKY)
 if id in [22,30]:row(h,y,"See pets","go","pet",SKY)
 if id in [1,29]:row(h,y,"Sleep overnight","go","sleep",SKY)
 if id in [3,6,31] and h.s.meals<1 and id!=6:row(h,y,"Get food at fridge","find",[6,14],SKY)
 half(h,391,true,"Queue  %d / 6"%r.queue.size(),"go","queue",MILK)
 half(h,391,false,"Decor","go","rotate",SKY)


func family(h,g):
 var k=h.data.selected
 var people=g.world.members
 if g.partner==k or not people.has(g.partner):
  header(h,"Pick a playmate")
  var y=79
  for who in people:
   if who==k:continue
   row(h,y,people[who].name+"   ·   Age %d"%people[who].age,"mate",who)
   y+=51
  if people.size()==1:
   label(h,"Living solo? Invite a friend.",112)
   row(h,158,"Invite a neighbor","visit",0,GOLD)
  else:row(h,y,"Call a friend","visit",0,GOLD)
  row(h,362,"Match pairs solo","pairs","",SKY)
  return
 var other=people[g.partner]
 header(h,other.name+"  ·  "+A.MOODS[B.mood(h.s,h.data.actors[g.partner],g.partner)])
 var relative=people[k] if other.id==0 else other
 var value=B.Kids.bond(h.s,relative.name) if relative.id==16 else h.sim.greet(relative.id)
 label(h,"Bond %d    /    Age %d"%( [value,other.age] ),87,SEA)
 var y=108
 for op in A.FRIEND:
  if op=="feedbaby" and other.age>=3:continue
  if A.info(op)[7]>people[k].age:continue
  row(h,y,A.info(op)[1],"friend",op,GOLD if op=="hug" else MINT,39)
  y+=47
 if other.age>=3 and people[k].age>=3:row(h,343,"Play matching pairs","pairs",g.partner,GOLD)
 half(h,398,true,"Switch to them","switch",null,SKY)
 if other.id>0 and other.id!=16:half(h,398,false,"Explore together","games",other.id,GOLD)
 else:half(h,398,false,"Board game","find",[25,7,11,32],GOLD)

func edit(h,g):
 var d=h.data
 if g.mode=="move":
  header(h,"Move furniture")
  label(h,"Tap a new spot to place it",129,SEA)
  row(h,334,"Cancel move","back")
 elif g.mode=="rotate":
  var cell=g.world.plan.cells[g.pick]
  var item=int(cell[1])
  var key=str(g.pick)
  header(h,P.STUFF[item] if item else P.TILES[cell[0]])
  var y=78
  if item:
   half(h,y,true,"Turn 90°","turn",null,GOLD)
   half(h,y,false,"Move","move")
   y+=53
   var q=int(d.quality.get(key,0))
   if q<2:row(h,y,"More comfort   $%d"%(15*(q+1)),"upgrade",null,MINT)
   else:label(h,"Deluxe  ·  Max comfort",y+20,SEA)
   y+=54
   row(h,y,"Put away","erase",null,CLAY)
   y+=54
  if item in [1,29] or cell[2]==2 or cell[3]==2:
   var person=d.locks.get(key,"")
   var who=g.world.members[d.selected].name
   var title="Assign to " if item in [1,29] else "Only admit  ·  "
   row(h,y,"Clear access rule" if person==d.selected else title+who,"lock",null,SKY)
   if person!="":label(h,"Reserved  ·  "+B.roster(h.sim,true)[person].name,y+67,SEA)
  row(h,361,"More decor","go","edit",GOLD)
 elif g.mode=="paint":
  header(h,["Living","Leisure","Garden","Home"][g.page]+" furniture")
  for j in 8:
   var id=1+g.page*8+j
   var x=736+j%2*124
   var y=75+j/2*70
   button(h,x,y,117,62,"","brush",id,GOLD if g.brush==id else MILK)
   Art.thing(h,id,x+30,y+31)
   var names=P.STUFF[id].split(" ")
   for n in names.size():h.text(names[n],x+85,y+31+(n*2+1-names.size())*9,15,INK,58)
  for j in 4:button(h,737+j*61,366,55,48,["Living","Leisure","Garden","Home"][j],"page",j,SEA if g.page==j else MINT,16)
 else:
  header(h,"Decorate")
  label(h,"Pick a bed to assign to this person",91,SEA)
  row(h,119,"Add furniture  ·  32 choices","go","paint",GOLD,51)
  row(h,184,"Palette  ·  "+W.COLORS[d.theme],"theme")
  row(h,238,"Draw walls, doors and floors","plan",null,SKY)
  row(h,292,"Undo placement","undo",null,MILK)
  row(h,368,"Done","back",null,SEA)

func profile(h,g,r):
 var name=g.world.members[h.data.selected].name
 if g.mode=="confirm":
  header(h,"Sell home?")
  label(h,"Get $%d for your home"%g.sale_value(),113,INK,22)
  label(h,"Keep layout, pets and family progress",171,SEA)
  label(h,"Lose crops, upgrades and queues",209)
  row(h,278,"Stay here","back",null,GOLD)
  row(h,340,"Confirm sale","sell",null,CLAY)
 elif g.mode=="trait":
  header(h,"Traits")
  for i in 10:
   var x=737+i%2*123
   var y=80+i/2*67
   button(h,x,y,117,59,"","trait",i,GOLD if r.trait==i else MILK)
   h.text(A.NATURE[i],x+59,y+17,17,INK)
   h.text(A.BONUS[i],x+59,y+41,13,SEA,109)
 elif g.mode=="goal":
  header(h,"Pick a wish")
  for i in 6:
   var y=72+i*60
   var done=int(r.badges)&(1<<i)
   button(h,737,y,240,53,"","goal",i,GOLD if r.goal==i else MILK)
   h.text(A.GOALS[i]+"  "+("★" if done else "%d / 5"%r.counts[i]),856,y+15,17,INK,225)
   h.text(A.HINTS[i],856,y+37,14,SEA,225)
 else:
  header(h,name+" · Wish")
  var goal=int(r.goal)
  label(h,A.GOALS[goal]+"   %d / 5"%r.counts[goal],100,SEA,21)
  for i in 5:h.dot(787+i*35,135,9,GOLD if i<r.counts[goal] else "e5dcc6")
  label(h,A.HINTS[goal],166,INK)
  label(h,"Earn $30 for each new wish",192,SEA,14)
  row(h,220,"Change wish","go","goal",GOLD)
  row(h,275,"Trait  ·  "+A.NATURE[r.trait],"go","trait")
  label(h,A.BONUS[r.trait],343,SEA)
  row(h,374,"Get sale estimate","go","confirm",MILK)

func extras(h,g):
 var d=h.data
 if g.mode=="pet":
  var kind=B.pet(h.s,d)
  header(h,"Family pets")
  Art.thing(h,30 if kind==1 else 22,856,118)
  if kind==0:
   label(h,"Adopt a new friend",175,INK,20)
   row(h,225,"Adopt Froth the cat","adopt",true,GOLD)
   row(h,284,"Adopt Chestnut the dog","adopt",false,MINT)
   row(h,354,"Pet nursery","nursery",null,SKY)
  else:
   var dog=B.dog(h.s)
   var name="Froth" if kind==1 else ["Chestnut","Cream"][dog.id]
   label(h,name+"   Bond %d"%(d.bond if kind==1 else dog.bond),180,INK,21)
   row(h,207,"Pet nursery","nursery",null,MINT)
   row(h,267,"Play together","find",[22,30],GOLD)
   row(h,323,"Add a pet corner","go","paint",SKY)
   if d.cat and not dog.is_empty():row(h,380,"Play with dog" if kind==1 else "Play with Froth","pet_swap",null,MILK)
   elif kind==2:label(h,"Walk your dog from Hobbies",404,SEA)
 elif g.mode=="garden":
  header(h,"Veggie patch")
  Art.tree(h,856,136,1.26)
  label(h,W.CROPS[d.crop]+"    "+["Ready to plant","Needs water","Growing","Ready to pick"][B.plants(h.s,d)],190,INK,20)
  label(h,"%d days after watering  ·  %d food or $%d"%[d.crop+1,W.DELIVERY[d.crop],W.VALUE[d.crop]],230,SEA)
  if d.plant==0:row(h,264,"Change seeds","crop",null,MINT)
  row(h,323,"Find a flower bed or tree","find",[17,18],GOLD)
  label(h,"All floors share one plot",402,SEA)
 elif g.mode=="sleep":
  header(h,"End the day")
  h.face(0,857,132,84)
  label(h,"Sleep until 08:00",201,INK,22)
  label(h,"Everyone rests and clears their queue",239,SEA,15)
  row(h,292,"Keep playing","back")
  row(h,356,"Good night, Maple Bay","sleep",null,GOLD,52)
 else:
  header(h,"Journal  ·  %d works"%d.works)
  if d.log.is_empty():label(h,"Start making family memories",187,SEA)
  for i in 6:
   if g.page*6+i>=d.log.size():break
   var t=d.log[g.page*6+i]
   var split=t.find("   ")
   var y=70+i*52
   h.box(733,y,249,48,MILK,10)
   h.text(t.left(split),857,y+13,13,SEA)
   h.text(t.substr(split+3),857,y+33,16,INK,235)
  if g.page>0:half(h,390,true,"Prev","page",g.page-1)
  if g.page*6+6<d.log.size():half(h,390,false,"Next","page",g.page+1)

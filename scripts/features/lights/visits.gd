extends "res://scripts/features/lights/visit_book.gd"

const A=preload("res://scripts/features/lights/visit_art.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
const TABS=["At the door","Neighbors","Memories"]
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
 if Rect2(482,10,226,50).has_point(p) and h.sim.Lights.Calls.active(h.s)>0:
  if h.action.is_valid():h.action.call("calls",h.sim.Lights.Calls.active(h.s))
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
  if panel=="shelf":
   if Rect2(18,378,207,56).has_point(p):panel=""
   else:
    for i in IDS.size():
     if slot_rect(i).has_point(p):
      focus(h,IDS[i])
      return
   return
  if Rect2(286,378,201,56).has_point(p):
   panel="shelf"
   return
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
 var inside=h.sim.Lights.Calls.active(h.s)
 if inside>0:
  h.btn(482,10,226,50,"Spend time together" if guest>0 else "Step inside",A.TEAL,A.PAPER)
  if guest<1:h.text("At "+h.sim.PEOPLE[inside]+"'s home",848,35,19,A.SEA,250)
 if guest>0:
  var end=int(h.s.extensions.lights.build.until if N.villa_visitor(h.s)>0 else N.data(h.s).until)
  h.btn(725,10,256,50,h.sim.PEOPLE[guest]+" here until %02d:%02d"%[end/60,end%60],A.GOLD)
 elif inside<1:h.text("Something new each morning, afternoon and evening",738,35,18,A.SEA,474)
 if tab==0:_door(h)
 elif tab==2:
  if panel=="shelf":_shelf(h)
  else:_journal(h)
 elif panel=="roster":_roster(h)
 else:_friend(h)

func _door(h):
 var id=who if event.is_empty() else int(event.id)
 var mail=not event.is_empty() and event.choice>=0
 A.card(h,18,74,413,357)
 A.porch(h,id,event.is_empty(),mail)
 A.card(h,450,74,532,357)
 if event.is_empty():
  h.text("The porch is quiet",225,314,24,A.SEA)
  h.text("Drop in on a neighbor",225,375,18,A.RUST)
  A.letter(h,714,142)
  h.text("Wait for a fresh breeze",714,207,24,A.SEA)
  h.text("Check the door at 08:00, 12:00 and 18:00",714,264,18)
  h.btn(495,327,442,66,"See neighbors",A.MINT)
  return
 var row=SCENES[int(event.scene)]
 var sender=h.sim.PEOPLE[id]
 var window=["Morning call","Afternoon call","Evening call"][int(event.scene)%3]
 h.text(sender+"  ·  "+("wrote back" if mail else window),225,309,24,A.SEA,380)
 h.text("Day %d"%((int(event.stamp)-1)/3+1)+"   /   "+row[0],225,354,18,A.RUST,370)
 h.text("Tap the button on the right to accept the gift" if mail else "Respond and get a letter tomorrow",225,394,16,A.TEAL,380)
 if mail:
  var option=row[int(event.choice)+2]
  h.text("Remember this?  "+option[0],716,127,24,A.SEA,470)
  Words.lines(h,option[5],716,204,21,20)
  h.line(496,260,938,260,"dec6a4",2.)
  h.text("Inside  ·  "+gift_label(option[6]),716,291,18,A.RUST)
  h.btn(478,328,477,68,"Accept gift",A.GOLD)
  return
 h.text(row[0],716,112,26,A.SEA)
 Words.lines(h,row[1],715,166,22,19)
 for i in 2:
  var option=row[i+2]
  var price="  ·  $%d"%option[2] if option[2] else ""
  var hint="   ·   %d min"%option[1]+price
  if option.size()>7:
   var block=home_reason(h.sim,id)
   if block!="":hint="   ·   "+block
  h.btn(475,216+i*77,481,69,option[0]+hint,A.GOLD if i==0 else A.MINT)
 h.btn(475,371,481,51,"Maybe later", "eee2cd",A.INK,17)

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
  var label="Visiting" if here else ("Quarreling" if a.hurt else Residents.TRAITS[c])
  h.text(label,x+126,y+56,16,A.RUST if a.hurt else A.TEAL)
  if int(h.sim.Lights.Calls.read(h.s).get("album",0))&(1<<i):h.dot(x+13,y+14,7,A.GOLD)
 h.text("Choose a friend",887,391,18,A.SEA)
 h.text("19 neighbors",887,421,16,A.TEAL)

func _friend(h):
 var s=h.s
 var name=h.sim.PEOPLE[who]
 var t=personality(s,who)
 var a=profile(s,who)
 A.card(h,18,74,413,357)
 A.porch(h,who,true)
 h.btn(39,97,92,42,"Switch",A.PAPER,A.INK,16)
 h.text(name+"   ·   "+Residents.TRAITS[t]+"   /   "+TASTES[t],223,295,21,A.SEA,377)
 for i in 3:
  var x=97+i*128
  var value=[h.sim.greet(who),a.trust,a.love][i]
  h.text(["Friendship","Trust","Love"][i]+"  "+("—" if i==2 and not a.since else str(int(value))),x,332,17,A.INK,115)
  h.box(x-51,351,102,10,"eee2cd",5)
  h.box(x-51,351,value*1.02,10,["e59b44","519b82","d96172"][i],5)
 var collected=int(h.sim.Lights.Calls.read(h.s).get("album",0))&(1<<IDS.find(who))
 h.text(h.sim.Lights.Calls.KEEPSAKE[t]+"  ·  See memories →" if collected else "Tap for memories with "+name+" →",225,396,17,A.TEAL)
 A.card(h,450,74,532,357)
 if panel=="fight":
  h.text("Lose your temper?",716,151,25,A.RUST)
  h.text("You'll lose trust. Romance can suffer too.",716,217,19)
  h.text("Cool down and apologize sincerely later.",716,257,19)
  h.btn(477,325,217,68,"Cool down",A.MINT)
  h.btn(712,325,240,68,"Snap  ·  5 min",A.PEACH)
  return
 if panel=="gift":
  h.text("Pick a gift",715,107,23,A.SEA)
  h.text("For "+name+"   /   "+TASTES[t]+"   ·   One per person per day",715,145,17,A.RUST)
  for i in 6:
   var x=467+i%3*169
   var y=169+i/3*126
   var label=GIFTS[i]+"  $%d"%PRICES[i] if i<5 else "Later"
   h.btn(x,y,156,113,"",A.MINT if i==t else ("f1e6cb" if i<5 else A.BLUE))
   if i<5:A.gift(h,x+78,y+41,i)
   h.text(label,x+78,y+(84 if i<5 else 56),17,A.INK,144)
  return
 var message=response
 if message=="":
  var past=latest(s,who)
  if a.hurt:message="We never settled that. Can we talk?"
  elif not past.is_empty():message="Day %d   ·   "%past.day+past.label
  else:message="What shall we do today?"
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
  var hint="Done" if done else ("%d min"%TIMES[i] if TIMES[i]>0 else "Pick a spot")
  if i==3 and not done:hint="Pick gift"
  if i==7 and not a.since:hint="Partners"
  if bye:hint="Say goodbye"
  h.btn(x,y,119,72,"",bg)
  h.text("Say bye" if bye else LABELS[i],x+60,y+23,18,A.INK,107)
  h.text(hint,x+60,y+51,15,A.SEA,107)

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
  h.text("Day %d"%a.day,159,y+61,16,A.RUST,106)
  h.line(224,y+12,224,y+77,"e7d8bd",2.)
  h.text(a.name+"   ·   "+a.label,585,y+25,20,A.SEA,674)
  h.text(a.text,585,y+61,18,A.INK,682)
  h.text("Find me",942,y+44,17,A.TEAL)
 if rows.is_empty():
  A.letter(h,499,172)
  h.text("Do something together to make your first memory",500,249,22,A.SEA)
 h.btn(20,378,252,56,"Only "+h.sim.PEOPLE[who] if not only else "All memories",A.MINT)
 h.btn(286,378,201,56,"Keepsakes",A.GOLD)
 h.text("%d entries  ·  %d / %d"%[rows.size(),page+1,maxi(1,(rows.size()+2)/3)],577,405,16,A.SEA,166)
 h.btn(668,378,141,56,"Previous",A.BLUE)
 h.btn(820,378,156,56,"Next",A.GOLD)

func slot_rect(i):return Rect2(18+i%5*194,76+i/5*74,185,66)

func _shelf(h):
 var bits=int(h.sim.Lights.Calls.read(h.s).get("album",0))
 var total=0
 for i in IDS.size():
  var pos=slot_rect(i).position
  var id=IDS[i]
  var t=personality(h.s,id)
  var collected=bits&(1<<i)
  A.card(h,pos.x,pos.y,185,66,A.PAPER if collected else "e1decd")
  if collected:
   total+=1
   A.keepsake(h,pos.x+33,pos.y+31,t)
  else:h.face(id,pos.x+33,pos.y+32,53)
  h.text(h.sim.PEOPLE[id],pos.x+120,pos.y+19,18,A.INK,116)
  h.text(h.sim.Lights.Calls.KEEPSAKE[t] if collected else TASTES[t],pos.x+120,pos.y+46,15,A.TEAL if collected else "65685f",119)
 h.text("%d / 19 collected"%total,886,328,19,A.SEA,178)
 h.btn(18,378,207,56,"Memory log",A.MINT)
 h.text("Finish a time capsule with each neighbor. Tap a name to see them.",605,405,18,A.SEA,721)

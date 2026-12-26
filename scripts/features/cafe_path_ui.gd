extends RefCounted

const Book=preload("res://scripts/features/cafe_path_book.gd")
const Lab=preload("res://scripts/features/cafe_lab.gd")
const Lead=preload("res://scripts/features/cafe_lead.gd")
const Menu=preload("res://scripts/features/cafe_items.gd")
const BROWN=Color("83442e")
const IVORY=Color("fff7e7")

static func _heading(path,index):
 return Lab.TITLES[index] if path=="lab" else Lead.TITLES[index]

static func _art(g,path,i,x,y,k):
 if path=="lab":Lab.sample(g,x,y,k,i)
 else:
  var items=Lead.ORDERS[i].items
  g.card(g.rect(x-89*k,y-48*k,178*k,96*k),Lead.LINER,10*k,0)
  Menu.draw(g,items[0],x-83*k,y-41*k,82*k,82*k)
  Menu.draw(g,items[1],x+k,y-41*k,82*k,82*k)

static func hub(g,f):
 var r=Book.read(g.s)
 var c=g.sim.careers
 g.panel(926,466,"Café career paths","briefcase")
 var lab=g.Life.CafeSpecial.unlocked(g.s,0)
 g.txt(c.promoted("barista")+"    ·    %d pts    ·    Base pay $%d"%[c.score("barista"),c.base("barista")],485 if lab else 637,34,17,g.TEAL,2,233 if lab else 334)
 if lab:g.button(501,12,143,45,"Daily special",f.CMD+"special",g.GOLD,"cup",16)
 if not r.get("last",{}).is_empty():
  g.button(658,12,185,45,"My portfolio",f.CMD+"album",g.MINT,"book",17)
 for i in 2:
  var path=["lab","lead"][i]
  var x=20+i*451
  var active=f.path==path
  var stats=r.get(path,{"shifts":0,"perfect":0})
  var k=Book.next_index(g.s,path)
  var box=g.rect(x,72,435,278)
  g.card(box,g.PAPER,18,2,g.TEAL if active else null,3)
  g.card(g.rect(x+9,81,417,132),Lab.PAPER[k] if i==0 else Color("d7eee0"),13,0)
  _art(g,path,k,x+108,147,.81 if i==0 else 1.02)
  g.txt(Book.TITLES[path],x+208,121,25,g.INK)
  g.txt("DRINK LAB" if i==0 else "SHIFT LEAD",x+208,151,15,BROWN if i==0 else g.TEAL)
  g.txt("Next   ·   "+(_heading(path,k) if i==0 else "Rush orders"),x+208,184,15,g.INK,0,207)
  g.txt("Create iced drinks. Adjust syrup and ice after Mia's feedback." if i==0 else "Manage rush orders and check the trainee's trays.",x+22,239,17,g.INK,0,392)
  g.txt("%d shifts   ·   %d perfect"%[stats.shifts,stats.perfect],x+22,299,16,g.SLATE,0,224)
  g.card(g.rect(x+261,274,153,51),g.TEAL if active else g.CREAM,14,1)
  g.txt("✓  Current path" if active else "Choose path",x+337,299,17,g.WHITE if active else BROWN,1,140)
  g.hit(box,f.CMD+"choose:"+path)
 var current=g.Life.CafeSpecial.current(g.s)
 var tip="Switch anytime. Both paths keep their progress."
 if lab:tip="Open Daily special to feature one of your iced drinks."
 if current>=0:tip="Special   ·   %s    /    Sold %d on shift"%[Lab.TITLES[current],g.Life.CafeSpecial.sold(g.s)]
 g.txt(tip,24,387,18,g.INK,0,532)
 var note="3 hours, −18 energy. Earn $3 per step. Quitting forfeits pay."
 if g.room==0:note=f.warning if f.warning!="" else (c.blocked() if c.blocked()!="" else note)
 g.txt(note,24,425,16,g.CORAL if f.warning!="" else g.SLATE,0,562)
 if f.path=="":
  g.card(g.rect(604,377,301,65),g.PALE,15,0)
  g.txt("Choose a path",754,410,19,g.SLATE,1)
 else:
  var label="Start design shift" if f.path=="lab" else "Start manager shift"
  g.button(604,377,301,65,label if g.room==0 else "Go to café",f.CMD+"start",g.GOLD,"briefcase",20)

static func dialogue(g,f):
 var row=Book.lesson(f.path,f.index)
 var lab=f.path=="lab"
 g.card(g.rect(20,70,278,375),g.NAVY,17,1)
 g.txt("Mia's tasting" if lab else "Trainee needs help",42,105,21,g.GOLD)
 g.card(g.rect(34,132,250,159),IVORY,13,1)
 if lab:Lab.cup(g,159,213,.94,f.index,f.index,2,1)
 else:_art(g,f.path,f.index,159,206,1.14)
 g.txt(_heading(f.path,f.index),159,326,21,g.WHITE,1,240)
 if lab:
  g.txt("Sample    ·    2 pumps, regular ice",159,368,16,g.MINT,1)
  g.txt("Listen to Mia's feedback.",159,409,16,g.CREAM,1)
 else:
  var items=Lead.ORDERS[f.index].items
  g.txt("Guest order",159,363,16,g.MINT,1)
  for i in 2:
   var item=Menu.ITEMS[items[i]]
   g.txt(item.zh if f.cn else item.en,159,393+i*27,17,g.WHITE,1,239)
 g.card(g.rect(313,70,593,88),g.PAPER,14,1)
 g.txt(row.ask,331,98 if f.cn else 114,20,g.INK,0,558)
 if f.cn:g.txt(row.cn,331,133,16,g.SLATE,0,558)
 if f.answered:
  g.card(g.rect(313,172,593,187),g.MINT,14,1)
  g.txt("✓   "+("Corrected" if f.issues[1] else "Right on first try"),332,201,18,g.TEAL)
  g.txt(row.answers[0][0],332,246,20,g.INK,0,554)
  if f.cn:g.txt(row.answers[0][1],332,281,17,g.SLATE,0,554)
  g.txt(row.tip,332,328,16,g.TEAL,0,554)
  g.button(313,378,593,65,"Adjust syrup and ice" if lab else "Check the trainee's tray",f.CMD+"next",g.TEAL,"",19)
  return
 for i in 3:
  var y=172+i*79
  var pair=row.answers[f.choices[i]]
  var box=g.rect(313,y,593,69)
  g.card(box,g.PAPER,13,1)
  g.ui.draw_circle(g.origin+Vector2(345,y+34),17.,g.MINT,true,-1,true)
  g.txt(i+1,345,y+34,17,g.TEAL,1)
  g.txt(pair[0],376,y+(20 if f.cn else 34),18,g.INK,0,512)
  if f.cn:g.txt(pair[1],376,y+49,15,g.SLATE,0,510)
  g.hit(box,f.CMD+"reply:"+str(i))
 var tip="Repeat the new recipe." if lab else "Explain what to swap and what to keep."
 g.txt(f.warning if f.warning!="" else tip,318,427,16,g.CORAL if f.warning!="" else g.TEAL,0,574)

static func paid(g,f):
 var p=f.receipt
 var stats=Book.read(g.s)[f.path]
 var line=Book.lesson(f.path,f.index).answers[0]
 g.panel(862,458,Book.TITLES[f.path]+"   ·   Results","cash")
 if f.path=="lab":g.button(290,12,150,45,"Daily special",f.CMD+"special",g.MINT,"cup",16)
 g.txt("3 hours    ·    Energy −18    ·    Cash $%d"%g.s.cash,776,34,17,g.TEAL,2)
 g.card(g.rect(20,70,313,282),g.PAPER,17,1)
 _art(g,f.path,f.index,176,172,1.08)
 g.txt(_heading(f.path,f.index),176,278,21,g.INK,1)
 g.txt("%d shifts    ·    %d perfect"%[stats.shifts,stats.perfect],176,320,17,g.TEAL,1)
 g.card(g.rect(348,70,494,126),g.NAVY,16,2)
 g.txt("+$%d"%p.wage,370,111,34,g.GOLD)
 g.txt("Base $%d  +  Bonus $%d"%[p.wage-p.bonus,p.bonus],816,110,18,g.WHITE,2,322)
 var c=g.sim.careers
 var msg="Promoted to %s. Next base pay $%d."%[c.promoted("barista"),c.base("barista")] if p.promoted else "Café career points  %d"%c.score("barista")
 g.txt(msg,370,159,18,g.MINT,0,319)
 g.txt("First try %d / 3"%p.correct,818,159,16,g.WHITE,2)
 for i in 3:
  var x=355+i*165
  g.txt(Book.STEPS[f.path][i],x+76,225,17,g.INK,1)
  g.txt("Retried" if f.issues[i] else "✓  +$3",x+76,255,16,g.SLATE if f.issues[i] else g.TEAL,1)
 g.card(g.rect(348,278,494,74),g.MINT,13,0)
 g.txt(line[0],362,315,17,g.INK,0,401)
 g.button(776,290,52,49,"",f.CMD+"listen",g.PAPER,"sound")
 var note="New phrase +1" if p.coaching.fresh else "Saved to portfolio"
 if p.coaching.bond>0:note+="   ·   Extra Mia bond +1"
 g.txt(note,24,404,17,g.TEAL,0,362)
 g.button(400,376,212,60,"Career paths",f.CMD+"hub",g.PAPER,"book",17)
 g.button(627,376,215,60,"Clock out",f.CMD+"done",g.GOLD,"",19)

static func album(g,f):
 var r=Book.read(g.s)
 g.panel(926,466,"My portfolio","book")
 if g.Life.CafeSpecial.unlocked(g.s,0):
  g.txt("Feature an iced drink today",627,34,16,g.TEAL,2,356)
  g.button(647,12,195,45,"Daily special",f.CMD+"special",g.GOLD,"cup",17)
 else:g.txt("After each shift, replay lines and review recipes and orders",833,34,16,g.TEAL,2,480)
 for row in 2:
  var path=["lab","lead"][row]
  var y=77+row*118
  g.txt(Book.TITLES[path],76,y+47,17,g.INK,1)
  g.txt("%d / 4"%mini(r[path].shifts,4),76,y+78,15,g.TEAL,1)
  for i in 4:
   var x=134+194*i
   var open=i<r[path].shifts
   var chosen=f.path==path and f.index==i
   var box=g.rect(x,y,186,110)
   g.card(box,g.MINT if chosen else (g.PAPER if open else g.PALE),13,1,g.TEAL if chosen else null,2)
   if open:
    _art(g,path,i,x+93,y+43,.45 if row==0 else .57)
    g.txt(_heading(path,i),x+93,y+91,16,g.INK,1,174)
    g.hit(box,f.CMD+"view:"+path+":"+str(i))
   else:g.txt("Shift %d required"%(i+1),x+93,y+55,16,g.SLATE,1)
 g.card(g.rect(20,320,883,125),g.NAVY,16,2)
 var line=Book.lesson(f.path,f.index).answers[0]
 var detail=_heading(f.path,f.index)+"    ·    "
 if f.path=="lab":detail+="%d pumps, %s"%[Lab.PUMPS[f.index],Lab.ICE[Lab.CUBES[f.index]][1]]
 else:
  var goods=Lead.ORDERS[f.index].items
  detail+=Menu.ITEMS[goods[0]].zh+" and "+Menu.ITEMS[goods[1]].zh
 g.txt(detail,41,346,17,g.GOLD,0,690)
 g.txt(line[0],41,386,20,g.WHITE,0,686)
 g.txt(line[1],41,421,16,g.MINT,0,686)
 g.button(755,359,125,49,"Replay",f.CMD+"listen",g.MINT,"sound",17)

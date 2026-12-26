extends RefCounted

const Book=preload("res://scripts/features/picnic_book.gd")
const Faces=preload("res://scripts/features/friend_story_ui.gd")
const Art=preload("res://scripts/features/friend_keepsakes.gd")
const C="screen/picnic/"
const FLAG=[Color("f57768"),Color("fbbd44"),Color("3fbbab"),Color("f093ba"),Color("68a9d7")]
const LAWN=Color("d8eedb")
const PEACH=Color("ffe0c9")
const RUST=Color("a33f32")
const GIFTS=["Handwritten card","Sunflowers","Strawberry cake"]

static func bunting(g):
 var last=g.origin+Vector2(34,88)
 for i in 11:
  var end=g.origin+Vector2(34+33*(i+1),88+23*sin((i+1)*PI/11))
  var middle=(last+end)*.5
  g.ui.draw_line(last,end,g.SLATE,1.5,true)
  g.ui.draw_colored_polygon(PackedVector2Array([last.lerp(end,.08),last.lerp(end,.92),middle+(last-end).orthogonal()*.68]),FLAG[i%5])
  last=end

static func controls(g,f,x,y):
 g.button(x,y,54,44,"",C+"listen",g.GOLD,"sound")
 g.button(x+64,y,73,44,"EN" if f.translated else "Hints",C+"translate",g.MINT,"",16)

static func letter(g,f,p):
 var zh=f.translated
 var name=g.Life.PEOPLE[p.who]
 g.panel(926,466,"Birthday Picnic" if zh else "Birthday Picnic","cupcake")
 controls(g,f,703,12)
 g.txt("$%d   ·   %s"%[g.s.cash,g.sim.time_label()],668,34,17,g.TEAL,2,283)
 g.card(g.rect(20,70,390,376),LAWN,19,2)
 bunting(g)
 g.ui.draw_circle(g.origin+Vector2(215,193),70.,g.PAPER,true,-1,true)
 Faces.portrait(g,p.who,149,126,132)
 Art.letter(g,286,227,.62,f.mode=="open")
 g.txt(name,215,286,25,g.NAVY,1)
 var line=f.line(g,p)
 g.txt(line[0],215,324,20,g.INK,1,358)
 if zh:g.txt(line[1],215,355,16,g.TEAL,1,358)
 var day=("Tomorrow" if zh else "Tomorrow") if p.day>g.s.day else ("Today" if zh else "Today")
 var place="Maple Park" if zh else "Maple Park"
 var when=place if f.mode=="declined" else "%s   ·   %s   ·   %d min"%[place,day,Book.MINUTES]
 g.card(g.rect(44,382,342,46),g.PAPER,23,0)
 g.txt(when,215,405,17,g.TEAL,1,330)
 if f.mode=="booked":gifts(g,f,p)
 elif f.mode=="declined":
  g.txt("Declined" if zh else "Reply sent",670,136,25,g.NAVY,1)
  choice(g,185,"no",zh,false)
  g.button(436,376,467,67,"Back" if zh else "Back",C+"back",g.GOLD)
 else:
  g.txt("Reply" if zh else "Your reply",437,99,23,g.INK)
  var ops=["yes","tomorrow","no"]
  if f.mode=="change":
   ops.erase("tomorrow" if p.day>g.s.day else "yes")
   if p.day==g.s.day and p.sent<g.s.day:ops.erase("tomorrow")
   g.button(789,74,114,46,"Cancel" if zh else "Cancel",C+"back")
  for i in ops.size():choice(g,139+i*106,ops[i],zh,true)
  if f.message!="":g.txt(f.message,668,452,15,RUST,1,438)

static func choice(g,y,op,zh,active):
 var box=g.rect(436,y,467,90)
 g.card(box,{"yes":g.MINT,"tomorrow":PEACH,"no":g.PAPER}[op],17,3)
 var pair=Book.REPLIES[op]
 g.txt(pair[0],457,y+(30 if zh else 44),21,g.INK,0,428)
 if zh:g.txt(pair[1],457,y+62,17,g.SLATE,0,424)
 if active:g.hit(box,C+op)

static func gifts(g,f,p):
 var zh=f.translated
 var later=p.day>g.s.day
 var here=f.near(g,g.venues.coast)
 g.txt("Choose gift" if zh else "Choose a gift",437,98,22,g.INK,0,203)
 if here:g.button(639,74,124,45,"Tend garden" if zh else "Garden",C+"garden",g.PAPER,"",16)
 g.button(773,74,130,45,"Change reply" if zh else "Edit reply",C+"change",g.PAPER,"",16)
 for i in 3:
  var box=g.rect(436,134+i*68,467,60)
  var picked=i==p.gift
  g.card(box,g.MINT if picked else g.PAPER,15,2,g.TEAL if picked else null,2)
  var y=164+i*68
  if i==0:Art.letter(g,473,y,.49,false)
  elif i==1:Art.flower(g.ui,g.origin.x+473,g.origin.y+y,20,g.GOLD,Color("a15e36"))
  else:g.pic("cupcake",473,y,40)
  var text=GIFTS[i]+("  ·  "+Book.GIFTS[i] if zh else "")
  g.txt(text,509,y,18,g.INK,0,295)
  g.txt("$%d"%Book.COST[i] if i else ("Free" if zh else "Free"),879,y,18,g.TEAL,2)
  g.hit(box,C+"gift:"+str(i))
 var info="Pay after blowing out the candles. Leaving early is free." if zh else "Pay only after the last candle goes out."
 g.txt(f.message if f.message!="" else info,669,351,16,RUST if f.message!="" else g.SLATE,1,458)
 var label=("Make a wish" if zh else "Make a wish") if here else ("Go to the park" if zh else "Walk to the park")
 if later:label="See you tomorrow" if zh else "See you tomorrow!"
 g.button(436,377,467,66,label,C+("back" if later else "go"),g.GOLD if later or p.gift>=0 else g.PALE,"" if here or later else "compass",20)

static func party(g,f,p):
 var done=f.mode=="done"
 var zh=f.translated
 var size=Vector2(f.stage.viewport.size)
 var scale_factor=minf((g.view.x-2*g.margin-369.)/size.x,(g.view.y-32.)/size.y)
 var box_size=(size*scale_factor).round()
 var w=box_size.x+369.
 g.origin=((g.view-Vector2(w,box_size.y))*.5).round()
 var box=g.rect(0,0,box_size.x,box_size.y)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("163f46"))
 g.card(g.rect(-6,-6,w+12,box_size.y+12),g.CREAM,15,4)
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),box,false)
 if not done:
  var hit_size=Vector2(minf(65.,box.size.x*.109),maxf(82.,box.size.y*.22))
  for i in 3:
   if i in f.order.slice(0,f.step):continue
   var wick=box.position+f.stage.candle(i)*box.size/size
   g.hit(Rect2(wick-hit_size*Vector2(.5,.40),hit_size),C+"blow:"+str(i))
 var x=box_size.x
 var cy=box_size.y*.5
 var center=x+185
 g.txt(g.Life.PEOPLE[p.who],x+20,36,22,g.NAVY,0,135)
 controls(g,f,x+164,14)
 g.close_btn(x+316,15)
 g.txt(("Happy birthday!" if zh else "Happy birthday!") if done else ("Make a wish" if zh else "Make a wish"),center,cy-121,25,g.TEAL,1,322)
 g.card(g.rect(x+16,cy-83,337,122),g.PAPER,17,2)
 var pair=f.line(g,p)
 g.txt(pair[0],center,cy-(38 if zh else 22),21,g.INK,1,311)
 if zh:g.txt(pair[1],center,cy+4,17,g.SLATE,1,306)
 if done:
  g.txt((Book.GIFTS[p.gift] if zh else GIFTS[p.gift])+"  ·  $%d  ·  %d min"%[Book.COST[p.gift],Book.MINUTES],center,cy+83,17,g.SLATE,1,326)
  g.button(x+20,box_size.y-82,329,63,"Back to park" if zh and f.outside else ("Back" if zh else "Back"),C+"back",g.GOLD)
 else:
  var hint="Tap the candle that matches the color." if zh else "Tap the candle on the cake."
  if f.message!="":hint="Try again. Listen for the color." if zh else "Try again. Listen for the color."
  g.txt(hint,center,cy+78,18,RUST if f.message!="" else g.INK,1,327)
  for i in 3:
   var pos=g.origin+Vector2(center+(i-1)*62,cy+137)
   g.ui.draw_circle(pos,21.,g.TEAL if i<f.step else g.PAPER,true,-1,true)
   g.txt(str(i+1),pos.x-g.origin.x,cy+137,18,g.WHITE if i<f.step else g.SLATE,1)

extends RefCounted
const Book=preload("res://scripts/features/season_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
const C="screen/season/"
const GLASS=Color("103640ed")
const EDGE=Color("ffffff5f")
const MILK=Color("fffdf5ed")
const COLORS=[Color("fcb4b5"),Color("77dcc2"),Color("ffb158"),Color("a6d7ee")]
const WORDS=["Spring","Summer","Autumn","Winter"]
const SCENES=["Spring Breeze","Seaside Summer","Maple Letters","Winter Starlight"]

func paint(g,f):
 match f.mode:
  "plan":plan(g,f)
  "preview":preview(g,f)
  "album":album(g,f)
  "memory":memory(g,f)
  _:visit(g,f)

func poly(g,points,ink):
 g.ui.draw_colored_polygon(PackedVector2Array(points),ink)
func dot(g,x,y,r,ink):
 g.ui.draw_circle(Vector2(x,y),r,ink,true,-1,true)
# A print of the bay for each season. All coordinates are local to a 300x252 postcard.
func print_view(g,x,y,k):
 var sky=[Color("8dcfdd"),Color("68cce2"),Color("ffbd82"),Color("547eae")][k]
 var hill=[Color("90bc9b"),Color("65b499"),Color("d58c5e"),Color("97bfdc")][k]
 var land=[Color("b8d97b"),Color("92cb62"),Color("ffc16b"),Color("eaf8ff")][k]
 var leaf=[Color("fd9dac"),Color("2c9869"),Color("df5227"),Color("bbdce6")][k]
 g.ui.draw_set_transform(g.origin+Vector2(x,y))
 g.ui.draw_rect(Rect2(0,0,300,252),sky)
 dot(g,225,68,29,Color("fff2c2"))
 if k==3:
  dot(g,236,60,26,sky)
  for n in 23:dot(g,13+fposmod(n*41,263),12+fposmod(n*31,94),1.4,g.PAPER)
 for i in 3:
  var cx=[25,118,260][i]
  var cy=[81,42,100][i]
  for j in 3:dot(g,cx+j*10,cy-(5 if j==1 else 0),9 if j==1 else 6,Color("fff6d9"))
 poly(g,[Vector2(0,139),Vector2(0,104),Vector2(54,66),Vector2(124,135),Vector2(174,82),Vector2(300,135),Vector2(300,182),Vector2(0,182)],hill)
 poly(g,[Vector2(31,83),Vector2(54,66),Vector2(78,90),Vector2(54,81),Vector2(49,87)],Color("f8efe0"))
 g.ui.draw_rect(Rect2(0,148,300,69),Color("469eae") if k!=3 else Color("4783a5"))
 for i in 9:g.ui.draw_rect(Rect2(17+fposmod(i*64,219),154+fposmod(i*13,44),17+i*2,2),Color("ffffff69"))
 poly(g,[Vector2(0,153),Vector2(58,143),Vector2(176,155),Vector2(212,166),Vector2(0,188)],land)
 # Little harbour cottage, chimney and warm windows.
 g.ui.draw_rect(Rect2(79,115,61,43),Color("ffedc4"))
 g.ui.draw_rect(Rect2(94,84,9,30),g.NAVY)
 poly(g,[Vector2(68,119),Vector2(109,80),Vector2(152,119)],Color("c94c35"))
 g.ui.draw_polyline(PackedVector2Array([Vector2(68,119),Vector2(109,80),Vector2(152,119)]),g.PAPER if k==3 else g.NAVY,5,true)
 g.ui.draw_rect(Rect2(102,131,15,27),Color("246567"))
 for a in [83,122]:
  g.ui.draw_rect(Rect2(a,128,14,15),g.NAVY)
  g.ui.draw_rect(Rect2(a+2,130,10,11),g.GOLD)
 for i in [0,1,2,3]:
  var tx=[30,59,174,268][i]
  var ty=[158,164,161,215][i]
  var r=[22,15,19,23][i]
  g.ui.draw_rect(Rect2(tx-3,ty-r*2,6,r*2),Color("714337"))
  dot(g,tx,ty-r*1.9,r,leaf)
  dot(g,tx-r*.4,ty-r*2.2,r*.74,leaf.lightened(.26))
  dot(g,tx+r*.55,ty-r*1.76,r*.64,leaf.darkened(.12))
 poly(g,[Vector2(201,169),Vector2(248,169),Vector2(239,180),Vector2(211,180)],g.NAVY)
 poly(g,[Vector2(222,165),Vector2(194,165),Vector2(222,125)],g.PAPER)
 poly(g,[Vector2(226,165),Vector2(226,134),Vector2(247,165)],g.GOLD)
 poly(g,[Vector2(0,180),Vector2(112,209),Vector2(216,196),Vector2(300,184),Vector2(300,252),Vector2(0,252)],land)
 for i in 30:
  dot(g,11+fposmod(i*49,274),211+fposmod(i*31,35),2.+i%3,g.PAPER if i%2 else leaf)
 g.ui.draw_set_transform(Vector2.ZERO)
 g.card(g.rect(x-1,y-1,302,254),Color.TRANSPARENT,7,0,g.PAPER,4)

func plan(g,f):
 var d=f.selected
 var k=Climate.season(d)
 var e=f.entry()
 var cleared=d==g.s.day and Book.finished(g.s)
 g.panel(838,462,"Seasons","planner")
 if g.room<0:g.button(448 if g.sim.has_child() else 619,13,146,44,"Season Preview",C+"preview",g.PAPER,"sun",16)
 if g.sim.has_child():g.button(605,13,160,44,"Memories  "+str(Book.count_paths(g.s))+" / "+str(Book.entries.size()*2),C+"album",g.MINT,"book",16)
 for i in 7:
  var day=g.s.day+i
  var x=23+i*114
  var day_ink=Climate.season(day)
  var bg=g.NAVY if day==d else g.PAPER
  var box=g.rect(x,74,107,64)
  g.card(box,bg,15,0)
  var mark=Climate.FESTIVALS[day_ink] if Climate.weekend(day) else Climate.SEASONS[day_ink]+" · "+Climate.forecast(day)
  g.txt("Today" if i==0 else g.Life.DAYS[(day-1)%7],x+53,92,17,g.PAPER if day==d else g.INK,1)
  g.txt(mark,x+53,118,15,COLORS[day_ink] if day==d else g.TEAL,1,99)
  g.hit(box,C+"day:"+str(i))
 g.card(g.rect(22,150,794,290),g.PAPER,19,1)
 print_view(g,40,169,k)
 g.card(g.rect(50,180,122,35),GLASS,17,0)
 g.txt(WORDS[k]+"   "+Climate.SEASONS[k],111,197,15,g.PAPER,1,110)
 if not g.sim.has_child():
  var forecast=f.forecast()
  g.txt("Day %d    ·    Forecast"%d,365,186,16,g.TEAL)
  g.txt(Climate.forecast(d)+"    /    "+forecast[0],365,229,25,g.INK)
  var words=g.quiet.answer_lines(g,forecast[1],354)
  for i in words.size():g.txt(words[i],365,286+(2*i-words.size()+1)*12,18,g.INK,0,358)
  g.button(744,264,47,47,"",C+"listen",g.MINT,"sound")
  if g.s.cn:g.txt(forecast[2],365,335,16,g.SLATE,0,421)
  if d==g.s.day:
   g.txt("Now    ·    "+g.sim.time_label()+"    "+g.sim.weather(),365,394,17,g.TEAL)
  else:
   g.txt("In "+str(d-g.s.day)+" ",365,392,17,g.TEAL)
   g.button(550,365,242,55,"Today",C+"day:0",g.MINT,"planner")
  return
 var where=g.Life.ZH[f.target(g)]
 var type="Weekend Festival" if e.kind=="festival" else ("Snow Day" if k==3 else "Rainy Day") if e.kind=="wet" else "Everyday"
 g.txt("Day "+str(d)+" ·    "+type+"    /    "+where,365,186,16,g.TEAL,0,386)
 g.txt(e.title,365,226,26,g.INK,0,423)
 g.txt(e.en,366,256,17,g.SLATE,0,388)
 var lines=g.quiet.answer_lines(g,e.ask[0],366)
 for i in lines.size():g.raw_txt(lines[i],365,300+(2*i-lines.size()+1)*11,17,g.INK,0,365)
 if g.s.cn:g.txt(e.ask[1],365,340,15,g.SLATE,0,421)
 g.button(744,276,47,47,"",C+"listen",g.MINT,"sound")
 if d==g.s.day:
  var label="Play again   ·   Free" if cleared else ("Keep talking" if Book.choosing(g.s,f.id) else ("Go with Ruby" if g.room!=f.target(g) else "Start"))
  var cost="Added to diary" if cleared else "15 min   ·   10 XP"
  g.txt(cost,365,393,16,g.TEAL,0,179)
  g.button(550,365,242,55,label,C+"go",g.GOLD,"compass",18)
 else:
  g.txt("In "+str(d-g.s.day)+" ",365,392,17,g.TEAL)
  g.button(550,365,242,55,"Today",C+"day:0",g.MINT,"planner")

func preview(g,f):
 if f.hidden:
  g.hit(Rect2(Vector2.ZERO,g.view),C+"restore")
  return
 var r=g.view.x-g.margin
 var k=g.sky.which
 g.card(g.rect(g.margin,15,188,46),GLASS,23,1,EDGE)
 g.txt("Preview    ·    "+SCENES[k],g.margin+94,37,17,g.PAPER,1,169)
 g.button(r-142,15,88,46,"Hide",C+"hide",MILK,"",16)
 g.close_btn(r-43,17)
 var bar=(g.view.x-636)*.5
 var y=g.view.y-68
 for i in 4:g.button(bar+64*i,y,55,46,Climate.SEASONS[i],C+"season:"+str(i),COLORS[i] if k==i else MILK)
 g.button(bar+268,y,102,46,Climate.HOURS[g.sky.period],C+"hour",MILK,"moon" if g.sky.period==3 else "sun",16)
 g.button(bar+380,y,98,46,g.sky.weather(g.s),C+"weather",g.MINT if g.sky.wet else MILK,"rain",16)
 g.button(bar+488,y,148,46,Climate.FESTIVALS[k],C+"fest",g.GOLD if g.sky.holiday else MILK,"",16)

func album(g,f):
 var k=f.shelf
 var collection=Book.album(g.s)
 g.panel(838,462,"Seasonal Memories","book")
 g.txt("Collected "+str(Book.count_paths(g.s))+" / "+str(Book.entries.size()*2)+" replies",746,35,17,g.TEAL,2,350)
 for n in 4:
  g.button(23+200*n,74,191,46,WORDS[n]+"   "+Climate.SEASONS[n],C+"season:"+str(n),COLORS[n] if n==k else g.PAPER)
 print_view(g,27,150,k)
 var y=133
 for id in Book.events(k):
  var seen=collection.has(id)
  var e=Book.entries[id]
  var face=collection.get(id,{}).get("paths",0)
  var box=g.rect(344,y,470,56)
  g.card(box,g.PAPER if seen else g.PALE,13,0)
  g.pic("ruby" if seen else "planner",373,y+28,31)
  g.txt(e.title,400,y+27,18,g.INK if seen else g.SLATE,0,240)
  var tag="2 / 2" if face==3 else "1 / 2"
  if not seen:tag={"daily":"Weekday","wet":"Snow" if k==3 else "Rain","festival":"Weekend"}[e.kind]
  g.txt(tag,794,y+27,16,g.TEAL if seen else g.SLATE,2,118)
  if seen:g.hit(box,C+"read:"+id)
  y+=62
 g.txt("Unlock a memory to listen again or replay it.",178,426,15,g.SLATE,1,307)

func memory(g,f):
 var e=f.entry()
 var photo=Book.album(g.s)[f.id]
 var choice=e.choices[f.branch]
 g.panel(830,448,e.title,"ruby")
 g.txt("Day "+str(int(photo.first))+" ·   "+g.Life.ZH[f.target(g)],738,36,17,g.TEAL,2,285)
 var rows=[[e.question[0],e.question[1],"listen"],[choice.en,choice.zh,"voice"],[choice.reply[0],choice.reply[1],"reply"]]
 for i in 3:
  var y=74+i*81
  g.card(g.rect(23,y,784,74),g.MINT if i==1 else g.PAPER,14,0)
  g.txt("Alex" if i==1 else "Ruby",40,y+36,16,g.TEAL,0,55)
  g.raw_txt(rows[i][0],105,y+22,18,g.INK,0,610)
  g.txt(rows[i][1],105,y+51,16,g.SLATE,0,610)
  g.button(746,y+13,48,48,"",C+rows[i][2],g.CREAM,"sound")
 g.txt(choice.diary,29,338,18,g.INK,0,697)
 g.button(746,315,48,46,"",C+"journal",g.PAPER,"sound")
 if photo.paths==3:g.button(24,374,292,52,"Hear the other reply",C+"turn",g.PAPER)
 else:g.txt("One more reply to discover",32,400,16,g.TEAL)
 g.button(330,374,475,52,"Visit again   ·   Free event",C+"go",g.GOLD,"map")

func visit(g,f):
 var e=f.entry()
 var words=f.line()
 var l=g.margin
 var r=g.view.x-g.margin
 var h=g.view.y
 var mid=g.view.x*.5
 var w=clampf(g.FONT.get_string_size(words[0],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+98,394,r-l-164)
 var bubble=g.rect(l,15,w,99 if f.cn else 75)
 g.card(bubble,GLASS,20,2,EDGE)
 g.pic("ruby",l+30,41,34)
 g.txt("Ruby    ·    "+e.title,l+57,40,16,g.GOLD,0,w-135)
 g.raw_txt(words[0],l+19,67,20,g.PAPER,0,w-89)
 if f.cn:g.txt(words[1],l+19,93,15,g.MINT,0,w-90)
 g.close_btn(r-44,16)
 g.button(l+w-59,15+bubble.size.y*.5-23,46,46,"",C+"listen",g.GOLD,"sound")
 g.button(r-136,15,82,46,"Hints",C+"cn",g.MINT if f.cn else MILK,"",16)
 if f.mode=="find":
  for n in 3:
   var center=f.visit.center(g,n)
   var item=f.visit.order[n]
   var miss=n==f.visit.wrong and g.time<f.visit.until
   var word=f.visit.NAMES[item]
   g.card(g.rect(center.x-72,h-50,144,37),g.CORAL if miss else GLASS,18,1,EDGE)
   var label=word[0]+" · "+word[1] if miss else word[0]
   g.txt(label,center.x,h-32,17,g.PAPER,1,136)
   g.hit(g.rect(center.x-77,h-149,154,138),C+"pick:"+str(n))
 elif f.mode=="choose":
  if f.visit.handoff<.92:return
  if f.hidden:
   g.button(mid-121,h-74,242,52,"Show choices",C+"reveal",g.GOLD)
   return
  var bw=minf(475,(r-l-14)*.5)
  for i in 2:
   var x=mid+(bw+14)*(i-.5)
   var choice=e.choices[i]
   var box=g.rect(x-bw*.5,h-100,bw,82)
   g.card(box,g.PAPER,19,3)
   var rows=g.quiet.answer_lines(g,choice.en,bw-34)
   for n in rows.size():
    g.raw_txt(rows[n],x,h-(71 if f.cn else 60)+(2*n-rows.size()+1)*11,18,g.INK,1,bw-34)
   if f.cn:g.txt(choice.zh,x,h-36,15,g.TEAL,1,bw-30)
   g.hit(box,C+"answer:"+str(i))
 elif f.mode=="done":
  var note="Diary updated    ·    XP +10    Bond +2" if f.result.fresh else ("New reply saved" if f.result.unlocked else "Relive memory")
  g.card(g.rect(mid-326,h-86,652,67),GLASS,20,2,EDGE)
  g.txt(note,mid-305,h-53,16,g.PAPER,0,316)
  g.button(mid+21,h-76,144,46,"Hear my reply",C+"voice",g.PAPER,"sound",15)
  g.button(mid+176,h-76,139,46,"Play again",C+"again",g.GOLD,"",16)

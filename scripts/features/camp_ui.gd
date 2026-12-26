extends RefCounted

const Book=preload("res://scripts/features/camp_book.gd")
const Faces=preload("res://scripts/features/friend_story_ui.gd")
const Map=preload("res://scripts/features/coast_bay_map.gd")
const C="screen/camp/"
const DUSK=Color("263759")
const LEAF=Color("226e63")
const RUST=Color("a1402e")
const PEACH=Color("ffdbc0")
const SEASONS=["Spring","Summer","Fall","Winter"]
const TINT=[Color("fbdcdb"),Color("cdf0dc"),Color("ffdfae"),Color("d8e9fa")]
const GEAR=[["Tent poles","Poles"],["Canvas","Flysheet"],["Skewers","Veggies"]]
const STEPS=["Pitch the tent","Cover the tent","Prep dinner","Grill skewers","Fireside chat"]

static func friends(g):
 g.panel(926,466,"Island Camping","moon")
 g.txt("Who will you invite?",301,34,18,g.TEAL)
 g.txt("Free    ·    90 min",840,34,17,g.SLATE,2)
 for i in 19:
  var id=i+1 if i<15 else i+2
  var x=19+i%5*179
  var y=68+i/5*96
  var box=g.rect(x,y,171,88)
  g.card(box,g.PAPER,16,2)
  g.card(g.rect(x+7,y+7,70,74),Faces.MATS[i%4],12,0)
  Faces.portrait(g,id,x+7,y+11,70)
  g.txt(g.Life.PEOPLE[id],x+85,y+30,19,g.NAVY,0,78)
  g.txt("Bond  %d"%g.sim.greet(id),x+85,y+59,16,g.SLATE,0,78)
  g.hit(box,C+"who:"+str(id))
 var last=g.rect(735,356,171,88)
 g.card(last,DUSK,16,2)
 g.pic("book",766,400,37)
 g.txt("Photos & stars",836,383,18,g.WHITE,1)
 g.txt("%d / 8"%Book.album(g.s).size(),836,415,19,g.GOLD,1)
 g.hit(last,C+"album")

static func controls(g,x,zh):
 g.button(x,13,54,45,"",C+"listen",g.GOLD,"sound")
 g.button(x+63,13,76,45,"Hide" if zh else "Hints",C+"translate",g.MINT,"",16)

# Break longer lines at spaces so the spoken instructions keep their size.
static func speech(g,pair,x,y,zh,w=326,sz=20):
 var text=pair[0]
 var shift=14 if zh else 0
 if g.FONT.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>w:
  var mid=text.length()/2
  var left=text.rfind(" ",mid)
  var right=text.find(" ",mid)
  var cut=right if left<0 or (right>=0 and right-mid<mid-left) else left
  g.txt(text.left(cut),x,y-13-shift,sz,g.INK,1,w)
  g.txt(text.substr(cut+1),x,y+13-shift,sz,g.INK,1,w)
  if zh:g.txt(pair[1],x,y+29,16,LEAF,1,w)
 else:
  g.txt(text,x,y-shift,sz,g.INK,1,w)
  if zh:g.txt(pair[1],x,y+17,16,LEAF,1,w)

static func invite(g,f):
 var zh=f.translated
 var name=g.Life.PEOPLE[f.who]
 if f.mode=="cancel":
  g.panel(536,252,"Cancel this trip?","moon")
  g.txt("You'll have to set up camp again. Your photos will stay.",268,106,18,g.INK,1,498)
  if f.message!="":g.txt(f.message,268,142,16,RUST,1,484)
  g.button(20,169,242,61,"Keep plans",C+"back",g.MINT)
  g.button(274,169,242,61,"Cancel trip",C+"confirm",PEACH)
  return
 var plan=f.mode=="invite"
 var season=Book.Climate.season(g.s.day)
 var place=Book.SITES[f.site]
 g.panel(926,466,"Camp with "+name if plan else name+"  ·  Confirmed","moon")
 if not plan:g.button(545,13,144,45,"Seasonal Album",C+"album",g.PAPER,"book",17)
 controls(g,704,zh)
 g.card(g.rect(18,68,506,378),DUSK,10,2)
 if plan:
  g.ui.draw_texture_rect(f.stage.viewport.get_texture(),g.rect(25,75,492,364),false)
  g.txt(Book.Climate.SEASONS[season]+"  ·  Campsite",514,34,17,LEAF,2,170)
 else:
  var p=Book.pending(g.s)
  g.ui.draw_circle(g.origin+Vector2(271,189),91.,TINT[season],true,-1,true)
  Faces.portrait(g,f.who,184,102,174)
  g.txt(place[0],271,313,26,g.WHITE,1,467)
  g.txt(STEPS[p.step],271,356,20,g.GOLD,1,467)
  g.txt("Leave anytime and pick up here later.",271,407,16,g.MINT,1)
 var title=("Pick a site" if zh else "Choose a campsite") if plan else name
 g.txt(title,543,92,23,g.INK,0,358)
 if plan:
  for i in 2:
   var id=Book.PARK+i
   var y=120+i*63
   var active=id==f.site
   var box=g.rect(543,y,363,54)
   g.card(box,g.MINT if active else g.PAPER,15,2,LEAF if active else null,2)
   Map._icon(g,Vector2(574,y+27),id)
   g.txt(Book.SITES[id][0],601,y+26,18,g.INK,0,207)
   if zh:g.txt("Garden" if i==0 else "Seaside",888,y+26,16,LEAF,2,94)
   g.hit(box,C+"site:"+str(id))
 else:
  g.button(767,72,139,44,"Cancel trip",C+"cancel",g.PAPER,"",16)
  g.card(g.rect(543,247,363,94),TINT[season],17,1)
  g.txt("%s    ·    90 min    ·    $0"%g.sim.time_label(),724,277,19,g.INK,1)
  g.txt("Once a day. Finish the chat to complete.",724,310,16,g.SLATE,1)
 var top=252 if plan else 131
 g.card(g.rect(543,top,363,96),g.PAPER,17,2)
 speech(g,f.lines()[0],724,top+48,zh,335,19)
 var hint="Free gear and food    ·    90 min" if plan else "Tap the gold island name on the map."
 if plan and not Book.record(g.s,f.site,season).is_empty():hint="This will replace your photo for this season."
 g.txt(f.message if f.message!="" else hint,724,368,16,RUST if f.message!="" else g.SLATE,1,354)
 var start=f.here(g.venues.coast,f.site)
 var label=("Invite" if zh else "Send invite") if plan else ("Enter camp" if start else "Guide me to "+place[1])
 g.button(543,389,363,57,label,C+("invite" if plan else "go"),g.GOLD,"envelope" if plan else "compass",19)

static func album(g):
 g.panel(926,466,"Seasonal Album    %d / 8"%Book.album(g.s).size(),"book")
 var hint="One photo per island per season."
 if not Book.today(g.s).is_empty():hint="You've camped today. Come back for stars!"
 g.txt(hint,620,34,17,LEAF,2,333)
 g.button(641,12,200,46,"Stargazing",C+"stars",g.GOLD,"moon",18)
 for i in 8:
  var site=Book.PARK+i/4
  var season=i%4
  var x=19+season*224
  var y=69+i/4*192
  var r=Book.record(g.s,site,season)
  var box=g.rect(x,y,214,181)
  g.card(box,TINT[season],17,2)
  Map._icon(g,Vector2(x+26,y+24),site)
  g.txt(Book.SITES[site][1],x+48,y+23,17,g.NAVY)
  g.txt(SEASONS[season],x+199,y+23,16,LEAF,2)
  if r.is_empty():
   g.ui.draw_circle(g.origin+Vector2(x+107,y+94),37.,Color("ffffff6b"),true,-1,true)
   g.pic("moon",x+107,y+94,39)
   g.txt("Not visited",x+107,y+154,16,g.SLATE,1)
  else:
   Faces.portrait(g,0,x+20,y+46,90)
   Faces.portrait(g,r.who,x+101,y+46,90)
   g.card(g.rect(x+12,y+136,190,36),DUSK,18,0)
   g.txt("Day %d   ·   %s"%[r.day,g.Life.PEOPLE[r.who]],x+107,y+153,17,g.PAPER,1,177)
   g.hit(box,C+"card:"+str(i))

static func scene(g,f):
 var size=Vector2(f.stage.viewport.size)
 var w=373.
 var scale_factor=minf((g.view.x-2*g.margin-w)/size.x,(g.view.y-32.)/size.y)
 var picture=(size*scale_factor).round()
 var h=maxf(picture.y,450.)
 var x=picture.x
 g.origin=((g.view-Vector2(x+w,h))*.5).round()
 var frame=g.rect(0,(h-picture.y)*.5,x,picture.y)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),DUSK)
 g.card(g.rect(-6,-6,x+w+12,h+12),g.CREAM,15,4)
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),frame,false)
 g.txt(g.Life.PEOPLE[f.who],x+20,35,23,g.NAVY,0,135)
 controls(g,x+165,f.translated)
 g.close_btn(x+318,14)
 var center=x+187
 var cy=h*.5
 if f.mode=="camp" and f.step<4:
  if f.step==3:
   var target=frame.position+f.stage.target()*picture/size
   g.hit(Rect2(target-Vector2(64,41),Vector2(128,82)),C+"grill")
   grill(g,f,center,cy)
  else:gear(g,f,center,cy)
 else:chat(g,f,center,cy)
 if f.message!="":
  g.card(g.rect(10,h-64,x-20,50),PEACH,16,2)
  g.txt(f.message,x*.5,h-40,17,RUST,1,x-34)

static func tool(g,p,i):
 var at=g.origin+p
 if i==0:
  for side in [-1,1]:
   var a=at+Vector2(side*17,19)
   var b=at+Vector2(-side*3,-23)
   g.ui.draw_line(a,b,DUSK,6.,true)
   g.ui.draw_line(a.lerp(b,.22),a.lerp(b,.88),Color("eea641"),6.,true)
 elif i==1:
  for j in 3:
   var pos=at+Vector2(-25+j*2,8-j*12)
   g.card(Rect2(pos,Vector2(49,15)),Color("e87c32") if j%2==0 else g.GOLD,6,1)
   g.ui.draw_line(pos+Vector2(10,0),pos+Vector2(10,14),g.PAPER,3.)
 else:
  for side in [-1,1]:
   var a=at+Vector2(side*11+9,-24)
   g.ui.draw_line(a,a+Vector2(-18,48),DUSK,3.,true)
   for j in 3:g.ui.draw_circle(a+Vector2(-3-j*4,7+j*11),7.,[g.CORAL,g.GOLD,LEAF][j],true,-1,true)

static func gear(g,f,x,cy):
 var zh=f.translated
 g.txt(("Pitch the tent" if zh else "Pitch the tent") if f.step<2 else ("Grill dinner" if zh else "Grill dinner"),x,cy-130,24,LEAF,1)
 g.card(g.rect(x-168,cy-97,336,106),g.PAPER,17,2)
 speech(g,f.lines()[0],x,cy-44,zh,316)
 var hint="Choose your gear" if zh else "Pick an item."
 if f.miss!="":hint="Listen for the item again." if zh else "Try again. What do we need?"
 g.txt(hint,x,cy+43,17,RUST if f.miss!="" else g.SLATE,1)
 for j in 3:
  var i=(j+f.who+f.site)%3
  var cx=x+(j-1)*114
  var box=g.rect(cx-53,cy+74,106,126)
  g.card(box,[PEACH,g.MINT,TINT[3]][i],16,3)
  tool(g,Vector2(cx,cy+114),i)
  g.txt(GEAR[i][0],cx,cy+157,17,g.NAVY,1,98)
  if zh:g.txt(GEAR[i][1],cx,cy+182,15,LEAF,1)
  g.hit(box,C+"gear:"+str(i))

static func grill(g,f,x,cy):
 var zh=f.translated
 g.txt("Time it right" if zh else "Watch the grill",x,cy-130,24,LEAF,1)
 g.card(g.rect(x-168,cy-97,336,106),g.PAPER,17,2)
 speech(g,f.lines()[0],x,cy-44,zh,313)
 var left=x-149
 var y=cy+66
 g.card(g.rect(left,y,298,23),PEACH,11,0)
 g.card(g.rect(left+298*f.GREEN_START,y,298*(f.GREEN_END-f.GREEN_START),23),Color("39ae76"),7,0)
 var point=g.origin+Vector2(left+f.heat()*298,y-2)
 g.ui.draw_colored_polygon(PackedVector2Array([point,point+Vector2(-10,-16),point+Vector2(10,-16)]),DUSK)
 var hint="Tap the food or use the button." if zh else "Tap the skewers or the button."
 if f.miss=="early":hint="Almost! Wait for the green zone." if zh else "Too soon! Wait for green."
 if f.miss=="late":hint="A bit late. Wait for the arrow to return." if zh else "Too late! Try the next pass."
 g.txt(hint,x,cy+117,17,RUST if f.miss!="" else g.SLATE,1,330)
 g.button(x-167,cy+146,334,59,"Take off skewers" if zh else "Take them off",C+"take",g.GOLD if f.ready() else g.PAPER,"",20)

static func chat(g,f,x,cy):
 var zh=f.translated
 var talking=f.mode=="camp"
 var pairs=f.lines()
 for i in 2:
  var y=cy-110+i*94
  g.card(g.rect(x-170,y-44,340,87),g.PAPER if i==1 or talking or f.replay else PEACH,15,2)
  speech(g,pairs[i],x,y,zh,318,18)
 if talking:
  var choices=Book.Lines.story(f.who).choices
  for i in 2:
   var y=cy+38+i*58
   var box=g.rect(x-169,y,338,52)
   g.card(box,g.MINT if i==f.choice else g.PAPER,13,2,LEAF if i==f.choice else null,2)
   g.txt(choices[i][0],x,y+(15 if zh else 25),17,g.INK,1,318)
   if zh:g.txt(choices[i][1],x,y+37,15,LEAF,1,318)
   g.hit(box,C+"reply:"+str(i))
  if f.choice>=0:
   g.button(x-169,cy+159,338,51,"Reply   ·   90 min" if zh else "Say it   ·   90 min",C+"finish",g.GOLD)
  else:g.txt("Choose a reply" if zh else "What would you say?",x,cy+184,18,LEAF,1)
  return
 var season=Book.Climate.season(f.card.day)
 g.txt(Book.SITES[f.site][int(zh)],x,cy+69,23,LEAF,1,327)
 g.txt("%s    /    Day %d    /    %02d:%02d"%[SEASONS[season],f.card.day,f.card.minute/60,f.card.minute%60],x,cy+104,18,g.SLATE,1,328)
 if f.mode=="memory":
  var label=("Replay story" if zh else "Our story") if not f.replay else ("Our answers" if zh else "Our replies")
  g.button(x-168,cy+143,336,61,label,C+"replay",g.GOLD)
 else:
  g.button(x-168,cy+143,161,61,"Seasonal Album" if zh else "Album",C+"album",g.MINT,"book")
  g.button(x+4,cy+143,164,61,"Stargazing" if zh else "Stargaze",C+"stars",g.GOLD,"moon",18)

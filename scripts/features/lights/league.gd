extends "res://scripts/features/lights/outing_panel.gd"

const Book=preload("res://scripts/features/lights/league_book.gd")
const Art=preload("res://scripts/features/lights/lanes_art.gd")
const Climate=preload("res://scripts/features/climate.gd")
const GAMES=[preload("res://scripts/features/lights/league_tennis.gd"),
 preload("res://scripts/features/lights/league_boxing.gd"),
 preload("res://scripts/features/lights/league_skate.gd")]
const PAINT=["cbaee9","74d7b9","ffaf8a","91cfec","c2e488","f6a7b6","ffd181"]
const TABS=["Town games","New sports","Standings","Medals"]
const GO=["Pier Arcade","Find the pool table","Play darts","Race karts","Play Kai","Train on pads","Start skating"]
const GUIDE=[
 ["Choose Pin Break. Roll three frames alone or with a friend.","Knock down up to thirty pins."],
 ["Follow the guide to the arcade. Play at the right table.","A match takes 15 min. Win for full points."],
 ["Accept today's challenge and throw all three darts.","A match takes 5 min. Aim for triple rings."],
 ["Finish two laps. Drift through bends and release to boost.","Start in the red kart or tune up in the garage."],
 ["Touch the landing strip. Slide sideways to aim.","Release when green, or tap. First to five wins."],
 ["Hold the amber side until impact. Then tap green.","Chain sixteen guards and quick counters."],
 ["Hold left under low signs. Tap right to jump gaps and cones.","Tap again near the top of a jump for a flip."]]
var tab=0
var selected=0
var page=0
var mode="desk"
var game
var extra=0
var field

func mount(_h,g):
 field=preload("res://scripts/features/lights/league_stage.gd").new()
 field.mount(g)

func release():
 if field:field.release()
 field=null

static func valid(d,s):return Book.valid(d,s)
static func record(sim,key,score):return Book.record(sim,key,score)

func start(h):
 Book.page_for(h.sim)

func suspend():
 if mode!="play":return
 game.input("cancel",Vector2.ZERO)
 hot.clear()
 mode="paused"

func back(_h):
 hot.clear()
 match mode:
  "play":suspend()
  "paused":mode="play"
  "result":
   mode="desk"
   game=null
  _:return false
 return true

func launch(h):
 var count=h.data.years[0].events.get(Book.IDS[selected],[0,0])[1]
 game=GAMES[selected-4].new()
 game.setup(int(h.s.day)*31+int(count)*13)
 mode="play"
 hot.clear()

func tick(h,dt):
 if mode!="play":return
 game.tick(dt)
 if not game.finished:return
 mode="result"
 var points=Book.points(h.data.years[0])
 record(h.sim,Book.IDS[selected],game.score)
 extra=Book.points(h.data.years[0])-points
 h.save()

func input(h,kind,p):
 if mode=="play":
  game.input(kind,p)
  return
 super.input(h,kind,p)

func act(h,op,v):
 match op:
  "tab":
   tab=int(v)
   if tab==0:selected=0
   if tab==1:selected=4
   page=0
  "event":selected=int(v)
  "start":
   if selected>=4:launch(h)
   elif selected in [1,2] and not ready(h,15 if selected==1 else 5):return
   elif h.action.is_valid():h.action.call("league_game",Book.IDS[selected])
  "resume":mode="play"
  "tab_results":
   tab=2
   mode="desk"
   game=null
  "quit":
   game=null
   mode="desk"
  "year":page=clampi(page+int(v),0,h.data.years.size()-1)
  "claim":
   var money=Book.claim(h.sim,page)
   if money:h.toast("Medal prize   +$%d"%money)

func draw(h):
 hot.clear()
 if mode!="desk":
  if field:
   field.draw(h,game,selected)
   game.overlay(h)
  else:game.draw(h)
  if mode=="play":return
  h.box(0,0,1000,450,"163149ba")
  h.box(226,68,548,310,MILK,21)
  h.box(244,86,512,66,PAINT[selected],17)
  h.text(Book.NAMES[selected],500,118,29,INK)
  if mode=="result":
   h.text("Score  %d      +%d league points"%[game.score,extra],500,199,23,TEAL,502)
   h.text(game.result(),500,245,19,INK,505)
  else:
   h.text("Paused",500,199,25,TEAL)
   h.text("Leaving discards the current round.",500,245,18,INK)
  button(h,263,287,223,60,"Standings" if mode=="result" else "Quit round","tab_results" if mode=="result" else "quit",null,PAPER)
  button(h,515,287,223,60,"Play again" if mode=="result" else "Resume","start" if mode=="result" else "resume")
  return
 if field and field.view:field.clear()
 h.box(0,0,1000,450,"173748")
 var season=h.data.years[page]
 for i in 4:button(h,14+160*i,5,149,49,TABS[i],"tab",i,GOLD if tab==i else MINT)
 h.text("YEAR %d    /    %d PTS"%[season.year,Book.points(season)],824,30,22,MILK,310)
 if tab<2:
  events(h,season)
  return
 h.box(15,68,970,369,MILK,18)
 if page<h.data.years.size()-1:button(h,32,83,128,44,"Earlier","year",1,PAPER,16)
 if page>0:button(h,840,83,128,44,"Later","year",-1,PAPER,16)
 h.text("Year %d    /    %d of 7 events    /    Rank %d"%[season.year,season.events.size(),Book.ranking(season)],500,104,22,INK,630)
 if tab==2:board(h,season)
 else:medals(h,season)

func events(h,season):
 var first=0 if tab==0 else 4
 var n=4 if tab==0 else 3
 for j in n:
  var i=first+j
  var y=69+93*j
  var on=selected==i
  var row=season.events.get(Book.IDS[i],[])
  h.box(17,y,326,84,PAINT[i] if on else MILK,14)
  h.box(26,y+10,9,64,INK if on else PAINT[i],4)
  h.text(Book.NAMES[i],144,y+26,21,INK,194)
  h.text(Book.result(season,i),144,y+57,16,INK,203)
  h.dot(299,y+42,29,"214556")
  h.text(Book.value(i,row[0]) if not row.is_empty() else "-",299,y+42,20,MILK)
  hot.append([Rect2(17,y,326,84),"event",i])
 if n==3:
  h.text("One best score per sport.",176,374,19,"fbe0a4",311)
  h.text("Try again to climb the table.",176,408,17,MINT,311)
 h.box(357,69,626,363,MILK,18)
 h.box(368,80,604,104,PAINT[selected],14)
 banner(h,selected,464,134)
 h.text(Book.NAMES[selected],744,116,29,INK,385)
 h.text(Book.career(h.s,selected),744,154,17,INK,380)
 for i in 2:h.text(GUIDE[selected][i],670,214+28*i,18,INK,583)
 var desc="Win once" if selected==1 else "Score %d"%Book.TARGET[selected]
 h.text("Finish for 15 points. %s to reach 100."%desc,670,287,17,TEAL,579)
 var day=(int(h.s.day)-1)%28+1
 h.text("%s   ·   Day %d / 28    ·    %d events played"%[Climate.SEASONS[Climate.season(h.s.day)],day,season.events.size()],669,325,18,INK,568)
 button(h,381,353,279,57,GO[selected],"start",null,TEAL,19)
 button(h,673,353,282,57,"Medal prizes","tab",3,GOLD,19)

func board(h,season):
 var rows=Book.standings(season)
 for i in rows.size():
  var x=38+i/4*473
  var y=141+i%4*64
  var id=rows[i][0]
  h.box(x,y,447,56,GOLD if not id else PAPER,13)
  h.text(i+1,x+30,y+28,19,INK)
  h.face(id,x+77,y+28,52)
  h.text("Your team" if not id else h.sim.PEOPLE[id],x+181,y+28,18,INK,137)
  h.box(x+256,y+23,108,11,"d7b680",5)
  h.box(x+256,y+23,108.*rows[i][1]/700,11,TEAL,5)
  h.text(rows[i][1],x+400,y+28,20,INK)
 h.text("Beat the six local teams. Ties favor you.",738,359,17,TEAL,451)
 h.text("Each sport adds up to 100 points. Only completed rounds count toward the current year.",500,410,17,INK,914)

func medals(h,season):
 var tier=Book.tier(season)
 for i in range(1,4):
  var x=192+(i-1)*307
  h.box(x-145,140,289,187,MINT if tier>=i else PAPER,17)
  h.line(x-19,152,x,186,"42769a",15)
  h.line(x+19,152,x,186,"dd7461",15)
  h.dot(x,192,28,["","b57a51","8ba3bd","dea137"][i])
  h.dot(x,192,22,["","df9a61","bcd2db","ffdb78"][i])
  Art.star(h,x,192,15,MILK)
  h.text(Book.MEDALS[i],x,242,22,INK)
  h.text("%d events    ·    %d pts"%[i+2,Book.CUTS[i]],x,273,17,INK)
  h.text("$%d total"%Book.PAY[i],x,303,18,TEAL)
 h.text("Higher medals pay the difference. Claim past prizes from earlier years.",500,352,17,INK,899)
 var cash=Book.PAY[tier]-Book.PAY[int(season.paid)]
 if cash>0:button(h,297,373,406,48,"Collect $%d"%cash,"claim",null,TEAL)
 else:h.text("All earned prizes collected" if tier else "Complete events to win your first medal",500,400,20,TEAL)

func banner(h,i,x,y):
 var rise=sin(h.time*2.)*3.
 h.oval(x,y+33,69,7,"12293c35")
 match i:
  0:
   Art.pin(h,x+19,y+32,1.8)
   Art.pin(h,x+43,y+30,1.6,.3)
   Art.marble(h,x-23,y+2+rise,33,h.time*.5)
  1:
   for j in 3:
    var p=x-33+j*36
    var q=y+13-(j%2)*28+rise
    h.dot(p,q,21,["a53032","1a273b","ffca59"][j])
    h.dot(p,q,11,MILK)
    h.text([3,8,9][j],p,q,14,INK)
  2:
   for j in 6:h.dot(x,y,39-6*j,["183e48","fff6da","173747","fff6da","277a6e","d84447"][j])
   h.line(x,y,x+47,y-26,"cf3340",5)
   h.dot(x+45,y-25,8,"b93745")
  3:
   for side in [-1,1]:
    h.box(x-48,y+side*22-8,29,16,INK,5)
    h.box(x+20,y+side*22-8,29,16,INK,5)
   h.box(x-47,y-20,96,40,"df574e",12)
   h.box(x+18,y-18,12,36,MILK,5)
   h.face(0,x-14,y,44)
  4:
   h.line(x-41,y+29,x+2,y-9,INK,10)
   h.dot(x+7,y-12,29,TEAL)
   h.dot(x+7,y-12,23,"f5f7d6")
   h.dot(x+45,y+15+rise,14,"68882c")
   h.dot(x+44,y+13+rise,13,"e6f168")
  5:
   for j in [-1,1]:
    h.box(x+29*j-16,y+1,32,33,"743455",5)
    h.dot(x+j*30,y-12+j*rise,28,"db5150")
    h.dot(x+j*12,y+6+j*rise,12,"a23850")
    h.oval(x+j*30,y-23+j*rise,12,6,"ff9c84")
  6:
   h.line(x-56,y+20,x+55,y-8,INK,15)
   h.line(x-56,y+16,x+55,y-12,"e46547",9)
   h.dot(x-35,y+25,10,TEAL)
   h.dot(x+34,y+9,10,TEAL)
   Art.star(h,x,y-22+rise,18,"fff9da")

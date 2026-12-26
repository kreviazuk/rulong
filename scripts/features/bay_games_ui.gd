extends RefCounted

const Book=preload("res://scripts/features/bay_game_book.gd")
const Tiles=preload("res://scripts/features/bay_mahjong_art.gd")
const Portrait=preload("res://scripts/features/friend_story_ui.gd")
const C="screen/bay_games/"
const BLACK=Color("202c3a")
const MILK=Color("fff9ea")
const INKS=[Color("884c2a"),Color("145951"),Color("613954")]
const PADS=[Color("ffdea4"),Color("b2e2c7"),Color("f3c4b7")]
const RULES=[
 ["Black starts. Take turns on the 15 × 15 grid.","Line up five or more in any direction to win.","All moves are legal. A full board without a winner is a draw.","Tap to preview, then tap again or choose Place."],
 ["Black starts. Tap a glowing spot to trap pieces.","Trap pieces in any direction to flip them to your color.","No moves? Pass automatically. Two passes end the game.","Most pieces wins. Tap to preview and tap again to confirm."],
 ["East starts. Double-tap to discard. Hint suggests a tile.","Chow from the previous player. Pung, kong or win from anyone.","Win with four sets and a pair. Draw an extra tile after a kong.","Closed Seven Pairs or Thirteen Orphans also win. No flowers or scoring."]]

static func stone(g,p,r,color,scale_x=1.):
 var dark=color==1
 var shade=BLACK if dark else MILK
 g.ui.draw_set_transform(p,0.,Vector2(scale_x,1.))
 g.ui.draw_circle(Vector2(0,r*.13),r,Color("1426356b"),true,-1,true)
 g.ui.draw_circle(Vector2.ZERO,r,Color("14232c") if dark else Color("ccc5b7"),true,-1,true)
 g.ui.draw_circle(Vector2(0,-r*.09),r*.94,shade,true,-1,true)
 g.ui.draw_circle(Vector2(-.14,-.26)*r,r*.62,Color("344857") if dark else Color("ffffff"),true,-1,true)
 g.ui.draw_circle(Vector2(-.31,-.47)*r,r*.20,Color("657984") if dark else MILK,true,-1,true)
 g.ui.draw_set_transform(Vector2.ZERO)

static func art(g,i,x,y):
 if i==2:
  for k in 3:
   Tiles.face(g,[4,9,31][k],x+11+k*60,y+29-11*(k%2),55,81)
  return
 var bg=Color("efb068") if i==0 else Color("2f8875")
 var stroke=Color("a06633") if i==0 else Color("155755")
 g.card(g.rect(x+26,y+2,146,126),INKS[i],11,2)
 g.card(g.rect(x+30,y+6,138,115),bg,9,1)
 for j in 5:
  g.ui.draw_line(g.origin+Vector2(x+51+24*j,y+15),g.origin+Vector2(x+51+24*j,y+111),stroke,1.)
  g.ui.draw_line(g.origin+Vector2(x+51,y+15+24*j),g.origin+Vector2(x+147,y+15+24*j),stroke,1.)
 var pattern=[[0,4,1],[1,3,1],[2,2,1],[3,1,1],[4,0,1],[2,1,2],[3,2,2],[1,2,2],[2,3,2]] if i==0 else [[0,0,2],[1,0,1],[2,1,2],[0,1,1],[1,1,1],[1,2,2],[2,2,2],[1,3,1],[3,2,1]]
 for a in pattern:
  var shift=0 if i==0 else 12
  stone(g,g.origin+Vector2(x+51+shift+24*a[0],y+15+shift+24*a[1]),10.8,a[2])

static func hub(g):
 g.panel(926,466,"Harbor Inn   ·   Game Room","chat")
 g.txt("BAY  GAMES",841,34,18,g.TEAL,2,216)
 for i in 3:
  var x=19+i*299
  var box=g.rect(x,69,289,303)
  var r=Book.read(g.s,Book.KINDS[i])
  g.card(box,g.PAPER,18,3)
  g.card(g.rect(x+7,76,275,148),PADS[i],14,0)
  art(g,i,x+45,85)
  g.txt(Book.TITLES[i],x+18,256,23,INKS[i])
  g.txt(Book.NAMES[i],x+269,256,16,INKS[i],2,120)
  g.txt(["Five in a row","Flip pieces","Four players"][i]+"    ·    %d min"%Book.MINUTES[i],x+18,291,17,g.SLATE)
  g.txt("%d wins   %d draws   /   %d games"%[r.get("wins",0),r.get("draws",0),r.get("played",0)],x+18,337,16,g.TEAL,0,174)
  g.card(g.rect(x+201,316,72,42),g.GOLD,14,0)
  g.txt("Sit down",x+237,337,16,g.INK,1,67)
  g.hit(box,C+Book.KINDS[i])
 g.txt("First win per game each day +5 XP   ·   Finish to save a phrase",24,418,17,g.SLATE,0,546)
 g.button(602,388,303,59,"Inn lobby",C+"back",g.MINT,"compass",18)

static func tip(g,f,x,y):
 var pair=Book.TIPS[f.index]
 g.card(g.rect(x,y,514,90),g.NAVY,16,2)
 g.txt(pair[0],x+18,y+27,20,g.WHITE,0,416)
 g.txt(pair[1],x+18,y+62,16,g.MINT,0,416)
 g.button(x+441,y+19,55,52,"",C+"tip",g.GOLD,"sound")

static func guide(g,f):
 var i=f.index
 var info=f.mode=="help"
 g.panel(926,466,Book.TITLES[i]+"   ·   How to play","book")
 g.txt("%d min   ·   Free"%Book.MINUTES[i],840,34,17,g.TEAL,2,305)
 g.card(g.rect(20,72,350,296),PADS[i],18,2)
 art(g,i,96,86)
 g.txt(Book.NAMES[i],195,239,20,INKS[i],1)
 if i==2 or info:
  g.txt("136 tiles    ·    First win ends the round" if i==2 else "Paused. Resume anytime.",195,284,18,INKS[i],1,319)
  g.txt("Three AI rivals. An empty wall means a draw." if i==2 else "The circle marks the last move.",195,325,16,INKS[i],1,307)
 else:
  for k in 2:
   var x=33+k*166
   g.button(x,263,158,43,["Easy","Hard"][k],C+["easy","hard"][k],g.TEAL if int(f.hard)==k else g.PAPER,"",17)
   g.button(x,313,158,43,["Black · First","White · Second"][k],C+["black","white"][k],g.TEAL if f.player==k+1 else g.PAPER,"",17)
 for k in 4:
  var y=94+k*42
  g.ui.draw_circle(g.origin+Vector2(406,y),5.,INKS[i],true,-1,true)
  g.txt(RULES[i][k],424,y,18,g.INK,0,474)
 tip(g,f,390,277)
 g.button(20,386,350,59,"Quit game" if info else "Change game",C+("pause" if info else "back"),g.PAPER,"",18)
 g.button(390,386,514,59,"Resume" if info else "Play",C+("back" if info else "start"),g.GOLD,"",19)

static func grid(g,f):
 var b=f.board
 var rev=f.kind=="reversi"
 var dx=46 if rev else 25
 var base=Vector2(50,89) if rev else Vector2(36,76)
 var stroke=Color("0a514d") if rev else Color("9b683a")
 g.card(g.rect(11,55,401,404),Color("844e33"),17,3)
 g.card(g.rect(15,58,393,395),Color("db9c59"),14,1)
 g.card(g.rect(21,64,381,380),Color("21806c") if rev else Color("f4c581"),9,1)
 for k in range(9 if rev else 15):
  var a=base-Vector2(23,23) if rev else base
  var end=368 if rev else 350
  var p=g.origin+a+Vector2(k*dx,0)
  g.ui.draw_line(p,p+Vector2.DOWN*end,stroke,1.25,true)
  p=g.origin+a+Vector2(0,k*dx)
  g.ui.draw_line(p,p+Vector2.RIGHT*end,stroke,1.25,true)
 if not rev:
  for x in [3,7,11]:
   for y in [3,7,11]:g.ui.draw_circle(g.origin+base+Vector2(x*dx,y*dx),3.3,INKS[0],true,-1,true)
 var active=f.mode=="play" and b.turn==f.player
 for n in b.cells.size():
  var center=g.origin+base+Vector2(n%b.size,n/b.size)*dx
  var color=b.cells[n]
  if color:
   var sx=1.
   if n in b.flips and f.anim>0.:
    var t=f.anim/.26
    sx=maxf(.12,absf(cos(PI*t)))
    if t>.5:color=3-color
   stone(g,center,dx*.433,color,sx)
   if n==b.last:g.ui.draw_arc(center,dx*.31,0,TAU,28,g.GOLD if color==1 else g.CORAL,2.3,true)
  elif active and (not rev or n in f.moves):
   g.hit(Rect2(center-Vector2.ONE*dx*.5,Vector2.ONE*dx),C+"cell:"+str(n))
   if n==f.selected:
    g.ui.draw_circle(center,dx*.51,g.GOLD,true,-1,true)
    stone(g,center,dx*.38,f.player)
   elif rev:
    g.ui.draw_circle(center,8.,Color("74c4a9"),true,-1,true)
    g.ui.draw_arc(center,9.,0,TAU,24,Color("dafcd5"),1.6,true)
 if not b.line.is_empty():
  var first=b.line.front()
  var last=b.line.back()
  g.ui.draw_line(g.origin+base+Vector2(first%b.size,first/b.size)*dx,g.origin+base+Vector2(last%b.size,last/b.size)*dx,g.CORAL,3.8,true)

static func match_panel(g,f):
 var b=f.board
 var finished=f.mode=="review"
 var rev=f.kind=="reversi"
 var mine=b.turn==f.player
 g.txt("Hard" if f.hard else "Easy",657,34,16,g.SLATE,2,124)
 for j in 2:
  var x=432+j*242
  var col=f.player if j==0 else 3-f.player
  var active=not finished and b.turn==col
  var bg=g.NAVY if active else g.PAPER
  var fg=g.PAPER if active else g.INK
  g.card(g.rect(x,72,232,122),bg,16,2)
  g.card(g.rect(x+13,90,83,85),g.MINT if j==0 else g.PALE,14,0)
  Portrait.portrait(g,0 if j==0 else (9 if rev else 8),x+13,91,83)
  g.txt("Alex" if j==0 else ("Leo" if rev else "Hugo"),x+110,108,20,fg)
  stone(g,g.origin+Vector2(x+124,153),13,col)
  g.txt("%d pieces"%b.cells.count(col),x+149,153,17,fg)
 var info="Your turn" if mine else "Opponent thinking"
 if b.passed:info="Opponent passes. Go again." if mine else "You pass. Opponent plays again."
 if finished:info=f.summary
 g.card(g.rect(432,207,474,106),PADS[f.index],16,1)
 g.txt(info,669,236,21,INKS[f.index],1,446)
 var hint="Tap a light to trap pieces" if rev else "Tap an intersection. Line up five to win."
 if not mine:hint="The newest stone is marked"
 if f.selected>=0:hint="Tap again to confirm or choose a different spot"
 if finished:hint="Game over"
 g.txt(hint,669,279,17,INKS[f.index],1,433)
 if finished:
  g.button(432,385,474,57,"Results",C+"back",g.GOLD)
  return
 g.button(432,326,231,51,"Hint",C+"hint" if mine else "",g.MINT if mine else g.PALE)
 g.button(675,326,231,51,"Undo",C+"undo" if not f.undo.is_empty() else "",g.PAPER if not f.undo.is_empty() else g.PALE)
 g.button(432,389,474,59,"Place" if f.selected>=0 else ("Choose a spot" if mine else "Waiting…"),C+"place" if f.selected>=0 else "",g.GOLD if f.selected>=0 else g.PALE)

static func result(g,f):
 var r=Book.read(g.s,f.kind)
 g.panel(792,441,Book.TITLES[f.index]+"   ·   Final score","chat",C+"back")
 var title={"win":"You won!","draw":"It's a draw","loss":"Your opponent won"}[f.outcome]
 g.card(g.rect(18,70,756,159),g.NAVY,19,2)
 g.txt(title,396,108,27,g.GOLD,1,690)
 g.txt(f.summary,396,155,20,g.PAPER,1,711)
 g.txt("   ·   ".join(f.rewards),396,199,17,g.MINT,1,700)
 tip(g,f,18,247)
 g.txt("Game room record",657,267,18,g.TEAL,1,188)
 g.txt("%d wins  /  %d games"%[r.get("wins",0),r.get("played",0)],657,307,22,g.INK,1,195)
 g.button(18,361,243,60,"Final board",C+"review",g.PAPER)
 g.button(273,361,243,60,"Other games",C+"back",g.MINT)
 g.button(528,361,246,60,"Play again",C+"again",g.GOLD)

static func draw(g,f):
 match f.mode:
  "hub":hub(g)
  "setup","help":guide(g,f)
  "play","review":
   g.panel(926,466,Book.TITLES[f.index],"chat")
   if f.mode=="play":g.button(719,12,131,45,"Rules",C+"help",g.MINT,"book",16)
   elif f.kind=="mahjong":g.button(719,12,131,45,"Results",C+"back",g.GOLD,"",16)
   if f.kind=="mahjong":f.mj.draw(g)
   else:
    grid(g,f)
    match_panel(g,f)
  "pause":
   g.panel(548,238,"Step away?","chat")
   g.txt("Quitting discards this round and its score.",274,100,18,g.SLATE,1,500)
   g.button(20,155,239,60,"Quit game",C+"abandon",g.PAPER)
   g.button(273,155,254,60,"Resume",C+"back",g.GOLD)
  "result":result(g,f)

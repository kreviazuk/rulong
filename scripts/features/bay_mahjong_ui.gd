extends RefCounted

const Art=preload("res://scripts/features/bay_mahjong_art.gd")
const R=preload("res://scripts/features/bay_mahjong_rules.gd")
const WOOD=Color("664633")
const RAIL=Color("be8657")
const SEA=Color("115d59")
const DEEP=Color("0b4748")
const FOAM=Color("b6dfce")
const ACTIVE=Color("24756b")
const SEATS=["You","Next","Across","Prev"]

static func draw(g,m):
 var status=m.message
 if m.phase=="play":
  if m.turn!=0:status=m.NAMES[m.turn]+" to play"
  elif m.drawn>=0:status="Drew "+R.label(m.drawn)
 if m.phase=="idle":return
 g.card(g.rect(300,15,114,39),g.PAPER,16,1)
 g.txt("%d left"%m.wall.size(),357,34,17,g.TEAL,1,102)
 g.txt(status,513,34,17,g.INK,1,181)
 if m.outcome()=="":
  g.button(613,12,94,44,"3x speed" if m.fast else "Normal",m.C+"speed",g.GOLD if m.fast else g.MINT,"",16)
 g.card(g.rect(14,62,898,390),WOOD,20,2)
 g.card(g.rect(15,63,896,384),RAIL,20,0,Color("eebe80"),2)
 g.card(g.rect(21,69,884,372),SEA,15,1,DEEP,2)
 for row in 4:
  seat(g,m,(row+1)%4,74+row*50)
 actions(g,m)
 rack(g,m)

static func seat(g,m,p,y):
 var current=(m.turn==p and m.phase=="play") or (m.phase=="claim" and p==0) or (m.winner==p)
 var row=ACTIVE if current else SEA
 g.card(g.rect(27,y,872,47),row,12,0,Color("6cae93") if current else null)
 g.card(g.rect(33,y+5,37,37),g.GOLD if current else DEEP,18,0,Color("ffd57e") if current else Color("438877"))
 g.txt(R.HONORS[p],51,y+23,21,g.INK if current else g.PAPER,1,32)
 g.txt(SEATS[p],94,y+23,15,g.GOLD if current else FOAM,1,42)
 var opened=m.melds[p]
 var hand=m.hands[p]
 var x=123
 var slots=hand.size() if p!=0 else 0
 for meld in opened:slots+=meld.tiles.size()
 var pitch=mini(19,floori((271.-4*opened.size())/maxi(1,slots)))
 for meld in opened:
  for i in meld.tiles.size():
   if meld.kind=="hidden" and i in [0,3]:Art.back(g,x,y+9,pitch-1,30)
   else:Art.face(g,meld.tiles[i],x,y+9,pitch-1,30)
   x+=pitch
  x+=4
 if p!=0:
  var step=mini(18,floori(float(394-x)/maxi(1,hand.size())))
  if step>7:
   for i in hand.size():
    var offset=3 if i==hand.size()-1 and (hand.size()%3==2) else 0
    if m.phase=="end":Art.face(g,hand[i],x,y+9-offset,step-1,30)
    else:Art.back(g,x,y+9-offset,step-1,30)
    x+=step
 elif opened.is_empty():
  g.txt("Closed",129,y+23,17,FOAM)
  g.txt("%d tiles"%hand.size(),196,y+23,16,FOAM)
 # The river is chronological. Shrink the pitch only near an unusually
 # long finish so that earlier tiles remain visible during play.
 var river=m.rivers[p]
 var dx=mini(25,floori(478./maxi(1,river.size())))
 g.card(g.rect(401,y+2,492,43),DEEP,9,0)
 if river.is_empty():
  for i in 3:
   var a=g.origin+Vector2(638+i*9,y+23)
   g.ui.draw_circle(a,2.,Color("41766c"),true,-1,true)
 for i in river.size():
  var fresh=p==m.source and i==river.size()-1 and m.phase!="end"
  Art.face(g,river[i],409+i*dx,y+6,dx-2,35,fresh)

static func rack(g,m):
 var hand=m.hands[0]
 var play=m.phase=="play" and m.turn==0
 var gap=12 if play and m.drawn>=0 else 0
 var start=roundf(463-(hand.size()*61-6+gap)*.5)
 g.card(g.rect(31,429,864,10),Color("093f40"),5,0)
 for i in hand.size():
  var x=start+i*61
  if i==hand.size()-1:x+=gap
  var y=347 if m.selected==i else 358
  Art.face(g,hand[i],x,y,55,76,m.selected==i)
  if play:g.hit(g.rect(x-2,y,59,77),m.C+"tile:"+str(i))

static func actions(g,m):
 g.card(g.rect(28,279,870,62),DEEP,13,0)
 var buttons=[]
 var info=m.message
 var x=44
 if m.phase=="claim":
  Art.face(g,m.last,40,284,36,52,true)
  x=88
  info+="  ·  "+m.hint
  for i in m.options.size():
   var op=m.options[i]
   var title=m.CALLS[op.kind]
   if op.kind=="chi":title+="  %d%d%d"%[op.tiles[0]%9+1,op.tiles[1]%9+1,op.tiles[2]%9+1]
   buttons.append([title,"win" if op.kind=="win" else "claim:"+str(i),g.GOLD if op.kind=="win" else g.MINT,94 if op.kind=="chi" else 76])
  buttons.append(["Pass","pass",g.PAPER,78])
 elif m.phase=="play" and m.turn==0:
  info=m.hint
  if info=="":info="You can win" if m.can_win else "Tap to select, tap again to discard"
  buttons.append(["Hint","hint",g.PAPER,84])
  for i in m.options.size():
   var op=m.options[i]
   buttons.append([m.CALLS[op.kind]+" "+R.label(op.tile),"kong:"+str(i),g.MINT,107])
  if m.can_win:buttons.append(["Self-draw","win",g.GOLD,90])
  buttons.append(["Discard","discard" if m.selected>=0 else "",g.GOLD if m.selected>=0 else Color("7ea9a2"),101])
 elif m.last>=0 and m.phase!="end":
  Art.face(g,m.last,40,284,36,52,true)
  x=88
 var right=889
 buttons.reverse()
 for btn in buttons:
  right-=btn[3]
  g.button(right,287,btn[3],46,btn[0],m.C+btn[1] if btn[1]!="" else "",btn[2],"",18)
  right-=9
 g.txt(info,x,310,18,g.PAPER,0,right-x-4)

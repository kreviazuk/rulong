extends RefCounted

const R=preload("res://scripts/features/bay_mahjong_rules.gd")
const JADE=Color("087966")
const RUBY=Color("c83936")
const BLUE=Color("245481")
const INK=Color("243a54")
const FACE=Color("fffae9")
const EDGE=Color("d6c9a7")
const GOLD=Color("ffc554")
const PIPS=[
 [[0,0]], [[0,-1],[0,1]], [[-1,-1],[0,0],[1,1]],
 [[-1,-1],[1,-1],[-1,1],[1,1]],
 [[-1,-1],[1,-1],[0,0],[-1,1],[1,1]],
 [[-1,-1],[1,-1],[-1,0],[1,0],[-1,1],[1,1]],
 [[-1,-1],[0,-1],[1,-1],[-1,0],[1,0],[-1,1],[1,1]],
 [[-1,-1],[0,-1],[1,-1],[-1,0],[1,0],[-1,1],[0,1],[1,1]],
 [[-1,-1],[0,-1],[1,-1],[-1,0],[0,0],[1,0],[-1,1],[0,1],[1,1]]]

static func disc(g,p,size,col):
 g.ui.draw_circle(p,size,col,true,-1,true)
 g.ui.draw_circle(p,size*.61,FACE,true,-1,true)
 g.ui.draw_circle(p,size*.36,col,true,-1,true)

static func bird(g,p,w):
 # A kingfisher perched on the single bamboo stem.
 g.ui.draw_line(p+Vector2(-.28,.36)*w,p+Vector2(.27,.28)*w,JADE,3.,true)
 for x in [-.05,.055]:g.ui.draw_line(p+Vector2(x,.10)*w,p+Vector2(x,.32)*w,RUBY,1.7,true)
 g.ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-.04,.03)*w,p+Vector2(-.37,.30)*w,p+Vector2(-.18,-.05)*w]),BLUE)
 g.ui.draw_circle(p,w*.215,JADE,true,-1,true)
 g.ui.draw_circle(p+Vector2(.047,.054)*w,w*.138,GOLD,true,-1,true)
 g.ui.draw_circle(p+Vector2(-.088,.0)*w,w*.13,BLUE,true,-1,true)
 g.ui.draw_colored_polygon(PackedVector2Array([p+Vector2(.1,-.22)*w,p+Vector2(.39,-.16)*w,p+Vector2(.10,-.10)*w]),RUBY)
 var head=p+Vector2(.078,-.18)*w
 g.ui.draw_circle(head,w*.149,JADE,true,-1,true)
 g.ui.draw_circle(head+Vector2(3,-1),3.1,FACE,true,-1,true)
 g.ui.draw_circle(head+Vector2(3,-1),1.65,INK,true,-1,true)

static func motif(g,suit,n,p,w):
 if n==1:
  if suit==2:bird(g,p,w)
  else:
   disc(g,p,w*.36,JADE)
   disc(g,p,w*.2,RUBY)
   for i in 10:g.ui.draw_circle(p+Vector2.from_angle(i*PI*.2)*w*.286,1.65,FACE,true,-1,true)
  return
 for xy in PIPS[n-1]:
  var spot=p+Vector2(xy[0]*.257,xy[1]*.278)*w
  var col=JADE if suit==2 else BLUE
  if (xy[1]==0 and xy[0]==0) or (n in [2,6] and xy[1]==-1):col=RUBY
  elif suit==1 and xy[1]==1:col=JADE
  if suit==1:disc(g,spot,w*(.113 if n>6 else .126),col)
  else:
   var h=Vector2(0,w*.102)
   var b=Vector2(w*.064,0)
   g.ui.draw_line(spot-h,spot+h,col,5.5,true)
   for q in [spot-h,spot,spot+h]:g.ui.draw_line(q-b,q+b,col,2.1,true)
   g.ui.draw_line(spot-h+Vector2(-1.2,1),spot+Vector2(-1.2,-1),Color("abd8bc"),1.,true)

static func back(g,x,y,w,h):
 g.card(g.rect(x,y,w,h),Color("e1d9b5"),3,1)
 g.card(g.rect(x+1,y+1,w-2,h-4),Color("328e83"),2,0,Color("75c8b4"))
 g.card(g.rect(x+w*.5-1,y+5,2,h-12),Color("5bb4a4"),1,0)

static func face(g,t,x,y,w,h,lit=false):
 var small=w<40
 var d=3 if small else 6
 var r=4 if small else 8
 if lit:g.card(g.rect(x-2,y-2,w+4,h+4),GOLD,r+1,0)
 g.card(g.rect(x,y,w,h),Color("d99832") if lit else EDGE,r,2)
 g.card(g.rect(x,y,w,h-d),Color("fff0b9") if lit else FACE,r,0)
 ink(g,t,x,y,w,h)

static func ink(g,t,x,y,w,h):
 var small=w<40
 var d=3 if small else 6
 var cx=x+w*.5
 var cy=y+(h-d)*.5
 if t>=27:
  var col=RUBY if t==31 else (JADE if t==32 else INK)
  if t==33:
   var side=w*.69
   g.card(g.rect(cx-side*.5,cy-side*.64,side,side*1.28),FACE,3,0,BLUE,2 if small else 4)
   if not small:g.card(g.rect(cx-side*.35,cy-side*.49,side*.70,side*.98),FACE,1,0,BLUE,1)
  else:g.txt(R.HONORS[t-27],cx,cy,int(w*.8),col,1,w-2)
  return
 var n=t%9+1
 var suit=t/9
 if small:
  g.txt(str(n),cx,cy-h*.19,int(h*.47),INK,1,w-1)
  g.txt(R.SUITS[suit],cx,cy+h*.212,int(h*.41),[RUBY,BLUE,JADE][suit],1,w-1)
 elif suit==0:
  g.txt(R.NUM[n-1],cx,cy-15,26,INK,1,w-4)
  g.txt("C",cx,cy+13,29,RUBY,1,w-4)
 else:
  g.txt(str(n),x+10,y+10,14,JADE if suit==2 else BLUE,1,15)
  g.txt(R.SUITS[suit],x+w-11,y+10,13,JADE if suit==2 else BLUE,1,16)
  motif(g,suit,n,g.origin+Vector2(cx,cy+7),w)

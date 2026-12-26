extends RefCounted

const C=preload("res://scripts/features/lights/shopfront_book.gd")
const U=C.B.UI
const COCOA="634239"
const CREAM="fff2d6"
const ROSE="dd6754"
const MINT="b3e5d1"
const LEAF="4a9765"

static func blooms(h,x,y,color):
 for i in 5:
  var a=TAU*i/5
  h.dot(x+cos(a)*6,y+sin(a)*6,5,color)
 h.dot(x,y,4,U.GOLD)

static func draw_item(h,i,p,x,y):
 var kind=C.ICONS[i][p-1] if p else C.DESIGNS[i]
 var color=C.COLORS[(i+p*4)%C.COLORS.size()]
 h.oval(x,y+29,35,7,"3b29262e")
 match kind:
  "cup":
   h.oval(x+23,y+3,15,17,COCOA)
   h.oval(x+23,y+3,12,14,color)
   h.oval(x+23,y+3,8,9,CREAM)
   h.oval(x,y+24,38,8,"bb8563")
   h.oval(x,y+22,38,6,CREAM)
   h.box(x-27,y-16,54,41,color,14)
   h.oval(x,y-13,27,10,CREAM)
   h.oval(x,y-13,23,7,"824634" if not p else "cb883d")
   h.oval(x,y-14,12,4,CREAM)
   h.oval(x,y-15,7,2,"af6d43")
   h.box(x-20,y+1,6,14,"ffffff66",3)
  "flowers","plant","pot":
   if kind!="pot":
    for k in 3:
     var dx=(k-1)*17
     h.line(x,y+9,x+dx,y-17-(k%2)*10,"357954",4)
     h.oval(x+dx,y-9-(k%2)*14,14,11,LEAF)
     if kind=="flowers":blooms(h,x+dx,y-16-(k%2)*10,ROSE if p==0 else U.MILK)
   h.box(x-22,y+2,44,29,color,6)
   h.box(x-27,y-2,54,10,"b87049",3)
   h.box(x-22,y+9,44,4,"4c212629")
   h.dot(x,y+19,6,U.GOLD)
  "bun":
   h.oval(x,y+20,37,10,"c58851")
   h.oval(x,y+2,35,24,"d68341")
   h.oval(x,y-2,34,21,"f5af56")
   for j in 3:
    h.line(x-19+15*j,y+1,x-12+j*15,y-12,"fff1c0",6)
  "jar":
   h.box(x-22,y-21,44,50,color,9)
   h.box(x-24,y-30,48,13,"965c41",4)
   h.box(x-24,y-28,48,6,U.GOLD,3)
   h.box(x-22,y-6,44,24,CREAM)
   h.dot(x,y+6,9,ROSE)
   h.oval(x+5,y-1,6,3,LEAF)
   h.box(x-17,y-13,5,34,"ffffff55",3)
  "cake":
   h.oval(x,y+26,39,8,"ae9b80")
   h.oval(x,y+24,39,7,U.MILK)
   h.box(x-31,y-4,62,29,"db9b50",5)
   h.box(x-31,y+6,62,8,CREAM)
   h.box(x-31,y+8,62,3,ROSE)
   h.oval(x,y-6,31,13,CREAM)
   for j in 5:h.dot(x-24+j*12,y-3,7,U.MILK)
   for j in 3:
    h.dot(x-14+j*14,y-13-(j%2)*11,9,ROSE)
    h.oval(x-11+j*14,y-20-(j%2)*11,6,3,LEAF)
  "frame":
   h.box(x-26,y-31,52,61,"98613a",5)
   h.box(x-23,y-28,46,55,U.GOLD,4)
   h.box(x-20,y-25,40,49,"91cfd8")
   h.dot(x+7,y-12,9,U.PAPER)
   h.oval(x-5,y+9,13,8,LEAF)
   h.box(x-20,y+12,40,12,"458aae")
  "ticket":
   h.box(x-38,y-19,76,43,color,7)
   h.box(x-34,y-15,68,34,CREAM,4)
   for j in 4:h.box(x+13,y-12+j*8,3,4,color)
   h.text("★",x-9,y+2,28,color)
  "toy":
   for dx in [-1,1]:
    h.dot(x+dx*17,y-22,12,color)
    h.dot(x+dx*17,y-22,8,"edbd99")
    h.oval(x+dx*14,y+20,11,10,color)
   h.oval(x,y+11,18,17,color)
   h.oval(x,y-6,25,22,color)
   for j in [-1,1]:h.dot(x+10*j,y-9,4,U.INK)
   h.oval(x,y+2,11,8,CREAM)
   h.dot(x,y-1,4,COCOA)
   h.box(x-14,y+12,28,9,ROSE,4)
  "paw":
   h.box(x-25,y-24,50,54,color,6)
   h.box(x-29,y-27,58,11,CREAM,4)
   h.oval(x,y+11,13,9,CREAM)
   for j in 3:h.dot(x-11+11*j,y-1-j%2*5,5,CREAM)
  "wheel":
   for center in [x+12,x-12]:
    h.dot(center,y+5,25,U.INK)
    h.dot(center,y+5,17,U.MILK)
    h.dot(center,y+5,11,color)
  "car":
   h.box(x-20,y-20,39,29,color,13)
   h.box(x-13,y-16,26,20,"a2d5e1",6)
   h.box(x-36,y-5,72,25,color,9)
   h.dot(x+28,y+4,5,CREAM)
   for j in [-1,1]:
    h.dot(x+j*20,y+17,12,U.INK)
    h.dot(x+j*20,y+17,6,CREAM)
  "cloth":
   for j in 3:
    h.box(x-31,y+11-j*17,62,18,[color,CREAM,"58a293"][j],8)
    h.box(x-24,y+17-j*17,45,3,"3c434046")
  _:
   h.box(x-33,y-13,66,39,color,7)
   h.box(x-36,y-21,72,15,"81523e",4)
   h.box(x-5,y-21,10,47,CREAM)
   h.oval(x-7,y-26,10,6,ROSE)
   h.oval(x+7,y-26,10,6,ROSE)

static func shelf(h,f):
 var tint=U.SEAS[f.store.style]
 h.box(14,73,526,363,"ecc183",18)
 h.box(26,102,502,283,"7e4937",13)
 h.box(33,107,488,268,"b96e45",10)
 h.box(33,102,488,66,"8d5039",9)
 for i in 15:
  var x=15+i*35
  var color=tint if i%2==0 else CREAM
  h.box(x,75,35,44,color,6)
  h.dot(x+17.5,113,17.5,color)
  h.box(x,76,35,8,"ffffff32",4)
 h.text(f.receipt if f.receipt!="" else "Choose an item for your visitor",277,154,19,U.PAPER,462)
 for j in 3:
  var p=int(f.branch.shelf[j])
  var x=42+j*160
  var chosen=f.picked==p
  var qty=C.stock(f.store,f.branch,p)
  h.box(x,182,150,177,U.GOLD if chosen else U.PAPER,15)
  h.text(C.goods(f.shop,p)[0],x+75,207,19,U.INK,138)
  draw_item(h,f.shop,p,x+75,264+(sin(h.time*6.)*3. if chosen else 0.))
  h.box(x+7,310,136,41,MINT if qty else "f1c6b2",11)
  h.text("$%d   ·   %d left"%[C.retail(f.store,f.branch,f.shop,p),qty],x+75,330,18,U.INK,129)
  if not f.visitor.is_empty():f.hot.append([Rect2(x,182,150,177),"pick",p])
 h.box(23,366,509,12,"7a4835",5)
 h.box(23,365,509,6,"f8d39c",5)
 var fee=C.overhead(h.s,f.shop)
 var label="Next sale includes $%d in wages and ads"%fee if fee else "Gift orders earn $3 extra with wrapping"
 h.text(label,276,406,18,U.INK,480)

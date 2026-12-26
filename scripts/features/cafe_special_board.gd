extends RefCounted

const Special=preload("res://scripts/features/cafe_special_book.gd")
const Lines=preload("res://scripts/features/cafe_special_lines.gd")
const Lab=Special.Lab
const BROWN=Color("844529")
var origin=""
var selected=0

func _init(s,source,index):
 origin=source
 selected=index if index>=0 else maxi(0,Special.current(s))

func command(g,f,op):
 var current=Special.current(g.s)
 match op:
  "pick:0","pick:1","pick:2","pick:3":
   var i=int(op.right(1))
   if Special.unlocked(g.s,i):selected=i
  "publish","remove":
   if op=="remove" and selected!=current:return
   if Special.select(g.sim,selected if op=="publish" else -1):g.display(f.PAGE)
  "review":
   var last=Special.last(g.s)
   if not last.is_empty():g.speak(Lines.feedback(last.index,last.issue)[0])
  "service":
   if current<0 or current!=selected:return
   if g.room==0:
    var reason=g.sim.careers.blocked()
    if reason!="":
     g.notice(reason)
     return
    f.board=null
    f.mode=""
    g.display(f.origin)
    g.venues.cafe_shift.start(g)
   elif f.origin=="screen/jobs":
    f.board=null
    f.mode=""
    g.display(f.origin)
    g.activate("screen/jobs/go_special")

func draw(g,f):
 var current=Special.current(g.s)
 var n=Special.sold(g.s)
 g.panel(926,466,"Daily special","cup")
 var today="No special today" if current<0 else "Today's menu    ·    "+Lab.TITLES[current]
 g.txt(today,262,34,18,g.TEAL,0,317)
 g.txt("Day %d    ·    $%d each    ·    %d sold"%[g.s.day,Special.PRICE,n],837,34,16,g.INK,2,253)
 for i in Lab.NAMES.size():
  _card(g,f,i,current)
 var last=Special.last(g.s)
 g.card(g.rect(20,253,884,115),g.NAVY,16,2)
 if last.is_empty():
  g.txt("Who gets the first cup?",42,281,19,g.GOLD)
  g.txt("Select a special, then serve guests. The first guest will order it.",42,314,19,g.WHITE)
  g.txt("Finish the shift to log sales and reviews. The first sale locks today's choice.",42,344,16,g.MINT,0,820)
 else:
  var feedback=Lines.feedback(last.index,last.issue)
  g.txt("Latest review    ·    Day %d    /    %s    /    %s"%[last.day,last.guest,Lab.TITLES[int(last.index)]],42,279,17,g.GOLD)
  g.txt(feedback[0],42,312,21,g.WHITE,0,674)
  g.txt(feedback[1],42,344,16,g.MINT,0,674)
  g.button(757,283,125,55,"Replay",f.CMD+"review",g.MINT,"sound",16)
 var detail="%s    ·    %d pumps    ·    %s"%[Lab.TITLES[selected],Lab.PUMPS[selected],Lab.ICE[Lab.CUBES[selected]][1]]
 g.txt(detail,25,400,18,g.INK,0,422)
 var note="Today only. Swap or remove before the first sale."
 if n>0:note="%d sold today for $%d. Change it tomorrow."%[n,n*Special.PRICE]
 g.txt(note,25,435,16,g.SLATE,0,448)
 if selected==current:
  if n==0:g.button(486,385,150,61,"Remove",f.CMD+"remove",g.PAPER,"",17)
  var reason=g.sim.careers.blocked() if g.room==0 else ""
  if reason!="":
   g.card(g.rect(650,385,254,61),g.PALE,14,0)
   g.txt(reason,777,415,16,g.SLATE,1,240)
  else:g.button(650,385,254,61,"Serve guests" if g.room==0 else "Go to café",f.CMD+"service",g.GOLD,"briefcase",18)
 elif n==0:
  g.button(520,385,384,61,("Feature" if current<0 else "Switch to")+"   ·   "+Lab.TITLES[selected],f.CMD+"publish",g.TEAL,"cup",18)
 else:
  g.button(520,385,384,61,"Today’s special    ·    "+Lab.TITLES[current],f.CMD+"pick:"+str(current),g.MINT,"cup",17)

func _card(g,f,i,current):
 var x=20+223*i
 var box=g.rect(x,68,215,173)
 var available=Special.unlocked(g.s,i)
 var active=selected==i
 g.card(box,Lab.PAPER[i] if available else g.PALE,15,2,g.TEAL if active else null,3)
 if not available:
  g.txt("Design shift   %d"%(i+1),x+108,122,17,g.SLATE,1)
  g.txt(Lab.TITLES[i],x+108,183,19,g.SLATE,1)
  g.txt("Design to unlock",x+108,216,15,g.SLATE,1)
  return
 Lab.sample(g,x+107,122,.62,i)
 if current==i:
  g.card(g.rect(x+9,77,82,28),g.TEAL,9,0)
  g.txt("Featured",x+50,91,15,g.WHITE,1,75)
 g.txt(Lab.TITLES[i],x+108,183,19,g.INK,1)
 g.txt("%d sold   ·   %d perfect"%[Special.sales(g.s,i),Special.perfect(g.s,i)],x+108,216,15,BROWN,1,195)
 g.hit(box,f.CMD+"pick:"+str(i))

extends "res://scripts/features/lights/moving_book.gd"

const A=preload("res://scripts/features/lights/visit_art.gd")
const COLORS=["dc7357","428391","7c9151","448a70"]
const TONES=["f7b48a","89c8e1","ffe189","baddaa"]
const BOXES=["f89b6b","9fc9b4","8bc8e8"]
var hot=[]
var tab=0
var item=0
var turn=false
var hint=false
var note=""
var page=0
var selected=0

const Stage=preload("res://scripts/features/lights/moving_stage.gd")
var stage
var second

func mount(_h,g):
 stage=Stage.new()
 second=Stage.new()
 stage.mount(g)
 second.mount(g)

func release():
 if stage:stage.release()
 if second:second.release()
 stage=null
 second=null

func start(h):
 begin(h.sim)
 # JSON numbers load as floats. Index and count operations require ints.
 if not h.data.offer.is_empty():
  h.data.offer.items=h.data.offer.items.map(func(n):return int(n))
 if h.data.offer.get("pick",-1)>=0:
  tab=1
  item=maxi(0,h.data.offer.items.find(-1))
 elif h.data.offer.is_empty() and not h.data.log.is_empty():tab=2
 h.save()

func tick(_h,_dt):pass

func button(h,x,y,w,height,label,op,v=null,bg=A.MINT):
 h.btn(x,y,w,height,label,bg,A.INK,18)
 hot.append([Rect2(x,y,w,height),op,v])

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var op=b[1]
  var v=b[2]
  var d=h.data
  var o=d.offer
  hot.clear()
  note=""
  match op:
   "log":tab=2
   "today":tab=0
   "select":
    selected=v
    page=selected/4
   "visit":
    if h.action.is_valid():h.action.call("visits",int(d.log[selected][1]))
   _:
    if o.is_empty() or not R.active(h.s):return
    match op:
     "pick":
      o.pick=v
      item=maxi(0,o.items.find(-1))
      turn=false
      tab=1
      h.save()
     "take":
      if o.items[v]>=0:return
      item=v
      turn=false
     "turn":turn=not turn
     "hint":hint=not hint
     "reset":
      o.items=[-1,-1,-1]
      item=0
      turn=false
      h.save()
     "cell":place(h,o,v)
     "move":
      if -1 in o.items:
       note="Load all three items first."
       return
      if not settle(h.sim,d,true):
       note="Too late tonight." if h.s.time+35>1439 else "Plans changed. Check back tomorrow."
       return
      selected=0
      page=0
      tab=2
      h.save()
  return

func place(h,o,n):
 for i in 3:
  if n in footprint(i,o.items[i]):
   o.items[i]=-1
   item=i
   turn=false
   h.save()
   return
 var trial=o.items.duplicate()
 trial[item]=n+12*int(turn)
 if not fits(o.van,trial):
  note="Try another space or turn the item."
  return
 o.items=trial
 item=maxi(0,o.items.find(-1))
 turn=false
 h.save()

func house(h,x,y,k):
 var roof=COLORS[k]
 var wall=TONES[k]
 h.box(x-117,y-51,234,110,["f3dfbc","bde4ee","dbe5bd","c9e8c2"][k],14)
 h.dot(x+76,y-22,16,"fff1af")
 h.box(x-112,y+32,224,24,"8cc8d4" if k==1 else "94bb84",8)
 for n in [-1,1]:
  var z=x+n*83
  if k==1:
   h.line(z-17,y+40,z+12,y+40,"edf6ed",3.)
   h.line(z-7,y+48,z+14,y+48,"edf6ed",3.)
  else:
   h.box(z-3,y+6,6,33,"996443")
   h.oval(z,y,17,27,"4d9978")
   h.oval(z-5,y-6,11,18,"7ab770")
 h.box(x-52,y-15,104,56,wall,4)
 h.box(x+26,y-37,12,24,roof,2)
 if k in [0,1]:
  h.box(x-55,y-34,110,24,wall,3)
  h.box(x-60,y-39,120,9,roof,3)
  for n in 4:
   h.box(x-45+n*24,y-29,17,15,A.PAPER,2)
   h.box(x-43+n*24,y-27,13,11,A.SEA)
  h.box(x-59,y-13,118,7,roof,3)
 else:
  h.poly([Vector2(x-62,y-8),Vector2(x,y-44),Vector2(x+62,y-8)],roof)
  h.dot(x,y-24,8,A.PAPER)
  h.dot(x,y-24,5,A.SEA)
 h.box(x-11,y+9,22,32,roof,4)
 h.dot(x+6,y+26,2,A.GOLD)
 for j in [-1,1]:
  var z=x+j*31
  h.box(z-12,y+3,24,22,A.PAPER,3)
  h.box(z-9,y+6,18,16,"497985",2)
  h.line(z,y+5,z,y+23,A.PAPER,2.)
  if k==3:
   h.box(z-15,y+25,30,8,"b56b49",2)
   for p in 4:h.dot(z-10+p*7,y+24-abs(p-1),4,A.PEACH if p%2 else A.GOLD)
 h.box(x-19,y+39,38,6,"cf9b72",2)

func offers(h,d):
 var o=d.offer
 A.card(h,16,15,322,417,A.SEA)
 h.text("Moving day",177,50,27,A.PAPER)
 if o.is_empty() or not R.active(h.s):
  if stage:stage.house(h,self,3,Rect2(37,94,281,156))
  else:house(h,177,175,3)
  h.text("The van is parked.",177,293,20,A.PAPER)
  h.text("No moves planned today" if R.active(h.s) else "Turn on Schedules in Neighbors",665,202,23,A.SEA)
  h.text("Check back tomorrow.",665,252,18,A.TEAL)
 else:
  var id=o.who
  h.dot(177,134,61,A.GOLD)
  h.face(id,177,134,124)
  h.text(h.sim.PEOPLE[id],177,224,25,A.PAPER)
  h.text("From "+R.HOMES[o.home],177,258,18,A.MINT,296)
  h.box(33,288,288,53,A.PAPER,14)
  h.text(REASONS[o.want],177,314,18,A.INK,271)
  h.text("Choose a home, then pack the van",662,46,24,A.SEA)
  for i in 2:
   var k=int(o.want if i==0 else o.other)
   var x=357+i*322
   A.card(h,x,81,304,279)
   if stage:(stage if not i else second).house(h,self,k,Rect2(x+6,89,292,121),int(id) if not i else 0)
   else:house(h,x+152,150,k)
   h.text(R.HOMES[k],x+152,235,22,A.INK)
   h.text(BENEFITS[k]+"  ·  $%d to move"%RATE[k],x+152,268,17,A.TEAL,283)
   button(h,x+14,292,276,52,"Keep packing" if i==o.pick else ("First choice" if i==0 else "Suggest this home"),"pick",i,A.GOLD if not i else A.MINT)
  h.text("The neighbors pay their moving costs. Help to save them $10.",667,389,17,A.SEA,614)
  h.text("Leave it to them and they'll decide overnight.",667,418,17,A.RUST)
 button(h,36,363,282,50,"Recent moves   ·   %d"%d.log.size(),"log",null,A.MINT)

func crate(h,x,y,w,height,i):
 h.box(x,y,w,height,["ad523e","377362","396b87"][i],9)
 h.box(x+3,y+3,w-6,height-9,BOXES[i],7)
 h.box(x+w/2-6,y+3,12,height-9,"ffeda277")
 h.box(x+w/2-22,y+height/2-14,44,24,A.PAPER,5)
 h.text(CARGO[i],x+w/2,y+height/2-2,15,A.INK,40)

func van(h,o):
 h.text("Load the van   ·   "+h.sim.PEOPLE[o.who]+"   /   "+R.HOMES[target(o)],321,33,22,A.SEA,603)
 if stage:stage.van(h,self,o)
 else:
  h.box(22,64,587,305,"c0e2dc",19)
  h.dot(87,123,29,"fff3bc")
  h.box(22,278,587,91,"96bb89",12)
  h.box(22,303,587,66,"8b9184",12)
  h.oval(314,332,261,15,"586454")
  h.box(89,145,141,139,"cf5d44",22)
  h.box(56,222,175,79,"ed8460",15)
  h.box(102,158,92,67,"9adbdc",12)
  h.face(o.who,151,200,66)
  h.box(99,220,101,19,"ed8460",8)
  h.box(58,244,16,18,"fff8c9",4)
  h.box(51,283,533,25,A.SEA,9)
  for n in [139,497]:
   h.dot(n,307,32,"203843")
   h.dot(n,307,18,"99a6a6")
   h.dot(n,307,10,A.PAPER)
  h.box(208,77,365,212,A.SEA,9)
  var spaces_left=spaces(o.van)
  for n in 12:
   var x=218+n%4*86
   var y=86+n/4*65
   if n not in spaces_left:
    h.box(x,y,82,61,"495e5c",6)
    for a in 3:h.line(x+9+a*22,y+47,x+29+a*22,y+14,"829696",5.)
   else:
    var next=hint and -1 in o.items and n in footprint(item,LOADS[o.van][item])
    h.box(x,y,82,61,"ffe5a0" if next else "fff9e6",6)
    if next and n==LOADS[o.van][item]%12:h.dot(x+41,y+30,7,A.RUST)
    hot.append([Rect2(x,y,86,65),"cell",n])
  for i in 3:
   var code=int(o.items[i])
   if code<0:continue
   var size=dims(i,code)
   crate(h,218+code%4*86,86+code%12/4*65,86*size.x-4,65*size.y-4,i)
 var ready=-1 not in o.items
 var msg="Tap a piece to unload it." if ready else "Tap the top left of a space. Tap a crate to unload it."
 if stage and not ready:msg="Tap the top left cell to load. Tap furniture to unload."
 if hint and not ready:msg="Match the yellow spaces. The dot marks the corner."
 h.text(note if note!="" else msg,315,404,18,A.RUST if note!="" else A.SEA,585)
 A.card(h,623,15,361,417)
 button(h,638,30,331,45,"Change home","today",null,"efe6d3")
 for i in 3:
  var size=dims(i,12 if i==item and turn else 0)
  var label=CARGO[i]+("    ·    Loaded" if o.items[i]>=0 else "    ·    %d x %d"%[size.x,size.y])
  button(h,638,87+i*54,331,46,label,"take",i,A.GOLD if not ready and i==item else BOXES[i])
 button(h,638,257,159,47,"Turn","turn")
 button(h,810,257,159,47,"Hide hint" if hint else "Hint","hint")
 button(h,638,317,331,43,"Clear the van","reset",null,"efe6d3")
 button(h,638,373,331,47,"Move in   ·   35 min" if ready else "%d of 3 loaded"%(3-o.items.count(-1)),"move",null,A.GOLD if ready else A.MINT)

func ledger(h,d):
 button(h,16,13,267,52,"Today's listings","today")
 h.text("Recent moves",416,38,23,A.SEA)
 if d.log.is_empty():
  h.text("New addresses will show up here.",500,216,24,A.SEA)
  return
 for i in range(page*4,mini(d.log.size(),page*4+4)):
  var row=d.log[i]
  var y=80+i%4*74
  button(h,16,y,479,65,"","select",i,A.MINT if selected==i else A.PAPER)
  h.face(row[1],63,y+32,59)
  h.text("Day %d   ·   "%row[0]+h.sim.PEOPLE[row[1]],290,y+19,19,A.SEA)
  h.text(R.HOMES[row[2]]+"   to   "+R.HOMES[row[3]],290,y+45,16,A.INK,371)
 if page>0:button(h,16,382,226,52,"Newer","select",page*4-1)
 if (page+1)*4<d.log.size():button(h,261,382,234,52,"Older","select",page*4+4)
 var row=d.log[selected]
 var id=int(row[1])
 var k=int(row[3])
 var now=int(person(h.s,id).home)
 A.card(h,514,14,470,418)
 h.text(h.sim.PEOPLE[id]+"   ·   "+R.HOMES[k],749,47,23,A.SEA,444)
 if stage:stage.house(h,self,k,Rect2(539,69,423,115),int(id))
 else:house(h,749,128,k)
 h.text("Move cost   $%d"%row[4]+("   ·   You saved $10" if row[5] else "   ·   Hired movers"),749,214,18,A.RUST,445)
 h.text(SETTLED[k],749,263,19,A.INK,438)
 h.text("Now at "+R.HOMES[now] if now!=k else "Stop by for tea in the new place.",749,313,18,A.TEAL,426)
 button(h,545,354,408,56,"See "+h.sim.PEOPLE[id]+"   ·   Visits","visit",null,A.GOLD)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,"f4ecd9")
 if tab==2:ledger(h,h.data)
 elif tab==1 and R.active(h.s) and not h.data.offer.is_empty():van(h,h.data.offer)
 else:offers(h,h.data)

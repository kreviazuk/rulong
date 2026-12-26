extends RefCounted
var live=preload("res://scripts/features/festival/hide_street.gd").new()

func mount(_h,g):
 live.mount(g)

func release():
 live.release()

const Art=preload("res://scripts/features/festival/hide_art.gd")
const PLACES=["Maple Café","Maple Park","Fresh Market","Seaside Station","Lighthouse Island"]
const SPOTS=["Flowers","Crate","Bench","Mailbox","Parasol"]
const PEOPLE=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const SWEEPS=10
var rng=RandomNumberGenerator.new()
var mode="pick"
var area=0
var guests=[]
var spots=[]
var found=[]
var remaining=55.
var elapsed=0.
var hint=""
var flash=0.
var hiding=-1
var targets=[]
var passes=0
var hearts=3
var mask=true
var disguised=false
var round_time=0.

static func valid(d)->bool:
 if not d is Dictionary:return false
 if d.is_empty():return true
 var n=d.get("faces")
 return d.size()==1 and (n is int or n is float) and n>=0 and n<1<<19 and n==floor(n)

func start(_h):
 rng.randomize()
 var pool=PEOPLE.duplicate()
 for _i in 10:
  guests.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
 for _i in PLACES:
  var a=rng.randi_range(0,4)
  spots.append(a)
  spots.append((a+rng.randi_range(1,4))%5)

func _warn():
 targets.clear()
 var pool=[0,1,2,3,4]
 if hiding!=-1 and rng.randf()<.8:
  targets.append(hiding)
  pool.erase(hiding)
 while targets.size()<(2 if passes<4 else 3):
  targets.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
 round_time=3.1-passes*.14

func _sweep(h):
 if hiding==-1 or (hiding in targets and not disguised):
  hearts-=1
  hint="Spotted! Pick a spot outside the red beam."
 else:
  hint="Perfect disguise!" if disguised else "Safe!"
 passes+=1
 flash=.62
 if passes>=SWEEPS or hearts==0:
  var win=hearts>0
  h.finish((passes-3+hearts)*120+hearts*100+int(mask)*60 if win else (passes-3)*120,
   "A full tour and no one recognized you!" if win else "Dodged %d searches. Try a disguise next time!"%(passes-3))
  return
 disguised=false
 if passes%2==0:
  area+=1
  hiding=-1
 _warn()

func _seek_end(h):
 var win=found.size()==10
 h.finish(found.size()*120+ceili(maxf(0.,remaining))*8 if win else found.size()*120,
  "Found all ten with %d seconds left!"%ceili(remaining) if win else "Time's up! You found %d neighbors."%found.size())

func tick(h,dt):
 elapsed+=dt
 flash=maxf(0.,flash-dt)
 if mode=="seek":
  remaining-=dt
  if remaining<=0.:_seek_end(h)
 elif mode=="hide":
  round_time-=dt
  if round_time<=0.:_sweep(h)

func _search(h,i):
 var slot=area*2+i
 found.append(slot)
 var id=guests[slot]
 var before=int(h.data.get("faces",0))
 var bit=1<<PEOPLE.find(id)
 if not before&bit:
  h.data.faces=before|bit
  h.save()
 hint="Found %s!"%Art.PEOPLE[id]
 if area*2 in found and area*2+1 in found:hint+="Keep looking nearby"
 flash=1.4
 if found.size()==10:_seek_end(h)

func input(h,kind,p):
 if kind!="down" or not Rect2(0,0,1000,450).has_point(p):return
 if mode=="pick":
  if Rect2(180,362,300,67).has_point(p):mode="seek"
  elif Rect2(520,362,300,67).has_point(p):
   mode="hide"
   _warn()
  elapsed=0.
  return
 if p.y>380:
  if mode=="seek":
   area=int(p.x/200.)
   flash=0.
  elif mask and hiding!=-1 and Rect2(797,382,188,63).has_point(p):
   mask=false
   disguised=true
  return
 var j=int(p.x/200.)
 if absf(p.x-100-j*200)>90 or p.y<176:return
 if mode=="hide":
  hiding=j
  flash=0.
  return
 if _cleared(area):return
 for i in 2:
  if j==spots[2*area+i]:
   if 2*area+i not in found:_search(h,i)
   return
 remaining-=2.
 flash=.72
 hint="No one behind the %s. Lose 2 seconds!"%SPOTS[(j+area)%5]
 if remaining<=0.:_seek_end(h)

func _cleared(place):
 return 2*place in found and 2*place+1 in found

func _scenery(h):
 Art.bay(h)
 if area==4:Art.tower(h,500,228)
 if area in [0,2]:
  Art.cafe(h,302,228,396,PLACES[area],"cf6251" if area==0 else "278e83")
  for x in [100,239,758,894]:Art.tree(h,x,231)
 elif area==1:
  h.box(0,201,1000,102,"abcb6b")
  for x in [68,167,265,727,841,950]:Art.tree(h,x,220)
  h.oval(500,223,119,19,"71899b")
  h.oval(500,214,119,18,"fff3db")
  h.oval(500,214,106,13,"69d6df")
  h.box(486,148,28,66,"efe2c0")
  h.oval(500,145,53,12,"ffffe0")
  h.line(500,146,500,92,"d8ffff",6)
  for d in [-1,1]:
   for i in 14:
    var t=fposmod(h.time+i/14.,1.)
    h.dot(500+d*t*85,105-89*t+195*t*t,4,"d4fffb")
 elif area==3:
  h.box(0,205,1000,23,"586679")
  var train=700-fposmod(105*h.time+735,2380)
  for j in 5:
   var x=train+j*292
   if x>1000 or x< -292:continue
   h.box(x,123,287,95,"fff9de",21)
   h.box(x+9,190,269,12,"f2794d",3)
   for i in 5:h.box(x+17+i*52,138,40,31,"517793",5)
   h.box(x+115,133,56,84,"385976",5)
   h.line(x+143,133,x+143,216,"f4e8cd",3)
  h.box(225,71,550,21,"354c67",5)
  for x in [245,745]:h.box(x,86,12,156,"4b646e")
  h.box(429,90,142,38,"27465c",4)
  h.text(PLACES[area],500,109,19,"fff0ba")
 Art.deck(h,0,1000,248 if area==4 else 232)

func _prop(h,x,i):
 var y=339
 h.oval(x,y,80,10,"5d302b45")
 match i:
  0:
   h.box(x-64,y-40,128,40,"b75f43",5)
   h.box(x-69,y-41,138,13,"ed8752",4)
   for j in 5:
    h.dot(x-48+24*j,y-48-10*sin(j),26,"438659")
    h.dot(x-48+24*j,y-57-10*sin(j),20,"79ae4c")
   for j in 6:
    var b=y-52+sin(2*j)*14
    h.dot(x-52+20*j,b,8,"ff987e" if j%2 else "fff2d2")
    h.dot(x-52+20*j,b,3,"f8b943")
  1:
   h.box(x-56,y-88,112,88,"a55d32",4)
   for j in 4:h.box(x-51+j*26,y-85,22,80,"d38b45")
   h.line(x-48,y-6,x+44,y-82,"a86134",15)
   h.line(x-48,y-6,x+44,y-82,"edb85c",10)
   for a in [y-87,y-14]:
    h.box(x-59,a,118,13,"ffcb77",3)
    for d in [-1,1]:h.dot(x+d*49,a+6,3,"8d5339")
  2:
   for d in [-1,1]:
    h.line(x+d*55,y,x+d*55,y-80,"355a5c",9)
   for j in 3:h.box(x-72,y-84+j*17,144,15,"b86238",4)
   h.box(x-77,y-35,154,15,"82402a",4)
   h.box(x-77,y-41,154,13,"e39344",4)
  3:
   h.box(x-30,y-40,60,40,"9a343c",6)
   h.box(x-46,y-105,92,83,"d84643",17)
   h.box(x-50,y-111,100,18,"ec6152",8)
   h.box(x-30,y-90,60,9,"662c3a",4)
   h.box(x-18,y-67,36,24,"ffefcd",3)
   for d in [-1,1]:h.line(x,y-55,x+d*18,y-67,"ce7954",2)
  4:
   h.box(x-6,y-111,12,110,"855035")
   h.oval(x,y-5,26,7,"936047")
   h.oval(x,y-68,82,33,"238b8e")
   h.oval(x,y-77,74,33,"fff7cf")
   h.oval(x,y-77,37,33,"5bccc1")
   h.dot(x,y-112,7,"d36d4a")

func _cast(h,j):
 var x=100+j*200
 var prop=(j+area)%5
 var front=-1
 if mode=="hide":
  if j==hiding and not disguised:Art.doll(h,x,294,0,1.53)
  if j in targets:
   h.poly([Vector2(x-15,80),Vector2(x+15,80),Vector2(x+89,345),Vector2(x-89,345)],"ec3d444f")
   h.oval(x,338,89,17,"fe565c91")
   h.dot(x,151,18,"cc3849")
   h.text("!",x,151,25,"fff9de")
 else:
  for i in 2:
   var slot=area*2+i
   if spots[slot]!=j:continue
   if slot in found:
    front=guests[slot]
   else:
    var bob=sin(2.5*elapsed+i*3)
    var rise=25+maxf(0.,bob)*37
    if mode=="pick":rise=52.
    # Keep the feet behind every prop, including the bench slats.
    var cover=[72,88,84,110,108][prop]
    Art.doll(h,x,339-cover+74-rise,guests[slot],1.32,0.,1.)
 _prop(h,x,prop)
 if mode=="hide" and j==hiding:
  h.box(x-45,342,90,31,"1f5960",13)
  h.text("Disguise" if disguised else "You",x,357,17,"fff5d7")
 if front!=-1:
  Art.doll(h,x+36,348,front,1.47,0.,1.)
  h.box(x-54,345,108,29,"23575a",13)
  h.text(Art.PEOPLE[front],x,360,17,"fff5d7")

func draw(h):
 if live.host:live.render(h,self)
 else:
  _scenery(h)
  for j in 5:_cast(h,j)
 h.box(15,9,970,47,"173f4eef",18)
 if mode=="pick":
  var total=0
  for j in 19:total+=int(int(h.data.get("faces",0))>>j)&1
  h.text("Five blocks, ten neighbors. Who's it?     Met %d / 19"%total,500,32,21,"fff4da")
  h.btn(180,362,300,67,"Seek · Spot neighbors peeking out")
  h.btn(520,362,300,67,"Hide · Dodge the red beam","2c716c","fff6df")
  return
 if mode=="seek":
  h.text("%d s left"%maxi(0,ceili(remaining)),100,32,20,"ffdf80")
  h.text(hint if flash>0 else "Two per area. Tap hiding spots. Each miss costs two seconds.",500,32,19,"fff7de")
  h.text("Found %d / 10"%found.size(),884,32,19,"fff0a0")
  for j in 5:
   var n=int(j*2 in found)+int(j*2+1 in found)
   var bg="ffca52" if area==j else ("91ddb0" if n==2 else "fff6df")
   h.btn(7+j*200,385,186,55,"%s  %d/2"%[PLACES[j],n],bg)
 else:
  h.text("Search %d / 10"%(passes+1),106,32,20,"ffde87")
  h.text(hint if flash>0 else "%s  ·  Tap a spot out of the red beam"%PLACES[area],500,32,20,"fff4da")
  h.text("Lives × %d"%hearts,887,32,19,"ffde87")
  h.box(14,385,764,54,"163647eb",16)
  h.text("%.1f s"%round_time,82,412,22,"fff4da")
  h.box(152,405,275,14,"112938",7)
  h.box(152,405,275*round_time/(3.1-passes*.14),14,"ffbf4d",7)
  h.text("A disguise blocks one search.",603,412,18,"fff9de",311)
  h.btn(798,385,183,54,"Disguise once" if mask else "Disguised","ffd461" if mask else "b4bdbd")

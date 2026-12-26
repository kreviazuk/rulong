extends RefCounted

# The workbench is transient. Only a finished, paid shift touches the save.
const Work=preload("res://scripts/features/lights/vitality_work.gd")
const Art=preload("res://scripts/features/lights/workday_art.gd")
const UI=preload("res://scripts/features/lights/vitality_ui.gd")
const TITLES=["The pour bar","Market checkout","Harbor dispatch","Keys at the inn","Signal studio"]
const BRIEF=[
 ["Hold Pour to fill the cup.","Release inside the mint band."],
 ["Drag each item across the scanner.","Drop it in the right bag."],
 ["Trace a route to the flag.","Avoid roadworks. Use the fewest blocks."],
 ["Swipe each dial to set the room.","Match the guest's floor and door."],
 ["Tap a tile to turn it clockwise.","Light the path from IN to OUT."]]
const STOCK=["Yogurt","Bread","Ice cream","Rice","Milk","Honey"]
const TICKETS=["Espresso","Flat white","Latte"]
const ROUTES=[
 [8,3,[[5,6],[2,3],[9,10]]],
 [0,11,[[0,4],[5,6],[7,11]]],
 [9,2,[[5,9],[1,2],[6,10]]],
 [7,4,[[5,6],[9,10],[2,6]]],
 [3,8,[[2,3],[6,10],[4,5]]],
 [11,0,[[7,11],[5,9],[0,4]]]]
const CIRCUITS=[[0,1,5,6,2,3],[4,0,1,5,6,10,11,7],[8,4,5,1,2,6,7,11],[0,4,8,9,5,6,7],[4,5,9,10,6,2,3],[8,9,5,1,2,6,10,11]]
const DELTA=[-4,1,4,-1]
const ACTION=Rect2(698,344,254,64)
const RETURN=Rect2(484,337,363,66)
const EXIT=Rect2(858,15,122,45)
const STAY=Rect2(237,250,250,62)
const QUIT=Rect2(506,250,250,62)
const ITEM=Vector2(133,238)
const BEAM=318
var scene=preload("res://scripts/features/lights/workday_stage.gd").new()
var mode="lobby"
var job=""
var kind=0
var paid=false
var variant=0
var stage=0
var day=0
var shift=0
var stars=[]
var team=false
var assisted=false
var first=true
var feedback=""
var receipt={}
var progress=0
var held=false
var pos=Vector2.ZERO
var fill=0.
var target=0.
var product=0
var scanned=false
var roads=[]
var car=0
var dest=0
var trail=[]
var par=0
var room=[]
var goal=[]
var wheel=-1
var previous=0
var circuit=[]
var tiles=[]
var live=[]
var taps=0

func cancel_pointer():
 if job=="cashier":
  pos=ITEM
  scanned=false
 if job=="hotel" and held:room[wheel]=previous
 held=false

func back():
 match mode:
  "play":
   cancel_pointer()
   mode="leave"
  "leave":mode="play"
  "done":mode="lobby"
  _:return false
 return true

func lobby_input(h,v,p):
 if UI.LEFT.has_point(p):begin(h,v.key,false)
 elif UI.RIGHT.has_point(p):
  if Work.hired(h.s,v.key):begin(h,v.key,true)
  else:v.tab=1

func lobby(h,v):
 var k=v.key
 var index=Work.KEYS.find(k)
 var hired=Work.hired(h.s,k)
 var coworker=Work.PEOPLE[k][1]
 var trust=Work.read(h.s,k).team
 h.box(270,139,696,180,UI.BLUE,17)
 h.dot(369,203,49,UI.MINT)
 h.face(coworker,369,203,94)
 h.text(h.sim.PEOPLE[coworker],369,271,21,UI.CREAM,174)
 h.text("Trust %d"%trust,369,298,17,UI.GOLD)
 h.text(TITLES[index],706,171,24,UI.GOLD,467)
 for i in 2:h.text(BRIEF[index][i],706,214+29*i,19,UI.CREAM,475)
 var hint="One free retry from your teammate" if trust>=50 else "Get a free retry at 50 teammate trust."
 h.text(hint,706,289,16,UI.MINT,470)
 var limit=h.sim.careers.blocked()
 var msg="Practice for free or work a 3-hour shift  ·  18 energy  ·  %d / 2 shifts today"%h.s.shift
 if not hired:msg="Try the job for free. Join the team before working a paid shift."
 elif limit!="":msg=limit
 h.text(msg,618,344,17,UI.BLUE,686)
 UI.button(h,UI.LEFT,"Practice  ·  No pay",UI.MINT)
 var label="Start shift  ·  $%d to $%d"%[h.sim.careers.base(k),h.sim.careers.base(k)+9]
 UI.button(h,UI.RIGHT,label if hired else "Meet the team",UI.GOLD if not hired or limit=="" else "dfdfd4")

func begin(h,k,wages):
 if mode!="lobby" or k not in Work.KEYS:return false
 if wages:
  if not Work.hired(h.s,k):return false
  var blocked=h.sim.careers.blocked()
  if blocked!="":
   h.toast(blocked)
   return false
 job=k
 kind=Work.KEYS.find(k)
 day=int(h.s.day)
 shift=int(h.s.shift)
 variant=(day-1+shift*3)%6
 stage=0
 stars=[]
 paid=wages
 team=Work.read(h.s,k).get("team",0)>=50
 assisted=false
 receipt={}
 progress=0
 mode="play"
 prepare()
 return true

func prepare():
 first=true
 feedback=""
 held=false
 wheel=-1
 var n=(variant+stage)%6
 match job:
  "barista":
   fill=0.
   target=[80,130,180][stage]+10*(variant%3)
  "cashier":
   scanned=false
   pos=ITEM
   product=n
  "taxi":
   var route=ROUTES[n]
   roads=route[2]
   car=route[0]
   dest=route[1]
   par=shortest()
   trail=[car]
  "hotel":
   goal=[1+(variant+stage*3)%5,1+(variant*3+stage*2+1)%6]
   room=[1+goal[0]%5,1+(goal[1]+stage)%6]
  "developer":
   circuit=CIRCUITS[n]
   taps=0
   par=0
   tiles=[]
   tiles.resize(12)
   tiles.fill(0)
   for i in circuit.size():
    var cell=circuit[i]
    var prev=3 if not i else DELTA.find(circuit[i-1]-cell)
    var next=1 if i==circuit.size()-1 else DELTA.find(circuit[i+1]-cell)
    var mask=(1<<prev)|(1<<next)
    var steps=(i*3+stage+variant+1)%4
    var turns=steps%2 if mask in [5,10] else steps
    par+=turns
    for j in posmod(-turns,4):mask=turn(mask)
    tiles[cell]=mask
   power()

func tick(dt):
 if mode=="play" and held and job=="barista":
  fill=minf(230.,fill+dt*(70.+stage*16.))

func miss(note):
 if team and not assisted:
  assisted=true
  feedback="Teammate saved it! "+note
 else:
  first=false
  feedback=note

func complete(h):
 if mode!="play" or stage>=3:return
 stars.append(first)
 stage+=1
 if stage<3:
  prepare()
  return
 mode="done"
 held=false
 if not paid:return
 var sim=h.sim
 if day!=h.s.day or shift!=h.s.shift:return
 var old=int(Work.read(h.s,job).get("score",0))
 receipt=sim.careers.finish(sim,job,stars.count(true),3,record)
 if not receipt.is_empty():progress=int(Work.read(h.s,job).score)-old

func record(sim,pay):
 var teammate=Work.PEOPLE[job][1]
 if assisted:sim.reward(teammate,1)
 var note=TITLES[kind]+"  ·  %d / 3  ·  Earned $%d."%[pay.correct,pay.wage]
 if assisted:note+=" "+sim.PEOPLE[teammate]+" helped out."
 Work.Body.log_entry(sim,note)

func bag(i):return Rect2(442,109+139*i,183,117)
func dial(i):return Rect2(116+225*i,133,189,211)
func node(i):return Vector2(122+139*(int(i)%4),141+96*(int(i)/4))

func neighbor(cell,next):
 if next<0 or next>=12 or abs(cell%4-next%4)+abs(cell/4-next/4)!=1:return false
 return [cell,next] not in roads and [next,cell] not in roads

func shortest():
 var seen={car:0}
 var queue=[car]
 while not queue.is_empty():
  var cell=queue.pop_front()
  if cell==dest:return seen[cell]
  for step in DELTA:
   var next=cell+step
   if not seen.has(next) and neighbor(cell,next):
    queue.append(next)
    seen[next]=seen[cell]+1
 return -1

static func turn(bits):
 return ((bits<<1)&15)|(bits>>3)

func power():
 live=[]
 var last=circuit[0]
 if not (tiles[last]&8):return
 live.append(last)
 for i in range(1,circuit.size()):
  var next=circuit[i]
  var d=DELTA.find(next-last)
  if not (tiles[last]&(1<<d)) or not (tiles[next]&(1<<((d+2)%4))):return
  live.append(next)
  last=next

func input(h,event,p):
 if mode=="lobby":return
 if event=="cancel":
  cancel_pointer()
  return
 if mode=="done":
  if event=="down" and RETURN.has_point(p):mode="lobby"
  return
 if mode=="leave":
  if event=="down":
   if STAY.has_point(p):mode="play"
   elif QUIT.has_point(p):mode="lobby"
  return
 if event=="down" and EXIT.has_point(p):
  back()
  return
 match job:
  "barista":
   if event=="down" and ACTION.has_point(p):held=true
   if event=="up" and held:
    held=false
    if absf(fill-target)<=13.:complete(h)
    elif fill>target:
     miss("Try a fresh cup.")
     fill=0.
    else:feedback="Hold again to top up."
  "cashier":
   if event=="down":
    held=p.distance_to(ITEM)<76
    if held:pos=p
   if held and event in ["move","up"]:
    var point=p.clamp(Vector2(77,132),Vector2(625,359))
    if not scanned and pos.x<BEAM and point.x>=BEAM:
     var at=pos.lerp(point,(BEAM-pos.x)/(point.x-pos.x))
     scanned=absf(at.y-237.)<=55.
    pos=point
    if event=="up":
     held=false
     if scanned and bag(product%2).has_point(p):
      complete(h)
      return
     if bag(1-product%2).has_point(p):miss("Try the other bag.")
     elif bag(product%2).has_point(p):miss("Cross the light first.")
     else:feedback="Drag all the way to a bag."
     pos=ITEM
     scanned=false
  "taxi":
   if event=="down":held=true
   if held and event in ["down","move","up"]:
    if event=="up":held=false
    for i in 12:
     if i==car or p.distance_to(node(i))>42 or not neighbor(car,i):continue
     if trail.size()>1 and trail[-2]==i:trail.pop_back()
     else:trail.append(i)
     car=i
     if car==dest:
      if trail.size()-1>par:miss("Longer trip.")
      complete(h)
     break
  "hotel":
   if event=="down":
    if ACTION.has_point(p):
     if room==goal:complete(h)
     else:miss("Check both dials.")
     return
    for i in 2:
     if dial(i).has_point(p):
      wheel=i
      held=true
      previous=room[i]
      pos=p
   if held and event in ["move","up"]:
    var delta=roundi((pos.y-p.y)/53.)
    if event=="up":
     if pos.distance_to(p)<12:delta=-1 if p.y<dial(wheel).get_center().y else 1
     held=false
    room[wheel]=1+posmod(previous-1+delta,5+wheel)
  "developer":
   if event!="down":return
   for i in circuit:
    if p.distance_to(node(i))>44:continue
    taps+=1
    tiles[i]=turn(tiles[i])
    power()
    if live.size()==circuit.size() and tiles[circuit[-1]]&2:
     if taps>par+1:miss("Extra turns.")
     complete(h)
    return

func draw(h):
 Art.draw(h,self)

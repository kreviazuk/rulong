extends SceneTree
var g
var f
const C="screen/estate/"
var errors=0
var checks=0
var taps=0
var visual=false
var slot=""

func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page)
 errors+=1
 if errors>=6:quit(1)
func draw_frame():
 g._process(.05)
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func touch(p,pressed):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.position=p
 e.pressed=pressed
 g._input(e)
func tap(cmd):
 await draw_frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd+" "+str(box[0])+" in "+str(g.view)+" hit "+g.get_hit(p))
  touch(p,true)
  touch(p,false)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 2:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/estate_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
const Book=preload("res://scripts/features/estate_book.gd")
var all=false
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 all="--all" in opts
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g._process(.033)
 f=g.venues.estate
 tests()
 await tour()
 print("Estate tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func copy(data):return JSON.parse_string(JSON.stringify(data))
func tests():
 var sim=g.Life.new(false)
 var s=sim.s
 var before=s.duplicate(true)
 check(not Book.unlock(sim,49) and s==before,"below threshold")
 check(not Book.furnish(sim,0,1) and not Book.repaint(sim) and not Book.garden(sim,1,"sow",2),"locked home and garden")
 check(not Book.adopt(sim,0) and not Book.sleep(sim) and not Book.care(sim,0),"locked villa")
 check(not Book.hire(sim) and Book.serve(sim,0)==0 and not Book.dig(sim,0) and s==before,"locked island and restaurant")
 for idx in 7:
  var goal=Book.GOALS[idx]
  check(not Book.unlock(sim,goal-1) and not Book.owned(s,idx),"threshold before "+str(goal))
  check(Book.unlock(sim,goal) and Book.owned(s,idx),"unlock "+str(goal))
  check(not Book.unlock(sim,0) and Book.owned(s,idx),"keep deed "+str(goal))
  check(Book.valid(copy(Book.read(s)),s.day),"deed persists")
 for group in Book.ROOMS:
  for item in group:check(s.extensions.decor.owned.has(item),"gift "+item)
 for i in 3:
  for j in 3:
   check(Book.furnish(sim,i,j) and Book.furnishing(s,i)==Book.ROOMS[i][j],"place "+str(i)+"-"+str(j))
   check(Book.valid(copy(Book.read(s)),s.day),"valid furniture")
  check(Book.repaint(sim),"repaint")
 for i in 3:
  check(Book.garden(sim,i,"sow",i) and not Book.garden(sim,i,"sow",0),"seed")
  check(Book.garden(sim,i,"water") and not Book.garden(sim,i,"water"),"water")
  check(not Book.garden(sim,i,"pick"),"too early")
  check(Book.valid(copy(Book.read(s)),s.day),"valid sow")
 var cash=s.cash
 check(Book.sleep(sim) and s.day==2 and s.cash==cash,"villa free rest")
 for i in 3:
  check(Book.phase(s,i)==3 and Book.garden(sim,i,"pick") and not Book.garden(sim,i,"pick"),"pick once")
 check(Book.basket(s)==3 and Book.garden(sim,0,"sell") and Book.basket(s)==2 and s.cash==cash+5,"sell produce")
 check(Book.adopt(sim,0) and not Book.adopt(sim,1),"one puppy")
 check(Book.hire(sim) and not Book.hire(sim) and s.cash==cash+5-60,"payment once")
 for i in 3:
  var need=Book.needs(s)
  check(not Book.care(sim,(need+1)%3) and Book.care(sim,need) and not Book.care(sim,need),"pet care once daily")
  for j in 4:
   var food=Book.request(s)[2]
   var old=s.cash
   var price=24 if i==0 and j<2 else 18
   check(Book.serve(sim,(food+1)%3)==0,"wrong meal")
   check(Book.serve(sim,food)==price and s.cash==old+price,"restaurant earnings")
  check(Book.serve(sim,0)==0,"daily limit")
  for j in 3:
   var target=Book.clue(s)[2]
   check(not Book.dig(sim,(target+1)%3) and Book.dig(sim,target),"dig")
  check(not Book.dig(sim,Book.clue(s)[2]),"island daily limit")
  check(sim.valid(copy(s)) and Book.valid(copy(Book.read(s)),s.day),"simulation round trip")
  Book.sleep(sim)
 s.time=1438.
 check(not Book.garden(sim,0,"sow",0) and Book.serve(sim,0)==0 and not Book.care(sim,Book.needs(s)) and not Book.dig(sim,Book.clue(s)[2]),"no late exploits")
 for bad in [null,[],{"deed":100.5},{"deed":101},{"deed":50,"items":[0,1,-1]},{"deed":50,"theme":3},{"deed":50,"plots":{"0":{"crop":1,"watered":0}}},{"deed":100,"plots":{"7":{}}},{"deed":100,"plots":{"1":{"crop":3,"watered":1}}},{"deed":100,"plots":{"1":{"crop":1,"watered":56}}},{"deed":100,"basket":1},{"deed":300,"pet":9},{"deed":300,"care":12},{"deed":500,"staff":"yes"},{"deed":500,"orders":4},{"deed":500,"sales":27},{"deed":1000,"beach_day":1,"finds":1,"shells":1},{"deed":5000,"shells":5}]:
  check(not Book.valid(bad,4),"malformed data "+str(bad))
func tour():
 g.display("phone")
 var before=g.s.duplicate(true)
 f.open(g)
 check(f.tier()==0 and g.page==f.PAGE,"view legacy")
 await snap("locked")
 await tap(C+"place:3")
 await snap("preview")
 g.activate(C+"dish:0")
 g.activate(C+"hire")
 check(g.s==before,"preview read only")
 await tap("back")
 await tap("back")
 check(g.page=="phone" and not f.stage,"return")
 var known=g.sim.extension_state("learning").get_or_add("known",{})
 for i in 5000:known[str(i)]=1
 f.open(g)
 check(f.tier()==7 and f.total==5000,"all unlocked")
 await snap("map")
 await tap(C+"hide")
 await tap(C+"show")
 await tap(C+"place:0")
 await tap(C+"slot:1")
 await tap(C+"item:2")
 await tap(C+"theme")
 check(Book.furnishing(g.s,1)=="piano" and Book.theme(g.s)==1,"piano")
 await snap("home")
 await tap("back")
 await tap(C+"place:1")
 await tap(C+"sow:0")
 await tap(C+"water")
 if all:
  for j in [1,2]:
   await tap(C+"slot:"+str(j))
   await tap(C+"sow:"+str(j))
   await tap(C+"water")
 await tap(C+"place:2")
 await tap(C+"adopt:0")
 await tap(C+"care:0")
 await snap("puppy")
 await tap(C+"sleep")
 await tap("back")
 check(g.s.day==1 and f.index==2,"cancel rest")
 await tap(C+"sleep")
 await tap(C+"confirm")
 check(g.s.day==2 and Book.phase(g.s,0)==3,"sleep grows food")
 await tap("back")
 await tap(C+"place:1")
 await snap("garden")
 await tap(C+"pick")
 check(Book.basket(g.s)==1,"picked")
 await tap("back")
 await tap(C+"place:3")
 await tap(C+"hire")
 await tap(C+"confirm")
 await snap("diner")
 var pick=Book.request(g.s)[2]
 await tap(C+"dish:"+str((pick+1)%3))
 check(Book.served(g.s)==0,"wrong")
 await tap(C+"dish:"+str(pick))
 check(Book.served(g.s)==1 and Book.basket(g.s)==0,"served fresh")
 g.activate(C+"dish:"+str(Book.request(g.s)[2]))
 check(Book.served(g.s)==1,"no duplicate")
 await tap(C+"next")
 await tap("back")
 if all:
  for i in [4,5]:
   await tap(C+"place:"+str(i))
   await snap("trip"+str(i))
   await tap("back")
 await tap(C+"place:6")
 await snap("island")
 for i in 3:
  await tap(C+"dig:"+str(Book.clue(g.s)[2]))
  await tap(C+"next")
 check(Book.shells(g.s)==3,"collected")
 await snap("shells")
 await tap("back")
 await tap("back")
 check(g.page=="phone" and not f.stage and g.sim.valid(copy(g.s)),"round trip")
 if all:
  g.venues.learning.open(g)
  await tap("screen/learning/estate")
  check(g.page==f.PAGE and f.origin=="screen/learning","from learning")
  for i in [4,5]:
   await tap(C+"place:"+str(i))
   await tap(C+"depart")
   check(g.page=="screen/journey" and g.venues.journey.selected==i+4 and g.venues.journey.mode=="walk","enter district")
   g.back()
   g.back()
   await draw_frame()
   check(g.page==f.PAGE and f.stage!=null and f.index==i,"reopen port")
   await tap("back")
  await tap("back")
  check(g.page=="screen/learning" and g.venues.learning.mode=="hub","back to learning")
  await tap("back")
  check(g.page=="phone","back to phone")


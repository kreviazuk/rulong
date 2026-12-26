extends SceneTree
# The games are driven exclusively through the same stage as the shop and
# the apartment. In addition to scoring, cover interruption between taps.
const Life=preload("res://scripts/life.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Festival=preload("res://scripts/features/festival/festival.gd")
const Book=Festival.Catalog
const Tide=Book.GAMES.tide
const Auction=Book.GAMES.auction
var checks=0
var failures=0
var host=Festival.new()
var h=host.stage

func check(ok,label):
 checks+=1
 if not ok:
  printerr("FAIL ",label)
  failures+=1
 return ok

func start(sim,id):
 host.reset()
 host.sim=sim
 host.settled=false
 host.id=id
 h.persist=host.commit_round
 h.begin(Book.GAMES[id],Book.read(sim.s,id).data)

func tap(p):
 h.event("down",p)
 h.event("up",p)

func solo():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func schema():
 var sim=solo()
 var s=sim.s
 var before=s.duplicate(true)
 var family=Life.new(false)
 family.choose_start("family")
 check(Book.valid(s) and Book.valid(family.s) and Book.valid({}),"old save")
 check(Book.TICKETS.keys()==Book.GAMES.keys() and Book.GAMES.size()==10,"ten distinct games")
 for key in Book.GAMES:
  start(sim,key)
  check(Book.GAMES[key].valid(h.data) and sim.s==before,"read only while browsing "+key)
  for bad in ["",null,true,{},-1,{"best":1,"data":{},"rounds":0},{"best":0,"data":[],"rounds":0},{"rounds":1,"best":1,"data":{"wrong":-1}}]:
   var copy=s.duplicate(true)
   copy.extensions.festival={key:bad}
   check(not Book.valid(copy) and not sim.valid(copy),"reject bad "+key)
  h.finish(42,"once")
  h.finish(92,"twice")
  h.save()
  check(Book.read(s,key).best==42 and Book.read(s,key).rounds==1,"one award")
  start(sim,key)
  h.finish(5,"again")
  check(Book.read(s,key).best==42 and Book.read(s,key).rounds==2,"retain best")
  check(sim.valid(JSON.parse_string(JSON.stringify(s))),"JSON round trip "+key)
  before=s.duplicate(true)
 family.s.extensions.festival=s.extensions.festival
 check(not family.valid(family.s),"no crossover into family slot")
 for malformed in ["",true,null,{"oops":{}},{"golf":{"data":{},"best":0,"rounds":1.1}}]:
  s.extensions.festival=malformed
  check(not Book.valid(s),"bad registry")
 var d={"counts":[3,0,1,0,0,0,0,0],"food":1,"meals":3,"x":300,"y":350,"theme":2}
 check(Tide.valid(d),"aquarium")
 for k in d:
  var bad=d.duplicate(true)
  bad[k]=-1
  check(not Tide.valid(bad),"bad tank "+k)
 d.food=2
 check(not Tide.valid(d),"no free food")
 var warehouse={"cash":5,"stock":[1,0,0,0,0,0,0,0,0,0,0,0],"catalog":1,"won":2,
  "lot":{"ids":[1,2,7,5,11],"mask":3,"price":80,"site":1}}
 check(Auction.valid(warehouse),"warehouse")
 for k in warehouse.lot:
  var bad=warehouse.duplicate(true)
  bad.lot[k]=null
  check(not Auction.valid(bad),"bad lot "+k)
 warehouse.stock[10]=1
 check(not Auction.valid(warehouse),"no uncollected stock")

func shore(sim):
 for n in 3:
  start(sim,"tide")
  var beach=h.game
  for i in 8:
   var spot=beach.spots.filter(func(s):return s.id==i and not s.open)[0]
   tap(spot.pos)
   check(beach.aimed==i and beach.selected>=0,"pick spot")
   if n!=0:
    for t in 75:
     if absf(beach.pointer()-.5)<.04:break
     h.step(.016)
   tap(Vector2(882,332))
   tap(spot.pos)
   check(beach.selected<0 and beach.turns==7-i and h.data.counts[i]==n,"one catch or miss")
  check(h.done and ((h.score>0)==(n>0)) and sim.valid(sim.s),"end tide")
 start(sim,"tide")
 var old=h.game.decor
 tap(Vector2(872,64))
 h.event("down",old)
 h.event("move",Vector2(1200,12))
 h.event("cancel",Vector2.ZERO)
 check(h.game.decor==old and h.data.x==old.x,"cancel furniture drag")
 tap(Vector2(851,223))
 check(h.data.theme==1,"switch theme")
 for j in 3:
  tap(Vector2(890,303))
  tap(Vector2(890,303))
  for i in 32:h.step(.05)
 check(h.data.food==13 and h.data.meals==3,"feed cooldown, golden offspring")
 var row=Book.read(sim.s,"tide")
 check(row.rounds==3 and row.data.meals==3 and row.data.theme==1,"stored aquarium")
 h.data.counts[0]=100
 check(row.data.counts[0]==2,"detached active round")

func auctions(sim):
 for j in 30:
  start(sim,"auction")
  if j%3==0:
   tap(Vector2(873,395))
   check(h.done and h.score==0,"work for new tickets")
   continue
  var a=h.game
  var old_cash=h.data.cash
  tap(a.BOXES[1])
  tap(a.BOXES[2])
  check(a.seen==1,"only one free look")
  for k in 40:
   if a.mode=="open":break
   var cost=a.offer+(20 if a.lead>=0 else 0)
   if cost>h.data.cash:break
   tap(Vector2(851,249))
   tap(Vector2(856,395))
   check(a.tick_bid>0 and not h.done,"cannot back out while bidding")
   for t in 18:h.step(.05)
  if a.mode=="bid":
   tap(Vector2(851,249))
   check(a.tick_bid==0 and h.data.cash==old_cash,"no overdraft")
   tap(Vector2(856,395))
   continue
  check(h.data.cash==old_cash-a.offer and a.mode=="open","one charge")
  var total=a.total()
  for i in 5:
   tap(a.BOXES[i])
   tap(a.BOXES[i])
   start(sim,"auction")
   check(h.data.lot.mask==(1<<(i+1))-1 and a.ids==h.game.ids and h.data.cash==old_cash-a.offer,"resume sealed lot")
   if i<4:
    tap(Vector2(861,245))
    check(not h.done,"finish opening first")
  var stock=h.data.stock.duplicate()
  if j%2==0:
   tap(Vector2(856,252))
   check(h.done and h.data.cash==old_cash-a.offer+total and not h.data.has("lot"),"sell once")
   continue
  tap(Vector2(856,352))
  for item in a.ids:stock[item]+=1
  check(h.done and h.data.stock==stock,"add all five items")
  start(sim,"auction")
  tap(Vector2(856,101))
  for i in 12:
   tap(Auction.Art.shelf(i).get_center())
   var prev=h.data.cash
   for k in int(stock[i])+1:tap(Vector2(855,288))
   check(h.data.stock[i]==0 and h.data.cash==prev+stock[i]*h.game.resale(h,i),"sell available only")
  check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid after trading")

func recovery():
 var slot="user://qa-festival-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var paths=[slot,slot+".bak",slot+".writing"]
 for path in paths:
  if not check(not FileAccess.file_exists(path),"unused temporary slot"):return
 var sim=Life.new(true,slot,true)
 check(sim.choose_start("solo"),"start temporary life")
 start(sim,"auction")
 h.game.caps=[0,0]
 tap(Vector2(855,235))
 for i in 19:h.step(.05)
 tap(h.game.BOXES[2])
 var price=h.game.offer
 var lot=h.game.ids.duplicate()
 sim=Life.new(true,slot)
 start(sim,"auction")
 if not check(h.game.mode=="open" and h.data.cash==500-price and h.data.lot.mask==4,"reload purchase"):return
 for i in 5:
  check(h.game.ids[i]==lot[i],"same merchandise")
  tap(h.game.BOXES[i])
 tap(Vector2(866,335))
 Legacy.Book.state(sim)
 sim.s.day=97
 check(sim.saved and Legacy.inherit_home(sim) and sim.valid(sim.s),"cross-generation")
 sim.save()
 var old=JSON.parse_string(FileAccess.get_file_as_string(slot))
 old.state.extensions.festival.auction.data.stock[3]=-2
 var file=FileAccess.open(slot,FileAccess.WRITE)
 file.store_string(JSON.stringify(old))
 file.close()
 sim=Life.new(true,slot)
 check(sim.fallback and sim.s.extensions.festival.auction.data.won==1 and sim.s.cash==500,"restore healthy backup")
 var dir=DirAccess.open("user://")
 for path in paths:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(3861)
 schema()
 var sim=solo()
 var before=sim.s.duplicate(true)
 shore(sim)
 auctions(sim)
 sim.s.extensions.erase(Book.KEY)
 check(sim.s==before,"no money, time, study or other changes")
 recovery()
 print("Festival book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

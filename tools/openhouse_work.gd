extends RefCounted

# Run through the same touch handlers as a player, including hold and drag.
static func at(t,p):
 return t.host.origin(t.g)+Vector2(0,50)+p

static func move(t,p):
 var e=InputEventScreenDrag.new()
 e.index=3
 e.position=at(t,p)
 t.g._input(e)

static func pour(t,w):
 var p=at(t,w.ACTION.get_center())
 t.touch_at(p,true)
 for i in 120:
  if w.fill>=w.target-18:break
  t.g._process(.04)
 if w.stage==1:await t.capture("shift_barista")
 for i in 20:
  if w.fill>=w.target-3:break
  t.g._process(.04)
 t.touch_at(p,false)

static func bag(t,w):
 t.touch_at(at(t,w.ITEM),true)
 move(t,Vector2(361,233))
 if w.stage==0:await t.capture("shift_cashier")
 t.touch_at(at(t,w.bag(w.product%2).get_center()),false)

static func drive(t,w):
 var start=w.car
 var route={}
 route[start]=[start]
 var q=[start]
 while not q.is_empty():
  var cell=q.pop_front()
  if cell==w.dest:break
  for i in 12:
   if not w.neighbor(cell,i) or route.has(i):continue
   route[i]=route[cell]+[i]
   q.append(i)
 if not t.check(route.has(w.dest),"reachable destination"):return
 var trip=route[w.dest]
 for i in range(1,trip.size()):
  var p=w.node(trip[i])
  t.click(p.x,p.y)
  if i==2 and w.stage==0:await t.capture("shift_taxi")

static func issue(t,w):
 for i in 2:
  var p=w.dial(i).get_center()
  var target=p+Vector2(0,53*(int(w.room[i])-w.goal[i]))
  if target==p:continue
  t.touch_at(at(t,p),true)
  move(t,target)
  t.touch_at(at(t,target),false)
 if w.stage==0:await t.capture("shift_hotel")
 t.click(825,375)

static func patch(t,w):
 var path=w.circuit
 var stage=w.stage
 for i in path.size():
  var cell=path[i]
  var prev=3 if not i else w.DELTA.find(path[i-1]-cell)
  var next=1 if i==path.size()-1 else w.DELTA.find(path[i+1]-cell)
  var mask=(1<<prev)|(1<<next)
  for j in 3:
   if w.tiles[cell]==mask:break
   var p=w.node(cell)
   t.click(p.x,p.y)
   if stage!=w.stage:return
  if i==2 and stage==1:await t.capture("shift_developer")

static func exercise(t) -> bool:
 var sim=t.g.sim
 if not await t.enter() or not await t.tap(t.C+"vitality"):return false
 if not sim.careers.hired("barista") and not sim.hire("barista"):return false
 t.click(891,34)
 var v=t.host.desk.game
 if not t.check(v.tab==4,"On Shift tab"):return false
 var w=v.on_duty
 for i in 5:
  t.click(122,108+73*i)
  if not t.check(v.key==v.Work.KEYS[i],"choose "+v.Work.KEYS[i]):return false
  if i==0:await t.capture("shift_jobs")
  var before=t.g.s.duplicate(true)
  var expected=sim.careers.base(v.key)+9
  t.click(798 if i==0 else 425,396)
  if not t.check(w.mode=="play" and w.paid==(i==0),"begin "+v.key):return false
  for n in 3:
   match w.job:
    "barista":await pour(t,w)
    "cashier":await bag(t,w)
    "taxi":await drive(t,w)
    "hotel":await issue(t,w)
    "developer":await patch(t,w)
   if not t.check(w.stage==n+1,"task "+v.key+" "+str(n)):return false
  if not t.check(w.mode=="done" and w.stars.count(true)==3,"three perfect tasks"):return false
  if i==0:
   await t.capture("shift_pay")
   if not t.check(w.receipt.get("wage",0)==expected and t.g.s.cash==before.cash+expected and t.g.s.shift==before.shift+1 and t.g.s.time==before.time+180,"real payroll"):return false
  elif not t.check(before==t.g.s and w.receipt.is_empty(),"no practice rewards"):return false
  t.click(670,374)
  if not t.check(w.mode=="lobby" and sim.valid(t.g.s),"back to jobs"):return false
 if not await t.tap(t.C+"back") or not await t.tap(t.C+"back"):return false
 t.g.back()
 return t.check(t.g.page==t.coast.PAGE and t.coast.mode=="walk","back on street")

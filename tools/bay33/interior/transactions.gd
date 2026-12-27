extends RefCounted

const Desk=preload("res://tools/bay33/interior/host.gd").PreviewDesk
const Life=preload("res://scripts/life.gd")
const Draft=Desk.Draft
const Plan=Draft.P
const Home=Draft.H

static func fixture(site):
 var h=Desk.new()
 h.sim=Life.new(false)
 h.sim.choose_start("solo")
 h.s=h.sim.s
 h.s.extensions.lights={"build":Plan.create(site),"hearth":Home.initial(h.s)}
 var l=h.s.extensions.lights
 l.build.owned=true
 l.build.clean=h.s.day
 l.hearth.actors.me=Home.new_actor("me",h.s.day,2,49)
 l.build=JSON.parse_string(JSON.stringify(l.build))
 l.hearth=JSON.parse_string(JSON.stringify(l.hearth))
 return h

static func run(check):
 for site in Plan.SITES.size():
  var house=fixture(site)
  var old=house.s.duplicate(true)
  var layout=Draft.new()
  check.call(layout.begin(house)=="" and layout.owned and layout.plan==old.extensions.lights.build,"load legacy lot "+str(site))
  check.call(layout.finish==Draft.DEFAULT and house.s==old,"optional finish on lot "+str(site))
 var h=fixture(0)
 var d=Draft.new()
 var l=h.s.extensions.lights
 var base=h.s.duplicate(true)
 d.begin(h)
 for i in [40,49,103,157]:
  check.call(d.place(-1,i,8,0)=="entry","landing "+str(i))
 for i in [45,46,47,48,50,51,52]:
  check.call(d.place(-1,i,8,0)=="yard","yard "+str(i))
 for i in [10,12,13,16,28,30,31,34]:
  check.call(d.place(-1,i,8,1)=="door","door swing "+str(i))
 check.call(d.place(6,15,3,0)=="path","do not seal off refrigerator")
 check.call(d.place(6,7,3,1)=="occupied","occupied destination")
 check.call(d.place(-1,162,1,0)=="bounds" and d.place(-1,23,1,4)=="bounds","bounds")
 check.call(Draft.snap(2,Vector2(3.51,4.96))==157 and Draft.snap(0,Vector2(-.7,1))==-1 and Draft.snap(0,Vector2.INF)==-1,"snap and outside")
 check.call(d.plan==l.build and not d.dirty and not d.can_undo(),"invalid proposals do not enter history")
 check.call(d.place(6,23,3,2)=="" and d.cost==0 and d.home.turns["23"]==2,"free move and orientation")
 check.call(d.paint(2,"walls",1)=="" and d.paint(2,"floors",2)=="" and d.cost==14,"basement palette")
 check.call(d.undo()=="" and d.cost==6 and d.redo()=="" and d.cost==14,"undo restores invoice")
 d.undo()
 check.call(d.paint(2,"floors",3)=="" and not d.can_redo(),"branch discards redo")
 check.call(h.s==base and h.writes==0,"draft isolated from held dictionaries")
 h.s.cash=0
 var poor=h.s.duplicate(true)
 check.call(d.commit(h)=="cash" and h.s==poor and d.dirty and h.writes==0,"insufficient funds")
 h.s.cash=base.cash
 l.build.wear[2]=1
 var changed=h.s.duplicate(true)
 check.call(d.commit(h)=="stale" and h.s==changed,"concurrent maintenance preserved")
 l.build.wear[2]=base.extensions.lights.build.wear[2]
 h.sim.source="blocked"
 check.call(d.commit(h)=="save" and h.s==base,"blocked save is read-only")
 h.sim.source="new"
 h.fail_save=true
 var old_dirty=h.sim.dirty
 var cells=l.build.cells
 var turns=l.hearth.turns
 check.call(d.commit(h)=="save" and h.s==base and h.sim.dirty==old_dirty and h.writes==0,"simulate rejected write")
 check.call(is_same(cells,l.build.cells) and is_same(turns,l.hearth.turns) and d.dirty,"preserve held views and retry")
 h.fail_save=false
 check.call(d.commit(h)=="" and h.s.cash==base.cash-14 and h.writes==1,"single retry")
 var paid=h.s.duplicate(true)
 check.call(d.commit(h)=="empty" and h.s==paid and h.writes==1,"repeat settlement")
 var decoded=JSON.parse_string(h.saved_json) if h.saved_json!="" else null
 check.call(Desk.valid(h.sim,decoded) and decoded.extensions.lights[Draft.KEY].floors[2]==3 and decoded.extensions.lights[Draft.KEY].walls[2]==1,"JSON finish and legacy data")
 for bad in [null,[],{"walls":[1,2,3]}, {"walls":[1,2,3],"floors":[0,0,4]}, {"walls":[1,2,3],"floors":[0,0,.5]}, {"walls":[1,2,3],"floors":[0,0,1],"x":0}]:
  l[Draft.KEY]=bad
  var corrupt=h.s.duplicate(true)
  check.call(not Draft.valid(bad,h.s) and d.begin(h)=="invalid" and d.commit(h)=="invalid" and h.s==corrupt,"reject malformed finish "+str(bad))
 h=fixture(0)
 l=h.s.extensions.lights
 l.hearth.actors.me.queue=[[6,"3",""]]
 l.hearth.actors.me.cell=23
 l.hearth.locks["1"]="me"
 l.hearth.quality["1"]=2
 d.begin(h)
 check.call(d.place(6,33,3,0)=="busy" and d.place(-1,23,8,0)=="busy","protect queued stove and occupied floor")
 check.call(d.place(1,1,0,0)=="locked","assigned bed")
 check.call(d.place(1,74,1,3)=="" and d.cost==0 and d.home.locks.get("74")=="me" and d.home.quality.get("74")==2,"carry bed assignment and quality upstairs")
 check.call(d.commit(h)=="" and l.hearth.actors.me.queue==[[6,"3",""]] and not l.has(Draft.KEY),"legacy-only edit keeps queue and omits default surfaces")

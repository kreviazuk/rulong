extends RefCounted

const Yard=preload("res://scripts/features/bay32/villa/rules/yard.gd")
const Plan=Yard.P
const Life=preload("res://scripts/life.gd")

class Store:
 extends "res://scripts/features/lights/desk.gd"
 var writes=0
 var available=true
 func save():
  writes+=1
  return available

static func run(check):
 var h=Store.new()
 h.sim=Life.new(false)
 h.sim.choose_start("solo")
 h.s=h.sim.s
 var s=h.s
 var yard=Yard.new()
 var before=s.duplicate(true)
 check.call(not yard.read(s).owned and yard.place(h,47,17)=="preview","no deed or house")
 check.call(yard.style(h,1)=="preview" and s==before and h.writes==0,"no initialization on preview")
 var lights=h.sim.extension_state("lights")
 for site in Plan.SITES.size():
  lights.build=Plan.create(site)
  check.call(yard.place(h,47,17)=="preview" and yard.read(s).plan==lights.build,"unowned draft %d"%site)
  lights.build.owned=true
  lights.build.clean=s.day
  var copy=JSON.parse_string(JSON.stringify(s))
  var view=yard.read(copy)
  check.call(yard.check(copy,47,17)=="","legacy grass remains editable %d"%site)
  check.call(h.sim.valid(copy) and view.plan==copy.extensions.lights.build and view.owned,"deed %d"%site)
  check.call((view.pool>=0)==(site in [0,2,5,7]),"pool from real layout %d"%site)
  check.call(view.garage>=108 and view.car>=108 and view.garden>=0,"three floors %d"%site)
  view.plan.cells[0][1]=0
  check.call(copy==JSON.parse_string(JSON.stringify(s)),"snapshot independent %d"%site)
 lights.build=Plan.create(0)
 var plan=lights.build
 plan.owned=true
 plan.clean=s.day
 var cells=plan.cells
 cells[43][1]=0
 check.call(yard.read(s).pool<0 and yard.cost(20)<0,"removed pool cannot be resold")
 cells[133]=[5,20,2,1]
 cells[134][3]=1
 cells[142][2]=1
 lights.hearth=Yard.Hearth.initial(s)
 var home=lights.hearth
 home.locks["133"]="p20"
 check.call(yard.read(s).pool<0 and yard.read(s,"p20").pool==133,"moved pool behind personal door")
 home.locks.clear()
 for row in cells:
  if row[0]==6:row[0]=1
  if row[1]==23:row[1]=0
 check.call(yard.read(s).garage<0 and yard.read(s).car<0,"garage and cars removed")
 home.turns["55"]=2
 home.quality["55"]=2
 plan.wear[2]=1
 before=s.duplicate(true)
 for cell in [-1,0,40,46,49,50,54,162,47.25]:
  check.call(yard.place(h,cell,17)!="","reject unsafe tile "+str(cell))
 for item in [-1,0,1,20,23,17.5,33,99]:
  check.call(yard.place(h,47,item)!="","reject unknown or owned item "+str(item))
 cells[47][2]=2
 check.call(yard.place(h,47,17)!="","do not cover a door")
 cells[47][2]=0
 # A small end garden with a single approach from 47.
 cells[45][2]=1
 cells[46][2]=1
 cells[46][1]=0
 check.call(yard.place(h,47,17)=="blocked","preserve the last path to empty lawn")
 cells[45][2]=0
 cells[46][2]=0
 cells[46][1]=22
 home.actors.me=Yard.Hearth.new_actor("me",s.day,2,47)
 check.call(yard.place(h,47,17)!="","preserve standing place")
 home.actors.me.cell=49
 home.actors.me.queue=[[47,"0",""]]
 check.call(yard.place(h,47,17)!="","preserve queued destination")
 home.actors.clear()
 var cash=s.cash
 s.cash=0
 check.call(yard.place(h,47,17)=="cash","no negative balance")
 s.cash=cash
 check.call(s==before and h.writes==0,"rejections are read-only")
 h.available=false
 h.sim.dirty=false
 check.call(yard.style(h,2)=="save" and s==before,"palette rollback")
 check.call(yard.place(h,47,24)=="save" and s==before and not h.sim.dirty,"material rollback")
 check.call(not yard.can_undo(s) and h.writes==2,"failed actions have no undo record")
 h.available=true
 for item in [17,18,21,24,8]:
  check.call(yard.place(h,47,item)=="" and cells[47][1]==item and s.cash==cash-yard.cost(item),"pay once "+str(item))
  var installed=s.duplicate(true)
  check.call(yard.place(h,47,item)!="" and s==installed,"repeat protection")
  check.call(h.sim.valid(JSON.parse_string(JSON.stringify(s))),"save format retained")
  h.available=false
  check.call(yard.undo(h)=="save" and s==installed and yard.can_undo(s),"refund rollback")
  h.available=true
  check.call(yard.undo(h)=="" and s==before and is_same(cells,plan.cells),"undo in place")
  check.call(yard.undo(h)!="" and s==before,"no double refund")
 check.call(yard.style(h,2)=="" and home.theme==2 and plan.style==0,"style does not relocate")
 check.call(yard.undo(h)=="" and s==before,"restore original palette")
 check.call(yard.place(h,47,17)=="","one final placement")
 s.time+=1
 check.call(not yard.can_undo(s) and yard.undo(h)!="" and s.time==before.time+1,"no stale refund")

static func actions(check):
 var h=Store.new()
 h.sim=Life.new(false)
 h.sim.choose_start("solo")
 h.s=h.sim.s
 var s=h.s
 var job=preload("res://scripts/features/bay32/villa/feedback/life.gd").new()
 var lights=h.sim.extension_state("lights")
 lights.build=Plan.create(0)
 var plan=lights.build
 check.call(job.perform(h,"me","sow")!="","no guest action")
 plan.owned=true
 plan.clean=s.day
 plan.cells[43][1]=0
 check.call(job.perform(h,"me","20")==job.LOCKED,"no invisible pool")
 plan.cells[43][1]=20
 for row in plan.cells:
  if row[0]==6:row[0]=1
 check.call(job.perform(h,"me","23")==job.LOCKED,"car without garage")
 plan.cells[109][0]=6
 var before=s.duplicate(true)
 check.call(job.perform(h,"p20","20")!="" and s==before,"do not invent a family")
 check.call(job.perform(h,"me","water")!="" and s==before,"no water before sowing")
 s.time=1435
 check.call(job.perform(h,"me","20")!="" and s.time==1435,"no wrapping past midnight")
 s.time=before.time
 h.available=false
 h.sim.dirty=false
 for op in ["sow","18","20","23"]:
  check.call(job.perform(h,"me",op)==job.SAVE_FAILED,"save failure "+op)
  check.call(is_same(h.sim.s,s) and is_same(lights.build,plan) and s==before and not h.sim.dirty,"action rollback "+op)
 h.available=true
 check.call(job.perform(h,"me","sow",1)=="" and lights.hearth.crop==1,"plant tomatoes")
 check.call(job.perform(h,"me","water")=="" and lights.hearth.water==s.day,"water tomatoes")
 var watered=s.duplicate(true)
 for op in ["water","sow","pick","sell"]:
  check.call(job.perform(h,"me",op)!="" and s==watered,"no repeat or early harvest "+op)
 check.call(job.perform(h,"me","18")=="" and plan.water==s.day,"tree uses original calendar")
 check.call(job.perform(h,"me","18")!="" and plan.harvest==0,"no repeated fruit reward")
 check.call(h.sim.sleep_at(4) and job.perform(h,"me","sell")!="","tomatoes still growing")
 var meals=s.meals
 check.call(job.perform(h,"me","18")=="" and s.meals==meals+1 and plan.harvest==plan.water,"one fruit")
 var cash=s.cash
 check.call(h.sim.sleep_at(4) and job.perform(h,"me","sell")=="" and s.cash==cash+24,"one sale")
 check.call(job.perform(h,"me","sell")!="" and s.cash==cash+24,"no double sale")
 var actor=lights.hearth.actors.me
 actor.queue=[[1,"1",""]]
 before=s.duplicate(true)
 check.call(job.perform(h,"me","20")==job.BUSY and s==before,"preserve pending indoor task")
 actor.queue.clear()
 check.call(h.sim.valid(JSON.parse_string(JSON.stringify(s))),"life actions reload")

# Exercise the actual Desk.save -> Life.save failure branch. The absent,
# unique parent directory prevents FileAccess from creating any files.
static func unavailable_slot(check):
 var path="user://villa-missing-%d-%d/save.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path.get_base_dir())):
  check.call(false,"expected a fresh slot name")
  return
 var h=preload("res://scripts/features/lights/desk.gd").new()
 h.sim=Life.new(false,path)
 h.sim.choose_start("solo")
 h.s=h.sim.s
 var lights=h.sim.extension_state("lights")
 lights.build=Plan.create(0)
 lights.build.owned=true
 lights.build.clean=h.s.day
 h.sim.local=true
 h.sim.dirty=false
 var before=h.s.duplicate(true)
 var job=preload("res://scripts/features/bay32/villa/feedback/life.gd").new()
 var yard=Yard.new()
 check.call(yard.place(h,47,17)=="save" and not h.sim.saved and h.s==before,"real material write failure")
 check.call(yard.style(h,2)=="save" and not lights.has("hearth") and h.s==before,"real palette write failure")
 check.call(job.perform(h,"me","sow")==job.SAVE_FAILED and h.s==before,"real action write failure")
 check.call(is_same(h.sim.s,h.s) and not h.sim.dirty and not FileAccess.file_exists(path+".writing"),"no partial save")
 h.sim.local=false

# A separate directory for this run only. Reopen the on-disk JSON with Life,
# including a failed write between two real commits and its backup.
static func disk(check):
 var dir=DirAccess.open("user://")
 var folder="villa-qa-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 if dir==null or dir.make_dir(folder)!=OK:
  check.call(false,"fresh QA folder")
  return
 var path="user://"+folder+"/save.json"
 var h=preload("res://scripts/features/lights/desk.gd").new()
 h.sim=Life.new(false,path)
 h.sim.choose_start("solo")
 h.s=h.sim.s
 var lights=h.sim.extension_state("lights")
 lights.build=Plan.create(0)
 lights.build.owned=true
 lights.build.clean=h.s.day
 h.sim.local=true
 h.save()
 var yard=Yard.new()
 var job=preload("res://scripts/features/bay32/villa/feedback/life.gd").new()
 check.call(h.sim.source=="primary" and h.sim.saved and not h.sim.dirty,"write isolated old home")
 check.call(yard.style(h,1)=="" and yard.place(h,47,17)=="","save palette and flowers")
 check.call(job.perform(h,"me","sow",2)=="","save pumpkin seeds")
 var before=h.s.duplicate(true)
 var prior=FileAccess.get_file_as_string(path)
 h.sim.path="user://"+folder+"/missing/failed.json"
 check.call(job.perform(h,"me","water")==job.SAVE_FAILED and h.s==before and not h.sim.saved,"reject failed tending")
 check.call(prior==FileAccess.get_file_as_string(path),"primary unchanged")
 h.sim.path=path
 check.call(job.perform(h,"me","water")=="" and h.sim.saved and not h.sim.dirty,"retry only once")
 var reload=Life.new(true,path)
 check.call(reload.source=="primary" and reload.valid(reload.s),"cold start after retry")
 var copy=reload.s.extensions.get("lights",{})
 check.call(copy==JSON.parse_string(JSON.stringify(lights)) and reload.s.time==h.s.time and reload.s.cash==h.s.cash,"reload crop, time and cost")
 check.call(not copy.has("villa") and not copy.has("bay32_villa"),"no extension key on disk")
 check.call(FileAccess.get_file_as_string(path+".bak")==prior and not FileAccess.file_exists(path+".writing"),"backup is pre-water save")
 for suffix in ["",".bak",".writing"]:
  if dir.file_exists(path+suffix):dir.remove(path+suffix)
 check.call(dir.remove(folder)==OK,"removed isolated QA slot")

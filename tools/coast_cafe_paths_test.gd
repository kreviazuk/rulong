extends "res://tools/coast_cafe_coaching_test.gd"

const Book=preload("res://scripts/features/cafe_path_book.gd")
const Lab=preload("res://scripts/features/cafe_lab.gd")
const P="screen/cafe_paths/"
const SHOTS="res://output/cafe_paths/"
var paths
var journal_before

func photo(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+label+".png")==OK,"capture "+label)

func start_day():
 check(g.sim.sleep_at(3),"sleep")
 g.venues.emit_event(g,"day_started",{"day":g.s.day})

func promote():
 if not check(g.sim.hire() and g.cafe_free(),"hire Alex"):return false
 g.activate("cafe_paths")
 if not check(g.cafe_free() and Book.read(g.s).is_empty(),"locked during apprenticeship"):return false
 g.sim.shift(3,3)
 if not (await tap("cafe_job")) or not (await serve_three(["","",""])):return false
 if not check(shift.receipt.promoted and Book.unlocked(g.sim),"reach barista rank"):return false
 await photo("promotion")
 if not (await tap(C+"paths")):return false
 await photo("choice")
 if not (await tap(P+"choose:lab")):return false
 var before=g.s.duplicate(true)
 if not (await tap(P+"start")):return false
 check(paths.mode=="hub" and not paths.warning.is_empty() and before==g.s,"daily limit enforced after promotion")
 start_day()
 await unload()
 await setup_shift()
 paths=g.venues.cafe_paths
 journal_before=Coach.read(g.s).duplicate(true)
 if not check(Book.read(g.s).active=="lab" and g.sim.source=="primary" and g.s.day==2,"choice survives restart"):return false
 await photo("counter")
 if not (await tap("cafe_paths")):return false
 for field in ["time","energy"]:
  var prior=g.s[field]
  g.s[field]=1201 if field=="time" else 17
  # Let the evening invite and other clock-driven updates run before the tap.
  await frame()
  var blocked=g.s.duplicate(true)
  if not (await tap(P+"start")):return false
  check(paths.mode=="hub" and not paths.warning.is_empty() and paths.warning==g.sim.careers.blocked() and g.s==blocked,"respect "+field+" limit")
  g.s[field]=prior
 var copy=g.s.duplicate(true)
 if not (await tap(P+"start")) or not (await prepare(false)):return false
 if not (await tap("back")) or not (await tap("back")):return false
 check(g.cafe_free() and copy==g.s,"cancel after first step")
 g.venues.screens.jobs.run.get_object().open_at(g,"barista")
 await photo("career")
 if not (await tap(B+"paths")):return false
 return check(paths.path=="lab","enter from career board")

func actions(list):
 for op in list:
  if not (await tap(P+"task:"+op)):return false
 return true

func prepare(miss):
 var task=paths.task
 var i=paths.index
 if paths.path=="lab":
  if miss:
   if not (await actions(["base:"+str((i+1)%4),"flavor:"+str(i),"mix"])):return false
   check(paths.step==0 and paths.issues[0] and paths.warning!="","reject wrong blend")
  if not (await actions(["base:"+str(i),"flavor:"+str(i)])):return false
  if i==0:await photo("mix")
  if not (await actions(["mix"])):return false
 else:
  var target=task.queue.find_custom(func(row):return row.name==task.order.name)
  if miss:
   if not (await actions(["order:"+str((target+1)%3),"prioritize"])):return false
   check(paths.step==0 and paths.issues[0],"correct rush priority")
  if not (await actions(["order:"+str(target)])):return false
  if i==0:await photo("queue")
  if not (await actions(["prioritize"])):return false
 return check(paths.step==1 and not paths.answered,"team dialogue")

func discuss(miss):
 if paths.index==0:await photo(paths.path+"_talk")
 if not (await tap(P+"listen")) or not (await tap(P+"cn")) or not (await tap(P+"cn")):return false
 if miss:
  if not (await tap(P+"reply:"+str(paths.choices.find(2)))):return false
  g.activate(P+"next")
  check(paths.step==1 and not paths.answered and paths.issues[1],"do not skip the English reply")
 if not (await tap(P+"reply:"+str(paths.choices.find(0)))):return false
 if not (await tap(P+"listen")) or not (await tap(P+"next")):return false
 return check(paths.step==2,"apply feedback")

func deliver(miss):
 var task=paths.task
 var i=paths.index
 if paths.path=="lab":
  if miss:
   if not (await actions(["finish"])):return false
   check(paths.issues[2] and paths.step==2,"original sample needs adjusting")
  if not (await actions(["pump:"+str(Lab.PUMPS[i]),"ice:"+str(Lab.CUBES[i])])):return false
  if i==2:await photo("adjust")
  return await actions(["finish"])
 var j=task.goods.find_custom(func(id):return id in task.order.items)
 if miss:
  if not (await actions(["swap:"+str((j+1)%6),"serve","reset"])):return false
  check(paths.step==2 and paths.issues[2] and task.tray==task.order.tray,"retry and restore the trainee tray")
 if not (await actions(["swap:"+str(j)])):return false
 if i==0:await photo("tray")
 return await actions(["serve"])

func play_path(path,i,errors):
 if paths.path!=path and not (await tap(P+"choose:"+path)):return false
 var s=g.s.duplicate(true)
 var rate=g.sim.careers.base("barista")
 var learned=Coach.Learning.count_all(g.s)
 if not (await tap(P+"start")):return false
 if not check(paths.mode=="work" and paths.step==0 and paths.index==i and paths.path==path,"resume each path"):return false
 if not (await prepare(errors[0])) or not (await discuss(errors[1])):return false
 if not check(g.s==s,"selection and tasting spend nothing before delivery"):return false
 if not (await deliver(errors[2])):return false
 if not check(paths.mode=="paid" and paths.task==null,"settle once"):return false
 var r=Book.read(g.s)
 var good=errors.count(false)
 check(r.last.path==path and r.last.index==i and r.last.issues==errors and r[path].shifts==i+1,"path results")
 check(g.s.cash==s.cash+rate+3*good and g.s.time==s.time+180 and g.s.energy==s.energy-18,"barista wages, time and energy")
 check(Coach.Learning.count_all(g.s)==learned+(0 if errors[1] else 1),"first correct reply earns one new expression")
 check(g.sim.valid(g.s) and Coach.read(g.s)==journal_before,"preserve original journal")
 for k in ["cafe_pastries","trade","cafe_guests"]:
  check(g.s.extensions.get(k)==s.extensions.get(k),"preserve customer data "+k)
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and Book.read(disk.s)==JSON.parse_string(JSON.stringify(r)),"read back saved path")
 var snap_state=g.s.duplicate(true)
 for op in ["next","task:serve","task:finish","start","choose:lead"]:g.activate(P+op)
 check(g.s==snap_state,"ignore stale commands")
 if not (await tap(P+"listen")):return false
 if i==0:await photo(path+"_paid")
 if not (await tap(P+"hub")):return false
 return true

func play_all():
 if not (await promote()):return false
 for i in 4:
  if i>0:start_day()
  if not (await play_path("lab",i,[i==1,i==1,i==1])):return false
  if i==0:
   if not (await tap(P+"album")):return false
   g.activate(P+"view:lead:0")
   check(paths.path=="lab","unearned item stays locked")
   if not (await tap("back")):return false
  if not (await play_path("lead",i,[i==1,false,i==1])):return false
  if i==1:
   var reviews=g.s.extensions.social.inbox.filter(func(m):return m.day==g.s.day and m.sender=="Mia" and m.has("exercise"))
   check(reviews.size()==2 and reviews[0].en!=reviews[1].en,"distinct path feedback on the same day")
 var before=g.s.duplicate(true)
 if not (await tap(P+"album")):return false
 for path in ["lab","lead"]:
  for i in 4:
   if not (await tap(P+"view:"+path+":"+str(i))) or not (await tap(P+"listen")):return false
   if path=="lab" and i==2:await photo("album")
 check(before==g.s,"view all eight without rewriting progress")
 if not (await tap("back")) or not (await tap("back")):return false
 if not check(g.page=="screen/jobs" and g.sim.careers.level("barista")==3 and g.s.day==5,"back to career board"):return false
 # Starting from another venue only navigates. Arrival should restore the
 # chosen path and let the player explicitly start or go back.
 if not (await tap("back")) or not (await tap("leave")):return false
 if visual:await frame()
 g.enter(4)
 if not (await tap("phone")) or not (await tap("app/jobs")):return false
 if not (await tap(B+"paths")) or not (await tap(P+"start")):return false
 if visual:await frame()
 for n in 2400:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 if not check(g.room==0 and g.page==paths.PAGE and paths.mode=="hub" and paths.path=="lead","restore path at café"):return false
 if not (await tap("back")) or not (await tap("back")):return false
 return check(g.cafe_free() and g.s.shift==2 and g.s.energy==before.energy and g.s.cash==before.cash and Book.read(g.s)==Book.read(before),"arriving never auto-starts a shift")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await setup_shift()
 paths=g.venues.cafe_paths
 check(await play_all(),"cafe promotion and both paths")
 await unload()
 paths=null
 shift=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Cafe paths: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

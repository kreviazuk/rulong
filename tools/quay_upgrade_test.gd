extends SceneTree

# Use a private HOME and three separate Godot processes. Run this script
# against a clean export of 93c4959 for seed, then the integration tree for
# upgrade and cold. Arguments after -- are --smoke --coast seed|upgrade|cold ID.
const Life=preload("res://scripts/life.gd")
const Slots=preload("res://scripts/features/life_slots.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const QUAY="res://scripts/features/quay/"
var slots
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func write(path,content):
 var file=FileAccess.open(path,FileAccess.WRITE)
 if not check(file!=null,"open scratch file"):return false
 file.store_string(content)
 file.close()
 return check(FileAccess.get_file_as_string(path)==content,"verify scratch write")

func pair(path):
 return [FileAccess.get_file_as_string(path),FileAccess.get_file_as_string(path+".bak")]

func family_files():
 return pair(slots.primary)+[FileAccess.get_file_as_string(slots.selector)]

func seed_slots():
 if not check(not ResourceLoader.exists(QUAY+"hall.gd"),"seed on pre-Quay project"):return false
 for path in [slots.primary,slots.other]:
  for suffix in ["",".bak",".writing",".active",".fixture"]:
   if not check(not FileAccess.file_exists(path+suffix),"fresh slots only"):return false
 for kind in ["family","solo"]:
  var sim=Life.new(true,slots.primary if kind=="family" else slots.other,true)
  if not check(sim.choose_start(kind) and sim.saved,"create "+kind):return false
  sim.hire()
  sim.mastered(0,1)
  sim.s.coffee=2
  sim.s.bike=true
  sim.s.bank=74 if kind=="family" else 123
  if kind=="solo":
   sim.extension_state("lights").lanes={"plays":[1,2,0],"best":[30,0,0],"outing":1}
  if not check(sim.valid(sim.s),"valid 0.30 "+kind):return false
  sim.save()
  if not check(sim.saved and sim.source=="primary","persist "+kind):return false
 if not write(slots.selector,"1"):return false
 return write(slots.primary+".fixture",JSON.stringify({"family":family_files(),"solo":pair(slots.other)}))

func tap(h,p):
 h.event("down",p)
 h.event("up",p)

func rings(h,hall,index):
 var game=hall.game
 for toss in game.Rules.COUNT:
  var p=Vector2(120,60)
  if index==2 and toss==0:p=game.Rules.screen(game.Rules.contact(game.spot(0)))-game.FACE_OFFSET
  tap(h,p)
  for frame in 50:
   h.step(.05)
   if game.done or game.phase=="ready":break
 if not check(hall.mode=="result" and hall.recorded and h.sim.saved,"finish real round"):return false
 check(hall.first==(index==1) and hall.high==(index==2),"first and best flags")
 check(hall.points==(80 if index==2 else 0),"actual score")
 var files=pair(slots.other)
 var saved=JSON.parse_string(files[0]).state.extensions.lights.quay
 check(saved.rings.plays==index and saved.rings.best==(0 if index==1 else 80),"persist one score, retain best")
 for extra in 5:
  h.event("up",Vector2(120,60))
  h.step(.05)
 return check(pair(slots.other)==files and h.data.rings.plays==index,"duplicate completion ignored")

func upgrade(fixture,hall_script):
 var sim=slots.open_life()
 if not check(sim.path==slots.other and sim.source=="primary" and sim.is_solo(),"find 0.30 solo beside family"):return false
 var old=JSON.parse_string(fixture.solo[0]).state
 check(JSON.parse_string(JSON.stringify(sim.s))==old,"all 0.30 solo fields")
 var book=hall_script.Passport
 check(book.station(sim.s,28).best==30 and book.station(sim.s,29).stamps==1 and book.station(sim.s,30).stamps==0,"legacy arcade")
 check(book.station(sim.s,25).plays==0 and not sim.s.extensions.lights.has("quay"),"map is read-only")
 var h=Desk.new()
 h.open(sim,"quay",hall_script)
 var hall=h.game
 var children=root.get_child_count()
 if not check(hall.mount(h,root,25,QUAY),"open rings"):return false
 h.event("down",Vector2(120,60))
 hall.suspend()
 tap(h,hall.LEAVE.get_center())
 check(hall.leaving and h.data.is_empty(),"quit during aim")
 hall.release()
 await process_frame
 check(root.get_child_count()==children and pair(slots.other)==fixture.solo,"no reward or disk write on exit")
 h.open(sim,"quay",hall_script)
 hall=h.game
 if not check(hall.mount(h,root,25,QUAY),"reopen rings"):return false
 for index in [1,2,3]:
  if index>1:tap(h,hall.REPLAY.get_center())
  if not rings(h,hall,index):return false
  if index==1:check(pair(slots.other)[1]==fixture.solo[0],"first stamp backs up old save")
 check(not hall.back(h) and hall.leaving,"exit result")
 hall.release()
 await process_frame
 check(root.get_child_count()==children,"release viewport")
 for code in ["stars","dash","wheel","aquarium","glass","radio","photos"]:
  check(book.record(h,code,10+code.length()) and sim.saved,"write "+code)
 var restored=slots.open_life()
 var snapshot=JSON.parse_string(JSON.stringify(restored.s))
 snapshot.extensions.lights.erase("quay")
 check(snapshot==old,"only passport changed")
 var progress=restored.s.extensions.lights.quay.duplicate(true)
 check(progress.size()==8 and book.station(restored.s,32).stamps==4,"all eight stamps on disk")
 Life.Daily.state(restored)
 check(not Legacy.inherit_home(restored),"no early succession")
 restored.s.day+=120
 if not check(Legacy.inherit_home(restored) and restored.saved,"pass on home"):return false
 check(not Legacy.inherit_home(restored) and restored.s.extensions.lights.quay==progress,"inherit once with full passport")
 return true

func cold(fixture,hall_script):
 var sim=slots.open_life()
 if not check(sim.path==slots.other and sim.source=="primary" and Life.Daily.name_of(sim.s)=="River","cold load successor"):return false
 var lights=sim.s.extensions.lights
 check(lights.lanes==JSON.parse_string(fixture.solo[0]).state.extensions.lights.lanes,"retain arcade history")
 if not check(lights.has("quay") and lights.quay.size()==8,"cold passport"):return false
 for code in hall_script.TITLES:
  var entry=lights.quay[code]
  check(entry.plays==(3 if code=="rings" else 1) and entry.best==(80 if code=="rings" else 10+code.length()),"cold "+code)
 # Only corrupt the scratch solo slot. Duplicate the successor into its backup first.
 sim.save()
 var good=pair(slots.other)[1]
 var broken=JSON.parse_string(good)
 broken.state.extensions.lights.quay.rings.plays=-1
 if not write(slots.other,JSON.stringify(broken)):return false
 var fallback=slots.open_life()
 if not check(fallback.source=="backup" and fallback.fallback and fallback.s==sim.s,"bad passport falls back"):return false
 fallback.save()
 check(fallback.saved and pair(slots.other)[1]==good and slots.open_life().source=="primary","repair protects backup")
 if not write(slots.other+".bak","{"):return false
 check(slots.open_life().source=="primary","primary survives broken backup")
 if not write(slots.other,JSON.stringify(broken)):return false
 var before=pair(slots.other)
 var blocked=slots.open_life()
 blocked.save()
 return check(blocked.source=="blocked" and pair(slots.other)==before,"both corrupt, refuse overwrite")

func run_stage(mode):
 if mode=="seed":return seed_slots()
 if not check(FileAccess.file_exists(slots.primary+".fixture"),"run seed first"):return false
 var fixture=JSON.parse_string(FileAccess.get_file_as_string(slots.primary+".fixture"))
 var family=Life.new(true,slots.primary,true)
 check(family.source=="primary" and family.has_child() and family.with_ruby() and not family.is_solo(),"load family")
 check(JSON.parse_string(JSON.stringify(family.s))==JSON.parse_string(fixture.family[0]).state,"all family fields")
 var bad=family.s.duplicate(true)
 bad.extensions.lights={"quay":{}}
 check(not family.valid(bad),"no family passport")
 var hall_script=load(QUAY+"hall.gd")
 var ok=await upgrade(fixture,hall_script) if mode=="upgrade" else cold(fixture,hall_script)
 check(fixture.family==family_files(),"family, backup and selector byte-identical")
 return ok

func _initialize():
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=4 or args[0]!="--smoke" or args[1]!="--coast" or args[2] not in ["seed","upgrade","cold"] or not args[3].is_valid_int():
  quit(2)
  return
 slots=Slots.new("user://qa-quay-upgrade-"+args[3]+".json")
 var ok=await run_stage(args[2])
 print("Quay upgrade ",args[2],": ",checks," checks, failures=",failures,", completed=",ok)
 quit(0 if ok and failures==0 else 1)

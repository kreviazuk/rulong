extends SceneTree

# Headless logic checks. No player slot is opened. The only disk writes use
# a unique temporary test name, including the deliberately missing directory.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/passport/book.gd")
const Passport=preload("res://scripts/features/passport/passport.gd")
const LICENSES=["drive","pilot","bus","beacon","liner","yacht","pitstop","rescue","rov"]
var checks=0
var failures=0

class Host:
 var sim=Life.new(false)
 var s=sim.s
 var page=""
 var testing=true
 func display(p):page=p

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL certificate ",label)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(1734)
 exams()
 lessons()
 passes_and_payouts()
 rollback()
 print("Bay certification: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

func exams():
 var g=Host.new()
 var p=Passport.new()
 check(g.sim.choose_start("solo") and p.enforced(g),"solo smoke uses production gates")
 check(Book.total_stars(g.s)==0 and not g.s.extensions.has(Book.KEY),"empty legacy life")
 for key in Book.GATES:
  check(Book.requires_license(key)==(key in LICENSES) and p.unlocked(g,key)==(key not in LICENSES),"admission "+key)
 var missed=[]
 var cash=g.s.cash
 for tr in Book.TRACKS:
  for tier in [1,2,3]:
   var pool=Book.exam_pool(g.s,tr,tier)
   check(pool.words.size()==10,"ten questions "+tr.id+" "+str(tier))
   if tr.id=="ocean" and tier==1:
    var b=Book.catalog("")
    var target=Book.next_target(g.s,tr,1)
    check(b.levels[target.level].title=="Beach","marine quick prep")
    for word in pool.words:
     check(b.levels[b.owner[word[0]]].title=="Beach","marine vocabulary "+word[2])
  p.selected=Book.track_index(tr.id)
  p.begin_exam(g,3)
  missed.append(p.exam_words[0][0])
  for q in 10:
   var choice=p.exam_right if q>0 else (p.exam_right+1)%p.exam_options.size()
   p.command(g,"exam_pick:"+str(choice))
   p.command(g,"exam_next")
  check(p.exam_passed and p.exam_correct==9 and p.mode=="exam_done","nine of ten "+tr.id)
  check(Book.evaluate_track(g.s,tr).mastery==0,"exam does not raise word mastery")
 var rec=g.s.extensions.viu_i
 check(rec.known.is_empty() and g.s.cash==cash and g.s.pay==0,"no bulk mastery or money")
 check(rec.missed.size()==8 and rec.missed.has_all(missed),"exactly eight exam mistakes")
 check(Book.total_stars(g.s)==24 and g.sim.valid(g.s),"all specialties certified")
 check(Book.certify_tier(g.sim,Book.TRACKS[0],1) and Book.total_stars(g.s)==24,"no downgrade")
 var copy=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(copy) and Book.total_stars(copy)==24,"JSON persistence")
 for key in LICENSES:check(Book.gate_unlocked(copy,key),"certified "+key)
 for malformed in [null,[],{"fake":1},{"sky":true},{"sky":0},{"sky":1.5},{"sky":4}]:
  copy.extensions[Book.KEY].certified=malformed
  check(not Book.valid(copy),"invalid certificate "+str(malformed))
 var losing=Host.new()
 losing.sim.choose_start("solo")
 p.begin_exam(losing,1)
 for q in 10:
  var choice=p.exam_right if q>=2 else (p.exam_right+1)%p.exam_options.size()
  p.command(losing,"exam_pick:"+str(choice))
  p.command(losing,"exam_next")
 check(not p.exam_passed and Book.total_stars(losing.s)==0,"eight of ten is below the threshold")
 check(losing.s.extensions.word_park.missed.size()==2 and losing.s.cash==cash,"failed exam also records mistakes")

func lessons():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var b=Book.WordBook.new()
 check(b.load_catalog(),"OPD available")
 b.sync(sim)
 var tr=Book.track_by_id("wheels")
 for i in 2:
  var target=Book.next_target(sim.s,tr,1)
  for word in b.levels[target.level].words:b.submit(sim,word,true)
 check(not sim.s.extensions.has(Book.KEY) and Book.gate_unlocked(sim.s,"bus"),"legacy lessons count")
 check(not Book.gate_unlocked(sim.s,"drive"),"higher tier still closed")
 var saved=sim.s.extensions.word_park.duplicate(true)
 check(Book.certify_tier(sim,tr,2) and Book.gate_unlocked(sim.s,"drive"),"exam complements lessons")
 check(saved==sim.s.extensions.word_park,"certification preserves course data")

func passes_and_payouts():
 var sim=Life.new(false)
 sim.choose_start("solo")
 sim.s.extensions[Book.KEY]={"day":1,"passes":0,"trial":["patisserie"],"paid":[],"review_day":0}
 check(sim.valid(sim.s),"existing day passes without a certificate map")
 check(Book.award_review_pass(sim) and not Book.award_review_pass(sim),"one review pass per day")
 check(not Book.use_day_pass(sim,"camp") and Book.read_state(sim.s).passes==1,"free activities cost no pass")
 check(not Book.gate_unlocked(sim.s,"beacon") and Book.settle_payout(sim,"beacon").is_empty(),"no locked payout")
 check(Book.use_day_pass(sim,"beacon") and Book.gate_unlocked(sim.s,"beacon"),"temporary license")
 check(not Book.use_day_pass(sim,"beacon") and Book.read_state(sim.s).passes==0,"no repeat charge")
 var cash=sim.s.cash
 var receipt=Book.settle_payout(sim,"beacon")
 check(not receipt.is_empty() and sim.s.cash==cash+receipt.amount and sim.s.pay==receipt.amount,"activity bonus")
 check(sim.s.friends.is_empty() and sim.s.met.is_empty(),"no fictitious friendship")
 var after=sim.s.duplicate(true)
 check(Book.settle_payout(sim,"beacon").is_empty() and sim.s==after,"no double payout")
 sim.s.day+=1
 check(not Book.gate_unlocked(sim.s,"beacon") and Book.read_state(sim.s).paid.is_empty(),"daily reset")
 Book.certify_tier(sim,Book.track_by_id("ocean"),3)
 var second=Book.settle_payout(sim,"beacon")
 check(second.amount>receipt.amount and Book.gate_unlocked(sim.s,"beacon"),"higher specialty bonus next day")
 for i in 4:
  sim.s.day+=1
  check(Book.award_review_pass(sim)==(i<3),"pass cap "+str(i))
 check(Book.read_state(sim.s).passes==3,"three passes stored")

func rollback():
 var path="user://qa-cert-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix) or DirAccess.dir_exists_absolute(path+suffix):
   check(false,"unexpected test slot collision")
   return
 var sim=Life.new(true,path,true)
 check(sim.choose_start("solo") and sim.saved,"temporary file")
 check(Book.award_review_pass(sim) and Book.certify_tier(sim,Book.track_by_id("sky"),3),"persist grant")
 var reloaded=Life.new(true,path)
 check(reloaded.source=="primary" and Book.gate_unlocked(reloaded.s,"pilot"),"restart restores professional license")
 check(Book.read_state(reloaded.s).passes==1,"restart restores unused ticket")
 # A file cannot be a directory. Every attempt to open this child must fail.
 sim.path=path+"/missing"
 var before=sim.s.duplicate(true)
 var ext=sim.s.extensions
 var tickets=ext[Book.KEY]
 check(not Book.use_day_pass(sim,"liner") and sim.s==before,"failed pass redemption rolls back")
 check(not Book.certify_tier(sim,Book.track_by_id("wheels"),2) and sim.s==before,"failed certification rolls back")
 check(Book.settle_payout(sim,"climb").is_empty() and sim.s==before,"failed payout restores cash, diary, time and needs")
 check(is_same(ext,sim.s.extensions) and is_same(tickets,sim.s.extensions[Book.KEY]),"references remain live")
 sim.s.day+=1
 before=sim.s.duplicate(true)
 check(not Book.award_review_pass(sim) and sim.s==before and not sim.dirty,"failed review and midnight rollover")
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix):
   check(DirAccess.remove_absolute(path+suffix)==OK,"clean up temporary slot")

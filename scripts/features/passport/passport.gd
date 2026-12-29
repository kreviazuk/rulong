extends RefCounted

const Book=preload("res://scripts/features/passport/book.gd")
const WordBook=preload("res://scripts/features/word_park_book.gd")
const PAGE="screen/passport"
var ui=preload("res://scripts/features/passport/ui.gd").new()
var mode="hub"
var selected=0
var focus_tier=1
var origin_page=""
var origin_coast_mode="walk"
var origin_room=-1
var origin_site_expanded=false
var origin_visit=false
var origin_quay_id=-1
var origin_pos=Vector2.ZERO
var origin_orbit=0.0
var gate_key=""
var pending_gate=""
var retry_action:Callable=Callable()
var exam_tier=1
var exam_book
var exam_words=[]
var exam_index=0
var exam_options=[]
var exam_right=-1
var exam_picked=-1
var exam_reverse=false
var exam_correct=0
var exam_need=0
var exam_passed=false
var exam_save_failed=false

func register(v):
 v.passport=self
 v.add_screen("passport",paint,back,command)

# Production and smoke scenes use the same progression rules.
func enforced(g)->bool:
 return g.sim.is_solo()

func unlocked(g,key:String)->bool:
 if not enforced(g):return true
 return Book.gate_unlocked(g.s,key)

func require_gate(g,key:String,retry:Callable=Callable())->bool:
 if unlocked(g,key):return true
 _remember_origin(g)
 gate_key=key
 pending_gate=key
 retry_action=retry
 var spec=Book.GATES[key]
 focus_tier=int(spec[1])
 selected=Book.track_index(spec[0])
 mode="gate"
 g.display(PAGE)
 return false

func open_hub(g,track_id:String=""):
 if not g.sim.is_solo():return
 clear_pending()
 _remember_origin(g)
 if track_id!="":selected=Book.track_index(track_id)
 _sync_focus_tier(g)
 mode="hub"
 g.display(PAGE)

func _sync_focus_tier(g):
 var info=Book.evaluate_track(g.s,Book.TRACKS[selected])
 focus_tier=mini(3,info.stars+1)

func _remember_origin(g):
 if g.page==PAGE:return
 origin_page=g.page
 origin_room=g.room
 origin_pos=g.pos
 origin_orbit=g.orbit
 origin_quay_id=g.venues.lights.quay_id if g.page=="screen/lights" else -1
 origin_site_expanded=g.site_expanded
 origin_visit=g.venues.visit!=null and g.venues.visit.active() and g.venues.visit.selected_room==g.room
 var f=g.venues.coast
 origin_coast_mode=f.mode if f!=null and f.active else "walk"

func paint(g):
 ui.draw(g,self)

func can_resume_gate()->bool:
 return pending_gate!="" and retry_action.is_valid()

func pending_ready(g)->bool:
 return can_resume_gate() and unlocked(g,pending_gate)

func clear_pending():
 pending_gate=""
 gate_key=""
 retry_action=Callable()

func close(g):
 clear_pending()
 var f=g.venues.coast
 var lights=g.venues.lights
 if origin_room>=0 and g.room!=origin_room:
  if f!=null and f.active:f.close(g)
  g.enter(origin_room)
  if origin_visit and g.venues.visit.active():
   var visit=g.venues.visit
   visit.saved_pos=origin_pos
   visit.saved_orbit=origin_orbit
   visit.resume(g)
   g.camera_move(1,true)
 if origin_page==lights.PAGE and f.active:
  # Lights releases its desk on the next tick. A same-frame return may
  # still have the original desk, otherwise rebuild only the actual pier.
  if lights.opened:
   g.display(lights.PAGE)
  elif origin_quay_id>=0:
   f.show(g,"walk")
   lights.from_quay(g,origin_quay_id)
  else:
   if f.mode!="home":f.show(g,"walk")
   g.venues.daily.open(g)
   lights.open(g)
 elif origin_page==f.PAGE and f.active:
  f.show(g,origin_coast_mode if origin_coast_mode in ["walk","menu","bay32","bay33","bay34","airport"] else "walk")
 elif origin_page==g.venues.word_park.PAGE:
  # An exam can add mistakes to the active book without changing its course.
  var park=g.venues.word_park
  park.book.sync(g.sim)
  g.display(origin_page)
 elif origin_page==g.venues.pastimes.PAGE and f.active:
  f.show(g,"walk")
  g.venues.pastimes.at_spot(g)
 else:
  g.display(origin_page)
  if origin_site_expanded and g.page=="site":
   g.site_expanded=true
   g.ui.queue_redraw()

func back(g):
 match mode:
  "exam":
   mode="gate" if gate_key!="" else "hub"
   g.display(PAGE)
  "exam_done":
   gate_key=""
   mode="hub"
   g.display(PAGE)
  _:
   close(g)

func _open_course(g,code:String):
 var park=g.venues.word_park
 var f=g.venues.coast
 # A garage visit has no Coast viewport. Word Park draws on that viewport.
 if g.room>=0:g.leave_room()
 if not f.active:f.open(g)
 elif f.mode=="home":f.leave_home(g)
 else:f.show(g,"walk")
 if code=="":park.open(g)
 else:park.open_course(g,code)
 return g.page==park.PAGE and park.book.course==code

func begin_study(g,tier_num:int):
 var target=Book.next_target(g.s,Book.TRACKS[selected],tier_num)
 if _open_course(g,target.course):
  g.venues.word_park.preview(g,target.level,false)

func _review(g):
 # A VIU exam mistake belongs in that VIU book, not just in OPD.
 var course=Book.TRACKS[selected].tiers[focus_tier-1].course
 var park=g.venues.word_park
 for code in [course,"","e","i"]:
  var record=g.s.extensions.get("word_park" if code=="" else "viu_"+code,{})
  if record.get("missed",{}).is_empty():continue
  if _open_course(g,code) and park.book.missed_count>0:
   park.preview(g,park.level,true)
   return
 g.notice("还没有错词，可以先预习或参加考试。" if g.language.chinese else "No mistakes to review. Try a lesson or an exam.")

func begin_exam(g,tier_num:int):
 var tr=Book.TRACKS[selected]
 exam_tier=clampi(tier_num,1,3)
 var pool=Book.exam_pool(g.s,tr,exam_tier)
 exam_book=WordBook.new(pool.course)
 if not exam_book.load_catalog() or pool.words.is_empty():
  begin_study(g,exam_tier)
  return
 exam_book.sync(g.sim)
 exam_words=pool.words
 exam_index=0
 exam_correct=0
 exam_need=maxi(1,ceili(float(exam_words.size())*float(Book.EXAM_PASS)/float(Book.EXAM_SIZE)))
 exam_passed=false
 exam_save_failed=false
 _setup_exam_question()
 mode="exam"
 g.display(PAGE)

func _setup_exam_question():
 exam_picked=-1
 exam_reverse=(exam_index%2)==1
 var word=exam_words[exam_index]
 exam_options=exam_book.choices(word)
 exam_right=exam_options.find(word)

func resume_unlocked_gate(g):
 if not can_resume_gate():return
 if not pending_ready(g):
  # A review earns a pass, but only the original gate can spend it.
  # Keep the saved room, quay or street rather than capturing Word Park.
  gate_key=pending_gate
  var spec=Book.GATES[gate_key]
  selected=Book.track_index(spec[0])
  focus_tier=int(spec[1])
  mode="gate"
  g.display(PAGE)
  return
 var cb=retry_action
 close(g)
 if cb.is_valid():cb.call()

func on_word_park_finished(g,was_review:bool,cleared_mistakes:int):
 if not enforced(g):return
 if was_review and cleared_mistakes>0:
  if Book.award_review_pass(g.sim):
   g.notice("Mistakes cleared! +1 Bay Day Pass")
 if pending_ready(g):
  g.notice("已取得资格，可返回活动。" if g.language.chinese else "Qualified! You can return to the activity.")

func settle(g,key:String,town_event:String=""):
 if not enforced(g):return
 var pending=Book.Dispatch.pending(g.s)
 var receipt=Book.settle_payout(g.sim,key,town_event)
 var called=Book.Dispatch.pending(g.s)
 if pending!=called:
  var tip="灯塔来电 · 去灯港参加海湾救援" if called else "明天看海湾报，日落餐厅给你留了座"
  if not g.language.chinese:
   tip="Keeper’s call · Join Bay rescue at Lantern Quay" if called else "Tomorrow · Check the Gazette and meet the crew at Sunset Diner"
  if not receipt.is_empty():tip+="  +$%d"%receipt.amount
  g.notice(tip)
 elif not receipt.is_empty():
  var label="今日首次完成" if g.language.chinese else "First finish today"
  g.notice("%s · %s  +$%d  (+%d%%)"%[label,g.language.display(receipt.title),receipt.amount,receipt.bonus_pct])

func command(g,op:String):
 if op=="close":
  close(g)
  return
 if op=="hub":
  gate_key=""
  mode="hub"
  g.display(PAGE)
  return
 if op=="word_park":
  _open_course(g,"")
  return
 if op=="word_park_review":
  _review(g)
  return
 if op in ["gate_study","gate_exam","gate_pass"] and (mode!="gate" or gate_key==""):return
 if op=="gate_study":
  var spec=Book.GATES[gate_key]
  begin_study(g,int(spec[1]))
  return
 if op=="gate_exam":
  var spec=Book.GATES[gate_key]
  begin_exam(g,int(spec[1]))
  return
 if op=="gate_pass":
  if Book.use_day_pass(g.sim,gate_key):
   if can_resume_gate():resume_unlocked_gate(g)
   else:close(g)
   g.notice("体验券已使用，今天可多次参加。" if g.language.chinese else "Day pass active for this activity until tomorrow.")
  elif g.sim.local and not g.sim.saved:
   g.notice("保存失败，体验券已退回。" if g.language.chinese else "Save failed. Your day pass is still available.")
  return
 if op=="resume_gate":
  if can_resume_gate():resume_unlocked_gate(g)
  else:close(g)
  return
 if op=="retry_save" and mode=="exam_done" and exam_save_failed:
  exam_save_failed=not Book.certify_tier(g.sim,Book.TRACKS[selected],exam_tier)
  exam_passed=not exam_save_failed
  g.display(PAGE)
  return
 if op=="exam_abort":
  back(g)
  return
 if op=="exam_listen" and mode=="exam" and exam_index<exam_words.size():
  g.venues.word_park.speak(g,exam_words[exam_index],exam_book)
  return
 if op=="exam_next" and mode=="exam" and exam_picked!=-1:
  exam_index+=1
  if exam_index>=exam_words.size():
   exam_passed=exam_correct>=exam_need
   if exam_passed:
    exam_save_failed=not Book.certify_tier(g.sim,Book.TRACKS[selected],exam_tier)
    exam_passed=not exam_save_failed
   mode="exam_done"
  else:
   _setup_exam_question()
  g.display(PAGE)
  return
 var parts=op.split(":")
 if parts.size()==2 and parts[1].is_valid_int():
  var idx=int(parts[1])
  if parts[0] in ["tier","study","exam"] and idx not in [1,2,3]:return
  if parts[0] in ["select","tier"] and mode!="hub":return
  if parts[0] in ["study","exam"] and mode not in ["hub","exam_done"]:return
  match parts[0]:
   "select":
    if idx>=0 and idx<Book.TRACKS.size():
     selected=idx
     _sync_focus_tier(g)
     g.display(PAGE)
   "tier":
    if idx in [1,2,3]:
     focus_tier=idx
     g.display(PAGE)
   "study":
    begin_study(g,idx)
   "exam":
    begin_exam(g,idx)
   "exam_pick":
    if mode=="exam" and exam_picked==-1 and idx>=0 and idx<exam_options.size():
     exam_picked=idx
     if exam_picked==exam_right:exam_correct+=1
     else:exam_book.submit(g.sim,exam_words[exam_index],false)
     g.display(PAGE)

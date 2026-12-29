extends "res://tools/coast_test.gd"

const PassportBook=preload("res://scripts/features/passport/book.gd")
const P="screen/passport/"
const WP="screen/word_park/"
var out_dir="user://passport/"

func capture_ui(label:String):
 await frame()
 if not visual:return
 await frame()
 check(root.get_texture().get_image().save_png(out_dir+label+".png")==OK,"capture "+label)

func clear_current_word_park_quiz():
 var park=g.venues.word_park
 var guard=0
 while park.mode=="quiz" and guard<40 and not failed:
  guard+=1
  var idx=park.right
  await tap(WP+"pick%d:%d"%[park.serial,idx])
  await tap(WP+"next:"+str(park.serial))
 return park.mode=="result"

# Real touch dispatch with an in-memory solo life, no hidden gate bypasses.
func door(id):
 f.point=f.guide.goal(f.stage.district,id)
 f.guide.frame_stop(f,id)
 f.stage.update(0.,f.point,f.heading,false,true)
 await frame()

func pier(key):
 var harbor=f.stage.district.harbor
 f.point=harbor.doors[key]
 harbor.frame(f,key)
 f.stage.update(0.,f.point,f.heading,false,true)
 await tap(C+"harbor:"+key)
 await frame()

func everyday():
 var l=g.venues.lights
 await tap(C+"menu")
 await capture_ui("clock_menu_zh")
 await tap(C+"camp")
 check(g.page==g.venues.camp.PAGE,"camp from clock without certificate")
 g.back()
 await frame()
 await pier("camp")
 check(g.page==g.venues.camp.PAGE,"same camp from actual pier")
 g.back()
 await frame()
 for op in ["menu","bay32","bay33","more:kitchen"]:await tap(C+op)
 check(l.opened and l.desk.key=="hearth","cook without a license")
 l.street(g)
 f.point=f.bulletin.meeting(f,15)
 f.stage.update(0.,f.point,f.heading,false,true)
 await tap(C+"news")
 await frame()
 check(g.page==l.PAGE and l.desk.key=="gazette" and l.desk.game!=null,"park lost pet event")
 l.street(g)
 var park=g.venues.word_park
 park.open(g)
 park.preview(g,0)
 await tap(WP+"wordhunt:open")
 await frame()
 check(g.quest.hunt!=null,"hunt starts in the preview without replacing the lesson")
 g.back()
 for i in 2:await frame()
 check(g.quest.hunt==null and park.mode=="preview" and park.level==0,"hunt restores chosen lesson")
 await tap(WP+"exit")
 await frame()

func study_and_resume():
 var p=g.venues.passport
 var park=g.venues.word_park
 await door(14)
 await tap(C+"door:14")
 await tap(C+"bus:board")
 check(g.page==p.PAGE and p.gate_key=="bus","boarding, not visiting, needs a license")
 await capture_ui("gate_bus_zh")
 await tap(P+"gate_study")
 check(g.page==park.PAGE and park.zone==7 and park.mode=="preview","OPD transport lesson")
 for i in 2:
  if i==1:await tap(WP+"next")
  await tap(WP+"start")
  check(await clear_current_word_park_quiz(),"study transport "+str(i))
  check(p.pending_ready(g)==(i==1),"two completed levels for bus")
 if failed:return
 await capture_ui("word_park_unlocked_zh")
 await tap(WP+"passport_go")
 await frame()
 check(g.experiences.outdoor.key=="bus" and p.pending_gate=="","resume directly at the bus")
 g.back()
 await frame()
 check(not g.experiences.busy(),"exit bus")
 await door(19)
 await tap(C+"airport")
 await tap(C+"pilot:board")
 check(g.page==p.PAGE and p.gate_key=="pilot","pilot requires three stars")
 await tap(P+"gate_study")
 await tap(WP+"exit")
 check(p.pending_gate=="" and not p.retry_action.is_valid(),"abandoning a lesson discards the old ride")

func certification():
 var p=g.venues.passport
 await tap(C+"menu")
 await tap(C+"passport")
 check(p.mode=="hub" and g.page==p.PAGE,"passport hub")
 await capture_ui("passport_hub_zh")
 var cash=g.s.cash
 await tap(P+"select:3")
 await tap(P+"tier:3")
 await tap(P+"exam:3")
 check(p.exam_words.size()==10,"ten sky questions")
 await capture_ui("passport_exam_zh")
 var missed=p.exam_words[0][0]
 for i in 10:
  if failed:return
  var pick=p.exam_right if i>0 else (p.exam_right+1)%p.exam_options.size()
  await tap(P+"exam_pick:"+str(pick))
  await tap(P+"exam_next")
 check(p.exam_passed and p.exam_correct==9,"passing score with one mistake")
 check(p.unlocked(g,"pilot") and g.s.cash==cash,"license only, no payment for unseen words")
 check(g.s.extensions.viu_i.known.is_empty() and g.s.extensions.viu_i.missed.has(missed),"preserve word history")
 await capture_ui("passport_exam_done_zh")
 await tap(P+"close")
 await frame()

func review_and_sail():
 var p=g.venues.passport
 var l=g.venues.lights
 await door(32)
 await tap(C+"quay:32")
 await tap(l.C+"liner")
 await frame()
 check(p.gate_key=="liner" and g.page==p.PAGE,"license at physical boarding point")
 await tap(P+"word_park_review")
 check(g.venues.word_park.review and g.venues.word_park.book.course=="i","review actual exam error")
 await tap(WP+"start")
 check(await clear_current_word_park_quiz(),"mistake corrected")
 check(PassportBook.read_state(g.s).passes==1,"earned day pass")
 await tap(WP+"passport_go")
 await frame()
 check(p.gate_key=="liner" and g.page==p.PAGE and PassportBook.read_state(g.s).passes==1,"return to the original offer without spending a pass")
 await capture_ui("gate_day_pass_zh")
 await tap(P+"gate_pass")
 await frame()
 check(l.opened and l.desk.key==l.Harbor.CRUISE and p.pending_gate=="","immediate boarding")
 check(PassportBook.read_state(g.s).passes==0 and p.unlocked(g,"liner") and not p.unlocked(g,"yacht"),"single-activity pass")
 if l.opened:l.street(g)
 await frame()
 var stored=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(stored),"pass data survives JSON")
 stored.day+=1
 check(not PassportBook.gate_unlocked(stored,"liner") and PassportBook.gate_unlocked(stored,"pilot"),"only day pass expires")
 for value in [{"trial":["nonexistent_gate"]},{"passes":99},{"certified":{"sky":4}}]:
  stored.extensions.bay_passport=value
  check(not g.sim.valid(stored),"corrupt pass rejected")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args and DisplayServer.get_name()!="headless"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 4:await frame()
 if not g.language.chinese:g.toggle_language()
 check(g.venues.passport.enforced(g) and PassportBook.total_stars(g.s)==0,"fresh solo life")
 await everyday()
 if not failed:await study_and_resume()
 if not failed:await certification()
 if not failed:await review_and_sail()
 g.experiences.release(g)
 if g.venues.lights.opened:g.venues.lights.release(g)
 if g.room>=0:g.leave_room()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Bay Licenses: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

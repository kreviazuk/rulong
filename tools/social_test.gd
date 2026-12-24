extends SceneTree

const Social=preload("res://scripts/features/social.gd")
var g
var social
var errors=0
var checks=0

func _init():run.call_deferred()
func check(ok,message):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",message," / ",g.page)

func click(id):
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 if "--visual" in OS.get_cmdline_user_args():RenderingServer.force_draw(false)
 for b in g.hitboxes:
  if b[1]!=id:continue
  var point=b[0].get_center()
  check(g.get_hit(point)==id and Rect2(Vector2.ZERO,g.view).encloses(b[0]),"button hitbox "+id)
  if id.begins_with("screen/calendar/"):
   g.handle_press(1,point,true)
   g.handle_press(1,point,false)
  else:g.activate(id)
  return
 check(false,"missing "+id)
 g.activate(id)

func calendar_preview(day,shot=""):
 var before=g.s.duplicate(true)
 check(g.page==Social.CAL and social.agenda_day==day,"selected date")
 if shot!="" and "--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  g.ui.queue_redraw()
  await process_frame
  await process_frame
  RenderingServer.force_draw(false)
  check(root.get_texture().get_image().save_png("res://output/v012_calendar"+shot+".png")==OK,"capture")
 await click("screen/calendar/season")
 var season=g.venues.seasons
 check(g.page=="screen/season" and season.mode=="plan" and season.selected==day,"calendar to seasonal plan")
 check(season.id==g.Life.SeasonBook.today(g.s,day),"correct day's activity")
 g.back()
 check(g.page==Social.CAL and social.agenda_day==day,"restore calendar date")
 check(g.s==before,"calendar preview has no cost or side effects")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 g.s.pace=false
 var v=g.venues
 if not v.apps.has("messages"):
  printerr("Missing social module")
  quit(1)
  return
 social=v.apps.messages.run.get_object()
 await process_frame
 check(v.apps.has("calendar") and v.unread(g,"messages")==2,"first day")
 var cash=g.s.cash
 var start=g.s.time
 var state=g.sim.extension_state("social")
 check(state.inbox.back().template=="welcome","fixed welcome")
 for item in social.catalog.values():
  check(item[0] in g.Life.PEOPLE and item[1] in g.Life.KEY and item.size()>=8,"catalog "+item[2])
 var lane=g.visitors[0].base.y
 g.display("phone")
 g.activate("app/messages")
 await click("screen/messages/open:1")
 check(social.unread(g)==1,"read only one")
 await click("screen/thread/listen")
 await click("screen/thread/preview:1")
 check(social._current(g).stage=="new","listen before sending")
 await click("screen/thread/yes")
 g.activate("screen/thread/yes")
 g.activate("screen/thread/meet")
 check(g.sim.greet(1)==1 and g.s.xp==0 and g.s.time==start and g.s.cash==cash,"single reply, no remote payment")
 await click("screen/thread/go")
 check(g.room==0 or (g.page=="" and not g.path.is_empty()),"start navigation")
 if g.room!=0:g.enter(0)
 g.display("site")
 check(social.has_appointment(g) and social.greeting(g).size()==2,"contextual greeting")
 g.activate("ext/cafe/social")
 await click("screen/thread/meet")
 g.activate("screen/thread/meet")
 check(g.s.xp==15 and g.sim.greet(1)==6 and g.s.time==start+15 and g.s.cash==cash,"meet once")
 check(g.s.today.has(social.catalog.welcome[7]) and social.greeting(g)==[],"diary and original greeting")
 await click("screen/thread/answer")
 g.back()
 check(g.page=="site","return to site")
 g.leave_room()
 g.display("phone")
 g.activate("app/calendar")
 await click("screen/calendar/open:2")
 await click("screen/thread/later")
 await click("screen/thread/calendar")
 check(social.agenda_day==2 and social._agenda(g).size()==1,"tomorrow booked")
 await calendar_preview(2,"_booked")
 check(social._agenda(g).size()==1 and social._agenda(g)[0].stage=="booked","appointment preserved")
 await click("screen/calendar/day:5")
 await calendar_preview(6,"_festival")
 await click("screen/calendar/day:0")
 await calendar_preview(1)
 g.back()
 check(g.page=="phone","calendar return")
 g.s.time=1020
 v.update_clock(g)
 check(social.unread(g)==1 and g.visitors[0].base.y!=lane,"evening and pedestrian change")
 g.activate("app/messages")
 await click("screen/messages/open:3")
 await click("screen/thread/skip")
 check(social._current(g).stage=="declined","polite refusal")
 g.back()
 for job in Social.COLLEAGUES:
  var before=social.unread(g)
  for event in ["hired","shift_completed","promoted"]:
   v.emit_event(g,event,{"job":job})
   v.emit_event(g,event,{"job":job})
  check(state.inbox[0].sender==g.Life.PEOPLE[g.Life.KEY.find(state.inbox[0].venue)+1],"consistent supervisor "+job)
  check(social.unread(g)==before+3 and state.inbox[0].venue==g.sim.careers.jobs[job].place,"career messages "+job)
 await click("screen/messages/next")
 await click("screen/messages/prev")
 await click("screen/messages/open:18")
 await click("screen/thread/later")
 check(g.s.xp==20 and social._current(g).stage=="answered","work advice")
 g.s.extensions=JSON.parse_string(JSON.stringify(g.s.extensions))
 check(social.unread(g)==14,"persisted read state")
 for lv in [1,2,2,3,3]:v.emit_event(g,"promoted",{"job":"developer","level":lv})
 check(social.unread(g)==16 and g.sim.extension_state("social").inbox[0].subject.ends_with(g.sim.careers.jobs.developer.ranks[3]),"each promotion once after reload")
 g.s.day=2
 g.s.time=480
 v.update_clock(g)
 g.display("phone")
 g.activate("app/calendar")
 await click("screen/calendar/day:6")
 await calendar_preview(8)
 await click("screen/calendar/day:0")
 await click("screen/calendar/open:2")
 check(social._current(g).stage=="booked","booking persists")
 g.back()
 g.back()
 var before=g.s.xp
 for day in range(3,43):
  g.s.day=day
  for t in [480,1020]:
   g.s.time=t
   v.update_clock(g)
   var box=g.sim.extension_state("social").inbox
   check(box[0].day==day and box[0].when==g.sim.time_label(),"daily event")
   check(box.size()<=Social.MAX_THREADS,"bounded inbox")
  if day==24:
   g.display("phone")
   g.activate("app/calendar")
   await calendar_preview(day,"_winter")
   g.back()
 check(g.s.cash==cash and g.s.xp==before and g.s.time==1020,"calendar never bills player")
 g.s.extensions={}
 check(social.unread(g)==3,"legacy save in evening")
 for job in g.sim.careers.jobs:
  var total=social.unread(g)
  for n in 2:v.emit_event(g,"shift_completed",{"job":job,"correct":1,"total":3})
  check(social.unread(g)==total+1,"one review per job and day")
  var review=g.sim.extension_state("social").inbox.front()
  check(review.has("exercise") and review.exercise.options.size()==2,"contextual review "+job)
  var xp=g.s.xp
  social._reply(g,review,0)
  social._reply(g,review,1)
  check(g.s.xp==xp+5 and social._outcome(review)==review.exercise.feedback[0],"feedback once")
 print("Social tests: ",checks," checks, failures=",errors)
 quit(1 if errors else 0)

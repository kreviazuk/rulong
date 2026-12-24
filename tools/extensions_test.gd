extends SceneTree
const Sample=preload("res://tools/sample_shift.gd")
var errors=0
var checks=0
var g
var events=[]
var used=""
var scratch=""
var installed=0
var fills=0
func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  errors+=1
  printerr("FAIL ",label)
func event_log(_game,key,what,_details):events.append([key,what])
func mark(_game,id):used=id
func test_voice(_game,line):return line=="demo"
func arrive(i):
 g.activate("spot:"+str(i))
 for n in 80:
  if g.scene_target<0:break
  g.move_player(.05,Vector2.ZERO)
  g.scene_tick(.05)
 check(g.scene_target<0,"arrival")
func press(id):
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
 for b in g.hitboxes:
  if b[1]!=id:continue
  var p=b[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(b[0]) and g.get_hit(p)==id,"visible "+id)
  g.handle_press(0,p,true)
  g.handle_press(0,p,false)
  return
 check(false,"button "+id)
func controls():
 var visual="--visual" in OS.get_cmdline_user_args()
 if visual:await press("site_more")
 else:g.activate("site_more")
 var entries=g.choices_for(0)
 var pages=g.site_pages(entries)
 var ids=entries.map(func(row):return row[1])
 var sample=ids.find("ext/cafe/sample.shift")
 var extra=ids.find("ext/cafe/extra0")
 check(pages>=2 and sample>=0 and extra==sample+1 and extra%4==0,"site overflow and first action after paging")
 for n in extra/4:
  if visual:await press("page_site:1")
  else:g.activate("page_site:1")
 check(g.site_first()=="ext/cafe/extra0","first action after paging")
 if visual:await press("ext/cafe/extra0")
 else:g.pad("confirm",true)
 check(used=="extra0","extra button or keyboard")
 if visual:
  await press("page_site:-1")
  await press("ext/cafe/sample.shift")
 else:
  g.activate("page_site:-1")
  g.activate("ext/cafe/sample.shift")
func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process_input(false)
 await process_frame
 var v=g.venues
 var t=g.sim.tasks
 check(g.testing and not g.sim.local and v.catalog.size()==15,"isolated project with 15 venues")
 installed=v.phone_apps(g).size()
 check(installed>=12 and not v.apps.has(Sample.NAME),"production apps, no sample")
 for key in ["messages","calendar","jobs","rent","bank","shop"]:check(v.apps.has(key),"phone app "+key)
 v.occurred.connect(event_log)
 v.add_voice("offline",test_voice)
 check(v.try_speech(g,"demo") and not v.try_speech(g,"fallback"),"voice override and fallback")
 v.update_clock(g)
 var before=events.size()
 v.update_clock(g)
 check(events.size()==before,"clock deduplicate")
 g.sim.advance(60)
 v.update_clock(g)
 check(events.size()==before+1 and events.back()[1]=="clock_changed","clock progression")
 for id in v.keys.size():
  var key=v.key_at(id)
  check(v.kind(id) in ["errand","market","kitchen"] and v.model_name(id)=="room"+str(id),"catalog "+key)
  check(v.add_action(key,"try","测试",mark.bind(key)),"action "+key)
  check(not v.add_action(key,"try","重复",mark.bind("invalid")),"duplicate rejected")
  check(v.add_object(key,"try","Test","测试",Vector3(0,1,1.5),mark.bind(key+"-spot")),"spot "+key)
  g.enter(id)
  check(g.choices_for(id).back()[1]=="ext/"+key+"/try","menu "+key)
  g.activate("ext/"+key+"/try")
  check(used==key,"dispatched "+key)
  g.activate("mission")
  arrive(g.pointers.size()-1)
  check(used==key+"-spot","object "+key)
  check(t.stage(id)==0 and g.s.prep==0 and g.s.cart.is_empty(),"separate gameplay")
  g.back()
  g.activate("leave")
  for tag in ["entered","activity_started","object_used","left"]:check([key,tag] in events,"event "+key+" "+tag)
  await process_frame
 g.enter(1)
 g.activate("rent")
 check(g.sim.housed() and events.count(["home","lease_signed"])==1,"in-person lease event")
 g.activate("rent")
 check(events.count(["home","lease_signed"])==1,"no duplicate lease events")
 g.activate("leave")
 check(not v.add_action("unknown","oops","?",mark),"reject typo")
 check(not v.add_app("bad","bad","missing_icon",mark),"reject incorrect icon")
 # Put the sample at a page boundary, independent of new production actions.
 for n in posmod(3-g.choices_for(0).size(),4):v.add_action("cafe","fill"+str(n),"filler",mark.bind("filler"))
 fills=posmod(-installed,g.PHONE_CAPACITY)
 for n in fills:v.add_app("fill"+str(n),"more","book",mark.bind("filler"))
 v.install(Sample.new())
 for i in 5:v.add_action("cafe","extra"+str(i),"More "+str(i),mark.bind("extra"+str(i)))
 var sim=g.sim
 scratch="user://qa-venues-"+str(Time.get_ticks_usec())+"-"+str(OS.get_process_id())+".json"
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(scratch+suffix):
   quit(2)
   return
 sim.path=scratch
 sim.local=true
 g.s.extensions["other.feature"]={"value":42}
 g.enter(1)
 g.activate("ext/cafe/sample.shift")
 check(not sim.extension_state(Sample.NAME).get("requested",false),"wrong room rejected")
 g.activate("leave")
 g.enter(0)
 await controls()
 check(g.greeting()[0].begins_with("Check the schedule"),"new greeting")
 check(not g.choices_for(0).any(func(entry):return entry[1]=="ext/cafe/sample.shift"),"eligibility")
 g.activate("mission")
 if "--visual" in OS.get_cmdline_user_args():
  await press("spot:"+str(g.pointers.size()-1))
  for n in 200:
   if g.scene_target<0:break
   await process_frame
 else:arrive(g.pointers.size()-1)
 check(sim.extension_state(Sample.NAME).get("read",false),"read schedule")
 var job=t.job(0)
 for step in job.steps:arrive(int(step[0]))
 check(sim.extension_state(Sample.NAME).get("last_task")==job.id,"job completed event")
 g.activate("site")
 g.activate("leave")
 g.activate("phone")
 if "--visual" in OS.get_cmdline_user_args():
  for n in (installed+fills)/g.PHONE_CAPACITY:await press("page_phone:1")
  await press("app/sample.shift")
  await press("back")
  await press("app/sample.shift")
  await press("screen/sample.shift/visit")
 else:
  check(v.phone_apps(g).size()==installed+fills+1,"app added")
  g.activate("app/sample.shift")
  check(g.page=="screen/sample.shift","custom screen")
  g.back()
  check(g.page=="phone","custom close")
  g.activate("app/sample.shift")
  g.activate("screen/sample.shift/visit")
 check(g.room==0 and g.page=="site","custom command")
 sim.save()
 sim.local=false
 var reopened=g.Life.new(true,scratch)
 check(reopened.extension_state(Sample.NAME).get("read",false) and reopened.extension_state("other.feature").get("value")==42,"extension save roundtrip")
 var dir=DirAccess.open("user://")
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(scratch+suffix):dir.remove(scratch+suffix)
 print("Venue tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

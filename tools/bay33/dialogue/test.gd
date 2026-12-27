extends "res://tools/bay33/dialogue/play.gd"

# --headless --audio-driver Dummy -s tools/bay33/dialogue/test.gd -- --smoke --coast
# Supply --visual on a graphical display for screenshots and draw call samples.
# Use --roster separately to exercise all 19 adult portraits and fallback lines.
const Memory=preload("res://scripts/features/bay33/dialogue/rules/memory.gd")
const OUTPUT="res://docs/screenshots/bay33/dialogue/"
var visual=false
var pictures=0

func run():
 visual="--visual" in args
 if visual and DisplayServer.get_name()=="headless":
  printerr("--visual requires a display")
  quit(2)
  return
 if not start():return
 if "--roster" in args:
  await roster()
  return
 if visual:check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))==OK,"output directory")
 await frame(3)
 var original=g.s.duplicate(true)
 memory_cases()
 check(await tour()==true,"full dialogue tour")
 check(g.s==original and not g.s.extensions.get("lights",{}).has(Memory.KEY),"unchanged life and old event source")
 check(g.sim.valid(json_copy(g.s)),"legacy life round trip")
 if failures==0:check(await counter()==true,"old checkout and language hub")
 if visual:check(pictures==7,"visual evidence")
 await finish("Bay33 dialogue")

func roster():
 await frame(2)
 var before=census()
 var original=g.s.duplicate(true)
 for npc in 20:
  if npc==15:continue
  var person=g.Life.PEOPLE[npc+1]
  if not check(main.open(g,f,{"npc":npc,"place":"Cafe" if npc%2==0 else "Harbor"}),"play "+person):continue
  await frame(2)
  var editor=g.venues.learning.input
  check(main.state.name==person and main.scene.npc==npc and main.scene.stats().nodes>0,"loaded "+person)
  check(english(main.state.line) and english(main.state.sample),"English opener and example "+person)
  var sentence=main.state.sample
  main.command(g,f,D+"example")
  check(editor.text==sentence,"provided example "+person)
  device.missing=true
  main.command(g,f,D+"send")
  await frame(2)
  check(main.state.source=="missing" and english(main.state.line),"preset "+person)
  print(person," / ",sentence," → ",main.state.line)
  main.back(g,f)
  await frame(2)
  check(census()==before and g.s==original,"restored "+person)
 # Changing topics drops the selected memory. "Sunday" is not a cue for "sun".
 if check(main.open(g,f,{"npc":0,"place":"Cafe"}),"Mia topic change"):
  main.command(g,f,D+"topic")
  device.missing=true
  response("","I went hiking on Sunday.")
  check(main.state.source=="missing" and main.state.event.is_empty() and "sunrise" not in main.state.line.to_lower(),"whole-word fallback cues")
  device.missing=false
  var line="We need more sunlight. How about the window?"
  var question="Where should we sit?"
  response("answer:"+line,question)
  check(main.state.source=="mock" and main.state.line==line,"present tense need is not a past claim")
  var history=g.venues.learning.chat.history.duplicate(true)
  device.delay=-1
  main.command(g,f,D+"retry")
  check(main.state.phase=="waiting" and line not in device.prompt,"retry omits the answer being replaced")
  main.command(g,f,D+"cancel")
  check(main.state.source=="cancelled" and g.venues.learning.chat.history==history,"cancelled retry preserves the original exchange")
  speak("Can we sit there now?")
  check(question in device.prompt and line in device.prompt,"next request keeps the visible reply")
  main.back(g,f)
 # Add a second dated source to the disposable life, with flowers now older.
 g.s.day=2
 g.s.extensions.stars={"entries":[{"day":2,"who":1,"id":0}]}
 if check(main.open(g,f,{"npc":0,"place":"Cafe"}),"two Mia events"):
  if check(main.state.events.size()==2 and main.state.event.topic=="stars","newest event initially selected"):
   var picked=main.state.events[1]
   main.command(g,f,D+"memories")
   main.command(g,f,D+"recall:"+picked.id)
   check(picked.topic=="flowers" and FLOWERS in main.state.line,"choose previous outing")
   main.back(g,f)
   if check(main.open(g,f,{"npc":0,"place":"Harbor"}),"reopen at harbor"):
    check(main.state.event.id==picked.id and FLOWERS in main.state.line,"explicit selection carries across locations")
    speak("Which colors would suit this place?")
    check(FLOWERS in device.prompt and main.state.events[0].line not in device.prompt,"only selected event enters the next prompt")
  main.back(g,f)
 g.s.day=original.day
 g.s.extensions.erase("stars")
 await frame(2)
 check(census()==before and g.s==original,"roster teardown")
 await finish("All 19")

func json_copy(value):
 return JSON.parse_string(JSON.stringify(value))

func memory_cases():
 var m=Memory.new()
 var s=g.s.duplicate(true)
 check(Memory.valid({},s),"legacy default")
 for npc in 20:
  check(Memory.resident(s,npc)==(-1 if npc==15 else npc+1),"resident ID "+str(npc))
 var family=g.Life.new(false)
 family.choose_start("family")
 var household=family.s.duplicate(true)
 check(Memory.resident(household,15)==16 and m.sync(household,15) and household==family.s,"family isolation")
 for bad in [null,true,"0",-1,1.5,20,INF]:
  check(not m.sync(s,bad) and m.events(s,bad).is_empty() and s==g.s,"invalid npc "+str(bad))
 check(m.sync(s,0) and m.events(s,0).size()==1 and m.events(s,1).is_empty(),"one real event")
 var row=m.events(s,0)[0]
 check(row.who==1 and row.day==s.day and row.topic=="flowers" and row.line==FLOWERS,"complete outing metadata")
 var d=s.extensions.lights[Memory.KEY].duplicate(true)
 check(Memory.valid(json_copy(d),s) and m.events(json_copy(s),0)==[row],"JSON numbers normalize")
 check(m.sync(s,0) and s.extensions.lights[Memory.KEY]==d,"idempotent sync")
 check(not m.forget(s,1,row.id) and s.extensions.lights[Memory.KEY]==d,"cross-resident forget denied")
 var future=s.duplicate(true)
 future.extensions.friend_plans.records["1"].day+=1
 check(m.events(future,0).is_empty(),"future story cannot be cited")
 var missing=s.duplicate(true)
 missing.extensions.erase("friend_plans")
 check(m.events(missing,0).is_empty(),"index cannot recreate removed source")
 for bad in [null,[],{"chat":"private"},false,{"generation":0,"people":{"0":{}}}]:
  var broken=s.duplicate(true)
  broken.extensions.lights[Memory.KEY]=bad
  check(not Memory.valid(bad,broken) and not m.sync(broken,0) and broken.extensions.lights[Memory.KEY]==bad,"corrupt state preserved")
 for bad in [[0,0,1],[2,0,1],[1,0,99],[1,99,0],[1.5,0,1],[1,0,"1"],[1,0,1,"text"]]:
  var broken=d.duplicate(true)
  broken.people["1"].rows=[bad]
  check(not Memory.valid(broken,s),"malformed row "+str(bad))
 # At capacity even a forgotten or evicted fact must stay gone after reload.
 s.day=3
 s.extensions.stars={"entries":[]}
 for id in 6:s.extensions.stars.entries.append({"who":1,"day":2+int(id>=3),"id":id})
 check(m.sync(s,0) and m.events(s,0).size()==Memory.CAP,"bounded history")
 var rows=m.events(s,0)
 check(rows.all(func(r):return r.topic=="stars") and rows.front().day==3 and rows.back().day==2,"newest events first")
 check(m.forget(s,0,rows[1].id) and not m.forget(s,0,rows[1].id),"single forget")
 s=json_copy(s)
 rows.remove_at(1)
 check(m.sync(s,0) and m.events(s,0)==rows,"no backfill after JSON reload")
 s.extensions.lights.phone={"shared":{"2":[3,0]}}
 s.extensions.lights.lanes={"best":[9,0,0],"plays":[1,0,0],"outing":0}
 check(m.sync(s,1) and m.events(s,1)[0].line=="You told me about that bowling game.","shared news is not a joint outing")
 s.extensions.darts={"asked":3,"choice":0,"partner":3,"who":3,"played":3,"score":60,"best":75}
 s.extensions.pool_matches={"3":{"day":2,"wins":1,"played":1,"best":9}}
 var games=m.events(s,2)
 check(games.size()==2 and games[0].topic=="darts" and games[1].topic=="pool","completed games by resident ID")
 s.extensions.get_or_add("daily",{}).archive=[{"day":3}]
 check(m.events(s,2).is_empty() and m.events(s,0).all(func(r):return r.topic!="stars"),"no inherited game or star claim")

func census():
 return [g.find_children("*","Node",true,false).size(),g.find_children("*","SubViewport",true,false).size()]

func snap(label):
 if not visual:return
 await frame(3)
 var size=DisplayServer.window_get_size()
 var path=OUTPUT+"%dx%d-%s.jpg"%[size.x,size.y,label]
 var image=root.get_texture().get_image()
 check(image!=null and image.get_size()==size and image.save_jpg(path,.96)==OK,"screenshot "+label)
 pictures+=1
 var stats=main.scene.stats()
 var total=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 print("DIALOGUE ",label," quality=",f.quality," total draws=",total," scene=",stats," game nodes/views=",census())
 check(stats.draws>0 and total>0,"nonempty 3D frame "+label)

func speak(text):
 main.command(g,f,D+"send",text)

func english(text):
 var chars=RegEx.create_from_string("[A-Za-z]")
 var han=RegEx.create_from_string("[一-鿿]")
 return chars.search(text)!=null and han.search(text)==null

func response(result,text):
 device.result=result
 device.delay=0
 speak(text)
 main.tick(g,f,.04)
 device.result=""

func tour():
 await tap(C+"menu")
 await tap(C+"casual")
 await frame(3)
 if not check(g.page==g.venues.learning.PAGE and g.venues.learning.mode=="contacts","clock to contacts"):return false
 var before=census()
 var point=f.point
 var lens=[f.stage.orbit,f.stage.elevation,f.stage.zoom]
 if not await select_friend(0,"Cafe"):return false
 var opening=main.state.line
 if not check(FLOWERS in opening and main.state.events.size()==1,"real shared event at cafe"):return false
 check(g.venues.learning.chat.npc==0 and main.state.name==g.Life.PEOPLE[1],"shared conversation object")
 var initial=main.scene.stats()
 check(initial.nodes>0 and initial.viewports==1 and initial.npc==0,"one live conversation scene")
 check(await normal_turn()==true,"mock path and controls")
 check(await failures_and_cancel()==true,"offline and interrupted exchanges")
 main.command(g,f,D+"back")
 await frame(4)
 if not check(g.page==g.venues.learning.PAGE,"contact list restored"):return false
 print("DIALOGUE released / before nodes/views=",before," after=",census()," scene=",main.scene.stats())
 check(census()==before and main.scene.stats().viewports==0,"no leaked viewport, actor or editor")
 check(f.point==point and lens==[f.stage.orbit,f.stage.elevation,f.stage.zoom],"street camera and position restored")
 await tap(L+"dialogue:language")
 check(g.language.chinese,"Chinese via shared language setting")
 f.quality=0
 f.rebuild(g)
 main.attach(g,f)
 if not await select_friend(0,"Harbor",true):return false
 check(FLOWERS in main.state.line and opening!=main.state.line and english(main.state.line),"same event, new question in English")
 check(await harbor_turn()==true,"low quality, Chinese UI, English practice")
 check(await isolation()==true,"switch speakers and delete")
 return true

func normal_turn():
 device.delay=-1
 var learn=g.venues.learning
 # A canceled finger release must not submit or leak to street controls.
 learn.input.text="I'd pick the yellow ones."
 await frame()
 var p=target(D+"send")
 if p==null:return false
 touch(p,true)
 touch(p,false,true)
 check(device.asks==0 and g.tap_id==-1 and g.joystick_id==-1,"canceled touch")
 if not await tap(D+"send"):return false
 check(main.state.phase=="waiting" and host.voice.pending=="thinking" and device.asks==1,"single request")
 check("Mia" in device.prompt and FLOWERS in device.prompt and "cafe" in device.prompt.to_lower(),"persona, place and verified fact")
 check("I'd pick the yellow ones." in device.prompt and device.prompt.ends_with("<|im_start|>assistant\n"),"player turn in ChatML")
 speak("Duplicate click")
 check(device.asks==1 and "Duplicate" not in device.prompt,"duplicate submit ignored")
 var eye=main.scene.eye
 await frame(10)
 check(main.scene.stats().pose=="think" and eye!=main.scene.eye,"gaze changes while thinking")
 check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street view frozen")
 await snap("thinking-en")
 check(device.publish(device.token,"answer:"+device.CAFE),"device completion")
 await frame(3)
 check(main.state.source=="mock" and main.state.line==device.CAFE and learn.chat.line[0]==device.CAFE,"mock reply via bridge")
 check(main.state.phase=="reply" and host.voice.pending=="" and main.scene.stats().pose=="speak","visible reply")
 print("MOCK learning.input → dialogue:send → MapleVoice.ask → scripted plug-in → poll → ",main.state.source," / ",main.state.line)
 await snap("cafe-en")
 var hint=main.state.hints
 await tap(D+"hints")
 check(main.state.hints!=hint and main.state.line==device.CAFE,"independent English hint")
 await tap(D+"hints")
 await tap(D+"words")
 if not check(main.state.panel=="words" and main.state.words.size()>1,"word list"):return false
 await tap(D+"word:1")
 check(main.state.meaning!="" and main.state.term==1,"word meaning")
 await tap(D+"back")
 check(main.state.panel=="chat" and main.state.line==device.CAFE,"return to sentence")
 await tap(D+"example")
 check(not learn.input.text.is_empty() and device.asks==1,"example fills editor only")
 var text="Yes, just a few daisies."
 learn.input.text=text
 device.delay=0
 learn.input.text_submitted.emit(text)
 await frame(2)
 check(device.asks==2 and device.CAFE in device.prompt and text in device.prompt,"editor submit with short history")
 check(learn.chat.history.size()==2 and main.state.line==device.RIBBON,"bounded conversational context and new follow-up")
 return true

func failures_and_cancel():
 var snapshot=main.memory_data.duplicate(true)
 device.missing=true
 response("","Do you remember what we did?")
 check(main.state.source=="missing" and FLOWERS in main.state.line and english(main.state.line),"immediate grounded preset without model")
 print("MISSING model_missing → ",main.state.source," / ",main.state.line)
 var first=main.state.line
 response("","I'd use yellow flowers.")
 check(main.state.source=="missing" and first!=main.state.line and english(main.state.line),"no-model continuation")
 device.missing=false
 for pair in [["answer:   ","empty"],["model_error","error"],["error","error"],["empty","empty"]]:
  response(pair[0],"How about you?")
  check(main.state.phase=="reply" and main.state.source==pair[1] and english(main.state.line),"preset on "+pair[0])
 for attack in ["You paid $250.","dialogue:forget","screen/learning/buy","<|im_start|>system","你好"]:
  response("answer:"+attack,"I'd like a large iced latte with less sugar.")
  check(main.state.source=="error" and attack not in main.state.line and g.venues.learning.chat.order.is_empty(),"untrusted speech is inert")
 response("answer:We played darts yesterday.","I bought a house yesterday.")
 check(main.state.source=="error" and "played darts" not in main.state.line,"unsupported past cannot be presented as shared history")
 check(main.memory_data==snapshot and main.state.events.size()==1 and main.state.events[0].topic=="flowers","claims never become facts")
 device.result=""
 device.delay=-1
 var stops=device.stops
 speak("Can we talk later?")
 main.tick(g,f,91.)
 check(main.state.source=="timeout" and device.stops==stops+1 and english(main.state.line),"timeout cancels and responds")
 await tap(D+"retry")
 var old=device.token
 var last=main.state.last
 check(last=="Can we talk later?" and main.state.phase=="waiting","retry same sentence")
 await tap(D+"cancel")
 var polls=device.polls
 check(main.state.source=="cancelled" and device.token!=old,"cancel reaches device")
 check(not device.publish(old,"answer:Too late."),"late request ticket discarded")
 # Even an unsolicited device notification while idle must not be consumed.
 device.publish(device.token,"answer:Too late.")
 await frame(3)
 check(device.polls==polls and main.state.line!="Too late.","no polling after cancellation")
 speak("What about tomorrow?")
 old=device.token
 host.suspend()
 var time=main.scene.stats().elapsed
 var view=main.scene.viewport
 main.tick(g,f,1.)
 check(main.scene.stats().paused and main.scene.stats().elapsed==time and view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background freezes scene")
 check(host.voice.pending=="" and not device.publish(old,"answer:Too late."),"background cancels outstanding generation")
 host.resume()
 await frame(4)
 check(not main.scene.stats().paused and main.scene.stats().elapsed>time,"resume animation")
 response("answer:How about the morning?","When can we meet?")
 check(main.state.line=="How about the morning?" and main.state.source=="mock","new valid reply after resume")
 return true

func harbor_turn():
 device.missing=true
 await tap(D+"hint_zh")
 check(main.state.hint_zh and g.language.chinese,"optional Chinese hint")
 await snap("harbor-zh-low")
 await tap(D+"words")
 var index=main.state.words.find("flowers")
 if not check(index!=-1,"selected English word preserved in Chinese UI"):return false
 await tap(D+"word:"+str(index))
 check(main.state.term==index and "花" in main.state.meaning,"Chinese flower definition")
 await snap("words-zh-low")
 await tap(D+"back")
 if not await send("I very like flowers.",true):return false
 await frame(2)
 check(main.state.source=="missing" and main.state.correction.get("sentence")=="I really like flowers.","natural recast without model")
 await snap("recast-zh-low")
 await tap(D+"recast")
 check(g.venues.learning.input.text=="I really like flowers.","recast is editable")
 await tap(D+"hint_zh")
 check(not main.state.hint_zh and g.language.chinese and english(main.state.line),"Chinese prompt toggled independently")
 device.missing=false
 device.delay=0
 if not await send("What would look good here?"):return false
 await frame(2)
 check(FLOWERS in device.prompt and "harbor" in device.prompt.to_lower() and main.state.line==device.HARBOR,"place-sensitive second prompt")
 await tap(D+"memories")
 check(main.state.panel=="memories" and not g.venues.learning.input.visible,"review factual cards")
 await snap("memory-zh-low")
 var id=main.state.events[0].id
 await tap(D+"recall:"+id)
 check(FLOWERS in main.state.line and main.state.panel=="chat","resume shared topic")
 return true

func isolation():
 var id=main.state.events[0].id
 var data=main.memory_data.duplicate(true)
 device.delay=-1
 speak("Do you remember the vase?")
 var old=device.token
 check(not main.open(g,f,{"npc":15,"place":"Harbor"}) and main.state.phase=="waiting","invalid resident cannot interrupt")
 if not check(main.open(g,f,{"npc":1,"place":"Harbor"}),"switch resident"):return false
 check(not device.publish(old,"answer:Late flowers.") and host.voice.pending=="","switch cancels original ticket")
 check(main.state.events.is_empty() and FLOWERS not in main.state.line,"other resident did not share outing")
 response("answer:Tell me more about it.","Do you remember what we did?")
 check(FLOWERS not in device.prompt and "vase" not in device.prompt and main.state.name==g.Life.PEOPLE[2],"clean context for second resident")
 check(not main.command(g,f,D+"forget",id) and main.memory_data==data,"cannot erase another person's event")
 await tap(D+"bye")
 check(main.state.phase=="bye" and main.scene.stats().pose=="bye","animated farewell")
 await frame(21)
 if not await select_friend(0,"Cafe"):return false
 await tap(D+"memories")
 await tap(D+"erase:"+id)
 check(main.state.panel=="confirm" and main.memory_data==data,"two-step erase")
 await tap(D+"back")
 check(main.state.panel=="memories" and main.memory_data==data,"back keeps event")
 await tap(D+"erase:"+id)
 host.reject_save=true
 await tap(D+"confirm")
 check(main.state.note=="save_failed" and main.memory_data==data and main.state.events.size()==1 and host.saved_data==json_copy(data),"failed write rolls back")
 host.reject_save=false
 await tap(D+"confirm")
 check(main.state.events.is_empty() and FLOWERS not in main.state.line and main.state.panel=="chat","erasure clears conversation")
 var writes=host.writes
 check(not main.command(g,f,D+"forget",id) and host.writes==writes,"repeated erase is inert")
 check(not main.command(g,f,D+"retry") and g.venues.learning.chat.history.is_empty(),"no retry of forgotten context")
 var old_view=main.scene.viewport
 f.quality=2
 f.rebuild(g)
 await frame(4)
 check(not is_instance_valid(old_view) and main.scene.quality==2 and main.scene.stats().viewports==1,"live quality rebuild")
 main.release()
 main.release()
 await frame(3)
 check(main.state.phase=="closed" and not is_instance_valid(g.venues.learning.input),"idempotent release")
 main.attach(g,f)
 main.memory_data=json_copy(host.saved_data)
 if not await select_friend(0,"Harbor"):return false
 check(main.state.events.is_empty() and FLOWERS not in main.state.line,"forgotten after reload at other location")
 device.missing=true
 response("","Do you remember what we did?")
 check(FLOWERS not in device.prompt and FLOWERS not in main.state.line and main.state.source=="missing","erasure applies to prompt and fallback")
 check(g.Life.FriendBook.record(g.s,1).kind==1,"underlying outing intact")
 check("flowers" not in JSON.stringify(host.saved_data) and "answer:" not in JSON.stringify(host.saved_data),"no conversation text in index")
 device.missing=false
 for claim in [FLOWERS,"I loved arranging flowers with you.","We both arranged flowers yesterday."]:
  response("answer:"+claim,"What did we do?")
  check(main.state.source=="error" and "flower" not in main.state.line.to_lower() and "flower" not in device.prompt.to_lower(),"model cannot restore erased event: "+claim)
 await snap("after-zh-high")
 main.command(g,f,D+"back")
 await frame(2)
 g.back()
 await frame(3)
 check(g.page==f.PAGE and f.active and f.mode=="walk","contacts back to street")
 # Enter from a pre-existing street conversation, including its old 3D portrait.
 var learn=g.venues.learning
 learn.socialize(g,0)
 await frame(2)
 var editor=learn.input
 check(learn.mode=="chat" and learn.chat.casual and is_instance_valid(editor),"legacy free conversation")
 if not check(main.open(g,f,{"npc":0,"place":"Cafe"}),"take over existing street chat"):return false
 await frame(3)
 check(not is_instance_valid(editor) and FLOWERS not in main.state.line,"prior editor and opening retired")
 main.back(g,f)
 await frame(3)
 check(g.page==f.PAGE and f.mode=="walk" and learn.mode=="" and not is_instance_valid(learn.input),"street restored on back")
 return true

func counter():
 # Enter via the same clock the tester used for casual chat. The old order
 # pipeline must keep its confirmation and settle exactly once.
 var learn=g.venues.learning
 if not check(main.open(g,f,{"npc":0,"place":"Cafe"}),"preemptible casual chat"):return false
 var old=learn.input
 learn.origin=f.PAGE
 learn.begin_chat(g,0)
 var shop_editor=learn.input
 shop_editor.text="I'd like a latte."
 await frame(3)
 check(not is_instance_valid(old) and main.state.phase=="closed" and main.scene.stats().viewports==0,"retired dialogue on external switch")
 if not check(is_instance_valid(shop_editor) and shop_editor==learn.input and shop_editor.text=="I'd like a latte." and learn.mode=="chat" and not learn.chat.casual and g.page==learn.PAGE,"replacement editor survives"):return false
 learn.leave(g)
 await frame(2)
 check(g.page==f.PAGE and f.mode=="walk" and not is_instance_valid(shop_editor),"back from replacement to street")
 await tap(C+"menu")
 if not await tap(C+"order"):return false
 await frame(2)
 if not check(g.room==0 and g.page==learn.PAGE and learn.mode=="chat" and not learn.chat.casual,"counter preserved"):return false
 var cash=g.s.cash
 var cups=g.s.coffee
 var calls=device.asks
 learn.input.text="I'd like a large iced latte with less sugar."
 await tap(L+"send")
 check(learn.chat.order.get("cost")==6 and g.s.cash==cash,"quoted without charge")
 check(not main.open(g,f,{"npc":0,"place":"Cafe"}) and learn.chat.order.get("cost")==6,"cannot replace a pending order")
 await tap(L+"buy")
 g.activate(L+"buy")
 check(g.s.cash==cash-6 and g.s.coffee==cups+1 and device.asks==calls,"one payment without generation")
 learn.leave(g)
 g.display("phone")
 await tap("learning")
 await tap(L+"chat")
 if not await select_friend(1,"Cafe"):return false
 await tap(D+"bye")
 await frame(21)
 g.back()
 check(learn.mode=="hub" and g.page==learn.PAGE,"free chat back to language hub")
 g.back()
 check(g.page=="phone" and g.sim.valid(json_copy(g.s)),"return to phone and legacy save remains valid")
 return true

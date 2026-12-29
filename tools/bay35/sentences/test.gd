extends "res://tools/bay35/sentences/play.gd"

const Rules = preload("res://scripts/features/bay35/sentences/rules/round.gd")
const Lesson = preload("res://scripts/features/bay35/sentences/lesson.gd")
const Book = preload("res://scripts/features/word_park_book.gd")
var folder = ""
var shots = 0
var peak = 0

func run():
 visual = "--visual" in flags
 if not await setup(true):return
 if visual:
  var size = DisplayServer.window_get_size()
  folder = "res://docs/screenshots/bay35/sentences/%dx%d/" % [size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) == OK,"local screenshots directory")
 var words = book.words.duplicate(true)
 f.quality = 1
 var complete = await tour()
 if complete and headless:
  root.content_scale_size = Vector2i(1000,750)
  await frames(3)
  if await route("back") and await route(PARK+"exit"):
   complete = await tour()
  else:complete = false
 if complete:
  catalog()
  source_coverage()
  complete = await practice()
 check(complete == true,"full review and practice tour")
 check(book.words == words and snapshot() == record,"no edits to original words, study record, rewards or checkpoint")
 if complete:await restart()
 if visual:check(shots >= 6 and peak > 0,"real rendered evidence")
 print("Sentences captures=",shots," peak sampled draw calls=",peak)
 await finish("Sentences tests")

func snap(label):
 var a = g.quest.hunt
 if a:
  var boxes = []
  for id in a.hot:
   var r = a.hot[id]
   check(id.begins_with("sentences:") and r.has_area() and a.bounds.grow(.5).encloses(r),"inside "+label+" "+id)
   check(not boxes.any(func(other):return other.intersects(r)),"no overlap "+label+" "+id)
   boxes.append(r)
  print("Sentences layout ",label," size=",a.bounds.size," hot=",boxes.size()," lang=","zh" if g.language.chinese else "en")
 if not visual:return
 await frames(4)
 var image = root.get_texture().get_image()
 var name = label+("-zh" if g.language.chinese else "-en")
 var calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var tris = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 var viewport = g.quest.hunt.scene.viewport if g.quest.hunt else f.stage.viewport
 var stage_calls = viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var shadows = viewport.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 if g.quest.hunt:peak = maxi(peak,calls)
 print("Sentences render ",name," q=",f.quality," ",image.get_size()," viewport=",viewport.size,
   " calls=",calls," stage=",stage_calls," shadows=",shadows," primitives=",tris," [nodes, views]=",stats())
 check(image.get_size() == DisplayServer.window_get_size() and image.save_jpg(folder+name+".jpg",.94) == OK,"capture "+name)
 shots += 1

func catalog():
 var rules = Rules.new()
 var rows = rules.catalog(book)
 var ids = {}
 var seen = {}
 check(book.words.size() == 4866 and book.levels.size() == 561 and park.regions.size() == 4866,"original park and picture index counts")
 for row in rows:
  check(not seen.has(row.id) and rules.judge(row,row.answer).ok,"distinct, solvable "+row.id)
  seen[row.id] = true
  for id in row.ids:
   ids[id] = true
   var word = book.words[id]
   check(word[0] == id and word[2] == park.regions[id][0] and word in book.levels[book.owner[id]].words,"indexed sense "+id)
  for invalid in [[],["Put","the cup","somewhere","the box"],[null],row.answer+row.answer]:
   var invalid_result = rules.judge(row,invalid)
   check(not invalid_result.ok and invalid_result.steps.is_empty(),"reject unsupported or repeated input "+row.id)
 print("Sentences catalogue tasks=",rows.size()," original senses=",ids.size())
 check(seen.size() >= 30 and ids.size() >= 36,"catalog coverage")
 for room in ["kitchen","classroom","beach"]:
  var first = rules.build(book,room,[])
  var fallback = rules.build(book,room,[LEGACY])
  check(first.size() == 5 and first == fallback,"unknown IDs use beginner set in "+room)
  for row in fallback:check(row.room == room and ABSTRACT not in row.ids and LEGACY not in row.ids,"no invented ID")
  var custom = rules.build(book,room,[ABSTRACT,LEGACY])
  var first_card = custom[0]
  check(custom.size()==5 and first_card.ids==[ABSTRACT] and first_card.steps[0].label=="Spell your name" and rules.judge(first_card,first_card.answer).ok,"use actual abstract phrase in "+room)
 for pair in [["kitchen","055-005","077-026"],["beach","219-008","243-011"]]:
  var word = book.words[pair[1]]
  var other = book.words[pair[2]]
  check(word[2] == other[2] and word[3] != other[3] and ids.has(pair[1]) and not ids.has(pair[2]),"distinguish homonym "+word[2])
  var focused = rules.build(book,pair[0],[pair[2],pair[1]])
  check(pair[1] in focused[0].ids and pair[2] not in focused[0].ids,"prioritize exact original ID")
 var tasks = rules.build(book,"kitchen",[CUP])
 check(rules.judge(tasks[0],["Place","the cup","into","the box"]).ok,"accept equivalent placement")
 var reverse = rules.judge(tasks[1],["Move","the cup","next to","the basket","then","put","the apple","in","the basket"])
 check(reverse.code == "order" and reverse.steps.size() == 2 and reverse.steps[0].item == "cup","wrong order is still a visible sequence")
 var plural = rules.judge(tasks[2],["Put","two","apple","in","the basket"])
 var single = rules.judge(tasks[2],["Put","one","apple","in","the basket"])
 check(plural.code == "number" and plural.steps.is_empty() and single.code == "number" and single.steps[0].count == 1,"agreement error versus wrong count")
 check(rules.judge(tasks[3],["Hand","Mia","the spoon"]).ok,"accept double-object construction")

func source_coverage():
 var source = Book.new()
 source.load_catalog()
 var lesson = Lesson.new()
 var plans = {}
 for level in source.levels:
  lesson.read_source({"book":source,"cards":level.words,"review":false,"spoken":-1})
  if not check(lesson.plan(source,lesson.room),"plan "+str(level.words[0][0])):return
  var signature = " / ".join(lesson.tasks.map(func(row):return row.target))
  plans[signature] = true
  var linked = 0
  for row in lesson.tasks:
   if row.ids.any(func(id):return id in lesson.source_ids):linked += 1
   check(lesson.rules.judge(row,row.answer).ok,"solvable "+row.id)
   if not row.has("card_tiles"):continue
   var label = source.words[row.ids[0]][source.EN]
   check(row.steps[0].label==label and row.target.contains("“"+label+"”"),"physical card carries the original term "+row.id)
   for token in row.bank:
    if token==row.answer[1] or not row.card_tiles.has(token.to_lower()):continue
    var wrong = row.answer.duplicate()
    wrong[1] = token
    var v = lesson.rules.judge(row,wrong)
    check(not v.ok and v.code=="object" and v.bad==1 and v.steps[0].label!=label,"wrong label changes the animation "+row.id)
  check(linked>=3,"at least three relevant tasks "+signature)
  lesson.round_index += 1
  lesson.plan(source,lesson.room)
  check(signature!=" / ".join(lesson.tasks.map(func(row):return row.target)),"refresh on replay "+signature)
 print("Sentences unique lesson plans=",plans.size()," levels=",source.levels.size())
 check(plans.size()==source.levels.size(),"every initial level has a distinct set of prompts")
 var preview = {"book":source,"cards":[source.words[CUP],source.words[ABSTRACT]],"review":false,"spoken":1}
 lesson.read_source(preview)
 lesson.plan(source,lesson.room)
 check(lesson.task.ids==[ABSTRACT],"start with the tapped phrase")
 preview.spoken = -1
 source.progress.missed = {ABSTRACT:1}
 lesson.read_source(preview)
 lesson.plan(source,lesson.room)
 check(lesson.task.ids==[ABSTRACT],"prioritize a missed phrase over a familiar prop")

func drag(p,id=4):
 var event = InputEventScreenDrag.new()
 event.position = p
 event.index = id
 root.push_input(event,true)

func key(code,shift=false):
 var event = InputEventKey.new()
 event.keycode = code
 event.shift_pressed = shift
 event.pressed = true
 root.push_input(event,true)
 event.pressed = false
 root.push_input(event,true)
 await frames()

func gestures(a):
 var p = a.field.get_center()
 var angle = a.scene.yaw
 tap(p)
 touch(p,true)
 drag(p+Vector2(58,12))
 touch(p+Vector2(58,12),false)
 await frames()
 check(not is_equal_approx(a.scene.yaw,angle) and a.chunks.is_empty() and a.history.is_empty(),"orbit cannot submit")
 var first = a.task.answer[0]
 var point = button("pick:"+str(a.task.bank.find(first)))
 if point == null:return false
 touch(point,true)
 touch(point,false,4,true)
 check(a.finger < 0 and a.chunks.is_empty(),"cancelled touch")
 touch(point,true,2)
 touch(point,true,3)
 touch(point,false,3)
 check(a.finger == 2 and a.chunks.is_empty(),"ignore a second pointer until release")
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 await frames(3)
 check(a.paused and a.finger < 0 and a.scene.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,"pause clears gesture and freezes viewport")
 var disk = JSON.parse_string(FileAccess.get_file_as_string(slot)).state
 var anchor = disk.extensions.coast_position.street
 check(snapshot() == record and g.sim.saved and disk.extensions.word_park == record[0] and Vector2(anchor[0],anchor[1]).distance_to(f.point)<.001,"background save keeps the real street and Word Park progress")
 touch(point,false,2)
 tap(point)
 g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 await frames(3)
 check(not a.paused and a.chunks.is_empty() and a.scene.viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED,"resume without stale taps")
 touch(point,true)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 check(a.paused and a.finger < 0,"focus loss cancels the active pointer")
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 await frames()
 touch(point,false)
 check(not a.paused and a.chunks.is_empty(),"foreground cannot finish a stale press")
 touch(point,true)
 for i in 12:a.tick(g,.05)
 touch(point,false)
 await frames()
 check(a.chunks.is_empty() and a.last_spoken.to_lower() == first.to_lower(),"long press speaks without editing")
 await key(KEY_R)
 check(a.last_spoken == a.task.target,"keyboard sentence replay")
 if not await assemble(a.task.answer.slice(0,2)):return false
 var left = button("slot:0")
 var right = button("slot:1")
 if left == null or right == null:return false
 touch(left,true)
 drag(right)
 touch(right,false)
 await frames()
 check(a.chunks == [a.task.answer[1],first],"drag to reorder")
 if a.selected != 1:
  if not await press("slot:1"):return false
 await key(KEY_LEFT,true)
 check(a.chunks == a.task.answer.slice(0,2) and a.selected == 0,"keyboard reordering")
 await key(KEY_RIGHT)
 check(a.selected == 1,"keyboard cursor")
 if not await press("clear"):return false
 var click = InputEventMouseButton.new()
 click.position = point
 click.button_index = MOUSE_BUTTON_LEFT
 for down in [true,false]:
  click.pressed = down
  root.push_input(click,true)
 await frames()
 check(a.chunks == [first],"mouse picks one word")
 if not await press("run"):return false
 check(not a.verdict.ok and a.verdict.steps.is_empty() and not a.scene.busy,"incomplete sentence cannot move props")
 return await press("clear")

func practice():
 if not await route("back") or not await route(PARK+"resume"):return false
 if not check(park.mode == "preview" and not park.review and book.missed_count == 2,"back to real lesson"):return false
 for id in ["wordhunt:open","start","speak:0"]:
  check(g.hitboxes.any(func(pair):return pair[1] == PARK+id),"original control "+id)
 if not await route(PARK+"speak:0"):return false
 for config in [["classroom",0],["beach",2]]:
  f.quality = config[1]
  if not await enter():return false
  var a = g.quest.hunt
  if not await press("room:"+config[0]) or not await press("start"):return false
  if not check(a.phase == "build" and a.room == config[0] and not a.review,"lesson context "+config[0]):return false
  if f.quality == 0:
   if not await gestures(a):return false
   if not await press("mute"):return false
   check(a.muted,"complete low quality round without sound")
  elif not await press("language"):return false
  await snap(config[0])
  for i in 5:
   if not await solve(a):return false
  check(a.phase == "result" and a.history.size() == 5,"five completed on quality "+str(f.quality))
  if not await press("again"):return false
  await key(KEY_ESCAPE)
  if not await restored(a):return false
 return true

func restart():
 var door = f.point
 g.sim.save()
 await unload()
 await launch()
 check(g.sim.source == "primary" and g.s.extensions.word_park == record[0] and g.s.cash == record[2] and g.s.pay == record[3],"cold restart preserves scores and money")
 if f.mode == "home":f.leave_home(g)
 await frames(3)
 check(is_instance_valid(f.stage) and f.mode == "walk" and f.stage.can_stand(f.point,f.heading) and f.point.distance_to(door) < .02,"cold restart at reachable original gate")

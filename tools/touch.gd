extends SceneTree
var g
var taps=0
var failed=false
func _init():run.call_deferred()
func expect(condition,text):
 if not condition:
  failed=true
  printerr("FAIL ",text)
func tap(action):
 # Occluded windows may have no frame_post_draw signal on macOS.
 if "--draw-steps" in OS.get_cmdline_user_args():
  g.ui.queue_redraw()
  await process_frame
  await process_frame
  RenderingServer.force_draw(false)
 else:await RenderingServer.frame_post_draw
 for hit in g.hitboxes:
  if hit[1]!=action:continue
  var p=hit[0].get_center()
  expect(g.get_hit(p)==action,"overlap: "+action)
  expect(Rect2(Vector2.ZERO,g.view).encloses(hit[0]),"outside viewport: "+action)
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=0
   e.position=p
   e.pressed=down
   g._input(e)
  taps+=1
  return
 expect(false,"missing "+action+" on "+g.page)
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # Inject only the synthetic touches below. Never use keyboard or mouse input from other work.
 g.set_process_input(false)
 await process_frame
 await tap("use")
 await tap("apply")
 for j in 3:
  await tap("answer:"+str(g.options.find(3)))
  await tap("next")
 await tap("resultback")
 await tap("work")
 for j in 3:
  for i in 4:await tap("mix:"+str(i*2+g.recipe[i]))
  await tap("serve")
  await tap("serve")
 expect(g.s.cash==554 and g.s.shift==1,"touch orders")
 await tap("resultback")
 await tap("leave")
 await tap("phone")
 await tap("settings")
 await tap("recall")
 await tap("save")
 await tap("map")
 await tap("go:6")
 for j in 460:
  if g.room==6:break
  await process_frame
 expect(g.room==6,"arrive school")
 await tap("duo")
 expect(g.parent_mode,"parent first")
 await tap("hide")
 await tap("answer:"+str(g.options.find(3)))
 await tap("next")
 expect(not g.parent_mode and g.s.talk==0,"child answers")
 expect(g.hidden,"recall")
 await tap("hide")
 await tap("answer:"+str(g.options.find(3)))
 await tap("next")
 await tap("back")
 await tap("leave")
 await tap("phone")
 await tap("book")
 await tap("review:0")
 expect(g.conversation==15 and g.hidden,"review family")
 await tap("back")
 await tap("back")
 await tap("back")
 expect(g.page=="" and g.s.talk==1,"return")
 print("Touch test ",g.view," taps=",taps," failed=",failed)
 quit(int(failed))

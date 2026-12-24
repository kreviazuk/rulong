extends SceneTree
var g
var errors=0
var taps=0
func _init():run.call_deferred()
func check(pass_,message):
 if pass_:return
 printerr("FAIL ",message," - ",g.page,"/",g.room)
 errors+=1
 if errors>=6:quit(1)
func tap(id):
 await render_frame()
 var box=null
 for b in g.hitboxes:
  if b[1]==id:
   box=b[0]
   break
 if box==null:
  check(false,"missing "+id)
  return
 var p=box.get_center()
 check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(box),"overlap "+id)
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=0
  e.position=p
  e.pressed=down
  g._input(e)
 taps+=1
 if taps<=5:print("Click ",id," -> ",g.room," ",g.page," target ",g.auto_scene," ",g.auto_id," ",g.pos)
func wait_for_walk():
 for n in 540:
  if g.path.is_empty() and g.scene_target<0 and g.auto_scene<0:return
  await process_frame
 check(false,"finish walk")
func spot(i):
 await tap("spot:"+str(i))
 await wait_for_walk()
 await process_frame
func snap(id):
 if "--quick" in OS.get_cmdline_user_args():return
 await create_timer(.27).timeout
 await render_frame()
 root.get_texture().get_image().save_png("res://output/"+id+".png")
func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 # Inject only the synthetic touches below. Never use keyboard or mouse input from other work.
 g.set_process_input(false)
 await process_frame
 await snap("arrival")
 await tap("phone")
 await tap("guide")
 await snap("list")
 await tap("head:2")
 await wait_for_walk()
 check(g.room==2 and g.page=="explore","market")
 await snap("shopping")
 await tap("ask")
 await snap("find")
 await tap("guide_me")
 await wait_for_walk()
 await snap("dairy")
 await tap("take:1")
 await tap("putback")
 await tap("take:2")
 await snap("hold")
 await tap("additem")
 await spot(4)
 await snap("partial")
 await tap("resume")
 await spot(0)
 await tap("take:0")
 await tap("additem")
 await spot(2)
 await tap("take:2")
 await tap("additem")
 await snap("shopping_full")
 await tap("basket")
 await tap("checkout")
 await wait_for_walk()
 await snap("till")
 await tap("pay_card")
 check(g.s.cash==500 and g.s.cart.size()==3,"declined payment")
 await tap("pay_cash")
 check(g.page=="paid" and g.s.cash==490 and g.s.food.size()==3,"cash payment")
 await snap("paid")
 await tap("head:1")
 await wait_for_walk()
 check(g.room==1 and g.page=="explore","kitchen")
 await snap("kitchen")
 await spot(2)
 check(g.s.prep==0,"wrong hotspot")
 await spot(0)
 await snap("fridge")
 await spot(0)
 await snap("carry")
 await spot(1)
 await snap("board")
 await spot(2)
 await snap("pan")
 await spot(3)
 await snap("table")
 await spot(5)
 check(g.page=="share","child")
 await snap("ruby")
 await tap("answer_kid:"+str(g.child_options.find(2)))
 check(g.page=="share","wrong reply")
 await tap("answer_kid:"+str(g.child_options.find(0)))
 await tap("resume")
 await spot(4)
 check(g.s.dishes==1 and g.s.prep==0 and g.s.food.is_empty(),"meal")
 await snap("done")
 await tap("site")
 await tap("leave")
 await tap("phone")
 await tap("logbook")
 await snap("missions")
 await tap("head:0")
 await wait_for_walk()
 check(g.room==0 and g.page=="explore","cafe")
 await snap("cafe_job")
 await spot(2)
 check(g.sim.tasks.stage(0)==0,"wrong spot")
 await spot(0)
 await snap("carrying_cake")
 await spot(2)
 check(g.page=="task_end" and g.s.cash==498,"tip")
 await tap("repeat_job")
 await tap("back")
 await snap("desk")
 await tap("mission")
 check(g.sim.tasks.done(0)==1,"job number")
 await tap("back")
 await tap("leave")
 for i in 15:
  g.enter(i)
  await tap("mission")
  await render_frame()
  var all=g.hitboxes.duplicate()
  for hit in all:
   check(g.get_hit(hit[0].get_center())==hit[1] and Rect2(Vector2.ZERO,g.view).encloses(hit[0]),"room "+str(i)+" "+hit[1])
  await tap("back")
  await tap("leave")
 print("Scene touch ",g.view," taps=",taps," failures=",errors)
 quit(mini(errors,1))

# Some background windows stop receiving frame_post_draw. Let smoke runs
# render only the frames used by the hitbox assertions on those machines.
func render_frame():
 if "--draw-steps" not in OS.get_cmdline_user_args():
  await RenderingServer.frame_post_draw
  return
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)

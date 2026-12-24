extends SceneTree

var g
var checks=0
var failures=0
var taps=0
var screenshots=false

func _init():run.call_deferred()

func check(ok,what):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL ",what," in ",g.room,"/",g.page)

func frame():
 g._process(.05)
 await process_frame
 RenderingServer.force_draw(false)

func capture(title):
 if not screenshots:return
 for n in 7:g._process(.05)
 await frame()
 await frame()
 check(root.get_texture().get_image().save_png("res://output/v010_explore_"+title+".png")==OK,"capture")

func button_for(cmd):
 for box in g.hitboxes:
  if box[1]==cmd:return box[0]
 return Rect2()

func tap(cmd):
 await frame()
 var target=button_for(cmd)
 check(target.has_area() and g.get_hit(target.get_center())==cmd,"available "+cmd)
 if not target.has_area():return
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=0
  e.position=target.get_center()
  e.pressed=down
  g._input(e)
 taps+=1
 for n in 150:
  if g.path.is_empty() and g.scene_target<0:return
  g._process(.06)
 check(false,"arrived "+cmd)

func check_targets():
 await frame()
 for box in g.hitboxes:
  var bounds=box[0]
  check(Rect2(Vector2.ZERO,g.view).encloses(bounds) and g.get_hit(bounds.get_center())==box[1],"target "+box[1])
  check(minf(bounds.size.x,bounds.size.y)>=44,"tap area "+box[1])
 for i in g.pointers.size():
  var spot=button_for("spot:"+str(i))
  check(spot.has_area() and (spot.size.x>50)==(g.spot_labels or i==g.cue),"labels "+str(i))

func start(id):
 if g.room>=0:g.leave_room()
 g.enter(id)
 g.activate("mission")
 check(g.page=="explore" and not g.spot_labels and g.cue==-1 and not g.prompt_cn,"initial state")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 screenshots="--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 g=load("res://main.tscn").instantiate()
 if not g.has_method("begin_scene"):
  quit(1)
  return
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g._process(.03)
 await tap("phone")
 await tap("guide")
 await tap("logbook")
 await tap("back")
 check(g.page=="guide","record to guide")
 await tap("back")
 check(g.page=="phone","guide to phone")
 await tap("back")
 g.s.compact=false
 await tap("guide")
 await tap("back")
 check(g.page=="","legacy guide to street")
 g.s.compact=true
 start(2)
 await capture("market")
 await tap("hear")
 await tap("translate")
 check(g.prompt_cn,"translation")
 await tap("translate")
 await tap("clue")
 check(g.cue==g.highlight() and g.response_until>g.time,"show hint")
 await capture("hint")
 await tap("spot:0")
 await tap("take:2")
 check(g.holding!="","take")
 await capture("holding")
 await tap("spot:1")
 check(g.holding!="" and g.response_until>g.time and g.expires<=g.time,"single inline reminder")
 await tap("putback")
 check(g.holding=="" and g.page=="shelf","put back")
 await tap("take:2")
 await tap("additem")
 check(g.s.cart.size()==1,"add")
 await tap("spot:0")
 await tap("take:0")
 await tap("additem")
 await tap("spot:2")
 await tap("take:2")
 await tap("additem")
 await tap("checkout")
 await tap("pay_cash")
 check(g.page=="paid" and g.s.food.size()==3 and g.s.cart.is_empty(),"checkout")
 start(0)
 await capture("cafe")
 await tap("labels")
 await capture("names")
 await tap("spot:0")
 check(g.sim.tasks.stage(0)==1,"named target")
 await tap("labels")
 await tap("spot:2")
 check(g.page=="task_end","finish")
 start(1)
 await capture("kitchen")
 await tap("clue")
 await tap("spot:0")
 check(g.s.prep==1 and g.cue==-1,"reset kitchen hint")
 for id in [0,1,2,3]:
  await tap("spot:"+str(id))
 await tap("clue")
 await tap("spot:5")
 await tap("answer_kid:"+str(g.child_options.find(0)))
 await tap("resume")
 check(g.s.prep==6 and g.cue==-1,"reset Ruby hint")
 await tap("spot:4")
 check(g.s.dishes==1 and g.page=="meal_end","shared meal")
 for id in 15:
  start(id)
  await check_targets()
  if button_for("clue").has_area():
   await tap("clue")
   check(g.cue==g.highlight(),"reveal target")
   await check_targets()
  await tap("labels")
  check(g.spot_labels,"show names")
  await check_targets()
  await tap("labels")
  check(not g.spot_labels and g.cue==-1,"clear names")
 g.s.compact=false
 start(2)
 await frame()
 check(not button_for("labels").has_area() and button_for("spot:0").size.x>50,"full UI")
 await tap("spot:0")
 check(g.page=="shelf","legacy tap")
 print("Explore UI ",g.view," checks=",checks," taps=",taps," failures=",failures)
 quit(mini(failures,1))

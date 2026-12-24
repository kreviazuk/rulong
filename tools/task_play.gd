extends SceneTree
var g
var count=0
var errors=0
func _init():play.call_deferred()
func check(ok,description):
 count+=1
 if not ok:
  printerr("FAIL ",description," ",g.room," ",g.page)
  errors+=1
func go(i):
 g.activate("spot:"+str(i))
 for n in 100:
  if g.scene_target==-1:break
  g.move_player(.05,Vector2.ZERO)
  g.scene_tick(.05)
 check(g.scene_target==-1,"arrived")
func play():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 await process_frame
 var t=g.sim.tasks
 for i in 15:
  if i in [1,2]:continue
  g.enter(i)
  g.activate("mission")
  for j in t.count_for(i):
   var task=t.job(i)
   check(task.get("carry",[]).size()<=task.steps.size()-1, "props match "+task.title)
   for a in task.steps:
    check(g.page=="explore" and g.instructions()[0]==a[1],"prompt")
    check(g.highlight()==int(a[0]),"clue")
    go(int(a[0]))
    if g.page=="explore":
     g.back()
     g.activate("mission")
     var item=t.held_model(i)
     check(is_instance_valid(g.carried)==(item!=""),"prop "+item)
   check(g.page=="task_end" and t.done(i)==j+1,"finished")
   g.activate("repeat_job")
  g.back()
  g.activate("leave")
  await process_frame
 check(t.completed()==t.total_jobs(),"all tasks")
 for i in 7:
  g.enter(2)
  g.activate("mission")
  for key in t.menu()[2]:
   var row=t.aisle_for(key)
   g.activate("ask")
   g.activate("guide_me")
   for n in 100:
    if g.scene_target==-1:break
    g.move_player(.05,Vector2.ZERO)
    g.scene_tick(.05)
   check(g.aisle==row and g.page=="shelf","find "+key)
   var choice=t.AISLES[row][2].find(key)
   g.activate("take:"+str(choice))
   check(g.holding==key and is_instance_valid(g.carried),"picked up")
   g.activate("additem")
   check(g.carried==null and key in g.s.cart,"cart")
  go(4)
  g.activate("pay_cash")
  check(g.page=="paid" and t.missing().is_empty(),"payment")
  g.back()
  g.back()
  g.activate("leave")
  g.enter(1)
  g.activate("mission")
  for n in 7:
   go(t.target())
   if g.page=="share":
    g.activate("answer_kid:"+str(g.child_options.find(0)))
    g.activate("resume")
   if g.page=="meal_end":break
  check(g.page=="meal_end" and g.s.dishes==i+1,"meal end")
  g.back()
  g.activate("leave")
  await process_frame
 print("Full task play: ",count," checks, failures=",errors)
 quit(mini(errors,1))

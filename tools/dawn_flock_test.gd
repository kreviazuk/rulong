extends SceneTree
# --headless --audio-driver Dummy -s tools/dawn_flock_test.gd -- --smoke
const Flock=preload("res://scripts/features/dawn_flock.gd")
var checks=0
var failures=0

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL dawn flock ",label)
 return ok

func run():
 var stage=Flock.new()
 var start=root.get_child_count()
 for count in [3,4,5]:
  stage.build(root,count)
  var view=stage.viewport
  if not check(is_instance_valid(view) and view.size==Vector2i(1155,450) and view.own_world_3d,"separate view"):break
  var centers=stage.centers()
  if not check(centers.size()==count,"visible count"):break
  for t in 25:
   stage.update(.125)
   var points=stage.centers()
   check(view.render_target_update_mode==SubViewport.UPDATE_ONCE,"refresh view")
   var previous_right=0.
   for i in count:
    var at=points[i]
    check(at.distance_to(centers[i])<.017,"steady marker")
    check(at.x>.081 and at.x<.919 and at.y>.30 and at.y<.74,"visible head")
    if i>0:check(at.x-points[i-1].x>.145,"clear gap")
    var head=stage.birds[i]
    var left=INF
    var right=-INF
    for part in [head,head.get_parent(),head.get_child(0)]:
     for j in 8:
      var p=part.to_global(part.mesh.get_aabb().get_endpoint(j))
      var x=stage.camera.unproject_position(p).x
      left=minf(left,x)
      right=maxf(right,x)
      if not stage.camera.is_position_in_frustum(p):
       check(false,"bird clipped "+str(i))
       break
    check(previous_right+15.<left and right<view.size.x-15.,"visible gap between complete silhouettes")
    previous_right=right
  stage.release()
  stage.release()
  stage.update(.1)
  await process_frame
  check(not is_instance_valid(view) and root.get_child_count()==start and stage.centers().is_empty(),"clean release")
 stage.build(root,5)
 stage.build(root,3)
 await process_frame
 check(root.get_child_count()==start+1 and stage.centers().size()==3,"rebuild without nesting")
 stage.build(root,0)
 await process_frame
 check(root.get_child_count()==start,"reject invalid count")
 print("Dawn flock: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

extends SceneTree

const Room=preload("res://scripts/features/sun_room.gd")
var checks=0
var failures=0
var visual=false

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 visual="--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless"
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL sun room ",label)
 return ok

func photo(room,label):
 if not visual:return
 await process_frame
 room.update(0.)
 RenderingServer.force_draw(false)
 var image=room.viewport.get_texture().get_image()
 check(image!=null and image.get_size()==Room.SIZE and image.save_png("user://sun_"+label+".png")==OK,"capture "+label)

func run():
 var n=root.get_child_count()
 var room=Room.new()
 room.build(root,true)
 var view=room.viewport
 if not check(is_instance_valid(view) and view.size==Room.SIZE and view.own_world_3d,"own 3D stage"):
  quit(1)
  return
 check(not room.opened() and room.doors.size()==2 and room.doors[0].visible,"doors start closed")
 await photo(room,"closed")
 var previous=0.
 for i in 25:
  room.update(.05)
  check(view.render_target_update_mode==SubViewport.UPDATE_ONCE,"active view")
  var gap=room.doors[1].position.x
  check(gap>=previous and room.doors[0].position.x==-gap,"symmetrical opening")
  check(room.opened()==(i>=23),"opening interval")
  previous=gap
  if i==10:await photo(room,"opening")
 check(not room.doors[0].visible and not room.doors[1].visible,"doors clear")
 await photo(room,"open")
 var at=room.camera.position
 room.update(30.)
 check(room.camera.position==at,"steady view")
 room.build(root,false)
 await process_frame
 check(room.opened() and room.doors.is_empty() and room.camera.position==at,"revisit skips opening")
 check(not is_instance_valid(view) and root.get_child_count()==n+1,"replace view")
 room.release()
 room.release()
 room.update(.1)
 await process_frame
 check(not room.opened() and root.get_child_count()==n,"clean release")
 print("Sun room: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

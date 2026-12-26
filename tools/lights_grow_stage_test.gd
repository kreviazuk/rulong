extends "res://tools/lights_growth_test.gd"

class Canvas extends Surface:
 func draw_texture_rect(_tex,_field,_tile):pass

class Render extends Node2D:
 var desk
 func _draw():
  var previous=desk.ui
  desk.ui=self
  desk.game.draw(desk)
  desk.ui=previous

var surface

func _initialize():
 run.call_deferred()

func capture(label):
 if not surface:return
 for i in 3:
  surface.queue_redraw()
  await process_frame
  RenderingServer.force_draw(false)
 var shot=root.get_texture().get_image()
 check(shot and shot.save_png("user://grow3d/"+label+".png")==OK,"capture")

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 new_life()
 solo()
 if not couple():
  quit(1)
  return
 h.open(sim,"kids",Kids)
 tap(790,42)
 tap(700,196)
 confirm(700,267)
 day()
 day()
 confirm(700,305)
 var born=N.family(sim.s).born
 h.ui=Canvas.new()
 h.game.mount(h,root)
 var stage=h.game.playroom
 if "--visual" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://grow3d"))
  surface=Render.new()
  surface.desk=h
  root.add_child(surface)
  surface.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
 for i in 4:
  sim.s.day=born+[0,2,6,12][i]
  sim.s.time=480
  tap(609,368)
  var a=h.game.outing
  var view=stage.view
  if not check(a and a.stage==i and view and view.own_world_3d,"activity "+str(i)):break
  for j in [3,5,4,3][i]:
   var p=stage.camera.unproject_position(stage.nodes[j].position)*stage.rect.size/Vector2(view.size)
   check(p.distance_to(a.option(j).get_center())<1.,"projection")
  var old=sim.s.duplicate(true)
  press(a.option((a.sequence[0]+1)%3))
  check(a.misses==1 and a.phase==0 and sim.s==old,"wrong answer")
  var bond=Kids.bond(sim.s,"Sky")
  for j in a.sequence.size():
   press(a.option(a.sequence[j]))
   check(a.phase==j+1 and stage.view==view,"one step")
   old=sim.s.duplicate(true)
   for k in 11:
    h.step(.05)
    h.game.draw(h)
   check(old==sim.s,"animation never mutates save")
   if j==0:await capture("play"+str(i))
  await capture("done"+str(i))
  check(a.result!="" and sim.s.time==500 and Kids.bond(sim.s,"Sky")==bond+5,"one settlement")
  check(stage.nodes.star0.visible and not stage.nodes[0].visible,"completed")
  if i==2:check(stage.nodes.beacon.visible,"lighthouse")
  if i==3:check(stage.nodes.b20.position.x>-60.,"last row")
  persist()
  tap(880,123)
  await process_frame
  check(not stage.view and not is_instance_valid(view),"room released")
  tap(609,368)
  check(h.game.outing.journal_only and not stage.view,"journal only")
  tap(880,123)
 sim.s.day+=1
 tap(609,368)
 tap(665,43)
 check(not stage.view and not h.game.outing,"tab closes")
 tap(545,43)
 tap(609,368)
 h.game.release()
 check(not stage.host and not stage.view,"full release")
 if surface:surface.free()
 await process_frame
 print("Growth 3D: ",tested," checks, failures=",failures)
 quit(mini(failures,1))

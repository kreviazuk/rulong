extends "res://tools/lights_hearth_test.gd"

class Seen extends NullCanvas:
 var painted=0
 func draw_texture_rect(texture,field,_tile):
  if texture and field.size.x>0:painted+=1
 func draw_texture_rect_region(_tex,_src,_rect):pass

class Render extends Node2D:
 var desk
 func _draw():
  var old=desk.ui
  desk.ui=self
  desk.game.draw(desk)
  desk.ui=old

var surface
var table
var cards

func _initialize():
 run.call_deferred()

func pick(i):
 var pt=cards.rect(i).get_center()
 tap(pt.x,pt.y)

func capture(label):
 var prev=h.ui.painted
 var before=sim.s.duplicate(true)
 home.draw(h)
 check(h.ui.painted==prev+1 and table.view and table.view.own_world_3d,"one viewport")
 if surface:
  for i in 3:
   surface.queue_redraw()
   await process_frame
   RenderingServer.force_draw(false)
  var shot=root.get_texture().get_image()
  check(shot and shot.save_png("res://output/pairs3d/"+label+".png")==OK,"capture")
 for i in 12:
  var obj=table.nodes[i]
  var position=table.camera.unproject_position(obj.position)*table.rect.size/Vector2(table.view.size)
  check(cards.rect(i).get_center().distance_to(position)<1.,"pick center")
  var tile=table.nodes["item"+str(i)]
  check(tile.transform.is_finite() and tile.mesh,"miniature")
  if tile.visible:
   check(cards.claimed[i]>=0 or i in cards.exposed,"no hidden face")
   var bounds=tile.transform*tile.get_aabb()
   for j in 8:
    var p=table.camera.unproject_position(bounds.get_endpoint(j))*table.rect.size/Vector2(table.view.size)
    check(cards.rect(i).has_point(p),"miniature fits card")
 check(sim.s==before,"no state mutation on draw")

func play(guest):
 var time=sim.s.time
 command("pairs",guest)
 cards=home.pairs
 table=cards.table
 check(home.mode=="pairs" and home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"paused home")
 home.draw(h)
 var first=table.view
 check(table.nodes.size()>=48 and table.reveal.count(true)==0,"all backs")
 if guest=="":
  await capture("deck")
  tap(26,92)
  check(cards.exposed.is_empty(),"outside hit")
 pick(0)
 pick(0)
 frames(2)
 home.draw(h)
 check(cards.exposed==[0] and table.nodes[0].rotation.y>.1 and table.nodes[0].rotation.y<3.1,"turning card")
 var mismatch=1
 while cards.deck[mismatch]==cards.deck[0]:mismatch+=1
 pick(mismatch)
 frames(6)
 if guest!="":await capture("miss")
 check(cards.exposed.size()==2 and cards.attempts==0,"two shown")
 home.suspend(h)
 frames(30)
 check(cards.attempts==0,"suspended clock")
 home.refocus()
 frames(12)
 check(cards.attempts==1 and cards.turn==int(guest!=""),"current player")
 if guest!="":
  pick(0)
  check(cards.exposed.is_empty(),"cannot interrupt partner")
 var other=false
 for i in 1800:
  if cards.done:break
  if not cards.turn and cards.exposed.is_empty():
   var open=cards.claimed.find(-1)
   pick(open)
   pick(cards.deck.find(cards.deck[open],open+1))
  if cards.turn:other=true
  h.step(.05)
  home.draw(h)
 frames(8)
 await capture("shared" if guest!="" else "solo")
 check(cards.done and cards.points[0]+cards.points[1]==6 and table.reveal.count(true)==12,"all pairs found")
 check(guest=="" or other,"partner played")
 check(first==table.view,"one board for round")
 check(sim.s.time==time+(20 if guest!="" else 0) and h.data.play==sim.s.day,"one reward per day")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save roundtrip")
 tap(826,392)
 check(home.mode=="home" and not table.view and not table.host and not home.pairs,"released")
 check(home.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"home resumed")
 await process_frame

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 fresh()
 solo()
 if not couple():
  quit(1)
  return
 sim.s.cash+=500
 open_house()
 purchase()
 command("speed",0)
 h.ui=Seen.new()
 home.mount(h,root)
 if "--visual" in args and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/pairs3d"))
  surface=Render.new()
  surface.desk=h
  surface.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
  root.add_child(surface)
 await play("p20")
 await play("")
 command("pairs","")
 table=home.pairs.table
 home.draw(h)
 home.back(h)
 check(not table.host and not table.view,"back clears game")
 command("pairs","")
 table=home.pairs.table
 home.draw(h)
 home.release()
 check(not table.host and not table.view and not home.stage.viewport,"leaving home clears game")
 if surface:surface.free()
 await process_frame
 print("Family Pairs 3D: ",tested," checks, failures=",failures)
 quit(mini(failures,1))

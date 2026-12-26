extends "res://tools/lights_league_test.gd"

class Canvas extends NullCanvas:
 var frames=0
 func draw_texture_rect(image,rect,_tile):
  if image and rect==Rect2(0,0,1000,450):frames+=1

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var sim=fresh()
 open(sim)
 h.ui=Canvas.new()
 h.game.mount(h,root)
 var stage=h.game.field
 for index in [4,5,6]:
  round_start(index)
  paint()
  check(stage.view and stage.room and stage.camera and stage.scene_key==index,"live match stage")
  check(stage.view.own_world_3d and stage.view.size.x>=1000,"private viewport")
  var saved=stage.view
  var a=h.game.game
  for i in 27:h.step(.05)
  paint()
  match index:
   4:
    for j in 2:
     var point=stage.camera.unproject_position(Vector3(5.,0.,-8.371*j))*Vector2(1000,450)/Vector2(stage.view.size)
     check(point.distance_to(a.project(1.,1.-j))<3.,"court aligned with input "+str(point))
    check(stage.nodes.ball.visible and stage.nodes.racket and stage.nodes.other,"rackets and ball")
    for i in 14:h.step(.05)
    h.event("down",a.baseline())
    h.event("up",a.baseline())
    paint()
    check(not a.receive and a.rallies>0,"returned ball")
   5:
    h.event("down",Vector2(258+484*a.side,198))
    paint()
    check(stage.nodes["fist"+str(a.side)].position.z<1.,"glove raised")
    for i in 16:h.step(.05)
    h.event("up",Vector2.ZERO)
    h.event("down",Vector2(258+484*a.side,198))
    paint()
    check(a.blocks==1 and a.strikes==1,"guard then counter")
   6:
    var at=stage.nodes.board.position.y
    h.event("down",Vector2(850,405))
    for i in 6:h.step(.05)
    h.event("down",Vector2(850,405))
    h.step(.05)
    paint()
    check(stage.nodes.board.position.y>at and absf(stage.nodes.board.rotation.x)>.1,"visible kickflip")
  h.game.suspend()
  paint()
  check(h.game.mode=="paused" and saved==stage.view,"pause retains world")
  press("quit")
  paint()
  check(not stage.view and stage.nodes.is_empty() and saved.is_queued_for_deletion(),"quit clears world")
  await process_frame
 check(h.ui.frames>=10 and h.data.years[0].events.is_empty(),"rendering cannot post scores")
 h.game.release()
 check(not h.game.field and not stage.host,"clean release")
 print("League sports 3D: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

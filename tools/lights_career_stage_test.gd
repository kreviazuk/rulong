extends "res://tools/lights_growth_test.gd"

class Canvas extends Surface:
 func draw_texture_rect(_texture,_rect,_tile):pass

func _initialize():
 run.call_deferred()

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 new_life()
 h.ui=Canvas.new()
 h.open(sim,"business",Business)
 var f=h.game
 f.mount(h,root)
 var scene=f.stage
 for job in Business.Craft.JOBS:
  tap(80,35)
  tap(86+157*(job/6),101)
  press(Business.UI.card(job%6))
  tap(612,273)
  if not check(f.mode=="craft","open job"):break
  await process_frame
  var a=f.craft
  var before=sim.s.cash
  var wage=f.wage(h)
  var start=sim.s.time
  check(scene.view and scene.view.own_world_3d,"private world")
  var ref=weakref(scene.view)
  if job==0:
   for k in 3:
    for j in 120:
     h.step(.016)
     if absf(a.heat()-a.OVEN[k])<.041:break
    f.draw(h)
    check(scene.nodes.oven.mesh and scene.nodes[1].visible,"golden loaf")
    tap(822,356)
  elif job==7:
   tap(40,121)
   tap(822,356)
   check(a.wrong==1 and a.round_index==0,"unframed")
   for k in 3:
    for j in 18:h.step(.046)
    f.draw(h)
    check(scene.graduates.size()==3 and scene.graduates[0].id==k*3+2,"3 graduates")
    var screen=scene.camera.unproject_position(Vector3(0,.96,0))
    var center=scene.rect.position+screen/Vector2(scene.view.size)*scene.rect.size
    check(center.distance_to(a.focus)<1.,"tracking matches reticle")
    h.event("down",Vector2(159,175))
    h.event("move",a.focus)
    h.event("up",a.focus)
    f.draw(h)
    tap(822,356)
    await process_frame
  else:
   tap(822,356)
   check(a.wrong==1,"unmatched gears")
   h.event("down",a.socket(2))
   h.event("cancel",a.socket(0))
   check(a.selected<0,"cancelled")
   for k in 3:
    var from=a.arr.find(k)
    if from==k:continue
    h.event("down",a.socket(from))
    h.event("move",a.socket(k))
    f.draw(h)
    var screen=scene.camera.unproject_position(scene.nodes[k].position)
    var center=scene.rect.position+screen/Vector2(scene.view.size)*scene.rect.size
    check(center.distance_to(a.pointer)<1. and scene.nodes["halo"+str(k)].visible,"cursor")
    h.event("up",a.socket(k))
    f.draw(h)
   tap(822,356)
  check(a.done and a.bonus()==(12 if job==0 else 11),"grade")
  check(f.mode=="result" and sim.s.cash==before+wage+a.bonus(),"wages")
  check(sim.s.time==start+75 and h.data.xp[job]==1 and f.blocked(h)!="","daily cap")
  check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save")
  await process_frame
  check(not ref.get_ref() and not scene.view,"freed after shift")
  day()
 tap(80,35)
 tap(86,101)
 press(Business.UI.card(0))
 tap(612,273)
 var active=weakref(scene.view)
 tap(80,35)
 await process_frame
 check(not active.get_ref() and f.mode=="jobs","exit before pay")
 press(Business.UI.card(0))
 tap(612,273)
 active=weakref(scene.view)
 f.release()
 await process_frame
 check(not active.get_ref() and not scene.host,"close desk")
 print("Career workstations: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

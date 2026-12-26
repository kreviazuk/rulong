extends "res://tools/lights_workday_test.gd"

class LiveCanvas extends Canvas:
 var frames=0
 func draw_texture_rect(tex,r,_tile):
  if tex and r.size.x>0:frames+=1

class Render extends Node2D:
 var desk
 func _draw():
  if not desk.game:return
  var old=desk.ui
  desk.ui=self
  desk.game.draw(desk)
  desk.ui=old

var surface

func capture(label):
 var snapshot=sim.s.duplicate(true)
 var frames=h.ui.frames
 h.game.draw(h)
 check(h.ui.frames==frames+1,"one viewport "+label)
 if surface:
  for i in 3:
   surface.queue_redraw()
   await process_frame
   RenderingServer.force_draw(false)
  var shot=root.get_texture().get_image()
  check(shot and shot.save_png("res://output/workday3d/"+label+".png")==OK,"capture "+label)
 check(sim.s==snapshot,"draw never changes the save")
 var m=w.scene
 check(m.view.own_world_3d and m.camera and m.room,"dedicated stage "+label)
 for obj in m.nodes.values():check(obj.global_transform.is_finite(),"finite "+label)

func try_controls():
 var m=w.scene
 var view=m.view
 if w.job in ["taxi","developer"]:
  for i in 12:
   var q=m.camera.unproject_position(m.ground(w.node(i)))*m.rect.size/Vector2(m.view.size)+m.rect.position
   check(q.distance_to(w.node(i))<1.,"projection matches touch "+str(i))
 match w.job:
  "barista":
   h.event("down",w.ACTION.get_center())
   for j in 15:h.step(.05)
   await capture("barista")
   check(m.nodes.stream.visible and m.nodes.coffee.visible and m.nodes.foam.position.y>-1.5,"pouring")
   h.event("cancel",w.ACTION.get_center())
   h.game.draw(h)
   check(not m.nodes.stream.visible,"stopped")
  "cashier":
   h.event("down",w.ITEM)
   h.event("move",Vector2(w.BEAM+43,237))
   await capture("cashier")
   check(w.scanned and m.nodes.beam1.visible and not m.nodes.beam0.visible,"item scanned")
   check(m.nodes.product.position==m.front(w.pos,1.2),"item follows finger")
   h.event("cancel",Vector2.ZERO)
   h.game.draw(h)
   check(w.pos==w.ITEM and m.nodes.beam0.visible,"back on belt")
  "taxi":
   var a=w.car
   h.event("down",w.node(a))
   for i in 12:
    if w.neighbor(a,i):
     h.event("move",w.node(i))
     break
   await capture("taxi")
   check(m.nodes.part0.visible and w.car!=a and m.nodes.cab.position==m.ground(w.node(w.car),.122),"taxi movement and route")
   h.event("up",w.node(a))
   h.game.draw(h)
   check(w.car==a and not m.nodes.part0.visible,"reverse route")
  "hotel":
   var p=w.dial(0).get_center()
   var initial=w.room[0]
   h.event("down",p)
   h.event("move",p+Vector2(0,53))
   await capture("hotel")
   check(w.room[0]!=initial,"dial moved")
   var face=m.nodes["dial0_"+str(w.room[0]-1)]
   check(face.global_basis.z.normalized().dot(Vector3.BACK)>.99,"selected number faces the player")
   h.event("cancel",p)
   check(w.room[0]==initial,"dial restored")
  "developer":
   var cell=w.circuit[0]
   h.event("down",w.node(cell))
   h.event("up",w.node(cell))
   await capture("developer")
   check(cell in w.live and m.nodes["lamp%d_1"%cell].visible,"circuit lit")
   for i in 4:
    check(m.nodes["wire%d_1_%d"%[cell,i]].visible==bool(w.tiles[cell]&(1<<i)),"wire orientation")
 check(m.view==view,"interaction reuses the viewport")

func round_trip(key):
 start(key,true)
 h.ui=LiveCanvas.new()
 h.game.mount(h,root)
 var before=sim.s.duplicate(true)
 tap(UI.LEFT)
 if not check(w.scene.view and not w.paid,"practice "+key):return
 await try_controls()
 if not solve():return
 check(before==sim.s and not w.scene.view,"practice spends nothing, releases view")
 tap(w.RETURN)
 tap(UI.RIGHT)
 if not check(w.scene.view and w.paid,"shift "+key):return
 tap(w.EXIT)
 check(w.mode=="leave" and w.scene.view,"confirm exit")
 tap(w.QUIT)
 check(not w.scene.view and sim.s==before,"exit releases the viewport for "+key)
 tap(UI.RIGHT)
 if not solve():return
 check(sim.s.cash==before.cash+w.receipt.wage and sim.s.shift==1 and sim.s.time==before.time+180,"single payroll "+key)
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid shift save")
 tap(w.RETURN)
 tap(UI.LEFT)
 h.game.release()
 check(not w.scene.view and not w.scene.host and w.scene.nodes.is_empty(),"release during play")
 await process_frame

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args:
  quit(2)
  return
 if "--visual" in args and DisplayServer.get_name()!="headless":
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/workday3d"))
  surface=Render.new()
  surface.desk=h
  surface.position=(root.get_visible_rect().size-Vector2(1000,450))*.5
  root.add_child(surface)
 for key in Work.KEYS:await round_trip(key)
 if surface:surface.free()
 print("On Shift 3D: ",tested," checks, failures=",failed)
 quit(mini(1,failed))

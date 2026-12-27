extends "res://tools/coast_test.gd"

const Slots=preload("res://scripts/features/life_slots.gd")
const Position=preload("res://scripts/features/coast_position.gd")
const QUAY=Vector2(-54.,44.)
const EAST=Vector2(56.,-15.9)
const INSIDE=Vector2(-.99,2.41)

func launch():
 g=load("res://main.tscn").instantiate()
 g.sim=Slots.new(slot).open_life()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 await render_mount()
 check(g.sim.is_solo() and g.sim.path==slot and g.sim.local and g.testing,"isolated disk slot")
 check(g.sim.valid(g.s) and f.active and g.page==f.PAGE,"live scene and valid life")

func render_mount():
 for i in (3 if visual else 1):
  await process_frame
  if visual:RenderingServer.force_draw(false)

func unload():
 f.close(g)
 g.queue_free()
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)

func stored():
 return JSON.parse_string(FileAccess.get_file_as_string(slot)).state

func capture(label):
 if not visual:return
 for i in 4:await frame()
 check(root.get_texture().get_image().save_png("user://"+label+".png")==OK,"capture "+label)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 slot="user://qa-maple-position-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 await launch()
 check(f.point==f.STOPS[0][1] and not g.s.extensions.has(Position.KEY),"original spawn without a checkpoint")
 var cash=g.s.cash
 g.s.pace=false
 f.point=EAST
 f.heading=.78
 g.sim.dirty=false
 g.time=g.last_weather+4.1
 await frame()
 var data=stored().extensions.get(Position.KEY,{})
 check(data.has("street") and is_equal_approx(data.street[0],EAST.x),"motion triggers autosave with clock paused")
 var before=g.s.duplicate(true)
 g.sim.s=g.s.duplicate(true)
 f.point=QUAY
 g.sim.save()
 check(stored().extensions[Position.KEY].street[0]==QUAY.x and g.s==before,"save candidate owns its position without changing the live record")
 g.sim.s=g.s
 f.heading=-.72
 f.stage.orbit=.6
 f.stage.elevation=.33
 f.stage.zoom=6.5
 check(f.stage.can_stand(f.point,f.heading),"quay is reachable")
 g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 var save=stored()
 check(save.cash==cash and Vector2(save.extensions[Position.KEY].street[0],save.extensions[Position.KEY].street[1])==QUAY,"pause records latest quay position")
 await unload()
 await launch()
 check(g.sim.source=="primary" and f.point.is_equal_approx(QUAY) and is_equal_approx(f.heading,-.72),"cold launch on quay")
 check(is_equal_approx(f.stage.orbit,.6) and is_equal_approx(f.stage.elevation,.33) and is_equal_approx(f.stage.zoom,6.5),"street camera persisted")
 await capture("quay")
 f.point=EAST
 f.rebuild(g)
 await render_mount()
 check(f.point==EAST,"rebuild does not restore stale save")
 g.enter(2)
 var door=f.point
 check(g.room==2 and not f.active and door!=QUAY,"ordinary store keeps exterior return point")
 g.activate("save")
 await unload()
 await launch()
 check(g.room<0 and f.mode=="walk" and f.point.distance_to(door)<.01,"resume at shop without repeating entry actions")
 g.s.rent=g.s.day+2
 f.enter_home(g)
 await render_mount()
 var room=f.home.stage
 check(f.home.nav.allowed(INSIDE) and not f.home.editor.trial,"valid apartment")
 room.spots[0]=INSIDE
 room.yaws[0]=.91
 room.orbit=-.27
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 check(stored().extensions[Position.KEY].has("home"),"apartment checkpoint on focus loss")
 await unload()
 await launch()
 check(f.mode=="home" and f.home.mode=="roam" and f.home.balcony!=null,"apartment and balcony reattached")
 if f.mode=="home":
  room=f.home.stage
  check(room.spots[0].is_equal_approx(INSIDE) and is_equal_approx(room.yaws[0],.91) and is_equal_approx(room.orbit,-.27),"home pose and camera")
  await capture("home")
  g.sim.save()
  check(Vector2(stored().extensions[Position.KEY].street[0],stored().extensions[Position.KEY].street[1]).distance_to(door)<.01,"save indoors preserves pending street")
  f.leave_home(g)
  await render_mount()
 check(f.point.distance_to(door)<.01 and f.mode=="walk","leave apartment at original street anchor")
 f.mode="motor"
 f.point=Vector2(3.,-37.)
 g.sim.save()
 f.mode="walk"
 check(stored().extensions[Position.KEY].get("driving")==true and not stored().extensions[Position.KEY].has("home"),"driving checkpoint clears apartment")
 await unload()
 await launch()
 check(f.mode=="walk" and absf(f.point.x)>=6.6 and absf(f.point.y+37.)<4. and f.stage.can_stand(f.point,f.heading),"restart on safe roadside")
 var at=f.point
 for bad in ["bad",{"street":[true,1,2]},{"street":[NAN,1,0]},{"street":[1,2]},{"street":[999.,999.,1.]}]:
  g.s.extensions[Position.KEY]=bad
  Position.prepare(g,f)
  if f.pending_position!=null:Position.restore(g,f,f.pending_position)
  f.pending_position=null
  check(f.point==at and g.sim.valid(g.s),"invalid pose ignored without losing progress")
 var junction=Position.Roads.Bay.along(Vector2(68,-18))
 Position.restore(g,f,{"street":[junction.x,junction.y,0],"driving":true})
 check(not Position.Roads.road(f.point) and f.point.distance_to(junction)<10. and f.stage.can_stand(f.point,f.heading),"junction avoids both roads")
 g.s.extensions[Position.KEY]={"street":[0,-29,0],"lens":[6,9,-1]}
 Position.restore(g,f,g.s.extensions[Position.KEY])
 check(absf(f.point.x)>6.6 and absf(f.point.y+29.)<4. and f.stage.can_stand(f.point,f.heading),"crossing returns to a curb")
 check(f.stage.elevation<=.94 and f.stage.zoom>=3.,"camera limits")
 g.s.extensions[Position.KEY]={"street":[QUAY.x,QUAY.y,0],"home":[900,900,0]}
 g.s.rent=0
 Position.prepare(g,f)
 Position.restore(g,f,f.pending_position)
 f.pending_position=null
 check(f.mode=="walk" and f.point.is_equal_approx(QUAY) and g.s.cash==cash,"expired lease stays outside without charging")
 f.stage.clip_boxes.append(Rect2(QUAY-Vector2.ONE*.22,Vector2.ONE*.44))
 Position.restore(g,f,g.s.extensions[Position.KEY])
 check(f.point!=QUAY and f.point.distance_to(QUAY)<3.1 and f.stage.can_stand(f.point,f.heading),"new obstacle selects a safe nearby point")
 f.stage.clip_boxes.pop_back()
 f.point=QUAY
 g.sim.save()
 f.point=EAST
 g.sim.save()
 await unload()
 var file=FileAccess.open(slot,FileAccess.WRITE)
 file.store_string("{")
 file.close()
 await launch()
 check(g.sim.fallback and f.point.is_equal_approx(QUAY) and g.s.cash==cash,"backup carries its own location")
 await unload()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Coast position: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

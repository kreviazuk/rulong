extends "res://tools/visit_test.gd"

const P="screen/pool/"
const B="screen/bay_games/"
var out="user://coast_rec/"

func photo(label):
 await frame()
 if not visual:return
 await frame()
 var img=root.get_texture().get_image()
 check(img and img.save_png(out+label+".png")==OK,"capture "+label)

func darts():
 if not await tap(H+"menu") or not await tap(H+"darts"):return false
 if not await tap(L+"switch"):return false
 for n in 8:g._process(.05)
 if not await tap(L+"pick:0"):return false
 var invitation=g.venues.coast.darts
 var b=invitation.board
 await photo("darts")
 if not check(b.stage.view and b.stage.nodes.target and b.stage.nodes.size()==7,"physical dartboard and six matching darts"):return false
 var clock=g.s.time
 check(b.points(Vector2(0,-103))==60 and b.points(Vector2(0,-167))==40 and b.points(Vector2.ZERO)==50,"score rings")
 var start=((g.view-b.SIZE)*.5).round()+Vector2(718,407)
 for n in 3:
  touch_at(start,true)
  touch_at(start-Vector2(0,80),false)
  g._process(.05)
  await photo("flight"+str(n))
  check(b.stage.nodes[2*n].visible and b.stage.nodes[2*n].position.z>1.,"dart travels in depth")
  for j in 21:g._process(.05)
  await frame()
  check(b.stage.nodes[2*n].position.z<.04 and b.hits.size()==2*n+2,"embedded dart")
  check(b.score==50*(n+1),"real touch lands on bull")
 await photo("darts_result")
 check(b.finished and b.score==150 and g.s.time==clock+5,"one complete round")
 check(g.s.extensions.lights.league.years[0].events.darts==[150,1],"league score")
 if not await tap(L+"again"):return false
 touch_at(start,true)
 var up=InputEventScreenTouch.new()
 up.index=3
 up.position=start-Vector2(0,80)
 up.canceled=true
 g._input(up)
 check(b.hits.is_empty() and b.pointer<0 and b.phase==b.READY,"cancelled throw")
 g.back()
 await frame()
 return check(not b.stage.view and g.s.time==clock+5,"aborted match clears stage")

func pool():
 var hall=g.venues.arcade
 var coast=g.venues.coast
 coast.point=coast.stage.district.door(coast.guide.ARCADE)
 hall.enter(g)
 g.pos=hall.POOL_SEAT
 var f=g.venues.pool
 f.open(g)
 if not await tap(P+"pick0") or not await tap(P+"me"):return false
 await photo("pool")
 var area=f.UI.cloth(g)
 var field=f.stage
 if not check(field.view and field.nodes.cue.visible,"cue and cloth"):return false
 for i in 16:
  var obj=field.nodes[i]
  var offset=field.camera.unproject_position(obj.position)/Vector2(field.view.size)*field.rect.size
  var expected=area.position+f.game.table.pos[i]/f.game.table.SIZE*area.size
  check((field.rect.position+offset).distance_to(expected)<1.,"ball projection "+str(i)+" "+str(field.rect.position+offset)+" vs "+str(expected))
 if not await tap(P+"shoot"):return false
 var basis=field.nodes[0].basis
 await frame()
 check(not field.nodes.cue.visible and field.nodes[0].basis!=basis,"cue withdraws, ball rolls")
 for i in 8:g._process(.05)
 await photo("pool_break")
 g.back()
 if not await tap(P+"leave"):return false
 check(not field.view,"leave frees cloth")
 # Let the newly reopened coast render before the inn replaces it.
 # In particular, do not allocate and free the street in the same frame.
 if not await tap(hall.C+"exit"):return false
 await frame()
 return check(coast.active and not is_instance_valid(hall.hall),"arcade returned to coast")

func projection(stage,node):
 var pixel=stage.camera.unproject_position(node.position)/Vector2(stage.view.size)
 return stage.rect.position+pixel*stage.rect.size

func boards():
 var inn=Life.KEY.find("inn")
 g.enter(inn)
 var v=g.venues.visit
 var games=g.venues.bay_games
 var stage=games.stage
 var i=v.floor_plan.stops.find_custom(func(row):return row.get("activity")=="bay_games")
 if not await tap("visit_map") or not await tap(v.C+"go:"+str(i)) or not inspect_stop(v,i):return false
 if not await tap(v.C+"games"):return false
 for kind in ["gomoku","reversi","mahjong"]:
  if not await tap(B+kind) or not await tap(B+"start"):return false
  var cell=37 if kind=="gomoku" else 19
  var op=B+("mj:tile:4" if kind=="mahjong" else "cell:"+str(cell))
  if not await tap(op):return false
  await photo(kind)
  var target=Vector2.INF
  for pair in g.hitboxes:
   if pair[1]==op:target=pair[0].get_center()-g.origin
  if kind=="mahjong":
   var lit=stage.live.filter(func(tile):return tile.mesh==stage.meshes.lit)
   check(lit.size()==1 and stage.live.size()==53,"four hands with one raised tile")
   check(projection(stage,lit[0]).distance_to(target)<1.,"raised tile aligns with finger")
  else:
   check(stage.nodes[cell].visible,"preview stone")
   check(projection(stage,stage.nodes[cell]).distance_to(target)<1.,"preview aligns with touch")
   if not await tap(op):return false
   await frame()
   if kind=="reversi":check(absf(stage.nodes[27].rotation.z)>.06,"physical disk turning")
  g.back()
  if not await tap(B+"abandon"):return false
  check(not stage.view,"table released")
 # Close the game hub, then release the visit hall through the normal
 # room exit before unload() disposes of the street and main scene.
 if not await tap(B+"back"):return false
 if not check(g.visit_free() and g.hero.node.visible,"back in lobby"):return false
 if not await leave_store(inn):return false
 return check(not is_instance_valid(v.hall) and not v.floor_plan,"inn unloaded")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 launch()
 g.s.pace=false
 await frame()
 if check(await darts(),"darts") and check(await pool(),"pool"):check(await boards(),"boards")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"roundtrip JSON")
 await unload()
 clean()
 slots=null
 Life=null
 # Visual runs use --disable-render-loop. Process frames alone do not
 # drain the render server after the final table and town are freed.
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Recreation stages: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

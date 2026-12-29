extends "res://tools/coast_test.gd"
const Atlas=preload("res://tools/atlas_helper.gd")

const Directory=preload("res://scripts/features/bay32/address/directory.gd")
const OUT="res://output/harbor/"
var harbor

func photo(label):
 if not visual:return
 for i in 4:await frame()
 var image=root.get_texture().get_image()
 check(image.save_jpg(OUT+label+".jpg",.93)==OK,"save "+label)
 print("VIEW ",label," calls=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))

func atlas():
 var original=f.point
 await tap(C+"menu")
 await tap(C+"guide")
 await frame()
 Atlas.check_hits(self)
 check(Atlas.find(g,"harbor_map",true).has_area() and Atlas.find(g,"area:shops",true).has_area(),"shops and South Pier have directory entries")
 await photo("town")
 check(not Atlas.find(g,"walk_to:camp").has_area(),"overview groups the pier activities")
 g.activate(C+"walk_to:camp")
 check(f.mode=="guide" and f.guide.destination==-1,"only visible map destinations")
 for area in ["shops","pier"]:
  await tap(C+Atlas.area_command(area))
  await frame()
  check(f.guide.atlas.area==area and f.point==original,"focus "+area+" in place")
  g.activate(C+"route:20")
  g.activate(C+"walk_to:unknown")
  check(f.guide.atlas.area==area and f.point==original and f.guide.destination<0,"reject hidden and stale targets")
  var expected=[]
  for key in harbor.doors:
   if (key in harbor.PIER)==(area=="pier"):expected.append("walk_to:"+key)
  await Atlas.directory(self,expected)
  await photo(area+"_en")
  g.toggle_language()
  for label in harbor.LABELS.values():
   check(g.language.display(label)!=label,"translated "+label)
  await frame()
  Atlas.check_hits(self)
  await photo(area+"_zh")
  await tap(C+"back")
  await frame()
  check(f.guide.atlas.area=="" and f.mode=="guide","return to overview")
  if area=="shops":g.toggle_language()
 await Atlas.choose(self,"walk_to:camp")
 check(f.point==original and f.guide.story=="harbor:camp","start on foot")
 g.held.right=1
 f.tick(g,.05)
 g.held.clear()
 check(f.guide.destination<0 and f.guide.story=="" and f.point.distance_to(original)<.4,"steering takes over")

func _leg(key,style):
 var target=harbor.doors[key]
 var start=f.point
 f.menu(g)
 f.command(g,style)
 f.show(g,"guide")
 await Atlas.choose(self,"walk_to:"+key)
 var ok=f.mode=="walk" and f.guide.story=="harbor:"+key and f.point==start
 var cross=false
 for i in 2400:
  if f.guide.destination<0:break
  var old=f.point
  f.tick(g,.061)
  if f.mode=="cross":cross=true
  if old.distance_to(f.point)>.42 or f.stage._blocked(f.point) or (absf(f.point.x)<6.5 and f.mode!="cross"):ok=false
 var reached=f.point.distance_to(target)<.26
 check(ok and (start.x<0.)==cross and reached and f.guide.destination<0 and f.mode=="walk" and f.action(g)=="harbor:"+key,style+" to "+key+" at "+str(f.point)+" expected "+str(target)+" offer "+f.action(g))
 if not reached:f.guide.clear()

func pose(p,angle,elevation,zoom,light):
 f.point=p
 f.heading=angle
 f.stage.orbit=angle
 f.stage.elevation=elevation
 f.stage.zoom=zoom
 f.preview=light
 f.sync_light(g)
 f.stage.update(0.,p,angle,false,true)

func sign_in_frame(key):
 var s=f.stage
 var name="Shopfront_"+key
 if key in harbor.PIER:
  name="Pier_"+key
  var stalls=preload("res://scripts/features/harbor/shops.gd").STALLS
  for i in stalls.size():
   if stalls[i][0]==harbor.doors[key].x:name="HarborShop"+str(i)
 var group=s.find_child(name,true,false)
 if not group or not group.is_visible_in_tree():return false
 for sign in group.find_children("*","MeshInstance3D",true,false):
  if not sign.mesh is TextMesh:continue
  var bounds=sign.mesh.get_aabb()
  for corner in 8:
   if not s.cam.is_position_in_frustum(sign.to_global(bounds.get_endpoint(corner))):return false
  return true
 return false

func pictures():
 for key in harbor.doors:
  harbor.frame(f,key)
  pose(harbor.doors[key],f.heading,f.stage.elevation,f.stage.zoom,2 if key in ["cinema","foodtruck","cases","camp","metro"] else 0)
  check(sign_in_frame(key),"sign in frame "+key)
  for height in [.18,1.85]:
   check(f.stage.cam.is_position_in_frustum(Vector3(f.point.x,height,f.point.y)),"walker in frame "+key+" at "+str(height))
  await photo(key)
 f.preview=-1
 f.sync_light(g)
 if not visual:return
 for view in [["approach",Vector2(32,22),PI,.28,8.6,0],["stroll",Vector2(34,40),-1.29,.16,7.5,1],["night",Vector2(66,40),-1.29,.19,7.,2],["bay",Vector2(89,40),-1.83,.27,8.5,0]]:
  pose(view[1],view[2],view[3],view[4],view[5])
  await photo(view[0])

func run():
 var args=OS.get_cmdline_user_args()
 if not "--smoke" in args or not "--coast" in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 g.s.pace=false
 if "--low" in args:
  f.quality=0
  f.rebuild(g)
 harbor=f.stage.district.harbor
 check(harbor.doors.size()==17 and f.guide.NAMES.size()==33,"unchanged town IDs")
 for plot in harbor.PLOTS:
  for block in Directory.BLOCKS:check(not block.has(plot),"resident front reserved")
 for x in harbor.LINKS:
  for z in range(14,43):check(f.stage.can_stand(Vector2(x,z),PI),"open approach %d %d"%[x,z])
 for p in [Vector2(27,24),Vector2(60,25),Vector2(20,40),Vector2(88,45),Vector2(116,40),Vector2(43,35)]:
  check(f.stage._blocked(p),"no walking in water or through wall "+str(p))
 await atlas()
 await pictures()
 if not visual:
  g.s.bike=true
  for style in ["walk","run","bike"]:
   f.point=f.guide.goal(f.stage.district,16) if style=="run" else f.guide.goal(f.stage.district,0)
   for key in ["festival","league","foodtruck","grooming","forecast","camp","craft","marina","islet","cinema","metro","drive","ranch","cases","hearth","build","journal"]:
    await _leg(key,style)
    await process_frame
   print("Pier routes ",style," failures=",failed)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Harbor walk checks=",checks," failures=",failed)
 quit(mini(1,failed))

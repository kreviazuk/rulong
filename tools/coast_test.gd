extends SceneTree
# Uses an isolated test save. Pass --visual on a graphics device for native PNGs.
const C="screen/coast/"
const L="screen/learning/"
var g
var f
var failed=0
var checks=0
var visual=false
var slot=""
func _init():run.call_deferred()
func check(value,label):
 checks+=1
 if value:return
 failed+=1
 printerr("FAIL ",label," / ",g.page," / ",f.mode)

func frame():
 g._process(.04)
 await process_frame
 RenderingServer.force_draw(false)

func snap(label):
 if not visual:return
 for i in 4:await frame()
 var name="res://output/coast_game/"+label+".png"
 print("VIEWPORT ",label," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," draws / ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," primitives")
 check(root.get_texture().get_image().save_png(name)==OK,"capture "+name)

func touch(id,p,down):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=p
 e.pressed=down
 g._input(e)

func drag(id,p):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=p
 g._input(e)

func tap(cmd):
 await frame()
 for pair in g.hitboxes:
  if pair[1]!=cmd:continue
  var p=pair[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(pair[0]),cmd+" fits")
  touch(1,p,true)
  touch(1,p,false)
  return
 check(false,cmd+" missing")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or ("--coast" not in args and not OS.has_feature("coast")):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/coast_game"))
 slot="user://qa-shore-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 g.s.pace=false
 var old=g.s.duplicate(true)
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 var before=g.Life.new(true,slot)
 check(before.valid(old) and before.s.home==g.s.home,"pre-coast save")
 await tour(old)
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 check(checks>=55,"tour completed")
 g.queue_free()
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false)
 print("Coast tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func contact(actor,arm,point):
 var index=actor.bone[arm+1]
 var pose=actor.rig.get_bone_global_pose(index)
 var bind=actor.rig.get_bone_global_rest(index)
 return actor.rig.global_transform*pose*bind.affine_inverse()*point

func grip_gap():
 var pair=f.stage.family
 var dad=contact(pair.family[0],pair.R_ARM,pair.RIGHT_PALM)
 var child=contact(pair.family[1],pair.L_ARM,pair.LEFT_PALM)
 return dad.distance_to(child)

func check_models():
 for actor in f.stage.family.family:
  var parts=actor.body.find_children("*","MeshInstance3D",true,false)
  check(actor.rig.get_bone_count()==12 and parts.size()==1,"character skeleton and skin")
  var model=parts[0]
  check(model.skin!=null and model.mesh.get_surface_count()==1,"single skinned surface")
  check((model.mesh.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV)!=0,"material and blink data")
  check(model.material_override.shader.resource_path.ends_with("actors.gdshader"),"actor shader")
 check(grip_gap()<.002,"palms meet at rest")

func tour(old):
 await tap("quick:coast")
 check(g.page==f.PAGE and f.active and f.at_cafe() and f.quality==1,"coast active")
 check(f.stage.hours==0 and not f.stage.rain,"day")
 check_models()
 await snap("cafe")
 var old_pos=g.pos
 var start=f.point
 var ped=f.stage.family.crowd[0].body.position
 var car=f.stage.traffic.cars[0].body.position
 var joy=g.joy_origin()
 var p=g.view*.5
 touch(2,joy,true)
 drag(2,joy-Vector2(0,43))
 touch(3,p,true)
 drag(3,p-Vector2(81,41))
 var bearing=f.stage.orbit
 var worst=0.
 for i in 40:
  g._process(.05)
  worst=maxf(worst,grip_gap())
 print("Max palm gap while walking (mm): ",worst*1000.)
 check(worst<.002,"palms meet while walking")
 check(f.point.distance_to(start)>3. and not f.at_cafe(),"walking with camera")
 check(f.stage.orbit>.2 and f.stage.elevation<0. and f.stage.cam.position.is_finite(),"pan tilt")
 check(ped.distance_to(f.stage.family.crowd[0].body.position)>1. and car.distance_to(f.stage.traffic.cars[0].body.position)>4.,"motion")
 touch(2,joy,false)
 touch(4,p+Vector2(100,0),true)
 var old_zoom=f.stage.zoom
 drag(4,p+Vector2(174,0))
 touch(3,p,false)
 touch(4,p,false)
 check(f.stage.zoom<old_zoom and f.stage.orbit==bearing and g.joystick_id<0 and g.tap_id<0,"pinch transfer")
 check(g.pos==old_pos and g.s.home==old.home,"separate saved coordinates")
 g.activate(C+"order")
 check(g.room<0 and f.active,"order at a distance rejected")
 await tap(C+"eye")
 check(f.mode=="photo" and not f.stage.family.show_pair,"scenic")
 touch(1,p,true)
 touch(1,p,false)
 check(f.mode=="walk" and f.stage.family.show_pair,"photo exit")
 await tap(C+"menu")
 await snap("settings")
 await tap(C+"stop:1")
 check(f.point==f.STOPS[1][1],"crosswalk")
 await snap("crossing")
 await tap(C+"ruby")
 check(f.row==13 and f.mode=="ask","contextual parent prompt")
 await tap(C+"child")
 await snap("family")
 var right=f.choices.find(3)
 await tap(C+"answer:"+str((right+1)%3))
 check("15-13" in g.s.bad and f.mode=="child","wrong answer")
 await tap(C+"answer:"+str(right))
 check(g.s.book.has("15-13") and f.fresh and f.mode=="done","record response")
 g.activate(C+"answer:"+str(right))
 check(g.s.book["15-13"]==1,"stale answer")
 await tap(C+"back")
 var t=f.stage.traffic
 check(t.blocks(Vector2(5.16,-10.5)) and not t.blocks(Vector2(5.16,-3.46)),"parked car")
 check(not f.stage.can_stand(Vector2(12.,4.),0.) and not f.stage.can_stand(Vector2(-9.4,0.),0.),"street limits")
 # If someone steps in front of a car already beyond the line, hold all red
 # until it clears. It is allowed to finish clearing before the next green.
 t.offset=Vector2(.9,0.)
 for i in 350:t.tick(.05,Vector2(0.,-29.),Vector3.ZERO,1)
 check(t.junction.light()==2 and (not t.occupied() or t.junction.phase==t.Junction.CLEAR),"emergency stop cannot invite pedestrians onto occupied stripes")
 for i in 500:
  t.tick(.05,Vector2(9.,-29.),Vector3.ZERO,1)
  if t.junction.light()==0:break
 check(t.junction.light()==0 and not t.occupied(),"committed cars clear before green")
 # Restore the pair's actual crossing formation and hold them on the stripes
 # for an entire cycle. This time both lanes are behind their stop lines.
 t.offset=Vector2(cos(f.heading),-sin(f.heading))*.9
 for i in 550:t.tick(.05,Vector2(0.,-29.),Vector3.ZERO,1)
 var stopped=[]
 for a in t.cars:
  if a.direction!=0. and a.speed<.1 and absf(a.body.position.z+29.)<8.:stopped.append(a)
 check(stopped.size()==2 and stopped[0].direction!=stopped[1].direction,"both lanes yield")
 check(t.junction.light()==2 and not t.occupied(),"crossing stays clear for pedestrians")
 var held=true
 for i in 300:
  t.tick(.05,Vector2(9.,-29.),Vector3.ZERO,1)
  if t.junction.light()==0:break
  for a in stopped:
   if a.speed>.1:held=false
 check(held and t.junction.light()==0,"cars wait for the next green after pedestrians leave")
 for i in 10:t.tick(.05,Vector2(9.,-29.),Vector3.ZERO,1)
 for a in stopped:check(a.speed>.2,"traffic resumes")
 var stamp=g.s.time
 await tap(C+"menu")
 await tap(C+"light:1")
 await tap(C+"menu")
 await tap(C+"stop:3")
 check(f.stage.hours==1 and g.s.time==stamp,"sunset preview leaves clock alone")
 await snap("sunset")
 await tap(C+"menu")
 await tap(C+"light:2")
 check(f.stage.hours==2 and f.stage.shower.visible,"rain")
 await tap(C+"menu")
 await tap(C+"stop:0")
 await snap("night")
 await tap(C+"menu")
 await tap(C+"light:-1")
 g.s.time=1050
 g._process(.04)
 check(f.stage.hours==1,"follow clock sunset")
 g.s.time=1200
 g._process(.04)
 check(f.stage.hours==2 and not f.stage.rain,"follow clock clear night")
 g.s.time=stamp
 await tap(C+"menu")
 await tap(C+"level:2")
 check(f.stage.quality==2 and f.stage.viewport.size.x==1920 and f.stage.reflection!=null,"high")
 await tap(C+"back")
 await snap("ultra")
 await tap(C+"menu")
 await tap(C+"level:0")
 check(f.stage.quality==0 and f.stage.reflection==null and f.stage.viewport.size.x==896,"low")
 await tap(C+"stop:2")
 check(f.stage.can_stand(f.point,f.heading),"valid waterfront stop")
 await snap("harbor")
 await tap(C+"menu")
 await tap(C+"stop:0")
 var cash=g.s.cash
 await tap(C+"order")
 var learn=g.venues.learning
 check(not f.active and g.room==0 and learn.mode=="chat" and learn.chat.npc==0,"Mia")
 learn.input.text="I'd like a large iced latte with less sugar."
 await tap(L+"send")
 check(g.s.cash==cash and learn.chat.order.cost==6,"pending")
 await snap("order")
 await tap(L+"buy")
 check(g.s.coffee==1 and g.s.cash==cash-6,"paid once")
 g.activate(L+"buy")
 check(g.s.cash==cash-6,"stale purchase")
 for i in 3:
  if g.page=="site":break
  g.back()
 check(g.page=="site" and g.room==0,"return to venue")
 await tap("leave")
 check(f.active and f.at_cafe() and g.room<0,"cafe back to coast")
 await tap(C+"cafe")
 check(g.page=="site" and g.room==0 and g.choices_for(0).size()>0,"all venue actions")
 await tap("leave")
 await tap(C+"town")
 check(not f.active and g.page=="" and g.room<0 and not root.disable_3d and g.pos==old_pos,"town restored")
 await snap("town")
 g.sim.save()
 var saved=g.Life.new(true,slot)
 check(saved.valid(saved.s) and saved.s.cash==cash-6 and saved.s.coffee==1 and saved.s.book.has("15-13") and saved.s.home==old.home and not saved.fallback,"save roundtrip")
 g.s.compact=false
 await tap("quick:coast")
 await frame()
 check(f.active,"full UI entry")
 g.back()
 check(g.page=="" and not f.active,"back key")
 g.display("phone")
 check(g.venues.launch(g,"coast") and f.active,"phone entry")
 await frame()
 f.close(g)
 await frame()

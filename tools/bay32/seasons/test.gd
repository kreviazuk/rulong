extends "res://tools/bay32/seasons/fixture.gd"

# -- --smoke --coast [--visual --shots=/absolute/output]
# Every capture uses the real coast stage, playable camera and game UI.
var output=""
var rain_field
var captured=0

func run():
 if not boot():return
 if visual:
  var base=OS.get_environment("HOME").path_join("seasons")
  for arg in OS.get_cmdline_user_args():
   if arg.begins_with("--shots="):base=arg.trim_prefix("--shots=")
  output=base.path_join("%dx%d"%[root.size.x,root.size.y])
  check(DirAccess.make_dir_recursive_absolute(output)==OK,"capture folder")
  print("Seasons captures ",output)
 check(g.sim.valid(initial) and g.sim.valid(JSON.parse_string(JSON.stringify(initial))),"old save and JSON round trip")
 for level in [1,0,2]:
  if f.quality!=level:
   var old=f.stage.viewport
   rebuild(level)
   await process_frame
   check(not is_instance_valid(old),"prior street freed")
  await tier(level)
 sample(initial.day,initial.time)
 check(g.s==initial and not g.sim.local and not g.slots,"no change to life, date, extensions or slots")
 check(not g.language.chinese and g.language.path=="","no language preference written")
 check(not visual or captured==22,"full render sequence")
 await shutdown("Seasons")

func tier(level):
 var s=f.stage
 viewpoint(CAFE)
 rain_field=s.shower.multimesh
 await cafe_load(8,"summer","Clear",1)
 await cafe_load(24,"snow","Light snow",3)
 sample(initial.day,initial.time)
 f.sync_light(g)
 var original=street_resources(s)
 var children=s.get_child_count()
 if visual:
  # Freeze the same spring camera, mirror and traffic for all three reads.
  # attach() samples the current frame at dt=0. Resume only after release.
  await measure("base")
  module.attach(g,f)
  await measure("seasons")
  module.release()
  await measure("released")
 module.attach(g,f)
 weather_step(.05)
 var report=module.stats()
 check(report.attached and report.state.quality==level,"active quality "+str(level))
 check(report.art.trees>0 and report.art.visible>0 and report.art.pines>0,"street and mountain vegetation")
 check(s.get_child_count()==children+1,"one seasonal container")
 check(s.get_node("CoastHorizon").get_child_count()==original.horizon,"independent of horizon")
 check(s.reflection==null if level==0 else s.reflection!=null,"native mirror policy")
 canopy_culling(s)
 print("Tier ",level," vegetation ",report.art)
 await capture(["low","spring","high"][level])
 if level==1:
  await seasons()
  await timeline()
  previews()
  await power_and_locale()
  pauses()
 else:
  sample(24,480)
  viewpoint(TRAIL)
  advance()
  weather("Light snow",3)
  await capture("snow_"+str(level))
  sample(10,1050)
  viewpoint(WEST)
  advance()
  if level==0:check(not find_flash(160),"no flashes in low quality")
  module.set_reduced_motion(true)
  check(not find_flash(160),"reduced motion at tier "+str(level))
  module.set_reduced_motion(false)
 sample(initial.day,initial.time)
 viewpoint(CAFE)
 advance()
 var saved=g.s.duplicate(true)
 module.release()
 module.release()
 await process_frame
 check(s.get_child_count()==children and not module.stats().attached,"all seasonal nodes released")
 check(street_resources(s)==original,"original terrain, tree materials, sky, navigation and particles")
 check(saved==g.s,"idempotent release preserves save")
 module.attach(g,f)
 module.attach(g,f)
 advance()
 await process_frame
 check(module.stats().attached and s.get_child_count()==children+1,"single container on repeat attach")
 weather("Clear",0)
 module.release()

func cafe_load(day,label,sky,season):
 # Fix traffic, camera, time and precipitation for the before/after pair.
 sample(day,660)
 f.sync_light(g)
 var s=f.stage
 s.update(0.,f.point,f.heading,false,true)
 if visual:await measure(label+"_base")
 module.attach(g,f)
 weather_step(.05)
 weather(sky,season)
 var detail=s.get_node("BaySeasons/SeasonalShoots")
 var shade=detail.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 check(shade==(season==1 and f.quality>0),"summer shadow budget")
 if visual:await measure(label)
 module.release()

func canopy_culling(s):
 var group=s.get_node("BaySeasons")
 check(group.find_children("*","CollisionObject3D",true,false).is_empty(),"no road or door collision")
 check(group.find_children("*","GPUParticles3D",true,false).is_empty() and group.find_children("*","CPUParticles3D",true,false).is_empty(),"no additional particle emitters")
 var nearest
 for pair in s.trees:
  if pair.size()!=4 or not pair[0].visible:continue
  if nearest==null or s.cam.position.distance_squared_to(pair[0].position)<s.cam.position.distance_squared_to(nearest.position):
   nearest=pair[0]
 check(nearest!=null,"visible broadleaf camera blocker")
 if not nearest:return
 var count=module.stats().art.visible
 nearest.visible=false
 module.tick(g,f,.0)
 check(module.stats().art.visible==count-1,"crown follows the camera blocker without a one-frame ghost")
 nearest.visible=true
 module.tick(g,f,.0)
 check(module.stats().art.visible==count,"crown returns in the same batch")

func street_resources(s):
 var trees={}
 for item in s.get_children():
  if item is MeshInstance3D and item.mesh in [s.library.tree_a,s.library.far_tree_a]:
   trees[item.get_instance_id()]=[item.material_override,item.transform,item.layers,item.visibility_range_end]
 var pine=s.get_node("PineRange")
 for item in pine.get_children():
  if item is GeometryInstance3D:trees[item.get_instance_id()]=item.material_override
 var far=s.get_node("CoastHorizon")
 var materials=[]
 for item in far.find_children("*","MeshInstance3D",true,false):materials.append(item.get_active_material(0))
 return {"trees":trees,"sky":s.env.sky,"sky_mat":s.sky_mat,"horizon":far.get_child_count(),
  "materials":materials,"stops":f.guide.NAMES.size(),"buildings":s.district.buildings.size(),
  "obstacles":s.obstacles.duplicate(true),"showers":s.shower.multimesh,"particles":s.shower.multimesh.instance_count}

func weather(sky,season):
 var info=module.stats().state
 var s=f.stage
 var field=s.shower.multimesh
 var front={"Clear":0,"Light rain":1,"Light snow":2,"Cloudy":3,"Breezy":4+season}[sky]
 check(info.weather==sky and info.season==season and s.front==front,"forecast and front "+sky)
 check(info.minutes==g.sky.current_time(g.s) and info.preview==g.sky.preview,"clock and preview source")
 check(field==rain_field and field.instance_count==[620,1420,2800][f.quality],"one native shower")
 check(field.visible_instance_count==(field.instance_count/7 if sky=="Breezy" else -1),"native falling density")
 check(s.shower.visible==(sky in ["Light rain","Light snow","Breezy"]),"native particles "+sky)
 check(is_equal_approx(info.wind_dir.length(),1.) and info.wind>=0. and info.wind<=1.,"wind vector")
 for key in ["fog","lightning","rainbow","humidity","night"]:
  check(info[key]>=0. and info[key]<=1.,"bounded "+key)

func seasons():
 # Same lens, time and Clear front in all four quarters.
 var detail=f.stage.get_node("BaySeasons/SeasonalShoots")
 var meshes=[]
 for i in 4:
  sample([1,8,16,22][i],480)
  advance()
  weather("Clear",i)
  var mesh=detail.multimesh.mesh
  check(mesh!=null and not meshes.has(mesh) and module.stats().art.season==i,"distinct seasonal mesh")
  meshes.append(mesh)
  check(module.stats().art.visible>0,"season remains visible "+str(i))
  if i>0:await capture(["spring","summer","fall","winter"][i])
 viewpoint(SHORE)
 var native=f.stage.shower.material_override
 sample(2,630)
 advance()
 weather("Breezy",0)
 var breeze=module.stats().state.wind
 await capture("petals")
 sample(15,0)
 advance()
 var continuous=module.stats().state
 check(continuous.weather=="Breezy" and continuous.previous=="Clear" and continuous.age==1440.,"continuous front across the summer boundary")
 sample(15,630)
 advance()
 weather("Breezy",2)
 await capture("leaves")
 viewpoint(NORTH)
 for day in [2,15]:
  sample(day,630)
  advance()
  weather("Breezy",Climate.season(day))
  check(module.stats().art.visible>0,"north end crowns")
  await capture("north_petals" if day==2 else "north_leaves")
 check(f.stage.shower.material_override!=native,"autumn leaves reuse the existing field")
 module.release()
 check(f.stage.shower.material_override==native,"release during breeze restores the native shower")
 module.attach(g,f)
 check(f.stage.shower.material_override!=native,"breeze returns on re-entry")
 sample(24,480)
 viewpoint(TRAIL)
 advance()
 weather("Light snow",3)
 check(f.stage.shower.material_override==native,"snow restores native material after leaves")
 check(module.stats().state.wind<breeze,"wind responds to the front")
 await capture("snow")
 sample(16,630)
 advance()
 await capture("ridge")

func timeline():
 viewpoint(WEST)
 sample(1,480)
 advance()
 check(module.stats().feedback.fog and module.stats().state.fog>0.,"dawn mist")
 var dawn=module.stats()
 weather_step(.25)
 var offset=module.stats().feedback.drift-dawn.feedback.drift
 check(offset.is_equal_approx(dawn.state.wind_dir*dawn.state.wind*.25),"wind carries mist")
 await capture("mist")
 sample(3,719)
 advance()
 weather("Light rain",0)
 check(not module.stats().feedback.rainbow,"no premature arch")
 sample(3,725)
 advance()
 weather("Cloudy",0)
 var after=module.stats()
 check(after.state.previous=="Light rain" and after.state.age==5 and after.feedback.rainbow,"rain break at noon")
 check(not after.feedback.fog,"mist lifted")
 await capture("rainbow")
 sample(3,765)
 advance()
 check(not module.stats().feedback.rainbow and module.stats().state.humidity<after.state.humidity,"short arch dries out")
 sample(10,1050)
 advance()
 weather("Light rain",1)
 var light=[f.stage.sun.light_energy,f.stage.env.tonemap_exposure,f.stage.env.ambient_light_energy]
 var start=g.time
 check(find_flash(600),"distant lightning during rain")
 check(g.time>start and g.s.day==10 and g.s.time==1050,"rain advances without changing the calendar")
 check(light==[f.stage.sun.light_energy,f.stage.env.tonemap_exposure,f.stage.env.ambient_light_energy],"no global flash")
 await capture("lightning")
 module.set_reduced_motion(true)
 var still=module.stats()
 check(not find_flash(600) and module.stats().state.reduced_motion,"no flashes in quiet mode")
 check(still.feedback.drift==module.stats().feedback.drift and still.clock==module.stats().clock,"motion frozen")
 module.set_reduced_motion(false)
 sample(10,1142)
 advance()
 weather("Breezy",1)
 check(module.stats().feedback.rainbow and not module.stats().feedback.lightning,"evening shower breaks")
 await capture("afterglow")
 sample(10,1170)
 advance()
 check(not module.stats().feedback.rainbow and f.stage.hours==2,"no rainbow after dark")
 sample(24,724)
 advance()
 check(module.stats().state.previous=="Light snow" and not module.stats().feedback.rainbow,"snow is not rain")

func find_flash(limit):
 for i in limit:
  weather_step(.05)
  if module.stats().feedback.lightning:return true
 return false

func previews():
 sample(3,480)
 advance()
 var live=module.stats().state
 var pose=[f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom]
 var saved=g.s.duplicate(true)
 for i in 4:
  for period in 4:
   preview(i,period,false)
   advance()
   weather("Clear",i)
   check(f.stage.hours==[0,0,1,2][period],"preview light")
   preview(i,period,true)
   advance()
   weather("Light snow" if i==3 else "Light rain",i)
 preview(1,1,true)
 advance()
 preview(1,1,false)
 advance()
 check(module.stats().feedback.rainbow,"preview rain to sun")
 weather_step(23.0)
 check(not module.stats().feedback.rainbow,"preview arch expires as the calendar remains still")
 preview(1,1,true)
 advance()
 preview(1,1,false)
 advance()
 preview(2,1,false)
 advance()
 check(not module.stats().feedback.rainbow,"no rainbow carried across seasons")
 preview(3,3,true)
 advance()
 module.release()
 check(g.sky.preview and f.stage.hours==0 and f.stage.rain and f.stage.horizon.last_minute==g.s.time,"release inside preview restores real light")
 g.sky.preview=false
 module.attach(g,f)
 advance()
 check(module.stats().state==live and f.stage.rain,"return to actual weather")
 for hour in [0,1,2]:
  f.preview=hour
  advance()
  check(f.stage.hours==hour and f.stage.front==(1 if hour==2 else 0),"coast video preview")
 f.preview=-1
 advance()
 check(module.stats().state==live and g.s==saved,"no preview history or save pollution")
 check(pose==[f.point,f.heading,f.stage.orbit,f.stage.elevation,f.stage.zoom],"street pose restored")

func power_and_locale():
 viewpoint(CAFE)
 sample(8,1230)
 advance()
 check(f.stage.hours==2 and f.stage.garden.halos.visible,"cafe lights")
 await capture("night")
 var ext=g.s.extensions.duplicate(true)
 g.s.extensions.get_or_add("lights",{})["gazette"]=News.initial(1)
 advance()
 check(f.stage.blackout and module.stats().state.blackout and not f.stage.garden.halos.visible,"blackout")
 await capture("outage")
 g.s.extensions=ext
 advance()
 check(not f.stage.blackout and f.stage.garden.halos.visible,"power restored")
 sample(initial.day,initial.time)
 advance()
 f.menu(g)
 for lang in ["en","zh"]:
  check(g.language.chinese==(lang=="zh") and f.mode=="menu","street menu "+lang)
  await capture(lang)
  f.command(g,"language")
 f.show(g,"walk")
 advance()

func pauses():
 var p=g.joy_origin()
 touch(7,p,true)
 drag(7,p+Vector2(0,-35))
 check(g.joystick_id==7 and g.finger_axis.length()>.2,"live stick held")
 var event=InputEventScreenTouch.new()
 event.index=7
 event.position=p
 event.canceled=true
 g._input(event)
 check(g.joystick_id<0 and g.finger_axis==Vector2.ZERO,"cancel clears stick")
 touch(8,p,true)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 module.suspend()
 var before=module.stats().clock
 module.tick(g,f,1.)
 check(g.joystick_id<0 and before==module.stats().clock,"app pause stops effects and cancels touch")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 module.resume()
 paused=true
 module.tick(g,f,1.)
 paused=false
 check(before==module.stats().clock,"tree pause")
 f.stage.set_rendering(false)
 module.tick(g,f,1.)
 f.stage.set_rendering(true)
 check(before==module.stats().clock,"hidden viewport")
 weather_step(.05)
 check(module.stats().clock>before,"resume")

func redraw():
 g.ui.queue_redraw()
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false)

func capture(label):
 if not visual:return
 await redraw()
 var image=root.get_texture().get_image()
 check(image!=null and image.get_size()==root.size,"native window "+label)
 if image==null:return
 check(image.save_png(output.path_join(label+".png"))==OK,"save "+label)
 captured+=1

func load_info(view,kind=Viewport.RENDER_INFO_TYPE_VISIBLE):
 if not view:return [0,0]
 return [view.get_render_info(kind,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),view.get_render_info(kind,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]

func measure(label):
 await redraw()
 var main=load_info(f.stage.viewport)
 var mirror=load_info(f.stage.reflection)
 var shadows=load_info(f.stage.viewport,Viewport.RENDER_INFO_TYPE_SHADOW)
 check(main[0]>0 and main[1]>0,"measured live draw calls")
 print("PERF ",f.quality," ",label," size=",f.stage.viewport.size," draws/primitives=",main," mirror=",mirror," shadows=",shadows)

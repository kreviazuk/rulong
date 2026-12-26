extends Node3D
const Life=preload("res://scripts/life.gd")
const RubyLook=preload("res://scripts/features/ruby_look.gd")
const Venues=preload("res://scripts/venues.gd")
const Extensions=preload("res://scripts/extensions.gd")
var venues=Venues.new(Life.KEY)
const GRID=[[7,6,9,8,5],[3,1,0,2,4],[12,10,11,13,14]]
const STEP=.5
var sim
var s
var world=Node3D.new()
var inside=Node3D.new()
var cam=Camera3D.new()
var key_light=DirectionalLight3D.new()
var env=Environment.new()
var town_art=preload("res://scripts/features/town_art.gd").new()
var canopy=preload("res://scripts/features/canopy.gd").new(town_art.grain)
var facades=preload("res://scripts/features/facades.gd").new(town_art.grain)
var sky=Life.Climate.new()
var horizon=preload("res://scripts/features/horizon.gd").new()
var source={}
var blocks=[]
var placements=[]
var occluders=[]
# Town props can be moved or re-parked. Sizes are local half extents at the base.
const NEAR_PROPS={
 "lamp":Vector3(.31,3.8,.31), "bench":Vector3(1.04,1.09,.45),
 "hedge":Vector3(.87,1.13,.43), "fountain":Vector3(1.43,2.56,1.43),
 "sailboat":Vector3(1.74,3.58,.76)}
var foreground={}
var near_view=false
var signs=[]
var traffic=[]
var boats=[]
var residents=[]
var visitors=[]
var streetlights=[]
var hero
var clerk
const CafeFloor=preload("res://scripts/features/cafe_floor.gd")
var cafe_floor=CafeFloor.new()
var cafe_people=[]
var cafe_approach=-1
var cafe_zoom=12.8
var cafe_task=false
var kid
var pos=Vector2.ZERO
var doorway=Vector2.ZERO
var room=-1
const DEFAULT_PITCH=.51
const MIN_PITCH=-.12
const MAX_PITCH=.98
var desired_pitch=DEFAULT_PITCH
var pitch=DEFAULT_PITCH
var yaw=.29
var orbit=.29
var distance=11.7
var desired_zoom=11.7
var time=0.0
var auto_id=-1
var path=PackedVector2Array()
var grid=AStarGrid2D.new()
var finger_axis=Vector2.ZERO
var view=Vector2(1000,500)
var outdoors_yaw=.29
var mount
var wheels=[]
var fx_light
var target=Vector3.ZERO
var arrived=-1
var scene_room
var visit_camera=false
func at(p,y=.06):return Vector3(p.x,y,p.y)
func two(point):return Vector2(point.x,point.z)
func model(key,parent,point=Vector3.ZERO,scale_factor=1.0,ang=0.0):
 if not source.has(key):source[key]=load("res://assets/models/"+key+".glb")
 var obj=source[key].instantiate()
 parent.add_child(obj)
 obj.position=point
 obj.scale=Vector3.ONE*scale_factor
 obj.rotation.y=ang
 if parent==world:
  if key in ["bench","fountain","sailboat"] or key.begins_with("auto"):town_art.finish(obj,town_art.timber)
  canopy.attach(key,obj)
  facades.attach(key,obj)
  if NEAR_PROPS.has(key):track_foreground(obj,NEAR_PROPS[key])
  elif key.begins_with("auto"):track_foreground(obj,Vector3(1.76,1.78,.85))
 return obj
func track_foreground(node,extent):
 var bounds=AABB(Vector3(-extent.x,0.,-extent.z),Vector3(extent.x*2.,extent.y,extent.z*2.))
 foreground[node]=bounds
 node.tree_exiting.connect(func():foreground.erase(node),CONNECT_ONE_SHOT)
func clear_sightline(point):
 # Reuse town occlusion for low views, without affecting navigation or ticking.
 var low=pitch<.38
 if not low and not near_view:return
 near_view=low
 var lens=cam.position
 for prop in foreground:
  var visible_now=true
  if low and lens.distance_squared_to(prop.position)<169.:
   var bounds=prop.transform*foreground[prop]
   visible_now=not bounds.grow(.19).intersects_segment(lens,point)
   if visible_now and bounds.grow(.86).has_point(lens):visible_now=false
  prop.visible=visible_now
 for actor in residents+visitors:
  var at_actor=actor.node.position
  if pos.distance_squared_to(two(at_actor))>=26*26:continue
  # Only hide a passer-by who would fill the lens at arm's length.
  actor.node.visible=not low or lens.distance_squared_to(at_actor+Vector3.UP)>2.56
func person(id,parent):
 var n=Node3D.new()
 parent.add_child(n)
 var footprint=MeshInstance3D.new()
 footprint.mesh=town_art.footprint
 footprint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 footprint.scale.z=.72
 n.add_child(footprint)
 var rig=Node3D.new()
 n.add_child(rig)
 var parts=[]
 for part in ["body","armL","armR","legL","legR"]:
  var pivot=Node3D.new()
  var offset=Vector3.ZERO
  var direction=-1 if part.ends_with("L") else 1
  if part.begins_with("arm"):offset=Vector3(direction*.218,.953,0)
  if part.begins_with("leg"):offset=Vector3(direction*.10,.507,0)
  rig.add_child(pivot)
  pivot.position=offset
  model("p"+str(id)+"_"+part,pivot,-offset)
  parts.append(pivot)
 if id==16:n.scale=Vector3.ONE*.79
 if id==0:n.scale=Vector3.ONE*1.08
 var actor={"rig":rig,"node":n,"parts":parts,"id":id,"phase":0.0,"amount":0.0,"aim":0.0}
 if parent in [world,inside,self]:town_art.dress(actor)
 if id==16 and parent in [world,inside]:style_ruby(actor)
 if id==0 and venues.wardrobe!=null:venues.wardrobe.apply(self,actor)
 return actor
func style_ruby(actor,framing=0.):
 var age=Life.GrowthBook.age(s)
 RubyLook.dress(self,actor,age)
 RubyLook.pin(actor,Life.GrowthBook.favorite(s))
 # Fixed-camera scenes reserve headroom for props and bubble animation.
 if framing>0.:actor.node.scale=Vector3.ONE*framing*RubyLook.CROWN/RubyLook.local_height(age)
 else:actor.node.scale*=RubyLook.in_town(age)
func refresh_ruby():
 for actor in visitors:
  if actor.id==16:style_ruby(actor)
 if kid!=null:style_ruby(kid)
func animate(a,motion,dt):
 var walking=motion.length()>.01
 if walking:a.aim=atan2(motion.x,motion.y)
 a.node.rotation.y=lerp_angle(a.node.rotation.y,a.aim,1-exp(-15*dt))
 a.amount=move_toward(a.amount,1 if walking else 0,dt*7)
 a.phase+=dt*(11.6 if a.id==0 else 8.6)
 var swing=sin(a.phase)*a.amount
 if a.id==0:
  mount.visible=cycling()
  if mount.visible:
   a.rig.rotation.x=.14
   a.rig.position=Vector3(0,.211+.006*sin(a.phase),0)+Vector3(0,.507,0)-a.rig.basis*Vector3(0,.507,0)
   a.parts[0].position.y=0
   for k in [1,2]:a.parts[k].rotation.x=deg_to_rad(-61)
   for k in [3,4]:a.parts[k].rotation.x=deg_to_rad(-34+cos(a.phase*.76)*10*(-1 if k==3 else 1))
   for wheel in wheels:wheel.rotate_x(motion.length()*dt/.266)
   return
  a.rig.rotation=Vector3.ZERO
  a.rig.position=Vector3.ZERO
 a.parts[0].position.y=abs(swing)*.051+.014*sin(time*2.8+a.id)
 a.parts[1].rotation.x=swing*.58
 a.parts[2].rotation.x=-swing*.58
 a.parts[3].rotation.x=-swing*.78
 a.parts[4].rotation.x=swing*.78

func in_coast_hall():return false
func cycling():return room<0 and not in_coast_hall() and s.bike and s.ride_on
func setup_lighting():
 var space=WorldEnvironment.new()
 add_child(space)
 space.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("93d9ed")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f5f5ff")
 env.ambient_light_energy=.73
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 add_child(key_light)
 key_light.rotation_degrees=Vector3(-47,-33,0)
 key_light.shadow_enabled=true
 key_light.shadow_normal_bias=1.35
 key_light.shadow_bias=.18
 key_light.shadow_opacity=.79
 key_light.directional_shadow_max_distance=31
 key_light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 key_light.light_color=Color("fff1d4")
 key_light.light_energy=1.28
 add_child(cam)
 cam.current=true
 cam.fov=42
 cam.near=.15
 cam.far=210
 fx_light=OmniLight3D.new()
 add_child(fx_light)
 fx_light.omni_range=9
 fx_light.light_color=Color("ffdda6")
 fx_light.light_energy=.95
func lighting():
 var outside=room<0 and not in_coast_hall()
 if outside and venues.coast!=null:return
 var hour=sky.current_time(s)/60.
 var weather=sky.weather(s)
 var season=sky.current_season(s)
 var cloud=1. if weather in ["Light rain","Light snow"] else (.58 if weather=="Cloudy" else 0.)
 var wind=.96 if weather=="Breezy" else (.7 if weather=="Light rain" else .26)
 var sunset=[18.4,18.85,18.0,17.5][season]
 var night=smoothstep(sunset-1.1,sunset+.95,hour) if outside else 0.
 var dusk=(1.-smoothstep(.32,1.85,absf(hour-(sunset-.62))))*(1.-.68*cloud)
 var morning=1.-smoothstep(7.,10.,hour)
 if outside:
  canopy.apply(season,weather,night,wind)
  horizon.apply(hour,sunset,season,cloud,wind,night,dusk,morning)
  facades.apply(season,weather,night,sky.festival(s))
  var progress=clampf((hour-8.)/10.,0.,1.)
  var elevation=37.+23.*sin(progress*PI)
  key_light.rotation_degrees=Vector3(-lerpf(elevation,48.,night),lerpf(-49.,63.,progress),0)
  key_light.shadow_opacity=lerpf(.84,.32,cloud)*(1.-night*.55)
  key_light.light_color=Color("fff1d8").lerp(Color("ffeacb"),morning).lerp(Color("ffb974"),dusk).lerp(Color("99beff"),night)
  key_light.light_energy=lerpf(.472-.243*cloud,.205,night)
  env.ambient_light_color=Color("d9e5ff").lerp(Color("c9d5e4"),cloud).lerp(Color("dbbbcf"),dusk*.60).lerp(Color("7b94cd"),night)
  env.ambient_light_energy=lerpf(.452+.09*cloud,.395,night)
  env.background_color=Color("88cedf").lerp(Color("97b3ca"),cloud).lerp(Color("ffa277"),dusk).lerp(Color("203559"),night)
 else:
  key_light.rotation_degrees=Vector3(-47,-33,0)
  key_light.shadow_opacity=.72
  key_light.light_energy=.31
  key_light.light_color=Color("ffebce")
  env.ambient_light_color=Color("ffece3")
  env.ambient_light_energy=.475
  env.background_color=Color("3b6361")
 fx_light.visible=not outside or night>.12
 fx_light.position=Vector3(0,4,1.6) if not outside else at(pos+Vector2(.5,1),3.3)
 fx_light.light_energy=.255 if not outside else night*1.15
 for lamp in streetlights:
  lamp.visible=night>.12 and room<0 and two(lamp.position).distance_squared_to(pos)<165
  lamp.light_energy=1.65*night

func solid(center,size):
 blocks.append(Rect2(center-size*.5,size))
func tree(where,t,h):
 var plant=model("tree"+str(t),world,at(where),h,where.x*.392)
 solid(where,Vector2.ONE*.9)
 occluders.append([plant,AABB(at(where-Vector2.ONE*(.91*h),.4),Vector3(1.82,3.8,1.82)*h)])
func build_town():
 add_child(world)
 add_child(inside)
 inside.visible=false
 setup_lighting()
 if venues.coast==null:_build_legacy_street()
 else:world.visible=false
 hero=person(0,self)
 hero.node.visible=venues.coast==null
 mount=model("bicycle",hero.node)
 for z in [-.46,.55]:wheels.append(model("wheel",mount,Vector3(0,.266,z)))
 mount.visible=cycling()
 hero.node.position=at(pos)
 hero.aim=.14
 hero.node.rotation.y=.14
 lighting()
 camera_move(1,true)

func _build_legacy_street():
 model("lagoon",world)
 model("island",world)
 horizon.install(self)
 placements.resize(15)
 signs.resize(15)
 for r in 3:
  var z=-18+r*16
  for c in 5:
   var id=GRID[r][c]
   var b=Vector2((c-2)*11.5,z)
   placements[id]=b
   var house=model(Life.KEY[id],world,at(b))
   var bounds=AABB(at(b-Vector2(3.51,2.51),.12),Vector3(7.02,5.63,5.13))
   signs[id]=[house,bounds]
   occluders.append(signs[id])
   solid(b+Vector2(0,.02),Vector2(7.7,5.97))
   for side in [-1,1]:
    var p=b+Vector2(side*4.12,.7 if side<0 else -1.18)
    tree(p,(id*3+c+(1 if side==1 else 0))%5,.82+.128*posmod(id+side,3))
    if side==-1:
     model("hedge",world,at(b+Vector2(-4.15,-1.49)),.83,1.57)
    else:model("hedge",world,at(b+Vector2(4.19,1.43)),.82,1.57)
    solid(b+Vector2(side*4.12,0),Vector2(1.21,5.2))
   var lp=b+Vector2(-3.26,5.48)
   model("lamp",world,at(lp))
   var warm=OmniLight3D.new()
   warm.position=at(lp,3.17)
   warm.omni_range=5.5
   warm.light_color=Color("ffc16b")
   world.add_child(warm)
   streetlights.append(warm)
   if c%2==r%2:model("bench",world,at(b+Vector2(3.53,5.42)),.88,PI)
   if r>0 and c%2==1:
    var p=b+Vector2(0,-4.12)
    model("fountain",world,at(p),.67)
    solid(p,Vector2(3,2.65))
   else:
    tree(b+Vector2(2.7,-4),posmod(id+3,5),.97)
    tree(b+Vector2(-2.85,-4),posmod(id+2,5),1.1)
   var a=person(id+1,world)
   a.base=b+Vector2(-1.52,3.54)
   a.node.position=at(a.base)
   residents.append(a)
  for lane in [-1,1]:
   var car=model("auto"+str((r+(1 if lane>0 else 3))%4),world,Vector3(-18+lane*7+r*2,.027,z+8+lane),1,0 if lane>0 else PI)
   traffic.append([car,lane*(3.05+r*.46)])
 for i in range(15):tree(Vector2(-31+4.47*i,-24.5),i%5,1.2+.13*(i%4))
 for j in 10:
  var boat=model("sailboat",world,Vector3(-35+j*7.33,-1.28,30+j%3*4),1+j%2*.44,j*.73)
  boats.append(boat)
 # Ruby joins through the household schedule when the game starts.
 for i in range(17,21):
  var a=person(i,world)
  a.base=Vector2(sin(float(i)*13.692)*20.5,[-13.27,18.43,2.26,2.94,19.18][i-16])
  a.node.position=at(a.base)
  visitors.append(a)
 pos=Vector2(s.home[0],s.home[1])
 nav_setup()
 if blocked(pos):pos=Vector2(1.8,3.15)

func nav_setup():
 grid.region=Rect2i(-56,-46,113,98)
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
 grid.update()
 for rect in blocks:
  var low=Vector2i((rect.position/STEP).floor())
  var high=Vector2i((rect.end/STEP).ceil())
  for i in range(low.x,high.x+1):
   for j in range(low.y,high.y+1):
    var cell=Vector2i(i,j)
    if grid.is_in_boundsv(cell) and rect.has_point(Vector2(cell)*STEP):grid.set_point_solid(cell)
func cell_at(p):
 var base=Vector2i((p/STEP).round())
 for r in 10:
  for y in range(-r,r+1):
   for x in range(-r,r+1):
    var cell=base+Vector2i(x,y)
    if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):return cell
 return null
func visiting():return venues.visit!=null and venues.visit.active()
func blocked(p):
 if visiting():return venues.visit.floor_plan.blocked(p)
 if room==2 and venues.market.active():return venues.market.floor.blocked(p)
 if room==0:return cafe_floor.blocked(p)
 if room>=0:return not Rect2(-2.64,-.17,5.28,3.55).has_point(p)
 if abs(p.x)>28 or p.y< -23 or p.y>25.43:return true
 for box in blocks:
  if box.has_point(p):return true
 return false
func walk_to(point,id=-1):
 stop_walk()
 if visiting():
  path=venues.visit.floor_plan.route(pos,point)
  return
 if room==2 and venues.market.active():
  path=venues.market.floor.route(pos,point)
  return
 if room==0:
  path=PackedVector2Array(cafe_floor.route(pos,point))
  return
 if room>=0:
  path.append(point.clamp(Vector2(-2.52,-.09),Vector2(2.52,3.28)))
  return
 var src=cell_at(pos)
 var dst=cell_at(point.clamp(Vector2(-28,-23),Vector2(28,25.4)))
 if src==null or dst==null:return
 path=grid.get_point_path(src,dst)
 auto_id=id
func stop_walk():
 if visiting():venues.visit.dest=-1
 if room==2 and venues.market!=null:venues.market.dest=-1
 cafe_approach=-1
 path.clear()
 auto_id=-1
 finger_axis=Vector2.ZERO
 arrived=-1
func doorstep(i):return placements[i]+Vector2(.05,3.88)
func nearest():
 if room>=0:return room
 if venues.coast!=null:
  var coast=venues.coast
  if not coast.active or not is_instance_valid(coast.stage):return -1
  var id=0 if coast.at_cafe() else coast.stage.district.entrance(coast.point)
  # Map-only destinations have no legacy job or conversation table.
  return id if id<Life.KEY.size() else -1
 var result=-1
 var best=3.32
 for i in placements.size():
  var d=pos.distance_to(doorstep(i))
  if d<best:
   best=d
   result=i
 return result
func start_room(id):
 if room>=0:leave_room()
 stop_walk()
 outdoors_yaw=orbit
 doorway=pos
 room=id
 world.visible=false
 inside.visible=true
 hero.node.visible=true
 scene_room=model(venues.model_name(id),inside)
 town_art.finish(scene_room,town_art.cafe if id==0 else town_art.room)
 town_art.tabletop(inside,id)
 clerk=person(id+1,inside)
 clerk.node.position=Vector3(0,.065,-2.03)
 if id in [1,6] and sim.has_child():
  kid=person(16,inside)
  kid.node.position=Vector3(1.86,.07,1.05)
  kid.aim=-.75
 pos=Vector2(.23,2.08)
 if id==0:
  pos=CafeFloor.ENTRY
  cafe_zoom=12.8
  for i in CafeFloor.GUESTS.size():
   var guest=person(17+i,inside)
   guest.node.position=at(CafeFloor.GUESTS[i])
   guest.aim=CafeFloor.YAW[i]
   guest.node.rotation.y=guest.aim
   cafe_people.append(guest)
 hero.node.position=at(pos)
 hero.aim=PI
 hero.node.rotation.y=PI
 orbit=.235
 if id==2 and sim.is_solo():venues.market.enter(self)
 if venues.visit!=null:venues.visit.enter(self,id)
 camera_move(1,true)
 lighting()
func leave_room():
 if room<0:return
 if venues.visit!=null:venues.visit.release()
 stop_walk()
 pos=doorway
 room=-1
 world.visible=venues.coast==null
 inside.visible=false
 hero.node.visible=venues.coast==null
 for n in inside.get_children():n.queue_free()
 clerk=null
 cafe_people.clear()
 cafe_task=false
 kid=null
 scene_room=null
 orbit=outdoors_yaw
 hero.aim=orbit
 hero.node.rotation.y=orbit
 hero.node.position=at(pos)
 camera_move(1,true)
 lighting()
func camera_move(dt,snap=false):
 if room<0 and venues.coast!=null:return
 if visit_camera and room>=0:
  cam.position=Vector3(.18,2.23,7.36)
  cam.look_at(Vector3(0,.79,1.63))
  return
 var fade=1.0 if snap else 1-exp(-dt*10.5)
 yaw=lerp_angle(yaw,orbit,fade)
 if visiting():
  venues.visit.camera(self,fade)
  return
 distance=lerpf(distance,desired_zoom,fade)
 var angle=.55
 var radius=12.65
 var look=Vector3(pos.x*.10,1.05,.01)
 if room==2 and venues.market.active():
  angle=.72
  radius=venues.market.zoom
  look=Vector3(clampf(pos.x,-14.7,14.7),.83,clampf(pos.y-1.4,-11.4,9.15))
 if room==0 and not cafe_task:
  angle=.59
  radius=cafe_zoom
  look=Vector3(pos.x*.76,1.,clampf(pos.y*.76-.42,-.45,5.25))
 if room<0:
  pitch=lerpf(pitch,desired_pitch,fade)
  angle=pitch
  # Ease in behind the player when the camera levels out. Keep the original
  # framing untouched at the default angle and keep the lens above the street.
  var high=smoothstep(.03,DEFAULT_PITCH,angle)
  # At the nearest pinch, frame Alex at eye level. Distant and overhead
  # views keep the full reach of the original lens.
  var close=1.-smoothstep(7.6,10.5,distance)
  radius=distance*lerpf(.54-.15*close,1.,high)
  var eye=clampf(radius*.31,1.36-.19*close,2.08)
  look=at(pos,lerpf(eye,2.12 if s.compact else 1.76,high))
 target=target.lerp(look,fade)
 cam.position=target+Vector3(sin(yaw)*cos(angle),sin(angle),cos(yaw)*cos(angle))*radius
 if room<0:cam.position.y=maxf(.87,cam.position.y)
 cam.look_at(target)
 if room<0:
  horizon.follow(cam,angle,0. if snap else dt)
  var point=at(pos,1.21)
  clear_sightline(point)
  for item in occluders:
   var bounds=item[1].grow(.23) if near_view else item[1]
   item[0].visible=not bounds.intersects_segment(cam.position,point)
func touch_scene(pixel):
 var a=cam.project_ray_origin(pixel)
 var b=cam.project_ray_normal(pixel)
 if room<0:
  var best=1e6
  var found=-1
  for i in signs.size():
   if not signs[i][0].visible:continue
   var hit=signs[i][1].intersects_ray(a,b)
   if hit!=null and a.distance_to(hit)<best:
    best=a.distance_to(hit)
    found=i
  if found>=0:return found
 var p=Plane(Vector3.UP,.04).intersects_ray(a,b)
 if p!=null and (room>=0 or (absf(p.x)<=33.5 and absf(p.z)<=26.5)):walk_to(two(p))
 return -1
func move_player(dt,motion):
 var speed=6.7 if cycling() else 4.15
 var step=Vector2.ZERO
 if motion.length()>.08:
  cafe_approach=-1
  if room==2:venues.market.dest=-1
  if visiting():venues.visit.dest=-1
  path.clear()
  auto_id=-1
  motion=motion.limit_length().rotated(-yaw)
  step=motion*speed*dt
 elif not path.is_empty():
  var dest=path[0]
  var diff=dest-pos
  var len=minf(diff.length(),dt*speed*1.25)
  step=diff.normalized()*len
  if len>=diff.length()-.0001:path.remove_at(0)
 var old=pos
 if step!=Vector2.ZERO:
  var next=pos+step
  if not blocked(next):pos=next
  else:
   if not blocked(pos+Vector2(step.x,0)):pos.x+=step.x
   if not blocked(pos+Vector2(0,step.y)):pos.y+=step.y
   if auto_id>=0 and old.distance_squared_to(pos)<.000001:stop_walk()
  if room<0:
   s.home=[pos.x,pos.y]
   sim.dirty=true
  hero.node.position=at(pos)
 if auto_id>=0 and path.is_empty():
  if pos.distance_to(doorstep(auto_id))<1.2:arrived=auto_id
  auto_id=-1
 animate(hero,(pos-old)/dt,dt)
func street_tick(dt):
 if room>=0:
  animate(clerk,Vector2.ZERO,dt)
  for i in cafe_people.size():
   var diff=pos-CafeFloor.GUESTS[i]
   cafe_people[i].aim=atan2(diff.x,diff.y) if diff.length_squared()<4.84 else CafeFloor.YAW[i]
   animate(cafe_people[i],Vector2.ZERO,dt)
  if kid!=null:animate(kid,Vector2.ZERO,dt)
  return
 for a in residents+visitors:
  var old=two(a.node.position)
  var next=venues.people.walk(self,a,old,dt)
  a.node.position=at(next)
  var visible=pos.distance_squared_to(next)<26*26
  a.node.visible=visible
  if visible:animate(a,(next-old)/dt,dt)
 for item in traffic:
  var p=two(item[0].position)
  if abs(pos.y-p.y)<.98 and (pos.x-p.x)*sign(item[1])>0 and abs(pos.x-p.x)<2.67:continue
  item[0].position.x=wrapf(p.x+item[1]*dt,-30.8,30.8)
 for i in boats.size():
  boats[i].position.y=-1.25+sin(time*1.6+i)*.1
  boats[i].rotation.z=sin(time*1.12+i*.5)*.046

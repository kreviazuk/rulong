extends "res://tools/coast_test.gd"

# Exercise the live stage without installing the separate map or game modules.
# --smoke --coast [--visual | --visual_extra] [--tablet] writes optional stills to the QA HOME.
const STOPS=[
 ["Ring Toss",-63,29],["Star Catch",-44,29],["Harbor Dash",-29,29],
 ["Pin Break",-63,44],["Pier Hoops",-44,44],["Mole Meadow",-29,44],
 ["Sky Wheel",-54,44],["Lantern Hall",-36,36]
]
const ENDS=[
 [Vector2(-54,2),Vector2(-54,18.5)],
 [Vector2(-9.75,10),Vector2(-22,10)]
]
var tablet=false
var extra=false

func run():
 var args=OS.get_cmdline_user_args()
 extra="--visual_extra" in args
 visual="--visual" in args or extra
 tablet="--tablet" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast and a graphics device for --visual")
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 check(g.testing and not g.sim.local and not g.slots,"isolated game")
 var q=f.stage.district.bay.quay
 check(q.NAMES.size()==8 and q.GOALS.size()==8 and q.SPANS.size()==2,"all stops and bridges")
 check(q.polygons.size()==3 and q.paths.size()==3,"shoreline and two walking strips")
 if not failed:
  _sites(f.stage,q)
  _bridges(f.stage,q)
  _escort(f.stage,q)
  _aisles(f.stage,q)
  _routes(f.stage,q)
  _wheel(f.stage,q)
  _sight(f.stage,q)
  await _lighting(f.stage,q)
  await _rebuild()
 var last_view=f.stage.viewport
 f.close(g)
 await process_frame
 check(not is_instance_valid(last_view) and f.stage==null,"street released on exit")
 g.queue_free()
 for i in 3:await process_frame
 print("Quay land: ",checks," checks, passed=",checks-failed,", failures=",failed)
 quit(mini(1,failed))

func _sites(s,q):
 var d=s.district
 check(d.bay.SPANS.size()==5 and d.bay.shores.size()==4,"old islands and spans stay separate")
 check(q.WHEEL==Vector2(-54,49.5),"wheel anchor")
 var ground=s.get_node("LanternQuay").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var flat=ground.size()>2
 for v in ground:
  if not is_equal_approx(v.y,.15):flat=false
 check(flat,"island triangles at walking height")
 for i in STOPS.size():
  var p=Vector2(STOPS[i][1],STOPS[i][2])
  var label=STOPS[i][0]
  check(q.NAMES[i]==label and q.GOALS[i]==p,label+" map contract")
  check(q.nearby(p)==i and q.nearby(p+Vector2(.26,.16))==i,label+" local index")
  check(d.name_at(p)==q.NAME and d.entrance(p)==-1,label+" separate outdoor address")
  check(s.can_stand(p,0.) and is_equal_approx(s.ground_height(p),.15),label+" level approach")
  check(Geometry2D.is_point_in_polygon(p,q.paths[0]),label+" inside the bank")
  var stall=s.get_node("QuayBooth"+str(i))
  check(s._blocked(Vector2(stall.position.x,stall.position.z)),label+" solid shell")
  _pose(s,p,PI if i==6 else 0.,.095,8.6)
  var legible=false
  for node in stall.find_children("*","MeshInstance3D",true,false):
   if node.mesh is TextMesh and node.mesh.text==label and node.is_visible_in_tree():
    var center=node.to_global(node.mesh.get_aabb().get_center())
    if s.cam.is_position_in_frustum(center) and (s.cam.cull_mask&node.layers)!=0:
     legible=true
  check(legible,label+" sign in view at quality "+str(s.quality))
  var target=Vector3(p.x,.15,p.y)
  var hit=s.pick_ground(s.cam.unproject_position(target),p)
  check(hit!=null and hit.distance_to(target)<.02,label+" tap ray")
 for p in [Vector2(-54,29),Vector2(-54,12),Vector2(-13,10),d.BEACH]:
  check(q.nearby(p)==-1,"no stray action at "+str(p))
 for p in [Vector2(-73,32),Vector2(-54,56),Vector2(-40,15),Vector2(-17,16),Vector2(-29,10)]:
  check(not d.contains(p) and s._blocked(p),"outside shoreline "+str(p))

# Pull the stick in screen space. Every sample must reach its intended world
# position, including the bicycle's axles and Ruby's actual body on deck.
func _cross(s,a,b):
 var direction=a.direction_to(b)
 var heading=atan2(-direction.x,-direction.y)
 var count=ceili(a.distance_to(b)/.14)
 var dt=a.distance_to(b)/count/(6.7 if s.travel=="bike" else 2.68)
 var state=[a,heading]
 if not s.can_stand(a,heading):return false
 for i in count:
  state=s.walk(state[0],state[1],direction.rotated(s.angle),dt)
  var p=state[0]
  if p.distance_to(a.lerp(b,float(i+1)/count))>.015 or not is_equal_approx(s.ground_height(p),.15):return false
  if s.travel=="bike" and (s._blocked(p+direction*.55) or s._blocked(p-direction*.46)):return false
  if s.family.family.size()==2:
   var child=p+s.family.companion_offset(state[1])
   if s._blocked(child):return false
   if i%8==0 or i==count-1:
    s.family.tick(dt,p,state[1],true,s.cam.position)
    if s.family.family[1].body.position.distance_to(Vector3(child.x,.15,child.y))>.002:return false
 return true

func _bridges(s,q):
 for i in ENDS.size():
  var a=ENDS[i][0]
  var b=ENDS[i][1]
  var name=q.SPANS[i][2]
  check(q.SPANS[i][0]==a and q.SPANS[i][1]==b,name+" frozen endpoints")
  var mid=(a+b)*.5
  var along=a.direction_to(b)
  check(s.district.name_at(mid)==name and q.nearby(mid)==-1,name+" label")
  for sign_side in [-1.,1.]:
   var side=along.orthogonal()*sign_side
   check(not s._blocked(mid+side*2.) and s._blocked(mid+side*3.37),name+" deck to sea")
   for corner in [a+along*.18,b-along*.18]:
    check(s._blocked(corner+side*2.7) and not s._blocked(corner+side*1.9),name+" end rail")
   # Press diagonally against the rail, then steer back onto the centreline.
   var state=[mid+side*2.16,0.]
   for k in 14:state=s.walk(state[0],state[1],(side+along).normalized().rotated(s.angle),.046)
   var gap=state[0]-mid
   check(gap.dot(side)<=q.HALF+.01 and gap.dot(along)>1.,name+" slide along parapet")
   check(_cross(s,state[0],mid),name+" recover from edge")
  var start=a-along*1.4
  var end=b+along*1.4
  for style in ["walk","bike","pair"]:
   s.travel="walk" if style=="pair" else style
   s.family.set_travel(s.travel)
   s.set_companion(style=="pair")
   check(_cross(s,start,end),name+" enter "+style)
   check(_cross(s,end,start),name+" return "+style)
  s.set_companion(false)
 s.travel="walk"
 s.family.set_travel("walk")

# The solo-life outing has separate adult and child rigs, independent of
# Ruby's fixed shoulder offset. Track them while changing lanes and reversing.
func _escort(s,q):
 var previous=[f.point,f.heading]
 for i in ENDS.size():
  var group=preload("res://scripts/features/lights/escort.gd").new()
  var a=ENDS[i][0]
  var b=ENDS[i][1]
  var along=a.direction_to(b)
  var shoulder=along.orthogonal()*(q.HALF-.13)
  var start=a-along*1.2
  var end=b+along*1.2
  f.point=start
  f.heading=atan2(-along.x,-along.y)
  _pose(s,start,f.heading,.17,7.1)
  group.update(g,f,0.,20,8)
  var name=q.SPANS[i][2]
  var outward=[a,a.lerp(b,.32)+shoulder,a.lerp(b,.63)+shoulder,b,end]
  var back=[b,a.lerp(b,.63)-shoulder,a.lerp(b,.32)-shoulder,a,start]
  check(_escort_leg(s,group,outward),name+" outing to the island")
  check(_escort_leg(s,group,back),name+" outing home")
  group.clear()
 f.point=previous[0]
 f.heading=previous[1]

func _escort_leg(s,group,route):
 for target in route:
  var from=f.point
  var count=ceili(from.distance_to(target)/.162)
  var dt=from.distance_to(target)/count/2.68
  var direction=from.direction_to(target)
  for k in count:
   var state=s.walk(f.point,f.heading,direction.rotated(s.angle),dt)
   f.point=state[0]
   f.heading=state[1]
   s.update(dt,f.point,f.heading,true)
   group.update(g,f,dt,20,8)
   var other=Vector2.INF
   for actor in [group.adult,group.child]:
    if not actor or not actor.body.visible:return false
    var pos=actor.body.position
    var p=Vector2(pos.x,pos.z)
    if s._blocked(p) or s.traffic.blocks(p) or absf(pos.y-s.ground_height(p))>.005:
     printerr("Companion blocked at ",pos," beside ",f.point)
     return false
    if p.distance_to(f.point)<.71 or p.distance_to(other)<.70:return false
    other=p
  if f.point.distance_to(target)>.015:return false
 return true

# Probe both rows in the live collision field. Discover the tightest spot,
# steer into its nearest obstacle, and back out of it without teleporting.
func _aisles(s,q):
 for row in [0,3]:
  var a=q.GOALS[row]
  var b=q.GOALS[row+2]
  var normal=a.direction_to(b).orthogonal()
  var width=INF
  var narrow=a
  var side=normal
  var count=ceili(a.distance_to(b)/.25)
  for k in count+1:
   var p=a.lerp(b,float(k)/count)
   var edges=[0,0]
   for j in 2:
    var step=normal*(.1 if j==0 else -.1)
    while edges[j]<32 and not s._blocked(p+step*edges[j]):edges[j]+=1
   var span=(edges[0]+edges[1]-2)*.1
   if span<width:
    width=span
    narrow=p
    side=normal if edges[0]<=edges[1] else -normal
  check(width>=1.8 and _cross(s,a,b),"clear aisle across row "+str(row))
  var state=[narrow,0.]
  for k in 30:state=s.walk(state[0],state[1],side.rotated(s.angle),.05)
  var reached=state[0]
  check(s._blocked(reached+side*.14) and not s._blocked(reached),"stop at obstacle near "+str(narrow))
  check(reached.distance_to(narrow)>.1 and _cross(s,reached,narrow),"back out at "+str(narrow))

# Use the future map extent independently of the guide's current stop table.
# Close every collision cell after rasterising. Then replay both directions
# of each route with walk(), so a clear grid alone cannot mask a blocked step.
func _routes(s,q):
 var guide=preload("res://scripts/features/coast_guide.gd").new()
 var grid=AStarGrid2D.new()
 guide.grid=grid
 grid.region=Rect2i(-322,-374,612,490)
 grid.cell_size=Vector2.ONE*guide.STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 grid.fill_solid_region(grid.region,true)
 s.district.bay.open_grid(grid,guide.STEP)
 guide._wall(Rect2(-9.,-83.5,2.5,101.),false)
 for box in s.clip_boxes:guide._wall(box.grow(.23))
 for obs in s.obstacles:
  var radius=Vector2.ONE*(sqrt(obs[1])+.12)
  guide._wall(Rect2(obs[0]-radius,radius*2.))
 for i in ENDS.size():
  var a=[s.district.bay.GOALS[1],Vector2(-8.,-29.)][i]
  var mid=ENDS[i][0].lerp(ENDS[i][1],.5)
  for b in q.GOALS:
   var path=grid.get_point_path(Vector2i(a/guide.STEP),Vector2i(b/guide.STEP))
   var ok=path.size()>1 and path[0]==a and path[-1]==b
   var on_deck=false
   for step in path:
    if step.distance_to(mid)<q.HALF:on_deck=true
   if not ok or not on_deck:printerr("Unconnected ",a," via ",mid," path size ",path.size())
   ok=ok and on_deck and _follow(s,path)
   path.reverse()
   ok=ok and _follow(s,path)
   check(ok,"walk route both ways "+str(a)+" / "+str(b))

func _follow(s,path):
 # Carry the actual pose through turns. Never reset to a route sample.
 var pos=path[0]
 var heading=0.
 for k in range(1,path.size()):
  for j in 8:
   var delta=path[k]-pos
   if delta.length()<.001:break
   var state=s.walk(pos,heading,delta.normalized().rotated(s.angle),minf(.055,delta.length()/2.68))
   pos=state[0]
   heading=state[1]
   # Only the existing bevel beside the asphalt is below deck height.
   var height=s.ground_height(pos)
   var on_curb=pos.x> -6.61 and pos.x<=-6.499 and height>=0. and height<=.15
   if s._blocked(pos) or pos.x> -6.499 or (not on_curb and not is_equal_approx(height,.15)):
    printerr("Check route at ",pos," blocked=",s._blocked(pos)," height=",s.ground_height(pos))
    return false
  if pos.distance_to(path[k])>.015:
   printerr("Blocked route segment ",pos," to ",path[k])
   return false
 return true

func _pose(s,point,bearing,tilt,zoom):
 s.orbit=bearing
 s.elevation=tilt
 s.zoom=zoom
 s.update(.05,point,bearing,false,true)

func _wheel(s,q):
 var wheel=q.art.wheel
 check(wheel.cabins.size()==16 and s.has_node("SkyWheel"),"wheel assembly")
 _pose(s,Vector2(-54,29),PI,-.04,8.9)
 var before=wheel.rotor.rotation.z
 var positions=[]
 for pod in wheel.cabins:positions.append(pod.global_position)
 for i in 8:s.update(.125,Vector2(-54,29),PI,false)
 var delta=absf(angle_difference(before,wheel.rotor.rotation.z))
 check(delta>.001 and delta<.5,"slow rotation")
 for i in wheel.cabins.size():
  var pod=wheel.cabins[i]
  check(pod.global_basis.y.normalized().dot(Vector3.UP)>.9999,"level car "+str(i))
  check(pod.global_position.distance_to(positions[i])>.01,"moving car "+str(i))
  var pin=Vector3(wheel.RADIUS,0,0).rotated(Vector3.BACK,TAU*i/wheel.COUNT)
  check(pod.global_position.distance_to(wheel.rotor.to_global(pin))<.002,"connected to axle "+str(i))
 before=wheel.rotor.rotation.z
 for i in 8:s.update(.125,s.district.bay.highlands.SUMMIT,0.,false,true)
 check(is_equal_approx(before,wheel.rotor.rotation.z),"distant wheel sleeps")

func _sight(s,q):
 var d=s.district
 check(d.name_at(Vector2(-9.75,-48))=="Coast Avenue","old crossing boundary")
 check(d.name_at(q.SPANS[1][0])==q.SPANS[1][2],"new pier boundary")
 # Orbit through a booth, and through the boarding gate and wheel together.
 # Each obstruction should return as soon as the camera faces the door.
 for i in q.GOALS.size():
  var p=q.GOALS[i]
  var bearing=PI if i==6 else 0.
  var stall=s.get_node("QuayBooth"+str(i))
  _pose(s,p,bearing+PI,.08,8.6)
  check(not stall.visible,"clear view through "+q.NAMES[i])
  if i==6:check(not s.get_node("SkyWheel").visible,"clear view through the platform")
  _pose(s,p,bearing,.08,8.6)
  check(stall.visible and s.cam.is_position_in_frustum(Vector3(p.x,.15,p.y)),q.NAMES[i]+" returns with feet in frame")
  if i==6:check(s.get_node("SkyWheel").visible,"wheel restored")
 var last=Vector3.INF
 var smooth=true
 for i in 61:
  var p=Vector2(-8.,4.+.2*i)
  _pose(s,p,-PI*.5,.1,7.55)
  if last.is_finite() and s.cam.position.distance_to(last)>1.1:smooth=false
  last=s.cam.position
 check(smooth,"smooth camera across both ends of the wall cut")
 _pose(s,Vector2(-11,10),PI*.5,.08,8.6)
 check(s.get_node("QuayGateway").visible and s.lens_filter.get_shader_parameter("bay_view")>.9,"gateway focus")
 for boat in s.floated:
  var pos=boat[0].position
  check(not q.contains(Vector2(pos.x,pos.z)),"no boat inside the quay")

func _lamps(s,p):
 var lit=0
 for row in s.lights:
  var lamp=row[0]
  if lamp.visible and lamp.light_energy>.01 and Vector2(lamp.position.x,lamp.position.z).distance_to(p)<7.:lit+=1
 return lit

func _lighting(s,q):
 var center=q.GOALS[0]
 s.weather_light(0,"Clear",0)
 _pose(s,center,0.,.09,8.4)
 check(s.hours==0 and _lamps(s,center)==0,"sunlit stall")
 await _capture(s,"stall")
 if extra:
  for i in range(1,6):
   _pose(s,q.GOALS[i],0.,.09,8.4)
   await _capture(s,"stall"+str(i))
 _pose(s,Vector2(-54,5),PI,-.04,8.9)
 await _capture(s,"north")
 _pose(s,Vector2(-11,10),PI*.5,.08,8.6)
 await _capture(s,"east")
 _pose(s,q.GOALS[7],0.,.09,8.9)
 await _capture(s,"hall")
 s.weather_light(2,"Clear",0)
 _pose(s,center,0.,.09,8.4)
 check(s.hours==2 and _lamps(s,center)>0,"lit at night")
 _pose(s,Vector2(-54,18),PI,-.08,8.9)
 await _capture(s,"night")
 _pose(s,q.GOALS[6],PI,-.06,8.9)
 await _capture(s,"wheel")
 if extra:
  s.weather_light(2,"Light rain",0)
  _pose(s,Vector2(-54,12),PI,-.08,8.9)
  check(s.rain and s.shower.visible,"rain on the bridge")
  await _capture(s,"rain")
 s.weather_light(2,"Clear",0,true)
 _pose(s,center,0.,.09,8.4)
 check(_lamps(s,center)==0,"no local lights during blackout")
 s.weather_light(0,"Clear",0)
 _pose(s,center,0.,.09,8.4)
 check(_lamps(s,center)==0,"daylight restored")

func _capture(s,label):
 if not visual:return
 # Settle the light pool after jumping between distant camera positions.
 for i in 6:s.update(.05,Vector2(s.focus.x,s.focus.z),s.orbit,false,true)
 for n in 2:
  await process_frame
  RenderingServer.force_draw(false)
 var image=s.viewport.get_texture().get_image()
 var path=OS.get_environment("HOME").path_join("quay-"+("tablet-" if tablet else "")+label+".png")
 check(image.get_size()==s.viewport.size and image.save_png(path)==OK,"capture "+label)
 print("Quay capture ",path," ",image.get_size())

func _rebuild():
 var old=f.stage
 var old_view=old.viewport
 var old_mirror=old.reflection
 var old_rotor=old.district.bay.quay.art.wheel.rotor
 f.quality=0
 f.rebuild(g)
 await process_frame
 check(not is_instance_valid(old) and not is_instance_valid(old_view) and not is_instance_valid(old_mirror),"old street and reflection released")
 check(not is_instance_valid(old_rotor),"old wheel released")
 var s=f.stage
 check(s.quality==0 and not s.reflection,"low quality without mirror")
 _sites(s,s.district.bay.quay)
 for i in 2:
  var bridge=s.get_node(["LanternBridge","RibbonPier"][i])
  _pose(s,ENDS[i][0],PI if i==0 else PI*.5,.08,8.6)
  var visible=false
  for part in bridge.get_children():
   if part is MultiMeshInstance3D and part.is_visible_in_tree() and part.multimesh.instance_count>0 and (part.layers&s.cam.cull_mask)!=0:
    visible=true
  check(visible,"low quality bridge "+str(i))
 _pose(s,Vector2(-54,7),PI,-.04,8.9)
 await _capture(s,"low")
 if extra:
  _pose(s,Vector2(-11,10),PI*.5,.08,8.6)
  await _capture(s,"low-east")

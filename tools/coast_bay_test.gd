extends "res://tools/coast_test.gd"

const BayFixture=preload("res://tools/quay_fixture/bay.gd")

# Run headless with -- --smoke --coast. Use an in-memory solo game.
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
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
 check(g.testing and not g.sim.local and g.slots==null,"in-memory game")
 var d=f.stage.district
 check(f.guide.FIRST_QUAY==25 and d.bay.SPANS.size()==5,"twenty-five destinations and five original bridges")
 check(f.guide.NAMES.size()==(33 if f.guide.quay(d) else 25),"only installed destinations")
 if not failed:
  _bridges(d)
  _highlands(d)
  _routes(d,f.guide)
  var original=BayFixture.install(f) if f.guide.quay(d)==null else null
  _quay_routes(d,f.guide)
  if original:BayFixture.restore(f,original)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast bay: ",checks," checks, passed=",checks-failed,", failures=",failed)
 quit(mini(failed,1))

func _traverse(a,b,mode):
 var s=f.stage
 s.travel=mode
 var dir=a.direction_to(b)
 var count=ceili(a.distance_to(b)/.14)
 var dt=a.distance_to(b)/count/(6.7 if mode=="bike" else 2.68)
 var state=[a,atan2(-dir.x,-dir.y)]
 for i in count:
  state=s.walk(state[0],state[1],dir.rotated(s.angle),dt)
  if state[0].distance_to(a.lerp(b,float(i+1)/count))>.015:return false
 return true

func _bridges(d):
 var bay=d.bay
 var banks=[[0,1],[0,2],[1,3],[2,3],[1,4]]
 var land=bay.inland+[bay.highlands.shore]
 var previous=f.stage.travel
 for i in bay.SPANS.size():
  var span=bay.SPANS[i]
  var a=span[0]
  var b=span[1]
  var mid=(a+b)*.5
  var normal=a.direction_to(b).orthogonal()
  check(d.name_at(mid)==span[2],span[2]+" name")
  for k in 2:
   check(Geometry2D.is_point_in_polygon(span[k],land[banks[i][k]]),span[2]+" landing "+str(k))
  for sign_side in [-1.,1.]:
   check(not f.stage._blocked(mid+normal*sign_side*2.),span[2]+" clear deck")
   check(f.stage._blocked(mid+normal*sign_side*3.35),span[2]+" water outside rail")
  for mode in ["walk","bike"]:
   check(_traverse(a,b,mode) and _traverse(b,a,mode),span[2]+" both ways "+mode)
 f.stage.travel=previous

func _highlands(d):
 var s=f.stage
 var highlands=d.bay.highlands
 var summit=f.guide.goal(d,20)
 var plaza=f.guide.goal(d,21)
 check(summit==Vector2(-135,-167) and absf(s.ground_height(summit)-30.15)<.05,"summit above the bay")
 check(plaza==Vector2(-56,-134) and absf(s.ground_height(plaza)-5.65)<.05,"pyramid forecourt")
 check(s._blocked(Vector2(-56,-164)),"solid pyramid")
 for p in [summit,plaza]:
  check(Geometry2D.is_point_in_polygon(p,highlands.shore),"mainland destination "+str(p))
 var bridge=d.bay.SPANS[4]
 for p in [bridge[0],bridge[0].lerp(bridge[1],.5),bridge[1]]:
  check(absf(s.ground_height(p)-.15)<.02,"level bridge at "+str(p))
 # Probe the painted trails directly as well as the paths chosen by A*.
 var previous=s.travel
 check(not highlands.TRAILS.is_empty(),"marked mountain trails")
 var terrain=s.get_node("PineRange/Slopes").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 check(terrain.size()==highlands.WIDTH*highlands.ROWS,"baked relief")
 for p in [highlands.SUMMIT,highlands.PLAZA,highlands.FORK,highlands.LANDING]:
  var q=p-highlands.ORIGIN
  var vertex=terrain[int(q.x+q.y*highlands.WIDTH)]
  check(absf(vertex.y-s.ground_height(p))<.01,"walking and rendered heights match "+str(p))
 check(d.name_at(summit)=="Cloud Peak" and d.name_at(plaza)=="Sun Pyramid","map names on arrival")
 check(not highlands.contains(Vector2(-123,-205)),"steep north ridge closed")
 # Reproject a point on the incline through the same tap ray as the HUD.
 var slope=Vector2(-106,-118.6)
 s.orbit=1.44
 s.elevation=.46
 s.zoom=7.
 s.update(.05,slope,s.orbit,false,true)
 var target=Vector3(-108.,s.ground_height(Vector2(-108,-118.87)),-118.87)
 var picked=s.pick_ground(s.cam.unproject_position(target),slope)
 check(picked!=null and picked.distance_to(target)<.02,"tap on a sloped trail")

 for trail in highlands.TRAILS:
  check(trail.size()>1,"connected trail")
  for i in range(1,trail.size()):
   var a=trail[i-1]
   var b=trail[i]
   for mode in ["walk","bike"]:
    check(_traverse(a,b,mode) and _traverse(b,a,mode),"%s trail both ways %s to %s"%[mode,a,b])
 s.travel=previous

func _leg(guide,a,b,via=null):
 var path=guide.grid.get_point_path(guide._nearest(a),guide._nearest(b))
 if path.is_empty():return false
 var passed=via==null
 for p in path:
  if absf(p.x)<6.5:return false
  if not passed and p.distance_to(via)<2.5:passed=true
 return passed

func _routes(d,guide):
 var points=[]
 guide._build(f.stage)
 for i in guide.FIRST_QUAY:
  var p=guide.goal(d,i)
  points.append(p)
  check(not f.stage._blocked(p),"open goal "+str(i))
 check(points[15]==d.PARK+Vector2(0,7.) and points[16]==d.BEACH,"original park and beach")
 check(points[guide.DONKI]==d.door(d.DONKI) and points[guide.DONKI].is_equal_approx(points[12]+Vector2(0,9.)),"Don Quijote across from post office")
 check(points[guide.WORD_PARK]==d.Fair.GATE and d.name_at(d.Fair.GATE)=="Word Park","Word Park at North Oak Street")
 check(points[guide.ARCADE]==d.door(d.ARCADE) and points[guide.ARCADE].x==points[12].x+12. and d.name_at(points[guide.ARCADE])=="Shops","arcade east of the post office")
 for i in range(1,4):
  var p=points[16+i]
  check(p==d.bay.GOALS[i-1] and d.name_at(p)==d.bay.NAMES[i],"island goal "+str(i))
  var found=false
  for mark in d.landmarks:
   var c=mark[0].get_center()
   if is_instance_valid(mark[1]) and Geometry2D.is_point_in_polygon(Vector2(c.x,c.z),d.bay.inland[i]):found=true
  check(found,"island landmark "+str(i))
 for leg in [[16,17,0],[17,19,2],[19,18,3],[18,16,1],[17,20,4],[21,17,4]]:
  var bridge=d.bay.SPANS[leg[2]]
  check(_leg(guide,points[leg[0]],points[leg[1]],(bridge[0]+bridge[1])*.5),"bay route via "+bridge[2])
 check(guide.grid.is_point_solid(Vector2i(Vector2(-56,-164)/guide.STEP)),"no path through the pyramid")
 # The signal handles curb-to-curb travel outside the pedestrian grid.
 var clear_lane=guide.CROSS.y==f.stage.traffic.CROSSING
 for k in range(-32,33):
  if f.stage._blocked(Vector2(guide.CROSS.x*k/32.,guide.CROSS.y)):clear_lane=false
 check(clear_lane,"signal crossing between curbs")
 check(_pairs(guide,points,false)==600,"all directed routes on the original map")

func _quay_routes(d,guide):
 var q=guide.quay(d)
 check(q!=null and q.SPANS.size()==2 and guide.NAMES.size()==33,"eight extra stops on two bridges")
 if q==null:return
 guide._build(f.stage)
 check(guide.grid.is_in_boundsv(Vector2i(-90,110)),"walking grid reaches z=55")
 var points=[]
 for i in guide.NAMES.size():
  var p=guide.goal(d,i)
  points.append(p)
  if i<25:continue
  check(not f.stage._blocked(p) and q.nearby(p)==i-25,"walkable doorway "+str(i))
 for span in q.SPANS:
  var mid=span[0].lerp(span[1],.5)
  check(_leg(guide,span[0],span[1],mid) and _leg(guide,span[1],span[0],mid),"both directions on quay bridge "+str(mid))
 check(_pairs(guide,points,true)==456,"all additional directed routes to, from and around the quay")

func _pairs(guide,points,quay):
 var total=0
 for i in points.size():
  for j in points.size():
   if i==j or (quay and i<25 and j<25):continue
   var a=points[i]
   var b=points[j]
   var ok
   if a.x*b.x<0.:
    var curb=Vector2(signf(a.x)*guide.CROSS.x,guide.CROSS.y)
    ok=_leg(guide,a,curb) and _leg(guide,Vector2(-curb.x,curb.y),b)
   else:ok=_leg(guide,a,b)
   check(ok,"AStar %d -> %d"%[i,j])
   total+=1
 return total

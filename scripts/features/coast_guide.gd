extends RefCounted

# The map and walking assistance share exact doorstep coordinates with the
# player and the neighbourhood timetable. Never move the player directly.
const C="screen/coast/"
const BASE_NAMES=["Café","Apartments","Market","Inn","Bakery","Clinic","School","Garage","Bank","Library","Florist","Diner","Post Office","Gallery","Station","Park","Beach","Flower Island Park","Lighthouse Island","Bay Airport","Cloud Peak","Sun Pyramid","Don Quijote","Word Park","Arcade"]
const FIRST_QUAY=25
const QUAY_COUNT=8
# The street and dialogue share this directory even while indoors.
static var NAMES=BASE_NAMES
const DONKI=preload("res://scripts/features/coast_district.gd").DONKI
const WORD_PARK=23
const ARCADE=preload("res://scripts/features/coast_district.gd").ARCADE
const PARK=15
const BEACH=16
const FIRST_ISLAND=17
const FIRST_HIGHLAND=20
const STEP=.5
const CROSS=Vector2(8.35,-29.)
var grid:AStarGrid2D
var path=PackedVector2Array()
var cursor=0
var destination=-1
var enter_on_arrival=false
var arrival=-1
var story=""
var story_arrival=""
var crossing=false
var stuck=0.
var dismount=0.
var atlas=preload("res://scripts/features/coast_bay_map.gd").new()
var quay_page:bool:
 get:return atlas.area=="quay"
var harbor_page:bool:
 get:return atlas.area in ["pier","shops"]

static func _island(bay):
 var q=bay.get("quay")
 return q if q!=null and q.NAMES.size()==QUAY_COUNT and q.GOALS.size()==QUAY_COUNT else null

# Read the actual district after stage composition. No second terrain
# instance, and no assumption about when the optional island is built.
func bind_district(d):
 atlas.invalidate()
 var q=quay(d)
 NAMES=BASE_NAMES+Array(q.NAMES) if q!=null else BASE_NAMES
 grid=null

static func quay(d):
 return _island(d.bay) if d!=null else null

func clear():
 atlas.area=""
 atlas.invalidate()
 path.clear()
 cursor=0
 destination=-1
 enter_on_arrival=false
 arrival=-1
 story=""
 story_arrival=""
 crossing=false
 stuck=0.
 dismount=0.

func goal(d,id):
 if id<0 or id>=NAMES.size():return null
 if id>=FIRST_QUAY:
  var q=quay(d)
  return q.GOALS[id-FIRST_QUAY] if q!=null else null
 if id==WORD_PARK:return d.Fair.GATE
 if id in d.ENTRIES:return d.door(id)
 if id==PARK:return d.PARK+Vector2(0,7.)
 if id==BEACH:return d.BEACH
 if id>=FIRST_HIGHLAND and id<DONKI:return d.bay.highlands.GOALS[id-FIRST_HIGHLAND]
 if id>=FIRST_ISLAND and id<FIRST_HIGHLAND:return d.bay.GOALS[id-FIRST_ISLAND]
 return d.door(id)

func _wall(box,solid=true):
 var lo=Vector2i((box.position/STEP).ceil())
 var hi=Vector2i((box.end/STEP).floor())
 var area=Rect2i(lo,hi-lo+Vector2i.ONE).intersection(grid.region)
 if area.has_area():grid.fill_solid_region(area,solid)

func _build(stage):
 var d=stage.district
 grid=AStarGrid2D.new()
 # Cover South Pier even when the optional Lantern Quay island is absent.
 grid.region=Rect2i(-322,-374,612,490)
 grid.cell_size=Vector2.ONE*STEP
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 # Separate banks force every crossing through the actual signal.
 grid.fill_solid_region(grid.region,true)
 d.bay.open_grid(grid,STEP)
 _wall(Rect2(-9.,-83.5,2.5,101.),false)
 _wall(d.CROSSING.grow_individual(.5,-.32,0.,-.32),false)
 # Each column follows its own banks at the ends of the curved streets.
 for x in range(14,grid.region.end.x):
  var offset=d.bay.bend(x*STEP)
  var y=ceili((d.BOUNDS.position.y+offset+.21)/STEP)
  var bottom=floori((d.BOUNDS.end.y+offset-.21)/STEP)
  grid.fill_solid_region(Rect2i(x,y,1,bottom-y+1),false)
 _wall(Rect2(11.68,-85,7.31,105))
 for z in d.ZS:_wall(Rect2(11.68,z-3.5,7.31,7.),false)
 for strip in d.harbor.paths:_wall(strip.grow(-.3),false)
 if is_instance_valid(d.forest.root):d.forest.open_grid(grid,STEP)
 for box in stage.clip_boxes:_wall(box.grow(.23))
 for obs in stage.obstacles:
  var extent=Vector2.ONE*(sqrt(obs[1])+.12)
  _wall(Rect2(obs[0]-extent,extent*2.))

func _nearest(p):
 var cell=Vector2i((p/STEP).round())
 var best=INF
 var found=cell
 for x in range(cell.x-3,cell.x+4):
  for y in range(cell.y-3,cell.y+4):
   var test=Vector2i(x,y)
   if not grid.is_in_boundsv(test) or grid.is_point_solid(test):continue
   var gap=(Vector2(test)*STEP).distance_squared_to(p)
   if gap<best:
    best=gap
    found=test
 return found

func start(g,f,id,enter_room=false,story_route=""):
 if id<0 or id>=NAMES.size():return
 # Park gates are walking destinations only. Story routes may look up an
 # old building plot, even when they never enter the room.
 # The rescue route stops at the existing Harbor Dash gate.
 var rescue=id==27 and story_route=="outing:rescue" and not enter_room
 if id>=FIRST_QUAY and ((story_route!="" and not rescue) or quay(f.stage.district)==null):return
 clear()
 if f.patrol.aboard or f.stage.district.forest.riding:f.on_foot(g)
 if absf(f.point.x)<6.5:
  g.notice("Step onto the sidewalk to check your route.")
  return
 if not grid:_build(f.stage)
 var target=goal(f.stage.district,id)
 if story_route=="coast:woods":target=f.stage.district.forest.STABLE
 if story_route=="coast:swim":target=f.stage.swim.SHORE
 if story_route=="coast:rov_post":target=f.patrol.POST
 if story_route=="coast:join" or story_route.begins_with("coast:school:"):
  target=f.stage.swim.EAST if f.point.x> -24. else f.stage.swim.SHORE
 var area=f.stage.district.harbor
 if story_route.begins_with(area.PREFIX):
  target=area.doors.get(story_route.trim_prefix(area.PREFIX))
  if target==null:return
 if story_route.begins_with("news:"):target=f.bulletin.meeting(f,id)
 if story_route.begins_with("commons:"):
  target=f.commons.approach(f,f.commons.B.read(g.s),int(story_route.get_slice(":",1)))
 if story_route.begins_with("pair:"):
  var a=int(story_route.get_slice(":",1))
  var b=int(story_route.get_slice(":",2))
  var people=f.neighbors.paths
  if people.has(a) and people.has(b):
   # Meet beside the storefront. Stop far enough from the door that
   # its inside action will not replace the invitation.
   var midpoint=people[a].anchor.lerp(people[b].anchor,.5)
   var plot=f.stage.district.ENTRIES[id]
   target=f.stage.district.Bay.along(Vector2(midpoint.x,plot[1]-plot[2]*.31))
 crossing=target.x*f.point.x<0.
 if crossing:target=Vector2(signf(f.point.x)*CROSS.x,CROSS.y)
 var swim_back=PackedVector2Array()
 if f.stage.swim.wet(f.point):
  swim_back=f.patrol.return_path(f)
  if swim_back.is_empty():
   g.notice("请先游回旗帜间的浅滩。" if g.language.chinese else "Swim back between the flags first.")
   return
 var origin=_nearest(f.point if swim_back.is_empty() else swim_back[-1])
 if not grid.is_in_boundsv(origin) or grid.is_point_solid(origin):
  g.notice("Walk toward the intersection first.")
  return
 # Follow the signposted switchbacks when arriving from the bay. The
 # saddle remains the direct route from the summit down to the pyramid.
 var hills=f.stage.district.bay.highlands
 if id==FIRST_HIGHLAND and not crossing and f.point.y>=hills.LANDING.y:
  var bend=_nearest(hills.WEST_BEND)
  path=grid.get_point_path(origin,bend)
  var climb=grid.get_point_path(bend,_nearest(target))
  if path.is_empty() or climb.is_empty():path.clear()
  else:path.append_array(climb.slice(1))
 else:path=grid.get_point_path(origin,_nearest(target))
 if path.is_empty():
  g.notice("It's crowded. Try a different spot.")
  return
 path.append(target)
 if not swim_back.is_empty():path=swim_back+path
 destination=id
 story=story_route
 enter_on_arrival=enter_room and id<PARK
 f.show(g,"walk")
 # Starting a new leg also ends any brief dismount at the last door.
 f._travel(g)
 f.stage.zoom=6.8
 f.stage.elevation=.31

func frame_stop(f,site):
 if site<0 or site>=NAMES.size():return
 if site==0:f.reset_lens(0)
 elif site==PARK:f.stage.orbit=.09
 elif site==BEACH:f.stage.orbit=1.37
 elif site==WORD_PARK:
  f.stage.orbit=0.
  f.stage.elevation=.07
  f.stage.zoom=8.9
  f.heading=0.
 elif site in f.stage.district.ENTRIES:
  f.stage.orbit=.0 if f.stage.district.ENTRIES[site][2]<0. else PI
  f.stage.elevation=.19
  f.stage.zoom=8.85
 elif site>=FIRST_QUAY:
  # All six counters and Lantern Hall face south. Only the boarding
  # gate is south of its waiting point and needs a reversed camera.
  var wheel=site==31
  f.stage.orbit=PI if wheel else 0.
  f.stage.elevation=.04 if wheel else .13
  f.stage.zoom=9. if wheel else 7.9
  f.heading=f.stage.orbit
 elif site>=FIRST_HIGHLAND:
  var summit=site==FIRST_HIGHLAND
  f.stage.orbit=-1.91 if summit else 0.
  f.stage.elevation=.38 if summit else -.09
  f.stage.zoom=9.
  f.heading=f.stage.orbit
 elif site>=FIRST_ISLAND:
  var view=[[.05,.13,8.3],[1.64,-.069,9.],[PI*.5,.115,9.]][site-FIRST_ISLAND]
  f.stage.orbit=view[0]
  f.stage.elevation=view[1]
  f.stage.zoom=view[2]
  f.heading=view[0]

func advance(g,f,dt):
 dismount=maxf(0.,dismount-dt)
 if crossing:
  var target=goal(f.stage.district,destination)
  if target==null:
   clear()
   return Vector2.ZERO
  if f.point.x*target.x>0.:
   start(g,f,destination,enter_on_arrival,story)
   return Vector2.ZERO
 while cursor<path.size() and path[cursor].distance_squared_to(f.point)<.0625:cursor+=1
 if cursor>=path.size():
  if crossing and f.town.curb(f):
   f.town.command(g,f,"cross")
  else:
   var area=f.stage.district.harbor
   if story.begins_with(area.PREFIX):
    var key=story.trim_prefix(area.PREFIX)
    clear()
    area.frame(f,key)
    dismount=1.5
    return Vector2.ZERO
   frame_stop(f,destination)
   var room=destination if enter_on_arrival else -1
   var visit=story
   clear()
   story_arrival=visit
   arrival=room
  return Vector2.ZERO
 var delta=path[cursor]-f.point
 var look=path[mini(cursor+6,path.size()-1)]-f.point
 f.stage.orbit=lerp_angle(f.stage.orbit,atan2(-look.x,-look.y),1.-exp(-dt*4.))
 # The narrow gap beside the west benches needs the last grid column.
 # Aim just inside the curb and cap the approach even at cycle speed,
 # so a diagonal turn cannot carry the rider into the traffic lane.
 if path[cursor].x==-6.5:
  delta.x-=.08
  return (delta/maxf(dt*6.7,.001)).limit_length().rotated(f.stage.angle)
 return delta.normalized().rotated(f.stage.angle)

func progress(g,moved,dt):
 if destination<0:return
 stuck=0. if moved else stuck+dt
 if stuck>1.:
  clear()
  g.notice("Path blocked. Steer around it.")

func draw(g,f):
 atlas.draw(g,f,self)

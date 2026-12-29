extends RefCounted

# The beach launch uses the coast camera, clock and player coordinates.
# The ROV alone takes over the camera while its pilot is at the controls.
const Art=preload("res://scripts/features/wilds/patrol_art.gd")
const PORT=Vector2(-31,-69)
const POST=Vector2(-21.5,-60.5)
const FLOAT=Vector2(-19.6,-70.2)
const SPAR=Vector2(-28.56,-81.)
const RADIO="I recovered the missing radio at White Beach."
const RESCUED="I brought the red boat back to White Beach."
const LIMIT=Rect2(-37.8,-94.,22.1,25.55)
var art
var launch=PORT
var target=Vector2(-25,-82)
var target_yaw=PI
var yaw=0.
var speed=0.
var load_time=0.
var strain=0.
var aboard=false
var towing=false
var safe=false
var quiet=false
var day=-1
var camera=[]
var message=""
var until=0.

func build(g,f):
 if not g.sim.is_solo():return
 art=Art.new()
 art.build(f.stage,self)
 f.stage.swim.patrol=weakref(self)
 day=-1
 refresh(g,f)
 art.update(f.stage,self,f.point)

func refresh(g,f):
 if day==g.s.day:return
 if aboard:leave(g,f)
 towing=false
 speed=0.
 strain=0.
 load_time=0.
 day=int(g.s.day)
 safe=RESCUED in g.s.today
 launch=PORT
 yaw=0.
 target=PORT+Vector2(4.,-1.) if safe else [Vector2(-34,-87),Vector2(-25,-82),Vector2(-20,-89)][day%3]
 target_yaw=PI
 quiet=f.reduced_motion

func release():
 aboard=false
 towing=false
 speed=0.
 strain=0.
 load_time=0.
 art=null
 message=""
 until=0.
 camera.clear()

func blocks(p,pad=0.):
 if art==null:return false
 if p.distance_squared_to(SPAR)<pow(.62+pad,2):return true
 if ((p-FLOAT)/(Vector2(1.37,1.58)+Vector2.ONE*pad)).length_squared()<1.:return true
 if ((p-launch).rotated(yaw)/(Vector2(1.2,2.02)+Vector2.ONE*pad)).length_squared()<1.:return true
 return ((p-target).rotated(target_yaw)/(Vector2(1.08,1.85)+Vector2.ONE*pad)).length_squared()<1.

func near_console(f):
 return f.point.distance_to(POST)<2.1 or f.point.distance_to(FLOAT)<1.95

func location(g,f):
 return art!=null and f.mode=="walk" and g.page==f.PAGE and f.guide.destination<0 and g.room<0 and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened and g.sim.is_solo()

func offer(g,f):
 if not location(g,f):return {}
 var zh=g.language.chinese
 if aboard:
  if towing:
   if launch.distance_to(PORT)<3.3:return {"id":"surf:land","label":"靠岸交接" if zh else "Bring in the boat","icon":"compass"}
   return {"id":"surf:drop","label":"松开拖绳" if zh else "Release tow","icon":"compass"}
  if not safe and launch.distance_to(target)<=5.5:
   return {"id":"surf:tow","label":"挂拖绳" if zh else "Attach tow","icon":"compass"}
  return {"id":"surf:leave","label":"离艇游泳" if zh else "Swim","icon":"compass"}
 if near_console(f):
  return {"id":"surf:rov","label":("水下搜寻" if zh else "Dive with ROV"),"icon":"compass"}
 if f.point.distance_to(launch)<2.65:
  return {"id":"surf:board","label":"驾驶救援艇" if zh else "Board rescue boat","icon":"compass"}
 if not safe and f.point.distance_to(target)<2.85:
  return {"id":"surf:call","label":"询问船员" if zh else "Talk to crew","icon":"chat"}
 return {}

func tell(g,f,zh,en):
 message=zh if g.language.chinese else en
 until=f.stage.seconds+4.0
 g.notice(message)

func _board(g,f):
 if offer(g,f).get("id")!="surf:board":return
 if not g.venues.passport.require_gate(g,"rescue",_board.bind(g,f)):return
 aboard=true
 camera=[f.stage.orbit,f.stage.zoom,f.stage.elevation]
 f.stage.zoom=8.8
 f.stage.elevation=.53
 f.stage.family.set_visible(false)
 f.next_point=null
 f.point=launch
 f.heading=yaw
 speed=0.
 g.clear_inputs()

func leave(g,f):
 if not aboard:return
 aboard=false
 towing=false
 strain=0.
 speed=0.
 load_time=0.
 f.stage.family.set_visible(true)
 f.next_point=null
 for side in [0.,PI,PI*.5,-PI*.5,.78,-.78,2.35,-2.35]:
  var edge=launch+Vector2.from_angle(side-yaw)*(1.53 if side in [0.,PI] else 2.24)
  if f.stage.swim.deep(edge) and f.stage.can_stand(edge,yaw):
   f.point=edge
   break
 if camera.size()==3:
  f.stage.orbit=camera[0]
  f.stage.zoom=camera[1]
  f.stage.elevation=camera[2]
 camera.clear()
 g.clear_inputs()

func command(g,f,op):
 if not op.begins_with("surf:"):return false
 if offer(g,f).get("id")!=op:return true
 match op:
  "surf:rov":g.experiences.outdoor.launch_beach(g)
  "surf:board":_board(g,f)
  "surf:leave":leave(g,f)
  "surf:call":
   g.say_english("Our engine stopped. Please bring the rescue boat.")
   tell(g,f,"发动机坏了，请开救援艇过来。","Our engine stopped. Please bring the rescue boat.")
  "surf:tow":
   if speed>1.6:
    tell(g,f,"先松开摇杆，减速至 1.6 米每秒以下。","Ease off the stick. Slow to 1.6 m/s.")
   else:
    towing=true
    strain=0.
    load_time=0.
    target_yaw=_course(launch-target)
    g.say_english("Tow us back to the beach, please.")
    g.notice("轻推半程摇杆返港，张力过大时松手。" if g.language.chinese else "Tow at half throttle. Ease off if tension rises.")
  "surf:drop":
   towing=false
   strain=0.
   load_time=0.
  "surf:land":
   if speed>1.6:
    tell(g,f,"松开摇杆，慢慢靠岸。","Release the stick and slow down.")
   else:
    g.venues.passport.settle(g,"rescue",RESCUED)
    if RESCUED in g.s.today:
     safe=true
     leave(g,f)
    else:tell(g,f,"未能保存，请再次交接。","Could not save. Try handing over again.")
 return true

func _course(v):
 return atan2(-v.x,-v.y)

func drive(g,f,axis,dt):
 var step=minf(.067,dt)
 var input=axis.limit_length().rotated(-f.stage.angle)
 var power=input.length()
 var desired=_course(input) if power>.12 else yaw
 var turn=angle_difference(yaw,desired)
 var rate=2.5 if towing else 3.35
 yaw=rotate_toward(yaw,desired,rate*step)
 var pace=power*5.6*maxf(0.,cos(turn)) if power>.12 else 0.
 speed=move_toward(speed,pace,step*(3.9 if pace>speed else 8.))
 var ahead=Vector2(-sin(yaw),-cos(yaw))
 var next=launch+ahead*speed*step
 if not LIMIT.has_point(next) or not f.stage.swim.deep(next) or next.distance_to(FLOAT)<2.5 or next.distance_to(SPAR)<1.53 or (next.distance_to(target)<2.85 and next.distance_to(target)<launch.distance_to(target)):
  speed=0.
 else:launch=next
 if towing:
  var v=launch-target
  # A slack line follows the stern. Pulling hard through a turn builds
  # strain over time. Slowing down releases it before the rope parts.
  var distance=v.length()
  if distance>4.65:
   target_yaw=rotate_toward(target_yaw,_course(v),step*2.5)
   var follow=target+v.normalized()*minf(distance-4.65,step*4.55)
   if f.stage.swim.deep(follow) and follow.distance_to(FLOAT)>2.1 and follow.distance_to(SPAR)>1.25:target=follow
  strain=clampf((distance-4.5)*.20+speed*.132+absf(turn)*speed*.12,0.,1.35)
  load_time=maxf(0.,load_time+step*(1. if strain>=1. else -2.))
  if load_time>1.05 or distance>8.:
   towing=false
   strain=0.
   load_time=0.
   tell(g,f,"拖绳断了，减速后重新挂绳。","Tow line snapped. Slow down and try again.")
 return [launch,yaw]

func update(g,f):
 if art==null:return
 refresh(g,f)
 quiet=f.reduced_motion
 art.update(f.stage,self,f.point)

func _signal(g,f):
 var head=art.guest.global_position+Vector3(0,2.95,0)
 var cam=f.stage.cam
 if not cam.is_position_in_frustum(head):return
 var screen=cam.unproject_position(head)*g.view/Vector2(f.stage.viewport.size)
 if screen.y<81 or screen.y>g.view.y-90. or screen.x<g.margin+36. or screen.x>g.view.x-g.margin-36.:return
 var pulse=0. if quiet else sin(f.stage.seconds*4.)*2.
 g.ui.draw_arc(g.origin+screen,9.+pulse,0.,TAU,24,Color("ffdc83"),2.,true)
 g.ui.draw_circle(g.origin+screen,5.,Color("ea5538"),true,-1,true)

func tracking(g):
 return RADIO in g.s.today and not safe

func hud(g,f):
 if art==null or f.mode!="walk" or f.guide.destination>=0:return
 var zh=g.language.chinese
 var text=""
 var goal=null
 if aboard:
  goal=PORT if towing or safe else target
  if towing:
   text=("返港  %d 米    张力 %d%%" if zh else "Home  %d m    Tension %d%%")%[roundi(launch.distance_to(PORT)),roundi(strain*100.)]
  elif not safe:
   if tracking(g):
    _signal(g,f)
    text=("电台定位 · 红船  %d 米" if zh else "Signal · Red boat  %d m")%roundi(launch.distance_to(target))
   elif launch.distance_to(target)<=7.:
    text=("靠近红船，松开摇杆挂绳" if zh else "Ease off beside the red boat")
   else:
    goal=null
    var side=int(round(_course(target-launch)*4./PI))%8
    var bearing=(["北","西北","西","西南","南","东南","东","东北"] if zh else ["N","NW","W","SW","S","SE","E","NE"])[side]
    text=("向%s找红船 · 两盏灯" if zh else "Look %s · Red boat, two lights")%bearing
  else:text="白沙滩 · 自由航行" if zh else "Beach patrol"
  text+="   %.1f m/s"%speed
 elif f.stage.swim.wet(f.point):
  goal=f.stage.swim.EAST if f.point.x> -24. else f.stage.swim.SHORE
  text=("游泳" if zh else "Swim") if f.stage.swim.deep(f.point) else ("浅滩" if zh else "Wading")
  text+=("   岸边 %d 米" if zh else "   Shore %d m")%roundi(f.point.distance_to(goal))
 elif f.point.distance_to(f.stage.swim.SHORE)<4.8 or f.point.distance_to(POST)<2.4:
  text="沿旗帜下水  ·  西侧救援艇  /  东侧水下机器人" if zh else "Swim past the flags · Boat west / ROV east"
 else:return
 if until>f.stage.seconds:text=message
 var w=minf(405.,g.view.x-2.*(g.margin+148))
 var x=(g.view.x-w)*.5
 g.card(g.rect(x,14,w,42),Color("9e4033ef") if towing and strain>.89 else Color("123849e8"),19,1)
 var offset=0
 if goal!=null and goal.distance_to(f.point)>.12:
  var dir=(goal-f.point).rotated(f.stage.angle).normalized()
  var a=g.origin+Vector2(x+25,35)
  var side=dir.orthogonal()*6.
  g.ui.draw_colored_polygon(PackedVector2Array([a+dir*10.,a-dir*7.-side,a-dir*4.,a-dir*7.+side]),g.GOLD)
  offset=18
 g.raw_txt(text,g.view.x*.5+offset,35,16,g.WHITE,1,w-24-offset*2)

# Route out of the water first. The pedestrian grid is never extended
# offshore, so a route between two land destinations cannot cut across it.
func return_path(f):
 var swim=f.stage.swim
 var water=AStarGrid2D.new()
 water.region=Rect2i(-89,-199,66,82)
 water.cell_size=Vector2(.5,.5)
 water.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 water.update()
 var first=Vector2i((f.point*2.).round())
 var nearest=INF
 for i in range(-89,-23):
  for j in range(-199,-117):
   var v=Vector2i(i,j)
   var p=Vector2(v)*.5
   if not swim.contains(p) or not swim.clear_water(p,.13) or (not swim.wet(p) and f.stage._blocked(p)):water.set_point_solid(v)
   elif p.distance_squared_to(f.point)<nearest:
    nearest=p.distance_squared_to(f.point)
    first=v
 var shore=swim.EAST if f.point.x>-24. else swim.SHORE
 return water.get_point_path(first,Vector2i(shore*2.))

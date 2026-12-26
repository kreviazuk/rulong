extends RefCounted

# The caller owns the driver's location, time, car and save data.
const Street=preload("res://scripts/features/drive_street.gd")
const PAGE="screen/drive"
const CMD=PAGE+"/"
const COMPASS=["east","south","west","north"]
const ZH=["East","South","West","North"]
const KEYS={KEY_D:0,KEY_RIGHT:0,KEY_S:1,KEY_DOWN:1,KEY_A:2,KEY_LEFT:2,KEY_W:3,KEY_UP:3}
const PAD=[JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]

var street
var previous_camera
var finish=Callable()
var goal_id=0
var leisure=false
var goal=Vector2i.ZERO
var cell=Vector2i.ZERO
var target=Vector2i.ZERO
var route=[]
var segments=0
var heading=0
var pressed={}
var queued=-1
var navigating=false
var tip=""
var tip_until=0.

func register(v):
 v.add_screen("drive",paint,close,command)

func start(g,origin:int,destination:int,model:String,on_finish:Callable):
 _release()
 var places=[]
 for row in g.GRID:places.append_array(row)
 if origin not in places or destination not in places or not ResourceLoader.exists("res://assets/models/"+model+".glb"):
  if on_finish.is_valid():on_finish.call(g,-1,0)
  return
 finish=on_finish
 goal_id=destination
 leisure=origin==destination
 segments=0
 tip_until=0.
 previous_camera=g.get_viewport().get_camera_3d()
 street=Street.new()
 g.add_child(street)
 street.prepare(g,origin,destination,model)
 cell=street.stops[origin]
 target=cell
 goal=street.stops[destination]
 route=Street.route(target,goal)
 heading=maxi(0,_next())
 street.cab.rotation.y=-heading*PI*.5
 street.get_window().focus_exited.connect(_brake)
 g.display(PAGE)

func _release():
 _brake()
 finish=Callable()
 if is_instance_valid(previous_camera):previous_camera.make_current()
 previous_camera=null
 if is_instance_valid(street):
  var window=street.get_window()
  if window.focus_exited.is_connected(_brake):window.focus_exited.disconnect(_brake)
  street.visible=false
  street.queue_free()
 street=null

func _finish(g,place):
 if street==null:return
 var done=finish
 _release()
 if done.is_valid():done.call(g,place,segments)
 elif g.page==PAGE:g.display("site" if g.room>=0 else "")

func close(g):
 _finish(g,-1)

func _brake():
 navigating=false
 queued=-1
 pressed.clear()

func moving():return street!=null and street.progress<1.
func parked_at():
 if street==null or moving():return -1
 var place=street.stops.find_key(cell)
 return -1 if place==null else place

func _next():
 if route.size()<2:return -1
 return Street.STEP.find(route[1]-route[0])

func _begin(d):
 if not Street.open_road(cell,d):return
 if queued==d:queued=-1
 heading=d
 target=cell+Street.STEP[d]
 route=Street.route(target,goal)
 street.drive(target,d)

# A queued turn can be entered one storefront before the next crossing.
func _approach_turn(d):
 if d<0:return -1
 if Street.open_road(target,d):return d
 if target.x%2 and d%2 and Street.open_road(target,heading):
  if Street.open_road(target+Street.STEP[heading],d):return heading
 return -1

func _plan():
 if target==goal:return -1
 if navigating:return _next()
 if queued>=0:return _approach_turn(queued)
 if not pressed.is_empty():return _approach_turn(pressed.values().back())
 return -1

func _steer(g,d):
 navigating=false
 tip_until=0.
 if moving() and target==goal:return
 if moving() and _approach_turn(d)>=0:
  queued=d
 elif not moving() and Street.open_road(cell,d):
  _begin(d)
 else:
  tip="Can't go "+ZH[d]+" here. Turn at an intersection."
  tip_until=g.time+1.6

func _navigate():
 var pause=navigating
 _brake()
 tip_until=0.
 if pause or target==goal:return
 navigating=true
 if not moving():_begin(_next())

func tick(g,dt):
 if street==null:return
 if g.page!=PAGE:
  close(g)
  return
 if not moving():return
 var d=_plan()
 street.roll(dt,d==heading)
 if moving():return
 cell=target
 segments+=1
 if d>=0:
  _begin(d)
 else:
  street.speed=0.
  _brake()

func _guide():
 if leisure and not navigating:
  if moving():return ["Drive "+COMPASS[heading]+".","Head "+ZH[heading]]
  if not segments:return ["Choose a direction.","Choose a direction to start"]
  if parked_at()>=0:return ["You can park here.","Parking available"]
  return ["Choose a turn.","Choose a turn here"]
 var d=_next()
 if d<0:
  if moving():return ["Slow down.","Almost there"]
  return ["You have arrived.","Arrived. Park to get out."]
 var turn=posmod(d-heading,4)
 var en=["Head ","Turn right and go ","Make a U-turn and go ","Turn left and go "][turn]
 var zh=["","Right, ","U-turn, ","Left, "][turn]
 return [en+COMPASS[d]+".",zh+"Head "+ZH[d]]

func command(g,op):
 if street==null or g.page!=PAGE:return
 if op in COMPASS:
  _steer(g,COMPASS.find(op))
  return
 match op:
  "listen":g.speak(_guide()[0])
  "exit":close(g)
  "navigate":_navigate()
  "brake":_brake()
  "park":
   var place=parked_at()
   if place>=0:_finish(g,place)

func _press(g,key,d,down):
 pressed.erase(key)
 if down and d>=0:
  pressed[key]=d
  _steer(g,d)

func _pointer(g,key,pos,down,drag):
 var active=pressed.has(key)
 if not down:
  pressed.erase(key)
  return active
 if drag and not active:return false
 var d=COMPASS.find(g.get_hit(pos).trim_prefix(CMD))
 if d<0:
  if active:pressed[key]=-1
  return active
 if not active or pressed[key]!=d:_press(g,key,d,true)
 return true

func capture_input(g,e)->bool:
 if street==null or g.page!=PAGE:return false
 var confirm=false
 if e is InputEventKey:
  if KEYS.has(e.keycode):
   if not e.echo:_press(g,e.keycode,KEYS[e.keycode],e.pressed)
   return true
  if not e.pressed or e.echo:return false
  if e.keycode in [KEY_G,KEY_N]:_navigate();return true
  if e.keycode==KEY_P:command(g,"park");return true
  confirm=e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
 elif e is InputEventJoypadButton:
  var d=PAD.find(e.button_index)
  if d>=0:
   _press(g,"pad"+str(d),d,e.pressed)
   return true
  if not e.pressed:return false
  if e.button_index==JOY_BUTTON_X:_navigate();return true
  if e.button_index==JOY_BUTTON_Y:command(g,"park");return true
  confirm=e.button_index==JOY_BUTTON_A
 elif e is InputEventScreenTouch:
  return _pointer(g,"touch"+str(e.index),e.position,e.pressed and not e.canceled,false)
 elif e is InputEventScreenDrag:
  return _pointer(g,"touch"+str(e.index),e.position,true,true)
 elif e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  return _pointer(g,"mouse",e.position,e.pressed,false)
 elif e is InputEventMouseMotion and e.device!=-1:
  return _pointer(g,"mouse",e.position,true,true)
 if not confirm:return false
 if moving():_brake()
 elif parked_at()>=0 and (segments>0 or cell==goal):command(g,"park")
 else:_navigate()
 return true

static func _arrow(g,p,d,col,size=12,weight=4):
 var u=Vector2(Street.STEP[d])*size
 var v=u.orthogonal()*.84
 g.ui.draw_line(p-u,p+u,col,weight,true)
 g.ui.draw_polyline(PackedVector2Array([p+v,p+u,p-v]),col,weight,true)

# Both driving modes use the same street coordinates and compass.
static func _map_point(center,p,zoom):
 return center+Vector2(p.x,p.z-6.)*zoom

static func draw_map(g,right,road,destination,path,compact):
 var size=Vector2(138,84) if compact else Vector2(202,126)
 var center=Vector2(right,14)+size*Vector2(-.5,.5)
 var zoom=1.8 if compact else 2.67
 var thickness=3 if compact else 5
 g.card(g.rect(right-size.x,14,size.x,size.y),Color("153c45dc") if compact else Color("153c45f5"),17,3)
 for x in range(0,Street.X.size(),2):
  var a=_map_point(center,Street.point(Vector2i(x,0)),zoom)
  var b=_map_point(center,Street.point(Vector2i(x,2)),zoom)
  g.ui.draw_line(a,b,Color("62818a"),thickness,true)
 for y in 3:
  var a=_map_point(center,Street.point(Vector2i(0,y)),zoom)
  var b=_map_point(center,Street.point(Vector2i(Street.X.size()-1,y)),zoom)
  g.ui.draw_line(a,b,Color("62818a"),thickness,true)
 for stop in road.stops.values():g.ui.draw_circle(_map_point(center,Street.point(stop),zoom),2.4 if compact else 3.6,g.PAPER)
 var here=_map_point(center,road.cab.position,zoom)
 var cursor=_map_point(center,Street.point(destination),zoom)
 if not path.is_empty():
  cursor=here
  for node in path:
   var end=_map_point(center,Street.point(node),zoom)
   if not cursor.is_equal_approx(end):g.ui.draw_line(cursor,end,g.GOLD,3 if compact else 4,true)
   cursor=end
 g.ui.draw_circle(cursor,(8. if compact else 10.)+sin(g.time*5),g.GOLD,false,2,true)
 g.ui.draw_circle(cursor,4 if compact else 6,g.CORAL,true,-1,true)
 var u=Vector2.from_angle(-road.cab.rotation.y)*(.8 if compact else 1.)
 var v=u.orthogonal()
 g.ui.draw_circle(here,7 if compact else 9,g.PAPER,true,-1,true)
 g.ui.draw_colored_polygon(PackedVector2Array([here+u*7,here-u*5+v*5,here-u*3,here-u*5-v*5]),g.TEAL)

static func compact_guide(g,cmd,d,instruction,detail):
 var x=g.margin
 var width=322
 var box=g.rect(x,14,width,61)
 g.card(box,Color("153c45ed"),17,2)
 if d>=0:_arrow(g,Vector2(x+24,44),d,g.GOLD,11)
 else:g.pic("compass",x+24,44,30)
 g.txt(instruction,x+46,33,18,g.PAPER,0,width-99)
 g.txt(detail,x+46,56,14,g.MINT,0,width-99)
 g.ui.draw_circle(Vector2(x+width-27,44),18,g.MINT,true,-1,true)
 g.pic("sound",x+width-27,44,28)
 g.hit(box,cmd+"listen")
 g.close_btn(g.view.x-x-43,15,cmd+"exit")

static func compact_direction(g,center,d,id,recommended,active,blocked):
 var pos=center+Vector2(Street.STEP[d])*52.
 var bg=Color("163f46cf")
 if recommended:bg=g.GOLD
 if blocked:bg=Color("163f468c")
 if active:bg=g.MINT
 var box=g.rect(pos.x-24,pos.y-24,48,48)
 g.card(box,bg,24,1,Color("fffdf552"))
 var ink=g.NAVY if active or recommended else (Color("caf0e29e") if blocked else g.PAPER)
 _arrow(g,pos,d,ink,10,3.5)
 g.hit(box,id)

func _markers(g):
 if leisure and not navigating:return
 var center=street.camera.unproject_position(street.beacon.global_position)
 if center.y>117 and center.y<g.view.y-92 and center.x>g.margin+226 and center.x<g.view.x-g.margin-222:
  center.y+=sin(g.time*3)*2.
  g.card(g.rect(center.x-21,center.y-42,42,42),g.TEAL,13,1,g.PAPER,2)
  g.txt("P",center.x,center.y-22,25,g.PAPER,1)
 var d=_next()
 if d<0:return
 var marker=Street.point(target)+Vector3(Street.STEP[d].x*3.2,.15,Street.STEP[d].y*3.2)
 if street.camera.is_position_behind(street.global_position+marker):return
 var p=street.camera.unproject_position(street.global_position+marker)
 if p.x<g.margin+225 or p.x>g.view.x-g.margin-218 or p.y<98 or p.y>g.view.y-98:return
 _arrow(g,p,d,g.NAVY,13,8)
 _arrow(g,p,d,g.GOLD,13,4)

func _controls(g,left,right,h,compact):
 var center=Vector2(left+78,h-94) if compact else Vector2(left+99,h-112)
 for i in 4:
  var active=i in pressed.values() or i==queued
  var recommended=(not leisure or navigating) and i==_next()
  var blocked=_approach_turn(i)<0 if moving() else not Street.open_road(cell,i)
  if compact:
   compact_direction(g,center,i,CMD+COMPASS[i],recommended,active,blocked)
   continue
  var pos=center+Vector2(Street.STEP[i])*64
  var bg=g.GOLD if recommended else g.PAPER
  if blocked:bg=Color("19444dbf")
  if active:bg=g.MINT
  g.button(pos.x-30,pos.y-30,60,60,"",CMD+COMPASS[i],bg)
  _arrow(g,pos,i,g.PAPER if blocked and not active else g.NAVY,13)
 if compact:g.ui.draw_circle(center,23,Color("153c45dc"),true,-1,true)
 else:g.card(g.rect(center.x-26,center.y-26,52,52),g.NAVY,25,1)
 g.txt(roundi(street.speed*3.6),center.x,center.y-6,19,g.PAPER,1)
 g.txt("km/h",center.x,center.y+11,11,g.MINT,1)
 var place=parked_at()
 var nav="Guide me back" if leisure else "Auto drive"
 var width=146 if compact else 194
 var x=right-width
 var height=52 if compact else 63
 var y=h-height-23
 if navigating:
  g.button(x,y,width,height,"Pause route",CMD+"brake",g.MINT,"compass",18)
  return
 if segments==0 and not moving():
  if not leisure:g.button(x,y,width,height,nav,CMD+"navigate",g.GOLD,"compass",18 if compact else 20)
  return
 if target!=goal:
  var nav_y=h-155
  if compact:nav_y=y-60 if place>=0 or moving() else y
  g.button(x,nav_y,width,52 if compact else 57,nav,CMD+"navigate",g.PAPER,"compass",18)
 if place>=0:
  g.button(x,y,width,height,"Park · "+g.Life.ZH[place],CMD+"park",g.GOLD,"",18 if compact else 20)
 elif moving():
  g.button(x,y,width,height,"Stop ahead",CMD+"brake",g.NAVY,"",18 if compact else 19)
 elif not compact:
  g.card(g.rect(right-194,h-86,194,63),g.NAVY,17,2)
  g.txt("No parking here",right-97,h-55,17,g.PAPER,1)

func paint(g):
 if street==null:return
 var w=g.view.x
 var h=g.view.y
 var left=g.margin
 var right=w-left
 _markers(g)
 var compact=g.s.get("compact",true)
 var free_drive=leisure and not navigating
 var label_id=street.stops.find_key(target) if free_drive else goal_id
 var place=g.Life.EN[label_id] if label_id!=null else "Intersection"
 var guide=_guide()
 var d=_next()
 draw_map(g,right-52 if compact else right,street,goal,[] if free_drive else route,compact)
 if compact:
  var direction=guide[1]
  if free_drive and not segments and not moving():direction="Free drive"
  elif not free_drive and d<0 and not moving():direction="Arrived"
  var detail=direction+"  ·  "+place
  if g.time<tip_until:detail=tip
  compact_guide(g,CMD,-1 if free_drive else d,guide[0],detail)
  _controls(g,left,right,h,true)
  return
 var remaining=route.size()-1+(1 if moving() else 0)
 g.card(g.rect(left,14,215,88),g.NAVY,18,3)
 g.txt("Free drive" if free_drive else "Destination",left+16,34,15,g.GOLD)
 g.txt(("Done "+str(segments) if free_drive else "Left "+str(remaining))+" blocks",left+199,34,15,g.MINT,2)
 g.txt(place,left+16,71,21,g.PAPER,0,185)
 g.button(left,112,117,44,"End trip",CMD+"exit",g.PAPER,"",16)
 var mid=w*.5
 var width=minf(354.,w-2*left-450.)
 g.card(g.rect(mid-width*.5,14,width,69),g.PAPER,19,3)
 if free_drive:g.pic("compass",mid-width*.5+32,48,37)
 elif d>=0:_arrow(g,Vector2(mid-width*.5+32,48),d,g.TEAL,14)
 else:g.txt("P",mid-width*.5+32,48,25,g.TEAL,1)
 g.txt(guide[0],mid-7,48,20,g.INK,1,width-116)
 g.button(mid+width*.5-57,24,47,48,"",CMD+"listen",g.MINT,"sound")
 _controls(g,left,right,h,false)
 var help="Tap for one block. Hold to keep driving."
 if moving():
  if navigating:help="Auto drive on. Steer to take over."
  elif queued>=0:help="Next turn · "+ZH[queued]
  else:help="Release to stop. Pick a turn ahead."
 elif cell==goal and not free_drive:help="Arrived. Tap Park to get out."
 elif parked_at()<0:help="Drive to a storefront to park"
 if g.time<tip_until:help=tip
 g.card(g.rect(mid-155,h-64,310,43),Color("163f46f3"),18,2)
 g.txt(help,mid,h-43,16,g.PAPER,1,288)

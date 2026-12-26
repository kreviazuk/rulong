extends RefCounted

const Street=preload("res://scripts/features/taxi_street.gd")
const Driving=preload("res://scripts/features/drive.gd")
const Dispatch=preload("res://scripts/features/taxi_dispatch.gd")
const TaxiUI=preload("res://scripts/features/taxi_ui.gd")
const ID="shift.taxi"
const PAGE="screen/"+ID
const CMD=PAGE+"/"
const COMPASS=["east","south","west","north"]
const ZH=["East","South","West","North"]
const KEYS={KEY_D:0,KEY_RIGHT:0,KEY_S:1,KEY_DOWN:1,KEY_A:2,KEY_LEFT:2,KEY_W:3,KEY_UP:3}
const PAD=[JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP]
# Advanced passengers describe an errand instead of naming the stop.
const REQUEST={
 "cafe":["I promised Mia I'd meet her for coffee at her café.","Meeting Mia at her café."],
 "home":["Please take me home to my apartment by the bay.","My apartment by the bay."],
 "market":["I'd like to pick up some fresh fruit and vegetables.","Fresh fruit and vegetables."],
 "inn":["I've booked a room at the inn by the harbor.","Booked a room by the harbor."],
 "bakery":["I'm picking up a birthday cake from the baker.","Pick up a birthday cake."],
 "clinic":["I've got an appointment with my doctor at ten.","Doctor at ten."],
 "school":["Could you drop me off where my daughter has classes?","My daughter's school."],
 "garage":["My car is ready. I need to pick it up from the mechanic.","Pick up a repaired car."],
 "bank":["I need to open a savings account today.","Open a savings account."],
 "library":["These books are due back today. I'd better return them.","Return books due today."],
 "florist":["I'd like to get a bouquet of roses for my wife.","Roses for my wife."],
 "diner":["We've booked a table for dinner at Sunset.","Dinner at Sunset Diner."],
 "post":["I've got a parcel to send and I need some stamps.","Mail a parcel and buy stamps."],
 "museum":["I'd love to see the new exhibition of paintings.","See the new art show."],
 "station":["My train leaves in half an hour. Could we hurry?","Train leaves in 30 minutes!"]
}
# Passenger question, translation, suitable response, two distractors.
const GOODBYE=[
 ["Is this my stop?","Is this my stop?","Yes, here we are.","Where did you park?","I'll pick you up tomorrow."],
 ["Could I get a receipt?","Receipt?","Sure, here's your receipt.","The window is open.","Your bag is in the trunk."],
 ["Can I pay by card?","Card payment?","Yes, just tap your card here.","The fare includes the toll.","The next train is at nine."],
 ["Would you mind helping me with my bags?","Help with bags?","Of course. I'll open the trunk.","Of course. Keep the change.","Sure. It's a ten-minute ride."],
 ["Could you check the back seat for my keys?","Keys on the back seat?","Sure, let me take a look.","Sure, just sign here.","Yes, you can pay in cash."],
 ["Is it safe to get out on this side?","Safe to exit here?","Please use the door by the sidewalk.","Your receipt is on the seat.","I'll turn down the radio."]
]
var street
var previous_camera
var finish=Callable()
var rank=0
var correct=0
var ride=0
var rides=1
var stage=""
var cell=Vector2i.ZERO
var queued=-1
var pickup=0
var destination=-1
var goal=Vector2i.ZERO
var route=[]
var line=""
var translation=""
var options=[]
var answer=0
var selected=0
var missed=[]
var translated=false
var audio_only=false
var prompt_id=0
var coach
var target=-1

func register(venues):
 venues.add_screen(ID,paint,close,command)

func start(g,level:int,on_finish:Callable,assessment=false):
 _release()
 finish=on_finish
 rank=clampi(level,0,3)
 correct=0
 ride=0
 rides=1 if rank<2 else 2
 if g.sim.is_solo():
  coach=Dispatch.new(assessment,Dispatch.Book.read(g.s))
  if assessment:rides=3
 audio_only=false
 translated=false
 destination=-1
 cell=Vector2i(5,1)
 prompt_id=randi_range(0,2) if rank==0 else randi_range(0,GOODBYE.size()-1)
 if coach!=null and assessment:
  stage="brief"
  g.display(PAGE)
 else:_begin(g)

func _begin(g):
 previous_camera=g.get_viewport().get_camera_3d()
 street=Street.new()
 g.add_child(street)
 street.build(g,cell)
 _new_ride(g)

func _release():
 finish=Callable()
 coach=null
 stage=""
 queued=-1
 if is_instance_valid(previous_camera):previous_camera.make_current()
 previous_camera=null
 if is_instance_valid(street):
  street.visible=false
  street.queue_free()
 street=null

func close(g):
 if coach!=null and coach.checking_help:
  coach.command(g,self,"cancel")
  return
 _release()
 g.display("screen/jobs")

func _new_ride(g):
 var near=[]
 var train=coach!=null and coach.kind(ride)=="train"
 var radius=4 if train or rank>=1 else 3
 for place in street.stops:
  if train and Street.route(street.stops[place],street.stops[Dispatch.Book.STATION]).size()<4:continue
  var steps=Street.route(cell,street.stops[place]).size()-1
  if steps>=2 and steps<=radius:near.append(place)
 pickup=near.pick_random()
 var far=[]
 for place in street.stops:
  var steps=Street.route(street.stops[pickup],street.stops[place]).size()-1
  if place!=destination and steps>=3 and steps<=5+rank:far.append(place)
 destination=Dispatch.Book.STATION if train else far.pick_random()
 if coach!=null:coach.begin(self)
 street.wait_at(g,pickup)
 _guide(g,"pickup",pickup)

func _guide(g,phase,place):
 stage=phase
 target=place
 goal=street.stops[place]
 queued=-1
 route=Street.route(cell,goal)
 g.display(PAGE)

func _name(g,i):
 return g.sim.spoken_place(i)

func _question(g,phase):
 stage=phase
 selected=0
 translated=false
 missed=[]
 if stage=="request":
  var rivals=street.stops.keys()
  rivals.erase(destination)
  rivals.erase(pickup)
  rivals.shuffle()
  options=[g.Life.EN[destination],g.Life.EN[rivals[0]],g.Life.EN[rivals[1]]]
  line="Take me to "+_name(g,destination)+", please."
  translation="Take me to "+g.Life.ZH[destination]+"."
  if rank>=1:
   line="Could you drop me off at "+_name(g,destination)+"?"
   translation="Drop me at "+g.Life.ZH[destination]+"?"
  if rank>=2 and REQUEST.has(g.Life.KEY[destination]):
   var request=REQUEST[g.Life.KEY[destination]]
   line=request[0]
   translation=request[1]
  if rank==3:
   line="Let's skip "+_name(g,rivals[0])+". "+line
   translation="Skip "+g.Life.ZH[rivals[0]]+". "+translation
 else:
  var prompt=GOODBYE[(prompt_id+ride)%GOODBYE.size()]
  line=prompt[0]
  translation=prompt[1]
  options=prompt.slice(2)
 var expected=options[0]
 options.shuffle()
 answer=options.find(expected)
 g.display(PAGE)
 g.speak(line)

func _choose(g,i):
 if stage not in ["request","reply"]:return
 if not i in range(3) or i in missed:return
 if i!=answer:
  if coach!=null:coach.record(stage)
  missed.append(i)
  translated=g.s.cn
  selected=(i+1)%3
  if selected in missed:selected=(selected+1)%3
  return
 if missed.is_empty():correct+=1
 if stage=="request":
  street.board(destination)
  _guide(g,"dropoff",destination)
  return
 ride+=1
 if ride<rides:
  _new_ride(g)
  return
 var done=finish
 finish=Callable()
 if done.is_valid():done.call(g,correct,2*rides)
 else:g.display("screen/jobs")
 _release()

func _driving():return stage in ["pickup","via","dropoff"]
func _next():
 if route.size()<2:return -1
 return Street.STEP.find(route[1]-route[0])
func _drive(d):
 if cell==goal or not Street.open_road(cell,d):return
 if street.progress<1.:
  queued=d
  return
 cell+=Street.STEP[d]
 if coach!=null and stage!="pickup":coach.drove()
 street.drive(cell,d)
 route=Street.route(cell,goal)

func tick(g,dt):
 if street==null:return
 if g.page!=PAGE:
  _release()
  return
 street.advance(g,dt)
 if coach!=null and stage=="dropoff" and coach.pending and coach.trip.steps>0 and street.progress>=1.:
  coach.interrupt(g,self)
  return
 if street.progress>=1. and queued>=0:
  var d=queued
  queued=-1
  _drive(d)

func _arrived():return cell==goal and street.progress>=1.
func _instruction(g):
 if not _driving():return line
 var place=g.Life.EN[target]
 if _arrived():return "Here we are. "+place+"."
 if _next()<0:return "We're almost there."
 return "Drive "+COMPASS[_next()]+" toward "+_name(g,target)+"."

func toggle_audio(g,prompt):
 audio_only=not audio_only
 if audio_only:
  translated=false
  g.speak(prompt)

func command(g,op):
 if g.page!=PAGE:return
 if stage=="brief":
  if op=="start":_begin(g)
  return
 if street==null:return
 if stage=="update":
  coach.command(g,self,op)
  return
 if op=="exit":close(g)
 elif op=="listen":g.speak(_instruction(g))
 elif _driving():
  if op in COMPASS:_drive(COMPASS.find(op))
  elif op=="go" and not _arrived():_drive(_next())
  elif op=="stop" and _arrived():
   if stage=="pickup":_question(g,"request")
   elif stage=="via":
    street.board(destination)
    _guide(g,"dropoff",destination)
   else:
    street.alight()
    _question(g,"reply")
 elif op in ["pick0","pick1","pick2"]:_choose(g,int(op.right(1)))
 elif op=="translate":translated=not translated
 elif op=="audio":toggle_audio(g,line)

func capture_input(g,e)->bool:
 if g.page!=PAGE or (street==null and stage!="brief"):return false
 var d=-1
 var confirm=false
 if e is InputEventKey:
  if not e.pressed or e.echo:return false
  if stage=="update" and e.keycode in [KEY_H,KEY_X]:
   command(g,"ask" if coach.checking_help else "help")
   return true
  if stage=="update" and e.keycode in [KEY_1,KEY_2,KEY_3]:
   command(g,"reply:"+str(e.keycode-KEY_1))
   return true
  if stage in ["request","reply"] and e.keycode in [KEY_1,KEY_2,KEY_3]:
   _choose(g,e.keycode-KEY_1)
   return true
  d=KEYS.get(e.keycode,-1)
  confirm=e.keycode in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]
 elif e is InputEventJoypadButton and e.pressed:
  if stage=="update" and e.button_index==JOY_BUTTON_X:
   command(g,"ask" if coach.checking_help else "help")
   return true
  d=PAD.find(e.button_index)
  confirm=e.button_index==JOY_BUTTON_A
 else:return false
 if stage=="brief":
  if confirm:command(g,"start")
  return confirm or d>=0
 if stage=="update":
  if coach.checking_help:
   if confirm:command(g,"cancel")
  elif confirm:command(g,"continue" if coach.answered else "reply:"+str(selected))
  elif d>=0:selected=posmod(selected+(1 if d<2 else -1),3)
  return confirm or d>=0
 if d>=0:
  if _driving():_drive(d)
  else:
   var delta=1 if d<2 else -1
   selected=posmod(selected+delta,3)
   while selected in missed:selected=posmod(selected+delta,3)
 elif confirm:
  if _driving():command(g,"stop" if _arrived() else "go")
  else:_choose(g,selected)
 else:return false
 return true

func _map_point(origin,p):
 return origin+Vector2(p.x*2.65,p.z*2.65)
func _map(g,right):
 var origin=Vector2(right-100,63)
 g.card(g.rect(right-200,14,200,125),Color("123842f4"),16,3)
 for x in range(0,11,2):
  var a=_map_point(origin,Street.point(Vector2i(x,0)))
  var b=_map_point(origin,Street.point(Vector2i(x,2)))
  g.ui.draw_line(a,b,Color("648484"),4,true)
 for y in 3:
  var a=_map_point(origin,Street.point(Vector2i(0,y)))
  var b=_map_point(origin,Street.point(Vector2i(10,y)))
  g.ui.draw_line(a,b,Color("648484"),4,true)
 for stop in street.stops.values():g.ui.draw_circle(_map_point(origin,Street.point(stop)),3,g.MINT)
 var here=_map_point(origin,street.cab.position)
 var target=_map_point(origin,Street.point(goal))
 var cursor=here
 for node in route:
  var end=_map_point(origin,Street.point(node))
  if not cursor.is_equal_approx(end):g.ui.draw_line(cursor,end,g.GOLD,4,true)
  cursor=end
 g.ui.draw_circle(target,10.+sin(g.time*6),g.GOLD,false,2,true)
 g.ui.draw_circle(target,6,g.CORAL,true,-1,true)
 g.ui.draw_circle(here,6,g.PAPER,true,-1,true)
 g.ui.draw_circle(here,3.5,g.TEAL,true,-1,true)

func _arrow(g,center,d,tint,size=12):
 var u=Vector2(Street.STEP[d])*size
 var v=u.orthogonal()
 g.ui.draw_line(center-u,center+u,tint,4,true)
 g.ui.draw_polyline(PackedVector2Array([center+.83*v,center+u,center-.83*v]),tint,4,true)

func _compact_road(g,place,ready,d):
 var h=g.view.y
 var right=g.view.x-g.margin
 var instruction="Here we are." if ready else "We're almost there."
 if d>=0:instruction="Drive "+COMPASS[d]+"."
 var job=_job()
 Driving.compact_guide(g,CMD,d,instruction,job+"  ·  "+g.Life.EN[place])
 Driving.draw_map(g,right-52,street,goal,route,true)
 var center=Vector2(g.margin+78,h-94)
 for i in 4:
  var enabled=cell!=goal and Street.open_road(cell,i)
  Driving.compact_direction(g,center,i,CMD+COMPASS[i] if enabled else "",i==d,i==queued,not enabled)
 g.ui.draw_circle(center,23,Color("153c45dc"),true,-1,true)
 g.txt("TAXI",center.x,center.y-8,13,g.GOLD,1)
 g.txt(str(ride+1)+"/"+str(rides),center.x,center.y+8,13,g.PAPER,1)
 if ready:
  g.button(right-146,h-75,146,52,_stop_label(),CMD+"stop",g.GOLD,"chat",18)
 elif d>=0:
  g.button(right-146,h-75,146,52,"Auto · 1 block",CMD+"go",g.GOLD,"compass",18)

func _job():
 if stage=="via":return "Add stop"
 return "Pickup" if stage=="pickup" else "Drop-off"

func _stop_label():
 if stage=="via":return "Stop"
 return "Pick up" if stage=="pickup" else "Drop off"

func _road_hud(g):
 var h=g.view.y
 var w=g.view.x
 var left=g.margin
 var right=w-left
 var place=target
 var ready=_arrived()
 var d=_next()
 if g.s.get("compact",true):
  _compact_road(g,place,ready,d)
  return
 var top=street.camera.unproject_position(street.beacon.global_position)
 if top.y>110 and top.y<h-65 and top.x>left+116 and top.x<right-117:
  top.y+=sin(g.time*4)*3.
  g.card(g.rect(top.x-76,top.y-36,152,32),g.GOLD,12,2)
  g.txt(g.Life.EN[place],top.x,top.y-21,16,g.INK,1,141)
  g.ui.draw_colored_polygon(PackedVector2Array([top+Vector2(-8,-6),top+Vector2(8,-6),top+Vector2(0,4)]),g.GOLD)
 g.card(g.rect(left,14,229,80),g.NAVY,17,3)
 g.txt("TAXI   "+str(ride+1)+" / "+str(rides),left+16,34,16,g.GOLD)
 g.txt(_job(),left+211,34,16,g.PAPER,2)
 g.txt(g.Life.EN[place],left+16,67,20,g.PAPER,0,198)
 _map(g,right)
 g.card(g.rect(w*.5-138,15,276,55),g.PAPER,18,3)
 var instruction="Arrived" if ready else "Almost there"
 if d>=0:instruction="Drive "+COMPASS[d]
 if d>=0:_arrow(g,Vector2(w*.5-110,42),d,g.TEAL)
 g.txt(instruction,w*.5-10,42,18,g.NAVY,1,166)
 g.button(w*.5+85,20,45,45,"",CMD+"listen",g.MINT,"sound")
 var center=Vector2(left+96,h-106)
 for i in 4:
  var pos=center+Vector2(Street.STEP[i])*61.
  var enabled=cell!=goal and Street.open_road(cell,i)
  var tint=g.GOLD if i==d else g.PAPER
  if i==queued:tint=g.MINT
  if not enabled:tint=Color("1a3e4a8c")
  g.button(pos.x-29,pos.y-29,58,58,"",CMD+COMPASS[i] if enabled else "",tint)
  _arrow(g,pos,i,g.INK if enabled else Color("caf0e29e"))
 g.card(g.rect(center.x-25,center.y-25,50,50),g.NAVY,24,2)
 g.txt("TAXI",center.x,center.y,15,g.GOLD,1)
 if ready:
  g.button(right-182,h-96,182,67,_stop_label(),CMD+"stop",g.GOLD,"chat",23)
 elif d>=0:
  g.button(right-182,h-96,182,67,"Auto · 1 block",CMD+"go",g.GOLD,"compass",20)
 else:
  g.card(g.rect(right-182,h-96,182,67),g.NAVY,17,3)
  g.txt("Stopping",right-91,h-62,20,g.PAPER,1)
 var tip="Drive one block. Stop at each junction." if not ready else "At "+g.Life.ZH[place]+". Tap the button on the right."
 if queued>=0:tip="Next block   "+ZH[queued]
 g.card(g.rect(w*.5-154,h-58,308,40),Color("163f46ee"),18,2)
 g.txt(tip,w*.5,h-39,16,g.PAPER,1,290)
 g.button(right-105,148,105,43,"Quit shift",CMD+"exit",g.PAPER,"",16)

func _compact_dialog(g):
 # Leave the passenger and the cab visible beside the conversation.
 var width=clampf(g.view.x*.5-g.margin-84.,336.,452.)
 var body=width-32
 var lines=["Tap speaker to replay" if audio_only else line]
 if not audio_only and g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x>body:
  var split=line.find(" ",line.length()/2)
  if split>0:lines=[line.left(split),line.substr(split+1)]
 var zh_lines=[]
 if translated:
  zh_lines=[translation]
  if g.FONT.get_string_size(translation,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>body:
   var split=translation.length()/2
   zh_lines=[translation.left(split),translation.substr(split)]
 var answers=74+lines.size()*24+zh_lines.size()*21
 var height=answers+163
 g.origin=Vector2(g.view.x-g.margin-width,g.view.y-height-20).round()
 g.card(g.rect(0,0,width,height),Color("153c45f2"),19,3)
 var title="Destination" if stage=="request" else "Reply"
 if not missed.is_empty():title="Try again"
 g.txt(title+"  "+str(ride+1)+"/"+str(rides),16,34,17,g.GOLD,0,width-230)
 g.button(width-206,12,44,44,"",CMD+"listen",g.GOLD,"sound")
 g.button(width-156,12,44,44,"Text" if audio_only else "Audio",CMD+"audio",g.MINT,"",14)
 g.button(width-106,12,44,44,"Hide" if translated else "Tips",CMD+"translate",g.MINT,"",14)
 g.close_btn(width-55,13,CMD+"exit")
 for i in lines.size():g.txt(lines[i],16,78+i*24,18,g.PAPER,0,body)
 for i in zh_lines.size():g.txt(zh_lines[i],16,78+lines.size()*24+i*21,15,g.MINT,0,body)
 for i in 3:
  var disabled=i in missed
  var color=g.PALE if disabled else (g.GOLD if i==selected else g.PAPER)
  g.button(13,answers+51*i,width-26,46,str(i+1)+"    "+options[i],"" if disabled else CMD+"pick"+str(i),color,"",17)

func _dialog(g):
 if g.s.get("compact",true):
  _compact_dialog(g)
  return
 g.panel(652,387,"Listen and choose a destination" if stage=="request" else "Arrived. Reply to your rider.","chat",CMD+"exit")
 g.button(438,14,73,42,"Show text" if audio_only else "Audio",CMD+"audio",g.MINT,"",15)
 g.button(519,14,68,42,"Hide" if translated else "Tips",CMD+"translate",g.MINT,"",15)
 g.card(g.rect(21,69,610,86),g.NAVY,15,2)
 g.button(34,86,52,52,"",CMD+"listen",g.GOLD,"sound")
 var two_lines=not audio_only and line.length()>50
 if two_lines:
  var split=line.find(" ",line.length()/2)
  g.txt(line.left(split),102,89 if translated else 98,18,g.PAPER,0,506)
  g.txt(line.substr(split+1),102,113 if translated else 124,18,g.PAPER,0,506)
 else:g.txt("Tap speaker to replay" if audio_only else line,102,99 if translated else 111,20,g.PAPER,0,506)
 if translated:g.txt(translation,102,137 if two_lines else 130,16,g.MINT,0,502)
 for i in 3:
  var disabled=i in missed
  var color=g.PALE if disabled else (g.GOLD if i==selected else g.PAPER)
  g.button(22,167+57*i,608,49,str(i+1)+"    "+options[i],"" if disabled else CMD+"pick"+str(i),color,"",19)
 g.txt("Listen again and try another choice." if not missed.is_empty() else "Ride "+str(ride+1)+" / "+str(rides)+"    ·    Answer to continue",326,354,16,g.CORAL if not missed.is_empty() else g.SLATE,1)

func paint(g):
 if stage=="brief":
  TaxiUI.brief(g,self)
  return
 if street==null:return
 if stage=="update":coach.draw(g,self)
 elif _driving():
  _road_hud(g)
  if coach!=null:coach.road_note(g,self)
 else:_dialog(g)

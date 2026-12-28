extends RefCounted

const Floor=preload("res://scripts/features/visit_floor.gd")
const PAGE="screen/visit"
const C=PAGE+"/"
const JOBS={
 "library":["developer","Developer interview","Developer shift","terminal"],
 "inn":["hotel","Front desk interview","Front desk shift","briefcase"],
 "station":["taxi","Driver interview","Taxi shift","cab"]
}
var plans:Dictionary
var floor_plan
var hall
var zoom=12.6
var tilt=.58
var dest=-1
var focus=-1
var from_guide=false
var saved_pos
var saved_orbit
var selected_room=-1

func register(v):
 v.visit=self
 v.add_screen("visit",draw,back,command)

func active():
 return is_instance_valid(hall) and hall.visible

func at_activity(g,place,key):
 if not active() or selected_room!=g.room or g.venues.key_at(g.room)!=place or focus<0:return false
 return floor_plan.stops[focus].get("activity")==key and floor_plan.nearest(g.pos)==focus

func at_game_table(g):return at_activity(g,"inn","bay_games")
func at_train(g):return at_activity(g,"station","midnight")

func enter(g,id):
 if not g.sim.is_solo() or id==0 or id==2:return
 if plans.is_empty():
  plans=JSON.parse_string(FileAccess.get_file_as_string("res://data/visits.json"))
 var key=g.Life.KEY[id]
 if not plans.has(key):return
 selected_room=id
 floor_plan=Floor.new()
 floor_plan.load_plan(plans[key])
 hall=load("res://assets/venues/"+key+"/interior/visit.glb").instantiate()
 g.inside.add_child(hall)
 var wood=g.town_art.room.duplicate()
 wood.set_shader_parameter("wall_start",Vector2(7.86,3.03))
 if hall is MeshInstance3D:hall.material_override=wood
 g.town_art.finish(hall,wood)
 saved_pos=Floor.SPAWN
 saved_orbit=0.
 # Keep the table on the right within tap range on narrow tablets.
 zoom=clampf(20./g.view.aspect(),12.6,17.) if key=="inn" else 12.6
 tilt=.58
 resume(g)

func release():
 dest=-1
 focus=-1
 hall=null
 floor_plan=null
 selected_room=-1

# Original mission props and task markers use the compact rooms. Keep them
# intact and return to the same spot in the larger hall afterwards.
func suspend(g):
 if not active():return
 saved_pos=g.pos
 saved_orbit=g.orbit
 hall.visible=false
 g.scene_room.visible=true
 g.pos=Vector2(.23,2.08)
 g.hero.node.position=g.at(g.pos)
 g.hero.node.visible=true
 dest=-1
 focus=-1

func resume(g):
 if not is_instance_valid(hall) or g.room!=selected_room:return
 g.scene_room.visible=false
 hall.visible=true
 g.pos=saved_pos
 g.orbit=saved_orbit
 g.hero.node.position=g.at(g.pos)
 g.hero.aim=PI
 g.hero.node.rotation.y=PI
 g.hero.node.visible=true

func walk(g,index):
 if index not in range(floor_plan.stops.size()):return
 if g.page==PAGE:g.display("site")
 var p=floor_plan.targets[index]
 if g.pos.distance_to(p)<.42:
  inspect_at(g,index)
  return
 g.walk_to(p)
 if g.path.is_empty():
  g.notice("Blocked. Try another direction.")
  return
 dest=index

func arrive(g):
 if dest<0 or not g.path.is_empty():return
 var i=dest
 dest=-1
 if g.pos.distance_to(floor_plan.targets[i])<.15:inspect_at(g,i)

func inspect_at(g,i):
 dest=-1
 focus=i
 floor_plan.seen[i]=true
 var delta=floor_plan.anchors[i]-g.pos
 g.hero.aim=atan2(delta.x,delta.y)
 g.display(PAGE)
 g.hero.node.visible=false

func tap(g,p):
 # The clerk is directly behind the counter. A round tap target overlaps the
 # till on a phone, especially when zoomed out. Limit it to the face.
 var face=g.cam.unproject_position(g.clerk.node.position+Vector3.UP*1.31)
 if ((p-face)/Vector2(21.,14.)).length_squared()<1.:
  chat(g)
  return
 var i=floor_plan.picked(g.cam,p)
 if i>=0:
  from_guide=false
  walk(g,i)
  return
 g.touch_scene(p)

func chat(g):
 if g.page=="":g.display("site")
 g.venues.learning.chat_here(g,g.room)

func action(g,op):
 match op:
  "visit_more":
   if g.page=="":g.display("site")
   g.activate("site_more")
  "visit_chat":chat(g)
  "visit_job":
   var place=g.venues.key_at(g.room)
   if not JOBS.has(place):return
   if g.page=="":g.display("site")
   g.activate("ext/"+place+"/jobs")
  "visit_map":
   focus=-1
   g.display(PAGE)
  "visit_stop":g.stop_walk()
  "visit_use":
   if dest>=0:
    g.stop_walk()
    return
   if g.pos.distance_to(Floor.DOOR)<1.12:
    g.activate("leave")
    return
   var index=floor_plan.nearest(g.pos)
   if index>=0:
    from_guide=false
    inspect_at(g,index)
   elif g.page=="site":g.activate(g.site_first())
   else:action(g,"visit_map")

func resume_walk(g):
 focus=-1
 from_guide=false
 g.hero.node.visible=true
 g.display("site")

func back(g):
 if focus>=0 and from_guide:
  focus=-1
  g.hero.node.visible=true
  g.display(PAGE)
 else:resume_walk(g)

func command(g,op):
 if not active() or g.room!=selected_room:return
 if op.begins_with("go:") and op.substr(3).is_valid_int() and focus<0:
  from_guide=true
  walk(g,int(op.substr(3)))
  return
 if op in ["pitstop:open","library:open","dubbing:open"]:
  g.experiences.indoor.open(g,op.get_slice(":",0))
  return
 if op=="fossil:open":
  g.workshop.fossil(g)
  return
 if focus<0:return
 match op:
  "games":g.venues.bay_games.open(g)
  "midnight":g.venues.midnight.open(g)
  "listen":g.say_english(floor_plan.stops[focus].line)
  "resume":resume_walk(g)
  "guide","next":
   var next=(focus+1)%floor_plan.stops.size()
   focus=-1
   g.hero.node.visible=true
   if op=="guide":
    g.display(PAGE)
   else:
    from_guide=true
    walk(g,next)

func camera(g,fade):
 var center=Vector3(clampf(g.pos.x*.8,-6.,6.),.99,clampf(g.pos.y*.76-.54,-.61,5.35))
 var yaw=g.yaw
 var angle=floor_plan.elevation(g.pos,yaw)
 var radius=zoom
 if focus>=0 and g.page in [PAGE,g.venues.bay_games.PAGE,g.venues.midnight.PAGE]:
  var box=floor_plan.boxes[focus]
  var h=floor_plan.heights[focus]
  var middle=box.get_center()
  center=Vector3(middle.x,h*.38,middle.y+.08)
  yaw=clampf(-middle.x*.052,-.32,.32)
  # Tip over the next row of flowers or booth backs when viewing the rear wall.
  angle=floor_plan.detail_angle(focus,yaw)
  # Leave the lower quarter of the image free for the caption and hint.
  radius=clampf(maxf(h*2.18+box.size.y*.61,box.size.x*.97+box.size.y*.66),4.5,10.6)
  center.y-=radius*.071
 elif g.page==PAGE:
  center=Vector3(0,1.22,1.98)
  angle=.73
  radius=16.5
  yaw=0.
 tilt=lerpf(tilt,angle,fade)
 g.target=g.target.lerp(center,fade)
 var eye=g.target+Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))*radius
 g.cam.position=g.cam.position.lerp(eye,fade)
 g.cam.look_at(g.target)

func hud(g):
 var l=g.margin
 g.quiet.clock_button(g,"phone")
 g.button(l+128,16,84,46,"More","site_more" if g.page=="site" else "visit_more",g.PAPER,"",16)
 g.button(l+222,16,160,46,g.Life.ZH[g.room]+" Tour","visit_map",g.CREAM,"compass",16)
 g.button(l+392,16,145,46,"Find "+g.Life.PEOPLE[g.room+1],"visit_chat",g.MINT,"chat",16)
 var job=JOBS.get(g.venues.key_at(g.room))
 if job!=null:
  var hired=g.sim.careers.hired(job[0])
  g.button(l+547,16,131,46,job[2] if hired else job[1],"visit_job",g.GOLD,job[3],16)
 g.button(g.view.x-l-87,16,87,46,"Leave","leave",g.PAPER,"",16)
 g.quiet.stick(g)
 var i=floor_plan.nearest(g.pos)
 if dest>=0:g.quiet.action_button(g,"Stop · "+floor_plan.stops[dest].zh,"visit_stop","compass")
 elif g.pos.distance_to(Floor.DOOR)<1.12:g.quiet.action_button(g,"Coast Avenue","leave","compass")
 elif i>=0:g.quiet.action_button(g,"Inspect "+floor_plan.stops[i].zh,"visit_use","compass")
 elif g.page=="site":
  var first=g.choices_for(g.site)[0]
  g.quiet.action_button(g,first[0],first[1],"moon" if first[1]=="sleep" else "chat")
 else:g.quiet.action_button(g,"Look around","visit_map","compass")

func draw(g):
 if not active():return
 var indoor=g.experiences.indoor
 var stops=floor_plan.stops
 if focus<0:
  g.panel(850,430,g.Life.EN[g.room]+"  ·  Tour","compass")
  for i in stops.size():
   var item=stops[i]
   var x=22+409*(i%2)
   var y=73+80*(i/2)
   var box=g.rect(x,y,396,70)
   var seen=floor_plan.seen.has(i)
   g.card(box,Color("e6f2e9") if seen else Color("f7ead3"),15,1)
   g.ui.draw_circle(g.origin+Vector2(x+35,y+35),20,g.TEAL if seen else g.GOLD,true,-1,true)
   g.txt("%02d"%(i+1),x+35,y+34,16,g.WHITE if seen else g.INK,1,34)
   g.txt(item.en,x+69,y+22,19,g.INK,0,136 if item.get("activity")=="midnight" else 262)
   g.txt("Visited" if seen else "Explore",x+69,y+47,15,g.SLATE,0,136)
   if item.get("activity")=="midnight":g.txt("The Midnight Train",x+325,y+34,16,g.TEAL,2,115)
   g.txt("→",x+360,y+34,22,g.TEAL,1,33)
   g.hit(box,C+"go:"+str(i))
  if g.room==13 and g.workshop.enabled and g.sim.is_solo():
   g.button(431,233,396,70,g.workshop.Fossil.entry_label(g),C+"fossil:open",g.GOLD,"compass",19,true)
  if indoor.available(g,"pitstop"):
   g.button(431,233,396,70,indoor.Pitstop.entry_label(g),C+"pitstop:open",g.GOLD,"cab",19,true)
  if indoor.available(g,"dubbing"):
   g.button(22,313,805,70,indoor.Dubbing.entry_label(g),C+"dubbing:open",g.TEAL,"sound",19,true)
  g.txt("Pick a stop, tap the floor to walk or tap an item for a closer look.",24,409,16,g.SLATE)
  g.txt("Visited  %d / %d"%[floor_plan.seen.size(),stops.size()],823,409,16,g.TEAL,2,225)
  return
 var item=stops[focus]
 var x=g.margin
 var y=g.view.y-118
 g.card(g.rect(x,16,345,47),Color("163c3bea"),23,2)
 g.txt(item.en,x+172,39,18,g.PAPER,1,310)
 if at_game_table(g):
  g.button(g.view.x-x-304,16,172,46,"Sit and play",C+"games",g.GOLD,"chat",17)
 elif at_train(g):
  g.button(g.view.x-x-304,16,172,46,"The Midnight Train",C+"midnight",g.GOLD,"play_train",17)
 elif indoor.available(g,"library"):
  g.button(g.view.x-x-330,16,198,46,indoor.Library.entry_label(g),C+"library:open",g.GOLD,"moon",17,true)
 g.button(g.view.x-x-120,16,120,46,"Keep exploring",C+"resume",g.PAPER,"",17)
 var w=g.view.x-x*2
 g.card(g.rect(x,y,w,100),Color("fffaf0f7"),21,3)
 g.button(x+13,y+23,58,54,"",C+"listen",g.MINT,"sound")
 g.txt(item.line,x+86,y+32,20,g.INK,0,w-354)
 g.txt(item.cn,x+86,y+65,17,g.SLATE,0,w-354)
 g.button(x+w-247,y+24,103,52,"Tour",C+"guide",g.PAPER,"compass",17)
 g.button(x+w-132,y+24,118,52,"Next stop",C+"next",g.GOLD,"",17)

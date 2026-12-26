extends RefCounted

# Dealership and driving have their own cameras. Only a confirmed parking action
# moves Alex and the car, advances the clock and notifies other town features.
const Road=preload("res://scripts/features/drive_street.gd")
const PAGE="screen/motors"
const CMD=PAGE+"/"
const MAP="screen/roads"
const GARAGE=7
var showroom=preload("res://scripts/features/showroom.gd").new()
var drive=preload("res://scripts/features/drive.gd").new()
var preview=preload("res://scripts/features/preview.gd").new()
var outing=preload("res://scripts/features/outings.gd").new()
var origin_page=""
var walking_to=-1
var buying=false
var parked_node
var parked_model=""
var parked_place=-1
var target=-1
var journey=0
var active_trip=false
var live=false

func register(v):
 v.install(showroom)
 v.install(drive)
 outing.album.models=showroom.catalog.keys()
 v.install(outing)
 v.add_app("motors","My Garage","cab",show)
 v.add_action("garage","motors","Browse, negotiate and collect",dealer)
 v.add_screen("motors",draw,close,command)
 v.add_screen("roads",draw_map,panel,map_command)
 v.occurred.connect(observe)

func state(g):
 var m=g.s.extensions.get("motors",{})
 return m if m is Dictionary else {}
func active(g):
 var m=state(g)
 var key=m.get("active","")
 return key if showroom.catalog.has(key) and m.get("owned",[]) is Array and key in m.owned else ""
func parked(g):
 var id=int(state(g).get("parked",GARAGE))
 return id if id in range(g.Life.KEY.size()) else GARAGE
func nearby(g):
 if g.room>=0:return g.room==parked(g)
 return g.nearest()==parked(g) or (is_instance_valid(parked_node) and g.two(parked_node.position).distance_to(g.pos)<2.7)
func show(g):
 origin_page=g.page
 panel(g)
func panel(g):
 var car=active(g)
 preview.select(g,car if car!="" else "garage")
 g.display(PAGE)
func close(g):
 g.display(origin_page)
func dealer(g):
 if g.room!=GARAGE:return
 if g.page=="site":origin_page="site"
 showroom.start(g,panel)
func walk(g,shop):
 var place=GARAGE if shop else parked(g)
 if g.room==place:
  if shop:dealer(g)
  else:panel(g)
  return
 walking_to=place
 buying=shop
 g.navigate(place)
func observe(g,_place,event,_details):
 if event!="entered" or walking_to<0:return
 var expected=walking_to
 walking_to=-1
 if g.room!=expected:return
 origin_page="site"
 if buying:dealer(g)
 else:panel(g)
func tick(g,_dt):
 if walking_to>=0 and g.auto_id!=walking_to:walking_to=-1
 if g.room>=0 or g.venues.coast!=null:return
 var car=active(g)
 if car==parked_model and (car=="" or parked_place==parked(g)):return
 if is_instance_valid(parked_node):
  parked_node.visible=false
  parked_node.queue_free()
  parked_node=null
 parked_model=car
 if car=="":return
 parked_place=parked(g)
 var curb=g.placements[parked_place]+Vector2(.88,5.54)
 parked_node=Road.private_car(g,g.world,car,g.at(curb,.035),.76,0.)
func world_draw(g):
 if not is_instance_valid(parked_node) or not nearby(g) or g.auto_id>=0:return
 if g.s.get("compact",true):
  g.quiet.dock(g,98,"Get in","quick:motors","cab",g.GOLD)
  return
 var anchor=parked_node.position+Vector3.UP*1.58
 if g.cam.is_position_behind(anchor):return
 var p=g.cam.unproject_position(anchor)
 if p.y<155 or p.y>g.view.y-140 or p.x<g.margin+236 or p.x>g.view.x-g.margin-230:return
 g.button(p.x+36,p.y-23,98,46,"Get in","quick:motors",g.GOLD,"cab",16)
func command(g,op):
 if op in ["album","trip"] and not g.sim.has_child():return
 match op:
  "dealer":walk(g,true)
  "fetch":
   if active(g)!="":walk(g,false)
  "listen":g.speak(line(g))
  "route":
   if active(g)=="" or not nearby(g):return
   target=-1
   g.display(MAP)
  "drive":begin(g,parked(g),false)
  "album":outing.album.open(g)
  "trip":
   if active(g)!="" and nearby(g):outing.open(g,parked(g),begin.bind(true))
func line(g):
 if active(g)=="":return "Can I take a look at the cars for sale?"
 return "I parked my car at "+g.sim.spoken_place(parked(g))+"."
func draw(g):
 var key=active(g)
 var owned=key!=""
 var model=showroom.catalog.get(key,{})
 var here=owned and nearby(g)
 var m=state(g)
 g.panel(818,456,"My Garage   ·   Maple Motors","cab")
 g.txt("Cash $"+str(g.s.cash)+"    ·    "+g.sim.time_label(),734,34,17,g.TEAL,2,304)
 g.card(g.rect(20,73,342,287),Color("b6e5de"),18,1)
 g.ui.draw_circle(g.origin+Vector2(77,119),27,g.GOLD,true,-1,true)
 g.card(g.rect(20,283,342,77),g.NAVY,17,0)
 preview.draw(g,191,183 if owned else 169,317 if owned else 250)
 g.txt(model.zh if owned else "Auto Garage",191,304,21,g.WHITE,1,304)
 g.txt(model.en if owned else "Auto Garage",191,335,17,g.GOLD,1,302)
 g.card(g.rect(378,73,420,111),g.PAPER,16,2)
 g.txt(line(g),396,104,19,g.INK,0,327)
 var note="I parked at "+g.Life.ZH[parked(g)]+"." if owned else "Could I see your cars for sale?"
 g.txt(note if g.s.cn else "Maple Bay",396,147,16,g.TEAL,0,328)
 g.button(731,102,52,49,"",CMD+"listen",g.GOLD,"sound")
 if owned:
  g.txt("Cars %d / %d    ·    Trips %d"%[m.owned.size(),showroom.catalog.size(),int(m.get("journeys",0))],385,217,18,g.INK)
  g.txt("Park by the entrance. Your car stays there." if here else "Your car is at "+g.Life.ZH[parked(g)]+". Pick it up first.",385,252,16,g.SLATE,0,407)
  if g.sim.has_child():
   var label=outing.progress_label(g)
   g.button(379,286,196,74,"Family Ride" if here else "Hear location",CMD+("trip" if here else "listen"),g.MINT,"chat" if here else "sound",18)
   g.button(586,286,212,74,"Album   "+label,CMD+"album",g.PAPER,"book",17)
  elif here:g.button(379,286,419,74,"Free Drive",CMD+"drive",g.MINT,"cab",18)
  else:g.button(379,286,419,74,"Hear location",CMD+"listen",g.MINT,"sound",18)
 else:
  g.txt("Choose a car",382,220,22,g.TEAL)
  var models=showroom.catalog.values()
  var lowest=models.front()
  for info in models:
   if info.price<lowest.price:lowest=info
  g.txt("%d models from $%d."%[models.size(),lowest.price],382,260,18,g.INK)
  g.txt("Negotiate at the dealership. Save on %s · $%d off."%[lowest.zh,lowest.saving],382,295,17,g.INK,0,409)
  g.txt("Buy a car to drive freely or take Ruby for a ride." if g.sim.has_child() else "Buy a car to explore or get to work.",382,332,17,g.SLATE,0,410)
 g.button(20,377,342,57,("View or switch cars" if g.room==GARAGE else "Go to Maple Motors") if owned else "Back",CMD+"dealer" if owned else "back",g.PAPER,"map")
 var action="Pick a destination" if here else ("Get car" if owned else ("Enter showroom" if g.room==GARAGE else "Browse cars"))
 g.button(378,377,420,57,action,CMD+("route" if here else ("fetch" if owned else "dealer")),g.GOLD,"compass",20)

func map_command(g,op):
 if op.begins_with("to:"):
  var part=op.trim_prefix("to:")
  if not part.is_valid_int() or int(part) not in range(g.Life.KEY.size()):return
  target=int(part)
  g.display(MAP)
 elif op=="listen" and target>=0:g.speak("Let's drive to "+g.sim.spoken_place(target)+".")
 elif op=="go" and target>=0:begin(g,target,false)

func draw_map(g):
 var here=parked(g)
 g.panel(884,464,"Drive","cab")
 g.txt("Start ·   "+g.Life.ZH[here],800,34,18,g.TEAL,2,325)
 g.card(g.rect(18,71,848,294),Color("a4d5c5"),18,0)
 for r in g.GRID.size():
  for col in g.GRID[r].size():
   var i=g.GRID[r][col]
   var x=29+col*166
   var y=82+r*93
   g.button(x,y,156,84,"",MAP+"/to:"+str(i),g.GOLD if i==target else (g.MINT if i==here else g.PAPER))
   g.txt(g.Life.ZH[i],x+78,y+27,18,g.INK,1,129)
   g.txt(g.Life.EN[i],x+78,y+56,14,g.TEAL,1,145)
   if i==here:g.ui.draw_circle(g.origin+Vector2(x+13,y+12),6,g.TEAL,true,-1,true)
 if target<0:
  g.txt("Pick a destination to plan a route. Pick your starting point to drive freely.",442,411,19,g.TEAL,1)
 else:
  g.button(23,382,55,56,"",MAP+"/listen",g.MINT,"sound")
  g.txt("Let's drive to "+g.sim.spoken_place(target)+".",94,409,19,g.INK,0,465)
  g.button(589,381,273,58,"Free Drive" if target==here else "Go",MAP+"/go",g.GOLD,"cab",20)

func begin(g,destination,family):
 if live or active(g)=="" or not nearby(g):return
 active_trip=family
 journey+=1
 live=true
 drive.start(g,parked(g),destination,active(g),finish.bind(journey))
func finish(g,place,segments,number):
 if number!=journey or not live:return
 live=false
 if place not in range(g.Life.KEY.size()) or segments<=0:
  if active_trip:outing.resume(g)
  else:g.display(MAP)
  return
 var before=parked(g)
 var m=state(g)
 if g.room>=0:g.leave_room()
 if g.s.bike:g.s.ride_on=false
 g.arrive_outside(place)
 m.parked=place
 m.journeys=int(m.get("journeys",0))+1
 g.sim.advance(mini(30,segments+1))
 g.sim.event("I drove to "+g.sim.spoken_place(place)+".")
 g.venues.emit_event(g,"parked",{"from":before,"to":place,"segments":segments,"model":m.active},place)
 g.sim.save()
 origin_page=""
 tick(g,0.)
 if active_trip:outing.resume(g)
 else:g.notice("Parked at "+g.Life.ZH[place]+". Tap the door to enter.")

extends "res://scripts/features/service_dialogue.gd"

const Book=preload("res://scripts/features/taxi_coaching.gd")
const Lines=preload("res://scripts/features/taxi_lines.gd")
const Street=preload("res://scripts/features/taxi_street.gd")
const UI=preload("res://scripts/features/service_ui.gd")
var exam=false
var trips=[]
var trip={}
var prior={}
var start_index=0
var pending=false

func _init(assessment,record):
 exam=assessment
 for t in record.get("trips",[]):prior[t.kind]=int(t.variant)
 if not exam and not prior.is_empty():
  start_index=(Book.KINDS.find(record.trips.back().kind)+1)%Book.KINDS.size()

func kind(i):
 return Book.KINDS[(start_index+i)%Book.KINDS.size()]

func begin(f):
 var code=kind(f.ride)
 var variant=1-prior[code] if prior.has(code) else randi_range(0,1)
 trip={"kind":code,"variant":variant,"pickup":f.pickup,"original":f.destination,"stop":f.destination,
       "help":false,"issues":[],"steps":0,"limit":0}
 trips.append(trip)
 pending=true

# Prefer a nearby useful stop. Never send the passenger through the old
# destination on the way to a newly requested stop.
static func candidates(stops,cell,pickup,original,code):
 var best=100
 var pool=[]
 for place in stops:
  if place==pickup or place==original or stops[place]==cell:continue
  var path=Street.route(cell,stops[place])
  if stops[original] in path:continue
  var cost=path.size()-1
  if code=="via":cost+=Street.route(stops[place],stops[original]).size()-1
  if stops[pickup] in path:cost+=3
  if cost<best:
   pool=[]
   best=cost
  if cost==best:pool.append(place)
 return pool

func interrupt(g,f):
 pending=false
 f.queued=-1
 f.selected=0
 f.stage="update"
 if trip.kind=="train":
  # Only road segments count. Time spent reading or replaying is free.
  trip.limit=trip.steps+Street.route(f.cell,f.goal).size()-1
 else:
  trip.stop=candidates(f.street.stops,f.cell,f.pickup,f.destination,trip.kind).pick_random()
 var prompt=Lines.CASES[trip.kind][trip.variant].duplicate(true)
 prompt.ask=prompt.ask.format({"old":g.sim.spoken_place(trip.original),"stop":g.sim.spoken_place(trip.stop)})
 prompt.cn=prompt.cn.format({"old":g.Life.ZH[trip.original],"stop":g.Life.ZH[trip.stop]})
 ask(g,f,prompt)

func record(issue):
 if issue not in trip.issues:trip.issues.append(issue)

func drove():
 trip.steps+=1
 if trip.limit>0 and trip.steps>trip.limit:record("late")

func command(g,f,op):
 if checking_help:
  if op not in ["ask","cancel"]:return
  if op=="ask":trip.help=true
  checking_help=false
  g.display(f.PAGE)
  return
 if op=="help" and not answered:
  if exam and not trips.any(func(t):return t.help):checking_help=true
  else:trip.help=true
  g.display(f.PAGE)
  return
 if op=="continue" and answered:
  question={}
  if trip.kind=="change":f.destination=trip.stop
  f.street.board(trip.stop)
  f._guide(g,"via" if trip.kind=="via" else "dropoff",trip.stop)
  return
 respond(g,f,op)
 if wrong>=0:record("update")

func settle(sim,pay):
 Book.finish(sim,pay,trips,exam)

func draw(g,f):
 if checking_help:
  UI.confirm_help(g,f,"Ben","  H / X")
  return
 UI.header(g,f,"Rider request",("Test" if exam else "Drive")+"   ·   %d / %d"%[f.ride+1,f.rides])
 g.card(g.rect(20,70,283,374),g.NAVY,16,2)
 g.pic("cab",63,106,42)
 g.txt("BAY TAXI",99,105,20,g.GOLD)
 g.ui.draw_dashed_line(g.origin+Vector2(40,139),g.origin+Vector2(282,139),g.SLATE,2,7)
 var include_stop=answered or trip.help
 var places=[["Pickup",trip.pickup],["Original",trip.original]]
 if include_stop and trip.kind=="via":
  places.insert(1,["Stop",trip.stop])
 elif include_stop and trip.kind=="change":
  places[1]=["New stop",trip.stop]
 for i in places.size():
  var y=175+i*64
  if i>0:g.ui.draw_line(g.origin+Vector2(48,y-43),g.origin+Vector2(48,y+5),g.SLATE,3,true)
  var color=g.GOLD if i==places.size()-1 else g.MINT
  g.ui.draw_circle(g.origin+Vector2(48,y+9),6.,color)
  g.txt(places[i][0],68,y-6,14,g.MINT)
  g.txt(g.Life.ZH[places[i][1]],68,y+18,19,color,0,200)
 if include_stop and trip.kind=="train":
  g.txt("Limit %d blocks   ·   Driven %d"%[trip.limit,trip.steps],41,310,17,g.GOLD,0,242)
 if include_stop and trip.kind=="change":
  g.txt("Canceled   ·   "+g.Life.ZH[trip.original],41,310,17,g.MINT,0,242)
 if answered or trip.help:
  g.txt(Book.LABELS[trip.kind],41,371,18,g.GOLD)
  g.txt(Book.TIPS[trip.kind][1],41,410,16,g.WHITE,0,244)
 else:g.button(40,365,243,55,"Ask Ben   H / X",f.CMD+"help",g.MINT,"chat",17)
 var action={"change":"Reroute to "+g.Life.ZH[trip.stop],"via":"First visit "+g.Life.ZH[trip.stop]+" briefly","train":"Shortest route to station"}[trip.kind]
 UI.replies(g,f,"Ben",action,"Confirm your reply before driving.",f.selected)

func road_note(g,f):
 if f.stage=="pickup" or pending:return
 var compact=g.s.get("compact",true)
 var text=""
 var bg=Color("153c45ed")
 match trip.kind:
  "change":text="Rerouted   ·   Skip "+g.Life.ZH[trip.original]
  "via":text="After stop, head to "+g.Life.ZH[trip.original] if f.stage=="via" else "Stopped at "+g.Life.ZH[trip.stop]+"   ·   Keep driving"
  "train":
   text="Train    %d / %d blocks    ·    At least %d left"%[trip.steps,trip.limit,f.route.size()-1]
   if trip.steps+f.route.size()-1>trip.limit:
    bg=Color("8c4436ed")
    text="Detour    ·    Keep driving for normal pay"
 var y=84 if compact else 102
 g.card(g.rect(g.margin,y,322,39),bg,13,1)
 g.txt(text,g.margin+161,y+19,16,g.CREAM,1,299)

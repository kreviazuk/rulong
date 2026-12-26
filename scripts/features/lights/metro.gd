extends "res://scripts/features/lights/outing_panel.gd"

const Hall=preload("res://scripts/features/lights/metro_hall.gd")
const STOPS=[0,2,15,14,24,16,19]
const NAMES=["Maple Cafe","Market","Maple Park","Bay Station","Arcade","White Beach","Bay Airport"]
const SHOPS=["craft","cinema","line","bakery","lanes"]
const LABELS=["Workshop","Cinema","Metro","Bread & Tea","Arcade"]
var room
var selected=2
var mode="hall"
var stop=0
var traveling=0.

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 return d.size()==3 and Num.integer(d.get("pass"),0,s.day) and Num.integer(d.get("rides"),0,999999) and Num.integer(d.get("last"),-1,6) and ((d.rides>0)==(d.last>=0))

func start(h):
 if h.data.is_empty():h.data.merge({"pass":0,"rides":0,"last":-1})

func mount(h,g):
 room=Hall.new()
 room.start(h,g)
 room.walk_to(2)

func suspend():room.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
func resume():room.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
func release():
 if room:room.release()
 room=null

func back(_h):
 hot.clear()
 if mode=="hall":return false
 if mode!="train":
  mode="hall"
  resume()
 return true

func tick(h,dt):
 if mode=="hall" and room:room.step(h.time,dt)
 if mode=="train":
  traveling=maxf(0.,traveling-dt)
  if traveling==0.:mode="platform"

func input(h,kind,p):
 if mode=="hall" and kind=="down" and p.y<364 and room:
  if p.y<234:
   selected=clampi(int(p.x/200.),0,4)
   room.walk_to(selected)
  else:
   room.pick(p)
   selected=clampi(roundi(room.target.x/3.46)+2,0,4)
  hot=[]
  return
 super.input(h,kind,p)

func available():
 return room and room.point.distance_to(Vector2((selected-2)*3.46,1.58))<.71

func act(h,op,v):
 if op=="walk":
  selected=v
  room.walk_to(v)
 elif op=="enter" and available():
  var key=SHOPS[selected]
  if key in ["line","bakery"]:
   mode=key
   suspend()
  else:h.action.call("city_page",key)
 elif op=="buy" and mode=="bakery":
  var price=[6,10,14][v]
  if not ready(h,5,price) or not h.sim.pay(price):return
  h.sim.advance(5)
  if v!=1:h.s.bread+=1
  if v!=0:h.s.coffee+=1
  h.sim.event("I stopped at Bread & Tea.")
  h.save()
  h.toast("Packed in your bag")
 elif op=="pass" and mode=="line":
  if h.data.pass==h.s.day or not ready(h,0,10) or not h.sim.pay(10):return
  h.data.pass=int(h.s.day)
  h.save()
 elif op=="stop" and mode=="line":stop=v
 elif op=="ride" and mode=="line":
  var fare=0 if h.data.pass==h.s.day else 4
  if not ready(h,12,fare) or not h.sim.pay(fare):return
  h.sim.advance(12)
  h.data.last=stop
  h.data.rides=mini(999999,int(h.data.rides)+1)
  h.sim.event("I rode the Bay Line to "+NAMES[stop]+".")
  h.save()
  mode="train"
  traveling=2.5
 elif op=="exit" and mode=="platform":h.action.call("metro_exit",STOPS[stop])
 elif op=="return":back(h)

func draw(h):
 hot=[]
 h.box(0,0,1000,450,INK)
 if mode=="hall":
  if room:h.ui.draw_texture_rect(room.viewport.get_texture(),Rect2(0,0,1000,364),false)
  for i in 5:button(h,8+150*i,377,143,55,LABELS[i],"walk",i,MINT if i==selected else PAPER)
  if available():button(h,766,377,224,55,"Enter "+LABELS[selected],"enter",null,GOLD,20)
  else:h.text("Tap to walk",878,405,20,MILK,211)
 elif mode=="bakery":
  h.box(15,12,970,423,PAPER,19)
  h.text("Bread & Tea   /   Five minutes to go",500,63,27,INK)
  for i in 3:
   var x=184+316*i
   h.box(x-141,112,282,224,["ffcf98","a8dcc6","f2af96"][i],18)
   h.dot(x,191,63,MILK)
   if i!=1:
    h.oval(x-19,197,53,28,"d98a45")
    for k in 3:h.line(x-48+k*23,181,x-37+k*23,197,"ffd49a",7)
   if i!=0:
    h.dot(x+42,201,23,TEAL)
    h.dot(x+42,201,15,MINT)
    h.box(x-22,179,67,56,TEAL,14)
    h.oval(x+11,181,34,11,"fffde3")
    h.oval(x+11,181,29,8,"7a412b")
   button(h,x-119,266,238,52,["Loaf   $6","Coffee   $10","Both   $14"][i],"buy",i,MILK)
  button(h,307,362,386,52,"Return to the market","return",null,TEAL)
 else:platform(h)

func platform(h):
 var pass_today=h.data.pass==h.s.day
 h.text("BAY LINE",139,48,31,GOLD)
 h.text("12 minutes   /   %d rides"%h.data.rides,446,48,19,MILK)
 if mode=="line" and not pass_today:button(h,730,21,235,52,"Day pass   $10","pass",null,MINT)
 elif pass_today:h.text("Day pass active",850,48,20,MINT)
 h.box(18,94,964,244,"ddece1",19)
 h.line(91,173,909,173,TEAL,12)
 for i in STOPS.size():
  var x=92+136*i
  h.dot(x,173,18,TEAL)
  h.dot(x,173,11,GOLD if i==stop else MILK)
  if mode=="line":button(h,x-64,105,128,46,NAMES[i],"stop",i,GOLD if i==stop else MILK,16)
  else:h.text(NAMES[i],x,131,16,INK,128)
 var pos=92+136*stop-(smoothstep(0.,2.5,traveling)*950. if mode=="train" else 0.)
 h.line(32,303,968,303,INK,8)
 for i in 44:h.line(33+i*21,303,42+i*21,320,TEAL,5)
 for side in [-1,1]:h.dot(pos+side*36,286,16,INK)
 h.box(pos-67,203,134,82,"ea7952",18)
 h.box(pos-64,216,128,41,INK,10)
 for j in 4:h.box(pos-55+j*29,221,23,30,MINT,5)
 h.line(pos-63,270,pos+64,270,MILK,5)
 if mode=="train":
  h.text("Next stop   /   "+NAMES[stop],500,391,23,MILK)
  return
 button(h,34,365,260,58,"Return to shops","return",null,MILK)
 button(h,315,365,651,58,("Exit at " if mode=="platform" else ("Ride to " if pass_today else "$4   /   Ride to "))+NAMES[stop],"exit" if mode=="platform" else "ride",null,GOLD,21)

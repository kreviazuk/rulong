extends RefCounted

# Optional field assignments share the normal job's daily limit and promotion.
const Art=preload("res://scripts/features/lights/family_art.gd")
const JOBS=[0,7,19]
const TITLES=["Sea Salt Bakery","Graduation Studio","Racing Garage"]
const GUIDE=["Remove at the center of the gold zone","Drag the frame over all three graduates and shoot","Fit the gears to their shafts, then test the car"]
const OVEN=[.58,.74,.42]
const SIZES=[12,18,24]
const PAINT=["e89c57","61b098","5896bf"]
var kind=0
var elapsed=0.
var round_index=0
var message=""
var quality=0
var holding=false
var aim=Vector2(247,192)
var focus=Vector2(322,218)
var arr=[0,1,2]
var selected=-1
var pointer=Vector2.ZERO
var wrong=0
var done=false

func start(job):
 kind=JOBS.find(job)
 if kind==2:
  arr.shuffle()
  if arr==[0,1,2]:arr=[2,0,1]

func tick(dt):
 elapsed+=dt
 if kind==1:
  var t=elapsed*(1.+.25*round_index)
  focus=Vector2(324+sin(t)*124,217+sin(t*.71)*41)

func heat():
 return .5-.5*cos(elapsed*(1.7+round_index*.36))

func socket(i):return Vector2(153+i*177,254)
func socket_at(p):
 for i in 3:
  if p.distance_to(socket(i))<=76:return i
 return -1

func swap(i):
 if i<0 or selected==i:
  selected=-1
  return
 var old=arr[i]
 arr[i]=arr[selected]
 arr[selected]=old
 selected=-1
 message="Match the teeth and try the engine"

func input(kind_input,p):
 if done:return
 if kind_input=="cancel":
  holding=false
  selected=-1
  return
 if kind_input=="down" and Rect2(683,319,275,73).has_point(p):
  holding=false
  selected=-1
  match kind:
   0:
    var gap=absf(heat()-OVEN[round_index])
    var n=2 if gap<=.055 else (1 if gap<=.14 else 0)
    message=["Adjust the heat","Soft and fluffy!","Golden and crisp!"][n]
    quality+=n
   1:
    var offset=aim.distance_to(focus)
    if offset>46:
     wrong+=1
     message="Frame all three graduates"
     return
    quality+=2 if offset<22 else 1
    message="Great smiles! Try another angle."
    aim=Vector2(161,219)
    elapsed+=1.23
    tick(0.)
   2:
    if arr!=[0,1,2]:
     wrong+=1
     message="Not meshing. Check the tooth counts."
     return
    quality=6
    done=true
    return
  round_index+=1
  done=round_index>=3
  elapsed=0.
  return
 if kind==1:
  if kind_input=="down":holding=Rect2(35,102,586,245).has_point(p)
  if holding and kind_input in ["move","down"]:
   aim=p.clamp(Vector2(128,162),Vector2(531,290))
  if kind_input=="up":holding=false
 elif kind==2:
  if kind_input=="down":
   var i=socket_at(p)
   if i<0:
    selected=-1
    return
   if selected>=0:
    swap(i)
    return
   pointer=p
   selected=i
  if kind_input=="up" and selected>=0:
   var next=socket_at(p)
   if next!=selected:swap(next)
   elif p.distance_to(socket(selected))<75:pointer=socket(selected)
  if kind_input=="move" and selected>=0:pointer=p.clamp(Vector2(72,157),Vector2(566,342))

func bonus():return maxi(0,quality*2-wrong)

func draw(h,stage=null):
 h.box(18,85,623,344,Art.BLUE,20)
 h.box(655,85,329,344,Art.SHELL,20)
 h.text(TITLES[kind],819,123,25,Art.GREEN)
 h.text(GUIDE[kind],819,172,17,Art.WATER,297)
 var label="Done  %d / 3"%round_index if kind<2 else "Pick two gears to swap"
 h.text(label,819,214,19,Art.WOOD)
 h.text(message if message else "Great work earns up to $12 extra",819,268,17,Art.CORAL,293)
 h.btn(683,319,275,73,["Take out","Shoot","Test drive"][kind],Art.GOLD)
 if stage and stage.host:
  stage.show(h,self)
  match kind:
   0:_thermometer(h,heat())
   1:_frame(h)
   2:_labels(h)
  return
 match kind:
  0:_bakery(h)
  1:_photo(h)
  2:_garage(h)

func _bakery(h):
 h.box(40,105,580,229,"b36445",19)
 h.box(57,117,546,193,"4e3431",14)
 for i in 10:
  var x=113+48*i
  h.box(x,131,28,124,"dc865136",9)
  h.dot(x+6,156+12*sin(elapsed*4+i),2.8,"f6c578")
 h.oval(331,276,193,19,"804534")
 h.oval(331,268,180,18,"dfa468")
 var a=heat()
 var toast="f3d08f" if a<.35 else ("eda648" if a<.79 else "bb6637")
 var s=.78+.29*a
 h.oval(330,230,135*s,54*s,toast)
 for j in 4:
  var x=256+j*47
  h.line(x-11,203,x+8,240,"fff1c7",8)
  h.line(x-8,206,x+10,240,"d28443",4)
 for i in 8:h.dot(250+23*i,188+sin(i*4)*8,2,"ffefce")
 _thermometer(h,a)

func _thermometer(h,a):
 h.box(62,364,530,23,"ffe8b7",10)
 var goal=62+530*OVEN[round_index]
 h.box(goal-73,364,146,23,Art.GOLD,6)
 h.box(goal-27,364,54,23,"6aba91",6)
 h.box(56+530*a,350,13,50,Art.SHELL,6)
 h.text("Low",91,411,15,Art.SHELL)
 h.text("High",557,411,15,Art.SHELL)

func _photo(h):
 h.box(34,100,590,249,"9edbd7",13)
 h.dot(541,151,26,"fff2b5")
 for i in 7:h.oval(94+i*78,275,53,80+i%3*12,"77bc98")
 h.box(35,255,586,89,"65b1ba",9)
 h.box(36,309,583,34,"e8c287",8)
 for i in 3:
  var x=focus.x-58+58*i
  var y=focus.y+46+sin(i+elapsed)*4
  Art.actor(h,x,y,2+round_index*3+i,.91,.5+.4*sin(elapsed*3+i))
  h.poly([Vector2(x-31,y-95),Vector2(x,y-108),Vector2(x+31,y-95),Vector2(x,y-83)],Art.BLUE)
  h.line(x+25,y-95,x+26,y-78,Art.GOLD,2)
 _frame(h)

func _frame(h):
 var ok=aim.distance_to(focus)<=46.
 for dx in [-1,1]:
  for dy in [-1,1]:
   var a=aim+Vector2(98*dx,63*dy)
   h.line(a.x,a.y,a.x-dx*28,a.y,Art.GOLD if ok else Art.SHELL,5)
   h.line(a.x,a.y,a.x,a.y-dy*25,Art.GOLD if ok else Art.SHELL,5)
 h.text("Shoot when the frame turns gold",330,386,20,Art.SHELL)

func _labels(h):
 h.text("Vintage racer   ·   Gearbox",224,127,23,Art.GOLD)
 for i in 3:
  var center=socket(i)
  if i!=selected and (selected<0 or pointer.distance_to(center)>65+arr[selected]*11):
   h.text(SIZES[arr[i]],center.x,center.y,19,Art.BLUE)
  h.text("%d teeth"%SIZES[i],center.x,366,19,Art.GOLD)
 if selected>=0:h.text(SIZES[arr[selected]],pointer.x,pointer.y+4,19,Art.BLUE)

func _garage(h):
 h.text("Vintage racer   ·   Gearbox",329,128,24,Art.GOLD)
 h.box(69,182,523,146,"152f39",17)
 h.box(87,230,481,46,"637781",14)
 for i in 3:
  var center=socket(i)
  h.dot(center.x,center.y,33,"142c35")
  h.dot(center.x,center.y,13,"abaeab")
  if selected!=i:_gear(h,center,arr[i],false)
  h.text("%d teeth"%SIZES[i],center.x,366,19,Art.GOLD)
 if selected>=0:_gear(h,pointer,arr[selected],true)

func _gear(h,p,i,picked):
 var r=40+i*11
 if picked:h.dot(p.x,p.y,r+16,Art.GOLD)
 for n in SIZES[i]:
  var v=Vector2.from_angle(n*TAU/SIZES[i])
  var a=p+v*(r-6)
  var b=p+v*(r+7)
  h.line(a.x,a.y,b.x,b.y,PAINT[i],9)
 h.dot(p.x,p.y,r,PAINT[i])
 h.dot(p.x,p.y,r-9,Art.BLUE)
 h.dot(p.x,p.y,22,Art.SHELL)
 h.text(SIZES[i],p.x,p.y,19,Art.BLUE)

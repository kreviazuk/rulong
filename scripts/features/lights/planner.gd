extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
const Num=Book.Learning
const Pace=Book.Pace
const Years=Book.Years
# Each activity has three independent specialities, one per column.
const TASKS=[
 ["Cook",25,0,46,"cooking"],["Take a nap",40,1,58,""],["Take a bath",20,2,64,""],
 ["Use toilet",10,3,86,""],["Call someone",15,4,36,""],["Read comics",25,5,34,""],
 ["Sketch",30,5,24,"painting"],["Play piano",30,5,23,"music"],["Jog",30,5,21,"sport"],["Program",30,5,18,"coding"]]
const TRAITS=["Quick","Foodie","Chef","Fast sleeper","Sleepyhead","Dreamer","Efficient","Neat","Bubbles","Disciplined","Tidy","Refined","Chatty","Outgoing","Kind","Fast reader","Imaginative","Funny","Sharp","Stylish","Artist","Rhythmic","Cheerful","Music fan","Impatient","Lively","Athletic","Focused","Puzzler","Geek"]
const MOODS=["Hungry","Tired","Uneasy","Urgent","Lonely","Bored","Calm","Relaxed","Glad","Inspired","Excited","Content"]
var editing=false
var running=false
var timer=0.
var pick=0
var priority=false

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=7 or not Num.integer(d.get("day"),1,s.day) or not Num.integer(d.get("granted"),0,d.day):return false
 if not Num.integer(d.get("speed"),1,4) or int(d.speed) not in Pace.SPEEDS:return false
 if not Num.integer(d.get("decay"),0,2) or not Num.integer(d.get("last"),-1,9):return false
 if not d.get("traits") is Array or d.traits.size()>3 or not d.get("queue") is Array or d.queue.size()>6:return false
 var seen=[]
 for n in d.traits:
  if not Num.integer(n,0,29) or int(n) in seen:return false
  seen.append(int(n))
 for n in d.queue:
  if not Num.integer(n,0,9):return false
 return true

static func rested(s):
 var d=Pace.plan(s)
 if d.is_empty() or d.day==s.day:return
 d.day=s.day
 d.queue.clear()
 d.last=-1

func start(h):
 if h.data.is_empty():
  h.data.merge({"speed":1,"decay":1,"traits":[],"queue":[],"day":h.s.day,"granted":0,"last":-1})
  Book.state(h.sim)
  h.save()
 rested(h.s)
 pick=int(h.data.traits[0]) if h.data.traits.size() else 0

static func has(d,id):
 for k in d.traits:
  if int(k)==id:return true
 return false

static func cost(d,i):
 return TASKS[i][1]-int(has(d,i*3))*5

static func wish(d):
 var day=int(d.day)-1
 if d.traits.size() and day%2==0:return int(d.traits[(day/2)%d.traits.size()])/3
 return (day*7+6)%10

static func mood(s,d):
 var low=100
 var index=0
 var total=0
 for i in 6:
  var n=Book.value(s,Book.NEEDS[i])
  total+=n
  if n<low:
   low=n
   index=i
 if low<25:return index
 if d.granted==s.day:return 11
 if int(d.last) in [6,7,9]:return 9
 if int(d.last) in [4,8]:return 10
 return 8 if total>=450 else (7 if total>=370 else 6)

func suggest(h):
 var q=h.data.queue
 q.clear()
 var order=[0,1,2,3,4,5]
 order.sort_custom(func(a,b):return Book.value(h.s,Book.NEEDS[a])<Book.value(h.s,Book.NEEDS[b]))
 for i in order:
  if i==0 and h.s.meals==0:continue
  if Book.value(h.s,Book.NEEDS[i])<60 and q.size()<5:q.append(i)
 var goal=wish(h.data)
 if (goal!=0 or h.s.meals>0) and h.data.granted<h.s.day and not q.has(goal):q.append(goal)
 if q.is_empty():q.append(6+int(h.s.day)%4)
 h.toast("Plan ready based on needs and wishes. Adjust it and start.")
 h.save()

func perform(h):
 var d=h.data
 var i=int(d.queue.front())
 if h.s.time+cost(d,i)>1439:
  running=false
  h.toast("Too late. Sleep and plan tomorrow.")
  return
 if i>=6 and h.s.energy<5:
  running=false
  return h.toast("Low energy. Put a nap first.")
 if i==0:
  if h.s.meals<1:
   running=false
   return h.toast("Cooking needs food. Restock at the market.")
  h.s.meals-=1
 var row=TASKS[i]
 var feeling=mood(h.s,d)
 var expert=has(d,i*3+2)
 var gain=row[3]+15*int(has(d,i*3+1))
 var boost=int(feeling==9 and i in [6,7,9] or feeling==10 and i==8 or feeling==11)
 var key=Book.NEEDS[row[2]]
 var changes={key:gain}
 if expert and row[4]=="":changes.fun=changes.get("fun",0)+16
 d.queue.pop_front()
 h.sim.advance(cost(d,i),-gain if i==1 else (5 if i>=6 else 0))
 Book.benefit(h.sim,changes,row[4],1+int(expert)+boost)
 d.last=i
 var line=row[0]+" done"
 if d.granted!=d.day and i==wish(d):
  d.granted=d.day
  Book.benefit(h.sim,{"fun":20,"social":10})
  line+="  ·  Wish granted! Fun +20, Social +10"
  h.sim.event("Wish granted  ·  "+row[0])
 h.toast(line)
 if d.queue.is_empty():running=false
 h.save()

func tick(h,dt):
 if not running or editing or not h.s.pace:return
 if h.data.queue.is_empty():
  running=false
  return
 timer+=dt*Pace.speed(h.s)
 if timer>=1.8:
  timer=0.
  perform(h)

func input(h,kind,p):
 if kind!="down":return
 var d=h.data
 if Rect2(15,12,163,51).has_point(p):
  editing=not editing
  running=false
  return
 if editing:
  for i in 30:
   if not Rect2(15+i%6*163,78+i/6*57,152,48).has_point(p):continue
   pick=i
   if has(d,i):
    for j in d.traits.size():
     if int(d.traits[j])==i:
      d.traits.remove_at(j)
      break
   elif d.traits.size()<3:d.traits.append(i)
   else:h.toast("Three traits picked. Tap one to remove it.")
   h.save()
  return
 for i in 4:
  if Rect2(190+i*79,12,72,51).has_point(p):
   h.s.pace=i!=0
   if i:d.speed=Pace.SPEEDS[i]
   h.save()
   return
 if Rect2(516,12,215,51).has_point(p):
  d.decay=Pace.DECAY[(Pace.DECAY.find(int(d.decay))+1)%3]
  h.save()
 if Rect2(743,12,241,51).has_point(p):
  Years.switch_rate(h.sim)
  h.save()
 for i in 10:
  if Rect2(16+i%5*117,235+i/5*66,108,57).has_point(p):
   if d.queue.size()==6:return h.toast("Six tasks max. Tap a task to cancel.")
   if priority:
    d.queue.push_front(i)
    priority=false
    timer=0.
   else:d.queue.append(i)
   h.save()
 for i in d.queue.size():
  if Rect2(623+i%2*177,150+i/2*66,165,56).has_point(p):
   d.queue.remove_at(i)
   if i==0:timer=0.
   if d.queue.is_empty():running=false
   h.save()
   return
 if Rect2(16,378,176,55).has_point(p):priority=not priority
 if Rect2(202,378,218,55).has_point(p):
  running=false
  timer=0.
  suggest(h)
 if Rect2(432,378,155,55).has_point(p):
  d.queue.clear()
  running=false
  timer=0.
  h.save()
 if Rect2(623,371,342,56).has_point(p):
  if d.queue.is_empty():return h.toast("Add tasks from the left or try Auto")
  if not h.s.pace:return h.toast("Time paused. Pick a speed first.")
  running=not running

func draw(h):
 var d=h.data
 h.box(0,0,1000,450,"f6ead5")
 h.btn(15,12,163,51,"Done" if editing else "Traits  ·  %d / 3"%d.traits.size(),"266d67","ffffff")
 if editing:
  h.text("Pick three traits    /    Tap to change them anytime",578,37,20)
  for i in 30:
   var on=has(d,i)
   var x=15+i%6*163
   var y=78+i/6*57
   h.btn(x,y,152,48,TRAITS[i],"ffcd64" if on else "fffdf8")
   h.dot(x+17,y+24,5,["d87949","5caba3","9774a9"][i%3])
  h.box(16,372,967,61,"255369",16)
  var task=TASKS[pick/3]
  var effect=["Save 5 min",Book.LABELS[task[2]]+" +15","Gain 1 extra skill point" if task[4]!="" else "Restore 16 extra fun"][pick%3]
  h.text(TRAITS[pick]+"    /    "+task[0]+" · "+effect,500,402,20,"fff2cd")
  return
 for i in 4:
  var selected=(h.s.pace and Pace.speed(h.s)==Pace.SPEEDS[i]) or (not h.s.pace and not i)
  h.btn(190+i*79,12,72,51,["Pause","1×","2×","4×"][i],"ffcc65" if selected else "fffdf8")
 h.btn(516,12,215,51,"Needs  ·  "+["Hold","Normal","Half"][d.decay],"c3e7d5")
 h.btn(743,12,241,51,"Aging  ·  "+Years.NAMES[Years.choice(h.s)],"f9c3ab")
 h.box(16,78,570,141,"214b58",20)
 h.dot(80,144,46,"ffdf95")
 h.face(0,80,144,91)
 h.text(Book.name_of(h.s)+"  ·  "+MOODS[mood(h.s,d)],245,116,23,"fff9dd",210)
 h.text("Today's wish granted" if d.granted==d.day else "Wish  ·  "+TASKS[wish(d)][0],245,163,17,"ffd583",213)
 for i in 6:
  var val=Book.value(h.s,Book.NEEDS[i])
  var y=91+i*22
  h.text(Book.LABELS[i],392,y,15,"f3fae7",69)
  h.box(434,y-4,126,9,"56757b",4)
  if val:h.box(434,y-4,1.26*val,9,"fd9876" if val<25 else "9ee8c8",4)
 for i in 10:
  var x=16+i%5*117
  var y=235+i/5*66
  h.btn(x,y,108,57,"","ffda88" if d.granted!=d.day and i==wish(d) else "fffdf9")
  h.text("Cook · 1 food" if i==0 else TASKS[i][0],x+54,y+18,18,"183a43",98)
  h.text("%d min"%cost(d,i),x+54,y+41,14,"467674")
 h.btn(16,378,176,55,"Next goes first" if priority else "Add first","ffcb7c" if priority else "f8c4aa")
 h.btn(202,378,218,55,"Auto plan","bde4cf")
 h.btn(432,378,155,55,"Clear","fffdf8")
 h.box(604,78,380,360,"fffdf8",19)
 h.text("Today   ·   Tap to cancel",794,109,21)
 for i in 6:
  var x=623+i%2*177
  var y=150+i/2*66
  var full=i<d.queue.size()
  h.box(x,y,165,56,("ffda87" if i==0 else "c9e7db") if full else "f4ecdf",13)
  h.text(str(i+1)+("    "+TASKS[d.queue[i]][0] if full else ""),x+82,y+27,18,"264951" if full else "ac9c7a",152)
 h.box(625,350,336,8,"ebdfd0",4)
 h.box(625,350,336*timer/1.8,8,"e07945",4)
 h.btn(623,371,342,56,("Pause tasks" if running else "Start")+"  ·  Pauses when you leave","277469","fffdf5")

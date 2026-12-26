extends RefCounted
# The directory and the walkers consult one timetable. Buildings keep their
# service counters open independently of these personal visits.
var ruby=preload("res://scripts/features/ruby.gd").new()
var playhouse=preload("res://scripts/features/playhouse.gd").new()
var neighbors=preload("res://scripts/features/neighbors.gd").new()
var last=""
var nearby=false
var practice=false
const SPOTS=[-1.42,2.85,-2.95,1.38,-.82,.82]

func register(v):
 v.people=self
 v.install(ruby)
 v.install(playhouse)
 v.install(neighbors)
 v.occurred.connect(observe)
func observe(g,_place,event,_data):
 if event in ["clock_changed","day_started","home_purchased","lease_signed"]:sync(g)
func place(g,n):
 if n==16:return ruby.book.place(g.sim,ruby.book.ROOMS[ruby.book.period(g.sim)]) if g.sim.has_child() else ""
 return neighbors.place(g,n)
func at_location(g,n):return g.room>=0 and place(g,n)==g.venues.key_at(g.room)
func locals(g):
 var list=[]
 for n in range(1,21):
  if at_location(g,n):list.append(n)
 return list
func sync(g):
 var slot=ruby.book.period(g.sim)
 var family=g.sim.has_child()
 var stamp="%d/%d/%d/%d"%[g.s.day,slot,int(g.sim.housed()),int(family)]
 if last==stamp:return
 var first=last==""
 last=stamp
 if g.venues.coast!=null:
  if first:g.venues.emit_event(g,"household_changed",{"parent":family})
  return
 # A new game may finish choosing a household after the street is built.
 var has_ruby=not g.visitors.is_empty() and g.visitors[0].id==16
 if has_ruby!=family:
  if family:g.visitors.push_front(g.person(16,g.world))
  else:
   var child=g.visitors.pop_front()
   child.node.visible=false
   child.node.queue_free()
 if first or has_ruby!=family:g.venues.emit_event(g,"household_changed",{"parent":family})
 var used={}
 for a in g.residents+g.visitors:
  var target=g.Life.KEY.find(place(g,a.id))
  if target<0:continue
  var i=int(used.get(target,0))
  used[target]=i+1
  # Leave the doorway, lamp, bench, and the route into each shop clear.
  a.base=g.placements[target]+Vector2(SPOTS[i%SPOTS.size()],3.58+(i%3)*.47)
  a.side=-1. if SPOTS[i%SPOTS.size()]<0 else 1.
  a.destination=target
  a.trail=PackedVector2Array()
  var old=g.two(a.node.position)
  if first or g.room>=0 or (old.distance_to(g.pos)>17 and a.base.distance_to(g.pos)>17):
   a.node.position=g.at(a.base)
  else:
   var src=g.cell_at(old)
   var end=g.cell_at(a.base)
   if src!=null and end!=null:a.trail=g.grid.get_point_path(src,end)
func walk(g,a,old,dt):
 if not a.has("trail"):return old
 if not a.trail.is_empty():
  var dest=a.trail[0]
  var step=old.move_toward(dest,dt*(1.8+.16*(a.id%4)))
  if step.is_equal_approx(dest):a.trail.remove_at(0)
  return step
 var phase=fposmod(g.time+a.id*3.72,21.)
 var next=a.base
 next.x-=clampf((5-abs(phase-5))*.17,0.,.48)*a.side
 if old.distance_to(g.pos)<2.75:
  a.aim=atan2(g.pos.x-old.x,g.pos.y-old.y)
  if old.distance_to(a.base)<1.1:return old
 elif phase>=10:a.aim=.13
 return old.move_toward(next,dt*1.4)

func select(g,n):
 if n<1 or n>20 or (n==16 and not g.sim.has_child()):return
 if g.page=="friends" and practice:
  var deck=n-1 if n<=15 else [15,14,5,11,13][n-16]
  g.begin_exchange("practice",deck,int(g.s.count.get(str(deck),0))%g.sim.talks[deck].size(),"friends",n)
 elif n==16:ruby.open(g)
 else:neighbors.profile(g,n)
func show(g,here=false):
 nearby=here
 practice=false
 g.returned_from=g.page
 g.display("friends")
func directory(g):
 var local=locals(g)
 var index=ruby.book.period(g.sim)
 var title="Friends Here" if nearby else "Town Friends"
 g.panel(864,464,title,"chat")
 var all=range(1,g.Life.PEOPLE.size())
 if not g.sim.has_child():all.erase(16)
 var known=g.s.met.size()-int(not g.sim.has_child() and g.s.met.has("16"))
 g.txt(g.sim.time_label()+"   "+ruby.book.LABELS[index]+"     Met  %d / %d"%[known,all.size()],430,34,16,g.TEAL,2,217)
 if g.room>=0:
  g.button(449,12,168,46,"All" if nearby else "Nearby "+str(local.size()),"friends_area",g.PAPER,"compass",16)
 g.button(630,12,151,46,"Schedule" if practice else "Quick Chat","friends_mode",g.MINT,"book",16)
 var list=local if nearby else all
 for i in list.size():
  var n=list[i]
  var x=18+(i%5)*167
  var y=68+(i/5)*86
  var is_ruby=n==16
  var memory=not ruby.book.memories(g.sim).is_empty() if is_ruby else neighbors.has_memory(g,n)
  var slot=g.Life.KEY.find(place(g,n))
  var line=["Morning Prep","After School","Evening"][index] if is_ruby else neighbors.activity(g,n)
  var bg=Color("ffdfbc") if is_ruby else (g.MINT if memory else g.PAPER)
  g.button(x,y,158,78,"","friend:"+str(n),bg)
  g.txt(g.Life.PEOPLE[n],x+12,y+17,17,g.INK,0,90)
  g.txt("+"+str(g.sim.greet(n)),x+145,y+17,14,g.TEAL,2,47)
  if memory:g.ui.draw_circle(g.origin+Vector2(x+100,y+17),4.5,g.CORAL)
  g.txt(g.Life.ZH[slot],x+12,y+41,15,g.TEAL,0,132)
  g.txt(line,x+12,y+62,14,g.SLATE,0,132)
 if nearby:
  g.txt("No one's here. Check where your friends are." if list.is_empty() else "Tap a friend above to chat.",432,275,21,g.TEAL,1)
 var note="Pick a friend to practice a conversation." if practice else "Tap a name for plans and interests. A red dot marks a memory from yesterday."
 g.txt(note,432,435,16,g.SLATE,1,790)
func site_buttons(g):
 var n=locals(g).size()
 if n>0:g.button(g.margin,21,211,49,"Friends Here   "+str(n),"friends_here",g.PAPER,"chat",17)
 if not g.sim.has_child():return
 if g.room in [1,3,6]:g.button(g.margin,81,211,49,"Ruby's Day","ruby",Color("ffdeac"),"ruby",17)
 if g.room in [1,3,6,13]:
  g.button(g.margin,81 if g.room==13 else 141,211,49,"Family Playhouse","playhouse",g.GOLD,"play_meadow",17)

extends RefCounted
var live=preload("res://scripts/features/festival/tide_world.gd").new()

func mount(_h,g):
 live.mount(g)

func release():
 live.release()

const Art=preload("res://scripts/features/festival/tide_art.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const NAMES=["Clam","Hermit Crab","Red Sea Star","Clownfish","Blue Tang","Anglerfish","Pearl Oyster","Golden Seahorse"]
const TIPS=["Two breathing holes in the sand","Moves into empty shells","Uses tube feet to crawl on sand","Hides among sea anemones","Nibbles algae near coral","Carries a light on its head","Hides a pearl in its soft mantle","Grips sea grass with its tail"]
const THEMES=["Coral Reef","Kelp Forest","Blue Moon Bay"]
var mode="shore"
var home_view=false
var spots=[]
var selected=-1
var turns=8
var score=0
var streak=0
var phase=0.
var feedback=""
var timer=0.
var aimed=0
var dragging=false
var decor=Vector2.ZERO
var bite=-10.
var shine=-10.

static func valid(d):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6 or not d.get("counts") is Array or d.counts.size()!=8:return false
 var catches=0
 for n in d.counts:
  if not Num.integer(n,0,999999):return false
  catches+=int(n)
 if not Num.integer(d.get("food"),0,99) or not Num.integer(d.get("meals"),0,999999):return false
 if d.meals+d.food>catches:return false
 return Num.integer(d.get("theme"),0,2) and Num.integer(d.get("x"),95,665) and Num.integer(d.get("y"),244,355)

func start(h):
 if h.data.is_empty():h.data={"counts":[0,0,0,0,0,0,0,0],"food":0,"meals":0,"theme":0,"x":420,"y":296}
 decor=Vector2(h.data.x,h.data.y)
 var ids=[0,1,2,3,4,5,6,7,0,1,2,3,4,0,1,2,3,4]
 ids.shuffle()
 for i in ids.size():
  var p=Vector2(79+i%6*117,133+i/6*106)+Vector2(randf_range(-9,9),randf_range(-8,8))
  spots.append({"id":ids[i],"pos":p,"open":false})
 show("Tap a rock or pool. Scoop when the float reaches gold.")

func show(note):
 feedback=note
 timer=3.4

func sweet():
 return .195 if aimed<5 else .118

func pointer():
 return .5+.46*sin(phase)

func tick(_h,dt):
 timer=maxf(0.,timer-dt)
 if mode=="shore" and selected!=-1:
  phase+=dt*(3.5 if aimed<5 else 4.5)

func scoop(h):
 var delta=absf(pointer()-.5)
 var i=aimed
 spots[selected].open=true
 turns-=1
 if delta<=sweet():
  streak+=1
  var perfect=delta<.052
  var won=(180 if i>=5 else 80)+20*streak+(65 if perfect else 0)
  score+=won
  var counts=h.data.counts
  var first=counts[i]==0
  counts[i]=mini(int(counts[i])+1,999999)
  h.data.food=mini(99,mini(counts.reduce(func(a,b):return a+int(b),0)-int(h.data.meals),int(h.data.food)+1))
  show(("Perfect! " if perfect else "")+NAMES[i]+("  New arrival" if first else "  Streak %d"%streak)+"  +%d"%won)
  h.save()
 else:
  streak=0
  show("Got away! Wait for the gold zone next time.")
 selected=-1
 if turns==0:h.finish(score,"Tide's in! Your new friends are safe in your aquarium.")

func discovered(d):
 return d.counts.filter(func(n):return n>0).size()

func input(h,kind,p):
 if mode=="tank":
  tank_input(h,kind,p)
  return
 if kind!="down":return
 if Rect2(765,30,210,57).has_point(p):
  mode="tank"
  timer=0.
 elif selected>=0:
  if Rect2(762,307,215,78).has_point(p):scoop(h)
  elif Rect2(764,388,211,52).has_point(p):selected=-1
 else:
  for i in spots.size():
   if spots[i].open or spots[i].pos.distance_to(p)>49:continue
   selected=i
   aimed=spots[i].id
   phase=-PI*.5
   timer=0.
   return

func tank_input(h,kind,p):
 var d=h.data
 if dragging:
  if kind=="move" or kind=="up":
   decor=p.clamp(Vector2(95,244),Vector2(665,355)).round()
  if kind=="up":
   d.x=int(decor.x)
   d.y=int(decor.y)
   h.save()
  if kind in ["cancel","up"]:
   dragging=false
   decor=Vector2(d.x,d.y)
  return
 if kind!="down":return
 if Rect2(766,368,210,58).has_point(p):
  mode="shore"
  timer=0.
 elif Rect2(767,277,210,63).has_point(p):
  if d.food==0:show("Catch creatures at low tide to earn fish food")
  elif h.time-bite>1.25 and d.meals<999999:
   d.food-=1
   d.meals+=1
   bite=h.time
   if int(d.meals)%3==0:
    shine=h.time
    show("A pair of your friends hatched a golden baby!" if d.counts.max()>1 else "Catch a matching friend to hatch a golden baby")
   h.save()
 elif Rect2(768,198,208,57).has_point(p):
  d.theme=(int(d.theme)+1)%3
  h.save()
 elif p.distance_to(decor)<48:dragging=true
 else:
  for i in NAMES.size():
   if d.counts[i]>0 and Art.at(h,i,bite).distance_to(p)<38:
    show("%s × %d  ·  %s"%[NAMES[i],d.counts[i],TIPS[i]])
    return

func draw(h):
 var d=h.data
 if mode=="tank":
  if live.host:live.render(h,self)
  else:Art.tank(h,d,decor,bite,shine)
  h.text("My aquarium",871,50,25,"fff5d9")
  h.text("Collected   %d / 8"%discovered(d),871,91,19,"85e4d6")
  h.text("Find a pair and feed them three times",871,136,16,"ddf7f1",225)
  h.text("Hatch a golden baby",871,162,16,"ffdc82")
  h.btn(768,198,208,57,"Scene  ·  "+THEMES[d.theme],"d3f4eb")
  h.btn(767,277,210,63,"Feed  × %d"%d.food)
  h.btn(766,368,210,58,"Collection" if home_view else "Beach","fff6df")
  h.text(feedback if timer>0 else "Drag the shipwreck   ·   Tap a pet for facts   ·   Fed %d times"%d.meals,373,416,18,"fffcdf",690)
  return
 if live.host:live.render(h,self)
 else:Art.beach(h,spots,selected)
 h.box(16,15,331,49,"143d50e6",21)
 h.text("%d left    ·    %d pts    ·    Streak %d"%[turns,score,streak],181,39,18,"fff6e0")
 h.btn(765,30,210,57,"Aquarium  %d/8"%discovered(d),"bbf2dd")
 if selected<0:
  h.text("White Beach  ·  Low tide",870,141,23,"fff1bc",232)
  h.text("Lift rocks to find shells",870,201,18,"fff5d7")
  h.text("Scoop fish from tide pools",870,234,18,"fff5d7")
  h.text("Gold glints mark rare finds",870,278,18,"ffdb75")
  h.text("Each catch earns fish food",870,351,17,"c4f1ea")
  h.text("Feed friends at the aquarium",870,382,17,"c4f1ea")
 else:
  Art.animal(h,aimed,869,151,1.13,1,false)
  h.text(NAMES[aimed],870,211,21,"fff4cb")
  h.box(761,250,217,27,"092839",12)
  h.box(870-sweet()*210,250,sweet()*420,27,"f5b940",6)
  h.line(870,251,870,276,"fff0b1",4)
  h.dot(765+210*pointer(),264,11,"fff7ee")
  h.btn(762,307,215,78,"Scoop!","ffcd65","193747",24)
  h.btn(764,388,211,51,"Switch","2e6873","fffdf7")
 h.box(53,397,625,44,"17404de0",19)
 h.text(feedback if timer>0 else ("Tap Scoop when the white dot reaches gold" if selected>=0 else "Tap a rock or pool to see who's hiding"),366,419,18,"fffbe5")

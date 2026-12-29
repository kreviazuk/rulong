extends RefCounted

const Daily=preload("res://scripts/features/daily_book.gd")
const Learn=preload("res://scripts/features/learning_book.gd")
const Path=preload("res://scripts/features/life_path.gd")
const UI=preload("res://scripts/features/pastimes_ui.gd")
const Walk=preload("res://scripts/features/pastimes_walk.gd")
const KEY="pastimes"
const PAGE="screen/pastimes"
const BEACH_ACTION="Fishing & Snorkeling"
const C=PAGE+"/"
const FISH=["Sardine","Sea Bream","Sea Bass","Tuna"]
const CROPS=["Radish","Tomato","Pumpkin"]
const DOGS=["Chestnut","Cream"]
const LINES=[
 ["I think I've got a bite!","Think · i've · bite"],
 ["Let's water the seedlings.","Water · seedlings"],
 ["We can sing by the sea.","Sing · by · sea"],
 ["My dog loves a long walk.","Dog · loves · walk"]]
const KEYS=["fish","garden","song","pet"]
const VERSES=[
 ["We","can","sing","by","the","sea."],
 ["Sing","it","loud","and","join","me!"],
 ["Find","your","voice","in","the","breeze."]]
const TRANSLATIONS=["Sing · by · sea","Sing out loud with me!","Find your voice in the breeze."]
const BEAT=.70
const DISTANCE=50
var walk=Walk.new()
var stage=preload("res://scripts/features/pastimes_stage.gd").new()
var mode="hub"
var outside=false
var note=""
var timer=0.
var bite=0.
var fishing=false
var last=-1
var singing=false
var verse=0
var hits=[]
var beat_presses={}
var beat_feedback=""
var feedback_until=0.
var plot=0
var dog=0

var sports

func install_sports(g):
 if is_instance_valid(sports):return
 sports=preload("res://scripts/features/bay33/watersports/rental.gd").new()
 sports.install(g)

func register(v):
 v.pastimes=self
 v.add_screen(KEY,draw,close,command)

static func read(s):
 return s.extensions.get(KEY,{})

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var r=ext[KEY]
 if not r is Dictionary or not Path.is_solo(s):return false
 for k in ["casts","landed","harvests","rounds","best","fish","plots","dog"]:
  if not r.has(k):continue
  if k in ["plots","dog","fish"]:
   if not r[k] is Dictionary:return false
  elif not Learn.integer(r[k],0,6 if k=="best" else 1440*s.day):return false
 var n=r.get("landed",0)
 if n>r.get("casts",0) or (r.get("best",0)>0 and not r.get("rounds",0)):return false
 var fish=r.get("fish",{})
 if fish.size()>n or (n>0 and fish.is_empty()):return false
 for k in fish:
  if k not in ["0","1","2","3"] or not Learn.integer(fish[k],10,130):return false
 var beds=r.get("plots",{})
 for k in beds:
  var b=beds[k]
  if k not in ["0","1","2"] or not b is Dictionary or not Learn.integer(b.get("crop"),0,2):return false
  if not Learn.integer(b.get("day"),1,s.day) or not Learn.integer(b.get("water"),0,s.day):return false
  if not Learn.integer(b.get("count"),0,b.crop+1) or (b.water==0)!=(b.count==0):return false
  if b.water>0 and b.water<b.day+b.count-1:return false
 if not r.has("dog"):return true
 var p=r.dog
 if not Learn.integer(p.get("id"),0,1) or not Learn.integer(p.get("day"),1,s.day):return false
 if not Learn.integer(p.get("bond"),0,100) or not p.get("follow") is bool:return false
 for k in ["feed","pat","walk","log"]:
  if not Learn.integer(p.get(k),0,s.day) or (p[k]>0 and p[k]<p.day):return false
 var d=p.get("meters")
 if not (d is float or d is int) or not is_finite(d) or d<0 or d>DISTANCE:return false
 return p.log>=p.walk and (d==DISTANCE)==(p.walk==p.log and p.log>0)

func near(c):
 if not c.active or c.mode!="walk" or not is_instance_valid(c.stage):return ""
 if c.point.distance_squared_to(c.stage.district.BEACH)<12.25:return BEACH_ACTION
 if c.point.distance_squared_to(c.guide.goal(c.stage.district,c.guide.PARK))<9.:return "Tend garden"
 return ""

func open(g):
 if not g.sim.is_solo():return
 outside=false
 show(g,"hub")

func at_spot(g):
 var c=g.venues.coast
 if not g.sim.is_solo() or g.page!=c.PAGE or near(c)=="" or c.guide.destination>=0:return
 outside=true
 c.next_point=null
 show(g,"fish" if near(c)==BEACH_ACTION else "garden")

func show(g,next):
 stage.release()
 mode=next
 note=""
 fishing=false
 singing=false
 last=-1
 hits=[]
 plot=0
 timer=0.
 g.display(PAGE)

func close(g):
 stage.release()
 if mode!="hub" and not outside:show(g,"hub")
 elif outside:g.venues.coast.show(g,"walk")
 else:g.venues.daily.resume(g)

func location(g,activity):
 var c=g.venues.coast
 if not c.active or c.mode!="walk" or g.room>=0:return false
 return near(c)==(BEACH_ACTION if activity=="fish" else "Tend garden")

func available(g,minutes):
 if g.s.time+minutes>1439:
  g.notice("Nearly midnight. Continue tomorrow.")
  return false
 return true

func finish(g,minutes,benefit,skill="",points=1):
 g.sim.advance(minutes)
 Daily.benefit(g.sim,benefit,skill,points)
 var i=KEYS.find(mode)
 var line=LINES[i]
 if mode=="song":
  if hits.size()<3:
   g.sim.save()
   return
  Learn.lock_in(g.sim,"verse-"+str(verse)," ".join(VERSES[verse]),TRANSLATIONS[verse])
 else:Learn.lock_in(g.sim,"pastime-"+mode,line[0],line[1])
 g.sim.save()

func command(g,op):
 if g.page!=PAGE or not g.sim.is_solo():return
 if op=="back":
  close(g)
  return
 if g.experiences.outdoor.fishing(g,op):return
 if is_instance_valid(sports) and op==sports.RENT:
  sports.open(g)
  return
 if op in ["tide","dive","go"]:stage.release()
 if op=="tide":
  g.venues.festival.from_beach(g)
  return
 if op=="dive":
  g.venues.dive.open(g)
  return
 if mode=="hub":
  if op in KEYS:show(g,op)
  return
 if op=="listen" and not fishing and not singing:
  g.speak(" ".join(VERSES[verse]) if mode=="song" else LINES[KEYS.find(mode)][0])
  return
 if mode in ["fish","garden"] and not location(g,mode):
  if op=="go":
   var c=g.venues.coast
   if c.active and c.mode=="walk":
    c.guide.start(g,c,c.guide.BEACH if mode=="fish" else c.guide.PARK)
   else:g.notice("Head outside to start your route.")
  return
 match mode:
  "fish":
   if op=="cast" and not fishing and available(g,10):
    last=-1
    note=""
    bite=randf_range(1.45,3.55)
    timer=0.
    fishing=true
   elif op=="pull" and fishing:reel(g)
  "garden":garden(g,op)
  "song":
   if not singing and op=="verse":
    verse=(verse+1)%VERSES.size()
    hits=[]
    note=""
   elif not singing and op=="sing" and available(g,8):
    timer=0.
    hits=[]
    note=""
    beat_presses.clear()
    feedback_until=0.
    singing=true
   elif singing and op=="beat":_tap_beat()
  "pet":pet(g,op)

# A word has one attempt. Ignore duplicate delivery from the same gesture,
# but repeated presses within one beat cancel it instead of fishing for a hit.
func _tap_beat():
 var i=roundi(timer/BEAT)-2
 if i<0 or i>=6:return
 var error=timer-(i+2)*BEAT
 if beat_presses.has(i):
  if timer-beat_presses[i]<.10:return
  hits.erase(i)
  beat_feedback="repeat"
 else:
  beat_presses[i]=timer
  if absf(error)<.23:
   hits.append(i)
   beat_feedback="clean" if absf(error)<.08 else "good"
  else:beat_feedback="early" if error<0. else "late"
 feedback_until=timer+.39

func tick(g,dt):
 if not g.sim.is_solo():return
 var c=g.venues.coast
 if g.page==c.PAGE and c.mode=="walk" and is_instance_valid(c.stage):
  var p=read(g.s).get("dog",{})
  var step=walk.update(c,p,dt)
  if step>0:log_steps(g,p,step)
 elif g.page==c.PAGE and c.mode=="home":
  walk.indoors(c.home,read(g.s).get("dog",{}),dt)
 elif g.page==PAGE:
  timer+=dt
  if fishing and timer>bite+.84:reel(g)
  if singing and timer>BEAT*7+.30:
   singing=false
   var r=g.sim.extension_state(KEY)
   r.rounds=r.get("rounds",0)+1
   r.best=maxi(r.get("best",0),hits.size())
   var points=2 if hits.size()==6 else (1 if hits.size()>=3 else 0)
   note="On beat %d / 6    ·    "%hits.size()+("Music practice +%d"%points if points else "Try again. Follow the gold dot as you sing.")
   if points:g.sim.event("I sang along to the beat.")
   finish(g,8,{"fun":5+hits.size()*2 if points else 0},"music" if points else "",maxi(1,points))

func reel(g):
 fishing=false
 var r=g.sim.extension_state(KEY)
 r.casts=r.get("casts",0)+1
 var early=timer<bite
 if early or timer>bite+.84:
  note="Too soon! Wait for the float to sink." if early else "It got away! Reel in sooner next time."
  finish(g,10,{"fun":2})
  return
 var delay=timer-bite
 last=3 if delay<.29 else (2 if delay<.50 else randi_range(0,1))
 var length=randi_range(11+last*15,28+last*26)
 var fish=r.get_or_add("fish",{})
 var id=str(last)
 var record=length>fish.get(id,0)
 fish[id]=maxi(length,fish.get(id,0))
 r.landed=r.get("landed",0)+1
 g.s.meals+=1
 note=("%s  %d cm    ·    Food +1"%[FISH[last],length])+("    ·    New record" if record else "")
 g.sim.event("I caught a fish at White Sand Beach.")
 finish(g,10,{"fun":14},"sport")

func garden(g,op):
 if op in ["bed:0","bed:1","bed:2"]:
  plot=int(op.right(1))
  note=""
  return
 var id=str(plot)
 var b=read(g.s).get("plots",{}).get(id)
 if b==null:
  if op not in ["seed:0","seed:1","seed:2"] or not available(g,5):return
  var crop=int(op.right(1))
  var beds=g.sim.extension_state(KEY).get_or_add("plots",{})
  beds[id]={"crop":crop,"day":g.s.day,"water":0,"count":0}
  note=CROPS[crop]+" planted. Remember to water it."
  g.sim.event("I planted seeds in Maple Park.")
  finish(g,5,{"fun":5})
 elif op=="water" and b.count<=b.crop and b.water<g.s.day and available(g,5):
  b.water=g.s.day
  b.count+=1
  note="Watered! Check its growth tomorrow."
  g.sim.event("I watered my vegetable patch.")
  finish(g,5,{"fun":4})
 elif op=="pick" and b.count>b.crop and g.s.day>b.water and available(g,5):
  var r=read(g.s)
  r.harvests=r.get("harvests",0)+1
  r.plots.erase(id)
  g.s.meals+=int(b.crop)+1
  note="Harvested %s    ·    Food +%d"%[CROPS[b.crop],b.crop+1]
  g.sim.event("I picked fresh vegetables for dinner.")
  finish(g,5,{"fun":10},"sport")

func pet(g,op):
 var p=read(g.s).get("dog")
 if p==null:
  if op=="switch":dog=1-dog
  elif op=="adopt" and available(g,5):
   g.sim.extension_state(KEY).dog={"id":dog,"day":g.s.day,"follow":true,"feed":0,"pat":0,"walk":0,"log":0,"meters":0.,"bond":1}
   note=DOGS[dog]+" joined your family. Take a walk!"
   g.sim.event("I adopted a puppy.")
   finish(g,5,{"social":12,"fun":8})
 elif op=="follow":
  p.follow=not p.follow
  note="Your dog will join your next walk." if p.follow else "Your dog will rest at home."
  g.sim.save()
 elif op in ["feed","pat"] and p[op]!=g.s.day and available(g,5):
  p[op]=g.s.day
  p.bond=mini(p.bond+2,100)
  note=DOGS[p.id]+(" is full and wagging happily!" if op=="feed" else " nuzzled you!")
  g.sim.event("I fed my puppy." if op=="feed" else "I petted my puppy.")
  finish(g,5,{"social":8,"fun":6})

func log_steps(g,p,step):
 if p.walk==g.s.day:return
 if p.log!=g.s.day:
  p.log=g.s.day
  p.meters=0.
 p.meters=minf(DISTANCE,p.meters+step)
 g.sim.dirty=true
 if p.meters<DISTANCE:return
 p.walk=g.s.day
 p.bond=mini(p.bond+4,100)
 Daily.benefit(g.sim,{"social":12,"fun":8},"sport")
 g.sim.event("I took my dog for a walk.")
 g.sim.save()
 g.notice("Walked 50 m! Dog bond +4")

func draw(g):
 UI.draw(g,self)
 if is_instance_valid(sports):sports.button(g)

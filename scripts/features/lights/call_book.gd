extends RefCounted

const V=preload("res://scripts/features/lights/visit_book.gd")
const P=preload("res://scripts/features/lights/build_plan.gd")
const KEY="calls"
const MINUTES=[15,25,20]
const FIXTURE=[16,17,11,31,15]
const HOBBY=["Mystery club","Kitchen garden","Racing night","Baking day","Tide pool"]
const KEEPSAKE=["Pressed bookmark","Mint cutting","Toy roadster","Maple tart","Shell mobile"]
const HINT=["Who stole the lighthouse key?","What would you grow here?","Last lap! What's our move?","What's going in the oven?","What do the waves remind you of?"]
# Each pair offers a skill lesson or a more personal moment.
const LESSON=[
 [["Draw the culprit","painting","That's the keeper's coat! Look in the pocket."],["Invent an alibi","","I hid the key. I just wanted a longer story."]],
 [["Dig a herb bed","sport","The mint will spread all the way to the steps."],["Trade cuttings","","My gran grew this mint in a chipped teapot."]],
 [["Tune the engine","coding","That tweak shaved a second off my best lap!"],["Share the wheel","","We crossed the line together. Keep the trophy."]],
 [["Fold the pastry","cooking","Cold butter makes those little layers puff."],["Split a tart","","The corner with the most maple is yours."]],
 [["Play a sea shanty","music","The gulls joined in for the last verse!"],["Tell a sea story","","I used to count the boats until Dad came home."]]]
const TEA=[["Make toast","cooking","A pinch of salt makes the jam taste sweeter."],["Pour two cups","","I needed a quiet minute with a friend."]]
const ENDING=[["Sketch the day","painting","Put our names on it and I'll keep it forever."],["Write a wish","","Let's open this together next year."]]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()==1:return V.Num.integer(d.get("album"),0,(1<<V.IDS.size())-1)
 if d.size()!=6 or not d.get("hosting") is bool or not V.D._adult(d.get("who")):return false
 if not V.Num.integer(d.get("day"),1,s.day) or not V.Num.integer(d.get("until"),1,1439):return false
 if not V.Num.integer(d.get("bits"),0,7) or int(d.bits) in [4,5,6]:return false
 return V.Num.integer(d.get("album"),0,(1<<V.IDS.size())-1)

static func begin(sim,who,hosting=false):
 var s=sim.s
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 var end=mini(1439,ceili(s.time)+120)
 if hosting:
  end=s.extensions.lights.build.until if V.N.villa_visitor(s)>0 else V.N.data(s).until
 d.merge({"who":int(who),"day":int(s.day),"hosting":hosting,"until":int(end),"bits":0,"album":d.get("album",0)},true)
 sim.dirty=true

static func active(s):
 var guest=V.visitor(s)
 if guest>0:return guest
 var d=read(s)
 if d.get("day",0)!=s.day or d.hosting or s.time>=d.until:return -1
 if V._out(s,d.who) or V.N.family(s).get("who")==d.who:return -1
 return int(d.who)

static func pending(s):
 var d=read(s)
 if d.get("day",0)==s.day and not d.hosting and d.bits in [1,2,3] and active(s)>0:
  return "Finish your visit or tap Step inside, then Leave."
 return ""

static func leave_now(sim):
 var d=read(sim.s)
 if d.get("day",0)!=sim.s.day or d.hosting or active(sim.s)<1:return false
 d.until=maxi(1,floori(sim.s.time))
 V._record(sim,d.who,"Head home","Thanks for having me over.")
 sim.save()
 return true

static func blocked(s,d,i):
 if not d.has("day") or not V.Num.integer(i,0,2) or d.day!=s.day or active(s)!=d.who or s.time>=d.until:return "The visit has ended"
 if V.profile(s,d.who).hurt:return "Make up with your friend first"
 if int(d.bits)&(1<<i):return "Already done together"
 if i==2 and d.bits!=3:return "Share tea and a hobby first"
 if s.time+MINUTES[i]>d.until:return "Too late to finish before goodbye"
 return ""

static func choices(s,who,i):
 if i==1:return LESSON[V.personality(s,who)]
 return TEA if i==0 else ENDING

static func complete(sim,i,pick):
 var s=sim.s
 var d=read(s)
 if not sim.is_solo() or not V.Num.integer(pick,0,1) or blocked(s,d,i)!="":return ""
 var who=int(d.who)
 var option=choices(s,who,i)[pick]
 var title=option[0]
 var note=option[2]
 d.bits=int(d.bits)|(1<<i)
 sim.advance(MINUTES[i])
 V.Daily.benefit(sim,{"hunger":22 if i==0 else 0,"social":16,"fun":16},option[1],2)
 V._change(sim,who,1,2 if pick==0 else 4)
 if i==2:
  var bit=1<<V.IDS.find(who)
  if not int(d.album)&bit:
   d.album=int(d.album)|bit
   title=KEEPSAKE[V.personality(s,who)]
   note="This "+title.to_lower()+" is yours to remember today."
   sim.event(sim.PEOPLE[who]+"  ·  "+title)
  else:
   s.meals+=1
   note="I packed a lunch for your trip tomorrow."
 V._record(sim,who,title,note)
 sim.Lights.Bonds.visited(sim,who,"shared",title)
 sim.save()
 return note

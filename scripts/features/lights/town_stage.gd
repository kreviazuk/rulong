extends "res://scripts/features/lights/live_stage.gd"

const Buildings=preload("res://scripts/features/lights/models/town.gd")
const Relics=preload("res://scripts/features/lights/models/prizes.gd")
const Sea=preload("res://scripts/features/lights/models/marina.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const Furniture=preload("res://scripts/features/lights/hearth_art.gd")
var team
var people=[]

func animal(kind,coat,key,at):
 var art=Furniture.new()
 art._primitives()
 meshes[key]=art.pet(kind,coat)
 finish(art)
 return copy(key,key,at)

func yard(p,grass="99bf70"):
 p.b(0,-.17,0,22,.33,16,grass)
 for i in 9:
  var x=(i-4)*1.26
  p.oval(x,.09,-3.4,1.45,.87+.41*sin(i),1.21,"64a579")
  p.b(x,.39,-2.26,.13,.78,.13,"ffe9ad")
 for y in [.25,.54]:p.b(0,y,-2.21,12,.114,.11,"fffacf")
 for i in 14:
  var x=(i-6.5)*.65
  p.oval(x,.06,1.84,.19,.14,.13,"568a4e")
  p.oval(x,.21,1.84,.098,.099,.086,"ffa277" if i%2 else "fff2a4")
 put("yard",p)
 Buildings.tree(p)
 put("tree",p,Vector3(-2.41,0,-1.))
 copy("tree2","tree",Vector3(2.44,0,-1.))

func pets(h,g,data,kind):
 var grown=not data.is_empty() and g.age(h.s,data)>=0
 var color=g.coat(data) if data else g.COATS[g.mate]
 var fur="ef9146" if kind!=2 else ("f0d09f" if g.parent(h.s,kind)=="Cream" else "b88656")
 if begin(str([kind,fur,color,grown]),Rect2(23,23,337,261)):
  ortho(2.19,Vector3(0,1.28,5),Vector3(0,.57,0))
  var p=painter()
  yard(p)
  finish(p)
  animal(maxi(1,kind),fur,"a",Vector3(-.59,0,-.22))
  animal(kind if kind else 2,color if kind else "b88656","b",Vector3(.59,0,-.22))
  if grown:animal(kind,color,"baby",Vector3(0,0,.61)).scale=Vector3.ONE*.63
 nodes.a.rotation.y=.26+.12*sin(h.time*1.6)
 nodes.b.rotation.y=-.26+.12*cos(h.time*1.8)
 if grown:
  nodes.baby.rotation.y=.5*sin(h.time*2.)
  nodes.baby.position.y=absf(sin(h.time*4.))*(.21 if g.view=="train" else .048)
  nodes.baby.position.x=.49*sin(g.progress*2.) if g.view=="train" else .0
 paint(h)

func parcel(h,g,index,level,leased,field):
 if begin(str([field,index,level,leased]),field,"c2e8ed"):
  ortho(4.45,Vector3(2.,3.9,10.),Vector3(0,1.02,0))
  var p=painter()
  yard(p,["7ac1c7","90b56e","f9d6a8"][index])
  p.b(0,0,0,4.15,.16,3.3,["b77f4e","719953","dfaf86"][index])
  if index==0:
   for i in 13:p.b((i-6)*.28,.084,1.31,.26,.052,.63,"e5aa77")
  if index==1:
   for x in [-1.72,1.72]:
    p.tube(x,.66,.58,.11,1.3,"a45b37")
    for i in 6:p.tapered(x,.91+i*.3,.58,.56-i*.083,.54,"438456")
  if index==2:
   p.tube(1.,2.23,-.17,.4,1.38,"ffdfae")
   p.tube(1.,2.97,-.17,.47,.17,"fff29c")
   p.tapered(1.,3.21,-.17,.54,.34,"b15341")
  if level:
   p.b(0,1.34,1.15,1.09,.064,.67,"f5bd56",0,0,12)
   for x in [-1.63,1.63]:
    p.b(x,.32,1.1,.5,.38,.51,"bd6b53")
    for k in 3:p.oval(x,.61,k*.17+.93,.13,.128,.119,"ffd456")
  if level==2:
   for i in 11:p.oval((i-5)*.34,1.63+.06*cos(i),1.21,.092,.11,.09,"fff984" if i%2 else "ff8273")
   for x in [-1.78,1.78]:
    p.tube(x,.98,1.24,.05,1.85,"76503b")
    p.oval(x,1.94,1.24,.19,.21,.19,"fff496")
  if leased:p.b(.61,.28,1.6,.37,.39,.28,"e76e60")
  put("lot",p)
  Buildings.lodge(p)
  put("house",p,Vector3(0,.083,0))
  finish(p)
 camera.position.x=2.+sin(h.time*.41)*1.27
 camera.look_at(Vector3(0,1.02,0))
 paint(h)

func actor(h,id,at,scale_value=1.):
 var m=team._new_actor(room,{"key":"story"+str(id),"id":int(id),"age":h.sim.Daily.age(h.s) if not id else (7 if id==16 else 24)},Family.Wardrobe.read(h.s))
 m.scale*=scale_value
 m.yaw=PI+signf(at.x)*.43
 people.append([m,at])

func story(h,source,topic,detail,field,ids=[],built=0):
 var key=str([source,topic,detail,ids,built])
 var ocean=source=="paper" and topic in [1,3]
 var evening=source=="paper" and topic==4
 if begin(key,field,"444467" if evening else ("ffc997" if ocean else "a6d9eb")):
  team=Family.new()
  people.clear()
  ortho(3.72,Vector3(1.46,3.82,10.),Vector3(0,1.07,0))
  var p=painter()
  yard(p,"eabe87" if ocean else ("636279" if evening else "b3cb79"))
  var house="lodge"
  if source=="paper":
   house="news"
   if topic==4:house="shop"
   if built:house=["","lodge","news","shop"][built]
  elif source=="chapter":house=["campus","shop","news","lodge","lodge"][topic]
  else:house=["shop","lodge","shop","news","lodge","shop","campus"][topic]
  match house:
   "campus":Buildings.campus(p)
   "news":Buildings.news(p)
   "shop":Buildings.shop(p)
   _:Buildings.lodge(p)
  put("venue",p,Vector3(-.19,0,-.91))
  if source=="letters":
   Relics.item(p,[2,9,5,10,0,3,4][topic])
   put("prop",p,Vector3(.65,.11,1.13)).scale=Vector3.ONE*.84
  if source=="chapter" and topic in [0,1]:
   p.b(.65,.45,1.07,1.19,.11,.69,"d38552")
   for j in [-1,1]:p.b(.65+.46*j,.21,1.07,.08,.42,.6,"935b3d")
   put("table",p)
   Relics.item(p,4 if topic==0 else 6)
   put("prop",p,Vector3(.65,.52,1.07)).scale=Vector3.ONE*.57
  if source=="paper" and topic==0 and not built:
   var pet=h.game.animal(h.s,ids[0])
   animal(pet[1],["a8b5bf","d29868","686580"][pet[2]],"pet",Vector3(.72,0,1.42))
  if source=="paper" and topic==3:
   for x in [-1.44,1.44]:p.tube(x,.95,1.15,.075,1.9,"fff4c7")
   for j in 16:
    var y=1.94+.24*sin(PI*j/15.)
    p.oval((j-7.5)*.19,y,1.15,.162,.16,.18,"578c58")
    p.oval((j-7.5)*.19,y,1.31,.091,.104,.081,"f79491" if j%2 else "fff6dc")
   put("arch",p)
  finish(p)
  for j in ids.size():actor(h,ids[j],Vector3(-.63+1.36*j,0,1.11),1.03)
 team.animation.clock=h.time
 for entry in people:
  var pos=entry[1]
  var pose="talk" if people.size()>1 else "idle"
  if source=="paper" and topic==1:pose="play"
  if source=="chapter" and detail in ["class","order"]:pose="work"
  team._move(entry[0],{"pose":pose,"x":4.+pos.x/2.,"y":2.5+pos.z/2.,"target":-1},{},20 if evening else 12,.033)
 if nodes.has("prop"):nodes.prop.rotation.y=.26*sin(h.time*1.8)
 if nodes.has("pet"):nodes.pet.rotation.y=.38*sin(h.time*2.)-.31
 paint(h)

func evidence(h,g):
 if begin(g.index,Rect2(12,73,584,361),"ffc48f" if not g.index else "443962"):
  ortho(4.5125,Vector3(0,0,9.))
  var p=painter()
  p.oval(.84,1.26,-3,.52,.52,.2,"fff3be")
  if g.index==0:
   p.b(0,-.8,-2,8,2.93,.1,"54aabc")
   p.b(0,-1.31,-.75,8,2.27,.5,"f1ca89")
   for j in 14:p.oval(sin(j*1.29)*3.18,.18+sin(j*4.3)*.35,-1.7,.26,.033,.04,"abe4e4")
   put("ground",p)
   p.tube(-.28,-.42,0,.045,2.28,"865144")
   for i in 13:p.b(-.24+.073*i,0,0,.087,.53-.032*i,.071,"cf3e3f")
   put(0,p,Vector3(-1.875,1.02,0))
   Sea.buoy(p)
   var ring=put(1,p,Vector3(1.925,.27,0))
   ring.rotation.x=1.25
   ring.scale=Vector3.ONE*1.52
  else:
   p.b(0,-1.19,-1.83,8,2.59,1.,"b87d57")
   for j in 15:
    var x=(j-7)*.51
    p.b(x,-.16,-2.6,.49,1.27+.29*sin(j),.17,"312749")
    p.b(x,.13,-2.4,.06,.11,.04,"ffd678")
   for j in [-1,1]:
    p.tube(1.89+j*.68,-.46,-.33,.32,.57,"fff2cc")
    p.tube(1.89+j*.68,-.17,-.33,.29,.023,"60363d")
   put("table",p)
   p.b(0,0,0,1.13,1.21,.08,"fff2c9")
   for i in 5:p.b(0,.42-i*.19,.06,.81,.05,.04,"286969")
   put(1,p,Vector3(2.11,1.52,.04))
   p.b(0,-.13,0,1.02,.23,.4,"fffbd9")
   p.b(0,.1,0,.42,.42,.3,"eed9b4",45)
   for j in [-1,1]:p.b(.45*j,-.04,0,.33,.2,.4,"fff6cc",30*j)
   put(2,p,Vector3(-2.35,.37,.04))
  p.b(0,0,0,.89,.94,.094,"227775" if not g.index else "dfbc81")
  p.b(0,0,.06,.75,.84,.035,"fff6d9")
  for i in 6:p.b(-.04,.28-i*.12,.09,.53,.032,.023,"bd7954")
  put(0 if g.index else 2,p,Vector3(-.41,-.38,.06) if g.index else Vector3(-.24,-.64,.05))
  finish(p)
 for i in 3:
  nodes[i].rotation.y=.26*sin(h.time*1.9+i)
  nodes[i].position.z=.37 if g.focus==i else 0.
 if not g.index:nodes[1].position.y=.27+.061*sin(h.time*3.)
 paint(h)

extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/mini.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var team
var guests=[]

func build(g):
 var p=painter()
 camera.position=Vector3(0,4.69,6.9)
 camera.fov=49.
 camera.rotation.x=-.33
 camera.far=75.
 p.b(0,-.18,-19,11.5,.35,70,"746f7e")
 p.b(0,-.49,-19,95,.19,70,"53babc")
 for side in [-1,1]:
  p.b(side*8.,.058,-19,4.77,.21,70,"efd2a4")
  p.b(side*5.8,.13,-19,.29,.23,70,"fff4da")
 for i in [-3,-1,1,3]:
  for j in 16:p.b(i,.006,5-j*4,.078,.015,1.74,"ffeabd")
 put("hill",p)
 Art.store(p)
 put("shop",p)
 Art.palm(p)
 put("palm",p)
 for i in 12:
  var side=1 if i%2 else -1
  var group=Node3D.new()
  room.add_child(group)
  nodes["row"+str(i)]=group
  var shop=copy("shop"+str(i),"shop",Vector3(10.3*side,0,0),group)
  shop.rotation.y=-side*PI*.44
  shop.scale=Vector3(1.45,1.2+(i%3)*.44,1.34)
  copy("tree"+str(i),"palm",Vector3(6.91*side,.17,-2.),group)
 nodes.shop.visible=false
 nodes.palm.visible=false
 for side in [-1,1]:
  for z in [-.61,.61]:
   p.tube(side*.53,.18,z,.182,.138,"2e3148",90.)
   p.tube(side*.53,.18,z,.096,.16,"e5cca5",90.)
  p.b(.59*side,.52,0,.079,.16,1.66,"6e8094")
  for i in 6:
   p.b(.63*side,.84,i*.31-.79,.048,.76,.043,"e8edf2")
   p.b((i-2.5)*.212,.83,.74,.045,.67,.042,"e4e4ea")
  p.b(.63*side,1.16,.04,.071,.08,1.79,"ffeee8")
  p.tube(.57*side,.92,.83,.047,1.21,"797184",0.,16.)
 p.b(0,.52,0,1.31,.085,1.51,"9caec2")
 for j in 3:
  p.b(0,.61+j*.21,.765,1.26,.05,.044,"e4e4ea")
 p.b(0,.91,.8,.84,.41,.055,"e74a4a")
 p.b(0,.909,.84,.48,.095,.022,"ffdd8f")
 p.tube(0,1.45,1.,.082,1.48,"ec5e4f",90)
 var cart=put("cart",p)
 p.oval(0,.015,0,1.08,.018,1.24,"514657")
 put("shade",p)
 team=Family.new()
 var pilot=team._new_actor(cart,{"key":"pilot","id":0,"age":24},[0,0,0,0])
 pilot.yaw=.0
 team._move(pilot,{"x":4.,"y":2.5,"target":-1,"pose":"sit"},{},14,.04)
 pilot.actor.body.position=Vector3(0,.25,-.27)
 guests=[]
 for i in 5:
  var passenger=team._new_actor(room,{"key":"friend"+str(i),"id":[1,3,6,7,10][i],"age":24},[0,0,0,0])
  guests.append(passenger)
 p.b(0,.57,0,1.24,1.13,1.15,"b87041")
 for z in [-.59,.59]:
  p.b(0,.57,z,.14,1.52,.04,"f4b963",42)
  for k in [-1,1]:
   p.b(.56*k,.58,z,.149,1.16,.08,"ebaf65")
   p.b(0,.58+.51*k,z,1.24,.135,.09,"f5c781")
 put("crate",p)
 p.tube(0,.51,0,.336,.85,"ff964b")
 for y in [.06,.97]:p.tube(0,y,0,.35,.078,"f7f8db")
 p.oval(0,.51,.32,.19,.21,.05,"fffbc7")
 p.oval(.1,.73,.34,.092,.044,.04,"79bd4e",34)
 put("can",p)
 for k in [-1,1]:p.b(k*.56,.51,0,.15,1.,.26,"613f50")
 p.b(0,.74,.15,1.67,.51,.17,"e84a41")
 for i in 4:p.b(i*.4-.59,.74,.25,.18,.52,.035,"fff3df",-22)
 put("barrier",p)
 p.b(0,.21,0,1.87,.22,2.6,"66d094",0,0,16)
 for i in [-1,1]:p.b(.28*i,.44,-.29,.21,.05,.83,"fffad2",0,i*43,16)
 put("ramp",p)
 for key in ["can","crate","barrier","ramp"]:nodes[key].visible=false
 for i in g.items.size():
  var obj=g.items[i]
  if obj.type!="friend":copy(i,obj.type)
 finish(p)

func show(h,g):
 if begin("cart",Rect2(0,0,1000,450),"a8e5ec"):build(g)
 var lift=sin(PI*g.jump/g.airtime)
 for i in 12:nodes["row"+str(i)].position.z=8.-fposmod(i*5.1-g.road+3.,61.2)
 nodes.hill.position.z=fposmod(g.road,4.)
 nodes.cart.position=Vector3(g.lane*2.,lift*1.69,0.)
 nodes.cart.rotation.z=(g.lane-g.goal)*.079+g.tumble*3.7
 nodes.cart.rotation.x=.23*lift
 nodes.shade.position.x=g.lane*2.
 var n=0
 var seats=0
 team.animation.clock=h.time
 for i in g.items.size():
  var ob=g.items[i]
  var at=Vector3(ob.x*2.,0.,g.road-ob.z)
  var show_item=not ob.passed and at.z>=-52.
  if ob.type=="friend":
   var guest=guests[n]
   var aboard=n<g.friends
   n+=1
   guest.actor.body.visible=show_item or aboard
   if not guest.actor.body.visible:continue
   if aboard:
    at=nodes.cart.transform*Vector3(-.42+.42*(seats%3),.62,.31+.39*(seats/3))
    seats+=1
   guest.scale=.53 if aboard else 1.4
   team._move(guest,{"x":at.x*.5+4.,"y":at.z*.5+2.5,"target":-1,"pose":"sit" if aboard else "play"},{},14,.034)
   if aboard:guest.actor.body.position=at
   continue
  var item=nodes[i]
  item.visible=show_item
  if not show_item:continue
  item.position=at
  if ob.type=="can":
   item.position.y=.27+.16*sin(h.time*6.)
   item.rotation.y=sin(h.time*3.)
 paint(h)

extends "res://scripts/features/lights/live_stage.gd"
const Art=preload("res://scripts/features/lights/models/ranch.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var riders=[]
var team

func prepare(h,g,race):
 var p=painter()
 var end=g.length()/50. if race else 0.
 var width=end+45.
 var mid=end*.5
 var height=9. if race else 3.87
 var center=Vector3(5.24,0.,-1.68) if race else Vector3(.23,.85,0.)
 ortho(height,center+(Vector3(0,5.34,9) if race else Vector3(1.48,1.79,9)),center)
 p.b(mid,-.12,-4,width,.23,22,"abc761")
 if race:
  for i in 3:
   p.b(mid,.004,(i-1)*2.83,width,.013,2.68,"f4ce8d" if i!=2 else "eec17b")
   for j in int(width):
    p.b(j-21,.017,(i-1)*2.83+sin(j*3.68+i)*1.16,.31,.01,.058,"dca16b")
   for j in 10:p.b(end,.024,(i-1)*2.83+(j-4.5)*.26,.33,.018,.26,"fff6ee" if j%2 else "50334d")
 var z=-4.5 if race else -1.96
 for i in range(-9,int(end)+22,2):
  p.b(i,.42,z,.148,.84,.135,"ffe3ac")
  p.oval(i,.84,z,.075,.045,.069,"fffcda")
  p.oval(i,.16,z-3.7,1.72,1.+.5*cos(i),1.34,"82b065")
  if i%6==1:
   p.tube(i,.88,z-2,.13,1.76,"895443")
   p.oval(i,1.8,z-2,.79,.89,.82,"51955e")
   p.oval(i+.15,2.42,z-2,.69,.58,.66,"78b460")
  for j in 3:
   p.oval(i+j*.67,.107,z+.14,.15,.11,.19,"729941")
   p.oval(i+j*.67,.21,z+.212,.075,.079,.073,["ffc43a","fff0bc","f6906a"][j])
 for y in [.27,.63]:p.b(mid,y,z+.023,width,.118,.088,"fff6db")
 put("land",p)
 Art.barn(p)
 put("barn",p,Vector3(8. if race else -2.4,0,z-1.45))
 if race:
  for i in range(23,int(end)+7,32):copy(str(i),"barn",Vector3(i,0,z-1.5))
  Art.gate(p)
  for row in 3:
   for i in g.total():
    var at=Vector3(g.GATES[i]/50.,.01,(row-1)*2.83)
    var key="gate"+str(row)+"_"+str(i)
    if i==0 and row==0:put(key,p,at)
    else:copy(key,"gate0_0",at)
 p.oval(0,.031,0,1.04,.016,.37,"c8935e" if race else "829f54")
 put("shade",p).visible=false
 riders=[]
 team=Family.new()
 for i in 3:
  if (not race or g.lesson) and i<2:continue
  var coat=(int(h.data.coat)+i+1)%3
  Art.pony(p,g.COATS[coat],g.MANES[coat])
  var body=put(i,p)
  copy("s"+str(i),"shade")
  for j in 4:
   var key=str(i)+"_"+str(j)
   var joint=Vector3((1 if j%2 else -1)*.43,.95,(1 if j<2 else -1)*.154)
   if j==0:
    Art.leg(p,g.COATS[coat])
    put(key,p,joint,body)
   else:copy(key,str(i)+"_0",joint,body)
  if race:
   var rider=team._new_actor(body,{"key":"rider"+str(i),"id":[1,5,0][i],"age":h.sim.Daily.age(h.s) if i==2 else 24},Family.Wardrobe.read(h.s))
   rider.scale=.79
   rider.yaw=-PI*.5
   riders.append(rider)
   team._move(rider,{"pose":"sit","x":4.,"y":2.5,"target":-1},{},12,.04)
   rider.actor.body.position=Vector3(-.05,1.05,0)
 finish(p)

func show(h,g,race):
 var key=str([race,g.lesson,h.data.coat])
 if begin(key,Rect2(0,0,1000,450),"a5dbdf"):prepare(h,g,race)
 camera.position.x=5.24+g.distance/50. if race else 1.71
 var t=g.timer*14 if race else h.time*2.
 for i in 3:
  if not nodes.has(i):continue
  var x=0.
  var lift=0.
  if race:
   x=g.distance if i==2 else g.rivals[i]
   if i==2:lift=g.high()
   else:
    for gate in g.GATES:lift=maxf(lift,53.*(1.-pow((gate-x)/85.,2)))
  var body=nodes[i]
  var foot=Vector3(x/50.,0.,(i-1)*2.83 if race else 0.)
  nodes["s"+str(i)].position=foot
  body.position=foot+Vector3.UP*(lift/50.+(.069*absf(sin(t+i)) if race else .012*sin(t)))
  body.rotation.z=(sin(t+i)*.035+lift*.0007) if race else sin(t)*.013
  for j in 4:
   var leg=nodes[str(i)+"_"+str(j)]
   leg.rotation.z=sin(t+i+j*.72)*(1 if j%2 else -1)*.55 if race else .035*sin(t+j)
 paint(h)
 if race:
  h.box(120,331,63,26,"26494b",11)
  h.text("YOU",151,344,15,"fff2b6")
  h.poly([Vector2(181,337),Vector2(181,352),Vector2(193,344)],"26494b")

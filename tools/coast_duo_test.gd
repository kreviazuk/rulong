extends "res://tools/coast_test.gd"

const T=preload("res://scripts/features/lights/living_town.gd")
var street
var district
var town

func put(a,b,at,action=2):
 for id in [a,b]:
  var p=T.person(town,id)
  p.partner=b if a==id else a
  p.action=action
  p.at=at

func reset():
 for p in town.people:
  p.action=0
  p.at=1
  p.partner=0

func step(dt=.05):
 g.time+=dt
 street.update(g,f,dt)
 street.greet(g,f)

func refresh(immediate=true):
 street.stamp=-1
 street._schedule(g,district,immediate)
 step()

func run():
 if "--smoke" not in OS.get_cmdline_user_args() or "--coast" not in OS.get_cmdline_user_args():
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.s.time=915
 town=T.open(g.sim)
 f=g.venues.coast
 f.open(g)
 await frame()
 street=f.neighbors
 district=f.stage.district
 reset()
 put(2,20,9)
 refresh()
 check(street.paired(2)==20 and street.paired(20)==2,"linked only when both are present")
 check(street.paired(16)<0 and street.paired(-1)<0,"unknown or child")
 var old=g.s.duplicate(true)
 await observe(old)
 interruptions()
 capacity()
 arrivals()
 reset()
 refresh()
 check(g.sim.valid(g.s),"save stays valid")
 f.close(g)
 check(street.actors.is_empty(),"all rigs released")
 g.queue_free()
 for i in 3:await process_frame
 print("Coast duo: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func observe(old):
 var left=street.paths[2]
 var right=street.paths[20]
 f.point=(left.pos+right.pos)*.5+Vector2(-.18,-1.52)
 f.heading=PI
 f.stage.orbit=f.heading+.24
 f.stage.zoom=5.
 f.stage.update(0.,f.point,f.heading,false,true)
 step()
 for tick in 15:step()
 check(f.primary(g)=="neighbor:2","street has a single action")
 check(street.label(2)=="Join Arthur & Lily" and street.label(20)==street.label(2),"shared prompt")
 check(street.hello.begins_with("Arthur") and street.hello_id==2,"line from the speaker")
 var facing=(right.pos-left.pos).normalized()
 check(Vector2(-sin(left.yaw),-cos(left.yaw)).dot(facing)>.99,"speaker faces partner")
 check(Vector2(-sin(right.yaw),-cos(right.yaw)).dot(facing)<-.99,"listener faces speaker")
 check(left.gesture=="talk" and right.gesture=="listen","speaker and listener")
 var a=street.actors[2]
 var b=street.actors[20]
 check(a.body.visible and b.body.visible,"both models present")
 var elbow=a.bone[f.stage.family.R_ARM+1]
 check(a.rig.get_bone_pose_rotation(elbow).get_angle()>.3,"speaker moves arm")
 for tick in 70:step()
 check(street.hello.begins_with("Lily") and left.gesture=="listen" and right.gesture=="talk","listener replies")
 check(a.rig.get_bone_pose_rotation(elbow).get_angle()<.2,"first arm returns to rest")
 for tick in 70:step()
 check(street.hello=="" and street.paired(2)==20,"no repeated captions")
 check(g.s==old,"no rewards or save mutation for watching")
 await tap(C+"neighbor:2")
 await frame()
 var lights=g.venues.lights
 check(lights.opened and lights.desk.key=="sidewalk","Join opens the gathering")
 var panel=lights.desk.game
 var solo=panel.hot.filter(func(item):return item[1]=="talk")
 check(solo.size()==1,"one individual conversation button")
 if solo.size()==1:
  panel.input(lights.desk,"down",solo[0][0].get_center())
  check(g.page==g.venues.people.neighbors.PAGE and g.venues.people.neighbors.who==2,"return to one-on-one chat")
  g.back()
  await frame()
 street.solo_chat(g,f,20)
 check(g.venues.people.neighbors.who==20 and g.page==g.venues.people.neighbors.PAGE,"both profiles remain accessible")
 g.back()
 await frame()
 f.point=district.door(9)
 step()
 check(f.primary(g)=="door:9" and street.hello=="","door remains accessible")
 street.chat(g,f,2)
 check(g.page==f.PAGE,"stale distant chat ignored")
 f.point=f.STOPS[0][1]

func interruptions():
 var left=T.person(town,2)
 left.partner=0
 refresh()
 check(street.paired(20)==-1,"one-way record ignored")
 put(2,20,9,4)
 refresh()
 check(street.paired(2)==20,"reconciliation uses same pairing")
 left.at=7
 refresh()
 check(street.paired(2)==-1,"different locations")
 put(2,20,9)
 refresh()
 var date=g.s.extensions.get(T.R.Date.KEY)
 g.s.extensions[T.R.Date.KEY]={"active":{"step":"booked","who":2,"day":g.s.day}}
 step()
 check(street.paired(2)==-1,"reservation before the date hour")
 if date==null:g.s.extensions.erase(T.R.Date.KEY)
 else:g.s.extensions[T.R.Date.KEY]=date
 refresh()
 f.stroll.who=20
 step()
 check(street.paired(2)==-1 and not street.actors[20].body.visible,"walking companion never duplicated")
 f.stroll.who=-1
 var data=g.s.extensions.lights
 var walk=data.get("walk")
 data.walk={"route":{"who":20,"day":g.s.day,"site":5,"kid":""}}
 step()
 check(street.paired(2)<0 and not street.duo.seats.has(2),"a paused outing keeps the reservation")
 if walk==null:data.erase("walk")
 else:data.walk=walk
 put(1,15,10)
 refresh()
 check(street.paired(15)==-1,"do not take Ben away from his ticket")
 g.s.extensions[street.Duo.Events.Ride.KEY]={"branch":1,"detail":0,"solo":1,"arrived":int(g.s.day)}
 refresh()
 check(street.paired(1)==15 and not f.stage.mia.body.visible,"Mia can join away from the terrace")
 f.ben_stop=10
 step()
 check(street.paired(15)==-1,"Ben on his own errand")
 f.ben_stop=-1
 T.R.world(g.s).on=false
 step()
 check(street.paired(1)==-1 and street.duo.seats.is_empty(),"pause schedules")
 T.R.world(g.s).on=true
 put(5,6,4)
 g.s.time=1020
 town.slot=T.period(g.s.time)
 refresh()
 check(street.paired(5)==-1,"night shift takes priority")
 g.s.time=1200
 town.slot=T.period(g.s.time)
 refresh()
 check(street.duo.pairs.is_empty(),"no lingering daytime encounters")
 g.s.time=915
 town.slot=T.period(g.s.time)

func capacity():
 reset()
 for at in T.R.SPOTS:
  for i in 9:put(T.R.IDS[i*2],T.R.IDS[i*2+1],at)
  var old=g.s.duplicate(true)
  refresh(false)
  for id in T.R.IDS.slice(0,18):
   var walker=street.paths[id]
   var start=walker.pos
   var blocked=false
   for next in walker.route:
    var count=maxi(1,ceili(next.distance_to(start)*3.))
    for n in range(1,count+1):
     var spot=start.lerp(next,float(n)/count)
     if f.stage._blocked(spot):
      blocked=true
      printerr("Blocked at ",spot," heading to ",at," slot ",street.duo.seats[id])
      break
    if blocked:break
    start=next
   check(not blocked,"clear path into a crowded meeting")
  refresh()
  var used=[]
  for id in T.R.IDS.slice(0,18):
   var p=street.paths[id]
   var label=" at "+str(at)+" for "+str(id)
   check(street.paired(id)>0,"paired"+label)
   check(not f.stage._blocked(p.anchor) and district.entrance(p.anchor)<0,"safe pavement"+label)
   check(p.anchor not in used,"unique position"+label)
   used.append(p.anchor)
  check(g.s==old,"positions never mutate schedules")

func arrivals():
 reset()
 put(2,20,9)
 refresh()
 put(2,20,10)
 var start=street.paths[2].pos
 refresh(false)
 check(street.paired(2)==-1 and street.paths[2].pos.distance_to(start)<.2,"walk instead of teleport")
 for i in 1300:
  if street.paired(2)>0:break
  street._advance(street.paths[2],2,f,.1)
  street._advance(street.paths[20],20,f,.1)
  street.duo.update(f,.1)
 check(street.paired(2)==20 and street.paths[20].pos==street.paths[20].anchor,"both arrive before speaking")
 var p=street.paths[2]
 p.pos=p.anchor+Vector2(-1,0)
 p.route=[p.anchor]
 f.point=p.anchor
 f.heading=0.
 for i in 80:step()
 check(street.paired(2)==20 and p.pos.distance_to(f.point)>.82,"yield to a player waiting on the marker")

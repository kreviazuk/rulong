extends RefCounted

# The same timetable and character IDs drive the directory, interiors and streets.
# Keep the route independent from the rig so a quality change never restarts a walk.
const Social=preload("res://scripts/features/social_chat.gd")
const Life=preload("res://scripts/life.gd")
const Portrait=preload("res://scripts/features/coast_neighbor_portrait.gd")
const Bay=preload("res://scripts/features/coast_bay.gd")
const Duo=preload("res://scripts/features/coast_duo.gd")
const REACH=2.5
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
const DISTANCE=[20.,30.,42.]
const GAPS=[-1.45,1.45,-3.55,3.55]
const BEN=15
const ESCORT=-2

class Walker:
 var pos:Vector2
 var aside=Vector2.ZERO
 var yaw=0.
 var anchor:Vector2
 var stroll:Vector2
 var facing=0.
 var route=[]
 var walking=false
 var gesture="look"
 var pause=0.
 var elapsed=0.
 var greeting=false
 var wave=0.
 var indoors=false

# An in-world greeting is a caption only. Never interrupt a walk, open
# the microphone, start inference, or replace an available doorway.
var duo=Duo.new()
var rendezvous=[]
var greeted={}
var hello=""
var hello_until=0.
var hello_id=-1
var paths={}
var actors={}
var stamp=-1
var last_clock=-1
var ben_stop=-1
var trail_length=0.
var crowd=preload("res://scripts/features/coast_crowd.gd").new()

func attach(g,c):
 _schedule(g,c.stage.district,true)
 update(g,c,0.)

func detach():
 duo.leave(self)
 actors.clear()
 crowd.detach()

func _nearest(values,x):
 var nearest=values[0]
 for n in values:
  if absf(x-n)<absf(x-nearest):nearest=n
 return nearest

# A shop has one clear lane to its nearest street. Leave the entrance free
# and stand on the corresponding side of that street, facing passers-by.
func _stop(p,district,place,slot,paired_stop=false):
 if place==0:
  p.anchor=Vector2(district.XS[0],-12.-slot*2.15)
  p.stroll=Vector2(0,-1.)
  p.facing=PI*.5
  return
 var door=district.door(place)
 var lot=district.ENTRIES[place]
 var z=lot[1]
 var side=lot[2]
 var offset=Duo.offset(slot) if paired_stop else Vector2(GAPS[slot%GAPS.size()],1.12)
 p.anchor=Bay.along(Vector2(door.x+offset.x,z+side*offset.y))
 p.stroll=Vector2(signf(offset.x)*(.54 if paired_stop else 1.02),0.)
 p.facing=0. if side>0 else PI

# Two horizontal streets need only one north/south leg. Mid-journey changes
# of plan finish the current crossing before turning onto the new street.
func _route(d,p):
 var at=p.pos-p.aside
 var end=p.anchor
 at.y-=Bay.bend(at.x)
 end.y-=Bay.bend(end.x)
 var from_z=_nearest(d.ZS,at.y)
 var to_z=_nearest(d.ZS,end.y)
 var avenue=d.XS[0]
 # On a busy corner some conversations sit behind the front row.
 # Return to the lane before changing direction, just as at a doorway.
 var deep=absf(from_z-at.y)>1.6 and absf(at.x-_nearest(d.XS,at.x))>1.6
 var vertical=absf(from_z-at.y)>1.6 and not deep
 var x=_nearest(d.XS,at.x if vertical else (at.x+end.x)*.5)
 if end.x==avenue:
  if vertical and x==avenue:return [end]
  to_z=from_z
 elif vertical and x==avenue:from_z=to_z
 var lane=signf(end.x-at.x)*.59
 var route=[]
 if deep:route.append(Vector2(at.x,from_z+lane))
 if from_z!=to_z or vertical:
  if not vertical:route.append(Vector2(x,from_z+lane))
  if x!=avenue:x+=signf(from_z-to_z)*.59
  route.append(Vector2(x,to_z+lane))
 if end.x==avenue or absf(end.y-to_z)>1.6:route.append(Vector2(end.x,to_z+lane))
 route.append(end)
 # Turn gently with the pavement. Vertical legs stay at one fixed X.
 var curved=[]
 for point in route:
  var steps=maxi(1,ceili(absf(point.x-at.x)/3.))
  for k in range(1,steps):curved.append(Bay.along(at.lerp(point,float(k)/steps)))
  curved.append(Bay.along(point))
  at=point
 curved[-1]=p.anchor
 return curved

func _schedule(g,district,arriving=false):
 var agenda=g.venues.people.neighbors
 # After a long wait indoors the neighbors have already had time to
 # walk to their next activity. Normal street travel stays continuous.
 var now=int(g.s.day)*1440+int(g.s.time)
 if last_clock>=0 and now-last_clock>=30 and Clock.Residents.active(g.s):arriving=true
 last_clock=now
 var evening=agenda.Night.current(g.s.time) if g.sim.is_solo() else -1
 var next=(g.s.day*3+agenda.slot(g))*5+evening+1
 var guest=Clock.Book.guest(g.s) if g.sim.is_solo() else -1
 if g.sim.is_solo():next=(next*12+Clock.period(g.s.time))*24+guest+1
 var villa=Clock.Book.villa_visitor(g.s)
 next=next*24+villa+1
 if Clock.Residents.active(g.s):
  var stories=Clock.Town.read(g.s)
  if not stories.is_empty():
   next=next*8+int(stories.slot)+2
   # A reservation can start or end without changing the town's time slot.
   var date=Clock.Residents.Date.active(g.s)
   var booked=int(date.get("who",-1)) if date.get("step")=="booked" and date.day==g.s.day and g.s.time<=Clock.Residents.Date.LAST else -1
   var companion=int(Life.Lights.Walk.route(g.s).get("who",-1))
   next=(next*24+booked+1)*24+companion+1
   next=next*4+2*int(g.s.time>=480)+int(Duo.Events.Ride.target(g.s)>=0)
  var helped=Clock.Residents.world(g.s).help==g.s.day
  next=-(next*2+int(helped))*24-Clock.Residents.date_guest(g.s)-1
 if next==stamp:return
 stamp=next
 rendezvous=[]
 duo.leave(self)
 var used=duo.arrange(g.s)
 var grouped=used.keys()
 for key in agenda.catalog:
  var id=int(key)
  var place=Life.KEY.find(agenda.place(g,id))
  if id==1 and (not g.sim.is_solo() or place==0 or Clock.at(g,id).is_empty()):
   paths.erase(id)
   if actors.has(id):actors[id].body.visible=false
   continue
  if place<0:continue
  var leaving_terrace=id==1 and not paths.has(id)
  var p=paths.get_or_add(id,Walker.new())
  if leaving_terrace:
   _stop(p,district,0,0)
   p.pos=p.anchor
  p.indoors=g.sim.is_solo() and place==1 and (g.s.time>=Clock.home_time(id) or guest==id or villa==id)
  var old=p.anchor
  var slot=duo.seats.get(id,used.get(place,0))
  if not duo.seats.has(id):used[place]=slot+1
  _stop(p,district,place,slot,grouped.has(place))
  # Keep Ben's regular anchor current without replacing his escort route.
  if id==BEN and ben_stop!=-1:continue
  # Waiting until evening can move a resident across town in one frame.
  if arriving or (evening>=0 and id==agenda.Night.Lines.ROWS[evening].who):
   p.pos=p.anchor
   p.aside=Vector2.ZERO
   p.yaw=p.facing
   p.route.clear()
  elif p.anchor!=old or (duo.seats.has(id) and not p.pos.is_equal_approx(p.anchor) and p.route.is_empty()):p.route=_route(district,p)
  p.pause=5.+fposmod(id*2.39,12.)

func _place_ben(c):
 if ben_stop==c.ben_stop:return
 ben_stop=c.ben_stop
 var p=paths[BEN]
 p.route.clear()
 p.aside=Vector2.ZERO
 p.wave=0.
 p.greeting=false
 p.walking=false
 p.gesture="look"
 if ben_stop==ESCORT:
  # A resumed trip may start far from the previous street scene.
  if p.pos.distance_squared_to(c.point)>6.25:
   p.pos=c.point
   for angle in [0.,PI*.5,-PI*.5,PI]:
    var offset=Vector2(sin(c.heading+angle),cos(c.heading+angle))*1.2
    if not c.stage._blocked(c.point+offset) and not c.stage._blocked(c.point+offset*.5):
     p.pos=c.point+offset
     break
  p.route.append(c.point)
  trail_length=p.pos.distance_to(c.point)
  return
 p.pos=p.anchor
 p.yaw=p.facing
 p.pause=6.
 if ben_stop in [10,14]:
  var door=c.stage.district.door(ben_stop)
  for x in GAPS:
   var spot=door+Vector2(x,.35)
   if not c.stage._blocked(spot):
    p.pos=spot
    break
  p.yaw=PI
  p.pause=INF

# Replay the last stretch of Alex's path instead of cutting across corners.
func _escort(p,c,dt):
 var gap=p.route.back().distance_to(c.point)
 if gap>2.:
  ben_stop=-1
  _place_ben(c)
  return
 if gap>.015:
  p.route.append(c.point)
  trail_length+=gap
 var old=p.pos
 while trail_length>1.24 and not p.route.is_empty():
  var step=p.pos.distance_to(p.route.front())
  if step>trail_length-1.24:
   p.pos=p.pos.move_toward(p.route.front(),trail_length-1.24)
   trail_length=1.24
   break
  p.pos=p.route.pop_front()
  trail_length-=step
 var delta=p.pos-old
 p.walking=delta.length_squared()>.000001
 if not p.walking:delta=c.point-p.pos
 if delta.length_squared()>.000001:p.yaw=lerp_angle(p.yaw,atan2(-delta.x,-delta.y),1.-exp(-dt*10.))
 p.gesture="walk" if p.walking else "look"

func _advance(p,id,c,dt):
 p.pos-=p.aside
 var delta=c.point-p.pos
 var near=delta.length_squared()<9.
 var meeting=duo.seats.has(id) and p.route.is_empty() and not (id==BEN and ben_stop!=-1)
 if meeting:p.wave=0.
 elif near and not p.greeting:p.wave=1.26
 p.greeting=near
 p.wave-=dt
 p.walking=false
 var yaw=p.facing
 if not near and p.route.is_empty() and not meeting:
  p.pause-=dt
  if p.pause<=0.:
   p.route=[p.anchor+p.stroll if p.pos==p.anchor else p.anchor]
   p.pause=6.+fposmod(id*3.74,10.)
 var stop=near and (p.route.is_empty() or p.wave>0.)
 # A waiting player can stand on a meeting point. Use the normal lateral
 # sidestep there instead of halting the friends just short of each other.
 if near and not stop and not duo.seats.has(id) and delta.length_squared()<.9:
  stop=delta.dot(p.route.front()-p.pos)>0.
 if meeting:yaw=p.yaw if paired(id)>0 else p.facing
 elif stop:
  if delta.length_squared()>.01:yaw=atan2(-delta.x,-delta.y)
 elif not p.route.is_empty():
  var target=p.route.front()
  var next=p.pos.move_toward(target,dt*(1.26+.12*(id%4)))
  var step=next-p.pos
  if step.length_squared()>.000001:
   yaw=atan2(-step.x,-step.y)
   p.walking=true
  p.pos=next
  if p.pos==target:p.route.pop_front()
 # Step sideways to let Alex pass without pushing the resident off their
 # route. Return to the same path when the pedestrian or bike has gone by.
 var gap=p.pos-c.point
 var yield_to=Vector2.ZERO
 if gap.length_squared()<1.12:
  var side=Vector2(cos(c.heading),-sin(c.heading))
  if gap.dot(side)<0.:side=-side
  yield_to=side*maxf(0.,.85-gap.dot(side))
  if c.stage._blocked(p.pos+yield_to):yield_to=-yield_to
 if p.aside!=yield_to:
  var move=p.aside.move_toward(yield_to,dt*4.)
  p.aside=Vector2.ZERO if c.stage._blocked(p.pos+move) else move
  p.walking=true
 p.pos+=p.aside
 p.yaw=lerp_angle(p.yaw,yaw,1.-exp(-dt*8.))
 p.gesture="walk" if p.walking else ("wave" if p.wave>0. else "look")

func _spawn(stage,id):
 var skin=stage.mat(7,.23*id)
 skin.set_shader_parameter("hour",stage.hours)
 var name="mia" if id==1 else "neighbor_"+str(id)
 var scene=load("res://assets/coast/actors/mini_"+name+".glb")
 var actor=stage.family._spawn(stage,scene,name,skin)
 actor.lane=id
 actor.phase=fposmod(id*.39,1.)
 if stage.quality==0:
  for mesh in actor.body.find_children("*","MeshInstance3D",true,false):
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 actors[id]=actor
 return actor

func update(g,c,dt):
 var stage=c.stage
 _schedule(g,stage.district)
 if paths.has(1) or c.stroll.who==1:stage.mia.body.visible=false
 _place_ben(c)
 var lens=Vector2(stage.cam.position.x,stage.cam.position.z)
 var radius=DISTANCE[stage.quality]
 var portrait=c.mode in ["meet","heard","detail"]
 var moving=dt>0. and c.mode in ["walk","photo","cross","wait"]
 if moving:
  for id in paths:
   var p=paths[id]
   if id==c.stroll.who:continue
   if p.indoors and p.route.is_empty() and not (id==BEN and ben_stop!=-1):continue
   if id==BEN and ben_stop==ESCORT:_escort(p,c,dt)
   else:_advance(p,id,c,dt)
 # Wait until both have moved before turning their heads toward one another.
 duo.update(c,dt if moving else 0.)
 for id in paths:
  var p=paths[id]
  if id in c.commons.crew or id==c.stroll.who or (p.indoors and p.route.is_empty() and not (id==BEN and ben_stop!=-1)):
   if actors.has(id):actors[id].body.visible=false
   continue
  var dist=lens.distance_squared_to(p.pos)
  var actor=actors.get(id)
  # No skeletal work beyond the visible street. Keep hidden models cached
  # until the viewport closes so a return trip avoids reloading the mesh.
  if portrait or dist>radius*radius or dist<.85:
   if actor:actor.body.visible=false
   continue
  p.elapsed+=dt
  if actor and actor.body.visible and dt>0. and p.elapsed<(.12 if dist>400. else (.06 if dist>100. else 0.)):continue
  if not actor:actor=_spawn(stage,id)
  actor.body.visible=true
  stage.family.resident(actor,p,p.elapsed,false,0.)
  if id==BEN and ben_stop==ESCORT:actor.body.position.y=stage.ground_height(p.pos)
  # The three coastal visitors carry gifts. Townsfolk have two free arms.
  stage.family._swing_arm(actor,stage.family.R_ARM,cos(TAU*(actor.phase-.03)) if p.walking else 0.,1.)
  if p.gesture in ["talk","listen"] and paired(id)>0:duo.pose(stage.family,actor,p,id)
  p.elapsed=0.
 if g.sim.is_solo():crowd.update(g,c,dt)

func nearby(c):
 # Keep the guided group selectable if a passer-by is even closer.
 if not rendezvous.is_empty():
  var a=rendezvous[0]
  var b=rendezvous[1]
  if c.point.distance_squared_to(rendezvous[2])>4.:
   rendezvous=[]
  elif paired(a)==b:
   var first=c.point.distance_squared_to(paths[a].pos)
   var second=c.point.distance_squared_to(paths[b].pos)
   if minf(first,second)<REACH*REACH:return a if first<second else b
 var nearest=-1
 var range_sq=REACH*REACH
 for id in paths:
  if id==c.stroll.who or id in c.commons.crew:continue
  if id==BEN and ben_stop==ESCORT:continue
  if paths[id].indoors and paths[id].route.is_empty() and not (id==BEN and ben_stop!=-1):continue
  var dist=c.point.distance_squared_to(paths[id].pos)
  if dist<range_sq:
   range_sq=dist
   nearest=id
 return nearest

func greet(g,c):
 if c.mode!="walk" or c.guide.destination>=0:
  duo.leave(self)
  hello=""
  return
 var id=1 if c.at_cafe() and not paths.has(1) else nearby(c)
 if paired(id)>0 and c.primary(g)=="neighbor:"+str(id):
  duo.caption(g,self,id)
  return
 duo.leave(self)
 if id!=hello_id or g.time>=hello_until:hello=""
 if id<1 or id>15 or greeted.get(id,-1)==g.s.day:return
 if id!=1 and c.nearby()!="neighbor:"+str(id):return
 if g.time<hello_until+1.5:return
 greeted[id]=g.s.day
 hello_id=id
 hello_until=g.time+5.
 hello=Life.PEOPLE[id]+"    ·    "+Social.opener(g,id-1)[0]

func paired(id):
 return duo.paired(id)

func label(id):
 var other=paired(id)
 if other>0:return "Join "+Life.PEOPLE[mini(id,other)]+" & "+Life.PEOPLE[maxi(id,other)]
 return "Talk to "+Life.PEOPLE[id] if paths.has(id) else ""

func _present(g,id):
 var c=g.venues.coast
 return c!=null and c.active and c.mode=="walk" and paths.has(id) and c.point.distance_squared_to(paths[id].pos)<REACH*REACH

func chat(g,c,id):
 if g.page!=c.PAGE or not _present(g,id) or nearby(c)!=id:return
 var friend=paired(id)
 if friend>0:Duo.Sidewalk.new().meet(g,c,id,friend)
 else:solo_chat(g,c,id)

func solo_chat(g,c,id):
 if g.page!=c.PAGE or not _present(g,id):return
 g.venues.people.neighbors.profile(g,id,_present,Portrait.new())

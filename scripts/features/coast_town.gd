extends RefCounted

const Data=preload("res://scripts/features/coast_stories.gd")
const Book=preload("res://scripts/features/coast_events.gd")
const Route=preload("res://scripts/features/coast_route.gd")
const STRIPES=-29.
const CURB=8.35
const WAIT_LINE="Let's wait for the walk signal."
const GO_LINE="The cars have stopped. Let's cross together."
var paths=[]
var actors=[]
var bounce:OmniLight3D
var greeting=-1
var greet_time=0.
var offers=[]
var last=[]
var weather_key=-1
var rng=RandomNumberGenerator.new()
var who=-1
var event=-1
var line={}
var options=[]
var wrong=-1
var fresh=false
var review=false
var side=1.

func attach(g,f):
 if paths.is_empty():
  rng.randomize()
  for i in Data.PEOPLE.size():
   var path=Route.new()
   path.setup(i,g.s.day,g.s.time,f.stage.rain)
   paths.append(path)
   offers.append(-1)
   last.append(-1)
 # A small soft fill follows only the close-up camera, including at dusk.
 bounce=OmniLight3D.new()
 bounce.visible=false
 bounce.position=Vector3(-.82,.7,-1.22)
 bounce.light_color=Color("ffe4c9")
 bounce.omni_range=3.4
 bounce.omni_attenuation=1.3
 bounce.light_specular=.16
 f.stage.cam.add_child(bounce)
 for i in paths.size():
  var key=Data.PEOPLE[i].id
  var surface=f.stage.mat(7,float(i+1))
  surface.set_shader_parameter("hour",f.stage.hours)
  var actor=f.stage.family._spawn(f.stage,load("res://assets/coast/actors/mini_"+key+".glb"),key,surface)
  actor.lane=float(i)
  actors.append(actor)
 update(g,f,0.)

func detach():
 actors.clear()
 bounce=null
 greeting=-1

func near(f,i):
 return i>=0 and i<paths.size() and f.point.distance_squared_to(paths[i].pos)<26.

func curb(f):
 return absf(f.point.y-STRIPES)<1.78 and absf(f.point.x)>=6.93 and absf(f.point.x)<10.42

func update(g,f,dt):
 var stage=f.stage
 var child=f.point+stage.family.companion_offset(f.heading)
 var talking=f.mode in ["meet","heard"] and not review
 var key=stage.hours+(3 if stage.rain else 0)
 if weather_key!=key:
  weather_key=key
  offers.fill(-1)
 var view_yaw=2.64 if who!=2 else -2.48
 bounce.visible=talking
 greet_time-=dt
 if talking:
  bounce.light_energy=[.58,1.85,.95][stage.hours]
  stage.family.set_visible(false)
  _portrait(stage,paths[who].pos,view_yaw)
 for i in paths.size():
  var path=paths[i]
  var subject=talking and i==who
  if f.mode in ["walk","photo","wait","cross","meet","heard"] and dt>0.:
   var greet=greeting==i and greet_time>0. and near(f,i) and f.mode=="walk"
   path.advance(minf(dt,.14),g.s.day,g.s.time,stage.rain,f.point,child,subject or greet)
   if greet:path.gesture="wave"
  if near(f,i) and offers[i]<0 and f.mode=="walk":
   offers[i]=Book.choose(g.s,i,stage.hours,stage.rain,last[i],rng)
  var actor=actors[i]
  actor.body.visible=subject or (not talking and Vector2(stage.cam.position.x,stage.cam.position.z).distance_squared_to(path.pos)<pow(36.+stage.quality*14.,2.))
  stage.family.resident(actor,path,dt,subject,view_yaw)
 # A passer-by should never cut through the portrait or a resident's parcel.
 for npc in stage.family.crowd:
  if not npc.body.visible:continue
  var p=npc.body.position
  if talking and p.distance_squared_to(stage.cam.position)<16.:
   npc.body.visible=false
  else:
   for path in paths:
    if path.pos.distance_squared_to(Vector2(p.x,p.z))<.50:
     npc.body.visible=false
     break

func _portrait(stage,pos,yaw):
 var focus=Vector3(pos.x,1.26,pos.y)
 var cam=stage.cam
 cam.fov=36.
 cam.position=focus+Vector3(-sin(yaw)*2.56,.28,-cos(yaw)*2.56)
 cam.look_at(focus)
 if stage.lens_filter:stage.lens_filter.set_shader_parameter("focus_m",cam.position.distance_to(focus))
 # The family camera has its own line of sight. Recheck the portrait's,
 # including trunks near the lens that would cover the resident's face.
 var eye=Vector2(cam.position.x,cam.position.z)
 for pair in stage.trees:
  var hit=Geometry2D.get_closest_point_to_segment(pair[1],pos,eye)
  pair[0].visible=hit.distance_squared_to(pair[1])>.72 and eye.distance_squared_to(pair[1])>1.8
 if stage.reflection:
  stage.mirror.position=cam.position*Vector3(1,-1,1)
  stage.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  stage.mirror.fov=cam.fov

func _visit(g,f,i):
 var pos=paths[i].pos
 var lane=8.97 if pos.x>0. else -8.30
 var dir=-1. if pos.y>3.7 else 1.
 for d in [3.12,2.65,2.3,-3.12,-2.65]:
  var z=d*dir
  var angle=0. if z>0. else PI
  var spot=Vector2(lane,pos.y+z)-f.stage.family.companion_offset(angle)*.5
  if not f.stage.can_stand(spot,angle):continue
  greeting=i
  greet_time=3.5
  f.point=spot
  f.heading=angle
  f.reset_lens()
  f.stage.orbit=angle+.55*signf(pos.x*z)
  f.stage.zoom=4.7
  f.stage.elevation=.19
  f.show(g,"walk")
  f.stage.update(0.,spot,angle,false,true)
  update(g,f,0.)
  return
 g.notice("It's crowded. Give the neighbors a moment to move.")

func listen(g,f):
 g.speak(line.ask if f.mode=="meet" else line.answer)

func crossing_line(g,waiting):
 if g.sim.with_ruby():return WAIT_LINE if waiting else GO_LINE
 return "I'll wait for the walk signal." if waiting else "The cars have stopped. I can cross now."

func command(g,f,op):
 if f.mode=="walk" and op=="people":
  f.show(g,"people")
  return true
 if f.mode=="walk" and op=="cross" and curb(f):
  side=signf(f.point.x)
  f.stage.traffic.junction.request_walk()
  f.show(g,"wait")
  if not f.stroll.active():g.speak(crossing_line(g,true))
  return true
 if f.mode in ["meet","heard"] and op=="listen":
  listen(g,f)
  return true
 if f.mode=="heard" and review and op=="question":
  g.speak(line.ask)
  return true
 if f.mode=="heard" and op=="thanks":
  g.speak(line.thanks)
  return true
 var parts=op.split(":")
 if parts.size()!=2 or not parts[1].is_valid_int():return false
 var i=int(parts[1])
 if i<0:return false
 match parts[0]:
  "visit":
   if f.mode=="people" and i<paths.size():_visit(g,f,i)
  "recall":
   if f.mode=="people" and Book.found(g.s,i):
    event=i
    line=Data.dialogue(event,g.sim.with_ruby())
    who=line.who
    review=true
    fresh=false
    f.show(g,"heard")
    listen(g,f)
  "meet":
   if f.mode=="walk" and near(f,i) and offers[i]>=0:
    who=i
    event=offers[i]
    line=Data.dialogue(event,g.sim.with_ruby())
    greeting=-1
    options=[0,1,2]
    options.shuffle()
    wrong=-1
    review=false
    f.show(g,"meet")
    update(g,f,0.)
    listen(g,f)
  "pick":
   if f.mode=="meet" and i<options.size():
    if options[i]!=0:
     wrong=i
     return true
    fresh=Book.complete(g,event)
    if fresh:
     g.venues.emit_event(g,"coast_encounter",{"id":line.id,"resident":Data.PEOPLE[who].id,"day":g.s.day,"total":Book.count(g.s)})
    last[who]=event
    offers[who]=-1
    f.show(g,"heard")
    update(g,f,0.)
    listen(g,f)
  _:return false
 return true

func back(g,f):
 if f.mode not in ["meet","heard","people","wait","cross"]:return false
 var album=f.mode=="heard" and review
 review=false
 f.stage.traffic.assisted=false
 f.stage.cam.fov=f.stage.DEFAULT_FOV
 f.show(g,"people" if album else "walk")
 f.stage.update(0.,f.point,f.heading,false,true)
 update(g,f,0.)
 return true

func cross_tick(g,f,dt):
 var t=f.stage.traffic
 var j=t.junction
 var step=clampf(dt,0.,.14)
 f.heading=side*PI*.5
 var curb_pos=Vector2(CURB*side,STRIPES)-f.stage.family.companion_offset(f.heading)*.5
 if f.mode=="wait":
  f.point=f.point.move_toward(curb_pos,step*2.6)
  j.request_walk()
  if f.point!=curb_pos or not j.may_start() or t.occupied():return
  t.assisted=true
  f.show(g,"cross")
  f.stage.orbit=side*.56
  f.stage.elevation=.32
  f.stage.zoom=7.4
  if not f.stroll.active():g.speak(crossing_line(g,false))
 var target=Vector2(-curb_pos.x,curb_pos.y)
 f.point=f.point.move_toward(target,step*2.65)
 if f.point==target:
  t.assisted=false
  f.show(g,"walk")
  f.stage.orbit=-side*1.43
  f.stage.elevation=.09
  f.stage.zoom=5.9

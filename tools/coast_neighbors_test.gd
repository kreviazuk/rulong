extends "res://tools/coast_test.gd"

const OUT="res://output/coast_0214/"
const CHAT="screen/neighbors/"
const LILY=20
var neighbors
var conversations=[]

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.s.time=715.
 f=g.venues.coast
 g.venues.occurred.connect(record)
 f.open(g)
 await frame()
 neighbors=f.neighbors
 check(neighbors.paths.size()==18 and 1 not in neighbors.paths and 16 not in neighbors.paths,"Mia stays at the café, no duplicate or Ruby")
 check(neighbors.actors.size()<neighbors.paths.size(),"distant actors loaded lazily")
 check(g.room<0 and f.primary(g)=="cafe","terrace action intact")
 sidestep()
 await encounter()
 routines()
 check(g.sim.valid(g.s),"street conversation leaves valid solo progress")
 f.close(g)
 check(neighbors.actors.is_empty(),"street rigs released")
 g.queue_free()
 for i in 3:await process_frame
 print("Coast neighbors tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func record(_game,place,event,data):
 if event=="neighbor_chat":conversations.append([place,data.who])

func snap(label):
 if not visual:return
 for i in 8:await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

func approach(id,distance=.96):
 var p=neighbors.paths[id]
 var offset=Vector2(sin(p.facing),cos(p.facing))
 # Opposing shopfronts can each have a neighbor on their side of the lane.
 f.point=p.pos-offset*distance
 f.heading=p.facing+PI
 f.stage.orbit=f.heading+.65
 f.stage.zoom=4.7
 f.stage.elevation=.16
 f.stage.update(0.,f.point,f.heading,false,true)
 neighbors.update(g,f,0.)
 check(neighbors.nearby(f)==id and neighbors.label(id).contains(g.Life.PEOPLE[id]),"approach "+str(id))
 check(neighbors.actors.has(id) and neighbors.actors[id].body.visible,"visible rig "+str(id))

func sidestep():
 var p=neighbors.paths[11]
 var start=p.pos
 f.heading=0.
 f.point=start+Vector2(0,.68)
 for i in 8:neighbors.update(g,f,.04)
 check(p.pos.distance_to(f.point)>.9 and not f.stage._blocked(p.pos),"Daisy steps aside")
 f.point=f.STOPS[0][1]
 for i in 8:neighbors.update(g,f,.04)
 check(p.pos.is_equal_approx(start),"return to promenade")

func encounter():
 var n=g.venues.people.neighbors
 var p=neighbors.paths[LILY]
 var morning=p.pos
 g.activate(C+"neighbor:20")
 check(g.page==f.PAGE,"stale distant chat ignored")
 approach(LILY,1.88)
 var start=f.point
 var time=g.s.time
 var xp=g.s.xp
 await snap("neighbor_florist")
 await tap(C+"neighbor:20")
 check(g.page==n.PAGE and n.mode=="profile" and n.who==LILY and n.present(g),"street profile")
 check(n.stage!=n.indoor and n.stage.guest.actor.bone.size()==12,"street and profile share the café rig")
 await snap("neighbor_profile")
 await tap(CHAT+"go")
 check(g.page==n.PAGE and n.mode=="ask" and g.room<0 and g.auto_id<0,"chat without entering a building")
 g.time+=.3
 await tap(CHAT+"choose:0")
 g.activate(CHAT+"choose:1")
 check(n.mode=="result" and n.stage.stage_place=="florist" and n.place(g,LILY)=="library","midday conversation retains its setting")
 check(g.s.time==time+10 and g.s.xp==xp+5 and g.sim.greet(LILY)==3 and conversations==[["florist",LILY]],"one street reward and event")
 await snap("neighbor_answer")
 g.back()
 g.back()
 check(g.page==f.PAGE and f.mode=="walk" and f.point==start and g.room<0 and n.stage==n.indoor and n.stage.viewport==null,"return to same pavement")
 await frame()
 check(p.pos.distance_to(morning)<.2 and not p.route.is_empty(),"no teleport at noon")
 f.point=f.STOPS[0][1]
 var walked=false
 for i in 1400:
  neighbors.update(g,f,.1)
  if p.walking:walked=true
  if p.route.is_empty():break
 check(walked and p.pos==p.anchor and p.pos.distance_to(morning)>40.,"Lily walks to library")
 approach(LILY,1.88)
 await snap("neighbor_library")
 await tap(C+"neighbor:20")
 g.activate(CHAT+"go")
 check(n.mode=="profile" and n.finished(g) and conversations.size()==1,"same resident and daily limit across venues")
 g.back()
 check(g.page==f.PAGE and n.street_near.is_null(),"no stale proximity for the directory")
 g.s.day+=1
 check(n.has_memory(g,LILY),"next-day memory")

func routines():
 var d=f.stage.district
 var n=g.venues.people.neighbors
 var street_ok=true
 for day in [2,6,7,8]:
  g.s.day=day
  for minutes in [480.,720.,1080.]:
   g.s.time=minutes
   neighbors._schedule(g,d)
   for id in neighbors.paths:
    var p=neighbors.paths[id]
    var door=d.door(g.Life.KEY.find(n.place(g,id)))
    check(p.anchor.distance_to(door)<(20. if n.place(g,id)=="cafe" else 6.),"directory agreement "+str(id))
    check(d.entrance(p.anchor)==-1,"door left clear "+str(id))
    var old=p.pos
    for point in p.route+[p.anchor+p.stroll]:
     var count=maxi(1,ceili(old.distance_to(point)*4.))
     for i in count+1:
      var spot=old.lerp(point,float(i)/count)
      if f.stage._blocked(spot):
       if street_ok:printerr("Blocked path ",id," ",spot," ",old," to ",point)
       street_ok=false
       break
     old=point
    p.pos=p.anchor
    p.route.clear()
 check(street_ok,"weekday and weekend pedestrian lanes avoid buildings and obstacles")
 for id in neighbors.paths:approach(id)

extends "res://tools/coast_test.gd"

const OUT="res://output/coast_crowd/"
const D="screen/coast_passer/"
var crowd

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 print("Crowd test viewport: ",root.get_visible_rect().size)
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
 g.s.time=720.
 f=g.venues.coast
 f.preview=0
 f.open(g)
 await frame()
 crowd=f.neighbors.crowd
 check(f.primary(g)=="cafe" and f.neighbors.paths.size()==18,"café and original residents still present")
 check(crowd.people.size()==124 and check_space()>=3,"opening promenade has pedestrians")
 routes()
 await explore()
 f.close(g)
 check(crowd.active.is_empty() and crowd.pool.is_empty(),"release pooled characters")
 g.queue_free()
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast crowd tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

func snap(label):
 if not visual:return
 for i in 4:await frame()
 check(root.get_texture().get_image().save_png(OUT+label+".png")==OK,"capture "+label)

func routes():
 for i in crowd.LOOPS.size():
  var loop=crowd.LOOPS[i]
  var bad=[]
  for step in ceili(crowd.perimeter(loop)*8.):
   var p=crowd.sample(loop,step*.125)
   if p.x<8. or f.stage._blocked(p) or f.stage.district.entrance(p)>=0:bad.append(p)
  if not bad.is_empty():print("blocked loop ",i," from ",bad.front()," to ",bad.back()," size ",bad.size())
  check(bad.is_empty(),"clear pavement and doorways for loop "+str(i))
  check(crowd.sample(loop,0.).is_equal_approx(crowd.sample(loop,crowd.perimeter(loop))),"closed loop "+str(i))

func visit(p,angle=0.):
 f.point=p
 f.heading=angle
 f.stage.orbit=angle
 f.stage.update(0.,f.point,angle,false,true)
 f.neighbors.update(g,f,0.)

func check_space():
 check(crowd.pool.size()<=crowd.CAP[f.quality],"rig limit")
 var seen=[]
 for id in crowd.active:
  var actor=crowd.active[id]
  if not actor.body.visible:continue
  var p=crowd.people[id].pos
  check(not f.stage._blocked(p) and p.x>=8.,"visible on pavement")
  check(p.distance_squared_to(f.point)>=.52,"leaves room for Alex")
  for other in seen:check(p.distance_squared_to(other)>=.52,"no stacking")
  seen.append(p)
 return seen.size()

func explore():
 await snap("promenade")
 visit(Vector2(45,40),-PI*.5)
 check(check_space()>0,"walkers reach the pier")
 await snap("south_pier")
 for p in [Vector2(9.,0.),Vector2(32.,-16.5),Vector2(68.,-18.),Vector2(104.,-48.),Vector2(140.,-86.)]:
  visit(p,-PI*.5)
  check(check_space()>0,"pedestrians in district "+str(p))
  for tick in 20:f.neighbors.update(g,f,.05)
  check_space()
 visit(Vector2(32.,-16.5),-PI*.5)
 await snap("lunch")
 var busy=crowd.active.size()
 g.s.time=1350.
 f.preview=2
 f.sync_light(g)
 visit(f.point,-PI*.5)
 check(crowd.active.size()<busy and crowd.density<20,"late-night streets quiet down")
 await snap("rainy_night")
 g.s.time=720.
 f.preview=0
 f.sync_light(g)
 visit(f.point,-PI*.5)
 check(crowd.density==100 and crowd.traffic(720,true)<100 and crowd.traffic(720,false)>crowd.traffic(600,false),"lunch and rain")
 await encounter()
 await commute()

func commute():
 g.s.time=480.
 var jogged=false
 for quality in [0,2]:
  f.quality=quality
  f.rebuild(g)
  # With the automatic render loop disabled, draw each new sky before closing it.
  if visual:await frame()
  visit(Vector2(32.,-16.5),-PI*.5)
  var paints=[]
  for actor in crowd.pool:
   var mesh=actor.body.find_children("*","MeshInstance3D",true,false)[0]
   var colour=mesh.material_override.get_shader_parameter("street_coat")
   check(colour.a==1. and colour not in paints,"distinct street coats")
   paints.append(colour)
  for j in 48:
   f.neighbors.update(g,f,.05)
   if j%12==0:check_space()
   for id in crowd.active:
    var p=crowd.people[id]
    if p.jogger and p.walking and crowd.active[id].body.visible:
     jogged=jogged or absf(crowd._speed(p))>2.
  check(crowd.pool.size()<=crowd.CAP[quality],"bounded after quality change")
 check(jogged,"morning joggers")
 await snap("morning")

func encounter():
 var id=-1
 # Seek the first available local. This avoids hard coding a camera-dependent
 # actor index while exercising priority with shop staff nearby.
 for candidate in crowd.active.keys():
  var p=crowd.people[candidate].pos
  for offset in [Vector2(0,1.65),Vector2(1.65,0)]:
   if f.stage._blocked(p+offset):continue
   visit(p+offset,atan2(offset.x,offset.y))
   if f.primary(g)=="passer:"+str(candidate):
    id=candidate
    break
  if id>=0:break
 check(id>=0,"found an approachable pedestrian")
 if id<0:return
 var op="passer:"+str(id)
 var start=f.point
 var angle=f.heading
 var dialogue=crowd.dialogue
 # Nearby models stay in the pool when the camera turns away, but an
 # offscreen pedestrian should no longer own the action button.
 var view=f.stage.cam.transform
 f.stage.cam.rotate_y(PI)
 check(crowd.nearby(f)=="","no greeting outside the view")
 g.activate(C+op)
 check(g.page==f.PAGE,"turning away cancels a stale greeting")
 f.stage.cam.transform=view
 f.guide.destination=1
 check(f.primary(g)=="stop" and crowd.nearby(f)=="","guidance takes precedence")
 g.activate(C+op)
 check(g.page==f.PAGE,"no passer interaction while navigating")
 f.guide.clear()
 await snap("greeting")
 var state=g.s.duplicate(true)
 await tap(C+op)
 check(g.page==dialogue.PAGE and dialogue.actor==crowd.active[id],"street portrait uses same person")
 if g.page!=dialogue.PAGE:return
 var pos=crowd.people[id].pos
 await snap("question")
 await tap(D+"listen")
 await tap(D+"cn")
 check(dialogue.cn!=g.s.cn,"caption toggle stays local")
 await tap(D+"cn")
 g.activate(D+"pick:17")
 check(not dialogue.wrong and not dialogue.done,"bad command ignored")
 await tap(D+"pick:"+str(1-dialogue.correct))
 check(dialogue.wrong and not dialogue.done,"retry after hint")
 await snap("hint")
 await tap(D+"pick:"+str(dialogue.correct))
 check(dialogue.done and not dialogue.wrong,"accept matching answer")
 g.activate(D+"pick:"+str(1-dialogue.correct))
 check(dialogue.done and not dialogue.wrong,"stale answer inert")
 await snap("answer")
 await tap(D+"repeat")
 await tap(D+"leave")
 check(g.page==f.PAGE and f.stage.family.show_pair and dialogue.actor==null,"return to street")
 check(f.point==start and f.heading==angle and pos==crowd.people[id].pos,"world held during encounter")
 check(g.s==state and g.sim.valid(g.s),"free conversation leaves save and time alone")
 g.activate(C+op)
 check(g.page==dialogue.PAGE,"tap again still works")
 g.back()
 check(g.page==f.PAGE and f.stage.family.show_pair and dialogue.actor==null,"cancel conversation")
 visit(f.STOPS[0][1])
 g.activate(C+op)
 check(f.primary(g)=="cafe" and g.page==f.PAGE,"stale distant action ignored")
 visit(Vector2(8.35,-29.))
 check(f.primary(g)=="cross","street crossing takes priority")
 visit(f.stage.district.door(4))
 check(f.primary(g)=="door:4","door takes priority")
 visit(f.neighbors.paths[20].pos)
 check(f.primary(g)=="neighbor:20","friendship takes priority")
 for i in range(10):
  var item=dialogue.MEETINGS[i]
  check(item.size()==5 and item[1][0]!=item[2][0] and not item[4].is_empty(),"question "+str(i))
  for j in 4:
   check(item[j].size()==2 and not item[j][0].is_empty() and not item[j][1].is_empty(),"bilingual "+str(i))
   if j in [1,2]:
    check(g.FONT.get_string_size(item[j][0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<=367,"answer fits "+str(i))

extends "res://tools/coast_test.gd"

# Godot --headless --script res://tools/breakwater_test.gd -- --smoke --coast
# Add --visual on a display for dialogue photos in the isolated user directory.
const Story=preload("res://scripts/features/breakwater/story.gd")
const LifeClass=preload("res://scripts/life.gd")
const B="screen/breakwater/"
var b

func photo(label):
 if not visual:return
 for i in 3:await frame()
 var path="user://breakwater-"+str(OS.get_process_id())+"-"+label+".png"
 check(root.get_texture().get_image().save_png(path)==OK,"photo "+label)
 print(ProjectSettings.globalize_path(path))

func framing():
 # The camera keeps the face and costume in the free half of the street.
 var stage=f.stage
 var body=b.cast.actor if b.scene<3 else stage.mia.body
 var free=g.view.x-b.UI.WIDTH-g.margin-8
 var clear=is_instance_valid(body) and body.visible
 var center=Vector2.ZERO
 for height in [1.02,1.4,1.87]:
  var point=body.global_position+Vector3.UP*height
  var pixel=stage.cam.unproject_position(point)*g.view/Vector2(stage.viewport.size)
  if not stage.cam.is_position_in_frustum(point) or pixel.x<42 or pixel.x>free-42 or pixel.y<8 or pixel.y>g.view.y-8:clear=false
  if height==1.4:center=pixel
 check(clear,"actor "+str(b.scene)+" framed at "+str(center)+" in "+str(g.view))
 var fits=true
 for i in g.hitboxes.size():
  var hit=g.hitboxes[i]
  if not Rect2(Vector2.ZERO,g.view).encloses(hit[0]):fits=false
  for j in i:
   if hit[0].intersects(g.hitboxes[j][0]):fits=false
 check(fits,"controls remain separate for "+str(b.scene))

func fits_text(line):
 var rows=b.UI._rows(g,line[0],20,478,false)
 var rows_zh=b.UI._rows(g,line[1],16,478,true)
 return rows.size()*26+rows_zh.size()*21+6<=146

func branches():
 var results={}
 for i in 8:
  var life=LifeClass.new(false)
  life.choose_start("solo")
  var start=life.s.xp
  check(Story.step(life.s)==0 and Story.market_bonus(life.s)==0,"unchanged old life")
  check(not Story.choose(life,1,0) and not Story.choose(life,0,3),"reject early and invalid choices")
  for k in 3:
   check(fits_text(Story.intro(life.s)),"intro text fits")
   check(Story.choose(life,k,(i>>k)&1),"choice "+str(k))
   check(fits_text(Story.reaction(life.s)),"reply text fits")
   check(not Story.choose(life,k,0),"reject duplicate "+str(k))
   check(life.valid(JSON.parse_string(JSON.stringify(life.s))),"JSON roundtrip")
  check(fits_text(Story.ending(life.s)) and fits_text(Story.memory(life.s)),"memory and ending text fit")
  results[Story.ending(life.s)[0]]=true
  check(life.s.xp==start+Story.XP and Story.market_bonus(life.s) in [2,3,4],"single award")
  check(not Story.due(life.s) and not Story.visit(life),"no same day gift")
  check(life.sleep_at(3) and Story.due(life.s),"next day")
  var before=life.greet(1)
  var drinks=life.s.coffee
  check(Story.visit(life) and not Story.visit(life),"single visit")
  check(life.s.coffee==drinks+1 and life.greet(1)==before+3 and Story.revisited(life.s),"Mia remembers")
  check(life.valid(JSON.parse_string(JSON.stringify(life.s))),"visited save")
 check(results.size()==4,"four distinct outcomes")
 for bad in [null,{},{"choices":[0.5]},{"choices":[0,1,2]},{"choices":[0,1,0,0]},{"choices":[1],"settled":1},{"choices":[1,1,1],"settled":2},{"choices":[1,1,1],"settled":1,"visited":1}]:
  var copy=g.s.duplicate(true)
  copy.extensions[Story.KEY]=bad
  check(not Story.valid(copy) and not g.sim.valid(copy),"bad record rejected")

func walk(index):
 var distance=0.
 var largest=0.
 for i in 2400:
  if g.page==b.PAGE or f.guide.destination<0:break
  var old=f.point
  f.tick(g,.06)
  b.tick(g,.06)
  distance+=old.distance_to(f.point)
  largest=maxf(largest,old.distance_to(f.point))
 await frame()
 print("Leg ",index," walked=",distance," arrival=",f.point," page=",g.page," scene=",b.scene)
 check(distance>20. and largest<.43 and f.guide.destination<0,"continuous walk to "+str(index))
 check(g.page==b.PAGE and b.scene==index,"open conversation on arrival")
 if g.page==b.PAGE and b.scene==index:framing()
 return g.page==b.PAGE and b.scene==index

func journey():
 if not g.language.chinese:g.toggle_language()
 await frame()
 print("Logical viewport ",g.view," screen ",root.size)
 check(b.near(g) and b.speaker(g)!="" and b.anchor()!=Vector3.ZERO,"Rook at cafe")
 await photo("cafe")
 f.menu(g)
 await tap(C+"breakwater")
 check(g.page==b.PAGE and b.mode=="talk","clock entry")
 if g.page!=b.PAGE:return
 await frame()
 framing()
 await photo("rook")
 await tap(B+"back")
 check(g.page==f.PAGE and f.mode=="walk" and Story.step(g.s)==0,"leave before decision")
 check(is_equal_approx(f.stage.cam.fov,f.stage.DEFAULT_FOV) and f.stage.family.show_pair,"restore street camera")
 await frame()
 check(f.action(g)=="cafe" and g.hitboxes.size()==2,"cafe entrance remains free")
 f.point=f.point.lerp(b._at(f,0),.72)
 f.stage.update(0.,f.point,f.heading,false,true)
 await frame()
 check(f.stage.district.contains(f.point) and f.action(g)=="breakwater" and g.hitboxes.size()==2,"one nearby action beside Rook")
 await tap(C+"breakwater")
 check(g.page==b.PAGE and b.mode=="talk","speak to the actor from the pavement")
 if g.page!=b.PAGE:return
 await tap(B+"choose:0")
 await tap(B+"route")
 g.held.left=1
 await frame()
 g.held.clear()
 check(f.guide.destination<0 and b.route<0 and g.page==f.PAGE,"steering cancels route")
 b.open(g)
 if not await walk(1):return
 await tap(B+"hints")
 await photo("vera")
 await tap(B+"choose:1")
 await photo("evidence")
 await tap(B+"route")
 if not await walk(2):return
 await photo("holt")
 await tap(B+"choose:1")
 await tap(B+"ending")
 check(Story.outcome(g.s)==3 and Story.market_bonus(g.s)==4,"cooperative market")
 await photo("verdict")
 await tap(B+"back")
 await frame()
 check(f.action(g)=="harbor:foodtruck","normal food truck still accessible")
 check(is_equal_approx(f.stage.cam.fov,f.stage.DEFAULT_FOV),"pier camera restored")
 var pos=f.point
 f.menu(g)
 await tap(C+"breakwater")
 await frame()
 check(g.page==b.PAGE and b.mode=="memory" and f.guide.destination<0 and f.point==pos,"same-day journal opens in place")
 await tap(B+"back")
 check(g.page==f.PAGE and f.point==pos and f.action(g)=="harbor:foodtruck","leave journal on the pier")
 check(g.sim.sleep_at(3) and Story.due(g.s),"visit available tomorrow")
 b.open(g)
 if not await walk(3):return
 await photo("thanks")
 await tap(B+"visit")
 check(Story.revisited(g.s) and b.mode=="thanks","coffee and affinity")
 await tap(B+"back")
 check(is_equal_approx(f.stage.cam.fov,f.stage.DEFAULT_FOV) and f.stage.family.show_pair,"restore after Mia")
 var restored=LifeClass.new(true,slot,true)
 check(restored.source=="primary" and Story.revisited(restored.s) and Story.market_bonus(restored.s)==4,"restored after disk save")
 check(not Story.visit(restored) and restored.s.coffee==g.s.coffee,"reopen does not duplicate gift")
 check(g.sim.valid(g.s),"main life valid after journey")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args and DisplayServer.get_name()!="headless"
 # The dummy display ignores --resolution and starts as a 64×64 square.
 if DisplayServer.get_name()=="headless":
  root.size=Vector2i(1024,768) if "--tablet" in args else Vector2i(1544,696)
  await process_frame
 slot="user://qa-pier-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".writing",".bak"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=LifeClass.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 b=g.venues.breakwater
 for i in 3:await frame()
 check(b!=null and g.testing and g.sim.saved,"registered in coastal life")
 if b!=null:
  branches()
  await journey()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 for suffix in ["",".writing",".bak"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
 print("Breakwater: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

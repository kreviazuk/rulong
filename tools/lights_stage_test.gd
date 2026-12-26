extends SceneTree
# Run with --headless --audio-driver Dummy -s tools/lights_stage_test.gd -- --smoke
const Stage=preload("res://scripts/features/lights/hearth_stage.gd")
const Plan=preload("res://scripts/features/lights/build_plan.gd")
var stage=Stage.new()
var checks=0
var failed=0
var visual=false

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label)
 return ok

func _init():run.call_deferred()

func capture(label):
 if not visual:return
 await process_frame
 RenderingServer.force_draw(false)
 await process_frame
 RenderingServer.force_draw(false)
 var img=stage.texture().get_image()
 check(img!=null and img.get_size()==Vector2i(1420,716) and img.save_png("user://hearth_"+label+".png")==OK,"render "+label)
 print("Rendered ",ProjectSettings.globalize_path("user://hearth_"+label+".png"))

func person(key,id,age,x,y,pose="idle",target=-1):
 return {"key":key,"id":id,"age":age,"x":float(x),"y":float(y),"pose":pose,"target":target,"active":key=="alex"}

func run():
 var args=OS.get_cmdline_user_args()
 if not "--smoke" in args:
  quit(2)
  return
 visual="--visual" in args
 var home=Plan.create(0)
 var people=[person("alex",0,27,4,2),person("partner",1,30,5,1),person("kid",16,8,3,3)]
 var decor={"theme":0,"turns":{},"locks":{},"pet":1,"plants":3}
 var before=home.duplicate(true)
 stage.start(root)
 stage.sync(home.cells,0,people,decor,565.,.05)
 check(stage.viewport.own_world_3d,"private stage")
 check(stage.texture()!=null and stage.furniture.size()>10,"live room")
 for i in 54:
  var p=stage.project(i)
  check(stage.cell_at(p)==i,"touch tile "+str(i))
  check(Rect2(Vector2.ZERO,Stage.SIZE).has_point(p),"tile in frame "+str(i))
 for p in people:
  var body=stage.party.actors[p.key]
  check(stage.actor_at(stage.room.camera.unproject_position(body.head)*.5)==p.key,"actor pick "+p.key)
 for i in stage.furniture:
  var unit=stage.furniture[i]
  var projected=stage.room.camera.unproject_position(unit.global_transform*unit.get_aabb().get_center())*.5
  check(stage.furniture_at(projected)==i,"furniture pick "+str(i))
 var shell=stage.world.mesh
 await capture("morning")
 stage.set_zoom(true)
 stage.sync(home.cells,0,people,decor,565.,.05)
 await capture("portrait")
 check(stage.cell_at(stage.project(22))==22,"camera follow")
 stage.set_zoom(false)
 people[0].pose="work"
 people[0].target=6
 people[0].x=6
 people[0].y=1
 people[1].pose="sit"
 people[1].target=5
 people[2].pose="sleep"
 people[2].target=1
 for i in 65:stage.sync(home.cells,0,people,decor,1230,.033)
 check(stage.world.mesh==shell,"stationary scenery")
 check(stage.lamps.size()>0 and stage.lamps[0].visible,"night lighting")
 check(stage.party.pet.position.distance_to(Stage.place(Plan.ENTRY))>.1,"pet taking a walk")
 await capture("night")
 var actor=stage.party.actors.alex.actor
 people[0].pose="walk"
 people[0].target=-1
 var phase=actor.phase
 people[0].x=5.75
 stage.sync(home.cells,0,people,decor,596,.035)
 check(actor.phase!=phase,"stride")
 people[0].pose="idle"
 decor.pet=2
 decor.theme=2
 decor.turns["56"]=1
 decor.locks["22"]="alex"
 stage.sync(home.cells,1,people,decor,1090,.035)
 check(stage.world.mesh!=shell,"switch floor")
 check(is_equal_approx(stage.furniture[2].rotation.y,-PI*.5),"rotated bed")
 await capture("loft")
 check(home==before,"display never edits a blueprint")
 var gallery=Plan.create(0)
 for i in 54:gallery.cells[i][1]=i+1 if i<32 else 0
 decor.theme=3
 stage.sync(gallery.cells,0,[],decor,522.,.05)
 for i in 32:
  if check(stage.furniture.has(i),"fixture "+str(i)):
   var unit=stage.furniture[i]
   var bounds=unit.global_transform*unit.get_aabb()
   check(bounds.size.x>0 and bounds.size.z>0 and bounds.size.x<2.22 and bounds.size.z<2.22,"fitted "+str(i))
 await capture("catalog")
 for id in [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]:
  people=[person("alex",id,20,4,4)]
  decor.style=[2,2,1,3]
  stage.sync(home.cells,2,people,decor,565.,.05)
  check(stage.party.actors.alex.actor.rig.get_bone_count()>=12,"animated "+str(id))
 var stage_ref=weakref(stage.viewport)
 stage.clear()
 stage.clear()
 await process_frame
 check(stage_ref.get_ref()==null and stage.texture()==null,"stage released")
 print("Lights stage: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

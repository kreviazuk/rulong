extends SceneTree
const Stage=preload("res://scripts/features/playhouse_stage.gd")
var stage
var g
var visual=false
var checks=0
var errors=0

func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",label)
func snap(label):
 if not visual:return
 stage.tick(g,.052)
 for frame in 2:
  await process_frame
  RenderingServer.force_draw(false)
 var pic=stage.viewport.get_texture().get_image()
 check(pic.save_png("res://output/theatre_stage_"+label+".png")==OK,"snapshot")
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts and DisplayServer.get_name()!="headless"
 var data=JSON.parse_string(FileAccess.get_file_as_string("res://data/plays.json"))
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g._process(.03)
 await process_frame
 var before=g.s.duplicate(true)
 var cam=root.get_camera_3d()
 var child_count=g.get_child_count()
 stage=Stage.new()
 var v=null
 for id in Stage.THEMES:
  var list=[]
  if "--first" in opts and id!="meadow":continue
  for cue in data[id].cues:list.append(cue.item)
  var spots={}
  stage.compose(g,id,list,spots)
  if v==null:v=stage.viewport
  check(stage.viewport==v and v.own_world_3d and v.find_world_3d()!=g.get_world_3d(),id+" own viewport")
  check(stage.theme_id==id and stage.collection.size()==3 and stage.seats.size()==0,"ready")
  for i in 3:
   var center=stage.b.camera.unproject_position(stage.seat_center(i))/Vector2(v.size)
   check(center.distance_to(Vector2(.22+.28*i,.78))<.01,"projected pad "+str(center))
  for obj in stage.collection.values():check(not obj.node.visible,"empty stage")
  var still=stage.puppet.transform
  for i in 10:stage.tick(g,.045)
  check(stage.puppet.transform.is_finite() and stage.puppet.transform!=still,"moving paper sets")
  if id=="meadow":await snap("empty")
  var scenery=stage.decorations
  for cue in data[id].cues:
   stage.compose(g,id,list,spots,cue.item)
   check(stage.collection[cue.item].node.visible and stage.seats==spots,"held")
   check(stage.collection[cue.item].size>0 and stage.collection[cue.item].node.position.is_finite(),"held transform")
   if id=="meadow" and spots.is_empty():await snap("held")
   spots[cue.item]=int(cue.spot)
   stage.compose(g,id,list,spots)
   for i in 16:stage.tick(g,.047)
   check(stage.seats==spots and stage.selected_id=="" and stage.decorations==scenery,"reuse")
   for name in spots:
    var part=stage.collection[name]
    check((part.node.transform*part.foot).distance_to(stage.seat_center(spots[name]))<.044,"placement")
    check(part.shadow.visible and part.node.visible,"prop contact shadow")
   check(root.get_camera_3d()==cam and not stage.complete,"isolated")
  await snap(id)
  stage.compose(g,id,list,spots,"",true)
  for i in 11:stage.tick(g,.04)
  check(stage.complete and stage.confetti.visible,"confetti")
  if id=="meadow":await snap("curtain_call")
  stage.compose(g,id,list,{},"")
  check(not stage.confetti.visible and stage.seats.is_empty() and spots.size()==3,"reset")
 var saved_stage=stage.boards_mesh
 stage.release()
 stage.release()
 stage.compose(g,"meadow",["socks","shoes","teddy"],{},"shoes")
 check(stage.boards_mesh==saved_stage and stage.collection.shoes.node.visible,"reopen and reuse scenery")
 stage.compose(g,"meadow",["book","apple","bag"],{"book":2})
 check(stage.collection.size()==3 and not stage.collection.has("shoes") and stage.collection.book.slot==2,"replace props")
 stage.release()
 check(g.get_child_count()==child_count and stage.viewport==null and root.get_camera_3d()==cam,"release")
 check(g.s==before,"no state changes")
 print("Playhouse stage tests: ",checks," checks, failures=",errors)
 quit(mini(errors,1))

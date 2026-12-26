extends SceneTree
# This uses the actual coast stage and guide, with no disk-backed life slot.
const Stage=preload("res://scripts/features/coast_stage.gd")
const Guide=preload("res://scripts/features/coast_guide.gd")
const Landmarks=preload("res://scripts/features/lights/landmarks.gd")
const Town=preload("res://scripts/features/lights/town.gd")
var failed=0
var checks=0

class TestWorld extends Node:
 var view=Vector2(1544,696)
 var sim
 var s={"extensions":{},"time":480.}
 var point=Vector2(9,0)
 var stage
 func with_ruby():return false
 func is_solo():return false

func check(value,label):
 checks+=1
 if not value:
  failed+=1
  printerr("FAIL ",label)
 return value

func _init():run.call_deferred()

func count_pieces(node):
 var count=0
 if node is MultiMeshInstance3D:count=node.multimesh.instance_count
 for child in node.get_children():count+=count_pieces(child)
 return count

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var g=TestWorld.new()
 g.sim=g
 root.add_child(g)
 var f=Landmarks.new()
 var guide=Guide.new()
 g.stage=Stage.new()
 g.stage.compose(g,0)
 var stage=g.stage
 stage.daylight(0,false)
 var old_obstacles=stage.obstacles.duplicate(true)
 var old_walls=stage.clip_boxes.duplicate()
 var old_children=stage.get_child_count()
 var original=g.s.duplicate(true)
 f.sync(g,g)
 check(f.levels==Landmarks.EMPTY and stage.get_child_count()==old_children and g.s==original,"old slot unchanged")
 check(Town.PROJECTS.size()==Landmarks.DESTINATIONS.size(),"six locations")
 var levels=Landmarks.EMPTY.duplicate()
 g.s.extensions.lights={"town":{"projects":levels}}
 var objects=[]
 for i in 6:
  levels[i]=1
  f.sync(g,g)
  if not check(is_instance_valid(f.plots[i]),"build "+str(i)):continue
  var prev=f.plots[i]
  var amount=count_pieces(prev)
  check(amount>18,"geometry for level one "+str(i))
  check(not f.lamps[i].visible,"daylight "+str(i))
  f.sync(g,g)
  check(f.plots[i]==prev,"stable node at same level")
  levels[i]=2
  f.sync(g,g)
  check(not is_instance_valid(prev) and count_pieces(f.plots[i])>amount,"replace on upgrade "+str(i))
  for j in objects.size():check(objects[j]==f.plots[j],"unrelated scenery retained")
  objects.append(f.plots[i])
 check(stage.obstacles==old_obstacles and stage.clip_boxes==old_walls,"existing collision shapes")
 check(f.watch.size()==2 and f.boats.size()==2,"working hands and both boats")
 var before_time=f.watch[0].rotation.z
 var before_tide=f.boats[0].position.y
 g.s.time=1219.
 g.point=Vector2(-35.,-48.)
 stage.seconds+=.64
 stage.daylight(2,false)
 f.sync(g,g)
 check(is_equal_approx(f.watch[1].rotation.z,-19.*TAU/60.) and f.watch[0].rotation.z!=before_time,"new time on dial")
 check(f.boats[0].position.y!=before_tide and f.lamps[1].visible,"pier motion and lantern")
 guide._build(stage)
 # Crosswalk traversal is traffic controlled and intentionally outside A*.
 var curb=guide._nearest(Guide.CROSS)
 check(not guide.grid.get_id_path(guide._nearest(Vector2(9.,0.)),curb).is_empty(),"cafe to crossing")
 for i in 6:
  var goal=guide.goal(stage.district,f.DESTINATIONS[i])
  var target=guide._nearest(goal)
  var start=guide._nearest(Vector2(signf(goal.x)*Guide.CROSS.x,Guide.CROSS.y))
  check(not stage._blocked(goal) and not guide.grid.get_id_path(start,target).is_empty(),"accessible goal "+str(i))
  g.point=goal
  var view=[[.05,.13,8.3],[1.37,.12,6.],[0.,.19,8.85],[0.,.19,8.85],[PI,.19,8.85],[0.,.19,8.85]][i]
  stage.orbit=view[0]
  stage.elevation=view[1]
  stage.zoom=view[2]
  f.sync(g,g)
  stage.update(.01,g.point,stage.orbit,false,true)
  check(f.lamps[i].visible,"lamp at arrival "+str(i))
  var center=f.plots[i].to_global([Vector3(0,4,0),Vector3(0,1,-3),Vector3(0,3.63,3.),Vector3(0,4.51,2.6),Vector3(3.5,1.41,3.7),Vector3(0,3.3,3.96)][i])
  var high=f.plots[i].to_global([Vector3(0,4.812,.28),Vector3(0,3.72,-3.53),Vector3(-2.2,4.98,2.95),Vector3(-2.331,4.986,2.358),Vector3(3.5,4.92,3.07),Vector3(3.59,4.58,3.96)][i])
  check(stage.cam.is_position_in_frustum(high),"crest framed at guide arrival "+str(i))
  check(stage.cam.is_position_in_frustum(center),"visible from guide arrival "+str(i))
  check(stage.cam.is_position_in_frustum(Vector3(goal.x,1.08,goal.y)),"player in frame "+str(i))
 check(not f.lamps[0].visible and not f.lamps[1].visible,"distant fixtures off")
 check(f.levels==levels,"levels stable")
 g.s=original
 f.sync(g,g)
 check(stage.get_child_count()==old_children and f.levels==Landmarks.EMPTY,"leave old coast unchanged")
 for obj in objects:check(not is_instance_valid(obj),"release each attachment")
 g.s.extensions.lights={"town":{"projects":JSON.parse_string(JSON.stringify(levels))}}
 f.sync(g,g)
 check(f.levels==levels,"JSON levels restored")
 f.clear()
 f.clear()
 check(stage.get_child_count()==old_children and f.watch.is_empty() and f.boats.is_empty(),"idempotent release")
 stage.release()
 g.queue_free()
 for i in 3:await process_frame
 print("Lights landmarks: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

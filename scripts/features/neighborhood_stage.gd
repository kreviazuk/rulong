extends "res://scripts/features/coast_neighbor_portrait.gd"

# A small two-person diorama, using the same motion and skeleton as the street.
# The window trim varies by host. For vows, a garland replaces the curtains.
func _place(_g,place):
 if is_instance_valid(building):
  building.visible=false
  building.queue_free()
 building=Node3D.new()
 scene.add_child(building)
 stage_place=place
 var accent=["359388","7086ae","d78476","ad6990"][host%4]
 _box(building,0,1.8,-1.82,6.,3.6,.12,"ffedc5")
 _box(building,0,.5,-1.69,5.,1.,.1,accent)
 _box(building,0,1.,-1.59,5.,.07,.13,"bb7648")
 _box(building,0,1.91,-1.65,2.81,1.75,.046,"91d6e4")
 _box(building,0,1.21,-1.57,2.81,.37,.046,"3997a2")
 _shape(building,2,Vector3(.73,2.24,-1.56),Vector3(.19,.19,.021),"ffd68e",true)
 for i in range(-1,2):
  _box(building,i*1.38,1.93,-1.5,.062,1.78,.06,"fff4db")
 for y in [1.06,2.61,2.78]:_box(building,0,y,-1.49,2.8,.078,.09,"fff4db")
 for side in [-1,1]:
  for i in 3:
   _box(building,side*(1.33+.13*i),1.97,-1.39+.056*(i%2),.19,1.9,.11,accent)
  _box(building,side*1.44,1.55,-1.29,.41,.09,.07,"edaf69")
 for i in range(-9,10):
  var h=2.39+.0038*i*i
  _shape(building,2,Vector3(i*.156,h,-1.16),Vector3(.038,.038,.038),"ffd58e",true)
 if place!="florist":return
 for i in 25:
  var a=i*PI/24.
  var p=Vector3(1.35*cos(a),1.06+1.27*sin(a),-.62)
  _shape(building,2,p,Vector3(.134,.134,.113),"34796a")
  for k in 5:
   var at=p+Vector3(.061*cos(k*TAU/5.),.061*sin(k*TAU/5.),.106)
   _shape(building,2,at,Vector3(.049,.049,.041),"f0888c" if i%2 else "fffaf0")
  _shape(building,2,p+Vector3(0,0,.133),Vector3(.05,.05,.029),"ffbd49")
 for side in [-1,1]:_box(building,side*1.35,.56,-.62,.11,1.1,.11,"ca8051")

var host=-1
var child_actor
func show_pair(g,id,action,done):
 var entry=preload("res://scripts/features/neighborhood_book.gd")
 var family=entry.family(g.s)
 var family_scene=family.get("who")==id
 var item=entry.ACTIVITIES[action][6] if action!="" else "food_juice"
 var kids=family_scene and entry.child_at_home(g.s) and (action in entry.KIDS or action=="birth" or action=="")
 host=id
 compose(g,"florist" if action=="wed" else "home",id,"" if kids else item,done)
 if kids and child_actor==null:
  var skin=guest.actor.body.find_children("*","MeshInstance3D",true,false)[0].material_override
  child_actor=motion._spawn(scene,load(Motion.ACTORS+"mini_ruby.glb"),"ruby",skin)
  child_actor.body.position=Vector3(0,.014,.42)
  child_actor.body.rotation.y=PI
 if child_actor!=null:
  child_actor.body.visible=kids
  child_actor.body.scale=Vector3.ONE*clampf(.61+entry.child_age(g.s)*.03,.61,1.09)

func _pose():
 super._pose()
 if child_actor!=null and child_actor.body.visible:
  motion._pose(child_actor,0.,true,true,.22*sin(moment*1.72),.083*sin(moment*3.1))

func release():
 child_actor=null
 super.release()

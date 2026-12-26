extends "res://scripts/features/lights/live_stage.gd"

# The island chart stays fixed for touch tracing. Place its light points at
# different depths along the same sightlines, above the live campfire.
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var team
var pair=[]

func build(g,who):
 view.transparent_bg=true
 ortho(10.,Vector3(0,0,15))
 var p=painter()
 team=Family.new()
 pair=[]
 p.tube(-3.16,-4.08,0.,.21,2.24,"8a4336",90.)
 for x in [-4.28,-2.04]:p.tube(x,-4.08,0,.159,.036,"d28c4a",90.)
 put("bench",p)
 for i in 2:
  var m=team._new_actor(room,{"key":"stars"+str(i),"id":0 if not i else who,"age":g.sim.Daily.age(g.s) if not i else 26},Family.Wardrobe.read(g.s))
  m.yaw=.35 if not i else -.31
  pair.append(m)
 for j in 4:
  p.oval(0,.26,0,.127,.284,.129,"ffa440" if j%2 else "ffc75c")
  put(j,p,Vector3(-5.12+cos(j*1.5)*.19,-3.81,sin(j*1.5)*.21))
 p.oval(0,0,0,.146,.146,.146,"ffd66b")
 put("bead",p).visible=false
 for i in 9:copy("star"+str(i),"bead")
 finish(p)

func show(g,f):
 var who=int(f.record.who if f.mode=="story" else f.trip.get("who",1))
 if begin(who,Rect2(0,0,1000,500)):build(g,who)
 team.animation.clock=g.time
 for i in 2:
  var m=pair[i]
  team._move(m,{"x":2.+i*.43,"y":2.5,"pose":"sit","target":-1},{},22,.04)
  m.actor.body.position.y-=4.03
  m.actor.rig.set_bone_pose_rotation(m.actor.bone[Family.Motion.HEAD],Quaternion(Vector3.RIGHT,.35+.081*sin(g.time*1.6+i)))
 for j in 4:
  nodes[j].scale.y=.91+.46*sin(g.time*(4.+j)+j)
  nodes[j].rotation.z=.17*cos(g.time*4.+j)
 for i in 9:
  var star=nodes["star"+str(i)]
  star.visible=f.mode in ["trace","story"] and i<f.points.size()
  if star.visible:
   var pt=f.points[i]
   star.position=Vector3((pt.x-500.)*.02,(250.-pt.y)*.02,-1.-i*.58)
   star.scale=Vector3.ONE*((1.4 if i==f.progress else .88)+.11*sin(g.time*3.+i))
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.ui.draw_texture_rect(view.get_texture(),Rect2(g.origin,rect.size),false)

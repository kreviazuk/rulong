extends RefCounted

# Pick visible parts of the scene in viewport pixels. No persistent controls,
# progress or currency are associated with the two little cutaways.
var table=-1
var elapsed=0.

func pick(f,pixel):
 var stage=f.stage
 if not f.at_cafe() or stage.family.family.size()!=1:return false
 var cam=stage.cam
 var eye=cam.project_ray_origin(pixel)
 var ray=cam.project_ray_normal(pixel)
 var player=stage.family.family[0].body.position
 table=-1
 for i in stage.tables.size():
  var centre=stage.tables[i].to_global(Vector3(0,.8,0))
  if Geometry3D.segment_intersects_sphere(eye,eye+ray*18.,centre,.45).size()>0:
   table=i
   break
 for h in [.67,1.,1.40]:
  var centre=player+Vector3.UP*h
  var r=.36 if h>1. else .30
  if Geometry3D.segment_intersects_sphere(eye,eye+ray*18.,centre,r).size()>0:
   table=-1
   elapsed=0.
   return true
 elapsed=0.
 return table>=0

func update(f,dt):
 var stage=f.stage
 var cam=stage.cam
 elapsed=minf(.34,elapsed+dt)
 var t=smoothstep(0.,.34,elapsed)
 var look
 var position
 var sharp
 var fov
 if table>=0:
  var tray=stage.tables[table]
  # Local coordinates of the handmade tea service. Centre the slice of cake
  # between the two cups, so both tables work even when turned differently.
  position=tray.to_global(Vector3(-.35,1.46,.91))
  look=tray.to_global(Vector3(0,.84,.01))
  sharp=tray.to_global(Vector3(.02,.83,.089))
  fov=26.8
 else:
  var actor=stage.family.family[0]
  var eye=actor.body.position+Vector3.UP*1.33
  look=eye+Vector3(0,-.009,-.1)
  position=eye+Vector3(-1.68,.067,-.13)
  sharp=eye+Vector3(-.31,0,-.12)
  fov=39.7
 var walk_target=stage.focus
 cam.position=cam.position.lerp(position,t)
 cam.look_at(walk_target.lerp(look,t))
 cam.fov=lerpf(stage.DEFAULT_FOV,fov,t)
 if stage.lens_filter:
  stage.lens_filter.set_shader_parameter("focus_m",cam.position.distance_to(walk_target.lerp(sharp,t)))
  stage.lens_filter.set_shader_parameter("portrait",t)
 for a in f.town.actors:
  if a.body.position.distance_to(cam.position)<2.3:a.body.visible=false
 for a in stage.family.crowd:
  if a.body.position.distance_to(cam.position)<2.3:a.body.visible=false
 if stage.reflection:
  stage.mirror.position=cam.position*Vector3(1,-1,1)
  stage.mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,-cam.rotation.z)
  stage.mirror.fov=cam.fov

func leave(stage):
 stage.cam.fov=stage.DEFAULT_FOV
 if stage.lens_filter:stage.lens_filter.set_shader_parameter("portrait",0.)
 stage.family.set_visible(true)
 table=-1

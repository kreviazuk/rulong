extends RefCounted

# Let the street camera handle orbit, drag and zoom. A clear close-up
# changes just this frame's camera transform, never the saved street pose.
var portrait=false
var angle=0.
var previous=0.

func toggle(f,state):
 portrait=not portrait
 if not portrait:return
 previous=f.stage.orbit
 var owner=f.point-state.pos
 var side=signf(sin(state.yaw-atan2(owner.x,owner.y)))
 angle=state.yaw+(.84 if side>=0 else -.84)

func _clear(f,route,at,eye,panel):
 var a=Vector2(at.x,at.z)
 var b=Vector2(eye.x,eye.z)
 if not panel and Geometry2D.get_closest_point_to_segment(f.point,a,b).distance_to(f.point)<.48:return false
 for person in route.people:
  if Geometry2D.get_closest_point_to_segment(person,a,b).distance_to(person)<.58:return false
 for item in route.circles:
  if Geometry2D.get_closest_point_to_segment(item[0],a,b).distance_squared_to(item[0])<item[1]+.08:return false
 for box in route.boxes:
  for i in range(1,13):
   if box.has_point(a.lerp(b,i/12.)):return false
 return true

func frame(g,f,pets):
 var panel=f.mode=="pets"
 if not panel and not portrait:return
 var state=pets.snapshot()
 if not state.visible or f.mode not in ["walk","pets"] or f.guide.destination>=0:
  portrait=false
  return
 var s=f.stage
 angle+=angle_difference(previous,s.orbit)
 previous=s.orbit
 var center=state.pos.lerp(f.point,.5) if panel else state.pos
 var height=.91 if panel else (.29 if state.young else .43)
 var at=Vector3(center.x,s.ground_height(center)+height,center.y)
 var distance=3.12 if panel else clampf(s.zoom*.41,1.28,3.4)
 var slope=.19 if panel else clampf(s.elevation*.7,.12,.75)
 for turn in [0.,.24,-.24,.48,-.48,.82,-.82,1.22,-1.22,PI]:
  var yaw=(f.heading+PI-.24 if panel else angle)+turn
  var eye=at+Vector3(sin(yaw),slope,cos(yaw))*distance
  if not _clear(f,pets.route,at,eye,panel):continue
  s.cam.position=eye
  s.cam.look_at(at)
  if panel:s.cam.look_at(at+s.cam.basis.x*.49*g.view.x/g.view.y)
  if s.lens_filter:s.lens_filter.set_shader_parameter("focus_m",eye.distance_to(at))
  return

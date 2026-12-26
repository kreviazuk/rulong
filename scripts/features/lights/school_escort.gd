extends "res://scripts/features/lights/escort.gd"

# A school run is a parent-child pair even if the other parent is away.
# The exact same obstacle, crowd and signal rules apply to either leader.
func follow(c,dt,years,index,posed=false):
 var stage=c.stage
 if child and (not is_instance_valid(child.body) or child.body.get_parent()!=stage):clear()
 if not stage.family.show_pair or stage.family.family.size()!=1:return
 if not child:
  child=_spawn(stage,"ruby" if years<13 else "walker_b",5.24)
  child.body.scale=Vector3.ONE*(lerpf(.84,1.06,(years-6.)/6.) if years<13 else lerpf(.86,.96,(years-13.)/4.))
  age=years
 driver=stage.family
 var hero=driver.family[0]
 var reset=not last.is_finite() or last.distance_squared_to(c.point)>2.25 or index!=lead
 lead=index
 driver.walk_leader=child if lead else null
 var front=child if lead else hero
 if reset or posed:
  front.body.visible=true
  front.ground=stage.ground_height(c.point)
  front.body.position=Vector3(c.point.x,front.ground,c.point.y)
  front.body.rotation.y=atan2(c.point.x-stage.cam.position.x,c.point.y-stage.cam.position.z) if posed else c.heading
  driver._pose(front,0.,true,true,0.,.08)
 _crowd(c)
 _place(c,hero if lead else child,-1. if lead else 1.,Vector2.INF,clampf(dt,0.,.14),reset,posed)
 last=c.point

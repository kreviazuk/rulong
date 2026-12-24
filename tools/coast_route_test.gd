extends SceneTree
const Route=preload("res://scripts/features/coast_route.gd")
# Pin a family at each possible stop. Neither detouring nor taking shelter
# should trap a resident in the same corner of the block.
func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 var cases=0
 var fails=0
 var longest=0.
 var max_speed=0.
 for who in 3:
  for hour in [480.,760.,1120.]:
   for rain in [false,true]:
    for spot in Route.STATIONS[who]:
     var adult=Vector2(spot[0]-.4,spot[1])
     var r=Route.new()
     r.setup(who,1,hour,rain)
     var t=0.
     var idle_peak=0.
     var speed_peak=0.
     var min_z=100.
     var max_z=-100.
     for i in 1800:
      var old=r.pos
      r.advance(.1,1,hour,rain,adult,adult+Vector2(.9,0.),false)
      min_z=minf(min_z,r.pos.y)
      max_z=maxf(max_z,r.pos.y)
      speed_peak=maxf(speed_peak,old.distance_to(r.pos)*10.)
      t=t+.1 if old.distance_to(r.pos)<.001 else 0.
      idle_peak=maxf(idle_peak,t)
     longest=maxf(longest,idle_peak)
     max_speed=maxf(max_speed,speed_peak)
     if max_z-min_z<3. or not is_finite(r.yaw) or idle_peak>14. or speed_peak>1.45:
      print("FAIL route ",who," hour=",hour," rain=",rain," range=",max_z-min_z," idle=",idle_peak," speed=",speed_peak)
      fails+=1
     cases+=1
 print("Sidewalk routing: ",cases," conditions 180 s each, max idle ",longest," s, peak speed ",max_speed," m/s, failures=",fails)
 quit(fails)

extends "res://scripts/features/wilds/forest_terrain.gd"

# This trail belongs to the same World3D as the town. The mounted pose uses
# the existing articulated pony and wardrobe, without starting a timed race.
const Rider=preload("res://scripts/features/bay33/trails/art/rider.gd")
const Scenery=preload("res://scripts/features/wilds/forest_art.gd")
const Dust=preload("res://scripts/features/bay33/trails/feedback/dust.gd")
const STALL=Vector2(105.6,-106.45)
const AIR_TIME=.88
const TAKEOFF_SPEED=2.35
const RUN_SPEED=8.6
var art=Scenery.new()
var lap=preload("res://scripts/features/wilds/forest_lap.gd").new()
var root:Node3D
var riding=false
var parked=STALL
var speed=0.
var jump_height=0.
var landed=0.
var lean=0.
var rider
var _dust
var _air=0.
var _last_safe=STABLE
var _last=STABLE
var _yaw=1.34
var _street_avatar
var _game:WeakRef
var _look=[]

func build(stage,g):
 _game=weakref(g)
 root=Node3D.new()
 root.name="PineCreekForest"
 stage.add_child(root)
 ground(stage,root)
 art.build(self,stage,root)
 if stage.quality>0 and not g.venues.coast.reduced_motion:
  _dust=Dust.new()
  _dust.layers=4
  root.add_child(_dust)

func near(point)->bool:
 return not riding and (point.distance_squared_to(parked)<=5.76 or point.distance_squared_to(STABLE)<2.25)

func mount(point)->bool:
 if not near(point) or not contains(point):return false
 riding=true
 _last_safe=point
 _last=point
 speed=0.
 _air=0.
 jump_height=0.
 landed=0.
 lean=0.
 return true

func dismount():
 if not riding:return
 riding=false
 lap.reset()
 speed=0.
 _air=0.
 jump_height=0.
 landed=0.
 lean=0.
 if is_instance_valid(_street_avatar):_street_avatar.visible=true
 _street_avatar=null
 parked=STALL
 if _dust:_dust.clear()
 # A rider can get off anywhere. Leave the pony at their side out of the
 # rider's way. The stables can also recall it after a walk back to town.
 for i in 8:
  var side=_last+Vector2.RIGHT.rotated(-_yaw+TAU*i/8.)*1.34
  if side.y< -99. and _clear(side,.32) and not _over_log(side,.3):
   parked=side
   break
 if rider:
  rider.rider.body.visible=false
  _pose(0.,parked,_yaw)

func jump()->bool:
 if not riding or _air>0. or landed>.3 or speed<TAKEOFF_SPEED:return false
 _air=.0001
 return true

func _rideable(p):
 if p.y> -98.5 or not _clear(p,.24):return false
 if _over_log(p,.30) and jump_height<.44:return false
 return true

func walk(stage,point,heading,axis,dt):
 if not riding:return [point,heading]
 var remaining=clampf(dt,0.,.1)
 var stick=axis.limit_length().rotated(-stage.angle)
 var accelerating=stick.length()>.1
 var desired=atan2(-stick.x,-stick.y) if accelerating else heading
 # Substeps give a glancing approach to a tree and a straight jump the
 # same clearance, even if the screen drops a frame near the river.
 while remaining>.000001:
  var t=minf(1./90.,remaining)
  remaining-=t
  landed=maxf(0.,landed-4.5*t)
  var turn=clampf(angle_difference(heading,desired),-1.,1.)
  lean=lerpf(lean,-turn*speed/RUN_SPEED,1.-exp(-9.*t))
  var yaw_rate=lerpf(6.7,2.45,speed/RUN_SPEED) if _air==0. else .8
  heading=rotate_toward(heading,desired,t*yaw_rate)
  var direction=Vector2(-sin(heading),-cos(heading))
  if _air>0.:
   _air+=t
   var fraction=clampf(_air/AIR_TIME,0.,1.)
   jump_height=4.*fraction*(1.-fraction)*1.12
   if fraction>=1.:
    _air=0.
    landed=1.
  else:
   var slope=height(point+direction)-height(point)
   var pace=RUN_SPEED*clampf(1.-.98*slope,.62,1.08)
   var target=stick.length()*pace*maxf(0.,cos(angle_difference(heading,desired))) if accelerating else 0.
   speed=move_toward(speed,target,t*(6.2 if target>speed else 13.2))
  var next=point+direction*t*speed
  if _rideable(next):
   point=next
   if not _over_log(point,.30):_last_safe=point
  else:
   speed=0.
   if _over_log(point,.30):point=_last_safe
 _last=point
 _yaw=heading
 return [point,heading]

func _horse(g):
 var coat=clampi(int(g.s.extensions.get("lights",{}).get("ranch",{}).get("coat",0)),0,2)
 var look=[coat,Rider.Family.Wardrobe.read(g.s).duplicate()]
 if rider and look==_look:return
 _look=look
 if rider:
  rider.rig.hide()
  rider.rig.queue_free()
 rider=Rider.new()
 rider.build(root,g,coat)
 for item in rider.rig.find_children("*","GeometryInstance3D",true,false):
  item.layers=4
  if not riding:item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pose(dt,point,heading,dry=false):
 var flat=Vector2(-sin(heading),-cos(heading))
 var rise=height(point+flat*.5)-height(point-flat*.5)
 var forward=Vector3(flat.x,rise,flat.y).normalized()
 var right=forward.cross(Vector3.UP).normalized()
 var sample={"pos":Vector3(point.x,height(point)+.014,point.y),"right":right,"forward":forward}
 var state={"vehicle":"horse","x":0.,"speed":speed,"lean":lean,"jump":jump_height,"land":landed,
  "steer":0.,"gait":"gallop" if speed>5.6 else ("trot" if speed>2.65 else "walk")}
 rider.update(state,dt,sample,0.)
 rider.rider.body.visible=riding
 if _dust and riding:
  var spot=null
  if dry and speed>2. and jump_height<=0. and absf(point.x-RIVER)>5.9 and _trail_distance(point)<2.23:
   spot={"pos":sample.pos-forward*.43,"right":right,"forward":forward}
  _dust.scatter(state,dt,spot)

func update(stage,dt,point,heading,_moving):
 if not is_instance_valid(root):return
 if point.y> -65. or point.x<20.:
  if riding:dismount()
  if rider:rider.rig.visible=false
  return
 art.sight(stage,point)
 var show=riding or point.distance_squared_to(parked)<1100.
 if not show:
  if rider:rider.rig.visible=false
  return
 var g=_game.get_ref()
 if g==null:return
 if rider==null or not rider.rig.visible or (riding and _street_avatar==null):_horse(g)
 rider.rig.visible=true
 if riding:
  if stage.family.family.is_empty() or not stage.family.show_pair:
   rider.rig.visible=false
   return
  _street_avatar=stage.family.family[0].body
  _street_avatar.visible=false
  _pose(dt,point,heading,not stage.rain and not g.venues.coast.reduced_motion)
 else:
  _pose(dt,parked,_yaw)

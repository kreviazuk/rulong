extends RefCounted

# The coast runs along Z. Both vehicle meshes have their nose at local -Z.
# Place both ends of the loop beyond the camera's range at either walking limit.
const SOUTH=104.
const NORTH=-184.
const LENGTH=SOUTH-NORTH
const CROSSING=-29.
const WALK_RADIUS=.31
const DECEL=4.5
const Junction=preload("res://scripts/features/coast_junction.gd")
var junction=Junction.new()
var wet=false
var assisted=false
var rush=false
var night=false

class Car:
 var body:MeshInstance3D
 var brake:MeshInstance3D
 var half:Vector2
 var direction:float
 var cruise:float
 var speed:float
 var next_speed:float
 var travel:float
 var lead:int

var offset=Vector2(.9,0.)
var cars:Array[Car]=[]
var beams:Array[SpotLight3D]=[]
var stop_strip:BoxMesh
var contact:PlaneMesh
var draw_range:float

func _contact_mesh()->PlaneMesh:
 # One small shared alpha texture. Darken each wheel contact separately
 # from the wider penumbra under the chassis, even with shadows disabled.
 var image=Image.create(48,88,false,Image.FORMAT_RGBA8)
 for z in 88:
  var v=absf((z+.5)/44.-1.)
  for x in 48:
   var u=absf((x+.5)/24.-1.)
   var core=(1.-smoothstep(.45,.98,u))*(1.-smoothstep(.58,.99,v))
   var tire=Vector2((u-.61)*1.44,(v-.52)*2.78).length()
   var opacity=.54*core+.38*(1.-smoothstep(.07,.33,tire))
   image.set_pixel(x,z,Color(.026,.03,.043,opacity))
 image.generate_mipmaps()
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.albedo_texture=ImageTexture.create_from_image(image)
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 plane.material=mat
 return plane

func setup(stage:Node3D,quality:int):
 junction=Junction.new()
 assisted=false
 for car in cars:
  if is_instance_valid(car.body):car.body.queue_free()
 for beam in beams:
  if is_instance_valid(beam):beam.queue_free()
 cars.clear()
 beams.clear()
 quality=clampi(quality,0,2)
 draw_range=54.+quality*15.
 if contact==null:contact=_contact_mesh()
 var red=StandardMaterial3D.new()
 red.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 red.albedo_color=Color("ff2010")
 red.emission_enabled=true
 red.emission=Color("ff0d05")
 red.emission_energy_multiplier=2.8
 stop_strip=BoxMesh.new()
 stop_strip.size=Vector3(.389,.028,.009)
 stop_strip.material=red
 # Each lane is a cyclic queue. Store the next index, not a RefCounted cycle.
 var count=4+quality
 for lane in 2:
  var first=cars.size()
  var direction=-1. if lane==0 else 1.
  var start=-13.86 if lane==0 else -43.5
  for i in count:
   var phase=i*LENGTH/count+sin(i*4.1)*8.
   var z=NORTH+fposmod(start+direction*phase-NORTH,LENGTH)
   var suv=(i+lane)%2==1
   var car=_add(stage,Vector2(-1.86*direction,z),direction,suv,(i+lane)%3*.45)
   car.lead=first+(i+1)%count
   car.cruise=7.7+.51*lane+.2*sin(i*2.6)
   car.speed=car.cruise
 # Keep the bicycle, curb and both ends of the pedestrian crossing clear.
 _add(stage,Vector2(5.16,-3.46),0.,false,.91)
 _add(stage,Vector2(-5.12,-46.4),0.,true,0.)
 if quality>=1:
  _add(stage,Vector2(-5.12,6.8),0.,true,0.)
  _add(stage,Vector2(5.14,-68.7),0.,false,.45)
 if quality==2:_add(stage,Vector2(-5.12,-16.55),0.,false,0.)
 # Pool the light cones. Distant headlights are already emissive in the car shader.
 for i in quality:
  var beam=SpotLight3D.new()
  beam.visible=false
  beam.light_color=Color("fff1d5")
  beam.light_specular=.19
  beam.spot_range=10.
  beam.spot_angle=33.
  beam.spot_attenuation=1.5
  beam.shadow_enabled=false
  stage.add_child(beam)
  beams.append(beam)

func _add(stage:Node3D,at:Vector2,direction:float,suv:bool,variant:float)->Car:
 var car=Car.new()
 var yaw=PI if at.x<0. else 0.
 car.body=stage.call("model","suv" if suv else "coupe",Vector3(at.x,0.,at.y),yaw,1.,1,variant)
 car.body.visibility_range_end=draw_range
 car.body.visibility_range_end_margin=4.
 car.direction=direction
 car.half=Vector2(1.192,2.511) if suv else Vector2(1.096,2.41)
 var shade=MeshInstance3D.new()
 shade.mesh=contact
 shade.scale=Vector3(2.*car.half.x+.66,1.,2.*car.half.y+.65)
 shade.position.y=.012
 shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shade.visibility_range_end=draw_range
 shade.visibility_range_end_margin=4.
 car.body.add_child(shade)
 if direction!=0.:
  car.brake=MeshInstance3D.new()
  car.brake.mesh=stop_strip
  car.brake.position=Vector3(0.,1.789,2.297) if suv else Vector3(0.,1.011,2.275)
  car.brake.visibility_range_end=draw_range
  car.brake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  car.brake.visible=false
  car.body.add_child(car.brake)
 cars.append(car)
 return car

# The stage supplies Ruby's current XZ offset before querying the pair's bounds.
func blocks(point:Vector2)->bool:
 var center=point+offset*.5
 var extent=offset.abs()*.5
 for car in cars:
  var p=car.body.position
  if absf(p.z-center.y)<car.half.y+extent.y+WALK_RADIUS and absf(p.x-center.x)<car.half.x+extent.x+WALK_RADIUS:
   return true
 return false

# Check actual car bodies, including any that committed during amber.
func occupied()->bool:
 for car in cars:
  if car.direction!=0. and absf(car.body.position.z-CROSSING)<car.half.y+2.39:return true
 return false

func _advance(step:float,point:Vector2):
 var center=point+offset*.5
 var extent=offset.abs()*.5
 var crossing=absf(center.y-CROSSING)<1.89+extent.y and absf(center.x)<6.88+extent.x
 junction.advance(step,occupied(),crossing or assisted,night)
 var ratio=(.78 if wet else 1.)*(.85 if rush else 1.)
 for car in cars:
  if car.direction==0.:continue
  var p=car.body.position
  var front=cars[car.lead]
  var gap=fposmod((front.body.position.z-p.z)*car.direction,LENGTH)-car.half.y-front.half.y-1.55
  var room=maxf(0.,gap)
  # Reserve a following gap, slow through the crosswalk and brake to a full stop
  # before the line if either pedestrian enters the marked crossing.
  var target=ratio*lerpf(6.15,car.cruise,smoothstep(3.,16.,absf(p.z-CROSSING)))
  target=minf(target,sqrt(front.speed*front.speed+2.*DECEL*room))
  # Rebuild the time gap after a queue starts moving, without bumper-to-bumper braking.
  target=minf(target,room/1.22)
  if front.speed<.08 and room<.11:target=0.
  var stop=(CROSSING-p.z)*car.direction-car.half.y-2.48
  var ahead=(center.y-p.z)*car.direction
  var clearance=INF
  if junction.must_stop(stop,car.speed) or (crossing and stop> -1.):
   clearance=maxf(0.,stop)
  if ahead>=-extent.y and absf(p.x-center.x)<car.half.x+extent.x+.65:
   clearance=minf(clearance,maxf(0.,ahead-extent.y-car.half.y-1.32))
  if clearance<INF:
   room=minf(room,clearance)
   target=minf(target,sqrt(2.*DECEL*clearance))
  var acc=2.15 if target>car.speed else DECEL
  car.next_speed=move_toward(car.speed,target,acc*step)
  # The hard cap also handles someone stepping out directly in front of a bumper.
  car.travel=minf(room,(car.speed+car.next_speed)*.5*step)
  if car.travel>=room:car.next_speed=0.
 # Commit together so the leading car's update order cannot affect following gaps.
 for car in cars:
  if car.direction==0.:continue
  var z=car.body.position.z+car.direction*car.travel
  if z<NORTH:z+=LENGTH
  elif z>=SOUTH:z-=LENGTH
  car.body.position.z=z
  car.brake.visible=car.next_speed<.08 or car.next_speed<car.speed-.01
  car.speed=car.next_speed

func tick(dt:float,point:Vector2,camera_position:Vector3,hour:int):
 night=hour==2
 var remaining=minf(dt,.5)
 while remaining>0.:
  var step=minf(.05,remaining)
  _advance(step,point)
  remaining-=step
 for i in beams.size():
  var beam=beams[i]
  var nearest:Car=null
  var best=27.*27.
  if hour>0:
   for car in cars:
    if car.direction==0. or (beams.size()>1 and (car.direction>0.)!=(i==1)):continue
    var d=camera_position.distance_squared_to(car.body.position)
    if d<best:
     nearest=car
     best=d
  beam.visible=nearest!=null
  if nearest==null:continue
  beam.position=nearest.body.position+Vector3(0.,.84 if nearest.half.y>2.5 else .58,nearest.direction*(nearest.half.y+.06))
  beam.rotation=Vector3(-.155,nearest.body.rotation.y,0.)
  beam.light_energy=(1.38 if hour==2 else .43)*(1.-smoothstep(13.,27.,sqrt(best)))

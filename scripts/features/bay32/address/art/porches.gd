extends RefCounted

const Joinery=preload("res://scripts/features/bay32/address/art/joinery.gd")
const Motion=preload("res://scripts/features/coast_motion.gd")
const DETAIL=[16.,25.,34.]

var street:Node3D
var fixtures=[]
var buttons={}
var active={}
var responding=false
var elapsed=0.
var visitor_motion=Motion.new()
var host
var host_id=-1
var pulse:MeshInstance3D
var lantern:OmniLight3D
var inlay:StandardMaterial3D
var lit=-1

func mount(g,f,container:Node3D,doors:Array):
 release()
 var s=f.stage
 street=Node3D.new()
 street.name="Porches"
 container.add_child(street)
 # The district also has decorative houses on other streets. Resolve only
 # the real plot's model so camera occlusion hides the door and shell together.
 var shells={}
 for row in s.district.buildings:
  var p=row[1].position
  shells[Vector2(p.x,p.z)]=row[1]
 inlay=StandardMaterial3D.new()
 inlay.albedo_color=Color("fff6d4")
 inlay.emission_enabled=true
 inlay.emission=Color("ffe3aa")
 var wood=Joinery.new()
 for door in doors:
  if door.people.is_empty():continue
  var plot=s.district.plots[door.index]
  var shell=shells.get(plot.position)
  if not is_instance_valid(shell) or plot.id>=0:continue
  var site=Node3D.new()
  site.name="Porch_"+door.key
  street.add_child(site)
  site.position=door.pos
  site.rotation.y=atan2(door.normal.x,door.normal.z)
  site.scale=shell.scale
  var units=Joinery.rows(door.people)
  var parcel=false
  for person in door.people:
   if person.parcel:
    parcel=true
  var home=door.people.front().home
  _batch(s,site,"PostAndIntercom",wood.frame(home,units.size(),parcel))
  var leaf=_batch(s,site,"FrontDoor",wood.panel(home))
  leaf.position=Joinery.HINGE
  var letters=MeshInstance3D.new()
  letters.name="Doorplate"
  letters.mesh=wood.lettering(door.key,units)
  letters.material_override=inlay
  _trim(s,site,letters)
  letters.visibility_range_end=DETAIL[s.quality]*.66
  var main={"node":site,"shell":shell,"leaf":leaf}
  fixtures.append(main)
  var names=units.keys()
  for person in door.people:
   var y=Joinery.bell_y(units.size(),names.find(person.unit))
   var keycap=Vector3(Joinery.BELL_X,y,.502)
   buttons[person.id]={"site":main,"pos":site.transform*keycap}
 _install_fx(s)
 tick(g,f,0.)

func _trim(s,site,node):
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.visibility_range_end=DETAIL[s.quality]
 node.layers=4
 site.add_child(node)

func _batch(s,site,tag,batch):
 var node=MultiMeshInstance3D.new()
 node.name=tag
 node.multimesh=batch
 node.material_override=s.mat(2)
 _trim(s,site,node)
 if s.quality==2:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 return node

func _install_fx(s):
 # A single moving ring and one distance-faded fill for the whole street.
 pulse=MeshInstance3D.new()
 pulse.name="Doorbell"
 var torus=TorusMesh.new()
 torus.inner_radius=.081
 torus.outer_radius=.098
 torus.rings=24
 torus.ring_segments=6
 pulse.mesh=torus
 var amber=StandardMaterial3D.new()
 amber.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 amber.albedo_color=Color("ffeb8e")
 pulse.material_override=amber
 pulse.rotation.x=PI*.5
 pulse.visible=false
 _trim(s,street,pulse)
 if s.quality==0:return
 lantern=OmniLight3D.new()
 lantern.name="PorchLight"
 lantern.light_color=Color("ffce89")
 lantern.omni_range=3.79
 lantern.omni_attenuation=1.16
 lantern.light_specular=.12
 lantern.visible=false
 street.add_child(lantern)

func _lighting(s):
 var level=0 if s.blackout else maxi(s.hours,0)
 if level!=lit:
  lit=level
  inlay.emission_energy_multiplier=[.055,.19,.43][lit]
 var nearest=null
 var best=121.
 for row in fixtures:
  var site=row.node
  if site.visible!=row.shell.visible:site.visible=row.shell.visible
  if not site.visible or not lantern or (level==0 and active.is_empty()):continue
  var ds=site.position.distance_squared_to(s.cam.position)
  if ds<best:
   nearest=site
   best=ds
 if not lantern:return
 lantern.visible=nearest!=null and not s.blackout
 if lantern.visible:
  lantern.position=nearest.transform*Vector3(.34,1.89,1.54)
  var intensity=[.33,.67,1.39][level]+(.51 if responding else .0)
  lantern.light_energy=intensity*(1.-smoothstep(7.,11.,sqrt(best)))

func ring(g,id:int,answer:bool):
 if not is_instance_valid(street):return
 if not active.is_empty():active.site.leaf.rotation.y=0.
 if host:host.body.visible=false
 pulse.visible=false
 active=buttons.get(id,{})
 elapsed=0.
 responding=answer and not active.is_empty()
 if active.is_empty():return
 pulse.position=active.pos
 pulse.scale=Vector3.ONE
 pulse.visible=active.site.node.visible
 if not responding or host_id==id:return
 # At most one resident on the doorstep. The shared town actor palette
 # preserves the same face, hair, clothes and carried objects as on walks.
 if host:host.body.free()
 var s=g.venues.coast.stage
 host_id=id
 var tag="mia" if id==1 else "neighbor_"+str(id)
 var skin=s.mat(7,.23*id)
 skin.set_shader_parameter("hour",s.hours)
 host=visitor_motion._spawn(street,load(Motion.ACTORS+"mini_"+tag+".glb"),tag,skin)
 host.lane=id
 host.body.visible=false
 for mesh in host.body.find_children("*","MeshInstance3D",true,false):
  mesh.layers=4
  if s.quality==0:mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _welcome(f,dt):
 var site=active.site.node
 var here=site.position
 var clear=site.basis.z.normalized()
 var guest=Vector3(f.point.x,here.y,f.point.y)
 var progress=smoothstep(.50,.91,elapsed)
 var by_door=site.basis.x.normalized()
 var side=clampf((guest-here).dot(by_door),-.56,.56)
 # A short step onto the sill, a turn towards the caller and a wave.
 var p=here+clear*(.407+.22*progress)+by_door*(.205-.181*progress)
 var look=(guest-p).dot(clear)
 var yaw=site.rotation.y+PI+atan2(side-.02,maxf(.7,look))*progress
 var gait=elapsed>.5 and elapsed<.91
 var wave=elapsed>.82 and fmod(elapsed-.82,6.4)<1.64
 var route={"pos":Vector2(p.x,p.z),"yaw":yaw,"walking":gait,"gesture":"wave" if wave else "look"}
 host.body.visible=site.visible and elapsed>=.50
 visitor_motion.clock+=dt
 host.body.position.y=here.y
 visitor_motion.resident(host,route,dt,false,0.)
 host.body.position.y=here.y+.144*site.scale.y
 visitor_motion._swing_arm(host,Motion.R_ARM,.12 if gait else 0.,1.)

func tick(_g,f,dt):
 if not is_instance_valid(street):return
 _lighting(f.stage)
 if active.is_empty():return
 elapsed+=dt
 pulse.visible=active.site.node.visible and elapsed<1.26
 if pulse.visible:
  var phase=fmod(elapsed,.42)/.42
  pulse.scale=Vector3.ONE*(.82+.89*sin(PI*phase))
 if responding:
  active.site.leaf.rotation.y=-1.79*smoothstep(.18,.61,elapsed)
  _welcome(f,dt)

func release():
 if is_instance_valid(street):street.free()
 street=null
 fixtures.clear()
 buttons.clear()
 active={}
 host=null
 host_id=-1
 pulse=null
 lantern=null
 inlay=null
 lit=-1
 elapsed=0.
 responding=false

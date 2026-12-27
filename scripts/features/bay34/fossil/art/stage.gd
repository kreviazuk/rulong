extends RefCounted

const Gallery=preload("res://scripts/features/bay34/fossil/art/gallery.gd")
const SITES=[[5,0,4,2,7,3,6,1],[1,7,2,6,4,0,3,5]]
var viewport:SubViewport
var hall
var lens
var sun
var rim
var size=Vector2(780,378)
var level=1
var elapsed=0.
var parts=[]
var sand=[]
var anchors=[]
var walker=[]
var preview
var disc
var last_contact=Vector2(-1,-1)
var contact_time=0.
var previous_slot=0
var snap=0.
var snapped=-1

func mount(g,quality:int):
 release()
 level=clampi(quality,0,2)
 viewport=SubViewport.new()
 viewport.name="FossilView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 viewport.msaa_3d=Viewport.MSAA_2X if level>0 else Viewport.MSAA_DISABLED
 g.add_child(viewport)
 hall=Gallery.new()
 viewport.add_child(hall)
 hall.init()
 hall.furnish()
 lens=hall.camera
 lens.current=true
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.near=.05
 lens.far=35.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("173347")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e3efff")
 env.ambient_light_energy=.432
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 lens.environment=env
 sun=DirectionalLight3D.new()
 hall.add_child(sun)
 sun.light_color=Color("fff0da")
 sun.light_energy=.656
 sun.shadow_enabled=level>0
 sun.shadow_bias=.054
 sun.shadow_normal_bias=.69
 sun.shadow_opacity=.62
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.directional_shadow_max_distance=12.
 rim=DirectionalLight3D.new()
 hall.add_child(rim)
 rim.light_color=Color("ffcb81")
 rim.light_energy=.261
 for i in 8:
  parts.append(hall.pack(hall,"Cast%d"%i,hall.terrain[0]))
  sand.append(hall.pack(hall,"Sand%d"%i,hall.terrain[0]))
  anchors.append(Vector3.ZERO)
 preview=hall.pack(lens,"Specimen",hall.terrain[0],false)
 disc=Node3D.new()
 lens.add_child(disc)
 for i in 7:walker.append(hall.pack(disc,"Study%d"%i,hall.terrain[0],false))
 resize(size)

func resize(logical_size:Vector2):
 if not is_instance_valid(viewport) or logical_size.x<=0. or logical_size.y<=0.:return
 size=logical_size
 var pixels=[346000.,756000.,1170000.][level]
 viewport.size=Vector2i((size*sqrt(pixels/(size.x*size.y))).round())

func point(i:int)->Vector2:
 if not is_instance_valid(lens) or i<0 or i>=anchors.size():return Vector2(-100,-100)
 return lens.unproject_position(anchors[i])*size/Vector2(viewport.size)

func preview_point()->Vector2:
 return Vector2(.12,.23)*size

func release():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 hall=null
 lens=null
 sun=null
 rim=null
 preview=null
 disc=null
 walker.clear()
 parts.clear()
 sand.clear()
 anchors.clear()

func _camera(v,table):
 var aspect=size.x/size.y
 var build=v.phase=="build"
 var centre=Vector3(-.8 if build else 0.,1.366,0.)
 var yaw=0. if table or build else float(v.yaw)
 var tilt=deg_to_rad(9.)
 var span=maxf(4.39,(11. if build else 9.86)/aspect)
 if table:
  centre=Vector3(0,.102,0)
  tilt=deg_to_rad(66.)
  span=maxf(4.92,9.69/aspect)
 elif not build:
  span/=v.zoom
 # Tall displays and zooming out expose more floor at the bottom of this
 # orthographic frame. Keep its lowest near-plane ray above the parquet.
 var distance=7.8
 if not table:
  tilt=deg_to_rad(9.+clampf((span-5.)*1.15,0.,6.))
  distance=maxf(distance,(span*.5*cos(tilt)-centre.y+.18)/sin(tilt))
 sun.directional_shadow_max_distance=distance+5.
 hall.room.rotation.y=yaw
 hall.bulb.rotation.y=yaw
 lens.size=span
 lens.position=centre+Vector3(0,sin(tilt),cos(tilt)).rotated(Vector3.UP,yaw)*distance
 lens.look_at(centre)
 sun.rotation=Vector3(-1.034,yaw-.69,0.)
 rim.rotation=Vector3(-.421,yaw+2.44,0.)

func _under_lens(pixel,offset):
 var k=lens.size/size.y
 return Vector3((pixel.x-.5*size.x)*k,(.5*size.y-pixel.y)*k,-offset)

func tick(v:Dictionary,dt:float):
 if not is_instance_valid(viewport):return
 elapsed+=dt
 hall.new_model(v.model)
 var dig=v.phase=="dig"
 var table=dig or v.phase=="sort"
 var build=v.phase=="build"
 var show=v.phase=="show"
 _camera(v,table)
 hall.room.visible=not table
 hall.bulb.visible=not table
 hall.table.visible=table
 hall.felt.visible=v.phase=="sort"
 hall.stand.visible=not table
 hall.plaque.visible=show
 if show:hall.inscribe(v.get("label",""))
 hall.sparkle.visible=false
 hall.selection.visible=false
 for i in 3:hall.instruments[i].visible=false
 snap=maxf(0.,snap-dt)
 if v.slots!=previous_slot:
  var added=v.slots&~previous_slot
  snap=0.
  if build and added:
   for i in 8:
    if added&(1<<i):
     snapped=i
     snap=.28
  previous_slot=v.slots
 for i in 8:
  sand[i].visible=dig
  parts[i].mesh=hall.casts[i]
  parts[i].visible=true
  parts[i].material_override=null
  if table:_specimen(i,v,dig)
  else:_exhibit(i,v,build)
 if dig:_tool(v)
 preview.visible=build and v.selected>=0 and not v.slots&(1<<v.selected)
 hall.loupe.visible=preview.visible
 if preview.visible:_orient(v)
 hall.pedestal.visible=show
 disc.visible=show
 if show:_walk()

func _specimen(i,v,dig):
 var site=SITES[v.model][i] if dig else i
 var p=Vector3((site%4-1.5)*2.207,.19,(-1.044 if site<4 else 1.044))
 var alpha=.0
 var cast=parts[i]
 var depth=v.depth[i]
 cast.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 if dig:
  p+=Vector3(.109*sin(8.*site),0.,.102*cos(6.72*site))
  sand[i].mesh=hall.terrain[depth+(site%4)*6]
  sand[i].scale=Vector3(1.+.066*sin(site*6.72),1.,.919+.071*cos(site*4.56))
  sand[i].position=Vector3(p.x,0.,p.z)
  sand[i].rotation.y=site*2.213
  alpha=sin(i*3.941+v.model)*1.31
  p.y=[.013,.119,.154,.179,.382,.11][depth]
  cast.visible=depth<5
  if depth==4:
   p.y+=.043*sin(4.93*elapsed+i)
   if i==v.selected:
    hall.sparkle.visible=true
    hall.sparkle.position=p+Vector3(.622,.24,-.292)
    hall.sparkle.rotation.y=elapsed*2.
    hall.sparkle.scale=Vector3.ONE*(.53+.207*cos(6.*elapsed))
 else:
  p.y=.392 if i==v.selected else .248
  if i==v.selected:
   hall.selection.position=p-Vector3.UP*.263
   hall.selection.visible=true
   p.y+=.034*sin(elapsed*3.85)
  if v.sorted_mask&(1<<i):cast.material_override=hall.ghost
 anchors[i]=Vector3(p.x,.226,p.z)
 var extent=cast.mesh.get_aabb().size
 var k=(1.61 if dig else 1.77)/Vector2(extent.x,extent.y).length()
 var squash=minf(k,(.236 if dig else .297)/extent.z)
 var face=Basis(Vector3.RIGHT,-PI*.5)*Basis(Vector3.BACK,alpha)
 var axes=face.scaled_local(Vector3(k,k,squash))
 cast.transform=Transform3D(axes,p-axes*hall.centres[i])

func _exhibit(i,v,build):
 var cast=parts[i]
 anchors[i]=hall.sockets[i]
 cast.transform=Transform3D.IDENTITY
 var vacant=build and not v.slots&(1<<i)
 cast.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if vacant else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 if vacant:
  cast.material_override=hall.lit if v.hint and v.selected==i else hall.ghost
 elif v.phase=="show" and v.selected==i:cast.material_override=hall.cue
 elif build and i==snapped and snap>0:
  var t=snap/.28
  cast.position=Vector3(0,.14*t,.43*t*t)

func _orient(v):
 var i=v.selected
 var r=minf(size.x*.104,size.y*.20)*lens.size/size.y
 var centre=_under_lens(preview_point(),2.8)
 hall.loupe.scale=Vector3.ONE*r
 hall.loupe.position=centre
 preview.mesh=hall.casts[i]
 var k=1.605*r/preview.mesh.get_aabb().size.length()
 var orientation=Basis(Vector3.BACK,-v.turns[i]*PI*.5)*Basis(Vector3.RIGHT,.136)
 var axes=orientation.scaled(Vector3.ONE*k)
 preview.transform=Transform3D(axes,centre+Vector3.BACK*r*.839-axes*hall.centres[i])

func _walk():
 # A separate, smaller living reconstruction with diagonally paired steps,
 # lifted feet in the forward swing, head nod and counter-moving tail.
 var s=minf(.21*size.x,.531*size.y)*lens.size/size.y/9.5
 var base=_under_lens(size*Vector2(.851,.88),2.36)
 var pitch=Basis(Vector3.RIGHT,.183)
 hall.pedestal.transform=Transform3D(pitch.scaled(Vector3.ONE*s),base)
 disc.transform=hall.pedestal.transform
 var t=elapsed*3.962
 for i in 7:
  var part=walker[i]
  part.mesh=hall.body[i]
  var pivot=Vector3.ZERO
  var offset=Vector3.UP*(.063+.057*cos(t*2.))
  var rot=Basis.IDENTITY
  if i==1:
   pivot=Vector3(-2.1,1.5,0.)
   rot=Basis(Vector3.BACK,.093*sin(t*2.))
  elif i==2:
   pivot=Vector3(.85,1.69,0.)
   rot=Basis(Vector3.UP,.252*sin(t))
  elif i>=3:
   var gait=t+(PI if i in [4,5] else 0.)
   pivot=hall.leg_joint(i<5,Gallery.SIDES[(i-3)%2])
   rot=Basis(Vector3.BACK,.228*cos(gait))
   offset=Vector3.UP*maxf(0.,sin(gait))*.167
  part.transform=Transform3D(rot,pivot+offset-rot*pivot)

func _tool(v):
 var p=v.contact
 if p.x<0. or p.y<0.:
  last_contact=Vector2(-1,-1)
  return
 var tool=Gallery.TOOLS.find(v.tool)
 if tool<0:return
 if p!=last_contact:
  contact_time=elapsed
  last_contact=p
 var active=hall.instruments[tool]
 active.visible=true
 var phase=clampf((elapsed-contact_time)*4.,0.,1.)
 var lift=(absf(phase-.42)*.591 if tool==1 else .059)
 var z=.432+lift
 var target=lens.to_global(_under_lens(p,6.))
 var ray=lens.global_basis.z
 target+=ray*((z-target.y)/ray.y)
 active.position=target
 active.rotation=Vector3(-.751,0,-.29*sin(phase*TAU) if tool==0 else -.11)

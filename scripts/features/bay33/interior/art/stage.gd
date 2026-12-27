extends RefCounted

# A single camera sees one physical storey. Project and pick use the same
# viewport transform, including its offset in the host's landscape canvas.
const House=preload("res://scripts/features/bay33/interior/art/house.gd")
const Party=preload("res://scripts/features/lights/hearth_3d_family.gd")
const SEA=preload("res://assets/coast/bay32/villa/water.gdshader")
const PIXELS=[470000.,925000.,1660000.]
var viewport:SubViewport
var room
var camera:Camera3D
var party
var field=Rect2()
var sun:DirectionalLight3D
var sea:ShaderMaterial
var quality=1
var floor_id=-1
var pieces={}
var fixtures={}
var shells=[]
var actors={}
var surfaces=[]
var floor_plan=[]
var wood=-1
var paint=-1
var mark
var grid
var floating
var sample=-1
var pivot=Vector3.ZERO
var zoom=-1
var yaw=.157
var pitch=.696
var heading=.157
var elevation=.696
var framing=false
var following=false
var follow_point=Vector3.ZERO

static func point(i:int):
 return Vector3((i%9-4)*2.,0.,(i/9-2.5)*2.)

func start(g,m):
 clear()
 quality=m.quality
 viewport=SubViewport.new()
 viewport.name="InteriorView"
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 room=House.new()
 viewport.add_child(room)
 room.prepare()
 camera=room.camera
 camera.current=true
 camera.set_orthogonal(13.,.1,90.)
 var sky=Environment.new()
 sky.background_mode=Environment.BG_COLOR
 sky.background_color=Color("34a7b9")
 sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color=Color("e9f4ff")
 sky.ambient_light_energy=.418
 sky.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=sky
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-51.,-33.,0.)
 sun.shadow_opacity=.79
 sun.shadow_bias=.035
 sun.shadow_normal_bias=1.12
 sun.shadow_blur=2.5
 sun.directional_shadow_max_distance=55.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.light_energy=.535
 sun.light_color=Color("fff0d2")
 room.add_child(sun)
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-27.,149.,0.)
 fill.light_energy=.127
 fill.light_color=Color("fff4e4")
 room.add_child(fill)
 sea=ShaderMaterial.new()
 sea.shader=SEA
 room.island(sea)
 mark=room.outline_node()
 grid=room.lattice()
 party=Party.new()
 resize(Rect2(0,0,800,408),quality)
 layout(m)
 update(m,0.)

func resize(area,detail):
 if not is_instance_valid(viewport) or not area.has_area():return
 quality=clampi(detail,0,2)
 field=area
 viewport.size=Vector2i((field.size*sqrt(PIXELS[quality]/field.get_area())).round())
 viewport.msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
 sun.shadow_enabled=quality>0
 party.animation.quality=quality
 _frame(0.)

func clear():
 if is_instance_valid(viewport):
  viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
  viewport.queue_free()
 viewport=null
 room=null
 party=null
 sun=null
 camera=null
 sea=null
 grid=null
 mark=null
 floating=null
 sample=-1
 surfaces.clear()
 fixtures.clear()
 pieces.clear()
 shells.clear()
 actors.clear()
 floor_plan.clear()
 floor_id=-1
 framing=false
 following=false
 zoom=-1
 yaw=.157
 pitch=.696
 heading=yaw
 elevation=pitch
 field=Rect2()

func layout(m):
 if not is_instance_valid(room):return
 var cells=m.draft.plan.cells
 var home=m.draft.home
 var theme=int(home.get("theme",0))
 var repaint=room.theme!=theme
 room.swatch(theme)
 var level=int(m.level)
 var base=level*54
 var rows=cells.slice(base,base+54)
 var wall_finish=int(m.draft.finish.walls[level])
 var floor_finish=int(m.draft.finish.floors[level])
 var build=[]
 for row in rows:build.append([row[0],row.slice(2)])
 # Changes to the panelling and the floor never recreate the people.
 # Moving a piece reuses both the walls and all unaffected fixtures.
 var rebuild=floor_id!=level or build!=floor_plan or repaint
 if rebuild or wood!=floor_finish:
  for unit in surfaces:unit.free()
  wood=floor_finish
  surfaces=room.boards(rows,level,wood)
 if rebuild or paint!=wall_finish:
  for unit in shells:unit.free()
  paint=wall_finish
  shells=room.casing(rows,level,paint,home.get("locks",{}))
 if floor_id!=level:focus(-1)
 floor_id=level
 floor_plan=build
 party.layout(room,cells,level)
 if is_instance_valid(floating):floating.free()
 floating=null
 sample=-1
 var changed=false
 for i in 54:
  var kind=int(rows[i][1])
  var turn=int(home.get("turns",{}).get(str(base+i),0))
  var stamp=[kind,turn,theme]
  if fixtures.get(i)==stamp:continue
  fixtures[i]=stamp
  changed=true
  if pieces.has(i):
   pieces[i].free()
   pieces.erase(i)
  if not kind:continue
  var node=room.object_at(kind)
  node.position=point(i)+Vector3.UP*.021
  node.rotation.y=-turn*PI*.5
  room.add_child(node)
  pieces[i]=node
 if changed:room.contacts(pieces)
 _frame(0.)

func project(i:int):
 if not is_instance_valid(camera) or i<0 or i>=54:return Vector2.INF
 return field.position+camera.unproject_position(point(i))*field.size/Vector2(viewport.size)

func _pixel(p):
 return (p-field.position)*Vector2(viewport.size)/field.size

func pick(p:Vector2):
 if not is_instance_valid(camera) or not field.has_point(p):return -1
 var q=_pixel(p)
 var at=Plane(Vector3.UP,0.).intersects_ray(camera.project_ray_origin(q),camera.project_ray_normal(q))
 if at==null:return -1
 var x=floori((at.x+9.)*.5)
 var y=floori((at.z+6.)*.5)
 return x+y*9 if x>=0 and x<9 and y>=0 and y<6 else -1

func hit(p:Vector2):
 var tile=pick(p)
 if not is_instance_valid(camera) or not field.has_point(p):return -1
 var q=_pixel(p)
 var origin=camera.project_ray_origin(q)
 var ray=camera.project_ray_normal(q)
 var best=INF
 var found=tile
 for i in pieces:
  var n=pieces[i]
  var box=n.transform*n.get_aabb()
  var test=box.intersects_ray(origin,ray)
  if test==null:continue
  var score=origin.distance_squared_to(test)
  if score>=best:continue
  best=score
  found=i
 return found

func focus(i:int):
 zoom=i
 framing=false
 if is_instance_valid(camera):_frame(0.)

func turn(delta:Vector2):
 if not delta.is_finite():return
 heading=clampf(heading-delta.x*.006,-1.12,1.12)
 elevation=clampf(elevation+delta.y*.006,.38,1.29)

func _frame(dt):
 if not field.has_area():return
 var blend=1. if dt<=0. or not framing else 1.-exp(-dt*13.)
 yaw=lerpf(yaw,heading,blend)
 pitch=lerpf(pitch,elevation,blend)
 var ratio=field.size.x/field.size.y
 var co=cos(yaw)
 var si=absf(sin(yaw))
 var plan_width=18.4*co+12.4*si
 var depth=12.4*co+18.4*si
 var tilt=pitch
 var destination=Vector3(0,.82,0)
 var height=maxf((depth*sin(tilt)+3.38*cos(tilt))+.34,(plan_width+.57)/ratio)
 if following or zoom>=0:
  destination=follow_point if following else point(zoom)
  destination.x=clampf(destination.x,-5.8,5.8)
  destination.z=clampf(destination.z,-4.07,4.39)
  destination.y=.86
  tilt=clampf(pitch-.13,.37,1.23)
  height=maxf(5.31,8.05/ratio) if following else maxf(6.3,10.26/ratio)
 pivot=pivot.lerp(destination,blend)
 camera.size=lerpf(camera.size,height,blend)
 camera.position=pivot+Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))*32.
 camera.look_at(pivot)
 framing=true

func _family(m,dt):
 var people=[]
 for person in m.people:
  var p=person.info.duplicate()
  p.key=person.key
  p.x=person.pos.x
  p.y=person.pos.y
  p.pose="walk" if person.moving else ("idle" if person.pose=="walk" else person.pose)
  p.target=person.target
  p.active=person.key==m.actor and m.mode=="walk"
  people.append(p)
  if p.pose=="idle" and party.actors.has(p.key):
   var a=party.actors[p.key]
   a.yaw=lerp_angle(a.yaw,person.yaw,1.-exp(-dt*14.))
 var decor={"style":m.style,"turns":m.draft.home.get("turns",{})}
 follow_point=party.update(room,people,decor,0,dt)
 for key in actors.keys():
  if not party.actors.has(key):
   actors[key].free()
   actors.erase(key)
 for p in people:
  if not actors.has(p.key):actors[p.key]=room.contact()
  var contact=actors[p.key]
  contact.visible=p.pose not in ["sleep","sit"]
  var pos=party.actors[p.key].actor.body.position
  contact.position=Vector3(pos.x,.035,pos.z)

func _selection(m):
 var preview=m.mode=="edit" and m.hover>=0 and m.item>0
 var at=m.hover if preview else m.selected
 mark.visible=at>=0 and m.mode=="edit"
 grid.visible=m.mode=="edit" and (m.item>0 or m.hover>=0)
 if mark.visible:
  mark.position=point(at)+Vector3.UP*(.06+.017*sin(m.elapsed*4.))
  mark.rotation.y=-m.rotation*PI*.5
  mark.material_override=room.bad if m.issue!="" else room.good
 var desired=int(m.item) if preview else -1
 if sample!=desired:
  if is_instance_valid(floating):floating.free()
  floating=null
  sample=desired
  if preview:
   floating=room.object_at(sample)
   room.add_child(floating)
 if preview:
  floating.position=point(m.hover)+Vector3.UP*.245
  floating.rotation.y=-m.rotation*PI*.5
  floating.material_overlay=room.collision if m.issue!="" else null
 for i in pieces:
  pieces[i].visible=not (preview and i==m.selected and fixtures[i][0]==m.item)

func update(m,dt):
 if not is_instance_valid(room):return
 if m.quality!=quality:resize(field,m.quality)
 if m.level!=floor_id:layout(m)
 _family(m,dt)
 following=m.mode=="walk" and m.follow and m.people.any(func(p):return p.key==m.actor)
 _frame(dt)
 _selection(m)
 room.animate(m,fixtures,pieces,dt)
 sea.set_shader_parameter("clock",m.elapsed)

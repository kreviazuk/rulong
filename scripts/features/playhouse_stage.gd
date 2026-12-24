extends RefCounted
# A miniature proscenium, with a separate orthographic camera and clock.
# The painted pieces are batched into one vertex-colour mesh for each set.
const Room=preload("res://scripts/features/ruby_room.gd")
const Builder=preload("res://scripts/features/decor_room.gd")
const Actors=preload("res://scripts/features/story_stage.gd")
const THEMES=["meadow","forest","castle","market","island","train","stars"]
const HEIGHT=4.
const PITCH=.367
const AXIS=1.39
const DEPTH=2.10
const TOP=.26
const INK="43233d"
const DARK="772940"
const GOLD="ffb634"
const LIGHT="ffe099"
const IVORY="fff3cb"
const JADE="1ea19c"
const WHITE="fffbea"
const PAPER=["fc6969","8ddadc","ffcd45","fb8bbe","fffaab","60e08d"]
var viewport
var room=Room.new()
var b
var players=[]
var collection={}
var decorations
var theme_id=""
var cast=[]
var selected_id=""
var seats={}
var complete=false
var elapsed=0.
var since=0.
var next_frame=0.
var shade
var confetti
var gleams=[]
var lamp
var prop_shadow
var boards_mesh
var puppet
var accent

func release():
 if is_instance_valid(viewport):viewport.free()
 viewport=null
 b=null
 players.clear()
 collection.clear()
 cast.clear()
 seats.clear()
 decorations=null
 theme_id=""
 selected_id=""
 complete=false
 confetti=null
 shade=null
 lamp=null
 prop_shadow=null
 puppet=null
 accent=null
 gleams.clear()

func _bake(parent,mesh=null):
 var obj=MeshInstance3D.new()
 obj.mesh=b._mesh() if mesh==null else mesh
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(obj)
 return obj

func _actor(g,id,x,scale):
 var person=g.person(id,b)
 person.home=Vector3(x,.023,-.09 if id==0 else .025)
 if id==16:g.style_ruby(person,scale)
 else:person.node.scale=Vector3.ONE*scale
 person.skin=ShaderMaterial.new()
 person.skin.shader=shade
 for bit in person.parts[0].find_children("*","MeshInstance3D",true,false):bit.material_override=person.skin
 players.append(person)

func _build(g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.size=Vector2i(1074,540)
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 b=Builder.new()
 viewport.add_child(b)
 b._primitives()
 b.mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 var camera=b.camera
 b.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=HEIGHT
 camera.near=.05
 camera.far=24.
 camera.position=Vector3(0,(HEIGHT*.5-AXIS)/cos(PITCH)+13.*sin(PITCH),13.*cos(PITCH))
 camera.rotation.x=-PITCH
 camera.current=true
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fff5fa")
 env.ambient_light_energy=.54
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("341933")
 var sky=WorldEnvironment.new()
 sky.environment=env
 b.add_child(sky)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-44,-28,0)
 key.light_color=Color("ffecc8")
 key.light_energy=.48
 key.shadow_enabled=true
 key.shadow_opacity=.32
 key.shadow_bias=.052
 key.shadow_normal_bias=.94
 key.directional_shadow_max_distance=18
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 b.add_child(key)
 lamp=DirectionalLight3D.new()
 lamp.rotation_degrees=Vector3(-35,133,0)
 lamp.light_energy=.25
 b.add_child(lamp)
 # The same fixed proscenium is used every time the player returns.
 if boards_mesh==null:
  _boards()
  _drapes()
  boards_mesh=b._mesh()
 _bake(b,boards_mesh)
 shade=Shader.new()
 shade.code=Actors.ACTION_SHADER
 _actor(g,0,-1.11,1.08)
 _actor(g,16,1.12,.969)
 _effects()
 var material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_color=Color(.04,.19,.19,.235)
 prop_shadow=CylinderMesh.new()
 prop_shadow.radial_segments=20
 prop_shadow.rings=0
 prop_shadow.top_radius=1.
 prop_shadow.bottom_radius=1.
 prop_shadow.height=.006
 prop_shadow.material=material

# y in painted scenery measures the projected height above the bottom rail.
# Compensate for the tilt, so the shapes keep their silhouettes at each depth.
func _point(x,y,z):
 return Vector3(x,(y-AXIS+z*sin(PITCH))/cos(PITCH),z)
func _tint(color):
 var c=Color(color)
 return c.lerp(c.srgb_to_linear(),.37).darkened(.045)
func _quad(a,c,d,e,k,l=-1):
 var idx=b.vertices.size()
 b.vertices.append_array(PackedVector3Array([a,c,d,e]))
 for i in 4:
  b.normals.append(Vector3.BACK)
  b.colors.append(_tint(l if i>=2 and l is String else k))
 b.indices.append_array(PackedInt32Array([idx,idx+2,idx+1,idx,idx+3,idx+2]))
func _paint(x,y,z,w,h,tone,tint=-1):
 _quad(_point(x-w*.5,y-h*.5,z),_point(x+w*.5,y-h*.5,z),
  _point(x+w*.5,y+h*.5,z),_point(x-w*.5,y+h*.5,z),tone,tint)
func _oval(x,y,z,w,h,c,rot=0.):
 b.oval(x,_point(x,y,z).y,z,w,h/cos(PITCH),.075,c,rot)
func _line(a:Vector2,c:Vector2,z,width,color):
 var edge=(c-a).orthogonal().normalized()*width*.5
 _quad(_point(a.x-edge.x,a.y-edge.y,z),_point(a.x+edge.x,a.y+edge.y,z),
  _point(c.x+edge.x,c.y+edge.y,z),_point(c.x-edge.x,c.y-edge.y,z),color)
func _curve(x,y,z,rx,ry,a0,a1,thick,color,n=24):
 var inner_x=maxf(0.,rx-thick) if thick<ry else 0.
 var inner_y=maxf(0.,ry-thick)
 for i in n:
  var a=lerpf(a0,a1,float(i)/n)
  var c=lerpf(a0,a1,float(i+1)/n)
  _quad(_point(x+rx*cos(a),y+ry*sin(a),z),_point(x+rx*cos(c),y+ry*sin(c),z),
   _point(x+inner_x*cos(c),y+inner_y*sin(c),z),_point(x+inner_x*cos(a),y+inner_y*sin(a),z),color)

func _spark(x,y,z,r,color,number=5,ground=false):
 # Faceted paper stars. The tips form a single silhouette with raised centre.
 var idx=b.vertices.size()
 var center=Vector3(x,y+.003,z) if ground else _point(x,y,z+.043)
 b.vertices.append(center)
 b.normals.append(Vector3.UP if ground else Vector3.BACK)
 b.colors.append(_tint(IVORY))
 for i in 2*number:
  var a=i*PI/number
  var dx=sin(a)*r*(1 if i%2==0 else .445)
  var dy=cos(a)*r*(1 if i%2==0 else .445)
  b.vertices.append(Vector3(x+dx,y,z-dy) if ground else _point(x+dx,y+dy,z))
  b.normals.append(Vector3.UP if ground else Vector3.BACK)
  b.colors.append(_tint(color))
  b.indices.append_array(PackedInt32Array([idx,idx+1+i,idx+1+(i+1)%(2*number)]))

func seat_center(i):
 return Vector3((i-1)*2.228,TOP,DEPTH)

func _boards():
 # Front apron, maple boards, staggered joints and brass footlights.
 b.b(0,-.15,.64,8.6,.278,4.93,"8e3640")
 var grain=["b97441","ce844a","d9935a","eab16b","ebad64","f9be71","dd9956","d38b48","b56436"]
 for j in 9:
  var z=-1.521+j*.533
  for i in 5:
   var x=(i-2)*2.135+(j%3-1)*.673
   b.b(x,-.039,z,2.123,.08,.523,grain[j])
   b.b(x-.38,.002,z+.15,.79,.006,.016,"e39849")
   b.b(x+.53,.002,z-.136,.64,.006,.01,"ffd587")
 for row in [[.01,3.046,.067,.092,"ffcf60"],[-.048,3.088,.044,.096,"ba492e"],[-.18,3.095,.223,.087,"6a263a"],[-.28,3.12,.035,.073,GOLD]]:
  b.b(0,row[0],row[1],8.5,row[2],row[3],row[4])
 for i in range(-10,11):
  b.oval(i*.384,-.166,3.168,.079,.079,.039,"dc6231")
  b.oval(i*.384,-.158,3.197,.06,.06,.045,"fff4b3")
 var pedestal=CylinderMesh.new()
 pedestal.radial_segments=30
 pedestal.rings=0
 pedestal.top_radius=1.
 pedestal.bottom_radius=1.
 pedestal.height=1.
 b.shapes[1]=pedestal.surface_get_arrays(0)
 for i in 3:
  var x=seat_center(i).x
  # Layered bases align with the three touch targets.
  for ring in [[.024,.862,.047,"bc663c"],[.082,.825,.111,"81373b"],[.113,.832,.056,"e48724"],[.154,.822,.054,"ffcb49"],[.207,.791,.068,"fff0b6"],[.243,.719,.022,"288888"],[.255,.65,.009,"9ee9cf"]]:
   b.tube(x,ring[0],DEPTH,ring[1],ring[2],ring[3])
  _spark(x,.262,DEPTH,.354,WHITE,5,true)
  for side in [-1,1]:_spark(x+side*.455,.265,DEPTH,.061,WHITE,4,true)

func _drapes():
 # The pleats have both depth and a rolling colour ramp. Mid-height cords
 # leave room for the actors and for props on the left and right pedestals.
 var dyes=["610d35","aa1542","dc2143","fc4641","d62039","8c0d33"]
 for side in [-1,1]:
  for j in 20:
   var t=j/20.
   var u=(j+1)/20.
   var w=.37+.51*pow(abs(t-.38)*1.7,1.35)
   var h=.37+.51*pow(abs(u-.38)*1.7,1.35)
   for i in 24:
    var a=float(i)/24
    var c=float(i+1)/24
    var z=.88+.091*sin(a*TAU*4)
    var z2=.88+.091*sin(c*TAU*4)
    var tone=dyes[i%6]
    _quad(_point((4.-a*w)*side,.72+t*3.45+.058*cos(4*a*TAU),z),
     _point((4.-c*w)*side,.72+t*3.45+.058*cos(4*c*TAU),z2),
     _point((4.-c*h)*side,.72+u*3.45+.058*cos(4*c*TAU),z2),
     _point((4.-a*h)*side,.72+u*3.45+.058*cos(4*a*TAU),z),tone)
  _line(Vector2(side*4,1.88),Vector2(side*3.55,1.985),1.008,.118,"e88d1b")
  _line(Vector2(side*4,1.919),Vector2(side*3.55,2.022),1.025,.057,LIGHT)
  _line(Vector2(side*3.602,2.02),Vector2(side*3.478,1.75),1.025,.028,LIGHT)
  _oval(side*3.469,1.73,1.03,.077,.08,GOLD)
  _oval(side*3.45,1.599,1.024,.076,.112,LIGHT)
  _spark(side*3.63,1.997,1.132,.153,GOLD)
  # Glowing side rails.
  _paint(side*3.968,2.75,1.24,.132,4.4,"ae4c27",GOLD)
  for i in range(9):_oval(side*3.944,1.04+i*.347,1.28,.045,.047,LIGHT)
 # Scalloped swags and their gold braid.
 for n in range(-2,3):
  var x=1.853*n
  var y=4.024-.068*abs(n)
  _paint(x,4.028,1.19,1.89,.423,"e6273b","bd1636")
  _curve(x,y,1.20,1.09,.49,-PI,0,1.09,"731133")
  _curve(x,y+.059,1.22,1.09,.489,-PI,0,.49,"ffcc62")
  _curve(x,y+.108,1.24,1.088,.493,-PI,0,.491,"e82043")
  _curve(x,y+.135,1.26,1.083,.46,-PI,0,.189,"ad1239")
  _curve(x,y+.18,1.28,1.08,.402,-PI,0,.402,"e32842")
 for j in range(-12,13):
  var x=j*.31
  var n=roundf(x/1.853)
  var mid=(x-n*1.853)/1.09
  var y=4.025-.068*abs(n)-.313*sqrt(1.-mid*mid)
  _oval(x,y,1.33,.034,.034,IVORY)
 _oval(0,3.871,1.39,.223,.223,DARK)
 _oval(0,3.871,1.49,.199,.199,GOLD)
 _oval(0,3.871,1.55,.171,.171,"174d64")
 _spark(0,3.871,1.67,.157,GOLD)
 for n in range(-2,2):
  var x=(n+.5)*1.853
  var y=3.793-.071*abs(n+.5)
  _line(Vector2(x,y-.045),Vector2(x,y-.32),1.35,.015,GOLD)
  _oval(x,y-.027,1.34,.094,.111,GOLD)
  _spark(x,y-.365,1.41,.133,GOLD)

func _effects():
 # One instanced draw for the confetti. No particle processing when idle.
 confetti=MultiMeshInstance3D.new()
 confetti.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.use_colors=true
 mm.instance_count=57
 var bit=BoxMesh.new()
 bit.size=Vector3(.052,.113,.015)
 var mat=StandardMaterial3D.new()
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 bit.material=mat
 mm.mesh=bit
 for i in mm.instance_count:mm.set_instance_color(i,Color(PAPER[i%PAPER.size()]))
 confetti.multimesh=mm
 b.add_child(confetti)
 _spark(0,AXIS,0,.107,"fff0a1",4)
 var first=_bake(b)
 for i in 9:
  var node=first if i==0 else first.duplicate()
  if i!=0:b.add_child(node)
  gleams.append(node)

func _set_theme(theme):
 if is_instance_valid(decorations):decorations.free()
 decorations=Node3D.new()
 b.add_child(decorations)
 theme_id=theme
 lamp.light_color=Color("e5bbfc" if theme in ["stars","forest"] else "c3ebff")
 match theme:
  "forest":_forest()
  "castle":_castle()
  "market":_market()
  "island":_island()
  "train":_train()
  "stars":_stars()
  _:_meadow()
 if not b.vertices.is_empty():_bake(decorations)

func _puppet():
 # One moving cutout slips between the static rear and front layers.
 puppet=_bake(decorations)
 accent=puppet.mesh.get_aabb().get_center()

func _move_puppet():
 var t=elapsed
 var turn=0.
 var drift=Vector3.ZERO
 match theme_id:
  "meadow":
   turn=.106*sin(t*2.134)
   drift.y=.061*cos(t*1.61)
  "castle":
   var shake=pow(maxf(0,sin(t*2.15)),3)
   turn=.212*shake*sin(t*24.)
   drift.y=.103*shake
  "forest":
   turn=.077*sin(t*1.08)
   drift.y=.037*sin(t*1.577)
  "market":
   drift.x=.108*sin(t*1.4)
   drift.y=.068*cos(t*2.211)
  "island":
   turn=.087*sin(t*11.2)
   drift.y=.066*absf(sin(t*5.6))
  "train":drift.x=.129*sin(t*1.814)
  "stars":
   turn=.104*sin(t*2.377)
   drift.y=.043*sin(t*3.029)
 puppet.rotation.z=turn
 puppet.position=accent-puppet.basis*accent+drift

func _prepare(items):
 for obj in collection.values():
  obj.node.free()
  obj.shadow.free()
 collection.clear()
 cast=items.duplicate()
 for key in cast:
  var mesh=room.prop(key)
  if mesh==null:continue
  var node=MeshInstance3D.new()
  node.mesh=mesh
  node.visible=false
  b.add_child(node)
  var box=mesh.get_aabb()
  var s=minf(.694/box.size.y,1.01/box.size.x)
  var foot=box.get_center()
  foot.y=box.position.y
  var ghost=MeshInstance3D.new()
  ghost.mesh=prop_shadow
  ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  ghost.scale=Vector3(s*box.size.x*.482,1.,maxf(.156,box.size.z*s*.551))
  b.add_child(ghost)
  collection[key]={"node":node,"shadow":ghost,"foot":foot,"size":s,"age":1.,"slot":-2}

func compose(g,theme:String,items:Array,placed:Dictionary,selected:String="",finished:bool=false):
 if not is_instance_valid(viewport):
  elapsed=0.
  _build(g)
 if theme_id!=theme:_set_theme(theme)
 if cast!=items:_prepare(items)
 if selected!=selected_id or seats!=placed or finished!=complete:since=0.
 complete=finished
 selected_id=selected
 seats=placed.duplicate()
 for key in collection:
  var bit=collection[key]
  var slot=int(placed.get(key,-1 if key==selected else -2))
  if slot>2 or slot< -2:slot=-2
  bit.node.visible=slot!=-2
  bit.shadow.visible=slot>=0
  if slot>=0:bit.shadow.position=seat_center(slot)+Vector3(-.048,.011,-.035)
  if bit.slot!=slot:
   bit.slot=slot
   bit.age=0.
 next_frame=0.
 _animate()

func _pose(person,side):
 var kid=side==1
 var t=elapsed
 var beat=sin(t*3.35+side)
 var speak=(.5+.5*sin(t*2.17+side*1.5))*(.57+.43*sin(12.45*t))
 var chosen=selected_id!="" and not seats.has(selected_id)
 var hop=0.
 if complete:hop=.16*pow(maxf(0.,sin(since*5.45+side*.58)),1.25)*exp(-since*.33)
 person.node.position=person.home+Vector3(0,hop,0)
 person.node.rotation.y=-side*(.277+.044*sin(t*1.69+side))
 person.rig.position.y=beat*.008
 person.rig.rotation.z=.016*beat
 var nod=.037*beat+(-.023 if chosen else -.18)
 var look=.13*sin(t*1.22+side)-(.244 if chosen else .025)
 person.skin.set_shader_parameter("turn",Vector3(nod,side*look,side*(.038+beat*.023)))
 person.skin.set_shader_parameter("blink",clampf(1.-abs(fposmod(t+side*.777,3.43)-2.017)/.113,0.,1.))
 person.skin.set_shader_parameter("voice",speak)
 person.skin.set_shader_parameter("smile",.88 if complete else .61)
 var wave=.5+.5*cos(t*2.+side*1.33)
 if chosen:wave=.06
 if complete:wave=1.
 var outer=person.parts[1 if side<0 else 2]
 outer.rotation.z=side*(.206+wave*(1.82+.27*sin(8.23*t+side)))
 outer.rotation.x=-.209-wave*.24
 var inner=person.parts[2 if side<0 else 1]
 inner.rotation.x=-.383-.174*beat
 inner.rotation.z=-side*(.64+.253*beat)
 if chosen:
  inner.rotation.z=-side*(1.29+.041*beat)
  inner.rotation.x=-.55
 elif complete:inner.rotation.z=-side*(1.88-.373*beat)
 elif kid:inner.rotation.z+=.13

func _animate():
 _move_puppet()
 _pose(players[0],-1.)
 _pose(players[1],1.)
 for entry in collection.values():
  if not entry.node.visible:continue
  var k=entry.slot
  var lift=0.
  var center=seat_center(k)
  var s=entry.size
  var sway=.089*sin(elapsed*2.3+k)
  if k<0:
   center=Vector3(.04,.652+.033*sin(elapsed*3.),.713)
   s*=.826
   sway*=1.85
  else:
   lift=.22*abs(sin(entry.age*10.2))*exp(-entry.age*5.)
  var prop=entry.node
  prop.rotation=Vector3(-.038,sway+(1-k)*.143 if k>=0 else sway,.0)
  prop.scale=Vector3.ONE*s*(1.-.21*exp(-entry.age*7.)*cos(13.*entry.age))
  prop.position=center-prop.basis*entry.foot+Vector3.UP*lift
 confetti.visible=complete
 if complete:
  var mm=confetti.multimesh
  for i in mm.instance_count:
   var phase=fposmod(since*(.31+.022*(i%5))+.381966*i,1.)
   var p=Vector3(sin(i*12.451)*3.+.177*sin(phase*8+i),3.55-3.38*phase,-.303-.268*(i%4))
   var spin=Basis.from_euler(Vector3(phase*9+i,phase*13+i,phase*18+i))
   mm.set_instance_transform(i,Transform3D(spin,p))
 for i in gleams.size():
  var star=gleams[i]
  var a=elapsed*4.16+i*3.81
  if selected_id!="" and not seats.has(selected_id) and i<3:
   star.position=Vector3(-.411+i*.472,1.033+(.38 if i==1 else .062)+.051*sin(a),.812)
   star.visible=true
  elif complete:
   star.position=Vector3(sin(i*2.851)*2.89,2.011+.346*cos(i*7.)+.092*sin(a),.68)
   star.visible=true
  else:star.visible=false
  if star.visible:
   star.rotation.z=.288*sin(a)
   star.scale=Vector3.ONE*(.387+.644*pow(.5+.5*sin(a),1.52))
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func tick(_g,dt):
 if not is_instance_valid(viewport):return
 elapsed+=dt
 since+=dt
 for entry in collection.values():entry.age+=dt
 next_frame+=dt
 if next_frame>=1./30.:
  next_frame=fmod(next_frame,1./30.)
  _animate()

func draw(g,x,y,w,h):
 if is_instance_valid(viewport):g.ui.draw_texture_rect(viewport.get_texture(),g.rect(x,y,w,h),false)

func _cloud(x,y,z,scale,tone=WHITE):
 for p in [[-.304,0,.219,.136],[.27,0,.222,.147],[-.08,.089,.216,.204],[.131,.051,.18,.16]]:
  _oval(x+p[0]*scale,y+p[1]*scale,z,p[2]*scale,p[3]*scale,tone)
 _paint(x,y-.069*scale,z+.007,.574*scale,.131*scale,tone)

func _field(c,d):
 for i in 7:
  var x=(i-3)*1.258
  _oval(x,1.774+.188*sin(3.334*i),-1.87,1.403,.599,c)
 for i in 8:
  var x=(i-3.5)*1.11
  _oval(x,1.611+.134*sin(i*4.212),-1.641,1.116,.431,d)

func _face(x,y,z,size):
 for side in [-1,1]:
  _oval(x+side*.36*size,y+.06*size,z,.072*size,.133*size,INK)
  _oval(x+side*.631*size,y-.111*size,z,.156*size,.095*size,"fb7251")
 _curve(x,y-.04*size,z,.205*size,.215*size,-PI+.12,-.12,.055*size,INK,9)

func _flower(x,y,z,s,col):
 for i in 5:
  var a=i*TAU/5.
  _oval(x+cos(a)*s*.554,y+sin(a)*s*.554,z,s*.43,s*.43,col)
 _oval(x,y,z+.064,s*.413,s*.413,GOLD)

func _meadow():
 _paint(0,2.61,-3.25,8.3,3.32,"fff9bc","42cfe2")
 for i in 6:
  _curve(0,1.86,-2.911,2.542-i*.126,1.562-i*.11,0,PI,.127,["f34e49","ff9a1f","ffda50","73ce6a","2da4c8","9e7ad6"][i],43)
 for side in [-1,1]:
  _cloud(side*2.264,2.388,-2.491,1.331)
  _cloud(side*2.71,3.015,-2.845,.762)
 _bake(decorations)
 for j in 12:
  var a=j*TAU/12.
  _line(Vector2.from_angle(a)*.362+Vector2(0,2.417),Vector2.from_angle(a)*.437+Vector2(0,2.417),-2.491,.048,GOLD)
 _oval(0,2.417,-2.491,.335,.335,"ffb525")
 _face(0,2.417,-2.354,.335)
 _puppet()
 _field("8ecb57","4bb46c")
 for s in [-1,1]:
  for i in 6:
   var x=s*(1.817+.287*i)
   var h=.427+.114*sin(i*7.+s)
   _line(Vector2(x,1.65),Vector2(x,1.65+h),-1.433,.042,"3e8748")
   _flower(x,1.65+h,-1.342,.092+.05*(i%2),[IVORY,"fc6476","ffdc3f"][i%3])

func _triangle(x,y,z,w,h,tone,lean=0.):
 var point=_point(x+lean,y+h,z)
 _quad(_point(x-w*.5,y,z),_point(x+w*.5,y,z),point,point,tone)

func _night():
 _paint(0,2.53,-3.8,8.4,3.24,"84509b","0e1c4a")
 for i in 39:
  var x=-3.492+6.994*fposmod(i*.381966,1.)
  var y=2.124+1.337*fposmod(i*.268514,1.)
  _spark(x,y,-3.636,.028+.019*(i%4),IVORY if i%3 else "a3d7ff",4)

func _forest():
 _night()
 _bake(decorations)
 # A paper disc rounds the moon while keeping the layered edge.
 _curve(0,2.815,-3.21,.478,.478,0,TAU,.48,"f29250",41)
 _curve(0,2.843,-3.09,.451,.469,0,TAU,.47,"ffe991",41)
 for side in [-1,1]:
  _curve(side*.172,2.805,-2.84,.092,.078,-PI,0,.023,INK,11)
  _oval(side*.294,2.732,-2.73,.067,.035,"ffa864")
 _curve(0,2.733,-2.84,.063,.05,-PI,0,.017,INK,9)
 _puppet()
 _cloud(.502,2.501,-2.524,.649,"cbb9ec")
 _cloud(-.441,2.398,-2.355,.792,"a0a4dd")
 _field("375991","204176")
 for side in [-1,1]:
  for i in 7:
   var x=(.56+i*.457)*side
   var z=-1.581+.059*(i%2)
   var h=.652+.228*i+.409*sin(2.773*i+side)
   _paint(x,1.834,z-.05,.123,.544,"332758")
   for j in 3:
    _triangle(x,1.96+(.25*j-.153)*h,z+j*.043,.68-.126*j,h*.53,
     [["164765","205378","216883"],["0a565d","197470","2b9484"]][i%2][j])
  for i in 4:
   var x=side*(1.997+.32*i)
   var y=1.971+.385*sin(2.423*i)
   _spark(x,y+.209,-1.066,.051,"ffdc56",4)
  # Tiny toadstools on the front layer.
  for i in 3:
   var x=side*(2.104+.449*i)
   _paint(x,1.886,-1.13,.148,.201,IVORY)
   _oval(x,1.994,-1.076,.183,.106,"e74a56")
   _oval(x-.057,2.029,-.987,.046,.032,WHITE)

func _castle():
 _paint(0,2.57,-3.89,8.41,3.56,"fff6aa","eb77a3")
 for s in [-1,1]:
  _cloud(s*2.717,2.936,-3.472,1.083)
  _cloud(s*.517,3.091,-3.386,.647)
  _paint(s*1.656,2.201,-2.982,2.681,.743,"aa5b74","fdbea2")
  for i in 9:_paint((.471+i*.314)*s,2.632,-2.91,.184,.165,"f8bda6")
  for i in 2:
   var x=s*(.639+i*1.7)
   var y=2.738-.08*i
   b.tube(x,_point(x,2.103,-2.643).y,-2.643,.313,1.262,"ffceac")
   _paint(x,y,-2.295,.702,.144,"e28e88")
   _triangle(x,y+.033,-2.271,.851,.617,"4547a7")
   _triangle(x-.089,y+.077,-2.236,.586,.549,"7169d2",.089)
   _paint(x,y+.644,-2.16,.039,.235,"a64254")
   _triangle(x+.086*s,y+.763,-2.113,.195,-.134,"ed4967",-.075*s)
   _oval(x,y-.234,-2.147,.086,.124,"663768")
   _paint(x,y-.313,-2.09,.168,.134,"663768")
 _field("bd6682","8d547e")
 # Mint scales on a giant egg and the first crack in its shell.
 _bake(decorations)
 _oval(0,2.292,-1.365,.373,.453,"ffeec9")
 for p in [[-.165,2.438],[.133,2.333],[.052,2.651],[-.082,2.131]]:
  _oval(p[0],p[1],-1.233,.071,.068,JADE)
 for i in 4:
  var x=-.331+i*.167
  _line(Vector2(x,2.449+.094*(i%2)),Vector2(x+.17,2.449+.094*((i+1)%2)),-1.168,.026,"824e51")
 _puppet()
 for side in [-1,1]:
  for i in 4:_spark((1.97+.308*i)*side,2.068+.385*sin(i*1.17),-1.11,.076,GOLD,4)
  for i in 4:_flower((2.167+.301*i)*side,1.997+.038*cos(i),-1.22,.121,"ff7394" if i%2 else "ffc149")

func _market():
 _paint(0,2.57,-3.7,8.4,3.5,"ffdc8c","5ac2d5")
 for s in [-1,1]:
  _paint(s*2.34,2.464,-2.941,2.125,1.607,"a95235","e59957")
  _paint(s*2.34,2.56,-2.825,1.825,.87,"713f41")
  _paint(s*2.34,2.431,-2.656,1.825,.094,"ffd67c")
  for i in 6:
   var x=(1.653+i*.229)*s
   _paint(x,2.626,-2.491,.174,.264,["e38639","ce4253","518b79"][i%3])
   _paint(x,2.624,-2.476,.15,.079,IVORY)
   _paint(x,2.763,-2.449,.195,.065,WHITE)
  for j in 2:
   var x=s*(2.137+j*.793)
   for i in 5:
    _oval(x+(i%3-1)*.196+(i/3)*.116,2.016+(i/3)*.161,-2.115,.144,.134,["ef4631","7fbc36"][j])
   _paint(x,1.959,-1.91,.724,.284,"b74b32","ea8644")
   _paint(x,2.084,-1.869,.727,.061,LIGHT)
   _paint(x,1.98,-1.859,.22,.062,"773b3b")
 for i in range(-8,9):
  var x=i*.407
  var c=IVORY if i%2 else "ef4a4c"
  _paint(x,3.324,-2.225,.412,.489,c)
  _oval(x,3.088,-2.184,.211,.11,c)
 _bake(decorations)
 _cloud(0,2.54,-2.13,1.029)
 _face(0,2.579,-1.907,.354)
 for i in 3:_oval((i-1)*.146,2.276-.061*(i%2),-1.87,.029,.069,"3c91c5")
 _puppet()
 _paint(0,1.881,-1.66,7.48,.257,"885046","d58453")
 _paint(0,2.02,-1.641,7.48,.057,"ffcb79")

func _sea(night=false):
 _paint(0,1.94,-2.754,8.34,.903,"135793" if night else "1d9ab0","5077c7" if night else "7ae5df")
 for i in 19:
  var x=-3.6+.406*i
  _paint(x,2.051+.201*sin(1.165*i),-2.607,.25+.021*(i%3),.02,"a2cedb" if night else IVORY)
 for i in range(-10,11):
  _curve(i*.362,2.113,-2.491,.191,.112,-PI,0,.025,"76bbdf" if night else "b2f5e6",11)
 for i in range(-7,8):
  _oval(i*.541,1.672+.061*cos(2.9*i),-1.873,.478,.237,"165686" if night else "63c8ba")

func _palm(x,z,s):
 for i in 8:_oval(x-.061*sin(i*.461)*s,1.923+i*.132,z,.1,.113,"954030" if i%2 else "cd7342")
 for i in 6:
  var t=-2.723+i*.845
  _oval(x+.341*cos(t),2.854+.218*sin(t),z+.101,.458,.117,"32764d" if i%2 else "72b532",rad_to_deg(t))
 for j in 3:_oval(x-.114+j*.109,2.806+.061*(j%2),z+.222,.103,.104,"894430")

func _island():
 _paint(0,2.61,-3.58,8.4,3.8,"ffe589","39bed8")
 _cloud(.56,3.08,-3.062,.635)
 _cloud(-1.995,2.836,-3.079,.982)
 _sea()
 _oval(0,1.764,-1.621,3.41,.333,"ffcf70")
 for s in [-1,1]:
  _palm(s*2.63,-1.271,s)
  _line(Vector2(s*.182,3.242),Vector2(-s*.182,2.954),-2.942,.07,"e8474a")
 _bake(decorations)
 _oval(0,2.451,-1.113,.474,.255,"8b372f")
 _paint(0,2.243,-1.02,.911,.418,"a34129","d27432")
 _paint(0,2.47,-.995,.937,.078,GOLD)
 for s in [-1,1]:_paint(.351*s,2.324,-.989,.063,.516,"ffbd37")
 _paint(0,2.435,-.927,.182,.148,GOLD)
 _oval(0,2.433,-.817,.031,.042,DARK)
 _face(0,2.238,-.783,.389)
 _puppet()
 for i in 7:
  _oval(.694*sin(i*2.09),2.026+.047*sin(i),-.929,.075,.04,GOLD)
  _spark(.494*cos(i*1.81),2.741+.096*sin(i),-1.089,.066,IVORY,4)

func _train():
 _paint(0,2.762,-3.83,8.4,3.124,"ffb350","dc6882")
 _oval(-2.327,2.79,-3.51,.443,.419,"ffe281")
 _sea()
 for i in 3:_cloud(-1.396+i*.471,3.163-.052*i,-3.107,.747-.126*i,IVORY)
 _paint(0,1.906,-1.958,7.34,.095,"554052")
 _paint(0,2.056,-1.764,7.34,.084,"65354e")
 _paint(0,2.088,-1.735,7.34,.02,LIGHT)
 _bake(decorations)
 for j in range(3):
  var x=1.302+j*1.254
  _paint(x,2.391,-1.815,1.155,.54,"125965","1b9197")
  _paint(x,2.673,-1.74,1.232,.092,"80393a")
  for i in 3:_paint(x+(i-1)*.336,2.457,-1.705,.219,.217,"ffde70")
  _paint(x+.628,2.187,-1.744,.206,.061,"613652")
  for s in [-1,1]:
   _oval(x+s*.321,2.121,-1.693,.133,.131,INK)
   _oval(x+s*.321,2.121,-1.574,.081,.079,"f46f45")
 _paint(0,2.446,-1.51,1.132,.612,"b72230","fa5942")
 _paint(0,2.804,-1.465,1.229,.104,INK)
 _paint(0,2.964,-1.441,.222,.284,"534055")
 _paint(0,3.079,-1.401,.328,.09,"3b293c")
 for s in [-1,1]:
  _paint(.396*s,2.58,-1.339,.216,.208,LIGHT)
  _oval(.369*s,2.127,-1.332,.174,.159,INK)
  _oval(.369*s,2.127,-1.172,.099,.094,"ffc03b")
 _oval(0,2.407,-1.103,.348,.344,INK)
 _oval(0,2.407,-.979,.288,.289,LIGHT)
 _face(0,2.414,-.864,.276)
 _paint(0,2.059,-.779,.77,.085,"c23535")
 _puppet()

func _stars():
 _night()
 _sea(true)
 for side in [-1,1]:
  _cloud(side*2.599,2.817,-3.01,.916,"7c8bd7")
  for i in 3:_spark((1.836+.536*i)*side,3.184-.291*(i%2),-2.941,.105+.038*(i%2),"ffdf7e")
 _spark(0,3.142,-3.193,.376,"ffcb26")
 _face(0,3.159,-3.01,.195)
 _bake(decorations)
 _paint(0,2.408,-2.046,.055,.769,"efaa41")
 _triangle(-.269,2.288,-2.023,.438,.501,"ff715d",.219)
 _triangle(.229,2.288,-2.047,.385,.381,IVORY,-.192)
 _triangle(.12,2.801,-2.017,.264,-.103,"ffa934",-.109)
 _quad(_point(-.37,1.992,-1.739),_point(.37,1.992,-1.739),_point(.634,2.221,-1.739),_point(-.634,2.221,-1.739),"91553f","e68549")
 _paint(0,2.223,-1.651,1.268,.061,LIGHT)
 for i in 3:_oval((i-1)*.213,2.102,-1.567,.049,.047,WHITE)
 _puppet()
 for i in range(-9,10):
  _curve(i*.394,2.029,-1.441,.207,.147,-PI,0,.039,"51bdda",12)


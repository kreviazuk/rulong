extends "res://scripts/features/decor_room.gd"
# Travel scenes are isolated from the player's street. The same live landscape
# powers the destination picker, walking, interactions and unobstructed views.
const RED="eb384e"
const JADE="00ae97"
const VIOLET="8454bb"
const ROSE="f95b9f"
const INK="29243d"
const SNOW="fffbea"
const AMBER="ffac0b"
const TAN="d19968"
const LILAC="bba0f5"
const MINT="79edca"
const CYAN="35c6ed"
const CRATE="a4553d"
const SWATCH=[RED,GOLD,JADE,VIOLET,ROSE]
const COAT=["ff4452","c47c41","173972","8a8944","df2179","24b8b8","223556","cc7d36","753e8d","00a1b5"]
const PITCH=.276
const DEPTH=-.60
const STATIONS=[-4.96,0.,4.96]
const HEIGHTS=[
 [1.56,1.,1.1],[1.18,.92,1.1],[1.,1.06,1.06],[1.32,1.02,1.79],[1.16,1.22,1.46],
 [1.18,1.07,1.24],[1.05,1.16,1.16],[.9,1.,1.11],[1.13,1.2,.92],[1.07,1.42,1.50]]
var region=0
var hero
var host
var elapsed=0.
var movers=[]
var sites=[]
var flags=[]
var flash
var active=-1
var effect=0.
var preview=true
var hero_pos=Vector2(-1.63,3.12)
var destination=hero_pos
var bits=0
var rng=RandomNumberGenerator.new()
var decorations=[]
var camera_target=Vector3(0,1.54,1.60)

func compose(g,id,npc,progress):
 region=id
 rng.seed=3203+id*1543
 surface=_viewport(g,Vector2i(1170,540))
 surface.transparent_bg=false
 surface.add_child(self)
 _primitives()
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 var cone=CylinderMesh.new()
 cone.height=1.
 cone.radial_segments=12
 cone.rings=0
 cone.top_radius=.03
 cone.bottom_radius=1.
 shapes.append(cone.surface_get_arrays(0))
 _lights()
 _lands()
 for i in 3:
  _prop(i)
  var obj=_bake()
  obj.position=Vector3(STATIONS[i],.025,DEPTH)
  sites.append(obj)
  _prize(i)
 _camera_flash()
 host=g.person(int(npc),self)
 hero=g.person(0,self)
 _uniform()
 host.node.position=Vector3(1.88,.022,1.68)
 hero.node.position=Vector3(hero_pos.x,.022,hero_pos.y)
 host.node.rotation.y=-.38
 hero.node.rotation.y=.31
 host.aim=-.38
 hero.aim=.31
 set_progress(progress)
 _update(.001)

func release():
 if is_instance_valid(surface):surface.queue_free()
func _lights():
 add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=8.95
 camera.near=.05
 camera.far=76.
 camera.current=true
 var layer=WorldEnvironment.new()
 add_child(layer)
 var env=Environment.new()
 layer.environment=env
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bcd9f8" if region in [1,8,9] else "fff7fa")
 env.ambient_light_energy=.63 if region in [1,8,9] else .59
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("64d4fd")
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-43,-34,0)
 key.light_energy=.44
 key.light_color=Color("ffe6c5")
 key.shadow_enabled=true
 key.shadow_opacity=.48
 key.shadow_bias=.065
 key.shadow_normal_bias=1.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_max_distance=35.
 add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-25,128,0)
 rim.light_color=Color("b7e6ff" if region in [1,8,9] else "ffdf96")
 rim.light_energy=.22
 add_child(rim)

func _bake(shadow=true,glow=false):
 var node=MeshInstance3D.new()
 node.mesh=_mesh()
 add_child(node)
 if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if glow:
  var material=mat.duplicate()
  material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  node.material_override=material
 return node
func _mobile(pos,kind,speed=1.,glow=false):
 var node=_bake(false,glow)
 node.position=pos
 movers.append([node,pos,kind,speed])
 return node
func _cone(x,y,z,r,h,color,tilt=0):
 stamp(4,Vector3(x,y,z),Vector3(r,h,r),color,Vector3(0,0,deg_to_rad(tilt)))
func _face(p,q,r,color):
 var idx=vertices.size()
 var n=(q-p).cross(r-p).normalized()
 if n.z<0:n=-n
 var tint=Color(color)
 for v in [p,q,r]:
  vertices.append(v)
  normals.append(n)
  colors.append(tint.lerp(tint.srgb_to_linear(),.54).darkened(.055))
 indices.append_array(PackedInt32Array([idx,idx+1,idx+2]))
func _ring(x,y,z,r,w,color,sectors=20,accent=""):
 for i in sectors:
  var u=PI*2*i/sectors
  b(x+sin(u)*r,y+cos(u)*r,z,2.08*r*tan(PI/sectors),w,w,color if accent=="" or floori(i*8./sectors)%2==0 else accent,-rad_to_deg(u))
func _star(x,y,z,r,color):
 for i in 5:
  var a=i*TAU/5
  var top=Vector3(x+sin(a)*r,y+cos(a)*r,z)
  var p=Vector3(x+sin(a-PI/5)*r*.45,y+cos(a-PI/5)*r*.45,z)
  var q=Vector3(x+sin(a+PI/5)*r*.45,y+cos(a+PI/5)*r*.45,z)
  _face(p,top,q,color)
  _face(p,q,Vector3(x,y,z),color)
func _sky(low,high,night=false):
 var z=-13.
 b(0,-1.,z,43,14.,.05,low)
 for i in vertices.size():
  colors[i]=Color(high if vertices[i].y>-.07 else low)
 # Stretch the colour gradient across the visible strip above the horizon.
  vertices[i].y=3.6 if vertices[i].y>-.07 else -.96
 if region==9:
  for i in range(18):
   var x=-13.5+i*1.73
   var ocean_z=-12.4
   var h=2.77+.19*cos(i*1.72)
   _face(Vector3(x,h,ocean_z),Vector3(x+.56,h,ocean_z),Vector3(x-1.26,-1.4,ocean_z),"35c6ec" if i%2 else "21a2d5")
  _bake(false,true)
  return
 oval(5.63,1.50,-12.60,.78,.78,.05,"fff8cc")
 if night:
  oval(5.38,1.70,-12.50,.65,.65,.05,high)
  for i in 66:
   var p=rng.randf_range(.014,.056)
   oval(rng.randf_range(-12.,12.),rng.randf_range(.1,2.7),-12.1,p,p,.02,WHITE)
 else:
  for i in 7:
   var x=-11.+3.45*i
   var y=.7+fmod(i*.89,1.8)
   oval(x,y,-11.,1.25,.14,.07,SNOW)
   oval(x-.27,y+.10,-11.,.38,.31,.05,SNOW)
   oval(x+.18,y+.08,-11.,.59,.23,.05,SNOW)
 _bake(false,true)
func _hills(tone,alt):
 for i in 12:
  var x=-14.+2.56*i
  oval(x,-.95,-10.,rng.randf_range(1.7,4.1),rng.randf_range(1.4,2.9),.74,tone if i%2 else alt)
 _bake(false,true)
func _wave(z,primary,secondary):
 b(0,-.19,z-5,32,.18,12,primary)
 for i in 48:
  var offset=rng.randf_range(.22,7.33)
  b(rng.randf_range(-12.,12.),-.088,z-offset,rng.randf_range(.2,1.45),.01,.073,secondary if i%4 else WHITE)
 _mobile(Vector3.ZERO,"wave",1.,true)
func _lane(base,track,line):
 b(0,-.23,4.,32,.415,16.,base)
 b(0,-.022,3.43,29,.025,5.44,track)
 for z in [.72,6.13]:b(0,-.006,z,31,.02,.11,line)
 for i in 24:
  b(-12.+i,0.,6.62,.74,.05,.36,line,0,3*sin(i))
func _wooden(x,z,w,d,color=WOOD):
 for i in ceili(d/.37):
  b(x,-.064,z-d*.5+i*.37,w,.128,.356,color if i%3 else OAK)
func _rail(z,col,alt):
 for i in 17:
  var x=i*1.55-12.4
  b(x,.42,z,.15,.91,.15,col)
  b(x,.855,z,.21,.11,.21,alt)
 for h in [.28,.75]:b(0,h,z,27,.09,.081,alt)
func _shrub(x,z,r,c1,c2):
 for i in 4:oval(x+r*(i-1.45)*.51,r*.24,z+.18*sin(3.66*i),r*.55,r*(.4+.14*sin(2.14*i)),r*.57,c2 if i%3 else c1)
func _fir(x,z,r,color,hi):
 tube(x,r*.29,z,r*.085,r*.58,WOOD)
 _cone(x,r*.46,z,r*.37,r*.56,color)
 _cone(x,r*.67,z,r*.30,r*.5,hi)
 _cone(x,r*.827,z,r*.21,r*.46,color)
func _tree(x,z,r,lo,hi):
 tube(x,.25*r,z,.056*r,.56*r,BARK)
 for s in [-1,1]:
  tube(x+s*.11*r,.49*r,z,.028*r,.356*r,WOOD,-s*33)
  oval(x+s*.19*r,.59*r,z,.23*r,.242*r,.26*r,lo)
 oval(x,.78*r,z,.31*r,.286*r,.31*r,hi)
 oval(x+.076*r,.706*r,z+.1*r,.27*r,.22*r,.3*r,hi)

func _uniform():
 var tone=COAT[region]
 if region in [0,1,3,7]:
  tube(0,1.67,0,.52,.052,GOLD if region!=1 else tone)
  tapered(0,1.76,0,.365,.23,GOLD if region!=1 else tone)
  tube(0,1.736,0,.373,.074,tone if region!=1 else JADE)
 elif region==6:_cap(0.,1.79,0.,.61)
 else:
  b(0.,1.61,.358,.68,.046,.288,tone,0,0,8)
  oval(0,1.659,0,.39,.214,.414,tone)
  _star(0,1.717,.422,.08,GOLD)
 b(.116,.89,.177,.119,.151,.026,SNOW)
 b(.116,.94,.196,.12,.036,.018,tone)
 var hat=_bake()
 hat.reparent(host.parts[0],false)
func _prize(i):
 var x=STATIONS[i]
 _star(0.,.15,0.,.14,GOLD)
 _star(0.,.15,.004,.097,WHITE)
 var flag=_bake(false,true)
 flag.position=Vector3(x+.42,HEIGHTS[region][i]+.43,DEPTH+.52)
 flags.append(flag)
func _camera_flash():
 for i in 8:
  var a=i*TAU/8
  b(.54*sin(a),.54*cos(a),0,.08,.24,.04,WHITE,-rad_to_deg(a))
 flash=_bake(false,true)
 flash.visible=false

func set_progress(completed):
 bits=completed
 for i in 3:flags[i].visible=bits&(1<<i)!=0
 for change in decorations:change[0].visible=bits&(1<<change[1])!=0
func celebrate(i):
 active=i
 effect=1.37
 set_progress(bits|(1<<i))
func locate(g,i):
 var position3=Vector3(STATIONS[i],HEIGHTS[region][i],DEPTH)
 return camera.unproject_position(position3)*g.view/Vector2(surface.size)
func ground(g,point):
 var pixel=point*Vector2(surface.size)/g.view
 var start=camera.project_ray_origin(pixel)
 var dir=camera.project_ray_normal(pixel)
 var v=start-dir*start.y/dir.y
 return Vector2(v.x,v.z).clamp(Vector2(-7.13,.83),Vector2(7.13,5.72))
func point_at(p):destination=p.clamp(Vector2(-7.13,.83),Vector2(7.13,5.72))
func _update(dt):
 elapsed+=dt
 effect=maxf(0.,effect-dt)
 var stride=sin(hero.phase)*hero.amount
 # The guide sidesteps to let players walk across the whole promenade.
 var dx=clampf((4.22-hero_pos.y)/2.6,0.,1.)*clampf(1.3-absf(hero_pos.x-1.88),0.,1.)
 host.node.position.z=lerpf(host.node.position.z,1.68-1.13*dx,1.-exp(-8.*dt))
 var diff=destination-hero_pos
 var walking=diff.length()>.025
 hero.amount=move_toward(hero.amount,1. if walking else 0.,dt*10.)
 if walking:
  hero_pos=hero_pos.move_toward(destination,dt*5.83)
  hero.aim=atan2(diff.x,diff.y)
 elif active>=0 and effect>0.:hero.aim=-.4 if hero_pos.x>0. else .4
 else:hero.aim=signf(host.node.position.x-hero_pos.x)*.5
 hero.node.position=Vector3(hero_pos.x,.019,hero_pos.y)
 hero.node.rotation.y=lerp_angle(hero.node.rotation.y,hero.aim,1.-exp(-14.*dt))
 hero.phase+=dt*13.2
 hero.parts[0].position.y=.05*absf(stride)+.02*sin(elapsed*2.6)
 for j in [1,2]:
  hero.parts[j].rotation.x=stride*.54*(-1 if j==1 else 1)
  hero.parts[j+2].rotation.x=stride*.74*(1 if j==1 else -1)
 var cheer=sin(clampf(effect/1.37,0.,1.)*PI)
 hero.parts[2].rotation.z=cheer*1.99
 host.node.rotation.y=lerp_angle(host.node.rotation.y,clampf((hero_pos.x-1.88)*.12,-.65,.65),1.-exp(-4*dt))
 host.parts[0].position.y=.018*cos(elapsed*2.9)
 host.parts[1].rotation.z=-.13-.24*maxf(0.,sin(elapsed*1.4))-.88*cheer
 host.parts[2].rotation.z=.145+.93*cheer
 var target3=Vector3.ZERO if preview else Vector3(hero_pos.x*.16,0.,(hero_pos.y-3.14)*.15)
 camera_target=camera_target.lerp(Vector3(0.,1.54,1.6)+target3,1.-exp(-5.*dt))
 camera.position=camera_target+Vector3(0.,29.*sin(PITCH),29.*cos(PITCH))
 camera.rotation.x=-PITCH
 for m in movers:
  var node=m[0]
  var p=m[1]
  var u=elapsed*m[3]
  match m[2]:
   "wave":node.position.x=p.x+.43*sin(u)
   "boat":node.position=p+Vector3(1.1*cos(u),.06*sin(u*4.),0.)
   "spark":node.position=p+Vector3(.23*cos(u),.39*sin(u*1.17),0.)
   "fire":node.scale.y=.93+.18*sin(u*13.)
   "plane":node.position.x=p.x+.14*sin(u)
   "wheel":
    node.rotation.z+=dt*m[3]*(1.7 if bits&2 else .75)
    for child in node.get_children():child.rotation.z=-node.rotation.z
   "windmill":node.rotation.z=u
   "tram":node.position.x=-16.+fposmod(u+8.,32.)
   "fish":node.position=p+Vector3(2.67*sin(u),.29*cos(u*3.),0.)
   "bubbles":node.position.y=p.y+fposmod(u,3.)-.9
 for i in 3:
  var obj=sites[i]
  var t=cheer if i==active else 0.
  var bob=(.073*sin(elapsed*1.93+i) if region==9 or (region==4 and i==2) else 0.)
  var jump=1.9 if region==6 and i==2 else .21
  obj.position.y=.025+t*jump+bob
  obj.rotation.z=(.07 if region in [3,9] else .15)*t*sin(elapsed*13.)+(.039*sin(elapsed*1.73+i) if region in [3,9] else 0.)
  if region==6 and i==2:obj.rotation.y=t*PI*2
  if region==7 and i==2:obj.rotation.z+=t*.56
  if region==1 and i==2:obj.rotation.z+=t*.22
  if region==4 and i==2:obj.position.y+=t*.66
  flags[i].position.y=HEIGHTS[region][i]+.67+.051*sin(elapsed*3+i)
  flags[i].scale=Vector3.ONE*(1.+t*.64)
 if active>=0:
  var pos=sites[active].position
  flash.visible=effect>.23 and (region!=9 or active!=1)
  flash.position=pos+Vector3(0.,HEIGHTS[region][active],.71)
  flash.scale=Vector3.ONE*(.59+1.22*cheer)
  flash.rotation.z=effect*.65
 surface.render_target_update_mode=SubViewport.UPDATE_ONCE
func _lands():
 match region:
  0:_shore()
  1:_camp()
  2:_terminal()
  3:_zoo()
  4:_fair()
  5:_hospital()
  6:_college()
  7:_farm()
  8:_mall()
  9:_reef()
 if vertices.size()>0:_bake()
func _palmtree(x,z,h,s):
 var top=Vector3(x+s*.53*h/4.,h,z)
 tube(x+s*.267*h/4.,h*.47,z,.123*h/4.,h*1.047,"a25430",-s*8)
 for i in 7:
  var a=i*TAU/7
  var d=Vector3(cos(a),0,sin(a))
  var p=top+d*h*.263+Vector3.UP*(.066*h+.147*sin(2.14*i))
  var w=Vector3(-d.z,.14,d.x)*h*.088
  var end=top+d*h*.497+Vector3.DOWN*h*(.067+.086*cos(i*2.4))
  var tone="37b664" if i%2 else "0c966d"
  _face(top,p+w,p+Vector3.UP*.14,tone)
  _face(top,p-w,p+Vector3.UP*.14,"6bc845")
  _face(p+w,end,p+Vector3.UP*.14,tone)
  _face(p-w,end,p+Vector3.UP*.14,"62bf41")
 for i in 3:oval(top.x+.18*(i-1),h-.15-.11*sin(i*2.3),z+.12,.19,.21,.17,"bb602c")
func _shore():
 _sky("fbe5ad","4ec8ff")
 _hills("5ebdc9","89d4c5")
 _wave(-1.91,"27bbda","76e0ea")
 oval(0,-.29,3.3,24,.235,6.13,"fffbcb")
 b(0,-.114,5.26,32,.21,13.76,"ffcf81")
 for i in 15:
  var x=i*1.48-10.
  oval(x,-.14,-1.72+.17*cos(i),1.3,.11,.45,SNOW)
 for i in 80:
  var p=rng.randf_range(.034,.13)
  oval(rng.randf_range(-9.,9.),-.02,rng.randf_range(-1.,7.6),p,.018,p*.54,WHITE if i%3==0 else "de9644")
 for s in [-1,1]:
  _palmtree(s*7.44,-1.54,4.35,-s)
  _palmtree(s*8.61,-1.36,2.8,s)
  _shrub(s*7.83,-.42,1.11,JADE,"5ac24b")
  for k in 3:oval(s*(7.24+k*.54),.03,.65,.48,.28,.31,"cf9577")
 for j in 5:b(5.9+j*.43,.025,4.42,.438,.014,2.19,RED if j%2 else WHITE)
 _bake()
 for i in 2:
  b(0,.128,0,2.,.26,.41,"2573a6")
  oval(0,.203,0,1.21,.171,.26,WHITE)
  tube(0,1.34,0,.031,2.25,BARK)
  _face(Vector3(.05,.43,0),Vector3(1.,.43,0),Vector3(.05,2.21,0),RED if i==0 else GOLD)
  _face(Vector3(-.09,.43,0),Vector3(-.97,.43,0),Vector3(-.09,1.78,0),WHITE)
  var boat=_mobile(Vector3(-3.36 if i==0 else 2.89,0,-5.72-i*2.6),"boat",.31+.09*i)
  if i==1:boat.scale=Vector3.ONE*.65
func _tent(x,z,r,col):
 b(x,.11,z,2.8*r,.18,2.4*r,"a25939")
 for s in [-1,1]:
  b(x+s*r*.75,1.02*r,z,.1,2.53*r,2.44*r,col,s*37)
  b(x+s*r*.735,1.02*r,z+1.23*r,.091,2.56*r,.065,WHITE,s*37)
  b(x+s*r*1.51,.25,z+1.55*r,.045,.54,.04,WOOD,s*5)
 _face(Vector3(x-1.45*r,0,z+1.18*r),Vector3(x+1.45*r,0,z+1.18*r),Vector3(x,r*2.01,z+1.18*r),GOLD)
 _face(Vector3(x-.64*r,.06,z+1.2*r),Vector3(x+.64*r,.06,z+1.2*r),Vector3(x,r*1.64,z+1.2*r),"543449")
 tube(x,2.02*r,z,.067,2.82*r,BARK,0,90)
func _camp():
 _sky("ff914f","344282",true)
 _hills("313958","354979")
 _wave(-2.72,"2a5e94","70b4cc")
 _lane("5d8858","a96c55","c6905d")
 for s in [-1,1]:
  for j in 7:
   _fir((3.48+j*.93)*s,-6.+j*.57,2.83+.61*sin(j*5.32),"0c6059","26825a")
  _fir(s*7.83,-2.,4.89,"144d55","17735f")
  _shrub(7.32*s,-.5,1.02,"156251","4b9446")
 _tent(-4.34,-3.09,1.29,"ff6a31")
 _tent(4.08,-3.42,1.07,JADE)
 for s in [-1,1]:tube(s*5.69,1.79,-2.1,.065,3.58,WOOD)
 for i in 16:
  var x=-5.52+i*.736
  var h=2.24+.036*x*x
  b(x,h,-2.05,.78,.034,.036,BARK,rad_to_deg(atan(.072*x)))
  oval(x,h-.126,-2.02,.08,.14,.08,SWATCH[i%5])
 _bake()
 for i in 19:oval(rng.randf_range(-8.,8.),rng.randf_range(1.,3.6),-.76,.04,.04,.04,"ffff62")
 _mobile(Vector3.ZERO,"spark",1.16,true)
func _terminal():
 _sky("dcffff","5ba1e2")
 _hills("9ec6d9","8dc2d7")
 b(0,-.145,-7.,35,.16,12.,"7895a8")
 _lane("708fa2","d3e4e6",WHITE)
 for i in 8:
  b(i*3.-11.,.001,3.46,.023,.008,5.22,"a1b8bf")
  b(i*3.-11.,.007,5.74,1.11,.02,.11,GOLD)
 tube(6.41,1.2,-7,.49,2.55,"b9d8dc")
 tapered(6.41,2.47,-7.,1.065,.43,NAVY)
 tube(6.41,2.8,-7,.96,.51,"3e8eb2")
 tube(6.41,3.14,-7,1.11,.24,WHITE)
 tube(6.41,3.56,-7,.038,1.,RED)
 for i in 9:
  var x=-12.+i*3.
  b(x,2.32,-1.77,.112,4.64,.17,"32618c")
  b(x,.08,-1.77,.28,.23,.32,"35536e")
 for j in [.36,3.5,4.7]:b(0,j,-1.82,31,.13,.19,"416a8a")
 for i in 3:
  var x=STATIONS[i]
  b(x,.278,DEPTH,2.48,.535,1.45,BLUE)
  b(x,.55,DEPTH,2.56,.08,1.5,SNOW)
  b(x,.28,DEPTH+.74,2.22,.15,.04,CYAN)
 _bake()
 oval(0.,1.26,0.,4.97,.751,.765,WHITE)
 b(-2.95,1.41,.538,1.91,.18,.14,"235582")
 b(.68,1.03,.735,7.68,.102,.128,"21afd3")
 for i in 16:oval(-1.67+i*.27,1.425,.761,.076,.104,.024,NAVY)
 b(.659,1.08,1.41,1.31,.19,3.46,WHITE,0,27)
 b(1.41,.75,2.,1.85,.53,.72,BLUE)
 oval(.52,.75,2.,.23,.327,.353,NAVY)
 b(3.33,2.03,-.05,.99,2.88,.31,"1875be",-31)
 b(3.58,2.41,.119,1.15,.28,.218,GOLD,-17)
 for x in [-3.06,2.68]:tube(x,.27,.07,.277,.26,INK,0,90)
 _mobile(Vector3(-1.58,0.,-5.87),"plane",.44)
func _zoo():
 _sky("fff4b5","6fd3f6")
 _hills("babc72","79b790")
 _lane("92c247","fed88e","e5ac62")
 for i in 8:
  _tree(-9.73+i*2.82,-5.91,2.51+.44*sin(i*1.96),"3ba063","84c14a")
  _shrub(-8.75+2.76*i,-3.91,1.65,"499541","67b741")
 for s in [-1,1]:
  var x=s*7.55
  _tree(x,-2.54,4.73,"158555","5eb53a")
  _shrub(x,-.2,1.28,"367d3d","8fc957")
 for j in 5:
  var x=-6.27+.32*j
  tube(x,1.29,-1.46,.074,2.71+.19*sin(j),GREEN,6*sin(j*2.3))
  for k in 3:oval(x-.15+.12*k,1.6+.32*k,-1.41,.229,.083,.119,LEAF,27*k)
 for i in 6:
  var x=3.3*cos(i*TAU/6.)
  var z=1.04*sin(i*TAU/6.)-.87
  oval(x,.271,z,.57,.37,.48,"c99e6c")
 oval(0,0.,-.52,2.79,.126,1.21,"59cccd")
 for i in 17:
  var x=-9.76+i*1.22
  tube(x,.39,.59,.092,.79,OAK)
  tube(x,.79,.59,.14,.17,WOOD)
 b(0,.47,.591,26,.14,.134,TAN)
func _fair():
 _sky("ffc459","ab4f9d")
 _hills("814c89","7167b3")
 _lane("bc5884","ffc673","fff693")
 for i in 18:b(i-9.,.009,6.64,.88,.035,.37,SWATCH[i%5])
 for s in [-1,1]:
  var x=6.26*s
  b(x,.95,-3.56,2.66,1.81,1.78,ROSE)
  b(x,1.3,-2.61,2.34,.98,.13,"6f305d")
  b(x,.82,-2.59,2.62,.19,.31,WHITE)
  for i in 7:
   var dx=i*.43-1.29
   b(x+dx,2.02,-3.17,.423,.15,1.87,WHITE if i%2 else RED,0,0,17)
   oval(x+dx,1.76,-2.242,.225,.252,.098,WHITE if i%2 else RED)
  _cone(x,2.57,-3.44,1.87,1.45,"ef3f59")
  _star(x,3.37,-3.44,.27,GOLD)
  for j in 3:
   var y=2.15+sin(j)*.52
   var ax=s*(7.7+.31*j)
   tube(ax,.89,-1.,.017,2.,BLUE)
   oval(ax,y,-1.,.28,.35,.28,SWATCH[(j+2)%5])
  _shrub(7.74*s,-.22,.88,ROSE,"8a3576")
 for x in [-1.,1.]:
  b(x,.98,-4.1,.19,3.29,.24,RED,-x*31.)
  b(x,2.56,-4.31,.15,4.42,.19,SNOW,x*57.)
 _bake()
 for k in 2:_ring(0.,0.,0.,1.71+k*.187,.069,SNOW if k==0 else RED,48)
 for i in 12:
  var a=i*TAU/12.
  b(.92*cos(a),.92*sin(a),0.,1.875,.039,.052,BUTTER,rad_to_deg(a))
  oval(1.82*cos(a),1.82*sin(a),.064,.064,.064,.064,GOLD)
 tube(0.,0.,.073,.416,.15,RED,0,90)
 _star(0.,0.,.16,.37,GOLD)
 var wheel=_mobile(Vector3(0.,2.37,-4.26),"wheel",.28)
 for i in 12:
  var a=i*TAU/12.
  var paint=SWATCH[i%5]
  oval(0.,-.179,.26,.277,.205,.179,paint)
  tube(0.,-.016,.26,.193,.19,BUTTER)
  oval(0.,.103,.26,.245,.103,.153,paint)
  var cabin=_bake()
  cabin.reparent(wheel,false)
  cabin.position=Vector3(1.931*cos(a),1.931*sin(a),0.)
func _whiteboard(x,y,z,tone):
 b(x,y,z,1.31,.77,.096,WHITE)
 b(x,y,z+.053,1.204,.683,.07,tone)
 for i in 3:b(x-.081*i,y+.163-.161*i,z+.102,.994-.163*i,.048,.02,SNOW)
func _flowerbed(x,z,tone,r,py=0.):
 for s in [-1,1]:
  oval(x+.164*r*s,py+.212*r,z,.188*r,.383*r,.12*r,LEAF,s*48)
 for i in 5:
  var a=i*TAU/5.
  oval(x+.139*r*sin(a),py+(.49+.139*cos(a))*r,z+.1*r,.133*r,.128*r,.08*r,tone)
 oval(x,py+.49*r,z+.127*r,.092*r,.102*r,.068*r,GOLD)
func _hospital():
 _sky("fcfffe","acdfff")
 _hills("b0ded1","93d0c1")
 _lane("c1efeb","9eddda","71bdc7")
 for i in 18:
  b(i*1.4-11.2,.009,3.4,.033,.023,5.24,"d9f5df")
 for i in 4:b(0.,.009,1.27+i*1.36,22,.019,.029,"d9f5df")
 for s in [-1,1]:
  b(5.64*s,1.45,-4.39,5.65,3.24,.123,"abeced")
  for i in 6:b((2.55+i)*s,1.91,-4.28,.085,3.08,.09,SNOW)
  b(5.6*s,1.05,-4.18,5.92,.103,.12,SNOW)
  b(5.6*s,3.16,-4.16,6.,.53,.169,BLUE)
  b(7.04*s,2.,-4.04,.38,4.03,.59,WHITE)
  _whiteboard(7.04*s,2.284,-3.709,BLUE)
  b(4.304*s,.58,-2.72,3.73,1.025,.31,"fab455",0,0,-11)
  for i in 4:
   b((3.+.89*i)*s,.43,-2.37,.854,.18,.81,PINK)
   b((3.+.89*i)*s,.221,-2.36,.074,.44,.46,NAVY)
  b(7.31*s,.41,-2.07,.91,.77,.96,"727cb2")
  _tree(7.31*s,-2.,1.86,JADE,GREEN)
 b(0,2.,-4.287,5.16,4.1,.31,"299caa")
 b(0,2.,-4.054,4.93,3.93,.36,"47b4bd")
 for x in [-1.61,1.61]:
  b(x,1.37,-3.78,.63,.723,.161,SNOW)
  for j in 3:b(x-.032*j,1.54-.181*j,-3.676,.48-.057*j,.063,.02,BLUE)
 for s in [-1,1]:
  b(.54*s,1.28,-3.69,.95,2.51,.25,"a8d3d7")
  b(.54*s,1.73,-3.52,.74,1.09,.064,"6cb8ce")
  b(.194*s,1.1,-3.36,.079,.57,.12,SNOW)
 # Sunrise emblem above the doors.
 tube(0.,3.15,-3.75,.718,.19,WHITE,0,90)
 tube(0.,3.15,-3.63,.41,.12,GOLD,0,90)
 for i in 8:
  var a=i*TAU/8.
  b(.547*sin(a),3.15+.547*cos(a),-3.63,.065,.112,.065,CORAL,-rad_to_deg(a))
 for i in 3:
  var x=STATIONS[i]
  b(x,.217,DEPTH,2.51,.437,1.19,BLUE)
  b(x,.437,DEPTH,2.65,.075,1.34,WHITE)
func _college():
 _sky("ffdda3","ff9d94")
 _hills("f7b77d","f4d59c")
 _lane("7ab24b","d3a56a","ffda9c")
 b(0.,1.63,-5.61,12.2,3.33,2.46,"b75a41")
 b(0.,3.39,-5.61,12.81,.35,2.89,"6e4564")
 for i in 12:
  var x=i-5.5
  b(x,2.22,-4.29,.692,1.08,.102,NAVY)
  b(x,2.217,-4.217,.607,.94,.083,"ffd68a")
  b(x,2.23,-4.165,.065,1.08,.038,BARK)
  b(x,2.33,-4.161,.611,.067,.042,BARK)
  b(x,.595,-4.215,.634,.791,.07,NAVY)
 b(0.,2.06,-4.12,2.69,4.1,1.39,"a64f39")
 b(0.,4.09,-4.,2.86,.18,1.47,WHITE)
 _face(Vector3(-1.73,4.14,-3.2),Vector3(1.73,4.14,-3.2),Vector3(0.,5.07,-3.2),NAVY)
 tube(0.,3.27,-3.33,.731,.166,GOLD,0,90)
 tube(0.,3.27,-3.219,.593,.11,SNOW,0,90)
 b(0.,3.5,-3.144,.067,.46,.052,BARK)
 b(.129,3.164,-3.117,.38,.073,.043,BARK,-34)
 b(0.,1.22,-3.16,1.84,2.41,.48,BARK)
 for s in [-1,1]:
  b(.46*s,1.09,-2.86,.806,2.044,.14,WOOD)
  for j in 3:b(.46*s,1.68-j*.53,-2.72,.61,.426,.081,BARK)
  for j in 3:
   var x=s*(1.22+j*1.33)
   tube(x,1.29,-2.87,.17,2.58,BUTTER)
   tube(x,.142,-2.87,.224,.273,WHITE)
  b(s*2.81,2.57,-2.84,3.76,.21,.613,BUTTER)
  _tree(s*6.37,-3.19,4.18,"b84834","fc8b35")
  _tree(s*8.2,-2.1,4.43,"eb7024","ffc632")
  _shrub(s*7.41,-1.22,1.3,"6b9945","96bd3f")
  for i in 18:
   oval(s*rng.randf_range(.33,8.94),.015,rng.randf_range(-.5,6.2),.118,.013,.071,CORAL if i%2 else GOLD,0,rng.randf_range(-60.,60.))
 for i in 3:
  tube(STATIONS[i],.224,DEPTH,1.08,.453,CRATE)
  tube(STATIONS[i],.495,DEPTH,1.12,.099,TAN)
func _farm():
 _sky("ffe399","6bd7fe")
 _hills("bed35f","9fcc5b")
 _lane("92c74b","e6af64","bd7b33")
 _rail(-2.13,WHITE,BUTTER)
 for i in 13:
  oval(-10.+i*1.66,.014,-7.22,1.75,.02,3.82,GOLD if i%2 else GREEN,0,19)
 _tree(-7.,-4.,3.72,"49863d","94bc3f")
 _tree(7.5,-4.,3.72,"64a73c","95bc3b")
 b(-3.62,1.21,-4.53,4.1,2.44,2.48,"e54333")
 for s in [-1,1]:
  var x=-3.62+s
  b(x,2.99,-4.53,2.69,.269,3.02,"633f49",-s*32)
  b(x,2.944,-2.92,2.72,.098,.086,SNOW,-s*32)
  b(x,1.17,-3.19,.118,2.33,.08,SNOW)
  b(x-s*.54,.946,-3.175,.809,1.96,.12,"a13330")
  for sign_ in [-1,1]:b(x-s*.54,.972,-3.087,.064,2.03,.06,BUTTER,sign_*20)
 _face(Vector3(-5.69,2.34,-3.23),Vector3(-1.54,2.34,-3.23),Vector3(-3.624,3.72,-3.23),RED)
 b(-3.62,2.355,-3.12,4.22,.109,.122,SNOW)
 b(-3.62,2.942,-3.158,.75,.734,.13,WHITE)
 b(-3.62,2.945,-3.069,.59,.586,.104,BARK)
 tube(-.7,1.53,-5.12,.79,3.08,"b4bebb")
 oval(-.7,3.084,-5.12,.81,.63,.81,RED)
 for h in [.37,1.42,2.65]:tube(-.7,h,-5.12,.81,.097,BLUE)
 tapered(4.334,1.461,-5.16,1.072,2.938,SNOW)
 _cone(4.334,3.374,-5.16,1.073,1.27,RED)
 for i in 3:b(4.334,.701+i*.73,-4.225,.334,.436,.139,NAVY)
 for s in [-1,1]:
  for i in 4:_flowerbed(s*(6.57+i*.495),-.4+.331*cos(i),GOLD if i%2 else WHITE,1.23+.36*sin(i))
 _bake()
 for i in 4:
  var a=i*PI/2.
  b(.873*sin(a),.873*cos(a),0.,.106,1.97,.141,BARK,-rad_to_deg(a))
  b(1.336*sin(a),1.336*cos(a),.12,.343,1.202,.108,WHITE,-rad_to_deg(a))
  b(1.781*sin(a),1.781*cos(a),.20,.336,.174,.13,CORAL,-rad_to_deg(a))
 tube(0.,0.,.18,.23,.26,"bd5530",0,90)
 _mobile(Vector3(4.334,2.546,-3.882),"windmill",-.67)
func _mall():
 _sky("ea687e","152051",true)
 _lane("495284","6e7196","ffb67e")
 for i in 21:
  var x=-11.81+i*1.186
  var h=rng.randf_range(2.4,4.77)
  var z=-8.+.54*sin(i)
  var tone=[NAVY,"455486","593b7f"][i%3]
  b(x,h*.5,z,1.16,h,1.72,tone)
  for j in 9:
   if .33*j>h-.4:break
   for k in 3:
    if rng.randf()<.58:b(x+(k-1)*.354,.35+.33*j,z+.9,.203,.159,.041,[PINK,CYAN,GOLD][(k+i)%3])
  b(x,h+.054,z,1.105,.09,1.69,ROSE if i%2 else CYAN)
 b(0,1.62,-5.2,28,.16,1.72,"41567a")
 for i in 7:b(-8.+2.93*i,.79,-5.2,.32,1.56,.51,"41567a")
 for s in [-1,1]:
  var x=s*6.24
  b(x,1.53,-2.9,3.869,3.06,2.101,"40205d")
  b(x,2.89,-1.81,3.96,.13,.173,ROSE)
  for i in 4:
   b(x+(i-1.5)*.908,1.15,-1.726,.805,1.982,.142,BLUE if i%2 else VIOLET)
   b(x+(i-1.5)*.908,1.32,-1.631,.661,.115,.092,CYAN if i%2 else PINK,29)
  b(x,2.355,-1.62,4.07,.16,.37,CYAN)
  _star(x,3.07,-1.62,.63,GOLD)
  _shrub(x+s*1.68,-.11,.91,"354676","7c4787")
 for i in 3:
  var x=STATIONS[i]
  tube(x,.231,DEPTH,1.028,.468,"47497a")
  tube(x,.481,DEPTH,1.046,.096,[CYAN,ROSE,GOLD][i])
  tube(x,.521,DEPTH,.959,.065,"9c65a4")
 _bake()
 b(0.,.55,0.,7.92,1.11,1.38,WHITE)
 b(0.,.18,.729,7.868,.166,.084,RED)
 for i in 9:b((i-4)*.836,.672,.71,.607,.456,.085,NAVY)
 for s in [-1,1]:oval(s*3.93,.55,0.,.38,.54,.61,WHITE)
 _mobile(Vector3(0,1.71,-5.12),"tram",2.75)
func _fish(x,y,z,r,tone,d):
 oval(x,y,z,.44*r,.23*r,.149*r,tone)
 oval(x+r*d*.224,y+.058*r,z+.13*r,.048*r,.049*r,.039*r,INK)
 _face(Vector3(x-r*d*.26,y,z),Vector3(x-r*d*.624,y+.187*r,z),Vector3(x-r*d*.614,y-.201*r,z),tone)
 for q in [-.19,.023]:oval(x+q*d*r,y,z+.017*r,.069*r,.216*r,.149*r,SNOW,-11*d)
func _reef():
 _sky("1c3ba5","18d4ea")
 b(0.,-.094,5.82,32.,.164,11.41,"144770")
 for i in 3:b(0.,.008,1.01+i*2.887,25.,.026,.071,"4ca5b6")
 b(0.,-.424,-5.87,31.,.717,12.68,"7498bf")
 for x in [-9.,-3.,3.,9.]:
  b(x,.171,.326,5.96,.305,.218,BLUE)
  b(x,.335,.323,5.97,.059,.241,CYAN)
 for i in 6:b(-13.+5.14*i,2.223,-8.,.115,6.,.177,"34bef6",-19)
 for s in [-1,1]:
  var x=s*7.94
  b(x,2.471,-.58,.56,5.41,.84,"32417c")
  b(x,2.471,-.068,.19,5.4,.19,"509fce")
  b(x-s*1.128,4.213,-.56,.6,3.91,.832,"344c7e",s*34.)
  for i in 6:
   var px=x-s*rng.randf_range(.04,1.89)
   var h=rng.randf_range(.99,2.42)
   oval(px,h*.447,-3.,.18,h*.58,.16,JADE if i%2 else MINT,rng.randf_range(-22.,22.))
 for i in 32:
  var x=rng.randf_range(-9.,9.)
  var z=rng.randf_range(-3.,-1.55)
  var r=rng.randf_range(.24,.83)
  oval(x,.088,z,r,r*.58,r*.68,"5266bc" if i%2 else VIOLET)
  var hue=[ROSE,RED,CYAN,MINT][i%4]
  for j in 3:
   oval(x+(j-1)*.11,r*.5,z,.11,r*.83,.114,hue,(1-j)*24)
 _bake()
 for i in 13:
  _fish(0.,0.,0.,rng.randf_range(.77,1.48),[GOLD,RED,ROSE,CYAN][i%4],1 if i%2 else -1)
  _mobile(Vector3(rng.randf_range(-8.,8.),rng.randf_range(1.36,3.25),-5.),"fish",rng.randf_range(.33,.7)*(1 if i%2 else -1))
 for i in 17:
  var r=rng.randf_range(.029,.109)
  oval(rng.randf_range(-7.,7.),rng.randf_range(.12,2.24),-2.31,r,r,.075,"86eaff")
 _mobile(Vector3.ZERO,"bubbles",.49,true)
# Each action can leave a physical change in the scene. Build those changes
# separately so re-entering a district restores them without replaying rewards.
func _change(i):
 var node=_bake(false,true)
 node.position=Vector3(STATIONS[i],.025,DEPTH)
 decorations.append([node,i])
func _dot_eyes(y,z,x=.178,size=.044):
 for s in [-1,1]:
  oval(s*x,y,z,size,size*1.24,size*.78,INK)
  oval(s*x+.011,y+.018,z+size*.74,size*.27,size*.31,size*.23,SNOW)
func _cap(x,y,z,r):
 tube(x,y,z,.35*r,.41*r,INK)
 b(x,y+.224*r,z,1.23*r,.081*r,1.17*r,NAVY,0,35)
 tube(x+.713*r,y+.03*r,z+.097*r,.034*r,.39*r,GOLD)
 oval(x+.717*r,y-.16*r,z+.112*r,.071*r,.12*r,.068*r,GOLD)
func _book(y,color):
 b(0.,y,0.,1.063,1.338,.189,color,-8)
 b(.021,y-.026,.015,1.076,1.277,.125,SNOW,-8)
 b(0.,y,.096,1.063,1.338,.039,color,-8)
 b(-.458,y-.058,.124,.043,1.32,.019,WHITE,-8)
 b(.055,y+.421,.128,.623,.071,.027,GOLD,-8)
 b(.041,y+.303,.128,.468,.047,.027,BUTTER,-8)
func _prop(i):
 match region:
  0:_beach_toys(i)
  1:_camp_gear(i)
  2:_luggage(i)
  3:_animals(i)
  4:_parade(i)
  5:_gifts(i)
  6:_graduation(i)
  7:_harvest(i)
  8:_shopping(i)
  9:_marine(i)
func _beach_toys(i):
 match i:
  0:
   for j in 7:b(.276*(j-3),.014,.44,.282,.028,1.62,CYAN if j%2 else WHITE)
   _change(i)
   tube(0.,1.242,0.,.052,2.46,WOOD)
   for j in 12:
    var a=j*TAU/12.
    var u=(j+1)*TAU/12.
    var p=Vector3(1.437*cos(a),1.864,1.437*sin(a))
    var q=Vector3(1.437*cos(u),1.864,1.437*sin(u))
    var color=RED if j%2 else WHITE
    _face(p,q,Vector3(0.,2.538,0.),color)
    _face(p,q,(p+q)*.5+Vector3.DOWN*.16,color)
   oval(0.,2.54,0.,.084,.085,.084,GOLD)
   for s in [-1,1]:
    b(s*.56,.49,0.,.579,.98,.077,"34b9c4",0.,0.,-25.)
    b(s*.56,.314,.312,.579,.059,.675,SNOW,0.,0.,7.)
    for a in [-1,1]:b(s*.56+a*.299,.274,.312,.053,.521,.062,OAK,0.,0.,21.)
  1:
   tube(0.,1.735,0.,.027,.963,CRATE)
   _face(Vector3(0.,2.198,0.),Vector3(.669,1.986,0.),Vector3(0.,1.823,0.),RED)
   _change(i)
   var sand="d58b48"
   b(0.,.319,0.,1.612,.631,.86,sand)
   for a in [-1,0,1]:
    var h=1.43 if a==0 else .95
    tapered(.731*a,h*.5,0.,.373,h,"efb467")
    for k in 4:
     b(a*.731+.185*sin(k*PI*.5),h,cos(k*PI*.5)*.171,.162,.24,.135,"f3c465")
   b(0.,.219,.441,.33,.44,.04,BARK)
   oval(0.,.441,.441,.166,.147,.054,BARK)
   tapered(1.143,.238,.426,.241,.479,RED)
   tube(1.143,.473,.426,.216,.064,WHITE)
  2:
   for j in 5:oval(-.61+j*.28,.031,.479,.14,.033,.069,SNOW)
   _change(i)
   _ring(0.,.925,0.,.72,.374,RED,32,WHITE)
   b(0.,.936,-.141,.076,1.843,.107,OAK)
   oval(0.,1.863,-.141,.088,.095,.09,BARK)
   oval(-.85,.398,.273,.4,.4,.407,CYAN)
   oval(-.79,.425,.325,.213,.397,.377,WHITE,22)
   oval(-.787,.422,.35,.106,.379,.399,RED,22)
func _camp_gear(i):
 match i:
  0:
   tube(0.,1.276,0.,.364,.839,"ffff80")
   _change(i)
   tube(0.,.242,0.,.693,.449,BARK)
   tube(0.,.46,0.,.646,.051,OAK)
   tapered(0.,.68,0.,.48,.338,JADE)
   tube(0.,1.258,0.,.368,.879,"ff993d")
   for s in [-1,1]:b(s*.38,1.249,.046,.079,.924,.074,NAVY)
   tube(0.,1.691,0.,.47,.162,BLUE)
   _cone(0.,1.866,0.,.463,.252,JADE)
   _ring(0.,1.832,0.,.338,.052,INK)
   tube(0.,.83,0.,.479,.099,NAVY)
  1:
   b(.324,1.131,0.,.05,1.863,.04,OAK,-23)
   oval(.699,1.945,0.,.161,.205,.161,SNOW,-28)
   _change(i)
   for j in 8:
    var a=j*TAU/8.
    oval(.829*sin(a),.122,.829*cos(a),.255,.147,.248,"867283")
    b(.4*sin(a),.25,.4*cos(a),.175,.214,1.149,BARK,0.,rad_to_deg(a))
   _bake().position=Vector3(STATIONS[i],0.,DEPTH)
   for j in [-1,1]:_cone(.19*j,.784,0.,.385,1.108,"ff5a0e",j*11)
   _cone(0.,.959,.094,.398,1.553,GOLD,-8)
   _cone(.001,.713,.285,.358,.952,"fff57f",7)
   _mobile(Vector3(STATIONS[i],0.,DEPTH),"fire",.92,true)
   oval(0.,.17,0.,.226,.091,.183,RED)
  2:
   for j in range(3):b(.64+.18*j,1.698+.136*j,.083,.214,.048,.048,WHITE,-33)
   _change(i)
   for x in [-1.,1.]:
    for z in [-1.,1.]:b(.424*x,.239,.231*z,.099,.477,.097,WOOD)
   b(0.,.49,0.,1.185,.083,.724,OAK)
   oval(-.32,.714,0.,.479,.456,.174,OAK,-15)
   oval(-.2,1.13,0.,.368,.368,.174,OAK,-15)
   b(.098,1.71,.035,.154,1.47,.101,BARK,-21)
   b(.356,2.369,.093,.217,.439,.153,WOOD,-21)
   tube(-.26,1.028,.171,.182,.067,INK,0,90)
   for j in range(-1,2):b(.082+j*.039,1.571,.215,.012,1.786,.019,WHITE,-21)
func _luggage(i):
 match i:
  0:
   b(.493,1.721,.293,.244,.349,.074,GOLD,-21)
   b(.54,1.854,.331,.102,.053,.041,BARK,-21)
   _change(i)
   for s in [-1,1]:
    oval(s*.483,.632,0.,.089,.116,.114,INK)
    b(s*.189,1.963,0.,.053,.57,.051,NAVY)
   b(0.,2.25,0.,.496,.103,.095,NAVY)
   b(0.,1.279,0.,1.485,1.108,.561,CORAL)
   for s in [-1,1]:
    b(s*.46,1.28,.287,.087,1.125,.071,GOLD)
    b(s*.46,1.145,.351,.146,.136,.071,NAVY)
   _star(0.,1.4,.303,.232,SNOW)
  1:
   _star(.334,.706,.166,.138,GOLD)
   _change(i)
   _book(1.256,NAVY)
   _ring(.014,1.149,.14,.268,.044,GOLD)
   _ring(.014,1.149,.14,.146,.023,GOLD)
   b(.014,1.149,.14,.569,.029,.032,GOLD)
  2:
   _star(.641,1.47,.224,.142,GOLD)
   _change(i)
   b(0.,1.119,0.,1.766,.838,.078,WHITE,8)
   b(-.011,1.424,.073,1.793,.163,.081,BLUE,8)
   for j in 11:b(-.346+.047*j,1.02+.0065*j,.073,.021+.015*(j%2),.293,.037,INK,8)
   for j in 4:b(.369+.108*j,1.062+.0143*j,.073,.03,.306,.041,NAVY,8)
   _star(-.633,.989,.118,.178,GOLD)
   b(.286,1.171,.134,.072,.436,.069,INK)
   for k in [0,1]:_ring(.379,1.078+.187*k,.131,.109,.046,INK)
func _animals(i):
 match i:
  0:
   tube(.436,1.172,.586,.051,.956,"a3db46",-21)
   oval(.707,1.421,.585,.205,.093,.067,LEAF,-18)
   _change(i)
   oval(0.,.688,.013,.64,.691,.481,INK)
   oval(0.,.622,.251,.521,.602,.394,SNOW)
   for s in [-1,1]:
    oval(s*.459,1.74,.024,.248,.264,.226,INK)
    oval(s*.536,.831,.36,.2,.404,.212,INK,-s*26)
    oval(s*.433,.215,.456,.244,.278,.223,INK)
   oval(0.,1.434,.082,.686,.619,.538,SNOW)
   for s in [-1,1]:
    oval(s*.228,1.437,.582,.18,.198,.103,INK,s*22)
    oval(s*.205,1.467,.671,.038,.055,.034,WHITE)
   oval(0.,1.214,.616,.124,.083,.075,INK)
  1:
   oval(-.86,1.729,.157,.059,.058,.043,CYAN)
   oval(-1.111,1.523,.114,.087,.093,.064,CYAN)
   _change(i)
   oval(0.,.551,0.,1.069,.81,.819,"8574ac")
   for s in [-1,1]:
    oval(s*.481,1.249,.048,.155,.176,.134,"b078a0")
    oval(s*.375,1.158,.474,.184,.198,.184,"9687bf")
   _dot_eyes(1.178,.631,.357,.073)
   oval(0.,.736,.701,.732,.369,.266,"b993c0")
   for s in [-1,1]:
    oval(s*.331,.841,.942,.067,.041,.041,"634674")
    b(s*.331,.505,.94,.128,.169,.147,WHITE)
  2:
   oval(-.414,1.926,.561,.394,.116,.103,GREEN,-36)
   oval(-.532,2.093,.594,.22,.114,.132,LEAF,12)
   _change(i)
   for s in [-1,1]:
    b(s*.295,.407,0.,.157,.846,.161,GOLD)
    b(s*.295,.114,0.,.182,.146,.206,BARK)
   oval(0.,.828,0.,.791,.432,.461,AMBER)
   tube(.092,1.621,.15,.213,1.519,GOLD,-9)
   for k in 4:oval(.053+.071*k,1.27+.288*k,.351,.121,.103,.056,"b95d28")
   oval(.237,2.338,.218,.474,.484,.42,GOLD)
   for s in [-1,1]:
    oval(.237+s*.451,2.549,.127,.261,.121,.107,AMBER,17*s)
    tube(.237+s*.172,2.768,.166,.049,.388,OAK)
    oval(.237+s*.172,2.989,.166,.093,.112,.104,BARK)
    oval(.237+s*.198,2.415,.588,.055,.083,.062,INK)
   oval(.115,2.15,.617,.395,.216,.276,"ffc284")
   for s in [-1,1]:oval(.108+s*.151,2.184,.869,.037,.035,.029,BARK)
func _parade(i):
 match i:
  0:
   for j in range(5):
    oval(-.6+.25*j,1.986+.13*sin(j*2),.06,.126,.135,.127,WHITE)
   _change(i)
   b(0.,.772,0.,1.16,1.45,.874,RED)
   for j in 3:b(-.366+j*.366,.776,.44,.176,1.439,.079,SNOW)
   for j in 25:
    oval(rng.randf_range(-.558,.558),rng.randf_range(1.426,1.669),rng.randf_range(-.42,.43),.176,.142,.155,SNOW if j%2 else BUTTER)
   _star(0.,.793,.492,.35,GOLD)
  1:
   for j in 7:_star(.94*cos(.899*j),1.669+.94*sin(.899*j),.062,.092,WHITE)
   _change(i)
   b(0.,.802,0.,.124,1.572,.127,VIOLET,-12)
   tube(0.,.108,0.,.553,.183,ROSE)
   _star(.249,1.701,.015,.768,GOLD)
   _star(.249,1.701,.039,.516,"fdf371")
  2:
   _star(.56,2.31,.651,.237,SNOW)
   _change(i)
   for j in [-1,1,0]:
    var h=1.914+.412*j*j
    b(.25*j,h*.485,0.,.027,h,.025,WHITE,-j*13)
    oval(.519*j,h,.47 if not j else .04,.46,.594,.444,[CYAN,ROSE,GOLD][j+1])
    oval(.519*j-.16,h+.156,.858 if not j else .433,.089,.128,.057,WHITE)
   tube(0.,.151,0.,.381,.259,GOLD)
func _gifts(i):
 match i:
  0:
   for s in [-1,1]:oval(s*.102,1.15,.451,.116,.082,.077,RED,s*21)
   _change(i)
   oval(0.,.886,0.,.398,.427,.377,OAK)
   for s in [-1,1]:
    oval(s*.346,1.827,0.,.214,.227,.193,OAK)
    oval(s*.346,1.831,.126,.164,.164,.06,PINK)
    oval(s*.367,.989,.181,.141,.297,.129,OAK,-s*29)
    oval(s*.227,.626,.346,.186,.195,.169,TAN)
   oval(0.,1.479,0.,.512,.477,.467,OAK)
   oval(0.,1.324,.439,.213,.131,.11,BUTTER)
   _dot_eyes(1.536,.433)
   oval(0.,1.363,.541,.061,.043,.038,INK)
  1:
   _star(.271,.724,.183,.111,GOLD)
   _change(i)
   _book(1.14,ROSE)
   oval(.041,1.052,.126,.29,.194,.019,WHITE)
   oval(.214,1.224,.124,.139,.151,.025,WHITE)
   oval(.268,1.235,.158,.025,.03,.028,INK)
  2:
   for j in 5:_star(-.56+.28*j,1.9+.19*cos(j),.03,.091,GOLD)
   _change(i)
   tapered(0.,.84,.0,.406,.72,MINT)
   for j in [-1,0,1]:
    tube(.21*j,1.329,0.,.039,.977,LEAF,-j*27)
    _flowerbed(.388*j,.119,GOLD if j==0 else RED,.893,1.123+.265*cos(j*2.3))
func _graduation(i):
 match i:
  0:
   _star(.23,1.016,.339,.169,GOLD)
   _change(i)
   b(0.,.702,0.,1.676,.349,.76,WOOD)
   tube(0.,1.075,0.,.222,1.58,BUTTER,86)
   tube(0.,1.075,0.,.238,.16,RED,86)
   for s in [-1,1]:b(.057*s,.911,.221,.101,.36,.066,RED,s*21)
  1:
   _star(.462,1.646,.485,.135,WHITE)
   _change(i)
   b(0.,1.031,0.,1.411,.877,.513,INK)
   b(.127,1.459,0.,.618,.23,.426,NAVY)
   b(-.456,1.436,.071,.216,.14,.298,RED)
   for j in 3:tube(.062,.994,.338+.106*j,.396-.053*j,.111,[NAVY,"a8c5de","235283"][j],0,90)
   oval(.178,1.095,.622,.062,.066,.046,WHITE)
  2:
   _star(.672,.838,.326,.11,WHITE)
   _change(i)
   _cap(0.,.816,0.,1.23)
func _harvest(i):
 match i:
  0:
   for j in range(4):oval(-.53+.31*j,.967+.183*j,.17,.064,.069,.054,WHITE)
   _change(i)
   b(0.,.209,0.,2.019,.371,1.02,"b87239")
   for j in range(4):
    var x=-.691+.413*j
    _cone(x,.663,0.,.219,.843,"f87120",182+6*sin(j))
    for s in [-1,1]:oval(x+s*.081,1.145,0.,.109,.224,.096,GREEN,s*27)
  1:
   _star(.194,1.548,.31,.12,WHITE)
   _change(i)
   tapered(0.,.393,0.,.949,.769,OAK)
   for y in [.096,.652]:tube(0.,y,0.,.75 if y>.4 else .951,.061,BARK)
   for j in 7:
    var x=sin(j*TAU/7.)*.568
    var z=cos(j*TAU/7.)*.568
    var y=.90+.131*sin(j*4.6)
    oval(x,y,z,.293,.302,.281,RED)
    oval(x+.011,y+.308,z,.168,.058,.078,LEAF,20)
   oval(0.,1.253,0.,.316,.311,.314,RED)
   oval(.103,1.58,.036,.192,.059,.061,GREEN,19)
  2:
   for j in 5:oval(-1.26-.073*j,1.02-.126*j,.068,.043,.065,.043,CYAN)
   _change(i)
   _ring(.599,.659,0.,.389,.128,JADE)
   _ring(0.,.981,0.,.423,.091,LEAF)
   tube(0.,.497,0.,.587,.932,GREEN)
   tube(-.849,.792,0.,.119,1.02,GREEN,45)
   tube(-1.177,1.121,0.,.217,.197,LEAF,44)
   for j in 3:_flowerbed(-1.26+.41*j,.481,PINK,.502)
func _shopping(i):
 match i:
  0:
   _star(-.219,1.081,.442,.184,GOLD)
   _change(i)
   _ring(0.,1.642,0.,.313,.067,BARK)
   b(0.,1.072,0.,1.383,1.075,.761,"ffbf65")
   b(0.,1.551,0.,1.429,.166,.78,WOOD)
   b(0.,1.078,.396,.152,1.072,.053,RED)
  1:
   _star(.496,1.657,.241,.129,SNOW)
   _change(i)
   b(0.,1.312,0.,.552,1.563,.123,WOOD)
   for j in 3:tube(0.,1.296,.082+.074*j,.553-.058*j,.116,[GOLD,"ca6817",SNOW][j],0,90)
   b(0.,1.441,.318,.046,.316,.061,INK)
   b(.095,1.228,.32,.251,.061,.044,INK,-37)
   for j in 12:oval(.347*sin(j*PI/6),1.294+.347*cos(j*PI/6),.359,.023,.023,.025,BARK)
  2:
   _star(.562,1.042,.452,.153,GOLD)
   _change(i)
   b(0.,.664,0.,1.862,.191,.82,SNOW)
   oval(-.507,.806,0.,.481,.185,.374,RED)
   b(.324,1.002,0.,1.057,.552,.739,RED)
   b(-.101,1.028,0.,.663,.292,.733,RED,29)
   for i2 in 3:b(.047+i2*.169,1.048,.394,.075,.351,.067,SNOW,-27)
func _marine(i):
 match i:
  0:
   _star(.19,1.178,.039,.141,BUTTER)
   _change(i)
   _star(0.,1.071,0.,1.049,"ff662c")
   for j in 5:
    for k in 3:
     var r=.273+.174*k
     oval(r*sin(j*TAU/5.),1.071+r*cos(j*TAU/5.),.031,.038,.041,.033,"ffb333")
   _dot_eyes(1.084,.033)
  1:
   for j in range(3):oval(-1.016-.096*j,1.886+.186*j,.026,.091,.097,.098,"83eafb")
   _change(i)
   for s in [-1,1]:
    oval(s*.535,1.122,.171,.481,.121,.233,GREEN,s*28)
    oval(s*.524,1.394,-.165,.612,.162,.219,JADE,-s*28)
   oval(.072,1.428,0.,.771,.521,.524,LEAF)
   oval(.072,1.416,.257,.597,.461,.393,"aada59")
   oval(-.684,1.464,.511,.342,.323,.331,GREEN)
   oval(-.764,1.524,.827,.069,.077,.047,INK)
   for j in 3:oval(-.316+.386*j,1.785,.338,.161,.101,.163,GREEN)
  2:
   for j in 3:oval(.68+.116*j,1.836+.222*j,.116,.083,.088,.083,"ffaaef")
   _change(i)
   oval(0.,1.742,0.,.782,.564,.562,"fe78d8")
   for j in 5:
    var x=-.567+j*.284
    oval(x,1.532,.127,.229,.242,.364,"ff92e2")
    for k in 4:oval(x+.075*sin(k*1.535+j*2.),1.27-k*.224,.013,.049,.172,.054,LILAC,17*sin(k*2.+j))
   _dot_eyes(1.756,.544,.214,.063)

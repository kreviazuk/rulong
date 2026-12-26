extends RefCounted

# The placement stage never pays or consumes stock. The order owner handles the
# first request for help immediately, even if the player leaves mid-delivery.
signal assisted(game)
const Builder=preload("res://scripts/features/decor_room.gd")
const PAGE="screen/drop_table"
const CMD=PAGE+"/"
const MODES=["cn","en","audio"]
const SPOTS={
 "left":["to the left of the flowers","Left of flowers"],
 "front":["in front of the flowers","In front of flowers"],
 "between":["between the flowers and the books","Between flower and book"],
 "behind":["behind the books","Behind book"],
 "right":["to the right of the books","Right of book"]}
const HEADER=88.
const FOOTER=73.
const PITCH=.625
const IVORY="fff5d4"
const TEAL="178579"
const OAK="b96f41"
const WALNUT="794833"
const GOLD="ffc251"
var order={}
var finish=Callable()
var clean=true
var mode="cn"
var selected=""
var tip=false
var error=""
var elapsed=0.
var spoken_at=0.
var pointer=-1
var pressed=""
var anchor=Vector2.ZERO
var dragging=false
var finger=Vector2.ZERO
var view=Vector2.ZERO
var inset=0.
var field=Rect2()
var weight=1.
var center=Vector2.ZERO
var spots={}
var pads={}
var bag_origin=Vector2.ZERO
var wing_x=0.
var viewport
var stage
var bag
var parcel_mesh
var from=Vector2.ZERO
var lifted=-1.
var guest
var flowers
var spot_radius=0.

func register(v):
 v.add_screen("drop_table",paint,close,command)

func start(g,row,on_finish:Callable):
 _release()
 if row.get("spot") not in SPOTS or not row.get("drop") is Array or row.drop.size()!=2:
  if on_finish.is_valid():on_finish.call(g,false,false)
  return
 order=row.duplicate(true)
 finish=on_finish
 clean=true
 selected=""
 mode="cn" if g.s.cn else "en"
 tip=false
 error=""
 elapsed=0.
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 _arrange(g)
 g.display(PAGE)
 _listen(g)

func _release():
 _let_go()
 finish=Callable()
 _clear_stage()
 if is_instance_valid(viewport):viewport.free()
 viewport=null

func _let_go():
 pointer=-1
 pressed=""
 dragging=false

func _clear_stage():
 guest=null
 bag=null
 flowers=null
 spots.clear()
 pads.clear()
 if is_instance_valid(stage):stage.free()
 stage=null

func _return(g,ok):
 if not is_instance_valid(viewport):return
 var action=finish
 var perfect=ok and clean
 _release()
 if action.is_valid():action.call(g,ok,perfect)

func close(g):_return(g,false)

func _listen(g):
 g.say_english(order.drop[0])
 spoken_at=elapsed

func _help(g):
 if clean:
  clean=false
  assisted.emit(g)

func _pick(g,spot):
 if spot!="" and not SPOTS.has(spot):return
 if selected!=spot or dragging:
  from=finger if dragging else _current()
  lifted=elapsed
 selected=spot
 error=""
 _let_go()
 g.ui.queue_redraw()

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(viewport):return
 if op.begins_with("put:"):
  var spot=op.trim_prefix("put:")
  if spot in SPOTS:_pick(g,spot)
  return
 match op:
  "listen":_listen(g)
  "cn","en","audio":
   mode=op
   if mode=="audio":_listen(g)
  "undo":_pick(g,"")
  "hint":
   _help(g)
   tip=true
   error=""
   _listen(g)
  "submit":
   if selected=="":error="empty"
   elif selected==order.spot:_return(g,true)
   elif error!=selected:
    _help(g)
    error=selected
    g.say_english(_correction())
  "repeat":
   if error in SPOTS:g.say_english(_correction())

func _correction():return "That's "+SPOTS[error][0]+"."
func _current():return bag_origin if selected=="" else spots[selected]

func _bounds(key):
 var radius=spot_radius+7.
 return Rect2(spots[key]-Vector2(radius,39),Vector2(radius*2.,78))
func _under(pos):
 for key in SPOTS:
  if _bounds(key).has_point(pos):return key
 return ""
func _on_bag(pos):
 return Rect2(_current()-Vector2(46,75)*weight,Vector2(92,95)*weight).has_point(pos)

func capture_input(g,e):
 if g.page!=PAGE or not is_instance_valid(viewport):return false
 var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
 var mouse=(e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=-1
 if not mouse and not touch:return false
 var id=e.index if touch else 99
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if id!=pointer:return false
  finger=e.position
  if not dragging and finger.distance_to(anchor)>10.:dragging=true
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if pointer>=0 and id!=pointer:return true
 if e.pressed:
  _let_go()
  var key=_under(e.position)
  if key=="" and not _on_bag(e.position):return false
  pressed=key
  anchor=e.position
  finger=anchor
  pointer=id
  g.focus=-1
  return true
 if id!=pointer:return false
 var target=_under(e.position)
 if not e.canceled and target!="" and (dragging or pressed==target):
  _pick(g,target)
 elif dragging:
  if not e.canceled and bag_origin.distance_to(e.position)<61.*weight:_pick(g,"")
  else:_pick(g,selected)
 _let_go()
 return true

# Ground points and hitboxes share one orthographic projection. Lifting an
# object moves it towards the lens, preserving the projection of its base.
func _ground(point):
 var p=point-center
 return Vector3(p.x,0.,p.y/sin(PITCH))*.01
func _raise_at(point,h):
 return _ground(point)+Vector3(0.,h,h*cos(PITCH)/sin(PITCH))

func _mesh(at=Vector3.ZERO,casts=true):
 var obj=MeshInstance3D.new()
 obj.mesh=stage._mesh()
 stage.add_child(obj)
 obj.position=at
 if not casts:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return obj

func _light():
 var world=WorldEnvironment.new()
 var env=Environment.new()
 world.environment=env
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fffafb")
 env.ambient_light_energy=.48
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("9ed9d5")
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 stage.add_child(world)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-49,-33,0)
 sun.light_color=Color("fff0cd")
 sun.light_energy=.51
 sun.shadow_enabled=true
 sun.shadow_bias=.05
 sun.shadow_normal_bias=.93
 sun.shadow_opacity=.46
 sun.directional_shadow_max_distance=21.
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 stage.add_child(sun)
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-25,142,0)
 fill.light_color=Color("cdebff")
 fill.light_energy=.22
 stage.add_child(fill)

func _palette():
 match order.place:
  "cafe","diner","bakery":return ["963e34","e75d3e","ffd772","ff6d48"]
  "school","florist","home":return ["745083","da7097","f6a25e","e64989"]
  "market","library","museum":return ["226163","2da58f","f9bc52","ff6850"]
  "station","clinic","inn":return ["364e74","4d9dda","fdc447","f47489"]
  _:return ["25435d","278bb2","ffb74e","f56551"]

func _arrange(g):
 _let_go()
 _clear_stage()
 view=g.view
 inset=g.margin
 field=Rect2(0,HEADER,view.x,view.y-FOOTER-HEADER)
 center=field.get_center()
 viewport.size=Vector2i((field.size*clampf(1460./view.x,1.,1.42)).round())
 var span=view.x-2.*inset
 var step=span*.158
 weight=minf(field.size.y/339.,step/136.)
 var x=inset+span*.596
 wing_x=inset+span*.086
 var y=HEADER+field.size.y*.539
 var depth=field.size.y*.274
 bag_origin=Vector2(wing_x,y+depth*.88)
 spots={"left":Vector2(x-step*2,y),"front":Vector2(x-step,y+depth),"between":Vector2(x,y),
        "behind":Vector2(x+step,y-depth),"right":Vector2(x+step*2,y)}
 spot_radius=minf(58.*weight,step*.42)
 stage=Builder.new()
 viewport.add_child(stage)
 stage._primitives()
 stage.mat.albedo_color=Color(.931,.955,.975)
 var cam=stage.camera
 stage.add_child(cam)
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.near=.1
 cam.far=45.
 cam.size=field.size.y*.01
 cam.position=Vector3(0,14.*sin(PITCH),14.*cos(PITCH))
 cam.rotation.x=-PITCH
 cam.current=true
 _light()
 var colors=_palette()
 _shop(g,colors)
 _counter(x,step,colors)
 _petals(Vector2(x-step,y),colors)
 _stack(Vector2(x+step,y))
 _mats()
 _parcel()
 lifted=-1.
 _move_bag()

func _shop(g,c):
 var w=view.x*.01+1.5
 var h=field.size.y*.01/sin(PITCH)
 var b=-h*.438
 var wing=(wing_x-center.x)*.01
 # Tile floor, paneled shop front, striped valance and two side windows.
 stage.b(0,-.88,0,w,.12,h*2.4,"ceaa79")
 for i in 17:
  stage.b(i*w/16.-w*.5,-.815,0,.025,.02,h*2.4,IVORY)
 for i in 13:
  stage.b(0,-.812,(i-6)*.75,w,.02,.023,IVORY)
 stage.b(0,.29,b-.17,w,2.68,.18,c[0])
 for i in 22:
  var x=(i+.5)*w/22.-w*.5
  stage.b(x,.5,b-.04,w/22.-.022,2.85,.12,c[1])
 for j in 5:
  var x=(j-2)*w/5.
  var width=w/5.-.30
  stage.b(x,.88,b+.08,width+.16,1.69,.11,c[0])
  stage.b(x,.87,b+.14,width,1.59,.09,IVORY)
  stage.b(x,.87,b+.2,width-.13,1.48,.03,"91dadd")
  stage.b(x,.87,b+.23,.043,1.58,.03,IVORY)
  stage.b(x,.068,b+.255,width+.33,.095,.19,"e5a257")
  stage.b(x,.026,b+.225,width+.25,.066,.18,WALNUT)
 # A little shop window and front rail frame the waiting resident.
 var window=b+1.09
 var window_w=(wing_x-inset+6)*.02
 stage.b(wing,.108,window,window_w+.09,1.81,.13,c[0])
 stage.b(wing,.105,window+.073,window_w,1.58,.055,IVORY)
 stage.b(wing,.139,window+.112,window_w-.18,1.499,.057,"7cd1e0")
 stage.b(wing,.007,window+.15,window_w,.074,.07,IVORY)
 for side in [-1,1]:
  stage.b(wing+side*window_w*.281,.092,window+.151,.064,1.49,.059,IVORY)
 stage.b(wing,-.551,window+.205,window_w+.095,.149,.257,OAK)
 stage.b(wing,-.491,window+.247,window_w+.133,.058,.257,"ffbd60")
 for i in 31:
  var x=(i-15)*w/31.
  var cloth=IVORY if i%2==0 else c[1]
  stage.b(x,.96,b+.345,w/31.,1.40,.11,cloth)
  stage.tube(x,.274,b+.345,w/62.,.11,cloth,0,90)
 # A small separate loading shelf for the paper bag.
 var wing_w=(wing_x-inset+5)*.02
 var booth=_ground(bag_origin).z
 stage.b(wing,-.42,booth,wing_w,.69,1.54,c[0])
 for i in 7:
  var x=wing+(i-3)*wing_w/7.
  stage.b(x,-.42,booth+.77,wing_w/7.-.018,.69,.03,c[1])
 stage.b(wing,-.075,booth,wing_w+.12,.14,1.67,OAK)
 stage.b(wing,-.024,booth,wing_w+.15,.05,1.71,"ffc879")
 stage.b(wing,.009,booth,wing_w-.04,.011,1.55,c[0])
 stage.b(wing,.016,booth,wing_w-.10,.009,1.48,c[1])
 stage.b(wing,.253,booth-.712,wing_w+.089,.56,.105,c[0])
 stage.b(wing,.242,booth-.649,wing_w,.47,.051,c[1])
 stage.b(wing,.508,booth-.675,wing_w+.14,.06,.157,"ffcb7a")
 for i in 5:
  for side in [-1,1]:
   stage.b(wing+side*(wing_w*.5-.13),.023,booth+(i-2)*.26,.04,.006,.125,IVORY)
 _mesh(Vector3.ZERO,false)
 var who=clampi(int(order.who),0,g.Life.PEOPLE.size()-1)
 guest=g.person(who,stage)
 guest.node.position=_raise_at(Vector2(wing_x,HEADER+field.size.y*.622),-.383)
 guest.node.scale=Vector3.ONE*1.015*weight
 guest.node.rotation.x=-.31
 guest.parts[2].rotation.z=2.16

func _counter(x,step,c):
 var pos=(x-center.x)*.01
 var w=step*.05+.09
 var total=field.size.y*.01/sin(PITCH)
 var back=-total*.38
 var front=total*.434
 var d=front-back
 var z=(front+back)*.5
 stage.b(pos,-.485,z,w-.23,.92,d-.08,c[0])
 stage.b(pos,-.12,z,w,.21,d,WALNUT)
 stage.b(pos,-.102,z,w+.02,.061,d+.02,"fbb260")
 var board=d/9.
 for i in 9:
  var pz=back+board*(i+.5)
  stage.b(pos,-.023,pz,w-.054,.046,board-.019,["d89659","e8ac74","e1a06a"][i%3])
  stage.b(pos,-.001,pz-board*.5+.021,w-.055,.003,.019,"f2bf77")
  for n in 6:
   var px=pos+w*(-.402+fmod((i*39+n*71)*.053,.802))
   var grain=pz+board*(n-2.5)*.126
   stage.b(px,.001,grain,.12+float((i*n+2)%5)*.117,.003,.014,"c98147" if n%2 else "f6bc83")
 for side in [-1,1]:
  var rim=pos+side*(w*.5-.048)
  stage.b(rim,.006,z,.14,.056,d, OAK)
  stage.b(rim,.036,z,.052,.011,d,"ffca78")
  for rim_z in [back+.10,front-.10]:stage.tube(rim,.044,rim_z,.038,.014,WALNUT)
 for rim_z in [back,front]:
  stage.b(pos,.004,rim_z,w+.03,.07,.11,OAK)
  stage.b(pos,.042,rim_z,w+.02,.016,.055,"ffd177")
 # A woven runner traces the rear and front edges without crossing a target.
 for j in 2:
  var rz=back+.172 if j==0 else front-.148
  stage.b(pos,.004,rz,w-.25,.008,.225,"f8dca0")
  for i in 32:
   stage.b(pos+(i-15.5)*(w-.25)/32.,.01,rz,(w-.25)/64.,.005,.225,"efac71")
  stage.b(pos,.013,rz,w-.25,.006,.066,"fcbd79")
 # Ceramic studs give both ends a small visual anchor.
 for side in [-1,1]:
  for end in [back+.382,front-.378]:
   var px=pos+side*(w*.5-.24)
   stage.b(px,.012,end,.119,.019,.119,c[0],0,45)
   stage.b(px,.024,end,.081,.016,.081,GOLD,0,45)
 _mesh(Vector3.ZERO,false)

func _daisy(x,y,z,r,color):
 for i in 7:
  var angle=i*TAU/7.
  var a=sin(angle)*r*.61
  stage.oval(x+cos(angle)*r*.61,y+a*.85,z+a*.53,r*.46,r*.294,r*.29,color,angle*180./PI,0,30)
 stage.oval(x,y+r*.11,z+r*.18,r*.43,r*.45,r*.42,GOLD)

func _petals(point,c):
 var at=_ground(point+Vector2(0,5))
 stage.oval(.06,.009,.01,.465,.006,.348,"bc7447")
 stage.tube(0,.027,0,.42,.032,"c46338")
 stage.tube(0,.056,0,.414,.035,"ff9852")
 stage.tube(0,.078,0,.36,.027,"ad572f")
 stage.tube(0,.203,0,.318,.264,"c45536")
 stage.tube(0,.322,0,.331,.2,"ef7b42")
 stage.tube(0,.38,0,.37,.124,"cc552f")
 stage.tube(0,.404,0,.375,.096,"ff9d4f")
 stage.tube(0,.455,0,.328,.016,"6e412c")
 stage.tube(0,.205,0,.328,.058,IVORY)
 _mesh(at).scale=Vector3.ONE*weight
 for n in 9:
  var t=TAU*n/9.
  stage.oval(.268*cos(t),.135,.268*sin(t),.253,.105,.138,["4d973c","22835d","8bbf4b"][n%3],26,-n*40.)
 for row in [[0.,.75,-.18,.225,IVORY],[-.29,.51,-.10,.226,c[3]],[.297,.444,-.098,.217,"fb4860"],[.098,.336,.15,.191,IVORY],[-.125,.209,.236,.161,c[3]]]:
  var x=row[0]
  var y=row[1]
  stage.tube(x*.70,y*.49,row[2],.032,y*.99,"438349",-x*47.)
  _daisy(x,y,row[2],row[3],row[4])
 flowers=_mesh(at+Vector3.UP*.455*weight)
 flowers.scale=Vector3.ONE*weight

func _stack(point):
 var at=_ground(point+Vector2(0,8))
 stage.oval(.048,.007,.016,.635,.006,.463,"bc7744")
 var shade=_mesh(at,false)
 shade.scale=Vector3.ONE*weight
 var covers=[["21669b","399ad0"],["a33936","e0493d"],["12505f","1b9189"]]
 for i in 3:
  var width=1.014-i*.067
  var depth=.676-i*.028
  var x=width*.5
  var z=depth*.5
  var color=covers[i]
  # Bound tops, pale page blocks, spine bands and a ribbon bookmark.
  stage.b(0,.091,0,width-.051,.108,depth-.049,"ffe6b3")
  stage.b(0,.091,z-.021,width-.057,.014,.009,"dbab77")
  for h in [.02,.16]:
   stage.b(0,h,0,width,.04,depth,color[1])
  stage.b(-x+.021,.09,0,.072,.175,depth,color[0])
  for k in [-1,1]:stage.b(-x+.019,.09,k*(z-.117),.077,.186,.041,GOLD)
  if i==2:
   stage.b(.021,.185,0,width*.72,.012,depth*.78,color[0])
   stage.b(.021,.192,0,width*.687,.011,depth*.73,color[1])
   stage.b(.016,.204,-.038,.335,.013,.187,IVORY)
   stage.b(.016,.213,-.061,.24,.009,.031,color[0])
   stage.b(.016,.213,.009,.138,.009,.02,color[0])
  stage.b(.176,.096,z+.04,.087,.015,.14,["00715c","ee7334","ffd047"][i])
  var book=_mesh(at+Vector3.UP*(.019+.162*i)*weight)
  book.scale=Vector3(1.,.89,.95)*weight
  book.rotation.y=[-.08,.138,-.121][i]

func _mats():
 var plate=CylinderMesh.new()
 plate.radial_segments=36
 plate.rings=0
 plate.top_radius=1.
 plate.bottom_radius=1.
 plate.height=1.
 stage.shapes[1]=plate.surface_get_arrays(0)
 for key in SPOTS:
  # Each mark occupies one physical place at the table, independent of labels.
  var r=spot_radius*.01
  stage.tube(0,.012,0,r,.015,"a86745")
  stage.tube(0,.027,0,r*.984,.017,"fff1c3")
  stage.tube(0,.042,0,r*.892,.018,"348683")
  stage.tube(0,.056,0,r*.856,.013,"d7eee1")
  var base=_mesh(_ground(spots[key]),false)
  pads[key]=base
 var resting=spot_radius*.0085
 stage.tube(0,.028,0,resting,.02,"134e54")
 stage.tube(0,.044,0,resting*.92,.018,"a4dccc")
 _mesh(_ground(bag_origin),false)

func _parcel():
 bag=MeshInstance3D.new()
 bag.mesh=paper_bag()
 stage.add_child(bag)

func paper_bag():
 if parcel_mesh!=null:return parcel_mesh
 var builder=Builder.new()
 builder._primitives()
 builder.mat.albedo_color=Color(.931,.955,.975)
 # A kraft paper carrier with folded side panels, two rope handles and a
 # scalloped brand sticker. Moving the bag is a single draw call.
 builder.b(0,.061,0,.705,.111,.418,"b36b37")
 for side in [-1,1]:
  builder.b(side*.331,.334,0,.055,.578,.39,"ae6533")
  builder.b(side*.355,.574,0,.023,.111,.421,"d4863b")
  var z=side*.201
  builder.b(0,.331,z,.742,.586,.031,"e6a747")
  builder.b(0,.596,z,.759,.083,.042,"ffd27c")
  builder.b(0,.141,z,.747,.085,.045,"db4637")
  for i in 9:
   builder.b((i-4)*.082,.141,side*.225,.041,.085,.016,"ffdcb7")
  for x in [-.19,.19]:
   builder.tube(x,.623,z,.024,.217,WALNUT)
   builder.tube(x,.545,z+side*.017,.035,.029,"a3682e",0,90)
  for j in 8:
   var a=(j+.5)*PI/8.
   builder.tube(.19*cos(a),.724+.17*sin(a),z,.024,.084,WALNUT,rad_to_deg(a))
 builder.b(0,.479,0,.638,.075,.374,WALNUT)
 builder.b(0,.508,0,.518,.05,.346,"f6e2b7",0,0,12)
 builder.tube(0,.347,.236,.171,.024,IVORY,0,90)
 builder.tube(0,.347,.254,.142,.019,TEAL,0,90)
 builder.oval(-.042,.326,.269,.061,.069,.018,"ff5947",17)
 builder.oval(.042,.326,.269,.061,.069,.018,"ff5947",-17)
 builder.oval(.023,.411,.272,.064,.03,.018,"acd54b",29)
 parcel_mesh=builder._mesh()
 builder.camera.free()
 builder.free()
 return parcel_mesh



func _move_bag():
 var t=clampf((elapsed-lifted)/.28,0.,1.)
 var lift=sin(t*PI)
 var point=from.lerp(_current(),smoothstep(0.,1.,t))-Vector2(0,43.*lift)
 if dragging:
  point=finger-Vector2(0,12)
  lift=1.
 bag.position=_raise_at(point,.064+lift*1.84)
 bag.rotation=Vector3(0,-.16+.019*sin(elapsed*3.7),-.109*sin(t*TAU))
 bag.scale=Vector3.ONE*weight*(.934+lift*.17)

func tick(g,dt):
 if not is_instance_valid(viewport):return
 if g.page!=PAGE:
  _release()
  return
 if view!=g.view or inset!=g.margin:_arrange(g)
 elapsed+=dt
 guest.rig.position.y=.018*sin(elapsed*2.8)
 guest.rig.rotation.y=.21+.065*sin(elapsed*1.7)
 guest.parts[2].rotation.z=2.24+.27*sin(elapsed*4.7)
 flowers.rotation.z=.037*sin(elapsed*2.45)
 _move_bag()

func _header(g):
 var right=view.x-inset
 var w=right-inset-297
 g.ui.draw_rect(g.rect(0,0,view.x,HEADER),g.CREAM)
 g.card(g.rect(inset,9,w,69),g.NAVY,17,2)
 g.button(inset+10,18,52,51,"",CMD+"listen",g.GOLD,"sound")
 if mode=="audio":
  var mid=inset+w*.5
  for n in 17:
   var h=6.+(19. if elapsed-spoken_at<3. else 7.)*absf(sin(elapsed*7.+n*.67))
   g.card(g.rect(mid-116+n*6,43-h*.5,3,h),g.GOLD,2,0)
  g.txt("Listen for the drop-off spot",mid,43,18,g.PAPER)
 else:
  g.txt(order.drop[0],inset+76,29 if mode=="cn" else 43,21,g.PAPER,0,w-93)
  if mode=="cn":g.txt(order.drop[1],inset+76,57,16,g.MINT,0,w-93)
 for i in 3:
  g.button(right-284+i*78,18,71,50,["Hints","Text","Audio"][i],CMD+MODES[i],g.TEAL if mode==MODES[i] else g.PAPER,"",17)
 g.close_btn(right-43,22)

func _oval(g,pos,r,color,occupied):
 var list=PackedVector2Array()
 for i in (19 if occupied else 37):
  var a=i*TAU/36.
  list.append(pos+Vector2(cos(a),sin(a)*sin(PITCH))*r)
 g.ui.draw_polyline(list,color,4.,true)

func _tag(g,x,y,w,value,size=15):
 g.card(g.rect(x-w*.5,y-13,w,26),g.NAVY,12,2,Color(IVORY),1)
 g.txt(value,x,y-1,size,g.PAPER,1,w-9)

func _marks(g):
 var hovering=_under(finger) if dragging else ""
 for key in SPOTS:
  var p=spots[key]-Vector2(0,5)
  var wrong=error==key
  var active=hovering==key or (not dragging and selected==key)
  var hint=tip and order.spot==key
  var occupied=selected==key and not dragging
  if wrong:_oval(g,p,spot_radius,g.CORAL,occupied)
  elif hint:_oval(g,p,spot_radius+4.*sin(elapsed*5.)+4.,g.GOLD,occupied)
  elif active:_oval(g,p,spot_radius+1.,g.TEAL,occupied)
  if selected!=key or dragging:
   var ink=g.TEAL if not hint else g.NAVY
   if hint or active:g.ui.draw_circle(p,18,g.GOLD,true,-1,true)
   for line in [Vector2(9.,0),Vector2(0,9.)]:g.ui.draw_line(p-line,p+line,ink,4,true)
  g.hit(_bounds(key),CMD+"put:"+key)
 var id=g.Life.KEY.find(order.place)
 if id>=0:_tag(g,wing_x,HEADER+19,134,g.Life.ZH[id])
 _tag(g,wing_x,HEADER+field.size.y*.496,99,g.Life.PEOPLE[int(order.who)],17)
 var y=spots.left.y+31
 if mode!="audio":
  _tag(g,spots.front.x,HEADER+field.size.y*.105,88,"Flowers")
  _tag(g,spots.behind.x,y,73,"Books")

func _footer(g):
 var y=view.y-FOOTER
 var x=view.x-inset-397
 g.ui.draw_rect(g.rect(0,y,view.x,FOOTER),g.CREAM)
 if error in SPOTS:
  g.button(inset,y+12,49,48,"",CMD+"repeat",g.PAPER,"sound")
  g.txt(_correction(),inset+63,y+22,18,g.INK,0,x-inset-76)
  g.txt("That's "+SPOTS[error][1]+". Listen again.",inset+63,y+49,16,g.CORAL,0,x-inset-76)
 else:
  var line="Tap a mat or drag the bag into place."
  if error=="empty":line="Choose a spot for the bag first."
  elif tip:line="Place the bag on the glowing mat."
  elif selected!="":line="Move the bag or confirm delivery."
  g.txt(line,inset+3,y+35,17,g.SLATE,0,x-inset-14)
 g.button(x,y+11,98,51,"Hint",CMD+"hint",g.PAPER,"",17)
 g.button(x+107,y+11,100,51,"Put back",CMD+"undo",g.MINT if selected!="" else g.PALE,"",17)
 g.button(x+216,y+10,181,53,"Confirm delivery",CMD+"submit",g.GOLD,"grocery",18)

func paint(g):
 if not is_instance_valid(viewport):return
 g.origin=Vector2.ZERO
 g.ui.draw_texture_rect(viewport.get_texture(),field,false)
 _marks(g)
 _header(g)
 _footer(g)

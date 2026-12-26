extends RefCounted

signal assisted(game)

# All quantities here are a trial pack. Only the parent shop can complete a sale.
const PAGE="screen/stall_pack"
const CMD=PAGE+"/"
const IDS=["apple","banana","bread","milk","juice","cake"]
# Sign, spoken unit, translated unit.
const UNITS={
 "apple":["Apple","an apple","one apple"],"banana":["Banana","a banana","one banana"],
 "bread":["Bread","a loaf of bread","one loaf"],"milk":["Milk","a carton of milk","one milk carton"],
 "juice":["Juice","a bottle of juice","one juice bottle"],"cake":["Cupcake","a cupcake","one cupcake"]}
const ROWS=2
const MAX_ITEMS=4
const HEADER=89.
const FOOTER=73.
const PITCH=.195
const MODES=["cn","en","audio"]
var order={}
var stock={}
var bag=[]
var clean=true
var mode="cn"
var feedback=[]
var cue=""
var warning=false
var finish=Callable()
var elapsed=0.
var speech_at=0.
var pointer=-1
var pressed=""
var press_pos=Vector2.ZERO
var drag_node
var drag_pos=Vector2.ZERO
var viewport
var camera
var set_root
var customer
var materials={}
var shelf=Rect2()
var basket=Rect2()
var view=Vector2.ZERO
var inset=0.
var products={}
var packed=[]
var boats=[]
var weight=1.

func register(v):
 v.add_screen("stall_pack",paint,close,command)

func _model(key):return "prop_cake" if key=="cake" else "food_"+key
func remaining(key):return maxi(0,int(stock.get(key,0))-bag.count(key))

func start(g,request,supplies,on_finish:Callable):
 _release()
 order=request.duplicate(true)
 stock=supplies.duplicate(true)
 finish=on_finish
 bag=[]
 clean=true
 mode="cn" if g.s.cn else "en"
 elapsed=0.
 _message([])
 _studio(g)
 g.display(PAGE)
 _replay(g)

func _release():
 finish=Callable()
 pointer=-1
 pressed=""
 drag_node=null
 materials.clear()
 products.clear()
 packed.clear()
 boats.clear()
 set_root=null
 customer=null
 camera=null
 if is_instance_valid(viewport):viewport.free()
 viewport=null

func _return(g,ok):
 if not is_instance_valid(viewport):return
 var callback=finish
 var perfect=ok and clean
 _release()
 if callback.is_valid():callback.call(g,ok,perfect)

func close(g):_return(g,false)

func _replay(g):
 g.say_english(order.line[0])
 speech_at=elapsed

func _message(pair,highlight="",error=false):
 feedback=pair
 cue=highlight
 warning=error

func _full(g,key):
 if remaining(key)<=0:
  _message(["There's no more left.","Shelf empty. Tap items in basket to return them."],"",true)
  return true
 if bag.size()>=MAX_ITEMS:
  _message(["The basket is full.","Basket full. Tap items to return them."],"",true)
  return true
 return false

func _add(g,key,from_drop=false):
 if not key in IDS or _full(g,key):return
 var from=drag_pos if from_drop else _product_rect(key).get_center()
 var index=bag.size()
 bag.append(key)
 _spawn_packed(g,index,from)
 _message([])
 products[key].taken=elapsed
 g.ui.queue_redraw()

func _remove(g,index):
 if index<0 or index>=bag.size():return
 bag.remove_at(index)
 packed[index].node.free()
 packed.remove_at(index)
 for i in range(index,bag.size()):
  packed[i].from=_slot_rect(i+1).get_center()
  packed[i].start=elapsed
 _message([])
 g.ui.queue_redraw()

func _difference():
 # Remove extras first so there is always room for the next missing unit.
 for i in bag.size():
  var id=bag[i]
  if bag.count(id)>int(order.basket.get(id,0)):return ["remove:"+str(i),id]
 for id in IDS:
  if bag.count(id)<int(order.basket.get(id,0)):return ["add:"+id,id]
 return []

func _help(g,diff):
 if clean:assisted.emit(g)
 clean=false
 if diff.is_empty():_message(["Everything is ready!","Packed! Confirm when ready."])
 else:
  var unit=UNITS[diff[1]]
  if diff[0].begins_with("remove:"):
   _message(["Please take out "+unit[1]+".","Remove "+unit[2]+"."],diff[0],true)
  else:_message(["Please add "+unit[1]+".","Add "+unit[2]+"."],diff[0])
 g.say_english(feedback[0])
 speech_at=elapsed

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(viewport):return
 var parts=op.split(":",true,1)
 var arg=parts[1] if parts.size()==2 else ""
 match parts[0]:
  "add":_add(g,arg)
  "remove":
   if arg.is_valid_int():_remove(g,int(arg))
  "undo":_remove(g,bag.size()-1)
  "submit":
   var diff=_difference()
   if diff.is_empty():_return(g,true)
   else:_help(g,diff)
  "hint":_help(g,_difference())
  "listen":_replay(g)
  "repeat":
   if not feedback.is_empty():g.say_english(feedback[0])
  "cn","en","audio":
   mode=op
   if mode=="audio":_replay(g)

func _product_rect(key):
 var index=IDS.find(key)
 var cell=Vector2(shelf.size.x/3.,shelf.size.y/ROWS)
 return Rect2(shelf.position+Vector2(index%3,index/3)*cell,cell).grow(-3.)

func _slot_rect(index):
 var cell=basket.size*.5
 return Rect2(basket.position+Vector2(index%2,index/2)*cell,cell).grow(-3.)

func _target(p):
 for key in IDS:
  if _product_rect(key).has_point(p):return "add:"+key
 for i in bag.size():
  if _slot_rect(i).has_point(p):return "remove:"+str(i)
 return ""

func _start_drag(g):
 var id=pressed.get_slice(":",1)
 if pressed.begins_with("remove:"):
  if int(id)>=bag.size():return
  packed[int(id)].node.visible=false
  id=bag[int(id)]
 elif _full(g,id):return
 drag_node=g.model(_model(id),set_root,_at(drag_pos,435),1.33)

func _cancel_drag():
 pointer=-1
 pressed=""
 if is_instance_valid(drag_node):drag_node.free()
 drag_node=null
 for entry in packed:entry.node.visible=true

func capture_input(g,e):
 if g.page!=PAGE or not is_instance_valid(viewport):return false
 var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
 var mouse=(e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=-1
 if not touch and not mouse:return false
 var id=e.index if touch else 99
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if id!=pointer:return false
  drag_pos=e.position
  if not is_instance_valid(drag_node) and press_pos.distance_to(e.position)>11:_start_drag(g)
  if is_instance_valid(drag_node):drag_node.position=_at(drag_pos+Vector2(0,5),435)
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if pointer>=0 and id!=pointer:return true
 if e.pressed:
  if pointer>=0:_cancel_drag()
  var item=_target(e.position)
  if item=="":return false
  pointer=id
  pressed=item
  press_pos=e.position
  g.focus=-1
  return true
 if pointer!=id:return false
 var click=not is_instance_valid(drag_node) and press_pos.distance_to(e.position)<=14 and _target(e.position)==pressed
 var key=pressed.get_slice(":",1)
 if not e.canceled:
  if is_instance_valid(drag_node):
   if pressed.begins_with("add:") and basket.grow(18).has_point(e.position):_add(g,key,true)
   elif pressed.begins_with("remove:") and shelf.has_point(e.position):_remove(g,int(key))
  elif click:g.activate(CMD+pressed)
 _cancel_drag()
 return true

# Orthographic screen anchors keep the painted labels and 3D objects aligned on
# different phone aspect ratios. Positive depth places an item nearer the player.
func _at(p,depth):
 return Vector3(p.x-view.x*.5,(view.y*.5-p.y+depth*sin(PITCH))/cos(PITCH),depth)*.01

func _studio(g):
 viewport=SubViewport.new()
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 g.add_child(viewport)
 var studio=WorldEnvironment.new()
 var env=Environment.new()
 studio.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("a1e2ef")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("fffaff")
 env.ambient_light_energy=.50
 viewport.add_child(studio)
 var key=DirectionalLight3D.new()
 key.rotation_degrees=Vector3(-47,-32,0)
 key.light_color=Color("fff1da")
 key.light_energy=.53
 key.shadow_enabled=true
 key.shadow_opacity=.47
 key.shadow_normal_bias=.89
 key.directional_shadow_max_distance=23.
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 viewport.add_child(key)
 var rim=DirectionalLight3D.new()
 rim.rotation_degrees=Vector3(-24,155,0)
 rim.light_color=Color("beeaff")
 rim.light_energy=.25
 viewport.add_child(rim)
 camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.near=.1
 camera.far=25.
 camera.rotation.x=-PITCH
 camera.position=Vector3(0,11.*sin(PITCH),11.*cos(PITCH))
 viewport.add_child(camera)
 camera.current=true
 _arrange(g)

func _mesh(shape,p,depth,color):
 if not materials.has(color):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color).darkened(.062)
  mat.roughness=.82
  materials[color]=mat
 var part=MeshInstance3D.new()
 part.mesh=shape
 part.material_override=materials[color]
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 set_root.add_child(part)
 part.position=_at(p,depth)
 return part

func _box(x,y,z,w,h,d,color):
 var shape=BoxMesh.new()
 shape.size=Vector3(w,h,d)*.01
 return _mesh(shape,Vector2(x,y),z,color)

func _disc(x,y,z,r,h,color,front=false):
 var shape=CylinderMesh.new()
 shape.top_radius=r*.01
 shape.bottom_radius=r*.01
 shape.height=h*.01
 shape.radial_segments=36
 var disc=_mesh(shape,Vector2(x,y),z,color)
 if front:disc.rotation.x=PI*.5
 return disc

func _coast(g):
 var x=shelf.end.x
 var span=view.x-x
 var horizon=HEADER+60.*weight
 _box(x+span*.5,horizon+70,-790,span+60,149,4,"57c2d3")
 _box(x+span*.5,horizon+5,-780,span+60,9,4,"98e0e1")
 for i in 12:
  var px=x+span*i/11.
  var h=[11,19,13,26,16][i%5]
  _box(px,horizon-h*.5,-730,span/11.-3,h,8,"84b6c2" if i%2 else "9bcbd4")
  _box(px,horizon-h,-730,span/11.,3,9,"e0efdf")
 for i in 9:
  _box(x+span*(i+.3)/9.,horizon+18+(i*21)%37,-580,14+i%4*5,2,4,"d1fff2")
 for side in [-1,1]:
  var loc=Vector2(x+span*(.50+side*.32),horizon+33)
  var boat=g.model("sailboat",set_root,_at(loc,-510),.21,-.64*side)
  boats.append([boat,boat.position])
 for i in 4:
  _box(x+i*span/3.,horizon+64,-360,14,63,14,"935d3c")
  _box(x+i*span/3.,horizon+32,-360,16,7,16,"f9ddba")
 _box(x+span*.5,horizon+48,-365,span+72,10,9,"d28e54")
 _box(x+span*.5,horizon+51,-365,span+72,3,11,"8e573e")
 var id=clampi(int(order.who),0,g.Life.PEOPLE.size()-1)
 customer=g.person(id,set_root)
 customer.node.scale=Vector3.ONE*1.02*weight
 customer.node.position=_at(Vector2(basket.get_center().x,HEADER+177*weight),-225)
 customer.node.rotation.y=-.16
 customer.parts[2].rotation.z=2.13

func _counter():
 var center=basket.get_center()
 var w=basket.size.x
 var top=basket.position.y
 var bottom=basket.end.y
 _box(view.x*.5,top+195,-80,view.x+20,478,22,"b16847")
 for i in 6:
  _box(center.x,top+22*weight+i*37*weight,-56,w+160,36*weight,10,"dc9559" if i%2 else "de9e66")
 _box(center.x,top-12,10,w+36,basket.size.y*.25,18,"b77849")
 _box(center.x,center.y,38,w+19,basket.size.y+24,20,"8d4e30")
 _box(center.x,center.y,51,w,basket.size.y+8,7,"f9d6ae")
 # Woven picnic basket with a cotton lining, two rows of two items.
 for i in 4:
  var slot=_slot_rect(i)
  var point=slot.get_center()
  _box(point.x,point.y,63,slot.size.x,slot.size.y,8,"e9ce97" if i in [0,3] else "f4e4bc")
  var disk=_disc(point.x,slot.end.y-14,82,33,3,"c39b6e")
  disk.scale.z=.72
 for side in [-1,1]:
  var x=center.x+side*(w*.5+3)
  _box(x,center.y,85,14,basket.size.y+15,10,"8f4829")
  _box(x,center.y,93,9,basket.size.y+14,10,"e39952")
  for j in 7:
   _box(x,top+12+j*basket.size.y/7,99,12,6,6,"af6336")
 for y in [top-3,bottom]:
  _box(center.x,y,113,w+34,13,14,"9b542f")
  _box(center.x,y-4,122,w+34,6,7,"f6b965")
 for i in 9:
  _box(center.x+w*(i-4)/9.,bottom+1,126,9,13,3,"bf753e")
 for side in [-1,1]:
  _disc(center.x+side*w*.42,bottom,130,6,3,"f3c571",true)

func _shelves(g):
 var center=shelf.get_center()
 var w=shelf.size.x
 var h=shelf.size.y
 var top=shelf.position.y
 _box(center.x,center.y,-93,w+68,h+85,25,"704234")
 for i in 15:
  _box(shelf.position.x+(i+.5)*w/15.,center.y,-71,w/15.-1,h+8,12,"2d7773" if i%2 else "31807b")
 for i in 4:
  var x=shelf.position.x+i*w/3.
  _box(x,center.y,-29,15,h+50,84,"a9633c")
  _box(x,center.y,15,11,h+50,7,"dfa25e")
  for y in [top+12,shelf.end.y-46]:
   _disc(x,y,22,3,3,"895133",true)
 for j in ROWS:
  var y=shelf.position.y+shelf.size.y*(j+1)/ROWS
  _box(center.x,y-33,0,w+27,14,122,"d59351")
  _box(center.x,y-18,61,w+26,31,9,"a95532")
  _box(center.x,y-36,65,w+30,7,9,"f9c778")
  _box(center.x,y-1,68,w+26,5,5,"6b3c33")
 for key in IDS:
  var box=_product_rect(key)
  var p=Vector2(box.get_center().x,box.end.y-39.)
  var width=minf(box.size.x*.39,74*weight)
  var tray=_disc(p.x,p.y+6,0,width,9,"ac643a")
  tray.scale.z=.64
  var edge=_disc(p.x,p.y+1,0,width,5,"f8c979")
  edge.scale.z=.64
  var cloth=_disc(p.x,p.y-2,0,width-5,3,"eddfb5")
  cloth.scale.z=.63
  var shadow=_disc(p.x,p.y-5,0,width*.61,4,"a2805b")
  shadow.scale.z=.61
  var root=Node3D.new()
  set_root.add_child(root)
  root.position=_at(p-Vector2(0,7),0)
  var amount=1.35*weight if key in ["juice","milk","cake"] else 1.53*weight
  g.model(_model(key),root,Vector3.ZERO,amount)
  products[key]={"node":root,"taken":-1.}
 # A striped canvas valance and a small brass-edged shop sign.
 var span=(w+29)/15.
 for i in 15:
  var x=center.x+(i-7)*span
  var color="f28a58" if i%2==0 else "ffedc4"
  _box(x,top-25,79,span,33,10,color)
  _disc(x,top-14,79,span*.5,10,color,true)

func _arrange(g):
 _cancel_drag()
 if is_instance_valid(set_root):set_root.free()
 products.clear()
 packed.clear()
 boats.clear()
 view=g.view
 inset=g.margin
 weight=(view.y-HEADER-FOOTER)/338.
 var width=view.x-2.*inset
 shelf=Rect2(inset+12,HEADER+39*weight,width*.599-12,view.y-FOOTER-HEADER-39*weight-3)
 var left=inset+width*.65
 basket=Rect2(left,HEADER+146*weight,view.x-inset-left-12,view.y-FOOTER-HEADER-146*weight-15)
 viewport.size=Vector2i((view*clampf(1340./view.x,1.,1.32)).round())
 camera.size=view.y*.01
 set_root=Node3D.new()
 viewport.add_child(set_root)
 _coast(g)
 _counter()
 _shelves(g)
 for i in bag.size():_spawn_packed(g,i,_slot_rect(i).get_center(),true)

func _spawn_packed(g,index,from,settled=false):
 var root=Node3D.new()
 set_root.add_child(root)
 g.model(_model(bag[index]),root,Vector3.ZERO,.93*weight)
 packed.append({"node":root,"from":from,"start":elapsed-(1. if settled else 0.)})
 _move_item(index)

func _move_item(index):
 var item=packed[index]
 var t=clampf((elapsed-item.start)/.32,0.,1.)
 var target=_slot_rect(index)
 var end=Vector2(target.get_center().x,target.end.y-12)
 var path=item.from.lerp(end,smoothstep(0.,1.,t))-Vector2(0,45*sin(t*PI))
 item.node.position=_at(path,170.+sin(t*PI)*80.)
 item.node.rotation=Vector3(0,.17*sin(elapsed*.72+index),-.2*sin(t*TAU))
 item.node.scale=Vector3.ONE*(1.+.24*sin(t*PI))

func tick(g,dt):
 if not is_instance_valid(viewport):return
 if g.page!=PAGE:
  _release()
  return
 if view!=g.view or inset!=g.margin:_arrange(g)
 elapsed+=dt
 customer.rig.position.y=.018*sin(elapsed*3.)
 customer.rig.rotation.y=.11*sin(elapsed*1.2)
 customer.parts[2].rotation.z=2.16+.25*sin(elapsed*5.3)
 customer.parts[1].rotation.x=.16*sin(elapsed*2.3)
 for i in boats.size():
  boats[i][0].position=boats[i][1]+Vector3(.15*sin(elapsed*.53+i*3),.027*sin(elapsed*2.1+i),0)
 for i in IDS.size():
  var id=IDS[i]
  var display=products[id]
  display.node.visible=remaining(id)>0
  display.node.rotation.y=.23*sin(elapsed*1.25+i*1.4)
  var age=elapsed-display.taken
  var scale=1.-.21*maxf(0.,1.-age*4.)
  if pressed=="add:"+id:scale*=.94
  display.node.scale=Vector3.ONE*scale
 for index in packed.size():_move_item(index)

func _header(g):
 var end=view.x-inset
 var width=end-inset-296.
 g.ui.draw_rect(g.rect(0,0,view.x,HEADER),g.CREAM)
 g.card(g.rect(inset,9,width,69),g.NAVY,17,2)
 g.button(inset+10,18,52,51,"",CMD+"listen",g.GOLD,"sound")
 if mode=="audio":
  var x=inset+width*.5
  for i in 17:
   var part=elapsed-speech_at
   var h=6.+(19. if part<3. else 7.)*absf(sin(elapsed*(8. if part<3. else 1.4)+i*.72))
   g.card(g.rect(x-104+i*6,43-h*.5,3,h),g.GOLD,2,0)
  g.txt("Listen to order",x+18,43,19,g.PAPER)
 else:
  g.txt(order.line[0],inset+76,29 if mode=="cn" else 43,21,g.PAPER,0,width-93)
  if mode=="cn":g.txt(order.line[1],inset+76,57,16,g.MINT,0,width-93)
 for i in 3:
  g.button(end-284+78*i,18,71,50,["Hints","Text","Audio"][i],CMD+MODES[i],g.TEAL if mode==MODES[i] else g.PAPER,"",17)
 g.close_btn(end-43,22)

func _highlight(g,box):
 var glow=g.GOLD.lerp(g.PAPER,.50+.46*sin(elapsed*6.))
 g.ui.draw_rect(box.grow(-2),glow,false,4.,true)

func _tags(g):
 var cx=shelf.get_center().x
 var y=HEADER+17
 g.card(g.rect(cx-83,y-16,166,36),g.NAVY,14,3,g.GOLD,2)
 g.txt("Deliveries" if order.has("spot") else "Bay Bites",cx,y+1,18,g.CREAM,1,155)
 for id in IDS:
  var box=_product_rect(id)
  var x=box.get_center().x
  var count=remaining(id)
  var width=minf(149.,box.size.x-16)
  var active=pressed=="add:"+id or cue=="add:"+id
  var color=g.PAPER if count>0 else g.PALE
  g.card(g.rect(x-width*.5,box.end.y-31,width,30),g.GOLD if active else color,10,2)
  g.txt(UNITS[id][0],x-17,box.end.y-17,17,g.INK,1,width-53)
  var amount="×%d"%count if count>0 else ("Selected " if order.has("spot") else "Sold out")
  g.txt(amount,x+width*.5-11,box.end.y-17,16,g.TEAL if count>0 else g.CORAL,2,44)
  if active:_highlight(g,box)
  g.hit(box,CMD+"add:"+id)
 var who=g.Life.PEOPLE[clampi(int(order.who),0,g.Life.PEOPLE.size()-1)]
 var top=basket.position.y
 var center=basket.get_center().x
 var name_x=basket.end.x-40
 g.card(g.rect(name_x-44,HEADER+39,88,33),g.PAPER,15,2)
 g.txt(who,name_x,HEADER+55,17,g.TEAL,1,80)
 var dropping=is_instance_valid(drag_node) and pressed.begins_with("add:") and basket.grow(18).has_point(drag_pos)
 g.card(g.rect(center-88,top-31,176,35),g.TEAL if dropping else g.NAVY,15,2,g.GOLD,2)
 g.txt("Basket   %d / %d"%[bag.size(),MAX_ITEMS],center,top-14,17,g.PAPER,1,153)
 if dropping:_highlight(g,basket.grow(7))
 for i in MAX_ITEMS:
  var box=_slot_rect(i)
  if i>=bag.size():
   var p=box.get_center()
   g.ui.draw_circle(p,18,Color("fcf6dbac"),true,-1,true)
   for d in [Vector2(8,0),Vector2(0,8)]:g.ui.draw_line(p-d,p+d,g.SLATE,3,true)
   continue
  if cue=="remove:"+str(i) or pressed=="remove:"+str(i):_highlight(g,box)
  g.hit(box,CMD+"remove:"+str(i))

func _footer(g):
 var y=view.y-FOOTER
 var x=view.x-inset
 var start=x-397
 g.ui.draw_rect(g.rect(0,y,view.x,FOOTER),g.CREAM)
 if feedback.is_empty():
  var note="Two per item. Tap basket items to return." if order.has("spot") else "Tap or drag to pack. Tap packed items to undo."
  g.txt(note,inset+3,y+35,17,g.SLATE,0,start-inset-19)
 else:
  g.button(inset,y+12,49,48,"",CMD+"repeat",g.PAPER,"sound")
  g.txt(feedback[0],inset+63,y+22,18,g.INK,0,start-inset-76)
  g.txt(feedback[1],inset+63,y+49,16,g.CORAL if warning else g.TEAL,0,start-inset-76)
 g.button(start,y+11,98,51,"Hint",CMD+"hint",g.PAPER,"",17)
 g.button(start+107,y+11,100,51,"Undo",CMD+"undo",g.MINT if not bag.is_empty() else g.PALE,"",17)
 var delivery=order.has("spot")
 g.button(start+216,y+10,181,53,"Confirm bag" if delivery else "Serve",CMD+"submit",g.GOLD,"parcel" if delivery else "grocery",18)

func paint(g):
 if not is_instance_valid(viewport):return
 g.origin=Vector2.ZERO
 g.ui.draw_texture_rect(viewport.get_texture(),Rect2(Vector2.ZERO,view),false)
 _header(g)
 _tags(g)
 _footer(g)

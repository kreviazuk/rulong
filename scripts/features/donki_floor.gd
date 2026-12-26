extends "res://scripts/features/market_floor.gd"

# The coast owns the doorway and lens. Keep shop coordinates out of the saved
# street position and the original numbered venues used by jobs and dialogue.
const PAGE="screen/donki"
const C=PAGE+"/"
const ROOT="res://assets/venues/donki/"
const MAT=Vector2(0.,8.15)
const INSIDE=Rect2(-11.,-9.04,22.,18.35)
const TINT=[Color("ffe8d8"),Color("ffe3ef"),Color("dcecff"),Color("ffefd1"),
 Color("f7e4f9"),Color("d6f1fa"),Color("eae4ff"),Color("d9f3e8")]
var hall
var sections=[]
var pictures={}
var studio=preload("res://scripts/features/market_stock.gd").new()
var shift=preload("res://scripts/features/handover.gd").new()
var mode="walk"
var aisle=0
var slot=0
var zoom=11.9
var dest=-1
var street_pos
var previous_orbit

func _init():
 # Inherit the supermarket's grid search and path smoothing only. These
 # footprints follow art/donki_layout.py and art/donki_hall.py in metres.
 boxes.clear()
 anchors.clear()
 for i in 8:
  var left=i%2==0
  var z=4.-3.8*(i/2)
  anchors.append(Vector2(-5.6 if left else 5.6,z))
  boxes.append(Rect2(-9.32 if left else 1.52,z-.76,7.8,1.52))
 boxes.append(Rect2(-10.52,6.98,6.86,1.8)) # Till and baskets.
 boxes.append(Rect2(3.5,6.78,7.2,1.95)) # Drinks, snacks and cartons.
 for i in [0,1,4,5]:
  boxes.append(Rect2(9.50 if i%2 else -9.83,anchors[i].y+.4,.33,.28))

func blocked(p:Vector2)->bool:
 if not INSIDE.has_point(p):return true
 for box in boxes:
  if box.grow(.43).has_point(p):return true
 return shift.blocked(p)

func goal(index:int,_p:Vector2,_slot=-1)->Vector2:
 return anchors[index]+Vector2(0,1.68)

func register(v):
 v.donki=self
 v.add_screen("donki",draw,back,command)

func free_roam(g):
 return g.page==PAGE and mode=="walk" and is_instance_valid(hall)

func enter(g):
 if is_instance_valid(hall) or g.room>=0 or g.venues.coast==null:return
 g.venues.coast.close(g)
 street_pos=g.pos
 previous_orbit=g.orbit
 g.auto_scene=-1
 g.display(PAGE)
 mode="walk"
 dest=-1
 sections=JSON.parse_string(FileAccess.get_file_as_string("res://data/donki.json"))
 hall=load(ROOT+"interior/hall.tscn").instantiate()
 g.inside.add_child(hall)
 shift.attach(g,hall)
 initialized=false
 g.inside.visible=true
 var wood=g.town_art.room.duplicate()
 wood.set_shader_parameter("wall_start",Vector2(10.8,8.8))
 var fixtures=hall.get_node("Fixtures")
 if fixtures is MeshInstance3D:fixtures.material_override=wood
 g.town_art.finish(fixtures,wood)
 for display in hall.get_node("Merchandise").get_children():
  display.material_override=g.town_art.room
  studio.meshes[str(display.name)]=display.multimesh.mesh
 g.pos=MAT
 g.hero.node.visible=true
 g.hero.node.position=g.at(g.pos,.088)
 g.hero.aim=PI
 g.hero.node.rotation.y=PI
 g.mount.visible=false
 g.orbit=0.
 g.yaw=0.
 zoom=11.9
 g.lighting()
 _camera(g,1.)

func leave(g):
 if not is_instance_valid(hall):return
 shift.release()
 studio.release()
 pictures.clear()
 hall.queue_free()
 hall=null
 g.inside.visible=false
 g.hero.node.visible=false
 g.pos=street_pos
 g.hero.node.position=g.at(g.pos)
 g.orbit=previous_orbit
 g.yaw=g.orbit
 g.display("")

func zoom_by(amount):
 zoom=clampf(zoom+amount,7.8,17.)

func _camera(g,fade):
 g.yaw=lerp_angle(g.yaw,g.orbit,fade)
 var aim=Vector3(clampf(g.pos.x,-8.9,8.9),.88,clampf(g.pos.y-1.05,-8.3,6.32))
 g.target=g.target.lerp(aim,fade)
 # Raise the lens only when a foreground rack is between Alex and the
 # camera. The shelf headers are 2.7 m tall and the centre lane is open.
 var back_dir=Vector2(sin(g.yaw),cos(g.yaw))
 var tilt=.78
 for i in 10:
  var nearest_point=g.pos.clamp(boxes[i].position,boxes[i].end)
  var gap=nearest_point-g.pos
  if gap.dot(back_dir)>.05:
   var height=2.14 if i<8 else 1.54
   tilt=maxf(tilt,atan2(height,gap.length()))
 g.pitch=lerpf(g.pitch,tilt,fade)
 g.cam.position=g.target+Vector3(back_dir.x*cos(g.pitch),sin(g.pitch),back_dir.y*cos(g.pitch))*zoom
 g.cam.look_at(g.target)

func tick(g,dt):
 if g.page==PAGE and mode=="handover":
  shift.focus(g)
  return
 if not free_roam(g):return
 g.sim.passive(dt)
 var dir=Vector2(g.held.get("right",0)-g.held.get("left",0),g.held.get("down",0)-g.held.get("up",0))+g.finger_axis
 g.orbit+=(g.held.get("q",0)-g.held.get("e",0))*dt*1.9
 var pads=Input.get_connected_joypads()
 if not pads.is_empty():
  var stick=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
  if stick.length()>.2:dir+=stick
  var turn=Input.get_joy_axis(pads[0],JOY_AXIS_RIGHT_X)
  if absf(turn)>.2:g.orbit-=turn*dt*2.
 g.orbit=clampf(g.orbit,-.48,.48)
 var old=g.pos
 if dir.length()>.08:
  g.path.clear()
  dest=-1
  var step=dir.limit_length().rotated(-g.yaw)*4.15*dt
  if not blocked(g.pos+Vector2(step.x,0)):g.pos.x+=step.x
  if not blocked(g.pos+Vector2(0,step.y)):g.pos.y+=step.y
 elif not g.path.is_empty():
  var next=g.pos.move_toward(g.path[0],dt*5.1)
  if blocked(next):
   dest=-1
   g.path.clear()
  else:
   g.pos=next
   if g.pos.is_equal_approx(g.path[0]):g.path.remove_at(0)
 g.hero.node.position=g.at(g.pos,.088)
 g.animate(g.hero,(g.pos-old)/maxf(dt,.0001),dt)
 _camera(g,1.-exp(-12.*dt))
 if dest>=0 and g.path.is_empty():
  var index=dest
  dest=-1
  if index>=sections.size():
   var point=shift.POINTS[index-sections.size()]
   g.hero.aim=atan2(point.x-g.pos.x,point.y-g.pos.y)
   return
  g.hero.aim=PI
  _shelf(g,index)

func tap(g,p):
 if not free_roam(g):return
 var person=shift.picked(g,p)
 if person>=0:
  shift.approach(g,self,person)
  return
 var index=picked(g.cam,p)
 if index>=0:
  _shelf(g,index)
  return
 var point=Plane(Vector3.UP,.065).intersects_ray(g.cam.project_ray_origin(p),g.cam.project_ray_normal(p))
 if point!=null:
  dest=-1
  var target=g.two(point)
  if boxes[9].has_point(target):_shelf(g,2)
  elif INSIDE.has_point(target):g.path=route(g.pos,target)

func _show(g,state):
 if mode=="item":studio.hide_product()
 dest=-1
 mode=state
 g.display(PAGE)

func _shelf(g,index):
 aisle=index
 _show(g,"shelf")

func back(g):
 match mode:
  "walk":leave(g)
  "handover":shift.close(g,self)
  "item":_show(g,"shelf")
  _:_show(g,"walk")

func command(g,op):
 if not is_instance_valid(hall):return
 if mode=="handover":
  shift.command(g,self,op)
  return
 var id=op.get_slice(":",1)
 var i=int(id) if id.is_valid_int() else -1
 match op.get_slice(":",0):
  "exit":leave(g)
  "map":_show(g,"map")
  "counter":
   if mode=="map" and not shift.staff.is_empty():
    _show(g,"walk")
    shift.approach(g,self,0)
  "browse":_show(g,"walk")
  "use":
   if mode!="walk":return
   if dest>=0:
    g.stop_walk()
    dest=-1
    return
   var person=shift.nearby(g)
   if person>=0:
    shift.meet(g,self,person)
    return
   var index=nearest(g.pos)
   if index>=0:_shelf(g,index)
   else:_show(g,"map")
  "shelf":
   if i in range(sections.size()):_shelf(g,i)
  "go":
   _show(g,"walk")
   g.path=route(g.pos,goal(aisle,g.pos))
   if not g.path.is_empty():dest=aisle
  "item":
   if mode!="shelf" or i not in range(sections[aisle].items.size()):return
   slot=i
   _show(g,"item")
   studio.show_product(g,sections[aisle].items[slot].id)
  "turn":
   if mode=="item":studio.turn(i*.63)
  "listen":
   if mode=="item":g.say_english(sections[aisle].items[slot].en)

func _picture(g,index,item,x,y,size):
 var group=sections[index]
 var id=group.items[item].id
 if not pictures.has(id):pictures[id]=load(ROOT+"products/"+group.id+"/"+id+".png")
 g.ui.draw_texture_rect(pictures[id],g.rect(x,y,size,size),false)

func draw(g):
 if not is_instance_valid(hall):return
 if mode=="handover":
  shift.draw(g)
  return
 if mode=="walk":
  g.button(g.margin,16,211,46,"Don Quijote  ·  Guide",C+"map",g.GOLD,"compass",17)
  g.button(g.view.x-g.margin-90,16,90,46,"Exit",C+"exit")
  g.quiet.stick(g)
  var index=nearest(g.pos)
  var label="View item" if index<0 else "%02d  %s"%[index+1,sections[index].zh]
  var person=shift.nearby(g)
  if dest>=0:
   var place=sections[dest].zh if dest<sections.size() else shift.NAMES[dest-sections.size()]
   label="Stop  ·  To "+place
  elif person>=0:label="Chat with "+shift.NAMES[person]+"…"
  else:shift.bubble(g)
  g.quiet.action_button(g,label,C+"use","chat" if person>=0 and dest<0 else "play_market")
  return
 var group=sections[aisle]
 var title="Don Quijote" if mode=="map" else "Aisle %02d   /   %s"%[aisle+1,group.en]
 g.panel(914,446,title,"play_market")
 if mode=="map":
  if not shift.staff.is_empty():g.button(571,12,265,45,shift.counter_label(g),C+"counter",g.GOLD,"chat",17)
  for i in sections.size():
   var x=21+437*(i%2)
   var y=69+88*(3-i/2)
   var box=g.rect(x,y,427,80)
   g.card(box,TINT[i],15,1)
   _picture(g,i,0,x+9,y+4,72)
   _picture(g,i,1,x+72,y+10,62)
   g.txt("%02d   %s"%[i+1,sections[i].zh],x+149,y+28,19,g.INK,0,256)
   g.txt("%d items"%sections[i].items.size(),x+149,y+55,16,g.SLATE)
   g.hit(box,C+"shelf:"+str(i))
  return
 g.button(562,12,123,45,"Guide",C+"map",g.PAPER,"compass",16)
 g.button(694,12,137,45,"Take me",C+"go",g.MINT,"map",16)
 if mode=="shelf":
  for i in group.items.size():
   var item=group.items[i]
   var x=21+220*(i%4)
   var y=72+180*(i/4)
   var box=g.rect(x,y,211,171)
   g.card(box,TINT[aisle],15,1)
   _picture(g,aisle,i,x+54,y+2,104)
   g.txt(item.zh,x+13,y+120,18,g.INK,0,130)
   g.txt("$%d"%item.price,x+197,y+120,19,g.TEAL,2,51)
   g.txt(item.unit,x+13,y+147,16,g.SLATE,0,186)
   g.hit(box,C+"item:"+str(i))
  return
 var row=group.items[slot]
 g.card(g.rect(24,70,344,350),TINT[aisle],18,1)
 if is_instance_valid(studio.preview):
  g.ui.draw_texture_rect(studio.preview.get_texture(),g.rect(39,64,314,314),false)
 g.button(39,358,66,48,"←",C+"turn:-1",g.PAPER,"",22)
 g.txt("Rotate",196,381,17,g.SLATE,1,157)
 g.button(287,358,66,48,"→",C+"turn:1",g.PAPER,"",22)
 g.txt(row.zh,406,140,29,g.INK,0,355)
 g.txt("$%d"%row.price,864,140,31,g.TEAL,2,96)
 g.button(403,190,459,62,"Listen",C+"listen",g.PAPER,"sound",22)
 g.button(403,344,459,62,"Keep shopping",C+"browse",g.GOLD,"play_market",19)

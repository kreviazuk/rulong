extends "res://scripts/play.gd"

# Store, shared kitchen and fetch jobs use the same walk-to-object controls.
const HH=Life.Household
const PAGES=["explore","shelf","basket","stock","till","helper","paid","share","missing","task_end","meal_end","reply","guide","record"]
const MARKET_POINTS=[Vector3(-3.8,1.86,-3),Vector3(3.95,1.34,-1.15),Vector3(-4.08,1.26,1.83),Vector3(4.05,.97,2.03),Vector3(.96,1.23,-.98)]
const KITCHEN_POINTS=[Vector3(-3.76,1.58,-1.78),Vector3(-.5,1.12,-1.96),Vector3(2.77,1.27,-2.05),Vector3(-3.55,.85,1.93),Vector3(3.91,1.04,1.46),Vector3(-1.44,1.16,2.29)]
var activity_root
var cart_node
var fridge
var props
var carried
var scene_target=-1
var auto_scene=-1
var aisle=0
var holding=""
var cue=-1
var pointers=[]
var spot_labels=false
var prompt_cn=false
var response_line=""
var response_until=0.
var receipt=0
var win=""
var win_en=""
var win_detail=""
var transfer_from=Vector3.ZERO
var transfer_time=0.
var last_used=-1
var previous_step=""
var lifting=false
var effect_start=-100.
var pantry_return="explore"

func enter(id):
 # Direct visits from a conversation can bypass the walking controller.
 if venues.coast!=null and (venues.coast.active or (room>=0 and room!=id)):
  venues.coast.close(self)
  venues.coast.at_door(id)
 var resume=auto_scene==id
 auto_scene=-1
 super.enter(id)
 venues.emit_event(self,"entered",{"resident":Life.PEOPLE[id+1]})
 if resume:begin_scene()

func leave_room():
 var old_room=room
 end_scene()
 super.leave_room()
 if old_room>=0:venues.emit_event(self,"left",{},old_room)

func end_scene():
 if not is_instance_valid(activity_root):return
 cafe_task=false
 activity_root.visible=false
 activity_root.queue_free()
 transfer_time=0.
 lifting=false
 activity_root=null
 cart_node=null
 fridge=null
 props=null
 carried=null
 holding=""
 scene_target=-1
 pointers.clear()
 scene_room.visible=true
 clerk.node.visible=true
 if kid!=null:kid.node.position=Vector3(1.86,.07,1.05)
 orbit=.235
 pos=Vector2(.23,2.08)
 hero.node.position=at(pos)
 hero.aim=PI
 if room==2:venues.market.resume(self)
 if venues.visit!=null:venues.visit.resume(self)
 camera_move(1,true)
func travel_scene(id):
 auto_scene=id
 if room==id:
  auto_scene=-1
  end_scene()
  begin_scene()
 else:call("navigate",id)
func begin_scene():
 if room<0:return
 end_scene()
 open("explore")
 if room==2:venues.market.suspend(self)
 if visiting():venues.visit.suspend(self)
 if room==0:
  cafe_task=true
  pos=Vector2(.23,2.08)
  hero.node.position=at(pos)
  hero.aim=PI
 activity_root=Node3D.new()
 inside.add_child(activity_root)
 pointers=[]
 cue=-1
 last_used=-1
 response_until=0.
 effect_start=-100.
 spot_labels=false
 prompt_cn=false
 previous_step=""
 orbit=.018
 if venues.kind(room)=="market":
  s.shop_started=true
  sim.save()
  for i in 4:pointers.append([HH.AISLES[i][0],HH.AISLES[i][1],MARKET_POINTS[i]])
  pointers.append(["Checkout","Checkout",MARKET_POINTS[4]])
  hero.aim=-1.91
  hero.node.rotation.y=hero.aim
  cart_node=model("shopping_cart",activity_root)
  refresh_goods()
 elif venues.kind(room)=="kitchen":
  scene_room.visible=false
  clerk.node.visible=false
  if kid!=null:
   kid.node.position=Vector3(-1.44,.065,2.29)
   kid.aim=1.8
  var spots=6 if kid!=null else 5
  for i in spots:pointers.append([HH.KITCHEN[i][0],HH.KITCHEN[i][1],KITCHEN_POINTS[i]])
  model("kitchen",activity_root)
  fridge=model("fridge_door",activity_root,Vector3(-4.84,0,-1.78))
  if s.prep==1:fridge.rotation.y=-PI*.5
  refresh_goods()
 else:
  for spot in sim.tasks.jobs[str(room)].spots:
   pointers.append([spot[0],spot[1],Vector3(spot[2],spot[3],spot[4])])
  refresh_prop()
 pointers.append_array(venues.extra_objects(self))
 venues.emit_event(self,"activity_started",{"kind":venues.kind(room)})
 camera_move(1,true)
 scene_tick(.01)

func refresh_prop():
 if is_instance_valid(carried):
  carried.visible=false
  carried.queue_free()
 carried=null
 var stage=sim.tasks.stage(room)
 if stage==0:return
 var key=sim.tasks.held_model(room)
 if key=="":return
 carried=model(key,activity_root,Vector3.ZERO,.84)
 var prior=int(sim.tasks.job(room).steps[stage-1][0])
 transfer_from=pointers[prior][2]
 transfer_time=.36
 hero.aim=1.11 if pos.x<0 else -1.11

func goods(key,parent,point,amount=.65):
 return model("food_"+key,parent,point,amount)
func refresh_goods():
 if is_instance_valid(carried) and carried.get_parent()==activity_root:
  carried.visible=false
  carried.queue_free()
 if is_instance_valid(props):
  props.visible=false
  props.queue_free()
 props=Node3D.new()
 carried=null
 lifting=false
 if venues.kind(room)=="market":
  cart_node.add_child(props)
  for i in s.cart.size():
   goods(s.cart[i],props,Vector3(.13 if i%2==1 else -.13,.43,.33-i/2*.24),.41)
  if holding!="":carried=goods(holding,activity_root,Vector3.ZERO,.83)
  return
 activity_root.add_child(props)
 if room!=1:return
 var items=sim.tasks.menu()[2]
 if s.prep==2:
  carried=Node3D.new()
  props.add_child(carried)
  for i in 3:goods(items[i],carried,Vector3((i-1)*.255,.01,0),.48)
 elif s.prep==3:
  for i in 3:goods(items[i],props,KITCHEN_POINTS[1]+Vector3((i-1)*.46,.012,0),.7)
 elif s.prep in [4,5,6]:
  var plate_at=Vector3(-3.55,.846,1.93) if s.prep!=4 else Vector3(2.77,1.31,-2.05)
  if s.prep==6:model("plate",props,plate_at)
  else:
   var variant=s.dishes%HH.MENUS.size()
   model("meal"+(str(variant) if variant else ""),props,plate_at)


func scene_tick(dt):
 if not is_instance_valid(activity_root):return
 if page=="explore" and scene_target>=0 and path.is_empty():
  var i=scene_target
  scene_target=-1
  var face=two(pointers[i][2])-pos
  if face.length()>.12:hero.aim=atan2(face.x,face.y)
  interact_at(i)
 if is_instance_valid(cart_node):
  cart_node.position=hero.node.position+hero.node.basis.z*.91-Vector3.UP*.047
  cart_node.rotation.y=hero.node.rotation.y
 if is_instance_valid(fridge):
  fridge.rotation.y=move_toward(fridge.rotation.y,-PI*.5 if s.prep==1 else 0.,dt*4.3)
  if kid!=null:kid.aim=atan2(pos.x-kid.node.position.x,pos.y-kid.node.position.z)
 if is_instance_valid(carried):
  var end=hero.node.position+hero.node.basis.z*.55+Vector3.UP*(1.07 if room==2 else .86)
  if transfer_time>0:
   transfer_time=maxf(0,transfer_time-dt)
   var amount=1.-transfer_time/.36
   end=transfer_from.lerp(end,amount)+Vector3.UP*sin(PI*amount)*.52
  carried.position=end
  carried.rotation.y=hero.node.rotation.y*.37
 if is_instance_valid(cart_node) or is_instance_valid(carried):
  for n in [1,2]:hero.parts[n].rotation.x=-1.27
 if last_used>=0 and time-effect_start<.42:
  hero.parts[2].rotation.x=-1.6*sin((time-effect_start)*PI/.42)

func approach(i):
 if page!="explore" or i<0 or i>=pointers.size():return
 if lifting and i!=sim.tasks.target():refresh_goods()
 if room==2 and holding!="":
  var reminder="Put the item in your cart or put it back first."
  if s.get("compact",true):respond_line(reminder)
  else:notice(reminder)
  return
 var spot=two(pointers[i][2])
 var goal=spot.clamp(Vector2(-2.2,.08),Vector2(2.2,2.32))
 if venues.kind(room)=="market":
  goal.x=clampf(goal.x,-1.72,1.72)
  if i==4:goal=Vector2(.61,.72)
 if venues.kind(room)=="kitchen":
  if i==3:goal=Vector2(-2.05,.56)
  if i==5:goal=Vector2(-.48,1.39)
  if i==4:goal=Vector2(2.02,1.49)
  if i==0:goal=Vector2(-2.05,.01)
 if room==1 and ((s.prep==4 and i==3) or (s.prep==6 and i==4)) and not lifting:
  carried=props.get_child(0)
  transfer_from=carried.position
  transfer_time=.36
  lifting=true
 if kid!=null and room==6 and goal.distance_to(Vector2(1.86,1.05))<.62:goal.x=1.17
 scene_target=i
 walk_to(goal)

func respond_line(en):
 response_line=en
 response_until=time+2.1

func interact_at(i):
 if i<0 or i>=pointers.size():return
 var point=pointers[i]
 if point.size()==4:
  var place=room
  if venues.use_object(self,point[3]):
   venues.emit_event(self,"object_used",{"id":point[3]},place)
  return
 last_used=i
 effect_start=time
 if venues.kind(room)=="market":
  if i==4:open("till")
  else:
   aisle=i
   open("shelf")
  return
 if venues.kind(room)=="kitchen":
  if not sim.tasks.missing().is_empty():
   open("missing")
   return
  if i!=sim.tasks.target():
   respond_line(["The fridge is over here.","This is the cutting board.","That's the stove.","That's our table.","This is the sink.","Let's do it together!"][i])
   return
  if s.prep==5 and sim.has_child():
   open("share")
   return
  var step=s.prep
  var title=sim.tasks.menu()[1]
  if not sim.tasks.cook_step(sim,i):return
  if s.get("compact",true):cue=-1
  if step==6:
   venues.emit_event(self,"meal_completed",{"name":title,"count":s.dishes})
   win=title+"  ·  Dishes cleared"
   win_en="Thanks for cooking with me!" if sim.has_child() else "I made "+HH.MENUS[(s.dishes-1)%HH.MENUS.size()][0].to_lower()+" from scratch!"
   var bonus="Ruby  +5 friendship" if sim.has_child() else "+30 XP"
   win_detail="+40 energy (max 100)    "+bonus+"    Made "+str(s.dishes)+" dishes"
   refresh_goods()
   open("meal_end")
   return
  if step==1:
   transfer_from=KITCHEN_POINTS[0]
   transfer_time=.36
   hero.aim=1.17
  refresh_goods()
  respond_line(["There they are!","I've got the ingredients.","All prepped!","That looks delicious!","Time to eat!","That hit the spot!",""][step])
  return
 var mission=sim.tasks.job(room)
 var step=sim.tasks.stage(room)
 var instruction=mission.steps[step]
 if int(instruction[0])!=i:
  respond_line("You found: "+pointers[i][0]+". Try another spot.")
  return
 var paid=sim.tasks.first_time(room)
 if not sim.tasks.task_step(sim,room,i):return
 refresh_prop()
 cue=-1
 previous_step=instruction[3]
 if step+1<mission.steps.size():
  respond_line(previous_step)
 else:
  venues.emit_event(self,"task_completed",{"id":mission.id,"first":paid})
  win=mission.title+"  ·  Done"
  win_en=instruction[3]
  win_detail=("$8   ·   +3 friendship" if paid else "Practice complete") + "    Errand "+str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs())
  open("task_end")

func instructions():
 if venues.kind(room)=="kitchen":
  var need=sim.tasks.missing()
  if need.size():return [("We still need " if sim.has_child() else "I still need ")+sim.tasks.need_text(need)+".","Missing "+", ".join(need.map(func(k):return HH.GOODS[k][1]))+". Buy more at the market."]
  return sim.tasks.kitchen_line()
 if venues.kind(room)=="market":
  if holding!="":
   var data=HH.GOODS[holding]
   return [("Should we get " if sim.has_child() else "Should I get ")+data[3]+"?",data[1]+". Get some now?"]
  if sim.tasks.missing().is_empty():return ["We have everything. Let's head home!" if sim.has_child() else "I have everything I need. Time to cook!","Everything · time · cook"]
  if sim.tasks.missing(true).is_empty():return ["That's everything. Let's pay at the checkout." if sim.has_child() else "Time to pay at the checkout.","Time · pay · checkout"]
  var listed=sim.tasks.menu()[2]
  var items=", ".join(listed.map(func(k):return HH.GOODS[k][1]))
  if not sim.has_child():return ["I need "+sim.tasks.need_text(listed)+".","I need "+items+"."]
  return ["Could you pick up "+sim.tasks.need_text(listed)+"?","Please buy "+items+" for me?"]
 var current=sim.tasks.job(room).steps[sim.tasks.stage(room)]
 return [current[1],current[2]]
func highlight():
 if venues.kind(room)=="kitchen":return 0 if not sim.tasks.missing().is_empty() else sim.tasks.target()
 if venues.kind(room)=="market":
  var remaining=sim.tasks.missing(true)
  if not remaining.is_empty():return sim.tasks.aisle_for(remaining[0])
  return 4
 return int(sim.tasks.job(room).steps[sim.tasks.stage(room)][0])
func hotspot(i):
 return cam.unproject_position(pointers[i][2])
func scene_tap(p):
 if page!="explore":return
 var closest=-1
 var gap=72.
 for i in pointers.size():
  var d=hotspot(i).distance_to(p)
  if d<gap:
   gap=d
   closest=i
 if closest>=0:approach(closest)
 elif p.y>88 and p.y<view.y-100:
  scene_target=-1
  touch_scene(p)

const TASK_BG=Color("103c42ed")
func draw_spots(compact=false):
 var positions=[]
 for i in pointers.size():
  var point=hotspot(i)
  var active=i==scene_target or (cue==i and scene_target<0)
  if compact and not spot_labels and not active and focus!=hitboxes.size():
   var marker=point-Vector2(0,19)
   if room==1 and i==5 and kid!=null:marker=point+Vector2(22,-12)
   marker=marker.clamp(Vector2(margin+23,83),view-Vector2(margin+23,115))
   ui.draw_circle(marker,10,TASK_BG,true,-1,true)
   ui.draw_circle(marker,9,CREAM,false,2,true)
   ui.draw_circle(marker,4,GOLD,true,-1,true)
   hit(Rect2(marker-Vector2(23,23),Vector2(46,46)),"spot:"+str(i))
   continue
  var width=clampf(35+pointers[i][0].length()*8,86,172)
  var center=Vector2(clampf(point.x,margin+width/2,view.x-margin-width/2),clampf(point.y-49,109,view.y-152))
  if room==1 and i==5 and kid!=null:
   point+=Vector2(17,16)
   center=point+Vector2(72,0)
  if room==2 and i==4:center.x+=30
  if compact:center.x=clampf(center.x,margin+width/2,view.x-margin-width/2)
  for old in positions:
   if abs(old[0].x-center.x)<(width+old[1])/2+7 and abs(old[0].y-center.y)<49:
    center.y=old[0].y+(52 if center.y<view.y-210 else -52)
  positions.append([center,width])
  if active:center.y+=sin(time*4)*3
  ui.draw_line(point,center,NAVY,4,true)
  ui.draw_line(point,center,CREAM,2,true)
  ui.draw_circle(point,8,NAVY,true,-1,true)
  ui.draw_circle(point,5,GOLD,true,-1,true)
  if compact:
   card(Rect2(center-Vector2(width/2,16),Vector2(width,32)),GOLD if active else TASK_BG,16,2)
   txt(pointers[i][0],center.x,center.y-1,16,INK if active else PAPER,1,width-12)
   hit(Rect2(center-Vector2(width/2,22),Vector2(width,44)),"spot:"+str(i))
  else:
   var box=Rect2(center-Vector2(width/2,19),Vector2(width,38))
   card(box,GOLD if active else PAPER,17,3,NAVY,2)
   txt(pointers[i][0],center.x,center.y-1,16,INK,1,width-12)
   hit(box.grow(4),"spot:"+str(i))
 if last_used>=0 and time-effect_start<.67:
  var k=(time-effect_start)/.67
  ui.draw_arc(hotspot(last_used),12+k*30,0,TAU,36,Color(1,.86,.43,1.-k),3,true)
 if room==1 and s.prep==4 and not lifting:
  for j in 13:
   var t=fposmod(time*1.2+j*.31,1.)
   ui.draw_circle(hotspot(2)+Vector2(sin(j*7+t*4)*18,-t*73),4+4*t,Color(1,1,.95,.72*(1.-t)),true,-1,true)

func task_action(shop,home):
 if shop and sim.tasks.missing().is_empty():return ["Kitchen","head:1"]
 if shop and sim.tasks.missing(true).is_empty():return ["Pay","checkout"]
 if home and not sim.tasks.missing().is_empty():return ["Market","head:2"]
 return ["Hint","clue"]

func draw_exploration():
 var home=venues.kind(room)=="kitchen"
 var shop=venues.kind(room)=="market"
 var left=margin
 var right=view.x-margin
 var line=instructions()
 var actor=("Ruby" if sim.has_child() else "Alex") if home or shop else Life.PEOPLE[room+1]
 var title=""
 var meter=""
 if shop:
  title="Market  ·  "+sim.tasks.menu()[1]
  meter="List  "+str(3-sim.tasks.missing(true).size())+" / 3"
 elif home:
  title="Shared kitchen  ·  "+sim.tasks.menu()[1]
  meter="Step  "+str(s.prep+1)+" / 7"
  if sim.tasks.cold_dish():meter="Step  "+str(s.prep+(0 if s.prep>4 else 1))+" / 6"
 else:
  var mission=sim.tasks.job(room)
  title=Life.ZH[room]+"   ·   "+mission.title
  meter="Step  "+str(sim.tasks.stage(room)+1)+" / "+str(mission.steps.size())
 if s.get("compact",true):
  draw_compact_task(shop,home,line,title,meter)
  return
 card(rect(left,14,354,51),NAVY,16)
 txt(title,left+16,39,18,CREAM,0,228)
 txt(meter,left+339,39,16,GOLD,2,98)
 button(right-100,14,100,51,"Back","back",PAPER)
 if shop:
  button(right-286,14,174,51,"Cart"+str(s.cart.size())+"  ·  $"+str(sim.tasks.total()),"basket",GOLD)
  button(right-415,14,118,51,"Ask Kai","ask",MINT,"chat",16)
  button(right-535,14,109,51,"Groceries","stock",PAPER,"",16)
 elif home:button(right-228,14,116,51,"Groceries","stock",MINT)
 else:button(right-266,14,154,51,"Finish "+str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs()),"logbook",MINT,"book",16)
 draw_spots()
 var y=view.y-100
 var w=right-left
 card(rect(left,y,w,87),CREAM,18,4)
 button(left+12,y+15,53,55,"","hear",GOLD,"sound")
 txt(actor,left+80,y+24,16,TEAL,0,76)
 var controls=260 if shop and holding!="" else 209
 var available=w-163-controls
 txt(line[0],left+157,y+24,20,INK,0,available)
 var lower="Tap a label or object to walk over and use it"
 if scene_target>=0:lower="Heading to   "+pointers[scene_target][0]+"…"
 elif time<response_until:lower=response_line
 elif prompt_cn:lower=line[1]
 elif home and s.prep==5:lower="Tap Ruby to talk" if sim.has_child() else "Tap the table to eat"
 elif shop and holding!="":lower=HH.GOODS[holding][1]+"    $"+str(HH.GOODS[holding][2])+"    ·   Add to cart or put back?"
 elif shop and not sim.tasks.missing(true).is_empty():lower="Find   "+"    ·    ".join(sim.tasks.missing(true).map(func(k):return HH.GOODS[k][0]))
 elif previous_step!="":lower=previous_step
 txt(lower,left+80,y+60,16,TEAL,0,w-controls-88)
 if shop and holding!="":
  button(right-253,y+16,96,54,"Put back","putback",PAPER)
  button(right-147,y+16,134,54,"Add to cart","additem",TEAL,"",17)
 else:
  button(right-204,y+16,80,54,"Text" if prompt_cn else "Hints","translate",PAPER,"",16)
  var action=task_action(shop,home)
  button(right-114,y+16,101,54,action[0],action[1],TEAL,"",17)

func task_button(x,y,w,label,id,bg=TASK_BG,icon=""):
 card(rect(x,y+4,w,36),bg,18,2)
 if icon!="":pic(icon,x+20,y+22,24)
 var pad=12 if icon!="" else 0
 txt(label,x+w*.5+pad,y+21,16,PAPER if bg==TASK_BG else INK,1,w-14-pad*2)
 hit(rect(x,y,w,44),id)

func draw_compact_task(shop,home,line,title,meter):
 var right=view.x-margin
 var left=margin
 var w=right-left
 var title_width=minf(238,FONT.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
 card(rect(left,14,title_width+116,36),TASK_BG,18,2)
 txt(title,left+16,31,16,PAPER,0,title_width)
 txt(meter,left+title_width+100,31,15,GOLD,2,75)
 close_btn(right-43,11)
 var x=right-52
 if shop:
  task_button(x-132,10,132,"Cart "+str(s.cart.size())+"  ·  $"+str(sim.tasks.total()),"basket",GOLD)
  task_button(x-216,10,76,"Ask Kai","ask",CREAM)
  x-=224
 if home or shop:
  task_button(x-80,10,80,"Groceries","stock",CREAM)
  x-=88
 else:
  task_button(x-102,10,102,str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs()),"logbook",CREAM,"book")
  x-=110
 task_button(x-66,10,66,"Hide" if spot_labels else "Labels","labels",GOLD if spot_labels else TASK_BG)
 draw_spots(true)

 # Keep the spoken line in view. Show additional information only when requested or after an action.
 var has_item=shop and holding!=""
 var extra=""
 if time<response_until:extra=response_line
 elif prompt_cn or has_item:extra=line[1]
 elif spot_labels and shop and not sim.tasks.missing(true).is_empty():
  extra="Find   "+"    ·    ".join(sim.tasks.missing(true).map(func(k):return HH.GOODS[k][0]))
 elif spot_labels:extra=previous_step
 var controls=216 if has_item else 152
 var size_x=clampf(FONT.get_string_size(line[0],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+68+controls,522,w)
 var size_y=77 if extra!="" else 54
 left=(view.x-size_x)*.5
 right=left+size_x
 var y=view.y-12-size_y*.5
 card(rect(left,y-size_y*.5,size_x,size_y),TASK_BG,23,3)
 ui.draw_circle(Vector2(left+27,y),19,GOLD,true,-1,true)
 pic("sound",left+27,y,27)
 hit(rect(left+5,y-22,44,44),"hear")
 var available=size_x-controls-68
 txt(line[0],left+57,y-(13 if extra!="" else 1),19,PAPER,0,available)
 if extra!="":txt(extra,left+57,y+12,16,MINT,0,available)
 if has_item:
  task_button(right-209,y-22,66,"Put back","putback",CREAM)
  task_button(right-135,y-22,126,"Add to cart $"+str(HH.GOODS[holding][2]),"additem",GOLD)
 else:
  task_button(right-145,y-22,56,"Text" if prompt_cn else "Hints","translate",CREAM)
  var action=task_action(shop,home)
  task_button(right-81,y-22,72,action[0],action[1],GOLD)

extends RefCounted

const PAGE="screen/showroom"
const CMD=PAGE+"/"
const GARAGE=7
const HUGO=8
const CREAM=Color("fff5df")
const DARK=Color("113f46")
const MIST=Color("def4ef")
# The keys are model IDs, also used by the parking and driving modules.
var catalog={
 "auto1":{"en":"Mint Coast","zh":"Mint Coast","price":320,"saving":50,"color":"4cbba6","mileage":"61,200",
  "report":["It has new tires and a few scratches.","New tires, a few scratches."],
  "offer":["Could you lower the price a little?","Ask for a lower price."]},
 "auto0":{"en":"Golden Cab","zh":"Golden Days","price":460,"saving":70,"color":"f5ad32","mileage":"92,500",
  "report":["This former taxi has a rebuilt engine.","Former taxi, rebuilt engine."],
  "offer":["Could you take a bit off for the mileage?","Haggle over mileage."]},
 "auto2":{"en":"Coral Sprint","zh":"Coral Express","price":640,"saving":90,"color":"e85a46","mileage":"24,800",
  "report":["The brakes were replaced last month.","Brakes replaced last month."],
  "offer":["Is there any room to negotiate?","Ask if price is flexible."]},
 "auto3":{"en":"Blue Horizon","zh":"Blue Horizon","price":880,"saving":120,"color":"6ba3e0","mileage":"8,600",
  "report":["It's had one owner and no accidents.","One owner, no accidents."],
  "offer":["Is that the best price you can offer?","Ask for best price."]}
}
var model="auto1"
var stage=""
var answer=-1
var choices=[]
var feedback=""
var deal_accepted=false
var round_id=0
var quote=0
var previous_camera
var scene
var camera
var turntable
var car
var close_callback=Callable()
var drag=-1
var display_angle=-.49
var target_angle=-.49
var materials={}
var frame=Vector2.ZERO

func register(v):
 v.add_screen("showroom",paint,close,command)

func _state(g):
 var s=g.sim.extension_state("motors")
 if not s.get("owned") is Array:s.owned=[]
 if not s.get("haggled") is Array:s.haggled=[]
 if not s.has("active"):s.active=""
 if not s.has("parked"):s.parked=GARAGE
 return s

func price(g,key):
 var info=catalog[key]
 return info.price-(info.saving if key in _state(g).haggled else 0)

func start(g,on_close:Callable):
 if g.room!=GARAGE:return
 _release()
 close_callback=on_close
 var active=_state(g).active
 previous_camera=g.get_viewport().get_camera_3d()
 _build(g)
 _choose(g,active if catalog.has(active) else catalog.keys().front())
 g.display(PAGE)

func _release():
 if is_instance_valid(previous_camera):previous_camera.make_current()
 if is_instance_valid(scene):
  scene.visible=false
  scene.queue_free()
 scene=null
 camera=null
 previous_camera=null
 car=null
 turntable=null
 materials.clear()
 frame=Vector2.ZERO
 close_callback=Callable()
 drag=-1
 stage=""

func close(g):
 if stage=="":return
 var callback=close_callback
 _release()
 if callback.is_valid():callback.call(g)
 else:g.display("site")

func _show(g,next):
 stage=next
 deal_accepted=false
 feedback=""
 drag=-1
 g.focus=-1
 g.hitboxes.clear()
 g.ui.queue_redraw()

func _choose(g,key):
 if not catalog.has(key):return
 model=key
 if is_instance_valid(car):
  car.visible=false
  car.queue_free()
 car=preload("res://scripts/features/drive_street.gd").private_car(g,turntable,model,Vector3(0,.178,0))
 display_angle=-.49
 target_angle=-.49
 turntable.rotation.y=display_angle
 _show(g,"browse")

func _round(g,step):
 round_id=step
 if step==0:
  choices=[catalog[model].offer,["The price is fine as it is.","Accept the price."],["Can I take it for a test drive?","Request a test drive."]]
 else:
  var amount=price(g,model)-catalog[model].saving
  choices=[["Could we settle on $%d?"%amount,"Offer $%d."%amount],
   ["I can pay $%d more."%amount,"Add $%d."%amount],["I'd rather rent a car.","Prefer to rent."]]
 answer=randi_range(0,2)
 var right=choices.pop_front()
 choices.insert(answer,right)
 _show(g,"bargain")

func _pick(g,index):
 if stage!="bargain" or index not in range(choices.size()):return
 var s=_state(g)
 if model in s.owned or model in s.haggled:return
 if index!=answer:
  feedback="Ask Hugo for a discount." if round_id==0 else "Offer your target total."
  return
 if round_id==0:
  _round(g,1)
  return
 s.haggled.append(model)
 g.sim.reward(HUGO,2)
 g.sim.event("I negotiated a lower price for the "+catalog[model].en+".")
 g.sim.save()
 _show(g,"browse")
 deal_accepted=true
 feedback="Deal! Permanent savings $%d."%catalog[model].saving
 g.venues.emit_event(g,"car_negotiated",{"model":model,"price":price(g,model),"saving":catalog[model].saving})

func _purchase(g):
 var s=_state(g)
 if stage!="checkout" or model in s.owned:return
 if quote!=price(g,model) or quote<=0:
  _show(g,"browse")
  return
 if g.s.cash<quote or not g.sim.pay(quote):
  _show(g,"browse")
  feedback="Short $%d. Come back later."%maxi(0,quote-g.s.cash)
  return
 s.owned.append(model)
 s.active=model
 s.parked=GARAGE
 g.sim.reward(HUGO,3)
 g.sim.event("I bought the %s for $%d."%[catalog[model].en,quote])
 g.sim.save()
 _show(g,"receipt")
 g.venues.emit_event(g,"car_purchased",{"model":model,"price":quote})

func _pickup(g):
 var s=_state(g)
 if stage!="pickup" or model not in s.owned:return
 s.active=model
 s.parked=GARAGE
 g.sim.save()
 _show(g,"browse")
 feedback="Car selected. Parked at Auto Garage."
 g.venues.emit_event(g,"car_selected",{"model":model})

func _line(g):
 var info=catalog[model]
 match stage:
  "bargain":
   if round_id==0:return ["The asking price is $%d."%info.price,"List price · $%d."%info.price]
   return ["What price did you have in mind?","Name your price."]
  "checkout":return ["Shall we make it official?","Ready to buy?"]
  "receipt":return ["Here are your keys. Drive safely!","Keys handed over. Drive safely!"]
  "pickup":return ["I'll bring it around for you.","I'll bring it around."]
 if deal_accepted and model in _state(g).haggled and model not in _state(g).owned:
  return ["All right, $%d it is!"%price(g,model),"Deal at $%d!"%price(g,model)]
 return info.report

func command(g,op):
 if g.page!=PAGE or g.room!=GARAGE or stage=="":return
 var parts=op.split(":",true,1)
 var value=parts[1] if parts.size()>1 else ""
 var n=int(value) if value.is_valid_int() else -1
 var s=_state(g)
 match parts[0]:
  "choose":
   if stage=="browse" and value!=model:_choose(g,value)
  "rotate":
   if n in [-1,1]:target_angle+=n*PI*.36
  "listen":g.say_english(_line(g)[0])
  "preview":
   if stage=="bargain" and n in range(choices.size()):g.say_english(choices[n][0])
  "bargain":
   if stage=="browse" and model not in s.owned and model not in s.haggled:_round(g,0)
  "pick":_pick(g,n)
  "buy":
   if stage!="browse" or model in s.owned:return
   quote=price(g,model)
   if g.s.cash<quote:feedback="Short $%d. Save up and return."%(quote-g.s.cash)
   else:_show(g,"checkout")
  "confirm":_purchase(g)
  "pickup":
   if stage=="browse" and model in s.owned and (model!=s.active or int(s.parked)!=GARAGE):_show(g,"pickup")
  "switch":_pickup(g)
  "cancel":_show(g,"browse")
  "done":close(g)

func _panel_left(g):return g.view.x-g.margin-396.
func _center(g):return (_panel_left(g)+g.margin)*.5

func capture_input(g,e):
 if g.page!=PAGE or stage=="":return false
 var touch=e is InputEventScreenTouch or e is InputEventScreenDrag
 var mouse=(e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=-1
 if not touch and not mouse:return false
 var id=e.index if touch else 99
 if e is InputEventScreenDrag or e is InputEventMouseMotion:
  if id!=drag:return false
  target_angle+=e.relative.x*.013
  display_angle=target_angle
  return true
 if mouse and e.button_index!=MOUSE_BUTTON_LEFT:return false
 if not e.pressed:
  if id!=drag:return false
  drag=-1
  return true
 if e.position.x>=_panel_left(g) or g.get_hit(e.position)!="":return false
 drag=id
 return true

func tick(g,dt):
 if not is_instance_valid(scene):return
 if g.page!=PAGE or g.room!=GARAGE:
  _release()
  return
 if g.view!=frame:_frame_camera(g)
 display_angle=lerp_angle(display_angle,target_angle,1.-exp(-10.*dt))
 turntable.rotation.y=display_angle

# A small set above the regular room. Only its camera is current while browsing.
func _mesh(parent,shape,p,color):
 if not materials.has(color):
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(color).darkened(.12)
  mat.roughness=.76
  materials[color]=mat
 shape.material=materials[color]
 var part=MeshInstance3D.new()
 part.mesh=shape
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 parent.add_child(part)
 part.position=p
 return part

func _box(parent,p,size,color):
 var shape=BoxMesh.new()
 shape.size=size
 return _mesh(parent,shape,p,color)

func _disc(parent,p,r,h,color):
 var shape=CylinderMesh.new()
 shape.top_radius=r
 shape.bottom_radius=r
 shape.height=h
 shape.radial_segments=64
 return _mesh(parent,shape,p,color)

func _windows(g):
 # The water, buildings and boats are separate geometry beyond the glazing.
 _box(scene,Vector3(0,-.38,-9),Vector3(40,.14,12),"6ac1c9")
 _box(scene,Vector3(0,4,-14),Vector3(40,10,.2),"bde7eb")
 for k in range(-8,9):
  var h=[.89,1.33,.76,1.66,1.09][posmod(k,5)]
  var x=k*1.12
  _box(scene,Vector3(x,h*.5-.31,-12.8),Vector3(1.,h,.7),["8bbdc5","a3d4d6","95c6cb"][posmod(k,3)])
  _box(scene,Vector3(x,h-.31,-12.8),Vector3(1.04,.08,.8),"e3eeee")
 for x in [-4.8,.5,4.8]:g.model("sailboat",scene,Vector3(x,-.34,-7),.79,-.41)
 for i in range(-4,5):
  _box(scene,Vector3(i*2.7,2,-3.6),Vector3(.115,4,.14),"3a6669")
  _box(scene,Vector3(i*2.7+.06,2.14,-3.5),Vector3(.05,4,.12),"fceac5")
 _box(scene,Vector3(0,.27,-3.55),Vector3(22,.54,.26),"235364")
 _box(scene,Vector3(0,.55,-3.5),Vector3(22,.09,.35),"ffd28a")
 _box(scene,Vector3(0,2.79,-3.54),Vector3(22,.21,.32),"235364")
 for side in [-1,1]:
  var x=side*3.73-.6
  _box(scene,Vector3(x,2.12,-3.18),Vector3(.57,4.24,.78),"285763")
  _box(scene,Vector3(x,1.9,-2.78),Vector3(.32,3.8,.044),"d79457")
  _box(scene,Vector3(x,.41,-2.68),Vector3(.82,.81,.63),"efe3c6")
  _box(scene,Vector3(x,.79,-2.68),Vector3(.9,.09,.7),"ffe3a6")
  g.model("tree3",scene,Vector3(x,.41,-2.59),.54)
 for i in range(-3,4):
  var p=Vector3(i*1.66-.67,2.58,-2.73)
  _disc(scene,p+Vector3(0,.54,0),.025,1.03,"285763")
  var shade=_disc(scene,p,.18,.16,"e59c44")
  shade.mesh.top_radius=.07
  _disc(scene,p-Vector3.UP*.085,.155,.023,"fff6ca")

func _platform():
 _box(scene,Vector3(0,-.11,.93),Vector3(24,.2,9),"dedac9")
 for i in range(-6,7):
  _box(scene,Vector3(i*1.38,-.01,.93),Vector3(.016,.006,9),"b6bfbb")
 for i in range(-2,5):
  _box(scene,Vector3(0,-.01,i*1.38),Vector3(24,.006,.016),"b6bfbb")
 _disc(scene,Vector3(0,.02,0),2.27,.061,"264955")
 _disc(scene,Vector3(0,.085,0),2.25,.078,"d29449")
 _disc(scene,Vector3(0,.124,0),2.24,.079,"335366")
 _disc(scene,Vector3(0,.17,0),2.22,.025,"fff3d4")
 _disc(scene,Vector3(0,.184,0),2.17,.015,"426675")
 _disc(scene,Vector3(0,.193,0),2.08,.012,"eabb6d")
 _disc(scene,Vector3(0,.2,0),2.055,.008,"f6e8cb")
 turntable=Node3D.new()
 scene.add_child(turntable)
 for i in 24:
  var a=i*PI/12
  var stripe=_box(turntable,Vector3(2.124*sin(a),.193,2.124*cos(a)),Vector3(.176 if i%3==0 else .046,.006,.049),"fff2c5" if i%3==0 else "eaba6c")
  stripe.rotation.y=a
 var shadow=_disc(turntable,Vector3(0,.205,0),1.64,.004,"a8aaa1")
 shadow.scale.z=.52
 var core=_disc(turntable,Vector3(0,.208,0),1.49,.004,"838d88")
 core.scale.z=.51

func _frame_camera(g):
 frame=g.view
 var space=_panel_left(g)-g.margin
 var scale=minf(space/5.23,g.view.y/4.63)
 var shift=(g.view.x*.5-_center(g))/scale
 var distance=8.2
 var pitch=.265
 camera.position=Vector3(shift, .73+distance*sin(pitch), distance*cos(pitch))
 camera.rotation.x=-pitch
 camera.fov=rad_to_deg(2.*atan(g.view.y/(2.*scale*distance)))

func _build(g):
 scene=Node3D.new()
 g.add_child(scene)
 scene.position=Vector3(0,80,0)
 _windows(g)
 _platform()
 var fill=OmniLight3D.new()
 scene.add_child(fill)
 fill.omni_range=8.
 fill.light_color=Color("fff1da")
 fill.light_energy=.64
 fill.position=Vector3(2.4,3.9,2.4)
 camera=Camera3D.new()
 scene.add_child(camera)
 camera.near=.1
 camera.far=36.
 camera.environment=g.env.duplicate()
 camera.environment.ambient_light_color=Color("fffaff")
 camera.environment.ambient_light_energy=.64
 camera.environment.background_color=Color("abe8ef")
 _frame_camera(g)
 camera.make_current()

func _miniature(g,x,y,color):
 # Small side view with a cream roof, glass, tires and headlights.
 g.card(g.rect(x-17,y-12,31,14),Color("315673"),6,0)
 g.card(g.rect(x-16,y-13,29,3),CREAM,2,0)
 g.card(g.rect(x-2,y-10,2,10),Color(color),0,0)
 g.card(g.rect(x-23,y-3,46,12),Color(color),5,0)
 g.card(g.rect(x+18,y,5,4),CREAM,1,0)
 for sign_ in [-1,1]:
  var center=g.origin+Vector2(x+14*sign_,y+8)
  g.ui.draw_circle(center,5.5,DARK,true,-1,true)
  g.ui.draw_circle(center,2.5,CREAM,true,-1,true)

func _show_floor(g,state):
 var cx=_center(g)
 var left=g.margin
 var width=_panel_left(g)-left-16
 var bottom=g.view.y-16
 g.origin=Vector2.ZERO
 g.card(g.rect(left,17,232,63),DARK,16,4)
 g.pic("keyring",left+33,48,41)
 g.txt("Auto Garage",left+64,37,21,CREAM)
 g.txt("MAPLE MOTORS",left+64,62,14,g.GOLD)
 g.card(g.rect(left+width-137,21,137,50),CREAM,15,3)
 g.pic("cash",left+width-111,46,30)
 g.txt("$%d"%g.s.cash,left+width-16,45,21,DARK,2,81)
 g.button(left,bottom-133,72,47,"←",CMD+"rotate:-1",g.NAVY,"",23)
 g.button(left+width-72,bottom-133,72,47,"→",CMD+"rotate:1",g.NAVY,"",23)
 g.card(g.rect(cx-91,bottom-125,166,34),Color(.04,.19,.22,.78),15,0)
 g.txt("Drag sideways to rotate",cx-8,bottom-109,15,g.WHITE,1)
 if stage!="browse":
  g.card(g.rect(left,bottom-69,width,69),CREAM,15,2)
  _miniature(g,left+41,bottom-36,catalog[model].color)
  g.txt(catalog[model].en,left+82,bottom-37,21,DARK,0,width-228)
  g.txt("%s km"%catalog[model].mileage,left+width-19,bottom-36,18,g.TEAL,2,135)
  return
 var cell=(width+8)/float(catalog.size())
 var i=0
 for key in catalog:
  var info=catalog[key]
  var x=left+cell*i
  var w=cell-8
  g.button(x,bottom-73,w,73,"",CMD+"choose:"+key,g.GOLD if key==model else g.PAPER)
  _miniature(g,x+w*.5,bottom-51,info.color)
  g.txt("Owned" if key in state.owned else "$%d"%price(g,key),x+w*.5,bottom-18,17,DARK,1,w-12)
  i+=1

func _speaker(g):
 var line=_line(g)
 g.card(g.rect(15,132,366,90),MIST,15,0)
 g.txt("Hugo",29,149,14,g.TEAL)
 g.txt(line[0],29,173 if g.s.cn else 186,17,DARK,0,278)
 if g.s.cn:g.txt(line[1],29,201,15,g.SLATE,0,278)
 g.button(319,149,50,55,"",CMD+"listen",g.PAPER,"sound")

func _deal(g):
 for i in choices.size():
  var y=231+56*i
  g.button(15,y,306,49,choices[i][0],CMD+"pick:"+str(i),g.PAPER,"",16)
  g.button(329,y,52,49,"",CMD+"preview:"+str(i),g.PAPER,"sound")
 var tip="Make a polite offer." if round_id==0 else "Offer $%d."%(catalog[model].price-catalog[model].saving)
 g.txt(tip if feedback.is_empty() else feedback,18,427,15,g.TEAL if feedback.is_empty() else g.CORAL,0,237)
 g.button(270,402,111,45,"Cancel",CMD+"cancel",g.PALE,"",16)

func _browse(g,state,info):
 var old=model in state.owned
 var deal=model in state.haggled
 var live=state.active==model
 var tag="Owned" if old else ("Deal saved" if deal else "Negotiable")
 g.txt("Mileage",20,246,15,g.SLATE)
 g.txt(info.mileage+" km",372,246,18,DARK,2)
 g.txt("Hugo bond",20,280,15,g.SLATE)
 g.txt(str(g.sim.greet(HUGO)),372,280,18,DARK,2)
 if feedback!="":
  g.txt(feedback,20,317,16,g.TEAL if old or deal_accepted else g.CORAL,0,351)
 elif old:
  g.txt("In use  ·  "+g.Life.ZH[int(state.parked)] if live and int(state.parked) in range(g.Life.ZH.size()) else "Owned  ·  Ready for pickup",20,317,17,g.TEAL,0,351)
 elif deal:g.txt("Offer saved   ·   Was $%d"%info.price,20,317,16,g.TEAL)
 else:g.txt("Negotiate with Hugo to save up to $%d."%info.saving,20,317,16,g.TEAL)
 if old:
  g.card(g.rect(15,344,366,47),MIST,14,0)
  g.txt("Collection   ·   %d / %d"%[state.owned.size(),catalog.size()],198,367,17,g.TEAL,1)
  if live and int(state.parked)==GARAGE:g.button(15,400,366,50,"My cars",CMD+"done",g.GOLD,"keyring")
  else:g.button(15,400,366,50,"Pick up at garage" if live else "Switch to this car",CMD+"pickup",g.GOLD,"keyring")
 else:
  if deal:
   g.card(g.rect(15,344,366,47),MIST,13,0)
   g.txt("Permanent deal   ·   Save $%d"%info.saving,198,367,17,g.TEAL,1)
  else:g.button(15,344,366,47,"Negotiate",CMD+"bargain",g.TEAL,"chat")
  g.button(15,400,366,50,"Buy  ·  $%d"%price(g,model),CMD+"buy",g.GOLD,"keyring")
 return tag

func _confirmation(g,state):
 var pickup=stage=="pickup"
 var purchased=stage=="receipt"
 var total=0 if pickup else quote
 g.card(g.rect(15,234,366,101),g.PAPER,15,1)
 g.txt("Picked up" if purchased else ("Confirm pickup" if pickup else "Confirm purchase"),32,255,19,DARK)
 g.txt("Payment",32,286,16,g.SLATE)
 g.txt("$%d"%total,362,286,19,DARK,2)
 g.txt("Cash left",32,316,16,g.SLATE)
 g.txt("$%d"%(g.s.cash if purchased else g.s.cash-total),362,316,19,g.TEAL,2)
 # Keep the affirmative action away from the original tap to avoid double-click purchases.
 if purchased:
  g.txt("Cars owned %d  ·  Hugo bond +3"%state.owned.size(),32,364,16,g.TEAL,0,330)
  g.button(15,396,133,54,"Keep looking",CMD+"cancel",g.PAPER)
  g.button(157,396,224,54,"My cars",CMD+"done",g.GOLD,"keyring")
 else:
  g.button(15,345,366,48,"Confirm pickup" if pickup else "Pay $%d"%quote,CMD+("switch" if pickup else "confirm"),g.GOLD,"keyring")
  g.button(15,404,366,46,"Cancel",CMD+"cancel",g.PAPER)

func paint(g):
 if stage=="":return
 var s=_state(g)
 var info=catalog[model]
 _show_floor(g,s)
 g.origin=Vector2(_panel_left(g),round((g.view.y-466)*.5))
 g.card(g.rect(0,0,396,466),CREAM,21,7,g.PAPER,2)
 g.close_btn(339,14)
 g.txt(info.en,20,28,23,DARK,0,303)
 g.txt("Auto Garage",20,55,16,g.SLATE,0,303)
 g.card(g.rect(15,77,366,46),DARK,14,1)
 var tag=""
 if stage=="bargain":
  tag="Haggling   ·   %d / 2"%(round_id+1)
  _deal(g)
 elif stage=="browse":tag=_browse(g,s,info)
 else:
  tag="My cars" if stage in ["pickup","receipt"] else "Quote"
  _confirmation(g,s)
 g.txt(tag,31,99,16,g.CREAM)
 g.txt("$%d"%price(g,model),362,98,24,g.GOLD,2,128)
 _speaker(g)

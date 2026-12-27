extends RefCounted

const PAGE="screen/journey"
const C=PAGE+"/"
const Stage=preload("res://scripts/features/journey_stage.gd")
const COST=8
const XP=8
const GLASS=Color("123748ed")
const GOALS=[0,0,0,0,0,0,0,0,1000,3000]
static var regions=JSON.parse_string(FileAccess.get_file_as_string("res://data/journeys.json"))
var origin=""
var mode=""
var selected=0
var stage
var task=0
var cn=true
var hints=false
var hidden=false
var moving=-1
var wrong=-1
var clean=true
var order=[]
var fresh=false
var delay=0.
var reenter=false
var manual=false

func register(v):
 v.journey=self
 v.add_screen("journey",draw,back,command)

static func key(place,n):return "journey-%d-%d"%[place,n]
static func records(s):return s.extensions.get("journey",{}).get("log",{})
static func progress(s,place):
 var mask=0
 for i in 3:
  if records(s).has(key(place,i)):mask|=1<<i
 return mask
static func count(s,place):
 var n=0
 for i in 3:
  if records(s).has(key(place,i)):n+=1
 return n
static func valid(data,day):
 if not data is Dictionary or not data.get("log",{}) is Dictionary:return false
 var log=data.get("log",{})
 if log.size()>regions.size()*3:return false
 for id in log:
  if not id is String:return false
  var parts=id.split("-")
  if parts.size()!=3 or not parts[1].is_valid_int() or not parts[2].is_valid_int():return false
  var place=int(parts[1])
  var index=int(parts[2])
  if place<0 or place>=regions.size() or index<0 or index>=regions[place].tasks.size() or id!=key(place,index):return false
  var row=log[id]
  if not row is Dictionary or not row.get("solo") is bool:return false
  var stamp=row.get("day")
  if not (stamp is int or stamp is float) or not is_finite(stamp) or stamp!=int(stamp) or stamp<1 or stamp>day:return false
 return true
func row():return regions[selected]
func point():return row().tasks[task]
func known(g):
 # Once granted, a deed is permanent even if the learning catalog changes.
 return maxi(g.venues.learning.count_all(g.s),int(g.s.extensions.get("estate",{}).get("deed",0)))
func unlocked(g):return GOALS[selected]==0 or known(g)>=GOALS[selected]
func has(g,index):return records(g.s).has(key(selected,index))
func next_task(g,start):
 for i in 3:
  var index=(i+start)%3
  if not has(g,index):return index
 return start%3

func open(g,region_index=-1):
 origin=g.page
 cn=g.s.cn
 reenter=false
 var direct=region_index>=0 and region_index<regions.size()
 if direct:selected=int(region_index)
 choose(g,selected)
 if direct and unlocked(g):enter(g)
func release():
 if is_instance_valid(stage):stage.release()
 stage=null
func rebuild(g):
 release()
 stage=Stage.new()
 stage.compose(g,selected,row().actor,progress(g.s,selected))
 delay=0.
func show(g,state):
 mode=state
 hidden=false
 moving=-1
 manual=false
 g.display(PAGE)
func choose(g,index):
 if index<0 or index>=regions.size():return
 if not is_instance_valid(stage) or index!=selected:
  selected=index
  rebuild(g)
 stage.preview=true
 stage.point_at(Vector2(-1.63,3.12))
 show(g,"map")
func enter(g):
 if not unlocked(g):return
 stage.preview=false
 stage.point_at(stage.hero_pos)
 ask(g,next_task(g,(selected+1)%3))
func ask(g,index):
 task=index
 hints=false
 clean=true
 wrong=-1
 fresh=false
 show(g,"walk")
 g.speak(point()[2])
func back(g):
 if reenter:restore(g)
 if hidden:
  hidden=false
  show(g,"walk")
 elif mode=="map":
  release()
  mode=""
  g.display(origin)
 elif mode=="answer":
  wrong=-1
  show(g,"walk")
 elif mode=="reply" and count(g.s,selected)<3:ask(g,next_task(g,(task+1)%3))
 else:choose(g,selected)
func area(g):
 if not unlocked(g) or not g.venues.learning.has_method("area"):return
 release()
 reenter=true
 g.venues.learning.area(g,15+selected)
func restore(g):
 reenter=false
 rebuild(g)
 stage.preview=false
func tick(g,dt):
 if g.page!=PAGE:return
 if reenter:restore(g)
 if not is_instance_valid(stage):return
 delay+=dt
 if delay<1./32.:return
 var delta=delay
 delay=0.
 if mode=="walk":
  var axis=Vector2.ZERO
  if not g.testing:
   axis=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
   var ids=Input.get_connected_joypads()
   if not ids.is_empty():
    var stick=Vector2(Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_Y))
    if stick.length()>.21:axis+=stick
  if axis.length()>.14:
   moving=-1
   manual=true
   stage.point_at(stage.hero_pos+axis.limit_length()*delta*5.79)
  elif manual:
   manual=false
   stage.point_at(stage.hero_pos)
 stage._update(delta)
 if moving>=0 and mode=="walk" and stage.hero_pos.distance_to(stage.destination)<.03:arrive(g,moving)
func go(g,i):
 if i not in [0,1,2]:return
 moving=i
 wrong=-1
 stage.point_at(Vector2(Stage.STATIONS[i]-.94,1.58))
func arrive(g,i):
 moving=-1
 if i!=task:
  wrong=i
  clean=false
  g.speak(row().tasks[i][0]+". Try another one.")
  return
 wrong=-1
 order=[0,1,2]
 order.shuffle()
 show(g,"answer")
 g.speak(point()[2])
func answer(g,i):
 if i not in order or not unlocked(g):return
 if i!=task:
  wrong=i
  clean=false
  g.speak(point()[2])
  return
 var id=key(selected,task)
 fresh=not has(g,task)
 if fresh and g.s.time+COST>1439:
  g.notice("Try tomorrow. This takes %d minutes."%COST)
  return
 var data=g.sim.extension_state("journey")
 if not data.has("log"):data.log={}
 if fresh:
  data.log[id]={"day":g.s.day,"solo":clean}
  g.venues.learning.earn(g,id,point()[4],point()[5])
  g.sim.advance(COST)
  g.s.xp+=XP
  g.sim.event("I visited "+row().title+" with "+row().person+".")
  g.venues.emit_event(g,"journey_completed",{"region":selected,"task":task,"id":id,"clean":clean})
 elif clean:data.log[id].solo=true
 g.sim.save()
 wrong=-1
 stage.celebrate(task)
 show(g,"reply")
 g.speak(point()[6])
func listen(g):
 if mode=="map":g.speak(row().title)
 elif mode=="reply":g.speak(point()[6])
 else:g.speak(point()[2])
func command(g,op):
 if not is_instance_valid(stage):return
 if hidden:
  if op=="restore":show(g,"walk")
  return
 if op=="listen":
  listen(g)
  return
 if op=="cn":
  cn=not cn
  return
 var verb=op.get_slice(":",0)
 var param=op.get_slice(":",1)
 var i=int(param) if param.is_valid_int() else -1
 match mode:
  "map":
   if verb=="select":choose(g,i)
   elif op=="enter":enter(g)
  "walk":
   if op=="move":
    moving=-1
    wrong=-1
    stage.point_at(stage.ground(g,g.pressed_at))
   elif verb=="visit":go(g,i)
   elif op=="hint":
    hints=not hints
    if hints:clean=false
   elif op=="hide":
    hidden=true
    moving=-1
    g.display(PAGE)
   elif op=="switch":ask(g,(task+1)%3)
   elif op=="area":area(g)
  "answer":
   if verb=="answer":answer(g,i)
  "reply":
   if op=="speak":g.speak(point()[4])
   elif op=="next":ask(g,next_task(g,(task+1)%3))
   elif op=="map":choose(g,selected)
   elif op=="again":ask(g,task)

func draw(g):
 if reenter:restore(g)
 if not is_instance_valid(stage):return
 if mode=="map":
  _map(g)
  return
 var box=_frame(g)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),g.NAVY)
 g.ui.draw_texture_rect(stage.surface.get_texture(),box,false)
 if hidden:
  g.hit(Rect2(Vector2.ZERO,g.view),C+"restore")
  return
 var w=g.view.x
 var right=w-g.margin
 var mid=w*.5
 if mode=="walk":_walk(g,box,mid,right)
 elif mode=="answer":_choices(g,mid)
 elif mode=="reply":_reply(g,mid)
 g.card(g.rect(g.margin,14,201,48),GLASS,17,2)
 _badge(g,row(),g.margin+27,38)
 g.txt(row().name,g.margin+52,38,18,g.CREAM,0,102)
 g.txt("%d/3"%count(g.s,selected),g.margin+188,38,16,g.GOLD,2)
 g.button(right-154,14,96,46,"Hints "+("On" if cn else "Off"),C+"cn",g.MINT,"",16)
 g.close_btn(right-43,16)
func _frame(g):
 return Rect2(0.,0.,g.view.x,g.view.y)
func _map(g):
 var completed=records(g.s).size()
 g.panel(928,464,"Passport","compass")
 g.txt("Stamps   %d / %d"%[completed,regions.size()*3],833,34,17,g.TEAL,2,270)
 var total=known(g)
 for i in regions.size():
  var x=19+214*(i%2)
  var y=70+76*(i/2)
  var box=g.rect(x,y,204,66)
  var active=selected==i
  var item=regions[i]
  var passed=count(g.s,i)
  g.card(box,Color(item.ink) if active else g.PAPER,15,2)
  _badge(g,item,x+28,y+32)
  g.txt(item.name,x+54,y+20,17,g.WHITE if active else g.INK,0,146)
  if GOALS[i]>total:g.txt("Unlock at %d phrases"%GOALS[i],x+55,y+45,14,g.CREAM if active else g.SLATE)
  else:
   for j in 3:
    g.card(g.rect(x+55+27*j,y+43,20,6),g.GOLD if j<passed else Color("ffffff75") if active else g.PALE,3,0)
   g.txt("Complete" if passed==3 else "%d / 3"%passed,x+186,y+45,14,g.CREAM if active else g.SLATE,2)
  g.hit(box,C+"select:"+str(i))
 g.card(g.rect(461,70,448,284),g.PAPER,16,2)
 g.ui.draw_texture_rect(stage.surface.get_texture(),g.rect(470,79,430,199),false)
 g.txt(row().title,478,301,22,Color(row().ink),0,339)
 g.txt(row().role+"   "+row().person,478,333,16,g.SLATE,0,330)
 g.button(839,290,52,50,"",C+"listen",g.MINT,"sound")
 if GOALS[selected]>total:
  var goal=GOALS[selected]
  g.txt("Collect %d more phrases around town."%(goal-total),682,391,18,g.SLATE,1,420)
  g.bar(472,420,422,float(total)/goal,g.TEAL)
 else:
  g.button(461,371,448,69,"Head to "+row().name,C+"enter",g.TEAL,"compass",20)

func _speech(g,pair,x,y,w,h,action="listen"):
 g.card(g.rect(x,y,w,h),GLASS,15,3)
 g.venues.people.ruby.ui.lines(g,pair[0],x+18,y+h*.5-(13 if cn else 0.),w-92,20,g.WHITE,true)
 if cn:g.txt(pair[1],x+18,y+h-18,16,g.MINT,0,w-92)
 g.button(x+w-63,y+h*.5-24,50,48,"",C+action,g.GOLD,"sound")
func _walk(g,box,mid,right):
 g.hit(box,C+"move")
 for i in 3:
  var p=stage.locate(g,i)
  var hit_size=Vector2(146.,146.)
  g.hit(Rect2(p-hit_size*.5,hit_size),C+"visit:"+str(i))
  var center=p+Vector2(0.,54.)
  if hints or i==wrong:
   var text=row().tasks[i][1] if cn else row().tasks[i][0]
   var tone=g.CORAL if i==wrong else g.GOLD if i==task else g.CREAM
   g.card(g.rect(center.x-77,center.y-18,154,36),tone,17,2)
   g.txt(text,center.x,center.y,16,g.WHITE if i==wrong else g.INK,1,144)
  else:
   center.y+=3.*sin(g.time*3.+i)
   var col=g.GOLD if i==moving else g.MINT if has(g,i) else g.CREAM
   g.ui.draw_circle(center,13.,GLASS,true,-1,true)
   g.ui.draw_circle(center,9.,col,false,2.,true)
   g.ui.draw_circle(center,4.,col,true,-1,true)
 g.button(right-415,14,148,46,"Local phrases",C+"area",g.PAPER,"book",17)
 g.button(right-255,14,91,46,"Scenic view",C+"hide",g.PAPER,"",16)
 var y=g.view.y-101.
 _speech(g,[point()[2],row().person+"  ·  "+point()[3]],mid-449,y,636,85)
 g.button(mid+202,y+15,116,55,"Hide" if hints else "Hint",C+"hint",g.MINT,"",18)
 g.button(mid+331,y+15,118,55,"Switch",C+"switch",g.PAPER,"",17)
func _choices(g,mid):
 var y=g.view.y-161.
 _speech(g,[point()[2],point()[3]],mid-328,y,656,76)
 for j in 3:
  var i=order[j]
  var x=mid-468+j*315
  var rect=g.rect(x,y+86,305,63)
  g.card(rect,g.CORAL if i==wrong else g.CREAM,15,3)
  g.venues.people.ruby.ui.lines(g,row().tasks[i][4],x+14,y+117,278,17,g.WHITE if i==wrong else g.INK,true)
  g.hit(rect,C+"answer:"+str(i))
func _reply(g,mid):
 var y=g.view.y-117.
 _speech(g,[point()[6],row().person+"  ·  "+point()[7]],mid-458,y,541,101)
 var stamp="New stamp   ·   XP +%d"%XP if fresh else "Review complete"
 g.card(g.rect(mid-116,14,232,46),g.TEAL,23,2)
 g.txt(stamp,mid,37,17,g.WHITE,1,213)
 g.button(mid+96,y,167,46,"Hear my reply",C+"speak",g.MINT,"sound",16)
 g.button(mid+96,y+55,167,46,"Try again",C+"again",g.PAPER,"",16)
 var done=count(g.s,selected)==3
 g.button(mid+274,y,184,101,"Passport" if done else "Next activity",C+("map" if done else "next"),g.GOLD,"compass",18)
func _badge(g,item,x,y):
 if item.icon not in ["airplane","panda","aquarium","cap","sunrise"]:
  g.pic(item.icon,x,y,35)
  return
 var ui=g.ui
 ui.draw_set_transform(g.origin+Vector2(x,y))
 ui.draw_circle(Vector2.ZERO,18,g.NAVY,true,-1,true)
 ui.draw_circle(Vector2.ZERO,16.5,g.CREAM,true,-1,true)
 ui.draw_circle(Vector2.ZERO,15,Color(item.ink),true,-1,true)
 match item.icon:
  "airplane":
   ui.draw_set_transform(g.origin+Vector2(x,y),.67)
   ui.draw_colored_polygon(PackedVector2Array([Vector2(0,-14),Vector2(2,-12),Vector2(2,-4),Vector2(13,2),Vector2(13,5),Vector2(2,2),Vector2(1,8),Vector2(5,11),Vector2(5,12),Vector2(0,11),Vector2(-5,12),Vector2(-5,11),Vector2(-1,8),Vector2(-2,2),Vector2(-13,5),Vector2(-13,2),Vector2(-2,-4),Vector2(-2,-12)]),g.WHITE)
  "panda":
   var black=Color("19162a")
   for s in [-1,1]:ui.draw_circle(Vector2(s*8,-6),4.5,black,true,-1,true)
   ui.draw_circle(Vector2(0,1),10.5,g.WHITE,true,-1,true)
   ui.draw_circle(Vector2(0,5),1.7,black,true,-1,true)
   for s in [-1,1]:
    ui.draw_circle(Vector2(s*4,-1),3.4,black,true,-1,true)
    ui.draw_circle(Vector2(s*3,-1.7),1.2,g.WHITE,true,-1,true)
  "aquarium":
   ui.draw_colored_polygon(PackedVector2Array([Vector2(1,1),Vector2(11,8),Vector2(11,-6)]),g.GOLD)
   ui.draw_circle(Vector2(-3,1),8.4,g.GOLD,true,-1,true)
   ui.draw_circle(Vector2(-6,0),1.8,g.INK,true,-1,true)
   ui.draw_circle(Vector2(-9,-8),2,g.WHITE,true,-1,true)
   ui.draw_circle(Vector2(-4,-10),1.4,g.WHITE,true,-1,true)
   ui.draw_arc(Vector2(-6,1),6.5,-1.2,1.2,18,g.WHITE,2.3,true)
  "cap":
   ui.draw_rect(Rect2(-7,-2,14,7),g.WHITE)
   ui.draw_circle(Vector2(0,4),5,g.WHITE,true,-1,true)
   ui.draw_colored_polygon(PackedVector2Array([Vector2(-14,-4),Vector2(0,-10),Vector2(14,-4),Vector2(0,2)]),g.GOLD)
   ui.draw_line(Vector2(10,-4),Vector2(10,6),g.GOLD,1.5,true)
   ui.draw_circle(Vector2(10,6),1.8,g.GOLD,true,-1,true)
  "sunrise":
   ui.draw_circle(Vector2.ZERO,7,g.GOLD,true,-1,true)
   for i in 8:
    var dir=Vector2.from_angle(TAU*i/8.)
    ui.draw_line(dir*8.6,dir*12.9,g.WHITE,2.3,true)
 ui.draw_set_transform(Vector2.ZERO)

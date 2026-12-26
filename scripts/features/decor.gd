extends RefCounted

const Plan=preload("res://scripts/features/decor_layout.gd")
const Room=preload("res://scripts/features/decor_room.gd")
const ID="decor"
const PAGE="screen/decor"
const CMD=PAGE+"/"
const MOVES={"left":Vector2i.LEFT,"right":Vector2i.RIGHT,"up":Vector2i.UP,"down":Vector2i.DOWN}
const KEYS={KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",
 KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",
 KEY_Q:"rotate",KEY_E:"rotate",KEY_ENTER:"place",KEY_KP_ENTER:"place",KEY_SPACE:"place",KEY_DELETE:"store"}
var studio
var state={}
var callback=Callable()
var board=Rect2()
var pick=""
var cursor=[]
var drag=-1
var grip=Vector2.ZERO
var start_pixel=Vector2.ZERO
var catalog=0
var plans=false
var pending=""
var lesson=""
var translated=false
var message=""
var expires=0.0

func register(v):
 v.add_screen(ID,paint,close,command)

func start(g,on_close:Callable):
 if not g.sim.housed():
  g.notice("Move in to decorate your room")
  return
 release()
 callback=on_close
 state=Plan.state(g.sim)
 catalog=0
 plans=false
 lesson=""
 message=""
 translated=false
 board=board_area(g)
 studio=Room.new()
 studio.build(g,Vector2i(board.size*1.6),state.theme)
 studio.refresh(state)
 g.display(PAGE)

func board_area(g):
 return Rect2(g.margin,0,g.view.x-2*g.margin-317,g.view.y)

func release():
 callback=Callable()
 if is_instance_valid(studio):studio.surface.queue_free()
 studio=null
 state={}
 drag=-1
 pending=""
 pick=""
 cursor=[]

func close(g):
 if studio==null:return
 var done=callback
 release()
 if done.is_valid():done.call(g)
 else:g.display("site")

func tick(g,_dt):
 if studio==null:return
 if g.page!=PAGE:
  release()
  return
 if not g.sim.housed():
  close(g)
  return
 if board!=board_area(g):
  board=board_area(g)
  studio.surface.size=Vector2i(board.size*1.6)
  studio.frame()

func feedback(g,value):
 message=value
 expires=g.time+2.3

func show(g):
 drag=-1
 g.focus=-1
 g.hitboxes.clear()
 studio.refresh(state,pick,cursor)
 g.ui.queue_redraw()

func commit(g,text):
 g.sim.dirty=true
 g.sim.save()
 clear_preview()
 feedback(g,text)
 show(g)

func clear_preview():
 pick=""
 cursor=[]
 pending=""
 drag=-1

func select(g,id):
 if id not in Plan.FURNITURE:return
 pick=id
 message=""
 pending=""
 catalog=Plan.FURNITURE.keys().find(id)/Plan.PAGE_SIZE
 cursor=state.placed[id].duplicate() if id in state.placed else Plan.locate(state.placed,id)
 plans=false
 show(g)

func set_pos(x,z):
 var dim=Plan.size_for(pick,cursor[2])
 cursor[0]=clampi(x,0,Plan.W-dim.x)
 cursor[1]=clampi(z,0,Plan.H-dim.y)
 studio.refresh(state,pick,cursor)

func place(g):
 if not Plan.clear(state.placed,pick,cursor):
  feedback(g,"Furniture overlaps. Try a different spot.")
  return
 var f=Plan.FURNITURE[pick]
 var purchase=pick not in state.owned
 if purchase:
  if not g.sim.pay(f[2]):
   feedback(g,"Low cash. Previewing is free.")
   return
  state.owned.append(pick)
  g.sim.event("I bought a new piece of furniture.")
 state.placed[pick]=cursor.duplicate()
 g.sim.event("I decorated my room.")
 commit(g,f[0]+(" purchased and placed" if purchase else " placed")+"  ·  Saved")
 if lesson!="" and Plan.matches(state.placed,lesson):complete(g)

func challenge(g):
 lesson=""
 for key in Plan.LESSONS:
  if key not in state.completed:
   lesson=key
   break
 if lesson=="":lesson=Plan.LESSONS.keys()[0]
 translated=false
 message=""
 pending=""
 g.focus=-1

func skip_lesson(g):
 var ids=Plan.LESSONS.keys()
 lesson=ids[(ids.find(lesson)+1)%ids.size()]
 translated=false
 message=""
 g.focus=-1

func complete(g):
 var id=lesson
 var first=id not in state.completed
 if first:
  state.completed.append(id)
  g.s.xp+=5
  g.sim.event("I practiced giving directions at home.")
  g.sim.save()
  g.venues.emit_event(g,"decor_challenge",{"id":id,"first":true},1)
 if state.completed.size()==Plan.LESSONS.size():
  lesson=""
  feedback(g,"All placement challenges complete!")
 else:
  challenge(g)
  feedback(g,"Well done! Right spot."+("   +5 XP" if first else ""))

func help(g):
 var target=Plan.LESSONS[lesson][2]
 var hint=Plan.hint_for(state.placed,lesson)
 if hint.is_empty():
  var other=Plan.LESSONS[lesson][3]
  if other!="" and not state.placed.has(other):feedback(g,"Put the "+Plan.FURNITURE[other][0].to_lower()+" back first.")
  else:feedback(g,"No room. Move the furniture in the way.")
  return
 select(g,target)
 cursor=hint
 feedback(g,"Previewing a valid spot. Confirm to place.")
 show(g)

func command(g,op):
 if studio==null or g.page!=PAGE:return
 if not g.sim.housed():
  close(g)
  return
 var term=op.get_slice(":",1)
 match op:
  "exit":
   close(g)
   return
  "back":
   if pick!="" or pending!="":
    clear_preview()
    show(g)
   elif plans:
    plans=false
    show(g)
   else:close(g)
   return
  "camera":
   studio.side*=-1
   studio.frame()
   return
  "lesson":
   if lesson!="":lesson=""
   else:challenge(g)
   return
  "next":
   if lesson!="":skip_lesson(g)
   return
  "hint":
   if lesson!="":help(g)
   return
  "zh":
   translated=not translated
   return
  "listen":
   if lesson!="":g.say_english(Plan.LESSONS[lesson][0])
   elif pick!="":g.say_english(Plan.FURNITURE[pick][0])
   return
  "word":
   if pick!="":g.say_english(Plan.FURNITURE[pick][0])
   return
  "check":
   if lesson!="":
    if pick!="":feedback(g,"Tap Place to confirm the preview.")
    elif Plan.matches(state.placed,lesson):complete(g)
    else:feedback(g,"Try again. Tap Hint to preview a spot.")
   return
 if op.begins_with("select:"):
  select(g,term)
  return
 if pick!="":
  if op in MOVES:set_pos(cursor[0]+MOVES[op].x,cursor[1]+MOVES[op].y)
  elif op=="rotate":
   var a=Plan.bounds(pick,cursor).get_center()
   cursor[2]=(cursor[2]+1)%4
   var dim=Plan.size_for(pick,cursor[2])
   set_pos(a.x-dim.x/2,a.y-dim.y/2)
  elif op=="place":place(g)
  elif op=="store" and pick in state.placed:
   var title=Plan.FURNITURE[pick][0]
   state.placed.erase(pick)
   commit(g,title+" stored")
  elif op=="cancel":
   clear_preview()
   show(g)
  return
 if op in ["shop","plans","prev","more"]:
  plans=op=="plans"
  pending=""
  if op in ["prev","more"]:catalog=posmod(catalog+(1 if op=="more" else -1),Plan.page_count())
  show(g)
  return
 if not plans:return
 if op.begins_with("theme:") and term in Plan.THEMES:
  state.theme=term
  commit(g,"Changed to "+Plan.THEMES[term])
 elif term in Plan.SLOTS:
  if op.begins_with("save:"):
   if term in state.plans and pending!=op:
    pending=op
    feedback(g,"Tap again to overwrite layout "+term)
    return
   state.plans[term]={"theme":state.theme,"placed":state.placed.duplicate(true)}
   commit(g,"Saved layout "+term)
  elif op.begins_with("load:") and term in state.plans:
   if pending!=op:
    pending=op
    feedback(g,"Tap again to replace layout and colors")
    return
   var plan=state.plans[term]
   state.theme=plan.theme
   state.placed=plan.placed.duplicate(true)
   commit(g,"Applied layout "+term+". Unused furniture stored.")

func _pixel(p):return (p-board.position)*Vector2(studio.surface.size)/board.size
func screen_point(world):return board.position+studio.camera.unproject_position(world)*board.size/Vector2(studio.surface.size)
func _on_pointer(g,i,p,down):
 if not down:
  if drag!=i:return false
  drag=-1
  return true
 if drag!=-1 or not board.has_point(p) or g.get_hit(p)!="" or g.tap_id>=0:return false
 var pix=_pixel(p)
 var point=studio.on_floor(pix)
 var id=studio.pick(pix)
 var stick=id!="" and (pick=="" or pick==id)
 if pick=="" and id!="":select(g,id)
 if pick=="" or not stick and not Rect2(0,0,Plan.W,Plan.H).has_point(point):return false
 var size_xy=Plan.size_for(pick,cursor[2])
 grip=point-Vector2(cursor[0],cursor[1]) if stick else Vector2(size_xy)*.5
 if not stick:set_pos(roundi(point.x-grip.x),roundi(point.y-grip.y))
 start_pixel=p
 drag=i
 return true

func _drag(i,p):
 if drag!=i or pick=="":return false
 if p.distance_to(start_pixel)>4:
  var spot=studio.on_floor(_pixel(p))-grip
  var x=roundi(spot.x)
  var z=roundi(spot.y)
  if cursor[0]!=x or cursor[1]!=z:set_pos(x,z)
 return true

func capture_input(g,e):
 if studio==null or g.page!=PAGE:return false
 if e is InputEventScreenTouch:return _on_pointer(g,e.index,e.position,e.pressed)
 if e is InputEventScreenDrag:return _drag(e.index,e.position)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:return _on_pointer(g,99,e.position,e.pressed)
 if e is InputEventMouseMotion and e.device!=-1:return _drag(99,e.position)
 if e is InputEventKey and e.pressed:
  if e.keycode==KEY_ESCAPE and (pick!="" or plans):
   command(g,"back")
   return true
  if pick!="" and e.keycode in KEYS:
   command(g,KEYS[e.keycode])
   return true
  if pick=="" and not plans and e.keycode>=KEY_1 and e.keycode<=KEY_6:
   var items=Plan.catalog_page(catalog)
   var index=e.keycode-KEY_1
   if index<items.size():select(g,items[index])
   return true
 return false

func icon(g,id,x,y,w):
 var idx=Plan.FURNITURE.keys().find(id)
 g.ui.draw_texture_rect_region(studio.atlas.get_texture(),g.rect(x-w*.5,y-w*.5,w,w),Plan.icon_rect(idx))

func paint(g):
 if studio==null:return
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("a8d9cf"))
 for i in 7:
  g.ui.draw_circle(Vector2(g.view.x*float(i)/6,g.view.y+80),156+42*(i%2),Color("90cbbd"),true,-1,true)
 g.ui.draw_texture_rect(studio.surface.get_texture(),board,false)
 g.origin=Vector2(board.position.x,0)
 var width=board.size.x
 g.button(0,13,89,46,"Back",CMD+"exit",g.PAPER)
 g.card(g.rect(101,13,111,46),g.PAPER,14,2)
 g.pic("cash",122,36,27)
 g.txt("$"+str(g.s.cash),170,35,17,g.INK,1,75)
 g.button(width-279,13,99,46,"View",CMD+"camera",g.PAPER,"",16)
 g.button(width-169,13,169,46,("Placement challenge" if lesson=="" else "Exit challenge")+"  %d / %d"%[state.completed.size(),Plan.LESSONS.size()],CMD+"lesson",g.GOLD if lesson=="" else g.MINT,"",16)
 var y=g.view.y-76
 if message!="" and g.time<expires:
  g.card(g.rect(0,69,width,36),g.NAVY,12,1)
  g.txt(message,width*.5,87,16,g.WHITE,1,width-18)
 if lesson!="":
  var row=Plan.LESSONS[lesson]
  g.card(g.rect(0,y,width,65),g.NAVY,16,2)
  g.button(8,y+10,46,45,"",CMD+"listen",g.GOLD,"sound")
  g.txt(row[0],64,y+19,18,g.WHITE,0,width-312)
  g.txt(row[1] if translated else ("Parent reads, child places furniture" if g.sim.has_child() else "Listen and place the furniture"),64,y+46,15,g.MINT,0,width-312)
  for i in 4:
   var action=["zh","hint","check","next"][i]
   g.button(width-241+i*59,y+10,55,45,["Hints","Hint","Check","New clue"][i],CMD+action,g.GOLD if i==2 else g.PAPER,"",15)
 else:
  var note="Tap furniture to move it or choose new pieces on the right."
  if pick!="":note="Drag or tap the floor  ·  Green fits, red overlaps"
  if plans:note="Each placement saves automatically. Save favorite layouts for later."
  g.card(g.rect(1,y+12,width-2,48),g.NAVY,15,2)
  g.txt(note,width*.5,y+35,16,g.WHITE,1,width-16)
 g.origin=Vector2(board.end.x+14,roundf((g.view.y-476)*.5))
 g.card(g.rect(0,0,303,476),g.CREAM,20,4,g.WHITE,2)
 if pick!="":
  draw_edit(g)
  return
 g.button(12,12,135,44,"Furniture",CMD+"shop",g.TEAL if not plans else g.PAPER)
 g.button(155,12,136,44,"Colors & layouts",CMD+"plans",g.TEAL if plans else g.PAPER,"",16)
 if plans:draw_plans(g)
 else:draw_catalog(g)

func draw_catalog(g):
 var items=Plan.catalog_page(catalog)
 for j in items.size():
  var id=items[j]
  var item=Plan.FURNITURE[id]
  var x=12+j%2*143
  var y=67+j/2*115
  g.button(x,y,135,108,"",CMD+"select:"+id,g.PAPER)
  icon(g,id,x+53,y+36,70)
  var tag="Placing" if id in state.placed else ("Stored" if id in state.owned else "$"+str(item[2]))
  g.card(g.rect(x+81,y+5,49,21),g.MINT if id in state.owned else g.GOLD,7,0)
  g.txt(tag,x+105,y+15,13,g.INK,1,47)
  g.txt(item[0],x+68,y+76,17,g.INK,1,125)
  g.txt(item[1],x+68,y+96,14,g.SLATE,1,122)
 g.button(12,419,89,44,"Previous",CMD+"prev",g.PAPER,"",16)
 g.txt(str(catalog+1)+" / "+str(Plan.page_count()),151,440,18,g.TEAL,1)
 g.button(201,419,90,44,"Next",CMD+"more",g.PAPER,"",16)

func draw_edit(g):
 var f=Plan.FURNITURE[pick]
 var owned=pick in state.owned
 var ok=Plan.clear(state.placed,pick,cursor)
 g.card(g.rect(12,13,279,109),g.PAPER,15,1)
 icon(g,pick,60,66,94)
 g.txt(f[0],115,45,20,g.INK,0,117)
 g.txt(f[1]+"  ·  "+("Owned" if owned else "$"+str(f[2])),115,84,16,g.TEAL,0,162)
 g.button(235,25,47,45,"",CMD+"word",g.MINT,"sound")
 g.txt("Fits here" if ok else "Overlaps",151,143,17,g.TEAL if ok else g.CORAL,1)
 for key in MOVES:
  var d=MOVES[key]
  g.button(108+d.x*90,217+d.y*56,86,49,{"up":"Back","left":"Left","right":"Right","down":"Forward"}[key],CMD+key,g.PAPER,"",16)
 g.button(108,217,86,49,"Rotate",CMD+"rotate",g.GOLD,"",17)
 g.txt("Arrows move   Q rotates   Enter places",151,342,14,g.SLATE,1,278)
 var stored=pick in state.placed
 g.button(12,364,135 if stored else 279,44,"Cancel",CMD+"cancel",g.PAPER,"",17)
 if stored:g.button(155,364,136,44,"Store",CMD+"store",g.PALE,"",17)
 g.button(12,416,279,48,"Place" if owned else "Buy & place  $"+str(f[2]),CMD+"place",g.TEAL if ok else g.CORAL)

func draw_plans(g):
 g.txt("Room colors",16,82,18,g.INK)
 for j in 3:
  var key=Plan.THEMES.keys()[j]
  var x=12+95*j
  g.button(x,102,89,83,"",CMD+"theme:"+key,g.MINT if key==state.theme else g.PAPER)
  for i in 3:g.ui.draw_circle(g.origin+Vector2(x+24+21*i,129),13,Color(Room.PALETTES[key][i+1]),true,-1,true)
  g.txt(Plan.THEMES[key],x+44,159,15,g.INK,1)
 g.txt("My layouts",16,212,18,g.INK)
 for j in 3:
  var s=Plan.SLOTS[j]
  var y=235+j*76
  g.card(g.rect(12,y,279,69),g.PAPER,11,1)
  g.txt("Layout "+s,21,y+19,16,g.INK)
  var exists=s in state.plans
  g.txt(Plan.THEMES[state.plans[s].theme] if exists else "Empty",21,y+45,14,g.SLATE)
  g.button(104,y+11,85,46,"Overwrite" if pending=="save:"+s else "Save",CMD+"save:"+s,g.GOLD,"",15)
  if exists:g.button(196,y+11,86,46,"Apply now" if pending=="load:"+s else "Apply",CMD+"load:"+s,g.TEAL,"",15)

extends RefCounted

const Layout=preload("res://scripts/features/coast_home_layout.gd")
const C="screen/coast/"
const NAMES=["Kitchen","Lounge","Bedroom","More"]
const NAVY=Color("173b41f3")
const MOVES={KEY_A:Vector2i.LEFT,KEY_D:Vector2i.RIGHT,KEY_W:Vector2i.UP,KEY_S:Vector2i.DOWN,
 KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
var items={}
var pages=[]
var trial=false
var big=false
var tab=0
var pick=""
var cursor=[]
var drag_id=-1
var offset=Vector2.ZERO
var message=""
var expires=0.
var preview_nav=Layout.Nav.new([])
var problem=""

func load_home(g,h):
 pages=h.stage.furniture.pages
 trial=not g.sim.housed()
 big=not trial and Layout.enlarged(g.s)
 items=Layout.DEFAULT.duplicate(true) if trial else Layout.read(g.s)
 tab=0
 reset(h)
 h.nav.configure(Layout.blocks(items),big)
 h.stage.redecorate(g.s,trial)

func reset(h):
 pick=""
 problem=""
 cursor=[]
 drag_id=-1
 message=""
 h.stage.furniture.display_items(items)

func area(g):return Rect2(g.margin,65,g.view.x-2*g.margin-317,g.view.y-139)

func open(g,h):
 h.cancel(g)
 reset(h)
 h.stage.layout_camera(g,area(g))
 h.show(g,"furnish")

func select(h,id):
 pick=id
 for i in pages.size():
  if id in pages[i]:tab=i
 cursor=items[id].duplicate() if id in items else Layout.locate(items,id,0,big)
 _preview(h)

func _preview(h):
 problem=""
 if not Layout.clear(items,pick,cursor,big):problem="No space here"
 elif pick!="rug":
  var proposed=items.duplicate()
  proposed[pick]=cursor
  if not Layout.passable(proposed,preview_nav,big):problem="Path blocked"
 message=""
 h.stage.furniture.display_items(items,pick,cursor)

func move(h,pos,rotated=false):
 var dim=Layout.size_for(pick,cursor[2])
 var point=pos.clamp(Vector2i.ZERO,Layout.floor_box(big).size-dim)
 if not rotated and point==Vector2i(cursor[0],cursor[1]):return
 cursor[0]=point.x
 cursor[1]=point.y
 _preview(h)

func aim(h,point):
 var pos=(point-Layout.ORIGIN)/Layout.CELL-Vector2(Layout.size_for(pick,cursor[2]))*.5
 move(h,Vector2i(pos.round()))

func command(g,h,op):
 if op.begins_with("tab:"):
  var page=op.get_slice(":",1)
  if page in ["0","1","2","3"]:
   tab=int(page)
   reset(h)
 elif op.begins_with("piece:"):
  var id=op.get_slice(":",1)
  if id in pages[tab]:select(h,id)
 elif op=="finish":
  reset(h)
  h.cancel(g)
 elif pick!="":
  match op:
   "listen":g.speak(Layout.english(pick))
   "turn":
    var anchor=Layout.rect(pick,cursor).get_center()
    cursor[2]=(int(cursor[2])+1)%4
    move(h,anchor-Layout.size_for(pick,cursor[2])/2,true)
   "cancel":reset(h)
   "put","store":
    var result=Layout.apply(g.sim,items,pick,[] if op=="store" else cursor,trial)
    if result=="":
     var label=Layout.english(pick)
     reset(h)
     h.nav.configure(Layout.blocks(items),big)
     var pos=h.stage.spots[0]
     if not h.nav.allowed(pos) or h.nav.route(pos,Layout.ENTRY).is_empty():h.stage.spots[0]=Layout.ENTRY
     result=label+(" stored" if op=="store" else " placed")+("  ·  Preview" if trial else ("  ·  Saved" if g.sim.saved else ""))
    message=result
    expires=g.time+2.2
 g.focus=-1
 g.hitboxes.clear()
 g.ui.queue_redraw()

func key(g,h,code):
 if pick=="":return false
 if code in MOVES:move(h,Vector2i(cursor[0],cursor[1])+MOVES[code])
 elif code in [KEY_Q,KEY_E,KEY_R]:command(g,h,"turn")
 elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:command(g,h,"put")
 elif code==KEY_DELETE:command(g,h,"store")
 else:return false
 return true

func press(g,h,id,p,down):
 if down and g.tap_id<0 and drag_id<0 and area(g).has_point(p):
  var scene=h.stage
  var point=scene.ground(g,p)
  if point==null:return
  var hit=scene.furniture.pick_item(scene.cam,p*Vector2(scene.viewport.size)/g.view)
  if pick=="":
   if hit=="":return
   select(h,hit)
  drag_id=id
  offset=Layout.center(pick,cursor)-point if hit==pick else Vector2.ZERO
  if hit!=pick:aim(h,point)
  return
 if not down and drag_id==id:
  drag(g,h,id,p)
  drag_id=-1
  return
 if drag_id<0:g.handle_press(id,p,down)

func drag(g,h,id,p):
 if drag_id!=id or pick=="" or not area(g).has_point(p):return
 var point=h.stage.ground(g,p)
 if point!=null:aim(h,point+offset)

func _pixel(g,stage,cell):
 var pos=Layout.ORIGIN+Vector2(cell)*Layout.CELL
 return stage.screen(g,Vector3(pos.x,.016,pos.y))

func _overlay(g,h,ok):
 var end=Layout.floor_box(big).size
 for x in range(0,end.x+1,2):
  g.ui.draw_line(_pixel(g,h.stage,Vector2i(x,0)),_pixel(g,h.stage,Vector2i(x,end.y)),Color("fffbe544"),1.)
 for z in range(0,end.y+1,2):
  g.ui.draw_line(_pixel(g,h.stage,Vector2i(0,z)),_pixel(g,h.stage,Vector2i(end.x,z)),Color("fffbe544"),1.)
 var box=Layout.rect(pick,cursor)
 var a=_pixel(g,h.stage,box.position)
 var b=_pixel(g,h.stage,box.end)
 var color=Color("6df6b6") if ok else Color("ff6043")
 var border=Rect2(a,b-a)
 g.ui.draw_rect(border,Color(color,.14))
 g.ui.draw_rect(border,color,false,3.)
 for corner in [a,b,Vector2(a.x,b.y),Vector2(b.x,a.y)]:g.ui.draw_circle(corner,4.,color,true,-1,true)

func draw(g,h):
 var board=area(g)
 var ok=problem==""
 if pick!="":_overlay(g,h,ok)
 var w=board.size.x
 g.origin=Vector2(board.position.x,12)
 g.card(g.rect(0,0,w,44),NAVY,18,1)
 g.txt("Showroom  ·  Preview only" if trial else "My home  ·  Decorate",17,22,17,g.WHITE,0,w-257)
 g.txt("Cash  $%d"%g.s.cash,w-121,22,16,g.GOLD,2,118)
 g.button(w-104,0,104,44,"Done",C+"finish",g.MINT,"",16)
 var row_y=g.view.y-70
 g.card(g.rect(0,row_y,w,48),NAVY,15,1)
 if pick!="":
  var cost=0 if trial else Layout.price(g.s,pick)
  var action="Buy  $%d"%cost if cost>0 else ("Preview" if trial else "Place")
  var bw=minf(103.,(w-176.)/4.5)
  var left=w-bw*4.5
  g.button(3,row_y+2,45,44,"",C+"listen",g.GOLD,"sound")
  g.txt(Layout.english(pick),58,row_y+14,17,g.WHITE,0,left-65)
  g.txt("Ready to place" if ok else problem,58,row_y+34,14,g.MINT if ok else Color("ffba94"),0,left-65)
  g.button(left,row_y,bw-5,48,"Rotate",C+"turn",g.MINT,"",16)
  if pick in items:g.button(left+bw,row_y,bw-5,48,"Store",C+"store",g.PAPER,"",16)
  else:g.txt("Not placed",left+bw*1.5,row_y+24,15,g.MINT,1,bw-8)
  g.button(left+bw*2,row_y,bw-5,48,"Cancel",C+"cancel",g.PAPER,"",16)
  g.button(left+bw*3,row_y,bw*1.5,48,action,C+"put",g.GOLD if ok else Color("edc3ab"),"",17)
 else:g.txt("Choose an item on the right or drag one in the room.",w*.5,row_y+24,17,g.WHITE,1,w-24)
 if message!="" and g.time<expires:
  g.card(g.rect(w*.5-170,row_y-49,340,42),NAVY,16,2)
  g.txt(message,w*.5,row_y-28,16,g.GOLD,1,324)
 _catalog(g,h.stage.furniture)

func _catalog(g,models):
 var height=g.view.y-24
 g.origin=Vector2(g.view.x-g.margin-305,12)
 g.card(g.rect(0,0,305,height),Color("fff8e9fc"),20,3)
 g.txt("Furniture",15,25,20,g.INK)
 g.txt("%d placed"%items.size(),289,25,14,g.TEAL,2,140)
 var start=10
 for n in NAMES.size():
  var width=[72,70,83,48][n]
  g.button(start,49,width,42,NAMES[n],C+"tab:"+str(n),g.TEAL if n==tab else g.PALE,"",14)
  start+=width+4
 var step=(height-139.)/3.
 for i in pages[tab].size():
  var id=pages[tab][i]
  var x=11+(i%3)*96
  var y=100+floori(i/3.)*step
  var card=g.rect(x,y,91,step-5)
  var side=minf(78.,step-35)
  g.card(card,g.MINT if id==pick else Color("f1e5cf"),12,0)
  var size=Vector2.ONE*side
  g.ui.draw_texture_rect_region(models.atlas.get_texture(),Rect2(g.origin+Vector2(x+45.5,y+3)-Vector2(side*.5,0),size),models.symbols[id])
  var price=Layout.price(g.s,id)
  if id in items:g.txt("✓",x+79,y+14,16,g.TEAL,1,19)
  elif price>0 and not trial:
   g.card(g.rect(x+48,y,43,20),g.GOLD,8,0)
   g.txt("$%d"%price,x+69,y+10,13,g.INK,1,40)
  var name=Layout.english(id)
  if " " in name and g.FONT.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>86:
   var split=name.rfind(" ")
   g.txt(name.left(split),x+45,y+step-29,14,g.INK,1,86)
   g.txt(name.substr(split+1),x+45,y+step-14,14,g.INK,1,86)
  else:g.txt(name,x+45,y+step-20,15,g.INK,1,86)
  g.hit(card,C+"piece:"+id)
 g.txt("Select an item to hear its name." if pick=="" else "Tap the speaker to listen.",152,height-20,15,g.SLATE,1,282)

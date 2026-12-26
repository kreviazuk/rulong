extends RefCounted
# Only instantiate the visible shelf. The 3D layer is rendered once per page.
const PAGE="screen/keepsakes"
const CMD=PAGE+"/"
const SIZE=12
var viewport
var selected=""
var index=0
var labeler:Callable

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport=null
func open(g,book,key):
 selected=key if book.routes.has(key) else book.read(g).get("last","")
 if not book.routes.has(selected):selected=book.routes.keys().front()
 index=book.routes.keys().find(selected)/SIZE
 build(g,book)

func route(book,key):
 var pair=book.routes[key]
 return book.stories[pair[0]].routes[pair[1]]
func items(book):return book.routes.keys().slice(index*SIZE,(index+1)*SIZE)

func build(g,book):
 release()
 viewport=SubViewport.new()
 viewport.size=Vector2i(928,696)
 viewport.transparent_bg=true
 viewport.own_world_3d=true
 viewport.msaa_3d=Viewport.MSAA_2X
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.add_child(viewport)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-47,-29,0)
 light.light_energy=.83
 viewport.add_child(light)
 var env=WorldEnvironment.new()
 env.environment=Environment.new()
 env.environment.background_mode=Environment.BG_COLOR
 env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.environment.ambient_light_color=Color("fff7ed")
 env.environment.ambient_light_energy=1.
 viewport.add_child(env)
 var lens=Camera3D.new()
 lens.projection=Camera3D.PROJECTION_ORTHOGONAL
 lens.size=3.
 lens.position=Vector3(0,0,6)
 viewport.add_child(lens)
 lens.current=true
 var keys=items(book)
 for i in keys.size():
  var key=keys[i]
  if book.saved(g,key).is_empty():continue
  var pivot=Node3D.new()
  viewport.add_child(pivot)
  pivot.position=Vector3(i%4-1.5,.96-i/4,0)
  pivot.rotation_degrees=Vector3(15,-23,0)
  var item=g.model(route(book,key).items[0],pivot)
  var bounds=AABB()
  for part in item.find_children("*","MeshInstance3D",true,false):
   var box=(item.global_transform.affine_inverse()*part.global_transform)*part.get_aabb()
   bounds=box if bounds.size==Vector3.ZERO else bounds.merge(box)
  if bounds.size==Vector3.ZERO:continue
  var ext=(pivot.transform*bounds).size
  var factor=.68/maxf(ext.y,ext.x)
  item.scale=Vector3.ONE*factor
  item.position=-bounds.get_center()*factor

func command(g,book,op):
 var pages=ceili(book.routes.size()/float(SIZE))
 if op in ["prev","next"]:
  index=posmod(index+(1 if op=="next" else -1),pages)
  selected=items(book).front()
  build(g,book)
 elif op.begins_with("slot:"):
  var key=op.trim_prefix("slot:")
  if key in items(book):selected=key
 elif op=="chapter":return book.routes[selected]
 elif not book.saved(g,selected).is_empty():
  var r=route(book,selected)
  match op:
   "review":return book.routes[selected]
   "listen":g.speak(r.ask[0])
   "mine":g.speak(" ".join(r.say))
   "item":g.speak(labeler.call(r.items[0])[0])
 return []

func draw(g,book):
 var total=book.routes.size()
 var pages=ceili(total/float(SIZE))
 var keys=items(book)
 var count=book.count(g)
 var learned=0
 for k in book.routes:
  if book.saved(g,k).get("clean")==true:learned+=1
 g.panel(904,466,"My keepsakes     %d / %d"%[count,total],"keyring")
 g.txt("Built %d sentences solo"%learned,811,34,17,g.TEAL,2)
 g.card(g.rect(18,70,484,371),Color("87452f"),18,4,Color("b66c42"),4)
 for i in SIZE:
  var x=30+i%4*115
  var y=82+i/4*115
  var key=keys[i] if i<keys.size() else ""
  var data=book.saved(g,key)
  var active=selected==key
  var unlocked=not data.is_empty()
  var color=Color("ffe6ab") if active else (Color("f6cd96") if unlocked else Color("ac6846"))
  g.card(g.rect(x+1,y+1,111,108),color,10,0,g.GOLD if active else Color("8b4d36"),3 if active else 1)
  g.card(g.rect(x+2,y+110,112,5),Color("f6b973"),2,1)
  if key=="":continue
  if unlocked:
   g.card(g.rect(x+28,y+89,58,6),Color("bc774964"),3,0)
   if data.get("clean")==true:
    g.ui.draw_circle(g.origin+Vector2(x+96,y+16),10,g.TEAL)
    g.txt("✓",x+96,y+16,15,g.WHITE,1)
  else:
   g.ui.draw_circle(g.origin+Vector2(x+56,y+51),23,Color("f6bd72") if active else Color("905036"))
   g.txt("?",x+56,y+51,26,g.CREAM,1)
   g.txt("%02d"%(i+1+index*SIZE),x+56,y+88,14,g.INK if active else Color("ffe2ae"),1)
  g.hit(g.rect(x+1,y+1,111,108),CMD+"slot:"+key)
 if is_instance_valid(viewport):g.ui.draw_texture_rect(viewport.get_texture(),g.rect(29,79,460,345),false)
 if pages>1:
  g.button(468,12,90,44,"Previous",CMD+"prev",g.PAPER,"",16)
  g.button(566,12,90,44,"Next",CMD+"next",g.PAPER,"",16)
 var pair=book.routes[selected]
 var chapter=book.stories[pair[0]]
 var r=route(book,selected)
 var saved=book.saved(g,selected)
 g.card(g.rect(518,71,366,370),g.PAPER,18,2)
 g.txt(chapter.title,538,100,22,g.INK,0,230)
 var n=chapter.routes.keys().find(pair[1])+1
 g.txt("Ending  "+str(n),864,100,16,g.TEAL,2)
 if saved.is_empty():
  g.txt("Not collected yet",701,174,21,g.TEAL,1)
  g.txt("Start with this phrase",701,211,16,g.SLATE,1)
  g.txt(r.choice[0],701,250,18,g.INK,1,328)
  g.txt(r.choice[1],701,282,16,g.SLATE,1,329)
  g.txt("Finish this route to display the item here.",701,332,16,g.TEAL,1,326)
  g.button(536,366,330,56,"See story",CMD+"chapter",g.GOLD,"stories",18)
  return
 var title=labeler.call(r.items[0])
 g.txt(title[0]+"   ·   "+title[1],538,142,18,g.TEAL,0,252)
 g.button(820,119,46,46,"",CMD+"item",g.MINT,"sound")
 g.txt("Day %d    ·    %s    ·    Recalled %d times"%[int(saved.day),g.Life.ZH[g.Life.KEY.find(r.end)],int(saved.get("reviews",0))],538,181,15,g.SLATE,0,328)
 g.card(g.rect(534,199,334,122),g.NAVY,13,0)
 g.txt(g.Life.PEOPLE[int(r.to)].to_upper(),549,222,14,g.GOLD)
 g.txt(r.ask[0],549,253,17,g.WHITE,0,302)
 g.txt(" ".join(r.say),549,292,17,g.MINT,0,302)
 g.button(535,329,162,43,"Question",CMD+"listen",g.MINT,"sound",16)
 g.button(704,329,165,43,"Answer",CMD+"mine",g.MINT,"sound",16)
 g.button(535,381,334,48,"Practice replies",CMD+"review",g.GOLD,"chat",17)

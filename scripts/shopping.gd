extends "res://scripts/scenes.gd"

var product_view
var open_again=""
var guide_return=""
var last_spoken=""
var child_options=[]
var child_miss=-1

# A single transparent, one-frame render of the actual products supplies the shelf cards.
func load_products():
 if product_view!=null:return
 product_view=SubViewport.new()
 product_view.size=Vector2i(864,432)
 product_view.own_world_3d=true
 product_view.transparent_bg=true
 product_view.render_target_update_mode=SubViewport.UPDATE_ONCE
 product_view.msaa_3d=Viewport.MSAA_2X
 add_child(product_view)
 var env_node=WorldEnvironment.new()
 var studio=Environment.new()
 studio.background_mode=Environment.BG_COLOR
 studio.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 studio.ambient_light_color=Color.WHITE
 studio.ambient_light_energy=.73
 env_node.environment=studio
 product_view.add_child(env_node)
 var light=DirectionalLight3D.new()
 light.rotation_degrees=Vector3(-51,-34,0)
 light.light_energy=.48
 product_view.add_child(light)
 var camera=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=3
 camera.position=Vector3(0,0,5)
 product_view.add_child(camera)
 camera.current=true
 for i in HH.GOODS.size():
  var key=HH.GOODS.keys()[i]
  var pivot=Node3D.new()
  product_view.add_child(pivot)
  pivot.position=Vector3(i%6-2.5,1-i/6,0)
  pivot.rotation_degrees=Vector3(22,-23,0)
  var item=goods(key,pivot,Vector3.ZERO,1.)
  var part=item.find_children("*","MeshInstance3D",true,false)[0]
  var box=part.get_aabb()
  var factor=.82/maxf(.42,maxf(box.size.x+.30*box.size.z,box.size.y+.27*box.size.z))
  item.scale=Vector3.ONE*factor
  item.position=-box.get_center()*factor
func icon_product(key,x,y,w):
 load_products()
 var idx=HH.GOODS.keys().find(key)
 ui.draw_texture_rect_region(product_view.get_texture(),rect(x-w*.5,y-w*.5,w,w),Rect2((idx%6)*144,(idx/6)*144,144,144))
func shopping_back():
 match page:
  "explore":open("site")
  "stock":open(pantry_return)
  "shelf","helper","missing","share","reply","basket","till":open("explore")
  "task_end","meal_end":open("site")
  "paid":open("explore")
  "record":open(open_again)
  "guide":open(guide_return)
func shopping_action(op,i):
 var inv=sim.tasks
 match op:
  "mission":begin_scene()
  "head":travel_scene(i)
  "spot":approach(i)
  "labels":
   if page=="explore":
    spot_labels=not spot_labels
    if not spot_labels:cue=-1
  "hear":say_english(instructions()[0])
  "translate":
   prompt_cn=not prompt_cn
   response_until=0.
  "clue":
   cue=highlight()
   var item=pointers[cue]
   respond_line(item[0]+"   ·   "+item[1])
  "ask":open("helper")
  "logbook":
   open_again=page
   open("record")
  "guide":
   guide_return="phone" if page=="phone" else ""
   open("guide")
  "child_voice":say_english(inv.menu()[7])
  "hear_help":say_english(helper_reply)
  "listen_line":say_english(last_spoken)
  "guide_me":
   cue=highlight()
   open("explore")
   approach(cue)
  "take":
   if page!="shelf" or room!=2 or i<0 or i>=HH.AISLES[aisle][2].size():return
   var item=HH.AISLES[aisle][2][i]
   if item in s.food or item in s.cart:
    say_english(HH.GOODS[item][0])
    notice("Already in your bag or cart")
    return
   if s.cart.size()>=6:
    notice("Cart full. Check out or put something back.")
    return
   holding=item
   transfer_from=MARKET_POINTS[aisle]
   transfer_time=.36
   hero.aim=.89 if pos.x<0 else -.89
   cue=-1
   response_until=0.
   refresh_goods()
   open("explore")
  "food_sound":say_english(HH.GOODS[HH.AISLES[aisle][2][i]][0])
  "putback","additem":
   if holding=="" or room!=2:return
   var key=holding
   holding=""
   if op=="additem":
    if inv.take(key):
     sim.save()
     respond_line("In the cart: "+HH.GOODS[key][0]+"    ·    $"+str(inv.total()))
     hero.aim=1.25 if pos.x<0 else -1.25
   else:open("shelf")
   refresh_goods()
  "basket":open("basket")
  "stock":
   pantry_return=page
   open("stock")
  "remove_cart":
   if i<0 or i>=s.cart.size():return
   var id=s.cart[i]
   s.cart.remove_at(i)
   Life.Market.refill(s,id)
   sim.save()
   refresh_goods()
  "return_food":
   if room!=2 or i<0 or i>=s.food.size():return
   var item=s.food[i]
   if inv.return_item(sim,item):notice("Refunded $"+str(HH.GOODS[item][2]))
   else:notice("Opened ingredients can't be returned")
  "checkout":
   if holding!="":
    notice("Deal with the item in hand first")
    return
   open("explore")
   approach(4)
  "pay_cash","pay_card":
   if page!="till" or room!=2:return
   var closed=StoreHours.closed(self,room)
   if closed!="":
    notice(closed)
    return
   receipt=inv.total()
   var bought=s.cart.duplicate()
   if inv.checkout(sim,op=="pay_card"):
    venues.emit_event(self,"checkout",{"items":bought,"amount":receipt,"card":op=="pay_card"})
    refresh_goods()
    cue=-1
    open("paid")
   else:notice("Low bank balance" if op=="pay_card" else "Low cash. Return unwanted items first.")
  "answer_kid":
   if s.prep!=5 or page!="share":return
   if child_options[i]!=0:
    child_miss=i
    return
   if inv.cook_step(sim,5):
    if s.get("compact",true):cue=-1
    refresh_goods()
    open("reply")
  "repeat_job":
   spot_labels=false
   last_used=-1
   response_until=0.
   previous_step=""
   cue=-1
   open("explore")
  "resume":open("explore")
  _:return false
 return true
func draw_task_page():
 match page:
  "explore":draw_exploration()
  "shelf":draw_shelf()
  "helper","missing","paid":draw_help()
  "basket","till":draw_cart()
  "stock":draw_stock()
  "share","reply":draw_share()
  "task_end","meal_end":draw_win()
  "record":draw_record()
  "guide":draw_guide()

func draw_shelf():
 var aisle_data=HH.AISLES[aisle]
 var items=aisle_data[2]
 panel(904,401,aisle_data[0],"cash")
 button(651,13,176,46,"Cart   $"+str(sim.tasks.total()),"basket",MINT)
 txt("Ruby" if sim.has_child() else "Alex",25,92,17,TEAL)
 txt(instructions()[0],88,92,19,INK,0,726)
 button(834,70,46,42,"","hear",GOLD,"sound")
 var step=864./items.size()
 for j in items.size():
  var key=items[j]
  var data=HH.GOODS[key]
  var owned=key in s.food or key in s.cart
  var x=20+step*j+4
  var w=step-8
  var c=x+w*.5
  card(rect(x,126,w,213),MINT if owned else PAPER,14,3)
  hit(rect(x,126,w,213),"take:"+str(j))
  txt("$"+str(data[2]),x+11,147,18,TEAL)
  button(x+w-43,132,36,34,"","food_sound:"+str(j),CREAM,"sound")
  icon_product(key,c,200,100)
  txt(data[0],c,259,19,INK,1,w-7)
  txt(data[3] if s.cn else "",c,284,15,SLATE,1,w-10)
  card(rect(x+6,299,w-12,34),TEAL if owned else GOLD,10,0)
  txt(("Owned" if key in s.food else "In cart") if owned else "Pick up",c,315,16,CREAM if owned else INK,1,w-12)
 txt("Tap to pick up. Tap a speaker to listen. One of each item.",452,370,16,SLATE,1)
func draw_stock():
 panel(842,428,"Groceries   ·   "+str(s.food.size())+" / 18","house")
 var shopping=room==2 and pantry_return=="explore"
 var note="Tap purchased items at the store for a full cash refund" if not shopping else "Tap a purchase for a full cash refund"
 txt(note,807,90,16,SLATE,2,399)
 txt("Preparing    "+sim.tasks.menu()[1],28,90,18,TEAL,0,361)
 for i in 18:
  var x=23+(i%6)*134
  var y=119+(i/6)*87
  card(rect(x,y,125,79),PAPER if i<s.food.size() else PALE,10,1)
  if i>=s.food.size():continue
  var item=s.food[i]
  icon_product(item,x+36,y+37,60)
  txt(HH.GOODS[item][0],x+91,y+26,15,INK,1,66)
  txt(("Refund $" +str(HH.GOODS[item][2])) if shopping and sim.tasks.can_return(item) else "$"+str(HH.GOODS[item][2]),x+92,y+53,15,TEAL,1,61)
  if shopping:hit(rect(x,y,125,79),"return_food:"+str(i))
 txt("Cash   $"+str(s.cash)+"       Bank   $"+str(s.bank),421,400,17,TEAL,1)
func draw_cart():
 var pay=page=="till"
 var inv=sim.tasks
 var miss=inv.missing(true)
 panel(810,460,"Kai   ·   Checkout" if pay else "My cart   ·   "+str(s.cart.size())+" / 6","cash")
 txt("Cash  $"+str(s.cash)+"    Bank  $"+str(s.bank),725,35,16,TEAL,2,350)
 var total=inv.total()
 var closed=StoreHours.closed(self,2)
 last_spoken="Your total is $"+str(total)+". Cash or card?" if pay else "Let's check our shopping list."
 if closed!="":last_spoken="We're closed. You can pay when we reopen."
 elif total==0:last_spoken="Your cart is empty."
 elif not miss.is_empty():last_spoken="Did you forget "+inv.need_text(miss)+"?"
 card(rect(21,75,767,68),PAPER,12,1)
 txt(last_spoken,37,96,20,INK,0,669)
 txt(closed if closed!="" else ("Missing "+", ".join(miss.map(func(key):return HH.GOODS[key][1])) if not miss.is_empty() else "List complete. Pay to move items to your bag.") if s.cn else "Tap an item to put it back.",37,126,15,SLATE,0,677)
 button(721,86,52,45,"","listen_line",MINT,"sound")
 for i in 6:
  var x=22+(i%3)*258
  var y=158+(i/3)*80
  card(rect(x,y,250,72),PAPER if i<s.cart.size() else PALE,13,1)
  if i>=s.cart.size():continue
  var key=s.cart[i]
  var data=HH.GOODS[key]
  icon_product(key,x+37,y+36,66)
  txt(data[0],x+76,y+22,17,INK,0,118)
  txt("$"+str(data[2]),x+76,y+50,16,TEAL)
  button(x+183,y+12,59,48,"Put back","remove_cart:"+str(i),CREAM,"",14)
 txt("Total   $"+str(total),25,347,22,INK)
 if closed=="":txt("Buy some now. Missing items stay on your list." if miss.size() else "One of each item",785,346,15,SLATE,2,563)
 button(22,384,237,54,"Keep shopping","resume",PAPER)
 if total:
  if closed!="":txt("Your cart is saved. Check out when the store reopens.",526,411,17,TEAL,1,503)
  elif pay:
   button(270,384,249,54,"Pay cash","pay_cash",GOLD)
   button(530,384,256,54,"Pay by card","pay_card",TEAL)
  else:button(270,384,516,54,"Checkout","checkout",TEAL)
 else:button(270,384,516,54,"Cook at home" if inv.missing().is_empty() else "Ask for directions","head:1" if inv.missing().is_empty() else "ask",TEAL)
func draw_help():
 var paid=page=="paid"
 var home=room==1
 var inv=sim.tasks
 var need=inv.missing(not home)
 var found=need.is_empty()
 var ready=inv.missing().is_empty()
 panel(744,355,("Paid   $"+str(receipt)) if paid else (("Ruby   ·   Shared kitchen" if sim.has_child() else "Shared kitchen") if home else "Kai   ·   Find items"),"chat")
 card(rect(21,78,702,168),PAPER,16,2)
 var msg=""
 var cn=""
 if home:
  msg=("We're missing " if sim.has_child() else "I'm missing ")+inv.need_text(need)+"."
  cn="Missing "+", ".join(need.map(func(k):return HH.GOODS[k][1]))+". Restock at the store."
 elif ready:
  msg="You've got everything. Enjoy your meal!"
  cn="All set! Cook in the shared kitchen at Bayview Apartments."
 elif found:
  msg="It's all in your cart. Come to the checkout."
  cn="Everything is in your cart. Come check out."
 else:
  var item=need[0]
  var area=HH.AISLES[inv.aisle_for(item)]
  msg="Look for "+HH.GOODS[item][3]+" in "+area[0]+"."
  cn="Go to "+area[1]+" for "+HH.GOODS[item][1]+"."
 if not paid and not home and not found:
  last_spoken="Excuse me, where can I find "+HH.GOODS[need[0]][3]+"?"
 else:last_spoken=msg
 txt(last_spoken if last_spoken!=msg else ("Ruby's list" if sim.has_child() else "My list")+"    /    "+inv.menu()[0],38,111,19,TEAL,0,574)
 if last_spoken!=msg:button(649,88,51,44,"","listen_line",MINT,"sound")
 txt(msg,38,162,22,INK,0,591)
 txt(cn if s.cn else "Check the signs in the room.",38,211,17,SLATE,0,633)
 button(649,139,51,44,"","hear_help",GOLD,"sound")
 helper_reply=msg
 button(22,271,270,59,"Keep shopping" if not home else "Stay in kitchen","resume",PAPER)
 var go="head:2" if home else ("head:1" if ready else "guide_me")
 button(305,271,416,59,"Fresh Market" if home else ("Shared kitchen" if ready else ("Checkout" if found else "Show me")),go,TEAL,"map")
var helper_reply=""
func prepare_share():
 child_miss=-1
 child_options=[0,1,2]
 child_options.shuffle()
func draw_share():
 var dish=sim.tasks.menu()
 var reply=page=="reply"
 panel(730,394,"Dinner   ·   Ruby","chat")
 card(rect(22,76,686,88),PAPER,12)
 txt(dish[7],38,102,22,INK,0,592)
 if s.cn:txt(dish[8],38,139,16,SLATE)
 button(641,92,51,51,"","child_voice",MINT,"sound")
 if reply:
  txt(dish[9],34,213,23,TEAL,0,567)
  button(641,189,51,51,"","listen_line",GOLD,"sound")
  last_spoken=dish[9]
  txt("Say it again with your child.",34,268,17,SLATE)
  button(22,311,686,59,"Wash dishes","resume",TEAL)
 else:
  var options_kid=[dish[9],HH.MENUS[(s.dishes+2)%7][9],HH.MENUS[(s.dishes+4)%7][9]]
  for j in 3:
   button(22,181+j*60,686,51,options_kid[child_options[j]],"answer_kid:"+str(j),Color("ffd3c0") if child_miss==j else PAPER,"",19)
  var intentions=["Give your child toast","Ask for two forks","Mention the apples","Check for fish bones","Let the porridge cool","Share the toast","Get another glass"]
  txt(("Try again   ·   " if child_miss!=-1 else "You mean   ·   ")+intentions[s.dishes%7],365,373,15,TEAL,1)
func draw_win():
 var home=page=="meal_end"
 panel(678,335,win,"house" if home else "cash")
 card(rect(24,79,630,142),PAPER,14,2)
 txt(win_en,46,115,22,INK,0,509)
 last_spoken=win_en
 button(583,94,54,47,"","listen_line",MINT,"sound")
 txt(win_detail,46,170,18,TEAL,0,579)
 button(24,252,277,57,"Lobby","site",PAPER)
 button(313,252,341,57,"Shop for next meal" if home else "Next task","head:2" if home else "repeat_job",TEAL)
func draw_record():
 panel(812,444,"Town tasks   ·   "+str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs()),"book")
 for j in 15:
  var n=[0,3,4,5,6,7,8,9,10,11,12,13,14,2,1][j]
  var x=24+j%3*258
  var y=78+j/3*67
  var title=Life.ZH[n]
  var subtitle=""
  if venues.kind(n)!="errand":subtitle=sim.tasks.menu()[1]+"  ·  "+("Cook" if n==1 else "Shop")
  else:
   title+="    "+str(sim.tasks.cleared(n))+" / "+str(sim.tasks.count_for(n))
   subtitle=sim.tasks.job(n).title
  button(x,y,247,59,"","head:"+str(n),GOLD if j>=13 else (MINT if sim.tasks.cleared(n)>=sim.tasks.count_for(n) else PAPER))
  txt(title,x+123,y+17,17,INK,1)
  txt(subtitle,x+123,y+42,15,TEAL,1)
func draw_guide():
 panel(756,387,("Ruby's list" if sim.has_child() else "Ingredients")+"    ·    "+sim.tasks.menu()[1],"chat")
 var need=sim.tasks.missing()
 var go=need.is_empty()
 card(rect(24,79,708,192),PAPER,12,2)
 if sim.has_child():last_spoken="Let's cook together!" if go else "Could you pick up "+sim.tasks.need_text(need)+"?"
 else:last_spoken="I'm ready to cook!" if go else "I need "+sim.tasks.need_text(need)+"."
 txt(last_spoken,44,108,20,INK,0,601)
 button(664,88,50,44,"","listen_line",GOLD,"sound")
 for j in 3:
  var key=sim.tasks.menu()[2][j]
  var x=138+j*235
  icon_product(key,x,181,92)
  txt(HH.GOODS[key][0]+("  ✓" if key not in need else ""),x,244,18,TEAL,1,192)
 txt("Buy from the shelves, then cook with Ruby at Bayview Apartments. No lease needed." if sim.has_child() else "Buy groceries, then use the shared kitchen at Bayview Apartments. No lease needed.",378,296,16,SLATE,1,700)
 button(23,323,311,47,"All town tasks","logbook",MINT)
 button(347,323,385,47,"Shared kitchen" if go else "Fresh Market","head:1" if go else "head:2",TEAL,"map")

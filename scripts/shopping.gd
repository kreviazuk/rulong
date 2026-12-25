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
    notice("食材袋或购物车里已经有了")
    return
   if s.cart.size()>=6:
    notice("购物车满了，先结账或放回一件商品")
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
   if inv.return_item(sim,item):notice("已退回现金  $"+str(HH.GOODS[item][2]))
   else:notice("已经取出的食材不能退货")
  "checkout":
   if holding!="":
    notice("先处理手里的商品")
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
   else:notice("卡里余额不足" if op=="pay_card" else "现金不足，可以先退掉不需要的商品")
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
 panel(904,401,aisle_data[0]+("   ·   "+aisle_data[1] if s.cn else ""),"cash")
 button(651,13,176,46,"购物车   $"+str(sim.tasks.total()),"basket",MINT)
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
  txt(data[1] if s.cn else "",c,284,15,SLATE,1,w-10)
  card(rect(x+6,299,w-12,34),TEAL if owned else GOLD,10,0)
  txt(("已购买" if key in s.food else "已放入") if owned else "拿起来",c,315,16,CREAM if owned else INK,1,w-12)
 txt("点商品拿起来，点喇叭听读音    ·    每种最多放一件",452,370,16,SLATE,1)
func draw_stock():
 panel(842,428,"食材袋   ·   "+str(s.food.size())+" / 18","house")
 var shopping=room==2 and pantry_return=="explore"
 var note="在超市点已购商品可按原价退回现金" if not shopping else "点一件已购商品，按原价退回现金"
 txt(note,807,90,16,SLATE,2,399)
 txt("正在准备    "+sim.tasks.menu()[1],28,90,18,TEAL,0,361)
 for i in 18:
  var x=23+(i%6)*134
  var y=119+(i/6)*87
  card(rect(x,y,125,79),PAPER if i<s.food.size() else PALE,10,1)
  if i>=s.food.size():continue
  var item=s.food[i]
  icon_product(item,x+36,y+37,60)
  txt(HH.GOODS[item][0],x+91,y+26,15,INK,1,66)
  txt(("退 $" +str(HH.GOODS[item][2])) if shopping and sim.tasks.can_return(item) else HH.GOODS[item][1],x+92,y+53,15,TEAL,1,61)
  if shopping:hit(rect(x,y,125,79),"return_food:"+str(i))
 txt("现金   $"+str(s.cash)+"       银行   $"+str(s.bank),421,400,17,TEAL,1)
func draw_cart():
 var pay=page=="till"
 var inv=sim.tasks
 var miss=inv.missing(true)
 panel(810,460,"Kai   ·   收银台" if pay else "我的购物车   ·   "+str(s.cart.size())+" / 6","cash")
 txt("现金  $"+str(s.cash)+"    银行  $"+str(s.bank),725,35,16,TEAL,2,350)
 var total=inv.total()
 var closed=StoreHours.closed(self,2)
 last_spoken="Your total is $"+str(total)+". Cash or card?" if pay else "Let's check our shopping list."
 if closed!="":last_spoken="We're closed. You can pay when we reopen."
 elif total==0:last_spoken="Your cart is empty."
 elif not miss.is_empty():last_spoken="Did you forget "+inv.need_text(miss)+"?"
 card(rect(21,75,767,68),PAPER,12,1)
 txt(last_spoken,37,96,20,INK,0,669)
 txt(closed if closed!="" else ("还缺"+"、".join(miss.map(func(key):return HH.GOODS[key][1])) if not miss.is_empty() else "清单已齐，确认付款后食材才会放进食材袋") if s.cn else "Tap an item to put it back.",37,126,15,SLATE,0,677)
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
  button(x+183,y+12,59,48,"放回","remove_cart:"+str(i),CREAM,"",14)
 txt("Total   $"+str(total),25,347,22,INK)
 if closed=="":txt("可以先买一部分，没买齐的食材会保留在清单上。" if miss.size() else "本次购买每种商品一份",785,346,15,SLATE,2,563)
 button(22,384,237,54,"继续逛逛","resume",PAPER)
 if total:
  if closed!="":txt("商品会留在购物车里，开门后再来结账。",526,411,17,TEAL,1,503)
  elif pay:
   button(270,384,249,54,"Cash  ·  付现金","pay_cash",GOLD)
   button(530,384,256,54,"Card  ·  用存款","pay_card",TEAL)
  else:button(270,384,516,54,"到收银台结账","checkout",TEAL)
 else:button(270,384,516,54,"回家做饭" if inv.missing().is_empty() else "问店员去哪儿找","head:1" if inv.missing().is_empty() else "ask",TEAL)
func draw_help():
 var paid=page=="paid"
 var home=room==1
 var inv=sim.tasks
 var need=inv.missing(not home)
 var found=need.is_empty()
 var ready=inv.missing().is_empty()
 panel(744,355,("已付款   $"+str(receipt)) if paid else (("Ruby   ·   共享厨房" if sim.has_child() else "共享厨房") if home else "Kai   ·   找商品"),"chat")
 card(rect(21,78,702,168),PAPER,16,2)
 var msg=""
 var cn=""
 if home:
  msg=("We're missing " if sim.has_child() else "I'm missing ")+inv.need_text(need)+"."
  cn="还缺"+"、".join(need.map(func(k):return HH.GOODS[k][1]))+"。去超市补齐吧。"
 elif ready:
  msg="You've got everything. Enjoy your meal!"
  cn="清单已经买齐，可以去海景公寓的共享厨房做饭了。"
 elif found:
  msg="It's all in your cart. Come to the checkout."
  cn="都在购物车里了，来收银台结账吧。"
 else:
  var item=need[0]
  var area=HH.AISLES[inv.aisle_for(item)]
  msg="Look for "+HH.GOODS[item][3]+" in "+area[0]+"."
  cn="去"+area[1]+"区找"+HH.GOODS[item][1]+"。"
 if not paid and not home and not found:
  last_spoken="Excuse me, where can I find "+HH.GOODS[need[0]][3]+"?"
 else:last_spoken=msg
 txt(last_spoken if last_spoken!=msg else ("Ruby's list" if sim.has_child() else "My list")+"    /    "+inv.menu()[0],38,111,19,TEAL,0,574)
 if last_spoken!=msg:button(649,88,51,44,"","listen_line",MINT,"sound")
 txt(msg,38,162,22,INK,0,591)
 txt(cn if s.cn else "Check the signs in the room.",38,211,17,SLATE,0,633)
 button(649,139,51,44,"","hear_help",GOLD,"sound")
 helper_reply=msg
 button(22,271,270,59,"继续逛逛" if not home else "留在厨房","resume",PAPER)
 var go="head:2" if home else ("head:1" if ready else "guide_me")
 button(305,271,416,59,"去生鲜超市" if home else ("去共享厨房" if ready else ("去结账" if found else "请带我过去")),go,TEAL,"map")
var helper_reply=""
func prepare_share():
 child_miss=-1
 child_options=[0,1,2]
 child_options.shuffle()
func draw_share():
 var dish=sim.tasks.menu()
 var reply=page=="reply"
 panel(730,394,"一起吃饭   ·   Ruby","chat")
 card(rect(22,76,686,88),PAPER,12)
 txt(dish[7],38,102,22,INK,0,592)
 if s.cn:txt(dish[8],38,139,16,SLATE)
 button(641,92,51,51,"","child_voice",MINT,"sound")
 if reply:
  txt(dish[9],34,213,23,TEAL,0,567)
  button(641,189,51,51,"","listen_line",GOLD,"sound")
  last_spoken=dish[9]
  txt("和孩子一起把这段话再说一遍。",34,268,17,SLATE)
  button(22,311,686,59,"去洗碗","resume",TEAL)
 else:
  var options_kid=[dish[9],HH.MENUS[(s.dishes+2)%7][9],HH.MENUS[(s.dishes+4)%7][9]]
  for j in 3:
   button(22,181+j*60,686,51,options_kid[child_options[j]],"answer_kid:"+str(j),Color("ffd3c0") if child_miss==j else PAPER,"",19)
  var intentions=["给孩子一片吐司","请孩子拿两把叉子","告诉孩子还有苹果","帮孩子检查鱼刺","等粥凉一会儿","把吐司分成两半","再拿一个杯子"]
  txt(("再试一次   ·   " if child_miss!=-1 else "你想说   ·   ")+intentions[s.dishes%7],365,373,15,TEAL,1)
func draw_win():
 var home=page=="meal_end"
 panel(678,335,win,"house" if home else "cash")
 card(rect(24,79,630,142),PAPER,14,2)
 txt(win_en,46,115,22,INK,0,509)
 last_spoken=win_en
 button(583,94,54,47,"","listen_line",MINT,"sound")
 txt(win_detail,46,170,18,TEAL,0,579)
 button(24,252,277,57,"返回大厅","site",PAPER)
 button(313,252,341,57,"采购下一餐" if home else "下一个任务","head:2" if home else "repeat_job",TEAL)
func draw_record():
 panel(812,444,"小镇任务   ·   "+str(sim.tasks.completed())+" / "+str(sim.tasks.total_jobs()),"book")
 for j in 15:
  var n=[0,3,4,5,6,7,8,9,10,11,12,13,14,2,1][j]
  var x=24+j%3*258
  var y=78+j/3*67
  var title=Life.ZH[n]
  var subtitle=""
  if venues.kind(n)!="errand":subtitle=sim.tasks.menu()[1]+"  ·  "+("做饭" if n==1 else "采购")
  else:
   title+="    "+str(sim.tasks.cleared(n))+" / "+str(sim.tasks.count_for(n))
   subtitle=sim.tasks.job(n).title
  button(x,y,247,59,"","head:"+str(n),GOLD if j>=13 else (MINT if sim.tasks.cleared(n)>=sim.tasks.count_for(n) else PAPER))
  txt(title,x+123,y+17,17,INK,1)
  txt(subtitle,x+123,y+42,15,TEAL,1)
func draw_guide():
 panel(756,387,("Ruby 的购物清单" if sim.has_child() else "食材清单")+"    ·    "+sim.tasks.menu()[1],"chat")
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
 txt("点货架选购，再去海景公寓和 Ruby 一起做饭。无需提前租房。" if sim.has_child() else "从超市货架选购食材，再去海景公寓的共享厨房做饭。无需提前租房。",378,296,16,SLATE,1,700)
 button(23,323,311,47,"查看全镇任务","logbook",MINT)
 button(347,323,385,47,"去共享厨房" if go else "去生鲜超市","head:1" if go else "head:2",TEAL,"map")

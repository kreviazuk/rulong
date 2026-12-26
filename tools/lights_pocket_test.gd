extends "res://tools/lights_visits_test.gd"

# A drawing stub and a walkable target stub cover button dispatch without a
# 3D renderer. The live hall and camera are covered by the coast integration.
const Phone=preload("res://scripts/features/lights/phone.gd")
const Metro=preload("res://scripts/features/lights/metro.gd")
const Vital=preload("res://scripts/features/lights/vitality.gd")
const Context=preload("res://scripts/features/world_context.gd")
const Guide=preload("res://scripts/features/coast_guide.gd")

class Canvas extends NullCanvas:
 func draw_texture_rect(_texture,_rect,_tile):pass

class HallStub:
 var viewport={"render_target_update_mode":SubViewport.UPDATE_ALWAYS}
 var target=Vector2.ZERO
 var point=Vector2.ZERO
 func walk_to(i):target=Vector2((i-2)*3.46,1.58)
 func step(_time,_dt):point=target
 func release():pass

func open(sim,id="phone"):
 h=Desk.new()
 h.ui=Canvas.new()
 h.open(sim,id,Phone if id=="phone" else Metro)
 h.action=func(kind,id):jump.append([kind,id])
 if id=="metro":
  h.game.room=HallStub.new()
  h.game.room.walk_to(2)
  h.step(.04)
 else:paint()

func paint():
 h.game.draw(h)
 for item in h.game.hot:
  if not check(Rect2(0,0,1000,450).encloses(item[0]),"touch bounds "+str(item[1])):return

func press(op,v=null,twice=false):
 paint()
 for item in h.game.hot:
  if item[1]!=op or item[2]!=v:continue
  var p=item[0].get_center()
  for n in (2 if twice else 1):
   h.event("down",p)
   h.event("up",p)
  return true
 check(false,"missing "+str([op,v]))
 return false

func reload(sim,id="phone"):
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"full save "+id)
 sim.s=copy
 open(sim,id)

func messages():
 var sim=fresh()
 check(Phone.incoming(sim.s)==1 and Phone.recall(sim.s,1)=="","default contact")
 open(sim)
 var ids=[]
 for p in 4:
  check(h.game.page==p,"message page")
  for i in 5:
   var index=p*5+i
   if index>=19:break
   var id=Phone.Walk.IDS[index]
   press("who",id)
   check(h.game.who==id and not id in ids,"select contact")
   ids.append(id)
   var t=h.game.topic(h)
   var before=sim.s.duplicate(true)
   press("reply",0,true)
   check(h.game.tip and sim.s==before and Phone.recall(sim.s,id)=="","grammar correction without penalty")
   check(h.game.back(h) and not h.game.tip,"dismiss tip")
   press("reply",1,true)
   check(sim.s.time==before.time+5 and sim.greet(id)==1 and h.data.chat[str(id)]==[1,t],"one reply per person")
   check(Phone.recall(sim.s,id)==Phone.ANSWER[t],"same-day recall")
   check(Context.answer(h,id-1,"Do you remember my message?").get("pair",[""])[0]==Phone.ANSWER[t],"conversation memory")
   before=sim.s.duplicate(true)
   h.game.act(h,"reply",1)
   check(sim.s==before,"no repeated friendship")
   press("guide",Phone.PLACE[t])
   check(jump.back()==["guide",Phone.PLACE[t]],"walk to topic")
  press("page",1)
 check(ids.size()==19 and h.game.page==0,"page wrap")
 press("page",-1)
 check(h.game.page==3,"previous page wraps")
 press("tab",1)
 var t=sim.s.time
 press("post",2,true)
 h.game.act(h,"post",1)
 check(h.data.post==1 and h.data.topic==2 and sim.s.time==t+5,"daily post")
 press("guide",Phone.PLACE[2])
 press("news")
 check(jump.back()==["city_page","gazette"],"newspaper link")
 reload(sim)
 check(h.data.chat.size()==19 and h.data.topic==2,"reload messages")
 sim.sleep_at(3)
 reload(sim)
 check(h.game.who==ids[1],"daily rotation")
 for id in ids:
  var topic=h.data.chat[str(id)][1]
  var later=Phone.LATER[int(topic)]
  check(Phone.recall(sim.s,id)==later,"next-day follow-up")
  check(Context.answer(h,id-1,"How did my suggestion go?").get("pair",[""])[0]==later,"follow-up in person")
 press("reply",1)
 check(sim.greet(ids[1])==2,"reply next day")
 press("tab",1)
 press("post",0)
 check(h.data.post==2,"new post next day")
 sim.s.time=1436
 press("tab",0)
 press("who",ids[0])
 t=sim.s.time
 press("reply",1)
 check(sim.s.time==t and h.data.chat[str(ids[0])][0]==1,"no late reply")
 reload(sim)

func deliveries():
 var sim=fresh()
 open(sim)
 for i in 3:
  press("tab",2)
  var item=Phone.GOODS[i]
  var count=sim.s[item[1]]
  var cash=sim.s.cash
  var t=sim.s.time
  press("buy",i,true)
  h.game.act(h,"buy",(i+1)%3)
  check(h.data.order==[i,int(sim.s.day),ceili(t)+30] and sim.s.cash==cash-item[2] and sim.s.time==t+1,"paid once")
  sim.advance(28)
  h.game.act(h,"claim",null)
  check(sim.s[item[1]]==count and not h.game.arrived(h),"too early")
  reload(sim)
  sim.advance(1)
  check(h.game.arrived(h),"delivery due")
  press("tab",2)
  press("claim",null,true)
  h.game.act(h,"claim",null)
  check(sim.s[item[1]]==count+1 and h.data.order.is_empty(),"collect once")
  reload(sim)
 sim.s.time=1430.5
 var flowers=sim.s.flowers
 press("tab",2)
 press("buy",2)
 check(h.data.order[2]==1461 and not h.game.arrived(h),"fractional time near midnight")
 sim.sleep_at(3)
 reload(sim)
 check(h.game.arrived(h),"overnight delivery")
 press("tab",2)
 press("claim")
 check(sim.s.flowers==flowers+1,"collect overnight")
 sim.s.cash=0
 var before=sim.s.duplicate(true)
 press("buy",0)
 check(sim.s==before,"insufficient funds")
 sim.s.cash=70
 sim.s.time=1439
 before=sim.s.duplicate(true)
 press("buy",1)
 check(sim.s==before,"after cutoff")
 sim.s.time=550
 sim.source="blocked"
 before=sim.s.duplicate(true)
 press("buy",2)
 check(sim.s==before,"do not charge damaged save")

func photo_row(s):
 var pic=Image.create(32,18,false,Image.FORMAT_RGB8)
 pic.fill(Color("c1d7ee"))
 var jpg=Marshalls.raw_to_base64(pic.save_jpg_to_buffer())
 return [int(s.day),int(s.time),Phone.Daily.age(s),Phone.Daily.name_of(s),"Maple Park",jpg]

func photos_and_validity():
 var sim=fresh()
 open(sim)
 check(Phone.valid({},sim.s),"legacy phone")
 press("tab",3)
 press("photo")
 check(h.data.album.is_empty(),"no live camera in headless mode")
 var row=photo_row(sim.s)
 for i in Phone.CAP:
  var copy=row.duplicate()
  copy[1]-=i
  h.data.album.append(copy)
 reload(sim)
 press("tab",3)
 press("flip",-1)
 check(h.game.select==9,"newer wraps")
 press("flip",1)
 check(h.game.select==0,"older wraps")
 var before=h.data.album.duplicate(true)
 press("photo",null,true)
 check(h.game.remember and h.data.album==before,"confirm at capacity")
 check(h.game.back(h) and not h.game.remember and h.data.album==before,"cancel replacement")
 var d=h.data.duplicate(true)
 d.album.append(row)
 check(not Phone.valid(d,sim.s),"photo cap")
 var bad_fields=[[0,2,1.5,null],[1440,-1,[],2.1],[17,101,{},true],[null,"n".repeat(25)],[null,"x".repeat(49)],[null,"/9j/","x".repeat(65540),row[5].left(row[5].length()-4)]]
 for k in 6:
  for val in bad_fields[k]:
   d=h.data.duplicate(true)
   d.album[0][k]=val
   check(not Phone.valid(d,sim.s),"bad photo field "+str(k))
 d=h.data.duplicate(true)
 d.album[0].pop_back()
 check(not Phone.valid(d,sim.s),"short photo")
 for malformed in [null,false,[],{"chat":{}},{"album":null}]:
  check(not Phone.valid(malformed,sim.s),"not a phone record")
 for key in ["chat","topic","post","album","order"]:
  d=h.data.duplicate(true)
  d.erase(key)
  check(not Phone.valid(d,sim.s),"missing "+key)
 for invalid_chat in [{"0":[1,0]},{"01":[1,1]},{"16":[1,1]},{"1":[1,4]},{"20":[1]},{"3":[2,0]},{"4":[]},{"1":null}]:
  d=h.data.duplicate(true)
  d.chat=invalid_chat
  check(not Phone.valid(d,sim.s),"bad message")
 for order in [[1],[3,1,40],[0,1,29],[0,2,700],[0,1,1470],["2",1,80],[-1,1,100],null,{}]:
  d=h.data.duplicate(true)
  d.order=order
  check(not Phone.valid(d,sim.s),"bad order")
 for key in ["post","topic"]:
  for val in [null,{},-1,1.5,4]:
   d=h.data.duplicate(true)
   d[key]=val
   check(not Phone.valid(d,sim.s),"bad post or topic")

func enter_shop(index):
 var m=h.game
 h.event("down",Vector2(100+index*200,138))
 h.event("up",Vector2.ZERO)
 h.step(.03)
 check(m.selected==index and m.available(),"shop approach")
 m.act(h,"enter",null)

func market():
 var sim=fresh()
 open(sim,"metro")
 check(Metro.valid({},sim.s),"legacy metro")
 for i in [0,1,4]:
  enter_shop(i)
  check(jump.back()==["city_page",Metro.SHOPS[i]],"market link")
 enter_shop(3)
 check(h.game.mode=="bakery" and h.game.room.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"entered cafe")
 for i in 3:
  var before=sim.s.duplicate(true)
  press("buy",i,true)
  check(sim.s.cash==before.cash-[6,10,14][i] and sim.s.time==before.time+5,"single café charge")
  check(sim.s.bread==before.bread+int(i!=1) and sim.s.coffee==before.coffee+int(i!=0),"correct basket")
 var cash=sim.s.cash
 sim.s.cash=3
 var saved=sim.s.duplicate(true)
 press("buy",0)
 check(saved==sim.s,"cafe budget")
 sim.s.cash=cash
 press("return")
 check(h.game.mode=="hall" and h.game.room.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"resume hall")
 enter_shop(2)
 check(h.game.mode=="line","station")
 for i in Metro.STOPS.size():
  var site=Metro.STOPS[i]
  check(Guide.NAMES[site]==["Café","Market","Park","Station","Arcade","Beach","Bay Airport"][i],"actual coast destination")
  if i==1:
   cash=sim.s.cash
   press("pass",null,true)
   h.game.act(h,"pass",null)
   check(h.data.pass==sim.s.day and sim.s.cash==cash-10,"day pass charged once")
  press("stop",i)
  var t=sim.s.time
  cash=sim.s.cash
  press("ride",null,true)
  h.game.act(h,"ride",null)
  check(sim.s.cash==cash-(4 if not i else 0) and sim.s.time==t+12,"single fare or pass")
  check(h.data.rides==i+1 and h.data.last==i,"ride history")
  check(h.game.back(h) and h.game.mode=="train","cannot skip train")
  for n in 20:h.step(.05)
  check(h.game.mode=="train","in transit")
  paint()
  for n in 32:h.step(.05)
  check(h.game.mode=="platform","arrived at platform")
  press("exit",null,true)
  check(jump.back()==["metro_exit",site],"exit destination")
  press("return")
  enter_shop(2)
 reload(sim,"metro")
 check(h.data.last==6 and h.data.rides==7,"ticket reload")
 var d=h.data.duplicate(true)
 for k in ["pass","rides","last"]:
  for val in [null,false,-4,1.5,1000000,{}]:
   var bad=d.duplicate(true)
   bad[k]=val
   check(not Metro.valid(bad,sim.s),"bad metro field "+k)
 d.last=-1
 check(not Metro.valid(d,sim.s),"missing station after a ride")
 d.rides=0
 d.last=0
 check(not Metro.valid(d,sim.s),"impossible last station")
 sim.sleep_at(3)
 reload(sim,"metro")
 enter_shop(2)
 cash=sim.s.cash
 press("ride")
 check(sim.s.cash==cash-4,"expired day pass")
 reload(sim,"metro")
 enter_shop(2)
 sim.s.cash=0
 saved=sim.s.duplicate(true)
 press("pass")
 press("ride")
 check(saved==sim.s and h.game.mode=="line","blocked by cost")
 sim.s.cash=60
 sim.s.time=1432
 saved=sim.s.duplicate(true)
 press("ride")
 check(saved==sim.s and h.game.mode=="line","too late for train")

func household():
 var sim=fresh()
 sim.Daily.state(sim)
 sim.s.day+=120
 open(sim)
 press("reply",1)
 press("tab",1)
 press("post",2)
 press("tab",2)
 press("buy",1)
 h.data.album.append(photo_row(sim.s))
 var album=JSON.parse_string(JSON.stringify(h.data.album))
 var order=h.data.order.duplicate()
 var owner=sim.Daily.name_of(sim.s)
 check(Vital.trigger(sim,"sick") and Vital.illness(sim.s)>0,"sickness")
 open(sim,"metro")
 enter_shop(2)
 press("pass")
 press("stop",3)
 press("ride")
 var ticket=JSON.parse_string(JSON.stringify(h.data))
 check(Vital.illness(sim.s)>0 and Phone.read(sim.s).order==order,"transit keeps order and illness")
 var medical=Desk.new()
 medical.open(sim,"vitality",Vital)
 var old_cash=sim.s.cash
 medical.game.activity(medical,5)
 check(sim.s.cash==old_cash-Vital.COST[5] and not Vital.illness(sim.s),"clinic compatibility")
 sim.advance(5)
 reload(sim)
 order=JSON.parse_string(JSON.stringify(order))
 check(h.game.arrived(h) and h.data.order==order,"paid parcel after appointment")
 check(Legacy.inherit_home(sim),"handover with delivery in progress")
 reload(sim)
 check(h.data.chat.is_empty() and h.data.post==0 and h.data.topic==0,"private conversations reset")
 check(h.data.order==order and h.data.album==album and h.data.album[0][3]==owner and owner!=sim.Daily.name_of(sim.s),"heir keeps photos and parcel")
 var coffee=sim.s.coffee
 press("tab",2)
 press("claim",null,true)
 check(sim.s.coffee==coffee+1,"heir collects once")
 reload(sim,"metro")
 check(h.data==ticket,"ticket retained")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 messages()
 deliveries()
 photos_and_validity()
 market()
 household()
 print("Pocket Phone and Metro Market: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

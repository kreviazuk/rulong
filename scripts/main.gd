extends "res://scripts/shopping.gd"

var experiences=preload("res://scripts/features/bay35/experiences.gd").new()
var workshop=preload("res://scripts/features/bay34/workshop.gd").new()
var quest=preload("res://scripts/features/bay34/quest.gd").new()
var testing=false
const Position=preload("res://scripts/features/coast_position.gd")
const Recovery=preload("res://scripts/features/save_recovery.gd")
var slots
var elapsed=0.0
var held={}
var joystick_id=-1
var tap_id=-1
var pressed_at=Vector2.ZERO
var last_at=Vector2.ZERO
var pressed_on=""
var pinch_id=-1
var pinch_last=Vector2.ZERO
var dragged=false
var last_weather=0
var returned_from=""

func _ready():
 var flags=OS.get_cmdline_user_args()
 testing="--smoke" in flags or "--tour" in flags
 language.start("" if testing else language.PREFS)
 get_tree().auto_accept_quit=false
 get_tree().quit_on_go_back=false
 # In-editor previews can run beside the regular Mac game without sharing saves.
 var slot="user://maple-coast-v1.json" if OS.has_feature("editor") and not OS.has_feature("coast") else Life.PATH
 # Only the isolated legacy test harness still needs the original street.
 var coast=not testing or "--coast" in flags or OS.has_feature("coast")
 # Smoke tests inject either a temporary pair of slots or an in-memory game.
 if coast and not testing:slots=preload("res://scripts/features/life_slots.gd").new(slot)
 if slots!=null:sim=slots.open_life()
 elif not testing or sim==null:sim=Life.new(not testing,slot)
 s=sim.s
 desired_zoom=quiet.zoom(s)
 distance=desired_zoom
 Extensions.configure(venues,sim,coast)
 if coast and venues.pastimes!=null:venues.pastimes.install_sports(self)
 view=get_viewport().get_visible_rect().size
 build_town()
 setup_ui()
 if sim.source=="blocked":
  # Do not draw a default household behind the recovery screen.
  cam.clear_current(false)
  venues.install(Recovery.new())
  display(Recovery.PAGE)
 else:
  venues.people.sync(self)
  if venues.coast!=null:
   workshop.attach(self)
   if sim.local and sim.is_solo():Position.prepare(self,venues.coast)
   venues.coast.open(self)
   venues.social33=preload("res://scripts/features/bay33/social.gd").new()
   venues.social33.attach(self,venues.coast)
   quest.attach(self)
   experiences.attach(self)
   if sim.local and sim.is_solo():sim.saving.connect(_remember_position)
  if sim.fallback:notice("Progress restored from backup")
 if "--tour" in flags:showcase.call_deferred()
 if "--smoke" in flags:print("Maple Bay ready ",Life.KEY.size()," sites, ",sim.talks.size()," decks")
func _remember_position():
 if venues!=null and venues.coast!=null:Position.remember(self,venues.coast)

func _exit_tree():
 experiences.release(self)
 workshop.release(self)
 quest.release(self)
 if venues!=null and venues.coast!=null:venues.coast.outings.release()
 if venues!=null and venues.lights!=null:venues.lights.outings.release()
 if venues!=null and venues.social33!=null:venues.social33.release()
func _notification(what):
 if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
  if sim!=null:
   experiences.suspend(what)
   workshop.suspend(what)
   quest.suspend(what)
   if venues!=null and venues.social33!=null:venues.social33.suspend(what)
   if venues!=null and venues.learning!=null:venues.learning.cafe_voice.lost_focus(venues.learning)
   if venues!=null and venues.festival!=null:venues.festival.suspend()
   if venues!=null and venues.coast!=null:venues.coast.suspend(self,what)
   if venues!=null and venues.lights!=null:venues.lights.suspend(what)
   clear_inputs()
   sim.save()
 elif what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_WM_WINDOW_FOCUS_IN]:
  if venues!=null and venues.coast!=null:venues.coast.resume(what)
  if venues!=null and venues.lights!=null:venues.lights.resume(what)
  if venues!=null and venues.social33!=null:venues.social33.resume(what)
  experiences.resume(what)
  workshop.resume(what)
  quest.resume(what)
 elif what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
 elif what==NOTIFICATION_WM_CLOSE_REQUEST:
  if sim!=null:sim.save()
  get_tree().quit()
func clear_inputs():
 if venues!=null and venues.pool!=null:venues.pool.drag=-1
 held.clear()
 joystick_id=-1
 tap_id=-1
 pinch_id=-1
 finger_axis=Vector2.ZERO
func display(next):
 # Empty pages still allow free movement indoors. Outdoors always belongs
 # to Coast, including generic close/save and callbacks from other features.
 if next=="" and room<0 and venues.coast!=null:
  if page==Recovery.PAGE:return
  if not venues.coast.active:
   venues.coast.open(self)
   return
  next=venues.coast.PAGE
 if next.begins_with("screen/") and venues.screen_for(next).is_empty():return
 if (page in PAGES or page.begins_with("screen/")) and next not in PAGES and not next.begins_with("screen/"):end_scene()
 if page=="" and next!="" and next!="screen/coast":auto_scene=-1
 scene_target=-1
 if next=="share":prepare_share()
 if next in ["shelf","guide","stock","basket","till"]:load_products()
 clear_inputs()
 stop_walk()
 if venues.coast!=null and next==venues.coast.PAGE and venues.coast.guide.enter_on_arrival:
  auto_id=venues.coast.guide.destination
 scenic=false
 site_expanded=false
 hello_until=0.
 page=next
 focus=-1
 expires=0.
 hitboxes.clear()
 ui.queue_redraw()
func back():
 if experiences.back(self) or workshop.back(self) or quest.back(self):return
 if venues.social33!=null and venues.social33.back(self,venues.coast):return
 if scenic:
  toggle_scenic()
  return
 if cafe_free() or market_free() or visit_free():
  activate("phone")
  return
 if page=="site" and site_expanded:
  activate("site_more")
  return
 var custom=venues.screen_for(page)
 if not custom.is_empty():
  custom.close.call(self)
  return
 if page in PAGES:
  shopping_back()
  return
 match page:
  "":display("settings")
  "talk":
   if sequence=="review":open_book(book_mode,true)
   else:display(talk_origin)
  "shift","sleep","result","exhibit":display("site" if room>=0 else "")
  "map":display(map_return)
  "diary","bag","settings","friends":display(returned_from if returned_from in ["phone","site"] else "")
  "book":display(review_origin)
  _:display("")
func speak(value):
 if testing:return
 if venues.try_speech(self,value):return
 var voices=DisplayServer.tts_get_voices_for_language("en")
 if voices.is_empty():
  notice("Enable an English voice on this device first.")
  return
 DisplayServer.tts_speak(value,voices[0],80,1,.9,0,true)
func navigate(id):
 if id<0 or id>=Life.KEY.size():return
 if auto_scene!=id:auto_scene=-1
 if room==id:
  display("site")
  return
 if room>=0:leave_room()
 if venues.coast!=null:
  venues.coast.navigate(self,id)
  return
 display("")
 if nearest()==id and pos.distance_to(doorstep(id))<2.8:
  enter(id)
 else:
  walk_to(doorstep(id),id)
  if path.is_empty():
   auto_scene=-1
   notice("The way is blocked.")
func transact(i):
 var closed=StoreHours.closed(self,room)
 if closed!="":
  notice(closed)
  return
 var cost=[12,5,12,180,8,16][i]
 if i==3 and s.bike:return
 if not sim.pay(cost):
  notice("Need cash? Try a shift at the café.")
  return
 var info=["Two meal kits bought. Cook after renting a home.","Bread bought. Eat it from your bag.","You bought three loaves.","Bike bought. Ride it outside.","You can give these flowers to someone in another shop.","Dinner restored your energy."][i]
 match i:
  0:
   s.meals+=2
   sim.event("I picked up groceries at the market.")
  1:s.bread+=1
  2:s.bread+=3
  3:
   s.bike=true
   sim.event("I bought my first bike in Maple Bay.")
  4:s.flowers+=1
  5:
   sim.advance(28,-45)
   Life.Daily.benefit(sim,{"hunger":60,"fun":8})
   sim.event("I had dinner at Sunset Diner.")
 sim.advance(6)
 reward_toast(info)
# Lease events have the same venue whether signed in person or through the phone.
func sign_lease():
 var prior=sim.housed()
 var message=sim.rent()
 if not prior and sim.housed():venues.emit_event(self,"lease_signed",{"through":s.rent},Life.KEY.find("home"))
 return message
func activity(op,i):
 match op:
  "intro":
   if page=="site":hello_until=time+4.
   say_english(greeting()[0])
  "apply":begin_exchange("hire")
  "work":begin_shift()
  "mix":
   if not check_result:mix[i/2]=i%2
  "order":say_english(order_en)
  "serve":serve()
  "hint":hint=not hint
  "talk","family","duo":
   var place=site if op=="talk" else 15
   begin_exchange("practice",place,int(s.count.get(str(place),0))%sim.talks[place].size(),"site",-1,op=="duo")
  "answer":respond(i)
  "listen":say_english(exchange[3 if parent_mode else 0])
  "repeat":say_english(exchange[3])
  "hide":
   if not answer_ok:hidden=not hidden
  "next":next_row()
  "bargain":begin_exchange("haggle")
  "rent":reward_toast(sign_lease())
  "sleep":display("sleep")
  "restnight":
   var result=sim.sleep_at(site)
   if result:
    venues.emit_event(self,"day_started",{"day":s.day})
    diary_id=s.diary.size()-1
    returned_from="site"
    display("diary")
    notice("Good morning! Day "+str(s.day)+" begins.")
    lighting()
  "cook":
   if s.meals<=0:
    notice("You need a meal kit here. Use groceries in the shared kitchen.")
    return
   s.meals-=1
   sim.advance(45,-40)
   Life.Daily.benefit(sim,{"hunger":54},"cooking")
   sim.event("I made a meal in my new kitchen.")
   reward_toast("Dinner is ready. +40 energy")
  "eat":
   if s.bread<=0:notice("No bread in your bag")
   elif Life.Daily.full(sim):notice("You're full of energy. Save it for later.")
   else:
    s.bread-=1
    sim.advance(4,-15)
    Life.Daily.benefit(sim,{"hunger":32})
    sim.save()
    notice("Bread  +15 energy")
  "rest":
   if site==5 and Life.Daily.Body.illness(s):
    sim.advance(45,-25)
    Life.Daily.Body.recover(sim,3)
    Life.Daily.Body.stress(s,-15)
    reward_toast("Feeling better after a visit to the clinic.")
    return
   if s.energy>=100:notice("You're well rested.");return
   sim.advance(45,-20 if site==3 else -25)
   reward_toast("A 45-minute break did the trick.")
  "buy":transact(i)
  "deposit":
   if not sim.pay(50):notice("Not enough cash");return
   s.bank+=50
   sim.event("I put some money into my savings account.")
   sim.save()
   notice("Deposited $50")
  "withdraw":
   if s.bank<50:notice("You have less than $50 in savings.");return
   s.cash+=50
   s.bank-=50
   sim.save()
   notice("Withdrew $50")
  "gift":
   if s.flowers<=0:return
   s.flowers-=1
   sim.reward(site+1,8)
   sim.event("I gave a friend some flowers.")
   reward_toast("Flowers for "+Life.PEOPLE[site+1]+"  +8 friendship")
  "accept":
   if s.route>=0:return
   if s.posts>=3:notice("All parcels delivered today");return
   s.route=[9,6,7,4,11,8,10,5,0,13,14,3][(s.day*3+s.posts-3)%12]
   reward_toast("Please take this parcel to "+Life.EN[s.route]+".")
  "deliver":
   if s.route!=site:return
   s.route=-1
   s.cash+=20
   s.pay+=20
   s.posts+=1
   sim.advance(30,7)
   sim.reward(site+1,3)
   sim.event("I delivered a parcel and earned a little extra.")
   reward_toast("Delivered! +$20 and +3 friendship")
  "ride":
   ride=true
   map_return="site"
   display("map")
  "bus":
   if room!=14 or i<0 or i>=Life.KEY.size():return
   if i==14:notice("You're already at the station.");return
   if not sim.pay(3):notice("Not enough for the fare");return
   sim.advance(10)
   sim.event("I took the bus across town.")
   leave_room()
   arrive_outside(i)
   sim.save()
   notice("Arrived   ·   "+Life.ZH[i])
  "exhibit":
   if s.last_rest!=s.day:
    sim.advance(22,-18)
    sim.event("I visited a local art exhibition.")
    s.last_rest=s.day
    sim.save()
   display("exhibit")
  "status":notice("Tap the bike outdoors to ride or walk." if sim.has_child() else "Tap the clock on Coast Avenue to ride or walk.")
  "resultback":display(feedback_target)
func arrive_outside(id):
 if venues.coast!=null:
  venues.coast.at_door(id)
 else:
  pos=doorstep(id)
  s.home=[pos.x,pos.y]
  hero.node.position=at(pos)
  camera_move(1,true)
 display("")

func toggle_scenic():
 if page=="phone":display("")
 if page!="" and (page!="site" or site_expanded):return
 scenic=not scenic
 clear_inputs()
 focus=-1
 hitboxes.clear()
 ui.queue_redraw()
func cafe_free():
 return room==0 and page in ["","site"] and not site_expanded and not sim.has_child()
func market_free():
 return room==2 and page in ["","site"] and not site_expanded and venues.market.active()
func visit_free():
 return page in ["","site"] and not site_expanded and visiting()
func midnight_free():return page=="screen/midnight" and venues.midnight.mode=="walk"
func in_coast_hall():return page in ["screen/donki","screen/arcade","screen/pool"] or (page=="screen/legend" and not venues.coast.active)
func arcade_free():return page=="screen/arcade" and venues.arcade.free_roam(self)
func donki_free():return page=="screen/donki" and venues.donki.free_roam(self)
func roam_controls():return page=="" or cafe_free() or market_free() or visit_free() or donki_free() or arcade_free() or midnight_free()
func adjust_zoom(amount):
 if midnight_free():return
 if visit_free():venues.visit.zoom=clampf(venues.visit.zoom+amount,7.,17.)
 elif donki_free():venues.donki.zoom_by(amount)
 elif arcade_free():venues.arcade.zoom_by(amount)
 elif market_free():venues.market.zoom=clampf(venues.market.zoom+amount,9.3,19.0)
 elif cafe_free():cafe_zoom=clampf(cafe_zoom+amount,10.5,16.0)
 else:desired_zoom=clampf(desired_zoom+amount,7.6,18.5)
func activate(id):
 if page==Recovery.PAGE and not id.begins_with(Recovery.C) and id!="back":return
 if scenic and id not in ["back","scenic"]:return
 if "/" in id and venues.dispatch(self,id):return
 var f=id.split(":")
 var op=f[0]
 if not sim.has_child() and op in ["family","duo","ruby","playhouse","answer_kid","child_voice"]:return
 var i=int(f[1]) if f.size()>1 else 0
 if visit_free() and op.begins_with("visit_"):
  venues.visit.action(self,op)
  return
 if market_free() and op.begins_with("market_"):
  venues.market.action(self,op)
  return
 if cafe_free() and op.begins_with("cafe_"):
  venues.cafe.action(self,op)
  return
 if shopping_action(op,i):return
 match op:
  "scenic":toggle_scenic()
  "site_more":
   if page=="site" and (s.compact or not sim.has_child()):
    clear_inputs()
    stop_walk()
    site_expanded=not site_expanded
    site_page=0
    hello_until=0.
    hitboxes.clear()
    focus=-1
    ui.queue_redraw()
  "compact":
   if page=="settings":
    var default_lens=is_equal_approx(desired_zoom,quiet.zoom(s))
    s.compact=not s.compact
    if default_lens:desired_zoom=quiet.zoom(s)
    sim.dirty=true
    sim.save()
  "back":back()
  "close":display("")
  "site":display("site")
  "stop":
   auto_scene=-1
   display("")
  "save":
   sim.save()
   display("")
   notice("Saved on this device" if sim.saved else "Save failed")
  "leave":
   var from_room=room
   leave_room()
   display("")
   if from_room>=0:venues.emit_event(self,"door_exit",{},from_room)
  "use":
   if room>=0:display("site")
   elif nearest()>=0:enter(nearest())
   else:navigate(sim.quest()[0])
  "go":navigate(i)
  "bicycle":
   if page=="phone":display("")
   s.ride_on=not s.ride_on
   sim.dirty=true
  "camera":
   if page=="phone":display("")
   orbit=.29
   desired_pitch=DEFAULT_PITCH
   desired_zoom=quiet.zoom(s)
  "map":
   map_return=page if page in ["phone","site"] else ""
   ride=false
   display("map")
  "motor_map":
   if page=="map" and not ride:venues.launch(self,"motors")
  "page_site":
   site_page+=i
   focus=-1
  "page_phone":
   phone_page+=i
   focus=-1
  "quick":
   if page!="" or f.size()!=2 or not venues.apps.has(f[1]):return
   venues.launch(self,f[1])
  "first_day":
   if venues.first_day!=null:venues.first_day.open(self)
  "phone":
   phone_page=0
   display("phone")
  "friends":venues.people.show(self)
  "friends_here":
   if page=="site" and room>=0:venues.people.show(self,true)
  "friends_area":
   if page=="friends":
    venues.people.nearby=not venues.people.nearby
    display("friends")
  "friends_mode":
   if page=="friends":
    venues.people.practice=not venues.people.practice
    display("friends")
  "ruby":
   if page in ["","phone","site","diary"]:venues.people.ruby.open(self)
  "playhouse":
   if page in ["phone","site","diary"]:venues.people.playhouse.open(self)
  "market_bag":
   if page=="bag":venues.market_pantry.open(self)
  "pastries":
   if page=="bag":venues.cafe.menu.bag(self)
  "sip":
   if page=="bag":
    if s.coffee<=0:notice("Chat with Mia at the café to order a drink.")
    elif s.energy>=100:notice("Energy full.")
    else:
     s.coffee-=1
     s.energy=mini(100,s.energy+12)
     sim.advance(2)
     sim.save()
  "wardrobe":
   if page=="settings":venues.wardrobe.open(self)
  "language":
   if page=="settings":toggle_language()
  "soundscape":
   if page=="settings":
    s.soundscape=(int(s.soundscape)+1)%3
    sim.save()
  "learning":
   if page in ["phone","book"]:venues.learning.open(self)
  "chat_here":
   if page=="talk":venues.learning.chat_here(self,conversation)
  "seasons":
   if page=="phone":venues.seasons.open(self)
  "diary","bag","settings":
   returned_from=page
   if op=="diary":diary_id=s.diary.size()
   display(op)
  "recall":
   s.recall=not s.recall
   sim.dirty=true
  "cn":
   s.cn=not s.cn
   sim.dirty=true
  "pace":
   s.pace=not s.pace
   sim.dirty=true
  "journal":diary_id=posmod(diary_id+i,s.diary.size()+1)
  "friend":
   if page=="friends":venues.people.select(self,i)
  "book":open_book()
  "mistakes","learned":open_book(1 if op=="mistakes" else 0)
  "turn":page_number=posmod(page_number+i,maxi(1,ceili(records_list.size()/5.0)))
  "review","read":
   var d=records_list[i].split("-")
   if op=="read":speak(sim.talks[int(d[0])][int(d[1])][3])
   else:begin_exchange("review",int(d[0]),int(d[1]),"book")
  _:activity(op,i)
func paint():
 hitboxes.clear()
 origin=Vector2.ZERO
 if experiences.draw(self) or workshop.draw(self) or quest.draw(self):return
 if venues.social33!=null and venues.social33.visitors.busy():
  venues.social33.visitors.draw(self,venues.coast)
  return
 air.draw(self)
 if scenic:return
 match page:
  "":draw_hud()
  "site":draw_site()
  "talk":draw_talk()
  "shift":draw_shift()
  "book":draw_book()
  "diary":draw_diary()
  "result":draw_result()
  "sleep":draw_sleep()
  "map":draw_map()
  "phone":draw_phone()
  "settings":draw_settings()
  "bag":draw_bag()
  "friends":draw_friends()
  "exhibit":
   origin=Vector2.ZERO
   card(rect(view.x/2-302,view.y-110,604,90),PAPER,22,5)
   txt("The Harbor at Sunset",view.x/2-280,view.y-80,20,TEAL)
   txt("Look at the light on the water.",view.x/2-280,view.y-46,18)
   button(view.x/2+128,view.y-91,152,54,"Continue","site",GOLD)
  _:
   var custom=venues.screen_for(page)
   if custom.is_empty():draw_task_page()
   else:custom.run.call(self)
 if focus>=0 and focus<hitboxes.size() and page!="":
  ui.draw_rect(hitboxes[focus][0].grow(1),Color("f39842"),false,4,true)
 if page!=Recovery.PAGE and (expires>time or not sim.saved):
  origin=Vector2.ZERO
  var y=68 if page=="site" else view.y-127
  card(rect(view.x/2-207,y,414,45),NAVY,20,4)
  txt(message if sim.saved else "Save failed. Check free space on your device.",view.x/2,y+22,17,WHITE,1,380)
 if venues.social33!=null and venues.social33.visitors.panel=="notice":venues.social33.visitors.draw(self,venues.coast)
func handle_press(id,p,down):
 if down:
  if roam_controls() and not scenic and joystick_id<0 and p.distance_to(joy_origin())<(60 if s.compact or not sim.has_child() else 78):
   joystick_id=id
   finger_axis=((p-joy_origin())/43).limit_length()
   return
  if tap_id>=0:
   if (roam_controls() or sky.preview) and pinch_id<0:
    pinch_id=id
    pinch_last=p
    dragged=true
   return
  tap_id=id
  pressed_on=get_hit(p)
  pressed_at=p
  last_at=p
  dragged=false
  focus=-1
  return
 if id==joystick_id:
  joystick_id=-1
  finger_axis=Vector2.ZERO
  return
 if id==pinch_id:
  pinch_id=-1
  return
 if id!=tap_id:return
 if pinch_id>=0:
  # Keep tracking the remaining finger whichever one lifted first.
  tap_id=pinch_id
  pinch_id=-1
  last_at=pinch_last
  pressed_on=""
  return
 tap_id=-1
 if dragged:return
 if scenic:
  toggle_scenic()
  return
 if pressed_on!="":
  if get_hit(p)==pressed_on:activate(pressed_on)
  return
 if quiet.dismiss_sheet(self,pressed_at,p):return
 if midnight_free():
  if pressed_at.distance_to(p)<=22:venues.midnight.tap(self,p)
  return
 if visit_free():
  if pressed_at.distance_to(p)<=22:venues.visit.tap(self,p)
  return
 if arcade_free():
  if pressed_at.distance_to(p)<=22:venues.arcade.tap(self,p)
  return
 if donki_free():
  if pressed_at.distance_to(p)<=22:venues.donki.tap(self,p)
  return
 if market_free():
  if pressed_at.distance_to(p)<=22:venues.market.tap(self,p)
  return
 if cafe_free():
  if pressed_at.distance_to(p)<=22:venues.cafe.tap(self,p)
  return
 var minimal_site=page=="site" and (s.compact or not sim.has_child()) and not site_expanded
 var in_scene=(p.y>66 and p.y<view.y-81) if minimal_site else p.x<view.x-margin-380
 if page=="site" and in_scene and pressed_at.distance_to(p)<=22:
  if p.distance_to(cam.unproject_position(clerk.node.position+Vector3.UP))<48:activate("intro")
  else:begin_scene()
  return
 if page=="explore" and pressed_at.distance_to(p)<=22:
  scene_tap(p)
  return
 if page!="" or pressed_at.distance_to(p)>22:return
 if room>=0 and p.y<view.y*.61:
  if p.distance_to(cam.unproject_position(clerk.node.position+Vector3.UP))<52:display("site")
  else:
   begin_scene()
   scene_tap(p)
  return
 if room<0 and talk_pedestrian(p):return
 var hit_id=touch_scene(p)
 if hit_id>=0:navigate(hit_id)
func handle_drag(id,p):
 if id==joystick_id:
  finger_axis=((p-joy_origin())/43).limit_length()
 elif id==pinch_id and tap_id>=0:
  adjust_zoom((last_at.distance_to(pinch_last)-last_at.distance_to(p))*.027)
  pinch_last=p
 elif id==tap_id:
  if not midnight_free() and (roam_controls() or scenic or sky.preview) and (pressed_on=="" or sky.preview and pressed_on=="screen/season/restore"):
   if pinch_id>=0:adjust_zoom((last_at.distance_to(pinch_last)-p.distance_to(pinch_last))*.027)
   elif dragged or p.distance_to(pressed_at)>9:
    dragged=true
    orbit-=(p.x-last_at.x)*.0075
    if room>=0 or in_coast_hall():orbit=clampf(orbit,-.48,.48)
    else:desired_pitch=clampf(desired_pitch+(p.y-last_at.y)*.0036,MIN_PITCH,MAX_PITCH)
  last_at=p
func talk_pedestrian(p):
 var best=34.0
 var target_id=-1
 for a in visitors+residents:
  var point=a.node.position+Vector3.UP
  if cam.is_position_behind(point) or not a.node.visible:continue
  var delta=p.distance_to(cam.unproject_position(point))
  if delta>=best:continue
  var hidden_by_building=false
  for building in signs:
   if building[0].visible and building[1].intersects_segment(cam.position,point)!=null:
    hidden_by_building=true
    break
  if hidden_by_building:continue
  target_id=a.id
  best=delta
 if target_id<0:return false
 venues.people.select(self,target_id)
 return true
func pad(key,down):
 if not down:
  held.erase(key)
  return
 if key=="back":
  back()
  return
 if key=="scenic":
  toggle_scenic()
  return
 if scenic:
  if key=="confirm":toggle_scenic()
  return
 if key in ["left","right","up","down","q","e"]:
  if roam_controls():held[key]=1
  elif not hitboxes.is_empty():
   var d=-1 if key=="left" or key=="up" else 1
   if focus<0:focus=1 if hitboxes.size()>1 else 0
   else:focus=posmod(focus+d,hitboxes.size())
  return
 if key=="confirm":
  if visit_free():activate("visit_use")
  elif midnight_free():activate("screen/midnight/use")
  elif donki_free():activate("screen/donki/use")
  elif arcade_free():activate("screen/arcade/use")
  elif market_free():activate("market_use")
  elif cafe_free():activate("cafe_use")
  elif page=="":activate("use")
  elif focus>=0 and focus<hitboxes.size():activate(hitboxes[focus][1])
  elif page=="site":activate(site_first())
  elif page=="talk" and answer_ok:next_row()
  elif page=="result":activate("resultback")
  elif hitboxes.size()>1:focus=1
 elif key=="sound" and page.begins_with("screen/"):activate(page+"/listen")
 elif key=="sound" and page=="explore":say_english(instructions()[0])
 elif key=="sound" and page=="talk":say_english(exchange[3 if answer_ok or parent_mode else 0])
 elif key=="sound" and page=="shift":say_english(order_en)
 elif visit_free() and key=="map":activate("visit_map")
 elif market_free() and key=="map":activate("market_map")
 elif (page=="" or cafe_free() or market_free() or visit_free()) and key in ["phone","map","book","settings"]:activate(key)
func _input(e):
 if experiences.capture_input(self,e) or workshop.capture_input(self,e) or quest.capture_input(self,e):return
 if venues.social33!=null and venues.social33.capture_input(self,venues.coast,e):return
 for feature in venues.inputs:
  if feature.capture_input(self,e):return
 if e is InputEventScreenTouch:handle_press(e.index,e.position,e.pressed)
 elif e is InputEventScreenDrag:handle_drag(e.index,e.position)
 elif e is InputEventMouseMotion and e.device!=-1:handle_drag(99,e.position)
 elif e is InputEventMouseButton and e.device!=-1:
  if e.button_index==MOUSE_BUTTON_LEFT:handle_press(99,e.position,e.pressed)
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   adjust_zoom(.7 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -.7)
 elif e is InputEventKey and not e.echo:
  var keys={KEY_UP:"up",KEY_W:"up",KEY_DOWN:"down",KEY_S:"down",KEY_A:"left",KEY_LEFT:"left",KEY_D:"right",KEY_RIGHT:"right",KEY_SPACE:"confirm",KEY_ENTER:"confirm",KEY_B:"back",KEY_ESCAPE:"back",KEY_X:"map",KEY_M:"map",KEY_Y:"phone",KEY_N:"book",KEY_Q:"q",KEY_E:"e",KEY_P:"settings",KEY_R:"sound",KEY_H:"scenic"}
  if keys.has(e.keycode):pad(keys[e.keycode],e.pressed)
 elif e is InputEventJoypadButton:
  var keys={JOY_BUTTON_A:"confirm",JOY_BUTTON_B:"back",JOY_BUTTON_X:"map",JOY_BUTTON_Y:"phone",JOY_BUTTON_LEFT_SHOULDER:"book",JOY_BUTTON_RIGHT_SHOULDER:"sound",JOY_BUTTON_START:"settings",JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down"}
  if keys.has(e.button_index):pad(keys[e.button_index],e.pressed)
func _process(delta):
 var dt=clampf(delta,.0001,.067)
 time+=dt
 view=get_viewport().get_visible_rect().size
 if OS.get_name()=="Android":
  var safe=DisplayServer.get_display_safe_area()
  var width=DisplayServer.screen_get_size().x
  margin=maxf(21,7+view.x*maxi(safe.position.x,width-safe.end.x)/maxi(1,width))
 if page==Recovery.PAGE:return
 if experiences.tick(self,dt) or workshop.tick(self,dt) or quest.tick(self,dt) or (venues.social33!=null and venues.social33.tick(self,venues.coast,dt)):
  ui.queue_redraw()
  return
 if (page=="" or cafe_free() or market_free() or visit_free()) and not scenic:
  sim.passive(dt)
  var direction=Vector2(held.get("right",0)-held.get("left",0),held.get("down",0)-held.get("up",0))+finger_axis
  orbit+=(held.get("q",0)-held.get("e",0))*dt*1.9
  var ids=Input.get_connected_joypads()
  if ids.size()>0:
   var stick=Vector2(Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(ids[0],JOY_AXIS_LEFT_Y))
   if stick.length()>.2:direction+=stick
   var turn=Input.get_joy_axis(ids[0],JOY_AXIS_RIGHT_X)
   if abs(turn)>.2:orbit-=turn*dt*2
   var tilt=Input.get_joy_axis(ids[0],JOY_AXIS_RIGHT_Y)
   if room<0 and abs(tilt)>.2:desired_pitch=clampf(desired_pitch+tilt*dt,MIN_PITCH,MAX_PITCH)
  if room>=0:orbit=clampf(orbit,-.48,.48)
  if direction.length()>.08:auto_scene=-1
  move_player(dt,direction)
  if visit_free():venues.visit.arrive(self)
  if cafe_approach>=0 and cafe_free():venues.cafe.approach(self)
  if arrived>=0:enter(arrived)
 elif page=="explore":move_player(dt,Vector2.ZERO)
 elif not in_coast_hall():animate(hero,Vector2.ZERO,dt)
 scene_tick(dt)
 venues.update_clock(self)
 street_tick(dt)
 camera_move(dt)
 for feature in venues.tickers:feature.tick(self,dt)
 elapsed+=dt
 if elapsed>.38:
  elapsed=0
  lighting()
 if time-last_weather>4:
  last_weather=time
  # Movement still counts when the clock is paused or the day has ended.
  if not sim.dirty:_remember_position()
  if sim.dirty:sim.save()
 ui.queue_redraw()

func showcase():
 await get_tree().create_timer(.45).timeout
 await snap("town")
 activate("use")
 await snap("counter")
 activate("close")
 await snap("cafe")
 activate("use")
 activate("apply")
 await snap("interview")
 for i in 3:
  respond(options.find(3))
  next_row()
 activate("resultback")
 activate("work")
 for j in 4:mix[j]=recipe[j]
 await snap("latte")
 activate("site")
 activate("talk")
 await snap("conversation")
 respond(options.find(3))
 await snap("spoken")
 display("site")
 activate("leave")
 activate("map")
 await snap("map")
 display("")
 enter(6)
 activate("family")
 await snap("family")
 back()
 activate("duo")
 await snap("duo")
 activate("leave")
 activate("map")
 activate("phone")
 await snap("phone")
 for i in 15:
  if not ResourceLoader.exists("res://assets/models/room"+str(i)+".glb"):continue
  enter(i)
  display("")
  await snap("room"+str(i))
  leave_room()
 s.bike=true
 pos=Vector2(-7.2,2.68)
 hero.node.position=at(pos)
 hero.aim=1.12
 hero.node.rotation.y=1.12
 desired_zoom=7.6
 camera_move(1,true)
 await snap("cycle")
 desired_zoom=11.7
 s.bike=false
 pos=Vector2(-8,25)
 hero.node.position=at(pos)
 orbit=PI+.32
 camera_move(1,true)
 await snap("bay")
 pos=Vector2(-6,3.4)
 hero.node.position=at(pos)
 s.time=1230
 orbit=-.28
 lighting()
 camera_move(1,true)
 await snap("night")
 get_tree().quit()
func snap(label):
 await get_tree().create_timer(.16).timeout
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png("res://output/"+label+".png")

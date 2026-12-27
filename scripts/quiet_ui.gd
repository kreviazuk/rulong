extends RefCounted

# Keep the middle of the view free. The clock, phone and expanded venue menu
# share their commands with the full interface and the extension registry.
const GLASS=Color("102f39dc")
const EDGE=Color("ffffff5f")
const MILK=Color("fffdf5ec")
const ZOOM=13.4
var dock_x=0.

func zoom(state):return ZOOM if state.compact else 11.7

func eye(g,x):
 var box=g.rect(x,15,46,46)
 g.card(box,GLASS,23,2,EDGE)
 var p=box.get_center()
 for sign_ in [-1,1]:
  var line=PackedVector2Array()
  for i in 21:
   var u=i*.1-1.
   line.append(p+Vector2(u*13,sign_*8.1*(1-u*u)))
  g.ui.draw_polyline(line,g.PAPER,2.2,true)
 g.ui.draw_circle(p,4.1,g.PAPER,true,-1,true)
 g.hit(box,"scenic")

func icon(g,x,id,key,bg=MILK):
 var box=g.rect(x,15,46,46)
 g.card(box,bg,23,2,EDGE)
 g.pic(key,x+23,38,31)
 g.hit(box,id)

# The coast and the town share a menu button and a single contextual action.
func menu_button(g,command,label,width,size):
 var x=g.margin
 var box=g.rect(x,16,width,46)
 g.card(box,Color("102b35bd"),23,0,Color("ffffff38"))
 for dy in [-5,0,5]:
  g.ui.draw_line(Vector2(x+17,39+dy),Vector2(x+34,39+dy),g.PAPER,2.,true)
 g.txt(label,x+width*.5+16,38,size,g.PAPER,1,width-54)
 g.hit(box,command)

func clock_button(g,command):
 menu_button(g,command,g.sim.time_label(),118,18)
 var invite=g.venues.friend_plans!=null and not g.Life.FriendBook.offer(g.s).get("seen",true)
 if invite or (g.venues.friend_stories!=null and g.venues.friend_stories.has_mail(g)):
  var p=Vector2(g.margin+109,22)
  g.ui.draw_circle(p,7,g.PAPER,true,-1,true)
  g.ui.draw_circle(p,5,g.CORAL,true,-1,true)

func action_button(g,label,command,icon_key=""):
 var w=clampf(g.FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+69,116,270)
 var x=g.view.x-g.margin-w
 var y=g.view.y-78
 g.card(g.rect(x,y,w,52),g.GOLD,26,2,Color("ffedb877"))
 if icon_key!="":g.pic(icon_key,x+29,y+26,27)
 g.txt(label,x+w*.5+(15 if icon_key!="" else 0),y+25,18,g.INK,1,w-56)
 g.hit(g.rect(x,y,w,52),command)

func stick(g):
 var c=g.joy_origin()
 var moving=g.joystick_id>=0
 if not g.sim.has_child():
  g.ui.draw_circle(c,43,Color("0a252e42") if moving else Color("0a252e18"),true,-1,true)
  g.ui.draw_circle(c,43,Color("ffffffa0") if moving else Color("ffffff56"),false,1.6,true)
  g.ui.draw_circle(c+g.finger_axis*34,16,Color("fffdf5de") if moving else Color("fffdf565"),true,-1,true)
  return
 var r=51 if moving else 38
 g.ui.draw_circle(c,r,Color("0a252e55"),true,-1,true)
 g.ui.draw_circle(c,r,Color("fffdf58f"),false,2,true)
 g.ui.draw_circle(c+g.finger_axis*36,18,g.PAPER if moving else Color("fffdf5ab"),true,-1,true)

func dock(g,w,label,command,key="",bg=MILK):
 dock_x-=w
 g.button(dock_x,g.view.y-79,w,47,label,command,bg,key,16)
 dock_x-=9

func stroll(g):
 if g.visit_free():
  g.venues.visit.hud(g)
  return
 if g.market_free():
  g.venues.market.hud(g)
  return
 if g.cafe_free():
  g.venues.cafe.hud(g)
  return
 clock_button(g,"phone")
 stick(g)
 if g.auto_id>=0:
  action_button(g,"Stop · "+g.Life.ZH[g.auto_id],"stop","compass")
 elif g.room>=0:
  action_button(g,"Interact","use","chat")
 elif g.nearest()>=0:
  action_button(g,"Enter "+g.Life.ZH[g.nearest()],"use","house")

# Use the registry as the source of availability. Other apps fit into a new
# tab automatically, without adding controls to the street or shifting slots.
const SECTIONS=[
 ["Quick",["map","learning","app/jobs","bag","settings"]],
 ["Life",["app/rent","app/shop","app/bank","guide","friends","app/messages"]],
 ["Journal",["diary","book","seasons","app/calendar","app/stories","logbook"]],
 ["Travel",["app/motors","camera","scenic","bicycle","leave"]]]
var sheet_rect=Rect2()
func dismiss_sheet(g,start,finish):
 if g.sim.has_child() or not (g.page=="phone" or (g.page=="site" and g.site_expanded)):return false
 if not sheet_rect.has_point(start) and not sheet_rect.has_point(finish):g.back()
 return true

const SHEET=Color("fffcf4f7")
const SOFT=Color("e9efea")
func phone_sections(g):
 var apps={}
 for row in g.venues.phone_apps(g):
  if row[2]!="app/first_day":apps[row[2]]=row
 apps.learning=["book","Language Log","learning"]
 apps.guide=["grocery","Ingredients","guide"]
 apps.logbook=["parcel","Errands","logbook"]
 apps.seasons=["sun","Seasons","seasons"]
 apps.scenic=["play_forest","Scenic view","scenic"]
 apps.camera=["compass","Reset view","camera"]
 if g.room<0:
  if g.s.bike:apps.bicycle=["map","Get out" if g.cycling() else "Ride","bicycle"]
 else:apps.leave=["house","Leave","leave"]
 var pages=[]
 for section in SECTIONS:
  var rows=[]
  for id in section[1]:
   if apps.has(id):
    rows.append(apps[id])
    apps.erase(id)
  if not rows.is_empty():pages.append([section[0],rows])
 var extra=apps.values()
 for i in range(0,extra.size(),6):pages.append(["More",extra.slice(i,i+6)])
 return pages

func town_menu(g):
 var pages=phone_sections(g)
 g.phone_page=posmod(g.phone_page,pages.size())
 var selected=g.phone_page
 var rows=pages[selected][1]
 g.origin=Vector2(g.margin,16)
 var h=282 if rows.size()<=3 else 368
 sheet_rect=g.rect(0,0,338,h)
 g.card(sheet_rect,SHEET,22,5)
 g.txt(g.sim.day_label(),20,29,19,g.INK,0,132)
 g.txt(g.sim.time_label()+"    "+g.sim.weather(),20,55,15,g.SLATE)
 g.txt("$"+str(g.s.cash),257,29,19,g.INK,2,98)
 g.txt("Energy "+str(g.s.energy),257,55,15,g.TEAL,2,95)
 g.close_btn(282,15)
 var task=g.sim.quest()
 var intro=g.venues.first_day!=null and g.venues.first_day.available(g)
 g.card(g.rect(14,80,310,52),g.NAVY,15,0)
 g.txt("New in Town" if intro else "Today's pick",30,105,16,g.GOLD)
 g.txt(task[1],112,105,16,g.PAPER,0,163)
 g.txt("→",299,105,21,g.PAPER,1)
 g.hit(g.rect(14,80,310,52),"first_day" if intro else "go:"+str(task[0]))
 var tab_w=310./pages.size()
 for i in pages.size():
  var x=14+i*tab_w
  var active=i==selected
  if active:g.card(g.rect(x+tab_w*.5-17,177,34,3),g.TEAL,2,0)
  g.txt(pages[i][0],x+tab_w*.5,158,16,g.TEAL if active else g.SLATE,1,tab_w-8)
  if not active:g.hit(g.rect(x,136,tab_w,46),"page_phone:"+str(i-selected))
 for i in rows.size():
  var item=rows[i]
  var x=14+105*(i%3)
  var y=190+86*(i/3)
  var box=g.rect(x,y,100,78)
  g.card(box,SOFT,15,0)
  g.pic(item[0],x+50,y+25,30)
  g.txt(item[1],x+50,y+58,15,g.INK,1,90)
  g.hit(box,item[2])
  if item[2].begins_with("app/"):g.draw_badge(item[2].trim_prefix("app/"),Vector2(x+79,y+16))
  elif item[2]=="book" and not g.s.bad.is_empty():g.ui.draw_circle(g.origin+Vector2(x+79,y+16),5,g.CORAL,true,-1,true)

func greeting_bubble(g):
 if g.hello_until<=g.time:return
 var line=g.greeting()
 var left=g.margin
 g.card(g.rect(left,70,354,73 if g.s.cn else 45),GLASS,17,2,EDGE)
 g.txt(line[0],left+16,92,17,g.PAPER,0,322)
 if g.s.cn:g.txt(line[1],left+16,120,15,g.MINT,0,322)

func counter(g):
 if g.visit_free():
  g.venues.visit.hud(g)
  return
 if g.market_free():
  g.venues.market.hud(g)
  return
 if g.cafe_free():
  g.venues.cafe.hud(g)
  return
 var entries=g.choices_for(g.site)
 greeting_bubble(g)
 if g.site_expanded:
  counter_menu(g,entries)
  return
 var right=g.view.x-g.margin
 menu_button(g,"site_more",g.Life.ZH[g.site]+"   ·   More",184,16)
 g.card(g.rect(right-88,16,88,46),Color("102b35bd"),23,0,Color("ffffff38"))
 g.txt("Leave",right-44,38,17,g.PAPER,1)
 g.hit(g.rect(right-88,16,88,46),"leave")
 var primary=entries[0]
 var icon_key="moon" if primary[1]=="sleep" else ("briefcase" if primary[1] in ["apply","work"] else "chat")
 action_button(g,primary[0],primary[1],icon_key)

func counter_menu(g,entries):
 var count=g.site_pages(entries)
 g.site_page=posmod(g.site_page,count)
 var h=219+(5 if count>1 else entries.size())*49
 g.origin=Vector2(g.view.x-g.margin-360,(g.view.y-h)*.5).round()
 sheet_rect=g.rect(0,0,360,h)
 g.card(sheet_rect,SHEET,22,5)
 g.txt(g.Life.EN[g.site],19,30,20,g.INK,0,229)
 g.txt(g.Life.PEOPLE[g.site+1]+"    ·    Friendship "+str(g.sim.greet(g.site+1)),19,57,15,g.SLATE)
 g.card(g.rect(254,15,44,44),SOFT,22,0)
 g.pic("sound",276,37,26)
 g.hit(g.rect(254,15,44,44),"intro")
 g.close_btn(305,16,"site_more")
 var balances="Cash $"+str(g.s.cash)+"       Energy "+str(g.s.energy)+"       "+g.sim.time_label()
 if g.site==8:balances="Cash $"+str(g.s.cash)+"       Savings $"+str(g.s.bank)
 if g.site==1 and g.sim.housed():balances=g.sim.lease_label()+"       Meal kits "+str(g.s.meals)+" kits"
 g.txt(balances,19,89,16,g.TEAL,0,322)
 if count>1:entries=entries.slice(g.site_page*4,g.site_page*4+4)
 for i in entries.size():
  var box=g.rect(14,111+49*i,332,44)
  g.card(box,SOFT,13,0)
  g.txt(entries[i][0],180,132+49*i,17,g.INK,1,311)
  g.hit(box,entries[i][1])
 if count>1:g.draw_page_buttons(14,308,332,"page_site",g.site_page,count)
 var kind=g.venues.kind(g.site)
 var title="Shop with a cart" if kind=="market" else ("Shared kitchen" if kind=="kitchen" else "Errands")
 var detail=g.sim.tasks.menu()[1] if kind in ["kitchen","market"] else g.sim.tasks.job(g.site).title
 g.txt(title+"   ·   "+detail,19,h-77,16,g.TEAL,0,322)
 var actions=[["Start task","mission"],["Explore","close"],["Leave","leave"]]
 if not g.venues.people.locals(g).is_empty():actions[2]=["Friends","friends_here"]
 for i in actions.size():
  var x=14+136*mini(i,1)+100*maxi(0,i-1)
  var width=130 if i==0 else 96
  var box=g.rect(x,h-59,width,45)
  g.card(box,g.GOLD if i==0 else SOFT,14,0)
  g.txt(actions[i][0],x+width*.5,h-38,16,g.INK,1)
  g.hit(box,actions[i][1])

func world(g):
 var l=g.margin
 var r=g.view.x-l
 var h=g.view.y
 var status=g.rect(l,16,152,44)
 g.card(status,GLASS,22,2,EDGE)
 g.air.icon(g,l+22,38,28)
 g.txt(g.sim.time_label(),l+65,37,17,g.PAPER,1,58)
 g.pic("bolt",l+107,38,22)
 g.txt(g.s.energy,l+131,37,16,g.GOLD if g.s.energy<20 else g.PAPER,1,33)
 g.hit(status,"settings")
 eye(g,r-158)
 icon(g,r-102,"map","map")
 icon(g,r-46,"phone","phone",g.GOLD)
 if g.venues.unread(g,"messages")>0 or not g.s.bad.is_empty():
  g.ui.draw_circle(Vector2(r-5,20),6,g.CORAL,true,-1,true)
  g.ui.draw_circle(Vector2(r-5,20),6,g.PAPER,false,1.5,true)
 stick(g)
 var near=g.nearest()
 if g.room<0:
  dock_x=r-100 if near>=0 else r
  for feature in g.venues.overlays:feature.world_draw(g)
  if g.auto_id>=0:
   var route=g.rect(r-185,h-73,185,48)
   g.card(route,GLASS,24,2,EDGE)
   g.pic("compass",r-160,h-49,28)
   g.txt(g.Life.ZH[g.auto_id],r-138,h-50,17,g.PAPER,0,99)
   g.txt("×",r-24,h-51,23,g.PAPER,1)
   g.hit(route,"stop")
   return
  if g.s.bike:dock(g,83,"Get out" if g.cycling() else "Ride","bicycle")
  if not is_equal_approx(g.desired_zoom,zoom(g.s)) or absf(angle_difference(g.orbit,.29))>.04 or not is_equal_approx(g.desired_pitch,g.DEFAULT_PITCH):
   dock(g,46,"","camera","compass")
 else:
  g.button(r-96,74,96,46,"Leave","leave",MILK,"house",16)
  g.button(r-216,h-79,117,47,"Errands","mission",MILK,"",16)
 if near<0:return
 var at=Vector2(r-46,h-67)
 g.ui.draw_circle(at+Vector2(0,3),40,Color("12292d55"),true,-1,true)
 g.ui.draw_circle(at,40,g.PAPER,true,-1,true)
 g.ui.draw_circle(at,37,g.GOLD,true,-1,true)
 g.pic("chat" if g.room>=0 else "house",at.x,at.y-11,31)
 g.txt("Interact" if g.room>=0 else "Enter",at.x,at.y+15,16,g.INK,1)
 g.hit(Rect2(at-Vector2.ONE*41,Vector2.ONE*82),"use")

func site(g):
 var r=g.view.x-g.margin
 var l=g.margin
 var place=g.Life.EN[g.site]
 var title_w=clampf(g.FONT.get_string_size(place,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+65,134,258)
 var title=g.rect(l,15,title_w,46)
 g.card(title,GLASS,23,2,EDGE)
 g.pic("sound",l+25,38,26)
 g.txt(place,l+46,37,17,g.PAPER,0,title_w-61)
 g.hit(title,"intro")
 greeting_bubble(g)
 eye(g,r-161)
 g.button(r-105,15,105,46,"Leave","leave",MILK,"house",17)
 if g.site==13 and g.sim.has_child():icon(g,r-217,"playhouse","play_meadow",g.GOLD)
 var kind=g.venues.kind(g.site)
 var tag="Shop with a cart" if kind=="market" else ("Shared kitchen" if kind=="kitchen" else "Errands")
 var entries=g.choices_for(g.site)
 var primary=entries[0]
 var y=g.view.y-73
 var pair=primary[1]!="talk"
 var x=roundf((g.view.x-(564 if pair else 436))*.5)
 g.button(x,y,137,51,tag,"mission",g.GOLD,"compass",17)
 g.button(x+147,y,182,51,primary[0],primary[1],MILK,"",17)
 if pair:
  var duo=g.site==6 and g.sim.has_child()
  g.button(x+339,y,118,51,"Take turns" if duo else "Conversation","duo" if duo else "talk",MILK,"chat",16)
  x+=128
 g.button(x+339,y,97,51,"More","site_more",g.NAVY,"",17)

func phone(g):
 var apps=g.venues.phone_apps(g)
 var cap=g.PHONE_CAPACITY
 var count=maxi(1,ceili(apps.size()/float(cap)))
 g.phone_page=posmod(g.phone_page,count)
 var start=g.phone_page*cap
 var items=apps.slice(start,start+cap)
 var q=g.sim.quest()
 var family=g.sim.has_child()
 if family:
  items.push_front(["ruby","Ruby's Day","ruby"])
  items.push_front(["play_meadow","Family Theater","playhouse"])
 items.push_front(["book","Errands","logbook"])
 var label="Shopping list" if not g.sim.tasks.missing().is_empty() else "Cook together"
 if not family:label="Ingredients" if not g.sim.tasks.missing().is_empty() else "Shared kitchen"
 items.push_front(["chat" if family else "grocery",label,"guide"])
 items.append(["compass",q[1],"go:"+str(q[0])])
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("091e2b50"))
 g.origin=Vector2(g.view.x-g.margin-456,(g.view.y-470)*.5).round()
 g.card(g.rect(0,0,456,470),g.CREAM,26,6,g.PAPER,2)
 g.button(16,12,138,44,"Seasons","seasons",g.TEAL,"planner",16)
 g.button(162,12,136,44,"Language Log","learning",g.GOLD,"book",16)
 g.txt(g.Life.Climate.SEASONS[g.Life.Climate.season(g.s.day)]+" · Day "+str(g.s.day),349,23,14,g.INK,1,88)
 g.txt(g.sim.time_label()+" "+g.sim.weather(),349,44,14,g.TEAL,1,88)
 g.close_btn(400,13)
 var dy=70 if count>1 else 79
 for i in items.size():
  var item=items[i]
  var x=18+i%4*106
  var y=65+floori(i/4.)*dy
  var box=g.rect(x,y,102,dy-5)
  var bg=g.GOLD if item[2].begins_with("go:") else (Color("ffdfae") if i<(4 if family else 2) else g.PAPER)
  g.card(box,bg,14,0)
  g.pic(item[0],x+51,y+dy*.30,32 if count>1 else 36)
  g.txt(item[1],x+51,y+dy-22,15,g.INK,1,94)
  g.hit(box,item[2])
  if item[2].begins_with("app/"):g.draw_badge(item[2].trim_prefix("app/"),Vector2(x+84,y+16))
  elif item[2]=="book" and not g.s.bad.is_empty():g.ui.draw_circle(g.origin+Vector2(x+83,y+15),5,g.CORAL,true,-1,true)
 if count>1:g.draw_page_buttons(18,416,420,"page_phone",g.phone_page,count)

# Break only at a word boundary, preserving the sentence a learner will hear.
func answer_lines(g,line,w):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x<=w:return [line]
 var cut=-1
 for i in line.length():
  if line[i]==" " and (cut<0 or abs(i*2-line.length())<abs(cut*2-line.length())):cut=i
 if cut<0:return [line]
 return [line.left(cut),line.substr(cut+1)]

func talk(g,title,total):
 var l=g.margin
 var r=g.view.x-l
 var h=g.view.y
 var round_label=title+"    "+str(g.dialogue_index+1)+" / "+str(total)
 var phrase=g.exchange[0]
 var cn=g.s.cn
 var w=clampf(g.FONT.get_string_size(phrase,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+96,410,r-l-268)
 var height=105 if cn else 78
 g.card(g.rect(l,15,w,height),GLASS,21,2,EDGE)
 g.txt(round_label,l+19,36,15,g.GOLD,0,w-89)
 g.raw_txt(phrase,l+19,66,21,g.PAPER,0,w-89)
 if cn:g.raw_txt(g.language.hint(g.exchange[0],g.exchange[1]),l+19,95,16,g.MINT,0,w-89)
 g.close_btn(r-44,17)
 g.button(l+w-61,15+(height-46)*.5,46,46,"","listen",g.GOLD,"sound")
 g.button(r-138,15,82,46,"Hints","cn",g.MINT if cn else MILK,"",16)
 if g.sequence=="practice":g.button(r-171,71,170,46,"Free chat","chat_here",g.GOLD,"chat",17)
 if not g.answer_ok and not g.hidden:g.button(r-242,15,93,46,"Try first","hide",MILK,"",16)
 var center=g.view.x*.5
 if g.answer_ok:
  var next_text="Child's turn" if g.parent_mode else ("Review" if g.sequence=="review" else "Continue")
  var text_w=clampf(g.FONT.get_string_size(g.exchange[3],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+96,365,r-l-156)
  var x=center-(text_w+146)*.5
  g.card(g.rect(x,h-85,text_w,64),g.MINT,18,3)
  g.raw_txt(g.exchange[3],x+20,h-54,21,g.INK,0,text_w-90)
  g.button(x+text_w-57,h-76,46,46,"","repeat",g.PAPER,"sound")
  g.button(x+text_w+10,h-85,136,64,next_text,"next",g.TEAL)
  return
 var meaning=("Ask" if g.parent_mode else "Say   ")+g.exchange[2]
 if g.wrong>=0:meaning="Try again   ·   "+g.exchange[2]
 if g.language.chinese:
  var action="Try again" if g.wrong>=0 else ("Ask" if g.parent_mode else "Say")
  meaning=g.language.display(action)+"   ·   "+g.language.hint(g.exchange[3],g.exchange[2])
 var width=clampf(g.FONT.get_string_size(meaning,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+42,176,r-l)
 var cy=h-50 if g.hidden else h-114
 var cx=center-75 if g.hidden else center
 g.card(g.rect(cx-width*.5,cy-22,width,44),GLASS,21,2,EDGE)
 g.txt(meaning,cx,cy-1,17,g.GOLD if g.wrong>=0 else g.PAPER,1,width-28)
 if g.hidden:
  g.button(cx+width*.5+10,cy-24,140,48,"Show choices","hide",g.GOLD,"",17)
  return
 var bw=minf(366,floorf((r-l-20)/3.))
 for i in 3:
  var x=center+(i-1)*(bw+10)
  var line=g.exchange[g.options[i]]
  var rows=answer_lines(g,line,bw-26)
  var box=g.rect(x-bw*.5,h-81,bw,64)
  g.card(box,Color("ffd3c0") if g.wrong==i else g.PAPER,16,3)
  for k in rows.size():g.raw_txt(rows[k],x,h-50+(2*k-rows.size()+1)*12,18,g.INK,1,bw-26)
  g.hit(box,"answer:"+str(i))

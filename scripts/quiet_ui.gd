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

func stick(g):
 var c=g.joy_origin()
 var moving=g.joystick_id>=0
 var r=51 if moving else 38
 g.ui.draw_circle(c,r,Color("0a252e55"),true,-1,true)
 g.ui.draw_circle(c,r,Color("fffdf58f"),false,2,true)
 g.ui.draw_circle(c+g.finger_axis*36,18,g.PAPER if moving else Color("fffdf5ab"),true,-1,true)

func dock(g,w,label,command,key="",bg=MILK):
 dock_x-=w
 g.button(dock_x,g.view.y-79,w,47,label,command,bg,key,16)
 dock_x-=9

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
  if g.s.bike:dock(g,83,"下车" if g.cycling() else "骑车","bicycle")
  if not is_equal_approx(g.desired_zoom,zoom(g.s)) or absf(angle_difference(g.orbit,.29))>.04 or not is_equal_approx(g.desired_pitch,g.DEFAULT_PITCH):
   dock(g,46,"","camera","compass")
 else:
  g.button(r-96,74,96,46,"出门","leave",MILK,"house",16)
  g.button(r-216,h-79,117,47,"实景任务","mission",MILK,"",16)
 if near<0:return
 var at=Vector2(r-46,h-67)
 g.ui.draw_circle(at+Vector2(0,3),40,Color("12292d55"),true,-1,true)
 g.ui.draw_circle(at,40,g.PAPER,true,-1,true)
 g.ui.draw_circle(at,37,g.GOLD,true,-1,true)
 g.pic("chat" if g.room>=0 else "house",at.x,at.y-11,31)
 g.txt("互动" if g.room>=0 else "进门",at.x,at.y+15,16,g.INK,1)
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
 if g.hello_until>g.time:
  var line=g.greeting()
  g.card(g.rect(l,70,354,73 if g.s.cn else 45),GLASS,17,2,EDGE)
  g.txt(line[0],l+16,92,17,g.PAPER,0,322)
  if g.s.cn:g.txt(line[1],l+16,120,15,g.MINT,0,322)
 eye(g,r-161)
 g.button(r-105,15,105,46,"出门","leave",MILK,"house",17)
 if g.site==13 and g.sim.has_child():icon(g,r-217,"playhouse","play_meadow",g.GOLD)
 var kind=g.venues.kind(g.site)
 var tag="推车购物" if kind=="market" else ("共享厨房" if kind=="kitchen" else "实景任务")
 var entries=g.choices_for(g.site)
 var primary=entries[0]
 var y=g.view.y-73
 var pair=primary[1]!="talk"
 var x=roundf((g.view.x-(564 if pair else 436))*.5)
 g.button(x,y,137,51,tag,"mission",g.GOLD,"compass",17)
 g.button(x+147,y,182,51,primary[0],primary[1],MILK,"",17)
 if pair:
  var duo=g.site==6 and g.sim.has_child()
  g.button(x+339,y,118,51,"轮流说" if duo else "英语交流","duo" if duo else "talk",MILK,"chat",16)
  x+=128
 g.button(x+339,y,97,51,"更多","site_more",g.NAVY,"",17)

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
  items.push_front(["ruby","Ruby 的一天","ruby"])
  items.push_front(["play_meadow","亲子小剧场","playhouse"])
 items.push_front(["book","小镇任务","logbook"])
 var label="购物清单" if not g.sim.tasks.missing().is_empty() else "亲子厨房"
 if not family:label="食材清单" if not g.sim.tasks.missing().is_empty() else "共享厨房"
 items.push_front(["chat" if family else "grocery",label,"guide"])
 items.append(["compass",q[1],"go:"+str(q[0])])
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("091e2b50"))
 g.origin=Vector2(g.view.x-g.margin-456,(g.view.y-470)*.5).round()
 g.card(g.rect(0,0,456,470),g.CREAM,26,6,g.PAPER,2)
 g.button(16,12,138,44,"四季手记","seasons",g.TEAL,"planner",16)
 g.button(162,12,136,44,"英语足迹","learning",g.GOLD,"book",16)
 g.txt(g.Life.Climate.SEASONS[g.Life.Climate.season(g.s.day)]+" 第"+str(g.s.day)+"天",349,23,14,g.INK,1,88)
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
 g.txt(phrase,l+19,66,21,g.PAPER,0,w-89)
 if cn:g.txt(g.exchange[1],l+19,95,16,g.MINT,0,w-89)
 g.close_btn(r-44,17)
 g.button(l+w-61,15+(height-46)*.5,46,46,"","listen",g.GOLD,"sound")
 g.button(r-138,15,82,46,"中文","cn",g.MINT if cn else MILK,"",16)
 if g.sequence=="practice":g.button(r-171,71,170,46,"自由对话","chat_here",g.GOLD,"chat",17)
 if not g.answer_ok and not g.hidden:g.button(r-242,15,93,46,"先自答","hide",MILK,"",16)
 var center=g.view.x*.5
 if g.answer_ok:
  var next_text="换孩子接话" if g.parent_mode else ("返回复习" if g.sequence=="review" else "继续")
  var text_w=clampf(g.FONT.get_string_size(g.exchange[3],HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+96,365,r-l-156)
  var x=center-(text_w+146)*.5
  g.card(g.rect(x,h-85,text_w,64),g.MINT,18,3)
  g.txt(g.exchange[3],x+20,h-54,21,g.INK,0,text_w-90)
  g.button(x+text_w-57,h-76,46,46,"","repeat",g.PAPER,"sound")
  g.button(x+text_w+10,h-85,136,64,next_text,"next",g.TEAL)
  return
 var meaning=("我想问   " if g.parent_mode else "我想说   ")+g.exchange[2]
 if g.wrong>=0:meaning="再试试   ·   "+g.exchange[2]
 var width=clampf(g.FONT.get_string_size(meaning,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+42,176,r-l)
 var cy=h-50 if g.hidden else h-114
 var cx=center-75 if g.hidden else center
 g.card(g.rect(cx-width*.5,cy-22,width,44),GLASS,21,2,EDGE)
 g.txt(meaning,cx,cy-1,17,g.GOLD if g.wrong>=0 else g.PAPER,1,width-28)
 if g.hidden:
  g.button(cx+width*.5+10,cy-24,140,48,"看英文选项","hide",g.GOLD,"",17)
  return
 var bw=minf(366,floorf((r-l-20)/3.))
 for i in 3:
  var x=center+(i-1)*(bw+10)
  var line=g.exchange[g.options[i]]
  var rows=answer_lines(g,line,bw-26)
  var box=g.rect(x-bw*.5,h-81,bw,64)
  g.card(box,Color("ffd3c0") if g.wrong==i else g.PAPER,16,3)
  for k in rows.size():g.txt(rows[k],x,h-50+(2*k-rows.size()+1)*12,18,g.INK,1,bw-26)
  g.hit(box,"answer:"+str(i))

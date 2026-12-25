extends "res://scripts/interface.gd"

const StoreHours=preload("res://scripts/features/coast_night.gd")
var applicant="barista"
const HAGGLE=[
 ["It's eighty dollars a week, including utilities.","每周八十美元，水电费包含在内。","想问房租能便宜一点吗。","Would you be willing to lower the rent?","Can I have a glass of water?","Do you take credit cards?"],
 ["I can do seventy if you pay a week in advance.","如果预付一周，可以算七十。","确认押金也是七十美元吗。","Is the deposit seventy dollars too?","Is the bus stop nearby?","Can I keep a cat?"],
 ["The deposit is still eighty. Is that okay?","押金还是八十美元，可以吗？","同意这个价格，想先看一下房间。","That works. Could I see the room first?","Sorry, that's too expensive.","Is there a cheaper bus?"]]
const INTRO=[
 "Welcome to Maple Café!","Make yourself at home.","Fresh produce, right this way!","A good night's sleep awaits.","The bread just came out of the oven.","Take a moment to rest.","Welcome to our little school.","Ready for a ride?","How can I help you today?","Find a story you love.","Pick a bunch for a friend.","What would you like for dinner?","Would you like to deliver a parcel?","Come take a look around.","Where are you headed?"]
const INTRO_CN=["欢迎来到枫叶咖啡馆！","别拘束，就像在自己家一样。","新鲜果蔬，这边请！","今晚好好睡一觉吧。","面包刚出炉。","先休息一会儿吧。","欢迎来到我们的小学校。","准备好骑车了吗？","今天有什么能帮你的？","找个你喜欢的故事吧。","给朋友挑束花吧。","晚饭想吃点什么？","要帮忙送件包裹吗？","进来逛逛吧。","你要去哪儿？"]
const RECIPE=[
 ["small","large"],["hot","iced"],["dairy milk","oat milk"],["no sugar","one sugar"]]
const RECIPE_CN=[["小杯","大杯"],["热饮","冰饮"],["牛奶","燕麦奶"],["无糖","一份糖"]]
var conversation=0
var dialogue_index=0
var exchange=[]
var sequence=""
var talk_origin="site"
var hidden=false
var answer_ok=false
var wrong=-1
var options=[]
var feedback=""
var count_correct=0
var batch_index=0
var recipe=[]
var mix=[]
var wage=0
var check_result=false
var order_en=""
var order_cn=""
var was_correct=false
var address_target=-1
var from_place=-1
var map_return=""
var parent_mode=false
var together=false
var confirm_sleep=0
var speaker_index=0
var feedback_target="site"
var review_origin=""

func open(name):
 call("display",name)
func say_english(t):
 call("speak",t)
func reward_toast(t,after="site"):
 feedback=t
 feedback_target=after
 sim.save()
 open("result")
func enter(id):
 start_room(id)
 site=id
 site_page=0
 s.visit[str(id)]=true
 sim.reward(id+1,0)
 sim.save()
 open("site")
 var closed=StoreHours.closed(self,id)
 if closed!="":notice(closed)
func choices_for(i):
 var entries=venues.choices(self,i)
 # Keep deliveries and extension-provided primary actions ahead of defaults.
 if sim.has_child() or entries.is_empty():return entries
 var action=""
 var closed=StoreHours.closed(self,i)
 if closed!="":
  entries=entries.filter(func(row):return not row[1].begins_with("buy:"))
  for row in entries:
   if row[1] in ["ext/"+Life.KEY[i]+"/counter","ext/"+Life.KEY[i]+"/first_order"]:row[0]="英语购物练习  ·  已打烊"
 elif venues.learning!=null and venues.learning.Progress.due(s)==i and s.route!=i:
  action="ext/"+Life.KEY[i]+"/counter"
 elif entries[0][1]=="book" and i==6:action="talk"
 elif entries[0][1]=="cook" and (s.meals==0 or sim.late()):action="sleep"
 if action!="":
  var index=entries.find_custom(func(entry):return entry[1]==action)
  if index>0:entries.push_front(entries.pop_at(index))
 return entries
func site_pages(entries):
 return ceili(entries.size()/4.0) if entries.size()>5 else 1
func site_first():
 var entries=choices_for(site)
 if entries.is_empty():return "close"
 if (s.compact or not sim.has_child()) and not site_expanded:return entries[0][1]
 return entries[posmod(site_page,site_pages(entries))*4][1]
func greeting():
 var closed=StoreHours.closed(self,site)
 if closed!="":return ["We’re closed, but we can still chat.",closed]
 var line=venues.greeting(self,site)
 if not line.is_empty():return line
 if sim.tasks.stage(site)>0:return ["Ready to finish that favor?","还记得上次的小任务吗？"]
 if sim.tasks.count_for(site)>0 and sim.tasks.cleared(site)>=sim.tasks.count_for(site):return ["Thanks for all your help, Alex!","你帮了我不少忙，谢谢！"]
 if site==0 and s.employed:
  if s.shift>=2:return ["Great work! See you tomorrow.","今天辛苦了，明天见！"]
  if s.shift==1:return ["Can you cover another shift?","还能再帮忙上一班吗？"]
  return ["Good to see you, Alex. Ready to work?","见到你真好，准备上班了吗？"]
 if site==1 and sim.housed():return ["Welcome back! How was your day?","回来啦，今天过得怎么样？"]
 if site==1 and s.deal:return ["As we agreed, seventy a week.","说好的，房租每周七十美元。"]
 if s.route==site:return ["Is that parcel for me?","那件包裹是给我的吗？"]
 if sim.greet(site+1)>=8:return ["Hey, Alex! Nice to see you again.","嗨，Alex！很高兴又见到你。"]
 return [INTRO[site],INTRO_CN[site]]
func draw_site():
 if not sim.has_child():
  quiet.counter(self)
  return
 if s.compact and not site_expanded:
  quiet.site(self)
  return
 var entries=choices_for(site)
 var count=site_pages(entries)
 site_page=posmod(site_page,count)
 var x=view.x-margin-369
 # Keep the controls in the same place even on a short final page.
 var h=229+(5 if count>1 else entries.size())*51
 if count>1:entries=entries.slice(site_page*4,site_page*4+4)
 var y=(view.y-h)*.5
 origin=Vector2(x,y).round()
 card(rect(0,0,369,h),CREAM,23,6,WHITE,2)
 txt(Life.ZH[site],20,33,23)
 close_btn(311,12,"site_more" if s.compact else "close")
 txt(Life.PEOPLE[site+1]+"    ·    好感 "+str(sim.greet(site+1)),21,64,15,TEAL)
 card(rect(16,86,337,86),PAPER,13,1)
 var lines=greeting()
 txt(lines[0],29,110,18,INK,0,266)
 txt(lines[1] if s.cn else "English only",29,145,15,SLATE,0,270)
 button(300,104,44,45,"","intro",GOLD,"sound")
 var info="$"+str(s.cash)+"     体力 "+str(s.energy)+"     "+sim.time_label()
 if site==8:info="钱包 $"+str(s.cash)+"     存款 $"+str(s.bank)
 if site==1 and sim.housed():info=sim.lease_label()+"   ·   快捷食材 "+str(s.meals)+" 份"
 txt(info,184,193,15,SLATE,1,326)
 for j in entries.size():button(16,214+j*51,337,44,entries[j][0],entries[j][1],GOLD if j==0 else (MINT if entries[j][1]=="talk" else PAPER),"",17)
 if count>1:draw_page_buttons(16,418,337,"page_site",site_page,count)
 origin=Vector2.ZERO
 venues.people.site_buttons(self)
 var tag="实景任务"
 var detail=""
 var kind=venues.kind(site)
 if kind=="market":
  tag="推车购物"
  detail="清单  ·  "+sim.tasks.menu()[1]
 elif kind=="kitchen":
  tag="共享厨房"
  detail=("和 Ruby 做" if sim.has_child() else "准备做")+sim.tasks.menu()[1]
 else:
  tag="实景任务    "+str(sim.tasks.cleared(site))+" / "+str(sim.tasks.count_for(site))
  detail=sim.tasks.job(site).title
 card(rect(margin,view.y-163,274,80),TEAL,18,4,CREAM,2)
 pic("compass",margin+32,view.y-123,39)
 txt(tag,margin+61,view.y-139,20,CREAM,0,186)
 txt(detail,margin+61,view.y-108,16,GOLD,0,188)
 txt("→",margin+250,view.y-123,20,CREAM,1)
 hit(rect(margin,view.y-163,274,80),"mission")
 button(margin,view.y-71,130,52,"出门","leave",PAPER,"house")
 button(margin+144,view.y-71,130,52,"逛逛","close",PAPER,"compass")
func draw_result():
 panel(632,305,Life.EN[site] if room>=0 else "枫叶湾","cash")
 card(rect(23,81,586,110),PAPER,13,1)
 txt(feedback,316,118,22,INK,1,548)
 txt("钱包 $"+str(s.cash)+"     体力 "+str(s.energy)+"     "+sim.time_label(),316,160,17,TEAL,1)
 button(22,220,278,59,"继续","resultback",TEAL)
 button(312,220,297,59,"去下个地点","go:"+str(sim.quest()[0]),GOLD,"map")
func draw_sleep():
 var title="第 "+str(s.day)+" 天   ·   晚安"
 panel(612,313,title,"moon")
 txt("结束今天的生活，明早 08:00 醒来？",306,108,21,INK,1)
 txt("今天赚到 $"+str(s.pay)+"     ·     已学 "+str(venues.learning.count_all(s))+" 句",306,151,17,TEAL,1)
 var cost="住宿免费"
 if site==1:cost="在自己的公寓里入睡"
 elif s.day>3:cost="今晚收取 $24 住宿费" if s.cash>=24 else "余额不足，店主为你提供一晚应急床位"
 txt(cost,306,190,16,SLATE,1)
 button(23,232,251,56,"再逛一会儿","site")
 button(287,232,302,56,"睡觉，保存日记","restnight",TEAL,"moon")

func begin_exchange(kind,scene=0,num=0,return_to="site",actor=-1,pair=false,job="barista"):
 if (scene==15 or pair or actor==16) and not sim.has_child():return
 applicant=job
 together=pair
 parent_mode=pair
 speaker_index=actor
 conversation=scene
 dialogue_index=num
 sequence=kind
 talk_origin=return_to
 set_row()
func set_row():
 match sequence:
  "hire":exchange=sim.careers.jobs[applicant].interview[dialogue_index]
  "haggle":exchange=HAGGLE[dialogue_index]
  _:exchange=sim.talks[conversation][dialogue_index]
 if parent_mode:
  var rows=sim.talks[15]
  var a=rows[dialogue_index]
  var b=rows[(dialogue_index+13)%rows.size()]
  var c=rows[(dialogue_index+31)%rows.size()]
  exchange=["Your turn to ask!","家长先说一句英语，再把屏幕交给孩子。",a[1],a[0],b[0],c[0]]
 answer_ok=false
 wrong=-1
 hidden=s.recall
 options=[3,4,5]
 options.shuffle()
 open("talk")
func respond(j):
 if answer_ok or hidden:return
 if options[j]!=3:
  wrong=j
  if not parent_mode and sequence in ["practice","review"]:sim.mistake(conversation,dialogue_index)
  venues.emit_event(self,"reply",{"deck":conversation,"row":dialogue_index,"mode":sequence,"correct":false,"parent":parent_mode})
  return
 answer_ok=true
 if not parent_mode and sequence in ["practice","review"]:sim.mastered(conversation,dialogue_index,speaker_index,wrong<0)
 venues.emit_event(self,"reply",{"deck":conversation,"row":dialogue_index,"mode":sequence,"correct":true,"parent":parent_mode})
func next_row():
 if not answer_ok:return
 if parent_mode:
  parent_mode=false
  set_row()
  return
 if sequence=="review":
  open_book(book_mode,true)
  return
 dialogue_index+=1
 if sequence=="practice":
  if dialogue_index%5==0:
   reward_toast("这组对话已完成，可以在表达手册中回听。",talk_origin)
  else:
   parent_mode=together
   set_row()
 elif sequence=="hire" and dialogue_index<sim.careers.jobs[applicant].interview.size():set_row()
 elif sequence=="haggle" and dialogue_index<HAGGLE.size():set_row()
 elif sequence=="hire":
  if not sim.hire(applicant):
   reward_toast("面试复习完成！本次练习不消耗游戏时间。",talk_origin)
   return
  venues.emit_event(self,"hired",{"job":applicant})
  reward_toast("面试通过！"+sim.careers.jobs[applicant].title+"每班 $"+str(sim.careers.base(applicant))+" 起，全对再得 $9。",talk_origin)
 else:
  s.deal=true
  s.rate=70
  sim.reward(2,3)
  sim.event("I negotiated a lower rent.")
  reward_toast("房东同意每周收 $70，首次入住另付 $80 押金。")
func draw_talk():
 var scripted=sequence in ["hire","haggle"]
 var title=sim.careers.jobs[applicant].title+"面试" if sequence=="hire" else ("公寓议价" if sequence=="haggle" else ("亲子接话" if conversation==15 else Life.ZH[conversation]+"  ·  英语交流"))
 if together:title="轮到家长提问" if parent_mode else "轮到孩子接话"
 var size=sim.careers.jobs[applicant].interview.size() if sequence=="hire" else (HAGGLE.size() if scripted else sim.talks[conversation].size())
 if s.compact or not sim.has_child():
  quiet.talk(self,title,size)
  return
 panel(796,449,title+"     "+str(dialogue_index+1)+" / "+str(size),"chat")
 if sequence=="practice":button(349,13,130,44,"自由对话","chat_here",MINT,"chat",16)
 button(489,13,119,43,"中文 "+("开" if s.cn else "关"),"cn",PAPER,"",16)
 if not answer_ok:button(616,13,111,43,"先自答" if not hidden else "看选项","hide",GOLD,"",16)
 card(rect(22,79,752,95),PAPER,15,2)
 txt(exchange[0],42,108 if s.cn else 125,23,INK,0,655)
 if s.cn:txt(exchange[1],42,148,17,SLATE,0,652)
 button(703,100,53,49,"","listen",MINT,"sound")
 txt("你想问" if parent_mode else "你的意思",28,205,16,TEAL)
 txt(exchange[2],111,205,19,INK,0,656)
 if answer_ok:
  card(rect(22,238,752,96),MINT,16,2)
  txt(exchange[3],41,271,23,INK,0,645)
  txt("请把这句话读给孩子听，再换孩子来答。" if parent_mode else "跟读这句话，试试换成你自己的回答。",41,309,15,TEAL)
  button(703,261,53,49,"","repeat",PAPER,"sound")
  button(23,363,750,60,"换孩子接话" if parent_mode else ("返回复习记录" if sequence=="review" else "继续"),"next",TEAL,"",20)
 elif hidden:
  txt("先自己说一遍，再对照选项。",397,287,22,TEAL,1)
  button(24,355,748,61,"显示英文选项","hide",TEAL)
 else:
  for j in 3:
   var y=233+j*61
   button(22,y,752,54,"","answer:"+str(j),Color("ffd3c0") if wrong==j else PAPER)
   txt(["A","B","C"][j],49,y+26,18,TEAL,1)
   txt(exchange[options[j]],74,y+26,20,INK,0,678)
  txt("意思不太对，再试一次" if wrong>=0 else ("先想想你会怎么说，再选一句" if scripted or parent_mode else "答对自动记入表达手册"),398,428,15,CORAL if wrong>=0 else SLATE,1)
func open_book(mode=0,retain=false):
 book_mode=mode
 if not retain:
  page_number=0
  if page!="book":review_origin=page
 records_list=s.bad.duplicate() if mode==1 else s.book.keys()
 if not sim.has_child():records_list=records_list.filter(func(code):return not code.begins_with("15-"))
 records_list.reverse()
 page_number=clampi(page_number,0,maxi(0,ceili(records_list.size()/5.0)-1))
 open("book")
func draw_book():
 var total=500 if sim.has_child() else 450
 panel(798,446,"表达手册   ·   %d / %d"%[s.book.size(),total],"book")
 button(303,13,126,44,"英语足迹","learning",MINT,"book",16)
 button(439,13,124,43,"已掌握","learned",TEAL if book_mode==0 else PAPER)
 button(575,13,151,43,"易错句   "+str(s.bad.size()),"mistakes",GOLD if book_mode==1 else PAPER)
 if records_list.is_empty():
  pic("book",399,166,77)
  txt("到镇上和居民聊几句吧" if book_mode==0 else "暂时没有错句",399,244,23,INK,1)
  txt("每个地点有 30 句场景对话，学校和公寓还有亲子问答。" if sim.has_child() else "小镇有 15 个地点，每个地点可以练习 30 句场景对话。",399,295,17,SLATE,1)
 for j in 5:
  var n=j+page_number*5
  if n>=records_list.size():break
  var digits=records_list[n].split("-")
  var id=int(digits[0])
  var row=sim.talks[id][int(digits[1])]
  var y=75+j*61
  button(20,y,757,56,"","review:"+str(n),PAPER)
  txt(Life.ZH[id] if id<15 else "亲子接话",33,y+28,15,TEAL,0,97)
  txt(row[3],143,y+17,17,INK,0,549)
  txt(row[2],143,y+41,14,SLATE,0,549)
  button(716,y+5,46,44,"","read:"+str(n),MINT,"sound")
 button(23,386,157,45,"上一页","turn:-1")
 button(616,386,157,45,"下一页","turn:1")
 txt(str(page_number+1)+" / "+str(maxi(1,ceili(records_list.size()/5.0))),398,408,17,INK,1)

func settle_shift(key,correct,total,before_save:Callable=Callable()):
 var pay=sim.careers.finish(sim,key,correct,total,before_save)
 if not pay.is_empty():
  venues.emit_event(self,"shift_completed",pay)
  if pay.promoted:venues.emit_event(self,"promoted",pay)
 return pay
func begin_shift():
 if not s.employed or room!=0:return
 if sim.careers.blocked()!="":
  notice(sim.careers.blocked())
  return
 count_correct=0
 batch_index=0
 next_drink()
func next_drink():
 mix=[-1,-1,-1,-1]
 var last=recipe.duplicate()
 recipe=[randi()%2,randi()%2,randi()%2,randi()%2]
 if recipe==last:recipe[0]=1-recipe[0]
 check_result=false
 order_en=["I'd like a ","Can I get a ","I'll have a "][batch_index]+RECIPE[0][recipe[0]]+" "+RECIPE[1][recipe[1]]+" latte with "+RECIPE[2][recipe[2]]+", "+RECIPE[3][recipe[3]]+"."
 order_cn="来一杯"+RECIPE_CN[0][recipe[0]]+RECIPE_CN[1][recipe[1]]+"拿铁，"+RECIPE_CN[2][recipe[2]]+"，"+RECIPE_CN[3][recipe[3]]+"。"
 hint=false
 open("shift")
func serve():
 if check_result:
  batch_index+=1
  if batch_index>=3:
   var pay=settle_shift("barista",count_correct,3)
   wage=pay.get("wage",0)
   var msg="做对 "+str(count_correct)+" 杯，收入 $"+str(wage)
   msg+="   ·   晋升为"+sim.careers.promoted("barista") if pay.get("promoted",false) else "   ·   职业积分 "+str(sim.careers.record("barista").points)
   if sim.is_solo() and pay.get("promoted",false) and pay.level==1:msg+="，可选晋升方向"
   reward_toast(msg)
  else:next_drink()
 elif -1 in mix:notice("还有配方没有选择")
 else:
  was_correct=mix==recipe
  if was_correct:count_correct+=1
  check_result=true
func draw_shift():
 panel(798,447,"咖啡师    ·   第 "+str(batch_index+1)+" / 3 杯","cup")
 txt("预计工资  $"+str(sim.careers.base("barista")+count_correct*3),717,34,17,TEAL,2)
 card(rect(19,76,760,98),PAPER,13,1)
 txt(order_en,37,105,21,INK,0,644)
 txt(order_cn if hint or check_result else "根据顾客的订单选择配方",37,146,17,SLATE,0,617)
 button(706,97,56,54,"","order",GOLD,"sound")
 draw_drink()
 for i in 4:
  var y=183+i*53
  txt(["杯型","温度","奶类","糖量"][i],288,y+21,17,SLATE)
  for j in 2:
   var fill=MINT if mix[i]==j else PAPER
   if check_result:fill=GOLD if recipe[i]==j else (Color("ffc1a8") if mix[i]==j else PAPER)
   var x=344+j*219
   button(x,y,210,44,"","mix:"+str(i*2+j) if not check_result else "",fill)
   txt(RECIPE_CN[i][j],x+15,y+21,17,INK)
   txt(RECIPE[i][j],x+195,y+21,15,TEAL,2,104)
   if mix[i]==j:card(rect(x+4,y+10,4,24),TEAL,2,0)
 if check_result:
  txt("做对了，获得 $3 小费" if was_correct else "金色为正确配方",142,404,17,TEAL if was_correct else CORAL,1)
 else:button(22,383,238,46,"隐藏提示" if hint else "查看中文提示","hint",PAPER,"",17)
 button(283,395,491,40,("领取工资" if batch_index==2 else "下一位顾客") if check_result else "完成这杯拿铁","serve",TEAL,"cup",18)
func bean_oval(p,rx,ry,c):
 var points=PackedVector2Array()
 for k in 36:points.append(p+Vector2(cos(k*TAU/36)*rx,sin(k*TAU/36)*ry))
 ui.draw_colored_polygon(points,c)
func drink_band(p,w1,w2,h1,h2,c):
 ui.draw_colored_polygon(PackedVector2Array([p+Vector2(-w1,h1),p+Vector2(w1,h1),p+Vector2(w2,h2),p+Vector2(-w2,h2)]),c)
func draw_drink():
 card(rect(22,183,238,189),Color("ffe0a2"),15,0)
 var p=origin+Vector2(141,350)
 var height=114 if mix[0]!=0 else 91
 var w=53 if mix[0]!=0 else 49
 var base=Color("fffdf3") if mix[2]<0 else (Color("e09c53") if mix[2]==1 else Color("efc688"))
 bean_oval(p+Vector2(5,5),65,11,Color("e6b363"))
 bean_oval(p,37,9,Color("bc8a5f"))
 drink_band(p,w+2,37,-height,0,Color("a47955"))
 bean_oval(p-Vector2(0,1),34,7,base)
 drink_band(p,w,34,-height,-1,base)
 drink_band(p,w-2,w-8,-height,-height+25,Color("944e37"))
 drink_band(p,w-6,38,-height+24,-height+68,TEAL)
 bean_oval(p-Vector2(0,height),w+1,12,Color("fff6dc"))
 bean_oval(p-Vector2(0,height),w-4,9,Color("8d4837"))
 var logo=p-Vector2(0,height-47)
 ui.draw_circle(logo,16,CREAM,true,-1,true)
 pic("cup",141,350-height+47,23)
 if mix[1]==1:
  for i in 4:
   var q=p+Vector2(-32+i*21,-height+(-3 if i%2 else 1))
   card(Rect2(q-Vector2(8,6),Vector2(16,12)),Color("cae7ece8"),4,0,WHITE)
  ui.draw_line(p+Vector2(20,-height),p+Vector2(33,-height-34),Color("ed6252"),7,true)
 elif mix[1]==0:
  for i in 3:
   var prev=p+Vector2((i-1)*18,-height-15)
   for j in 11:
    var q=p+Vector2((i-1)*18+sin(time*3+j*.6+i*2)*4,-height-16-j*2.1)
    ui.draw_line(prev,q,WHITE,3,true)
    prev=q
 if mix[3]==1:
  card(Rect2(p+Vector2(48,-12),Vector2(19,18)),WHITE,5,2,CREAM)
  card(Rect2(p+Vector2(63,-22),Vector2(18,17)),WHITE,4,1,Color("eadcbb"))

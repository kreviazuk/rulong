extends RefCounted
const Book=preload("res://scripts/features/learning_book.gd")
const C="screen/learning/"
const PEACH=Color("ffdebd")
const SKY=Color("ccedf2")
const INDIGO=Color("295475")
const ROSE=Color("f5af9c")
const LABELS=["家具","花园","别墅","餐厅","商圈","海外","岛屿"]
func paint(g,f):
 match f.mode:
  "hub":hub(g,f)
  "places","people":places(g,f)
  "deck":deck(g,f)
  "practice","finish":practice(g,f)
  "list":listing(g,f)
  "summary":summary(g,f)
  "report":report(g,f)
  "words":dictionary(g,f)
  "chat":chat(g,f)
func lines(g,text,x,y,w,size,ink):
 g.venues.people.ruby.ui.lines(g,text,x,y,w,size,ink)
func level(g,f):
 g.button(662,12,182,46,"模式 · "+f.MODES[f.level],C+"level",g.GOLD,"",17)
func hub(g,f):
 g.panel(926,466,"英语足迹","book")
 g.button(232,12,123,46,"逛街",C+"shops",g.GOLD,"",17)
 g.button(365,12,141,46,"我的素材",C+"list:custom",g.PAPER,"",17)
 g.button(516,12,135,46,"收藏 "+str(Book.saved(g.s).size()),C+"list:saved",g.PAPER,"",17)
 g.button(661,12,183,46,"复习 "+str(f.ready.size()),C+"list:due",g.MINT,"planner",17)
 g.card(g.rect(19,68,888,165),g.NAVY,18,2)
 var total=f.total
 var target=0
 while target<7 and total>=Book.GOALS[target]:target+=1
 g.txt("已掌握  %d 句"%total,44,103,25,g.WHITE,0,239)
 g.txt("全部解锁" if target==7 else "再学 %d 句，解锁%s"%[Book.GOALS[target]-total,Book.PRIZES[target]],45,143,17,g.MINT,0,253)
 g.button(42,172,116,44,"看记录",C+"list:known",g.PAPER,"",16)
 g.button(167,172,121,44,"学习周报",C+"report",g.MINT,"",16)
 var start=352
 for i in 6:
  var a=g.origin+Vector2(start+i*83,143)
  g.ui.draw_line(a,a+Vector2(83,0),Color("477473"),6)
  var val=clampf((total-Book.GOALS[i])/float(Book.GOALS[i+1]-Book.GOALS[i]),0.,1.)
  if val>0:g.ui.draw_line(a,a+Vector2(83*val,0),g.GOLD,6)
 for i in 7:
  var x=start+i*83
  var done=i<target
  var active=i==target
  g.txt(str(Book.GOALS[i]),x,101,16,g.GOLD if done or active else SKY,1,76)
  var point=g.origin+Vector2(x,143)
  g.ui.draw_circle(point,26 if active else 23,g.GOLD if done else g.CREAM if active else Color("507778"),true,-1,true)
  if active:g.ui.draw_circle(point,30,g.GOLD,false,2,true)
  g.pic(["keyring","play_meadow","house","stand","banking","play_train","play_island"][i],x,143,32)
  g.txt(LABELS[i],x,194,17,g.GOLD if done or active else g.MINT,1,75)
 g.hit(g.rect(309,70,590,157),C+"estate")
 var cards=[
  ["场景练习","25 个地点","book","places",g.GOLD],
  ["自由对话","16 位居民" if g.sim.has_child() else "15 位居民","chat","chat",g.MINT],
  ["我的海湾","%d / 7 已解锁"%target,"house","estate",PEACH],
  ["出发旅行","10 处目的地","compass","travel",SKY]]
 for i in 4:
  var a=cards[i]
  var x=20+i*224
  g.card(g.rect(x,249,214,107),a[4],17,3)
  g.pic(a[2],x+43,302,52)
  g.txt(a[0],x+82,286,21,g.INK,0,123)
  g.txt(a[1],x+82,319,15,g.SLATE,0,125)
  g.hit(g.rect(x,249,214,107),C+a[3])
 g.card(g.rect(20,371,886,76),g.PAPER,15,2)
 g.txt(Book.ZH[f.place]+"   ·   "+str(f.spans[f.place])+" / 200",43,396,19,g.INK,0,393)
 g.bar(44,421,388,f.spans[f.place]/200.)
 g.button(459,383,163,52,f.MODES[f.level]+" 切换",C+"level",g.MINT,"",18)
 g.button(633,383,260,52,"继续练习" if f.spans[f.place] else "开始练习",C+"deck",g.TEAL,"sound",18)
func places(g,f):
 var people=f.mode=="people"
 g.panel(926,466,"和谁聊聊" if people else "选择练习场景","chat" if people else "map")
 if not people:level(g,f)
 var total=(16 if g.sim.has_child() else 15) if people else Book.AREAS.size()
 var columns=4 if total==16 else 5
 var w=895./columns
 var h=380./ceili(float(total)/columns)
 for i in total:
  var x=19+i%columns*w
  var y=70+i/columns*h
  var bg=g.PAPER if i<15 else g.MINT
  var box=g.rect(x,y,w-8,h-8)
  g.card(box,bg,14,2)
  var text=g.Life.PEOPLE[i+1] if people else Book.ZH[i]
  var detail=(Book.ZH[i] if i<15 else "亲子时光") if people else "%d / 200"%f.spans[i]
  g.txt(text,x+(w-8)*.5,y+h*.32,19,g.INK,1,w-19)
  g.txt(detail,x+(w-8)*.5,y+h*.66,15,g.TEAL,1,w-16)
  g.hit(box,C+("npc:" if people else "place:")+str(i))
func deck(g,f):
 g.panel(926,466,Book.ZH[f.place]+"   ·   %d / 200"%f.spans[f.place],"book")
 level(g,f)
 if f.place<15:g.button(477,12,172,46,"和 "+g.Life.PEOPLE[f.place+1]+" 聊聊",C+"chat",g.MINT,"chat",16)
 var start=f.place*200
 var known=Book.known(g.s)
 for k in 20:
  var x=19+(k%5)*179
  var y=71+(k/5)*76
  var count=0
  for j in 10:
   if known.has(str(start+k*10+j)):count+=1
  var box=g.rect(x,y,171,68)
  g.card(box,g.GOLD if k==f.batch and count<10 else g.MINT if count==10 else g.PAPER,14,2)
  g.txt("第 %d 组"%(k+1),x+13,y+24,17,g.INK,0,85)
  g.txt("%d/10"%count,x+157,y+23,15,g.SLATE,2,55)
  g.bar(x+13,y+45,145,count/10.)
  g.hit(box,C+"unit:"+str(k))
 var text={"选回答":"听一句英语，根据中文意思选出要说的话。","拼句子":"把短语拼成一句完整的回应。","自己说":"说出或输入英文，支持常见缩写和礼貌变体。"}[f.MODES[f.level]]
 g.txt(text,24,413,17,g.SLATE,0,561)
 g.button(639,384,266,61,"练习第 %d 组"%(f.batch+1),C+"unit:"+str(f.batch),g.TEAL,"sound",18)
func input_controls(g,f,y):
 var state=f.voice.pending
 if f.voice.has_mic():
  var label="说英语"
  if state=="listening":label="说完了"
  elif state=="loading":label="准备中"
  elif state=="permission":label="请授权"
  g.button(626,y,118,55,label,C+"mic",g.CORAL if state=="listening" else g.MINT,"",17)
 g.button(754,y,149,55,"发送" if f.mode=="chat" else "试一试" if f.mode=="drill" else "核对",C+"send",g.TEAL if state=="" else g.PALE,"",18)
func practice(g,f):
 var done=f.mode=="finish"
 var text=f.title+"    %d / %d"%[f.cursor+1,f.queue.size()]
 g.panel(926,466,text,"book")
 g.button(728,12,116,46,"中文 "+("开" if f.cn else "关"),C+"cn",g.MINT,"",16)
 if not done:
  g.button(480,12,119,46,"先跳过",C+"skip",g.PAPER,"",16)
  g.button(609,12,109,46,"提示",C+"hint",g.GOLD,"sound",16)
 g.card(g.rect(20,69,886,89),g.NAVY,16,2)
 lines(g,f.line[2],40,100 if f.cn else 112,777,21,g.CREAM)
 if f.cn:g.txt(f.line[3],40,136,17,g.MINT,0,770)
 g.button(836,88,53,51,"",C+("question" if done else "listen"),g.GOLD,"sound")
 g.txt("你想说",25,188,16,g.TEAL)
 g.txt(f.line[1],100,188,19,g.INK,0,793)
 if done:
  g.card(g.rect(20,220,886,90),g.MINT,16,1)
  lines(g,f.line[0],38,263,760,22,g.INK)
  g.button(835,237,54,53,"",C+"listen",g.PAPER,"sound")
  var note="已掌握，重练不重复计数" if f.old else "掌握新表达  +1"
  if f.message!="":note=f.message
  if f.award>=0:note="刚刚解锁了"+Book.PRIZES[f.award]
  g.txt(note,29,344,18,g.TEAL,0,563)
  if f.award>=0:g.button(690,320,215,48,"去我的海湾",C+"estate",g.GOLD,"house",16)
  g.button(20,382,144,62,"已收藏" if f.current in Book.saved(g.s) else "收藏",C+"star",g.GOLD,"",18)
  g.button(175,382,150,62,"查单词",C+"words",g.PAPER,"",18)
  g.button(336,382,160,62,"重练",C+"again",g.PAPER,"",18)
  g.button(507,382,399,62,"下一句" if f.cursor+1<f.queue.size() else "完成这组",C+"next",g.TEAL,"",19)
  return
 if f.level==0:
  for i in 3:
   g.button(20,216+i*70,886,61,f.choices[i],C+"pick:"+str(i),g.MINT if f.reveal and i==f.right else PEACH if f.wrong==i else g.PAPER,"",20)
  if f.wrong>=0:g.txt("换一种说法试试。",463,436,16,g.CORAL,1)
 elif f.level==1:
  g.card(g.rect(20,218,885,82),g.PAPER,16,1)
  lines(g,f.line[0] if f.reveal else f.response()+" …",38,258,729,20,g.TEAL if f.reveal else g.INK)
  g.button(794,232,98,52,"撤回",C+"undo",g.MINT,"",17)
  for j in f.parts.size():
   var i=f.order[j]
   var x=20+(j%3)*299
   var y=316+(j/3)*67
   if i in f.picked:g.card(g.rect(x,y,288,58),g.PALE,14,0)
   else:g.button(x,y,288,58,f.parts[i],C+"tile:"+str(i),PEACH if f.wrong==i else g.PAPER,"",19)
 else:
  if f.reveal:lines(g,f.line[0],31,237,849,19,g.TEAL)
  input_controls(g,f,276)
  g.txt(f.message if f.message!="" else "可以用常见缩写和礼貌说法。请留意数量和否定词。",464,378,17,g.SLATE,1,872)
func listing(g,f):
 g.panel(926,466,f.title+"   ·   "+str(f.queue.size()),"book")
 level(g,f)
 if f.collection=="custom":g.button(434,12,217,46,"从剪贴板导入",C+"import",g.MINT,"",17)
 if f.queue.is_empty():
  g.pic("book",464,172,79)
  var tips={"saved":"答完一道题后，点「收藏」就能保存在这里。","due":"今天没有待复习的表达。","known":"先从一个熟悉的生活场景开始吧。","custom":"每行写一句，英文和中文之间用 | 或制表符分开。"}
  g.txt(tips[f.collection],463,252,20,g.INK,1,813)
  if f.collection=="custom":g.txt("Time to put your toys away. | 该收玩具了。" if g.sim.has_child() else "Can I pay by card? | 可以刷卡吗？",463,306,17,g.TEAL,1)
  return
 for i in 5:
  var idx=f.list_page*5+i
  if idx>=f.queue.size():break
  var data=Book.row(g.s,f.queue[idx])
  if data.is_empty():continue
  var y=69+i*63
  g.card(g.rect(19,y,887,57),g.PAPER,12,1)
  g.txt(data[0],33,y+17,17,g.INK,0,668)
  g.txt(data[1],33,y+41,15,g.SLATE,0,668)
  g.button(720,y+5,52,47,"",C+"sound:"+str(idx),g.MINT,"sound")
  g.button(782,y+5,113,47,"从这句练",C+"practice:"+str(idx),g.GOLD,"",16)
 var pages=ceili(f.queue.size()/5.)
 if pages>1:g.draw_page_buttons(260,398,410,C+"page",f.list_page,pages)
func summary(g,f):
 g.panel(704,364,"练习小结","book")
 g.pic("play_stars",352,124,80)
 g.txt("已练习 %d 句"%f.queue.size(),352,198,24,g.TEAL,1)
 g.txt("累计掌握 %d 句"%f.count_all(g.s),352,237,18,g.SLATE,1)
 g.button(21,278,192,59,"再来一遍",C+"again",g.PAPER)
 g.button(223,278,192,59,"返回","back",g.MINT)
 if f.home=="deck" and f.batch<19:g.button(425,278,257,59,"继续下一组",C+"continue",g.GOLD)
 else:g.button(425,278,257,59,"完成","back",g.GOLD)
func report(g,f):
 g.panel(820,444,"近七天 · 学习周报","planner")
 g.card(g.rect(20,72,780,280),g.NAVY,18,2)
 var max_count=maxi(1,f.report.max())
 var total=0
 for i in 7:
  total+=f.report[i]
  var x=88+i*108
  var h=maxf(5,160.*f.report[i]/max_count)
  g.card(g.rect(x-25,291-h,50,h),g.GOLD if i==6 else g.MINT,8,0)
  g.txt(str(f.report[i]),x,268-h,18,g.CREAM,1)
  if g.s.day+i>=7:g.txt("今天" if i==6 else "第 %d 天"%(g.s.day+i-6),x,319,16,g.WHITE,1)
 g.txt("新增 %d 句    ·    累计掌握 %d 句    ·    待复习 %d 句"%[total,f.total,f.ready.size()],410,389,19,g.TEAL,1,772)
func dictionary(g,f):
 g.panel(926,466,"逐词听读","book")
 var text=f.chat.line if f.return_to=="chat" else [f.line[0],f.line[1]]
 lines(g,text[0],28,95,857,20,g.INK)
 if text[1]!="":g.txt(text[1],30,142,17,g.SLATE,0,846)
 var first=int(f.term/18)*18
 for j in mini(18,f.words.size()-first):
  var i=j+first
  g.button(22+(j%6)*148,173+(j/6)*53,138,46,f.words[i],C+"word:"+str(i),g.GOLD if i==f.term else g.PAPER,"",17)
 g.card(g.rect(21,342,883,102),g.NAVY,14,2)
 g.button(39,366,59,55,"",C+"listen",g.GOLD,"sound")
 g.txt(f.words[f.term],118,372,20,g.GOLD,0,529)
 g.txt(f.meaning(),118,414,18,g.WHITE,0,752)
 if f.words.size()>18:g.button(715,351,171,45,"更多单词",C+"word:"+str((first+18)%f.words.size() if first+18<f.words.size() else 0),g.MINT,"",16)
func chat(g,f):
 var c=f.chat
 var name=c.name_of(g)
 g.panel(926,466,name+"    ·    自由对话","chat")
 if c.order.is_empty():g.button(456,12,130,46,"清除记忆",C+"forget",g.PAPER,"",16)
 g.button(596,12,114,46,"查单词",C+"words",g.MINT,"book",16)
 if c.npc in c.Catalog.SHOPS and c.order.is_empty():
  g.button(323,12,123,46,"看价目表",C+"menu",g.MINT,"",16)
 if f.trade.shopping and c.order.is_empty():
  g.button(720,12,124,46,"返回练习" if f.trade.return_to_card else "回到商店","back",g.GOLD,"",17)
 elif c.order.is_empty():g.button(720,12,124,46,"换个人",C+"switch",g.GOLD,"",17)
 else:g.txt("余额  $%d"%g.s.cash,784,36,17,g.TEAL,1,120)
 g.card(g.rect(20,68,211,202),g.PAPER,14,2)
 f.stage.draw(g,25,73,201,192)
 g.card(g.rect(245,68,660,120),g.NAVY,16,2)
 lines(g,c.line[0],261,115 if f.cn and c.line[1]!="" else 130,569,20,g.WHITE)
 if c.line[1]!="" and f.cn:g.txt(c.line[1],262,160,16,g.MINT,0,548)
 g.button(839,103,54,52,"",C+"listen",g.GOLD,"sound")
 g.card(g.rect(245,199,660,70),g.PAPER,15,1)
 var mine=c.last if c.last!="" else "和 "+name+" 说点什么吧。"
 lines(g,mine,264,234,615,18,g.INK if c.last!="" else g.SLATE)
 if not c.order.is_empty():
  var q=c.order
  var local=g.room==c.npc
  f.trade.Art.draw(g.ui,c.npc,g.origin+Vector2(66,323),36.)
  g.txt(q.label+(" · "+q.sugar if c.npc==0 else ""),120,308,20,g.INK,0,544)
  g.txt(q.summary if f.cn else c.Catalog.MENU[c.npc][1],120,340,16,g.SLATE,0,544)
  g.txt("合计  $%d"%q.cost,880,307,23,g.TEAL,2,193)
  g.txt("付款后 $%d"%(g.s.cash-q.cost) if g.s.cash>=q.cost else "余额不足",880,339,16,g.SLATE if g.s.cash>=q.cost else g.CORAL,2,194)
  var edit=c.npc not in [7,11]
  var pay_x=460 if edit else 309
  g.button(22,380,203 if edit else 277,62,"取消订单",C+"cancel",g.PAPER)
  if edit:g.button(235,380,215,62,"改一下",C+"revise",g.MINT)
  g.button(pay_x,380,904-pay_x,62,"确认购买" if local else "到"+c.Catalog.MENU[c.npc][0]+"确认",C+("buy" if local else "arrive"),g.TEAL)
  if c.status!="":g.txt(c.status,456,363,15,g.CORAL,1)
  return
 input_controls(g,f,286)
 var note="AI 在本机生成，回答可能有误。" if c.live else "只在本机记住称呼、喜好和点单。"
 if c.npc in c.Catalog.SHOPS and not c.live:note="问价、点单或聊聊天。点例句可切换不同说法。"
 if not c.suggestions.is_empty():note="可以接着说   "+c.suggestions[0]
 if f.voice.pending=="thinking":note="正在本机思考…"
 elif f.voice.pending=="listening":note="正在听，停顿或点「说完了」结束。"
 elif f.message!="":note=f.message
 elif c.status!="":note=c.status
 g.txt(note,29,398,16,g.TEAL,0,523)
 g.button(597,371,139,54,"中文 "+("开" if f.cn else "关"),C+"cn",g.MINT,"",16)
 g.button(746,371,156,54,"试用例句",C+"example",g.GOLD,"",17)

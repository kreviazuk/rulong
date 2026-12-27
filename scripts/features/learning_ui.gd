extends RefCounted
const Book=preload("res://scripts/features/learning_book.gd")
const StoreHours=preload("res://scripts/features/coast_night.gd")
const C="screen/learning/"
const PEACH=Color("ffdebd")
const SKY=Color("ccedf2")
const INDIGO=Color("295475")
const ROSE=Color("f5af9c")
const LABELS=["Furniture","Garden","Villa","Diner","Shops","Abroad","Islands"]
func paint(g,f):
 var coast=g.venues.coast
 if coast!=null and coast.active and is_instance_valid(coast.stage) and (f.mode in ["contacts","memory"] or (f.mode=="chat" and f.chat.casual)):
  g.ui.draw_texture_rect(coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 match f.mode:
  "hub":hub(g,f)
  "places","people","contacts":places(g,f)
  "memory":memory(g,f.chat)
  "deck":deck(g,f)
  "practice","finish":practice(g,f)
  "list":listing(g,f)
  "summary":summary(g,f)
  "report":report(g,f)
  "words":dictionary(g,f)
  "chat":chat(g,f)
func lines(g,text,x,y,w,size,ink):
 g.venues.people.ruby.ui.lines(g,text,x,y,w,size,ink,true)
func level(g,f):
 g.button(662,12,182,46,"Mode · "+f.MODES[f.level],C+"level",g.GOLD,"",17)
func hub(g,f):
 g.panel(926,466,"Language Log","book")
 g.button(232,12,123,46,"Explore",C+"shops",g.GOLD,"",17)
 g.button(365,12,141,46,"My phrases",C+"list:custom",g.PAPER,"",17)
 g.button(516,12,135,46,"Saved "+str(Book.saved(g.s).size()),C+"list:saved",g.PAPER,"",17)
 g.button(661,12,183,46,"Review "+str(f.ready.size()),C+"list:due",g.MINT,"planner",17)
 g.card(g.rect(19,68,888,165),g.NAVY,18,2)
 var total=f.total
 var target=0
 while target<7 and total>=Book.GOALS[target]:target+=1
 g.txt("Learned %d phrases"%total,44,103,25,g.WHITE,0,239)
 g.txt("All unlocked" if target==7 else "Learn %d more phrases to unlock %s"%[Book.GOALS[target]-total,Book.PRIZES[target]],45,143,17,g.MINT,0,253)
 g.button(42,172,116,44,"History",C+"list:known",g.PAPER,"",16)
 g.button(167,172,121,44,"Weekly report",C+"report",g.MINT,"",16)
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
  ["Practice","25 places","book","places",g.GOLD],
  ["Free chat","16 locals" if g.sim.has_child() else "15 locals","chat","chat",g.MINT],
  ["My Bay","%d / 7 unlocked"%target,"house","estate",PEACH],
  ["Travel","10 places","compass","travel",SKY]]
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
 g.button(459,383,163,52,f.MODES[f.level]+" Switch",C+"level",g.MINT,"",18)
 g.button(633,383,260,52,"Resume" if f.spans[f.place] else "Start practice",C+"deck",g.TEAL,"sound",18)
func places(g,f):
 var people=f.mode in ["people","contacts"]
 var casual=f.mode=="contacts"
 g.panel(926,466,"Choose a friend" if people else "Choose a scene","chat" if people else "map")
 if not people:level(g,f)
 if casual:
  var plans=g.venues.friend_plans
  if g.venues.social33!=null and g.venues.social33.directory_available(g):
   g.txt("Memories stay on this device",412,35,15,g.TEAL,2,149)
   g.button(425,12,231,46,"Neighborhood English",C+"dialogue",g.MINT,"chat",17)
  else:g.txt("Free chat    ·    Memories stay on this device",644,35,17,g.TEAL,2,397)
  if plans!=null and g.sim.is_solo():g.button(665,12,178,46,plans.label(g),C+"friends",g.GOLD,"planner",17)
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
  var detail=(Book.ZH[i] if i<15 else "Family time") if people else "%d / 200"%f.spans[i]
  if casual:
   var social=f.chat.Social
   var rel=social.relation(g,i)
   var m=social.memory(g.s,i)
   var follow=m.get("plan_day",-1)==g.s.day-1 or m.get("event_day",-1)==g.s.day-1
   if g.Life.FriendBook.record(g.s,i+1).get("day",-1)==g.s.day-1:follow=true
   var new_topic=follow and social.stats(g.s).get("days",{}).get(str(i),0)<g.s.day
   detail=rel+"  ·  "+("Has a question" if new_topic else detail)
   if new_topic:g.ui.draw_circle(g.origin+Vector2(x+w-25,y+16),5.,g.CORAL)
  g.txt(text,x+(w-8)*.5,y+h*.32,19,g.INK,1,w-19)
  g.txt(detail,x+(w-8)*.5,y+h*.66,15,g.TEAL,1,w-16)
  g.hit(box,C+("npc:" if people else "place:")+str(i))
func deck(g,f):
 g.panel(926,466,Book.ZH[f.place]+"   ·   %d / 200"%f.spans[f.place],"book")
 level(g,f)
 if f.place<15:g.button(477,12,172,46,"With "+g.Life.PEOPLE[f.place+1]+" Chat",C+"chat",g.MINT,"chat",16)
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
  g.txt("Set %d"%(k+1),x+13,y+24,17,g.INK,0,85)
  g.txt("%d/10"%count,x+157,y+23,15,g.SLATE,2,55)
  g.bar(x+13,y+45,145,count/10.)
  g.hit(box,C+"unit:"+str(k))
 var text={"Choose":"Listen, then pick a fitting reply.","Build":"Build a reply from the phrases.","Speak":"Say or type a reply. Common contractions and polite forms work."}[f.MODES[f.level]]
 g.txt(text,24,413,17,g.SLATE,0,561)
 g.button(639,384,266,61,"Practice set %d"%(f.batch+1),C+"unit:"+str(f.batch),g.TEAL,"sound",18)
func input_controls(g,f,y):
 var state=f.voice.pending
 if f.voice.has_mic():
  var label="Speak"
  if state=="listening":label="Done"
  elif state=="loading":label="Preparing"
  elif state=="permission":label="Allow mic"
  g.button(626,y,118,55,label,C+"mic",g.CORAL if state=="listening" else (g.GOLD if f.mode=="chat" and f.chat.coached() else g.MINT),"",17)
 g.button(754,y,149,55,"Send" if f.mode in ["chat","street"] else "Try it" if f.mode=="drill" else "Check",C+"send",g.TEAL if state=="" else g.PALE,"",18)
func practice(g,f):
 var done=f.mode=="finish"
 var text=f.title+"    %d / %d"%[f.cursor+1,f.queue.size()]
 g.panel(926,466,text,"book")
 g.button(728,12,116,46,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
 if not done:
  g.button(480,12,119,46,"Skip",C+"skip",g.PAPER,"",16)
  g.button(609,12,109,46,"Hint",C+"hint",g.GOLD,"sound",16)
 g.card(g.rect(20,69,886,89),g.NAVY,16,2)
 lines(g,f.line[2],40,100 if f.cn else 112,777,21,g.CREAM)
 if f.cn:g.raw_txt(g.language.hint(f.line[2],f.line[3]),40,136,17,g.MINT,0,770)
 g.button(836,88,53,51,"",C+("question" if done else "listen"),g.GOLD,"sound")
 g.txt("Reply",25,188,16,g.TEAL,0,67)
 g.raw_txt(g.language.hint(f.line[0],f.line[1],f.current),100,188,19,g.INK,0,793)
 if done:
  g.card(g.rect(20,220,886,90),g.MINT,16,1)
  lines(g,f.line[0],38,263,760,22,g.INK)
  g.button(835,237,54,53,"",C+"listen",g.PAPER,"sound")
  var note="Practiced again" if f.old else "New phrase  +1"
  note+="   ·   "+("With hints" if f.assisted else f.MODES[f.level])
  if f.message!="":note=f.message
  if f.award>=0:note="Unlocked "+Book.PRIZES[f.award]
  g.txt(note,29,344,18,g.TEAL,0,563)
  if f.award>=0:g.button(690,320,215,48,"My Bay",C+"estate",g.GOLD,"house",16)
  g.button(20,382,144,62,"Saved" if f.current in Book.saved(g.s) else "Save",C+"star",g.GOLD,"",18)
  g.button(175,382,150,62,"Look up",C+"words",g.PAPER,"",18)
  g.button(336,382,160,62,"Retry",C+"again",g.PAPER,"",18)
  g.button(507,382,399,62,"Next" if f.cursor+1<f.queue.size() else "Finish set",C+"next",g.TEAL,"",19)
  return
 if f.level==0:
  for i in 3:
   g.button(20,216+i*70,886,61,f.choices[i],C+"pick:"+str(i),g.MINT if f.reveal and i==f.right else PEACH if f.wrong==i else g.PAPER,"",20,true)
  if f.wrong>=0:g.txt("Try saying it another way.",463,436,16,g.CORAL,1)
 elif f.level==1:
  g.card(g.rect(20,218,885,82),g.PAPER,16,1)
  lines(g,f.line[0] if f.reveal else f.response()+" …",38,258,729,20,g.TEAL if f.reveal else g.INK)
  g.button(794,232,98,52,"Undo",C+"undo",g.MINT,"",17)
  for j in f.parts.size():
   var i=f.order[j]
   var x=20+(j%3)*299
   var y=316+(j/3)*67
   if i in f.picked:g.card(g.rect(x,y,288,58),g.PALE,14,0)
   else:g.button(x,y,288,58,f.parts[i],C+"tile:"+str(i),PEACH if f.wrong==i else g.PAPER,"",19,true)
 else:
  if f.reveal:lines(g,f.line[0],31,237,849,19,g.TEAL)
  input_controls(g,f,276)
  g.txt(f.message if f.message!="" else "Try contractions or polite forms. Check quantities and negatives.",464,378,17,g.SLATE,1,872)
func listing(g,f):
 g.panel(926,466,f.title+"   ·   "+str(f.queue.size()),"book")
 level(g,f)
 if f.collection=="custom":g.button(434,12,217,46,"Paste to import",C+"import",g.MINT,"",17)
 if f.queue.is_empty():
  g.pic("book",464,172,79)
  var tips={"saved":"After answering, tap Save to keep a phrase here.","due":"Nothing due today.","known":"Start with a familiar scene.","custom":"One sentence per line. Separate it from its hint with | or a tab."}
  g.txt(tips[f.collection],463,252,20,g.INK,1,813)
  if f.collection=="custom":g.txt("Time to put your toys away. | Tidy up." if g.sim.has_child() else "Can I pay by card? | Ask about payment.",463,306,17,g.TEAL,1)
  return
 for i in 5:
  var idx=f.list_page*5+i
  if idx>=f.queue.size():break
  var data=Book.row(g.s,f.queue[idx])
  if data.is_empty():continue
  var y=69+i*63
  g.card(g.rect(19,y,887,57),g.PAPER,12,1)
  g.raw_txt(data[0],33,y+17,17,g.INK,0,668)
  g.raw_txt(g.language.hint(data[0],data[1],f.queue[idx]),33,y+41,15,g.SLATE,0,668)
  g.button(720,y+5,52,47,"",C+"sound:"+str(idx),g.MINT,"sound")
  g.button(782,y+5,113,47,"Practice this",C+"practice:"+str(idx),g.GOLD,"",16)
 var pages=ceili(f.queue.size()/5.)
 if pages>1:g.draw_page_buttons(260,398,410,C+"page",f.list_page,pages)
func summary(g,f):
 g.panel(704,364,"Summary","book")
 g.pic("play_stars",352,124,80)
 g.txt("Practiced %d phrases"%f.queue.size(),352,198,24,g.TEAL,1)
 g.txt("Learned %d in total"%f.count_all(g.s),352,237,18,g.SLATE,1)
 g.button(21,278,192,59,"Again",C+"again",g.PAPER)
 g.button(223,278,192,59,"Back","back",g.MINT)
 if f.home=="deck" and f.batch<19:g.button(425,278,257,59,"Next set",C+"continue",g.GOLD)
 else:g.button(425,278,257,59,"Done","back",g.GOLD)
func report(g,f):
 g.panel(820,444,"Last 7 days · Weekly report","planner")
 g.card(g.rect(20,72,780,280),g.NAVY,18,2)
 var max_count=maxi(1,f.report.max())
 var total=0
 for i in 7:
  total+=f.report[i]
  var x=88+i*108
  var h=maxf(5,160.*f.report[i]/max_count)
  g.card(g.rect(x-25,291-h,50,h),g.GOLD if i==6 else g.MINT,8,0)
  g.txt(str(f.report[i]),x,268-h,18,g.CREAM,1)
  if g.s.day+i>=7:g.txt("Today" if i==6 else "Day %d"%(g.s.day+i-6),x,319,16,g.WHITE,1)
 var info=f.Progress.info(g.s)
 g.txt("New %d    ·    Learned %d    ·    Due %d"%[total,f.total,f.ready.size()],410,376 if info.orders else 389,19,g.TEAL,1,772)
 if info.orders:
  var summary="Orders    Solo %d    With hints %d    At another shop %d"%[info.solo,info.assisted,info.transfers]
  if info.target>=0:
   var when="Today" if info.due<=g.s.day else "Day %d"%info.due
   summary+="    ·    "+when+" · Visit "+Book.ZH[info.target]
  g.txt(summary,410,412,16,g.SLATE,1,772)
func dictionary(g,f):
 g.panel(926,466,"Word by word","book")
 var text=f.chat.line if f.return_to=="chat" else [f.line[0],f.line[1]]
 lines(g,text[0],28,95,857,20,g.INK)
 if text[1]!="":g.raw_txt(g.language.hint(text[0],text[1],"" if f.return_to=="chat" else f.current),30,142,17,g.SLATE,0,846)
 var first=int(f.term/18)*18
 for j in mini(18,f.words.size()-first):
  var i=j+first
  g.button(22+(j%6)*148,173+(j/6)*53,138,46,f.words[i],C+"word:"+str(i),g.GOLD if i==f.term else g.PAPER,"",17,true)
 g.card(g.rect(21,342,883,102),g.NAVY,14,2)
 g.button(39,366,59,55,"",C+"listen",g.GOLD,"sound")
 g.raw_txt(f.words[f.term],118,365,20,g.GOLD,0,529)
 lines(g,f.meaning(g.language),118,406,752,17,g.WHITE)
 if f.words.size()>18:g.button(715,351,171,45,"More words",C+"word:"+str((first+18)%f.words.size() if first+18<f.words.size() else 0),g.MINT,"",16)
func counter_help(g,f,c):
 var level=c.help_level
 var note="Tap Speak or type. Check before sending." if f.voice.has_mic() else "Type your reply, then check and send."
 if c.field=="size":note="Drink noted. Answer Mia next."
 elif c.field=="temp":note="You can tell Mia how much sugar you want."
 elif not c.context.is_empty():note="Change the quantity or details, or cancel."
 elif c.live:note=f.voice.reply_model+" · Chat alone won't place an order."
 elif f.Progress.due(g.s)==c.npc:note="New shop · Try ordering on your own. Hints are available."
 if not c.world.is_empty():
  note=c.World.status(g.s)
  if c.field=="size":note+="    ·    Next, cup size"
  elif c.field=="temp":note+="    ·    Next, hot or cold"
 if c.status!="":note=c.status+("    "+c.result_note if c.result_note!="" else "")
 if c.tip!="":note=c.tip
 if level==2:note=c.keywords()
 elif level==3 and f.trade.suggested!="":note=f.trade.suggested
 if f.voice.pending=="thinking":note="Thinking of a reply…"
 elif f.voice.pending=="listening":note="Listening. Pause or tap Done."
 elif f.message!="":note=f.message
 g.txt(note,27,366,17,g.TEAL,0,870)
 if level==3 and f.trade.suggested!="":
  g.button(22,392,184,52,"Play example",C+"hear_sample",g.PAPER,"sound",17)
 else:
  g.txt(["Speak","Hints on","Keywords on","Repeat"][level],28,418,18,g.INK,0,181)
 g.button(226,392,193,52,"Hide hints" if level>0 else "Hints",C+"cn",g.MINT if level>0 else g.PAPER,"",17)
 g.button(429,392,215,52,"Hide hints" if level==2 else "Keywords",C+"keywords",g.MINT if level==2 else g.PAPER,"",17)
 g.button(654,392,249,52,"Rephrase" if level==3 else "Try example",C+"example",g.GOLD,"",17)

func chat(g,f):
 var c=f.chat
 var name=c.name_of(g)
 var coached=c.coached()
 var translated=c.help_level>0 if coached else f.cn
 var closed=StoreHours.closed(g,c.npc)
 var heading=name+("    ·    "+c.Catalog.MENU[c.npc][0] if coached else "    ·    Free chat")
 if c.casual:
  var rel=c.Social.relation(g,c.npc)
  heading=name+"   ·   "+rel
 var hands_free=c.order.is_empty() and f.cafe_voice.available(g,f)
 if hands_free:heading="Mia"
 g.panel(926,466,heading,"cup" if c.npc==0 else "chat")
 if hands_free:
  g.button(153,12,160,46,"Voice orders",C+"voice_order" if f.voice.pending=="" else "",g.GOLD if f.voice.pending=="" else g.PALE,"sound",17)
 if c.casual:
  g.button(323,12,123,46,c.Social.level_label(g.s),C+"difficulty",g.MINT,"",16)
  g.button(456,12,130,46,"Chat memory",C+"memory",g.PAPER,"",16)
 elif c.order.is_empty():g.button(456,12,130,46,"Clear memory",C+"forget",g.PAPER,"",16)
 g.button(596,12,114,46,"Look up",C+"words",g.MINT,"book",16)
 if not c.casual and c.npc in c.Catalog.SHOPS and c.order.is_empty():
  var photos=c.npc==0 and g.room==0
  var price_label="Meal kit prices" if c.npc==2 and g.room==2 and g.venues.market.active() else "Prices"
  g.button(323,12,123,46,"Picture menu" if photos else price_label,C+("photos" if photos else "menu"),g.MINT,"",16)
 if f.trade.shopping and c.order.is_empty():
  g.button(720,12,124,46,"Practice" if f.trade.return_to_card else "Shop","back",g.GOLD,"",17)
 elif c.order.is_empty():g.button(720,12,124,46,"Switch",C+"switch",g.GOLD,"",17)
 else:g.txt("Balance  $%d"%g.s.cash,784,36,17,g.TEAL,1,120)
 g.card(g.rect(20,68,211,202),g.PAPER,14,2)
 f.stage.draw(g,25,73,201,192)
 g.card(g.rect(245,68,660,120),g.NAVY,16,2)
 lines(g,c.line[0],261,115 if translated and c.line[1]!="" else 130,569,20,g.WHITE)
 if c.line[1]!="" and translated:g.raw_txt(g.language.hint(c.line[0],c.line[1]),262,160,16,g.MINT,0,548)
 g.button(839,103,54,52,"",C+"listen",g.GOLD,"sound")
 g.card(g.rect(245,199,660,70),g.PAPER,15,1)
 var mine=c.last if c.last!="" else "Say something to "+name+"."
 if closed!="" and c.last=="":mine=closed+". Practice only. No payment."
 var link=f.world_action(g,c.world)
 lines(g,mine,264,234,615 if link=="" else 413,18,g.INK if c.last!="" else g.SLATE)
 if link!="":g.button(692,209,198,50,link,C+"world",g.GOLD,"cup" if g.room==0 and c.world.target==0 else "compass",16)
 if not c.order.is_empty():
  var q=c.order
  var local=g.room==c.npc
  f.trade.Art.draw(g.ui,c.npc,g.origin+Vector2(66,323),36.)
  g.txt(q.label+(" · "+q.sugar if c.npc==0 else ""),120,308,20,g.INK,0,544)
  var summary=q.summary if coached or f.cn else c.Catalog.MENU[c.npc][1]
  if c.npc==0 and c.service!="":summary+="  ·  "+f.cafe_voice.Turn.service_words(c.service)
  g.txt(summary,120,340,16,g.SLATE,0,544)
  g.txt("Total  $%d"%q.cost,880,307,23,g.TEAL,2,193)
  if closed!="":g.txt("Practice only",880,339,16,g.SLATE,2,194)
  else:g.txt("After payment $%d"%(g.s.cash-q.cost) if g.s.cash>=q.cost else "Low balance",880,339,16,g.SLATE if g.s.cash>=q.cost else g.CORAL,2,194)
  var edit=c.npc not in [7,11]
  var pay_x=460 if edit else 309
  g.button(22,380,203 if edit else 277,62,"Resume" if closed!="" else "Cancel order",C+"cancel",g.PAPER)
  if edit:g.button(235,380,215,62,"Edit",C+"revise",g.MINT)
  if closed!="":g.txt(closed,(pay_x+904)*.5,411,17,g.SLATE,1,884-pay_x)
  else:g.button(pay_x,380,904-pay_x,62,"Buy now" if local else "Confirm at "+c.Catalog.MENU[c.npc][0],C+("buy" if local else "arrive"),g.TEAL)
  if c.status!="":g.txt(c.status,456,363,15,g.CORAL,1)
  elif c.tip!="":g.txt(c.tip,456,363,15,g.TEAL,1,860)
  return
 input_controls(g,f,286)
 if c.casual:
  small_talk(g,f,c)
  return
 if coached:
  counter_help(g,f,c)
  return
 var note=f.voice.reply_model+" · Generated locally. May be inaccurate." if c.live else "Names, likes and orders stay on this device."
 if c.npc in c.Catalog.SHOPS and not c.live:note="Ask prices, order or chat. Tap an example for alternatives."
 if not c.live and not c.suggestions.is_empty():note="Try saying   "+c.suggestions[0]
 if not c.world.is_empty():note=c.World.status(g.s)
 if f.voice.pending=="thinking":note="Thinking on device…"
 elif f.voice.pending=="listening":note="Listening. Pause or tap Done."
 elif f.message!="":note=f.message
 elif c.status!="":note=c.status
 g.txt(note,29,398,16,g.TEAL,0,523)
 g.button(597,371,139,54,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
 g.button(746,371,156,54,"Try example",C+"example",g.GOLD,"",17)


func small_talk(g,f,c):
 var source="Catch up or ask to change the subject."
 if c.live:source=f.voice.reply_model+"  ·  Generated locally. May be inaccurate."
 elif not c.world.is_empty():source=c.World.status(g.s)
 elif c.local_reply:source="Local reply"
 if c.credited:source+="    Bond +1"
 var state=f.voice.pending
 if state=="thinking":source=c.name_of(g)+" is thinking…"
 elif state=="listening":source="Listening. Pause or tap Done."
 elif f.message!="":source=f.message
 var fix=not c.correction.is_empty()
 g.txt(source,26,364,16,g.TEAL,0,863)
 if fix:
  g.card(g.rect(22,385,652,62),g.MINT,13,1)
  g.txt(c.correction.sentence,37,402,18,g.INK,0,617)
  g.txt(c.correction.tip,37,431,15,g.TEAL,0,617)
  g.button(686,388,217,56,"Hear natural phrasing",C+"recast",g.GOLD,"sound",17)
 else:
  var tip="Tap difficulty for short, everyday or advanced replies."
  if c.world.get("target",-1)>=0 and c.world.target!=g.room:tip="Try asking   How do I get there?"
  if c.line[1]=="" and c.live:tip="Look up words or tap the speaker to listen again."
  g.txt(tip,27,416,16,g.SLATE,0,526)
  if c.line[1]!="":g.button(569,390,157,54,"Hide hints" if f.cn else "Hints",C+"cn",g.MINT,"",16)
  g.button(737,390,165,54,"New topic",C+"topic",g.GOLD,"",17)

func memory(g,c):
 var m=c.memory(g)
 var who=c.name_of(g)
 g.panel(710,418,who+" remembers","book")
 g.txt("Bond  %d / 100"%g.sim.greet(c.npc+1),615,35,17,g.TEAL,2,209)
 var rows=[["name","Name"],["like","Likes"],["job","Work"],["event","Last time"],["plan","Plans"],["order","Last order"]]
 for i in rows.size():
  var key=rows[i][0]
  var y=82+i*39
  var detail=m.get(key,"No chats yet")
  if m.has(key+"_day"):detail+="    ·    Mentioned on day %d"%int(m[key+"_day"])
  g.card(g.rect(22,y-17,666,35),g.PAPER,10,1)
  g.txt(rows[i][1],39,y,16,g.SLATE)
  g.txt(detail,188,y,18,g.INK if m.has(key) else g.SLATE,0,480)
 g.txt("Saved here only. Clearing forgets orders but keeps bond and learning progress.",27,322,16,g.SLATE,0,658)
 g.button(22,350,279,49,"Forget this friend's memories",C+"forget",g.PAPER,"",17)
 g.button(313,350,375,49,"Keep chatting","back",g.TEAL)

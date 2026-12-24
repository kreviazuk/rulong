extends RefCounted
const C="screen/delivery/"
const Book=preload("res://scripts/features/delivery_book.gd")
const ARTS=preload("res://scripts/features/parcel_art.gd")
const PEACH=Color("ffd5bc")
var art=ARTS.new()

func draw(g,f):
 var name={"board":"海风外送","album":"外送集邮册","reply":"当面接话","done":"顺利送达","memory":"邮票里的英语"}[f.mode]
 if f.mode in ["reply","done"] and f.practice:name+="    ·    复习"
 elif f.mode=="board" and f.id!="":name+="    ·    "+f.row().title
 g.panel(926,466,name,"parcel")
 match f.mode:
  "board":
   g.button(638,12,205,46,"集邮册   %d / %d"%[f.book.records(g.sim).size(),f.book.rows.size()],C+"album",g.MINT,"book",17)
   g.txt("今日外送   %d / %d"%[f.book.count(g.sim),Book.LIMIT],612,34,17,g.TEAL,2,180)
   if f.id=="":
    rest(g,f)
    return
   picture(g,f)
   board(g,f)
  "reply":
   picture(g,f)
   g.button(596,12,126,46,"显示原文" if f.audio_only else "只听英语",C+"audio",g.PAPER,"",16)
   translate(g,f)
   reply(g,f)
  "done":
   picture(g,f)
   translate(g,f)
   done(g,f)
  "album":album(g,f)
  "memory":
   translate(g,f)
   memory(g,f)

func translate(g,f):
 g.button(735,12,108,46,"中文 "+("开" if f.cn and not f.audio_only else "关"),C+"cn",g.MINT,"",16)

func person(g,f):return g.Life.PEOPLE[int(f.row().who)]
func place(g,f):return g.Life.ZH[g.Life.KEY.find(f.row().place)]
func picture(g,f):
 g.card(g.rect(18,70,350,377),g.PAPER,17,2)
 f.stage.draw(g,25,77,336,323)
 g.txt(person(g,f)+"    ·    "+place(g,f),193,424,18,g.INK,1,320)

func sentence(g,line,x,y,w,size,color):
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=w:
  g.txt(line,x,y,size,color,0,w)
  return
 var cut=0
 for i in line.length():
  if line[i]==" " and abs(line.length()/2-i)<abs(line.length()/2-cut):cut=i
 if cut==0:g.txt(line,x,y,size,color,0,w)
 else:
  g.txt(line.left(cut),x,y-12,size,color,0,w)
  g.txt(line.substr(cut+1),x,y+12,size,color,0,w)
func bubble(g,f,pair,y,h,op="listen",mine=false):
 g.card(g.rect(383,y,524,h),g.PAPER if mine else g.NAVY,16,2)
 var translate_it=f.cn and not f.audio_only
 if f.audio_only:g.txt("点喇叭，再听一遍。",402,y+h*.5,19,g.MINT)
 else:
  sentence(g,pair[0],402,y+h*.5-(16 if translate_it else 0),425,19,g.INK if mine else g.WHITE)
  if translate_it:g.txt(pair[1],402,y+h-20,16,g.SLATE if mine else g.MINT,0,425)
 g.button(840,y+h*.5-24,50,48,"",C+op,g.MINT if mine else g.GOLD,"sound")

func board(g,f):
 var p=f.book.pending(g.sim)
 var plan=f.plan
 var local=g.room==Book.Ledger.PLACE
 bubble(g,f,f.row().line,70,109)
 g.card(g.rect(383,190,524,142),g.PAPER,16,2)
 var text=""
 var go=""
 var disabled=false
 if not plan.is_empty():
  var why=f.book.reason(g.sim,plan)
  g.txt("小铺备货",403,216,19,g.TEAL)
  g.txt("现金  $%d"%g.s.cash,885,216,17,g.INK,2,208)
  g.txt("补货  $%d     货款  $%d     配送费  +$%d"%[plan.spent,plan.price,Book.FEE],403,258,19,g.INK,0,472)
  g.txt("打包成功后扣货和补货费，花 20 分钟、3 点体力。",403,303,16,g.SLATE,0,485)
  disabled=local and why!=""
  text=why if disabled else "孩子听单装袋，家长和顾客接话。全对另得 $3 小费。"
  go=("继续装袋" if not p.is_empty() else "接单装袋") if local else "前往海滨车站取货"
  if local and plan.spent>0:go+="    ·    补货 $%d"%plan.spent
  if disabled:go="暂时无法装袋"
 else:
  var arrival=g.venues.key_at(g.room)==f.row().place
  var delivered=p.phase=="reply"
  g.pic("parcel",430,260,64)
  g.txt("纸袋已放好" if delivered else "已经打包，准备出发！",481,220,20,g.TEAL)
  g.txt("海滨车站    →    "+place(g,f),481,260,18,g.INK)
  g.txt("已付补货费 $%d    ·    可跨天续送"%p.spent,481,301,16,g.SLATE)
  text="用英语接话，完成配送。" if delivered else "到达后听英语指令，把纸袋放到指定位置。"
  go=("继续接话" if delivered else "放置纸袋") if arrival else "送到"+place(g,f)
 g.txt(text,645,357,17,g.CORAL if disabled else g.TEAL,1,519)
 g.button(383,387,106,60,"原文" if f.audio_only else "只听",C+"audio",g.PAPER,"",17)
 g.button(497,387,95,60,"中文 "+("开" if f.cn and not f.audio_only else "关"),C+"cn",g.PAPER,"",16)
 g.button(600,387,307,60,go,"" if disabled else C+"go",g.PALE if disabled else g.GOLD,"parcel" if local and not plan.is_empty() else "compass",18)

func rest(g,f):
 g.card(g.rect(20,72,886,373),g.PAPER,18,2)
 art.stamp(g,56,139,331,224,"station",true)
 g.txt("今天的外送都完成啦！",434,143,24,g.INK)
 g.txt("明天还有新的订单，睡一觉再来吧。",434,204,18,g.SLATE)
 g.txt("也可以翻翻集邮册，免费重练送过的订单。",434,248,17,g.TEAL,0,446)
 g.button(434,312,422,68,"翻开集邮册",C+"album",g.GOLD,"book",20)

func reply(g,f):
 var r=f.row()
 bubble(g,f,r.ask,70,102)
 g.txt(r.zh if f.cn and not f.audio_only else "听完问题，试着用英语回答。",387,194,17,g.TEAL,0,510)
 if f.hidden:
  g.card(g.rect(383,218,524,142),g.PAPER,17,2)
  g.txt("先自己说一遍",645,266,24,g.INK,1)
  g.txt("说完再请孩子找出合适的短语。",645,319,17,g.SLATE,1)
  g.button(383,389,524,58,"显示短语",C+"show",g.GOLD,"book")
  return
 var text=[]
 for n in f.chosen:text.append(r.say[n])
 var line=" ".join(text)
 if line=="":line="先选第一个短语。 " if f.wrong else "点选短语，拼出一句回答。"
 elif f.wrong:line+="   …   换个说法试试。"
 g.card(g.rect(383,215,524,51),PEACH if f.wrong else g.PAPER,14,2)
 g.txt(line,645,240,18,g.INK,1,492)
 for j in f.pieces.size():
  var idx=f.pieces[j]
  var used=idx in f.chosen
  var x=383+(j%2)*267
  var y=276+(j/2)*55
  var width=524 if j==2 and f.pieces.size()==3 else 257
  var bg=g.PALE if used else (g.GOLD if f.hint and idx==f.chosen.size() else g.MINT)
  g.button(x,y,width,47,("✓ "+str(f.chosen.find(idx)+1)) if used else r.say[idx],"" if used else C+"tile:"+str(idx),bg,"",17)
 g.button(383,393,106,54,"撤销",C+"undo",g.PAPER)
 g.button(499,393,106,54,"提示",C+"hint",g.PAPER)
 var full=f.chosen.size()==f.pieces.size()
 g.button(615,393,292,54,"说出回答" if full else "还差 %d 个短语"%(f.pieces.size()-f.chosen.size()),C+"submit" if full else "",g.GOLD if full else g.PALE)

func done(g,f):
 var b=f.receipt
 var r=f.row()
 g.txt("免费复习" if f.practice else "现金  $%d"%g.s.cash,703,34,18,g.TEAL,2,197)
 bubble(g,f,[" ".join(r.say),r.zh],70,96,"mine",true)
 bubble(g,f,r.thanks,175,96)
 art.stamp(g,384,282,140,95,r.place,true)
 var title="获得邮票" if b.get("first",false) else "再次送达"
 if f.practice:
  title="已掌握" if b.clean else "再练一次吧"
  g.txt("练习不会花费库存、现金或体力。",540,346,17,g.TEAL,0,355)
 else:
  g.txt("货款 $%d    配送费 $%d    小费 $%d"%[b.price,b.fee,b.tip],540,332,17,g.INK,0,358)
  g.txt("经验 +10    Ruby 好感 +1    顾客好感 +2" if b.clean else "已记入集邮册，可以免费重练。",540,362,16,g.TEAL,0,358)
 g.txt(title+"    ·    "+r.title,540,298,19,g.INK,0,358)
 g.button(383,389,215,58,"集邮册",C+"album",g.MINT,"book")
 g.button(609,389,298,58,"返回邮票" if f.practice else ("收工" if f.book.count(g.sim)==Book.LIMIT else "查看下一单"),C+"next",g.GOLD,"parcel")

func album(g,f):
 var records=f.book.records(g.sim)
 var retry=0
 for key in records:
  if records[key].retry:retry+=1
 g.txt("已收集  %d / %d"%[records.size(),f.book.rows.size()],580,34,18,g.TEAL,2,211)
 g.button(610,12,232,46,"查看全部邮票" if f.filter else "只看待练   %d"%retry,C+"filter",g.MINT,"book",17)
 if f.keys.is_empty():
  g.txt("暂时没有需要重练的外送单。",463,242,21,g.INK,1)
  return
 for j in mini(10,f.keys.size()-f.page_index*10):
  var key=f.keys[f.page_index*10+j]
  var r=f.book.rows[key]
  var owned=records.has(key)
  var x=18+j%5*180
  var y=69+j/5*160
  g.card(g.rect(x,y,169,150),g.PAPER if owned else g.PALE,14,2)
  art.stamp(g,x+10,y+6,149,102,r.place,owned)
  if owned:
   g.hit(g.rect(x,y,169,150),C+"view:"+key)
   if records[key].retry:
    g.card(g.rect(x+111,y+6,53,26),g.CORAL,13,1)
    g.txt("待练",x+137,y+19,14,g.WHITE,1)
  g.txt(r.title if owned else g.Life.ZH[g.Life.KEY.find(r.place)],x+85,y+128,16,g.INK if owned else g.SLATE,1,143)
 g.button(19,398,151,49,"上一页",C+"prev" if f.pages()>1 else "",g.PAPER)
 g.txt("点亮邮票后可重听、重练    ·    %d / %d"%[f.page_index+1,f.pages()],463,422,17,g.SLATE,1,509)
 g.button(756,398,151,49,"下一页",C+"next" if f.pages()>1 else "",g.PAPER)

func memory(g,f):
 var r=f.row()
 var record=f.book.records(g.sim)[f.id]
 g.card(g.rect(19,70,301,377),g.PAPER,18,2)
 art.stamp(g,34,83,270,183,r.place,true)
 g.txt(r.title,169,291,21,g.INK,1)
 g.txt(person(g,f)+"   ·   "+place(g,f),169,326,17,g.TEAL,1,278)
 g.txt("送达 %d 次   ·   重练 %d 次"%[record.visits,record.reviews],169,358,16,g.SLATE,1,278)
 g.button(32,384,275,51,"免费重练",C+"again",g.GOLD,"parcel")
 var items=[r.line,r.drop,r.ask,[" ".join(r.say),r.zh],r.thanks]
 for i in items.size():
  var y=70+i*77
  var mine=i==3
  var pair=items[i]
  g.card(g.rect(334,y,573,69),g.MINT if mine else g.PAPER,13,2)
  g.txt(pair[0],348,y+(20 if f.cn else 34),17,g.INK,0,487)
  if f.cn:g.txt(pair[1],348,y+47,15,g.SLATE,0,487)
  g.button(843,y+9,51,50,"",C+["listen","drop","ask","mine","thanks"][i],g.PAPER if mine else g.MINT,"sound")

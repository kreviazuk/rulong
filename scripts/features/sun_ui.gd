extends RefCounted

const Dial=preload("res://scripts/features/sun_dial.gd")
const Art=preload("res://scripts/features/sun_art.gd")
const Book=preload("res://scripts/features/sun_book.gd")
const C="screen/sun/"
const DARK=Color("10333be9")
const PAPER=Color("fff3d8")
const RED=Color("ad482f")
const SHADE=Color("0d253875")

static func draw(g,f):
 var screen=Rect2(Vector2.ZERO,g.view)
 if is_instance_valid(f.room.viewport):
  g.ui.draw_rect(screen,Color("2c1816"))
  var size=Vector2(f.room.SIZE)
  size*=minf(g.view.x/size.x,g.view.y/size.y)
  g.ui.draw_texture_rect(f.room.viewport.get_texture(),Rect2((g.view-size)*.5,size),false)
 elif f.place!=0:
  g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),screen,false)
 if f.mode in ["aim","photo"]:finder(g,f)
 elif f.mode=="dial":dial(g,f)
 elif f.mode=="room":office(g,f)
 else:
  g.ui.draw_rect(screen,SHADE)
  if f.mode=="address":address(g,f)
  else:letter(g,f)

static func controls(g,f,w,y):
 g.button(w-215,y,49,44,"",C+"listen",g.GOLD,"sound")
 g.button(w-155,y,80,44,"收起" if f.cn else "中文",C+"cn",g.MINT,"",16)
 g.close_btn(w-61,y+1)

static func caption(g,f):
 var w=minf(895.,g.view.x-2.*g.margin)
 g.origin=Vector2((g.view.x-w)*.5,13).round()
 g.card(g.rect(0,0,w,66),DARK,19,3)
 g.txt(f.line()[0],21,21 if f.cn else 32,21,g.PAPER,0,w-251)
 if f.cn:g.txt(f.line()[1],21,47,16,g.MINT,0,w-251)
 controls(g,f,w,11)

static func finder(g,f):
 caption(g,f)
 var pt=f.target(g)
 var ok=f.aligned(g)
 var ready=f.mode=="photo"
 var color=g.GOLD if ok else g.WHITE
 var w=minf(850.,g.view.x-2*g.margin)
 var h=minf(g.view.y-144.,w*.58)
 var middle=g.view*.5
 if ready:
  var x=lerpf(-340.,middle.x-w*.45,smoothstep(0.,.4,f.photo_time))
  Art.print_card(g,Vector2(x,middle.y-112),false)
 else:
  g.ui.draw_arc(pt,24.,0,TAU,64,DARK,5,true)
  g.ui.draw_arc(pt,24.,0,TAU,64,color,3,true)
  for i in 4:
   var v=Vector2.from_angle(i*PI*.5)
   g.ui.draw_line(pt+v*29,pt+v*39,color,3,true)
 for x in [-1,1]:
  for y in [-1,1]:
   var corner=middle+Vector2(w*x,h*y)*.47
   g.ui.draw_polyline(PackedVector2Array([corner-Vector2(39*x,0),corner,corner-Vector2(0,39*y)]),color,4,true)
 g.origin=Vector2(middle.x-354,g.view.y-73).round()
 g.card(g.rect(0,0,708,62),DARK,20,3)
 if ready:
  g.txt("照片已补全  ·  去两座方尖碑之间找太阳纹",26,31,18,g.PAPER,0,394)
  g.button(426,7,274,48,"前往太阳金字塔",C+"go",g.GOLD,"compass")
 else:
  g.button(8,7,103,48,"向左看",C+"left",g.PAPER)
  g.button(120,7,103,48,"向右看",C+"right",g.PAPER)
  var msg="已对准金色塔尖" if ok else ("拖动画面，或点左右按钮" if f.message=="" else f.message)
  g.txt(msg,375,30,17,g.GOLD if ok or f.message!="" else g.PAPER,1,283)
  g.button(532,7,168,48,"拍照   Snap",C+"snap",g.GOLD if ok else g.MINT)

static func dial(g,f):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),SHADE)
 g.origin=((g.view-Vector2(734,464))*.5).round()
 g.card(g.rect(0,0,734,464),Color("10343bee"),24,5,Color("e8c98c"),2)
 g.txt(f.line()[0],24,26 if f.cn else 38,22,g.PAPER,0,475)
 if f.cn:g.txt(f.line()[1],25,52,16,g.MINT)
 controls(g,f,734,16)
 var p=f.progress
 Dial.draw(g,g.origin+Vector2(367,228),p.left-f.spins[0],p.right-f.spins[1])
 var solved=p.left==0 and p.right==0
 for i in 2:
  var id=C+"turn:"+str(i)
  g.hit(g.rect(127+262*i,119,218,218),id)
  g.button(20+i*524,395,170,50,["转动左盘","转动右盘"][i],id,g.PAPER)
 if solved:
  g.button(219,391,296,57,"打开石门   Open",C+"open",g.GOLD)
 else:
  g.txt(f.message if f.message!="" else "点石盘转动  ·  每次四分之一圈",367,401,16,g.PAPER,1,338)
  g.button(273,418,188,35,"试着推门",C+"open",g.MINT,"",16)

static func office(g,f):
 if not f.room.opened():return
 caption(g,f)
 g.origin=Vector2((g.view.x-312)*.5,g.view.y-70).round()
 var label="柜台上的明信片" if f.progress.stage==3 else "查看投递记录"
 g.button(0,0,312,54,label,C+"desk",g.GOLD,"book")
 g.hit(Rect2(g.view*.5-Vector2(188,45),Vector2(376,158)),C+"desk")

static func address(g,f):
 g.origin=((g.view-Vector2(778,304))*.5).round()
 g.card(g.rect(0,0,778,304),PAPER,24,6)
 g.txt(f.line()[0],25,29,23,g.INK,0,518)
 if f.cn:g.txt(f.line()[1],25,59,17,g.TEAL)
 controls(g,f,778,17)
 for i in 2:
  var x=20+i*378
  g.card(g.rect(x,88,360,193),g.PAPER,16,3)
  g.pic("cup" if i==0 else "compass",x+41,129,44)
  g.txt(["Maple Café","Cloud Peak"][i],x+79,129,21,g.INK)
  g.txt(["明天去咖啡馆看照片墙","明天回云顶峰翻留言簿"][i],x+180,180,17,g.SLATE,1,330)
  g.button(x+9,210,342,59,Book.LINES[i+3][0],C+"choose:"+str(i),g.TEAL if i==0 else g.GOLD,"",18)

static func letter(g,f):
 g.origin=((g.view-Vector2(874,356))*.5).round()
 g.card(g.rect(0,0,874,356),PAPER,17,7,g.PAPER,2)
 Art.stripes(g,841.)
 var m=f.mode
 var p=f.progress
 var torn=m in ["clue","gate"]
 var choice=f.pending if m=="confirm" else p.choice
 var cafe=choice==0
 var label="Mia 的旧咖啡罐" if m=="clue" else "石门上的字"
 if m=="confirm":label="寄给 Mia" if cafe else "留给下一位登山客"
 if m=="sent":label="明信片已寄出" if cafe else "明信片已留下"
 if m=="reply":label="咖啡馆的照片墙" if cafe else "山顶留言簿"
 g.txt(label,27,39,24,g.INK,0,524)
 controls(g,f,874,17)
 Art.print_card(g,g.origin+Vector2(34,82),torn,m=="reply")
 var x=391
 g.ui.draw_line(g.origin+Vector2(372,80),g.origin+Vector2(372,322),Color("dbbc86"),2,true)
 var line=f.line()
 if m=="reply":
  g.txt(Book.LINES[5+choice][0],x,101,20,g.INK,0,457)
  g.txt(f.NOTES[choice][0],x,134,20,g.INK,0,457)
  if f.cn:
   g.txt(Book.LINES[5+choice][1],x,176,16,g.SLATE,0,446)
   g.txt(f.NOTES[choice][1],x,202,16,g.SLATE,0,446)
  g.txt("— Mia" if cafe else "— A fellow hiker",x+339,235,18,g.TEAL,1,206)
  g.button(x,265,456,55,"纪念邮戳已收藏",C+"done",g.GOLD)
  return
 g.txt(line[0],x,108,23,g.INK,0,452)
 if f.cn:g.txt(line[1],x,145,17,g.SLATE,0,450)
 var msg=""
 var button=""
 var id=""
 match m:
  "gate":
   msg="石门紧闭。门上的红旗和云顶峰的一模一样。"
   button="前往云顶峰"
   id=C+"go"
  "clue":
   msg="Mia 在旧咖啡罐里找到一张缺角的明信片。"
   g.txt("“能帮我把照片补全吗？”",x,221,17,g.TEAL)
   button="收好明信片，去云顶峰" if f.place==0 else "拿起相机"
   id=C+"take"
  "confirm":
   msg="寄出后，明天到咖啡馆看照片墙。" if cafe else "留下后，明天到山顶翻留言簿。"
   button="确认寄出" if cafe else "确认留下"
   id=C+"send"
  "sent":
   var dest="咖啡馆 → 更多 → 照片墙" if cafe else "云顶峰 → 山顶留言簿"
   msg=("明天去看回信" if not Book.ready(g.s) else "回信已经到了")+"    "+dest
   if p.stage==5:
    msg="太阳邮戳已经收进明信片。"
    button="重读回信"
    id=C+"read"
   elif Book.ready(g.s):
    button="前往咖啡馆" if cafe else "前往云顶峰"
    id=C+"go"
   else:
    button="收好投递记录"
    id="back"
 g.txt(msg,x,189,17,g.SLATE,0,453)
 if m=="confirm":
  g.button(x,265,148,55,"重新选择","back",g.MINT)
  g.button(x+162,265,294,55,button,id,g.GOLD)
 else:g.button(x,265,456,55,button,id,g.GOLD)

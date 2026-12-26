extends RefCounted

const C="screen/pastimes/"
const PAPER=Color("fffaf0")
const NIGHT=Color("143a50")
const LEAF=Color("277957")
const BLUE=Color("155378")
const DARK=Color("2e303b")
const TINT=[Color("b6e3ed"),Color("cfedc4"),Color("ddcff4"),Color("f7dbb6")]
const TITLE=["白沙滩钓鱼","枫叶公园菜园","跟着节拍唱","我的小狗"]
const SUB=["Shore fishing","Community garden","Sing along","Puppy pals"]

static func oval(g,p,rx,ry,color,angle=0.):
 g.ui.draw_set_transform(g.origin+p,angle,Vector2(float(rx)/ry,1.))
 g.ui.draw_circle(Vector2.ZERO,ry,color,true,-1,true)
 g.ui.draw_set_transform(Vector2.ZERO)

static func fish(g,p,i):
 var tint=[Color("6a99b3"),Color("e26a5c"),Color("407f75"),Color("306395")][i]
 oval(g,p+Vector2(-35,-6),14,6,tint,.67)
 oval(g,p+Vector2(-35,6),14,6,tint,-.67)
 oval(g,p+Vector2(-7,-13),14,6,tint,.38)
 oval(g,p,30,17,tint)
 oval(g,p+Vector2(2,9),22,6,Color("ffffffaa"))
 oval(g,p+Vector2(17,-3),5,5,PAPER)
 oval(g,p+Vector2(18,-3),3,3,NIGHT)
 for j in 3:oval(g,p+Vector2(-17+j*8,-2),2,4,Color("ffd474"),.26)

static func sprout(g,p,crop,scale):
 var root=p+Vector2.UP*27*scale
 g.ui.draw_line(g.origin+p,g.origin+root,LEAF,5.*scale,true)
 for side in [-1,1]:
  oval(g,root+Vector2(side*10,-5)*scale,16*scale,7*scale,LEAF if side==1 else Color("57aa66"),side*-.59)
 if crop==-1:return
 if crop==2:
  for i in [-1,1,0]:oval(g,p+Vector2(i*13,-9)*scale,14*scale,18*scale,g.GOLD if i==0 else Color("ef8b31"))
 else:
  if crop==0:oval(g,p,13*scale,18*scale,PAPER)
  oval(g,p+Vector2.UP*10*scale,(17+crop*4)*scale,18*scale,Color("e25568") if crop==0 else Color("e44928"))
  oval(g,p+Vector2(-6,-18)*scale,5*scale,3*scale,Color("ffffff95"),-.36)

static func puppy(g,p,i):
 var fur=[Color("c87536"),Color("ffe3a9")][i]
 var ear=[Color("80432c"),Color("c79350")][i]
 oval(g,p+Vector2(0,31),25,8,g.TEAL)
 oval(g,p,39,35,fur)
 for s in [-1,1]:
  oval(g,p+Vector2(s*33,-9),13,23,ear,-s*.47)
  oval(g,p+Vector2(s*16,-2),4,6,DARK)
  oval(g,p+Vector2(s*16+1,-4),1.5,1.5,PAPER)
  oval(g,p+Vector2(s*22,8),5,2,Color("ed9770"))
 oval(g,p+Vector2(0,16),16,12,PAPER)
 oval(g,p+Vector2(0,11),6,4,DARK)
 oval(g,p+Vector2(0,24),4,6,Color("da515b"))

static func mic(g,p):
 for i in 9:
  var len=8.+absf(sin(g.time*3.+i*1.7))*29.
  g.ui.draw_line(g.origin+p+Vector2((i-4)*10,-len),g.origin+p+Vector2((i-4)*10,len),Color("9475bc"),4.,true)
 g.ui.draw_line(g.origin+p+Vector2(-21,31),g.origin+p+Vector2(9,-14),NIGHT,14,true)
 oval(g,p+Vector2(9,-14),19,19,PAPER)
 oval(g,p+Vector2(9,-14),15,15,Color("e66074"))
 oval(g,p+Vector2(4,-20),6,3,PAPER,-.42)

static func illustration(g,p,i,f):
 match i:
  0:fish(g,p,1)
  1:sprout(g,p+Vector2(0,20),2,1.28)
  2:mic(g,p)
  3:puppy(g,p,int(f.read(g.s).get("dog",{}).get("id",f.dog)))

static func draw(g,f):
 var c=g.venues.coast
 if c.active:
  var stage=c.home.stage if c.mode=="home" else c.stage
  if is_instance_valid(stage):g.ui.draw_texture_rect(stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var i=f.KEYS.find(f.mode)
 var r=f.read(g.s)
 if i<0:
  g.panel(926,466,"兴趣爱好")
  g.button(553,12,286,46,"白沙滩浮潜  ·  海洋图鉴",C+"dive",g.MINT,"book",18)
  var pet=r.get("dog",{})
  var summaries=[
   "钓到 %d 条    ·    图鉴 %d / 4"%[r.get("landed",0),r.get("fish",{}).size()],
   "种植 %d / 3    ·    已收获 %d 次"%[r.get("plots",{}).size(),r.get("harvests",0)],
   "最佳 %d / 6    ·    演唱 %d 次"%[r.get("best",0),r.get("rounds",0)],
   "领养一个新伙伴" if pet.is_empty() else "%s    ·    亲密度 %d"%[f.DOGS[pet.id],pet.bond]]
  for j in 4:
   var x=20+(j%2)*448
   var y=73+(j/2)*161
   var box=g.rect(x,y,436,148)
   g.card(box,TINT[j],18,3)
   oval(g,Vector2(x+73,y+74),55,55,Color("ffffff8c"))
   illustration(g,Vector2(x+73,y+74),j,f)
   g.txt(SUB[j],x+146,y+33,17,g.SLATE)
   g.txt(TITLE[j],x+146,y+70,23,g.INK)
   g.txt(summaries[j],x+146,y+111,17,g.SLATE,0,260)
   g.txt("→",x+402,y+66,23,g.INK,1,43)
   g.hit(box,C+f.KEYS[j])
  g.txt("带着收获回家做饭。想下棋或打麻将，去港湾旅舍的棋桌看看。",23,424,17,g.SLATE)
  g.button(710,398,195,49,"我的生活",C+"back",g.MINT,"",17)
  return
 g.panel(926,466,TITLE[i]+"   /   "+SUB[i])
 g.txt(g.sim.day_label()+"   "+g.sim.time_label(),842,34,17,g.SLATE,2,280)
 var words=[" ".join(f.VERSES[f.verse]),f.TRANSLATIONS[f.verse]] if i==2 else f.LINES[i]
 g.card(g.rect(20,70,884,66),g.NAVY,16,1)
 g.txt(words[0],40,103,20,g.WHITE,0,432)
 g.txt(words[1],491,103,17,g.MINT,0,323)
 if not f.fishing and not f.singing:g.button(831,79,58,48,"",C+"listen",g.GOLD,"sound")
 if i<2 and not f.location(g,f.mode):
  g.card(g.rect(20,150,884,222),TINT[i],17)
  illustration(g,Vector2(174,263),i,f)
  g.txt("等鱼咬钩时提竿，钓到的鱼能带回家做饭。" if i==0 else "种下蔬菜，浇水后睡一晚再来看看。",290,220,21,g.INK,0,574)
  g.txt("到了白沙滩，点「钓鱼与浮潜」。" if i==0 else "到了枫叶公园，点「照看菜园」。",290,277,18,g.SLATE)
  g.button(21,386,286,59,"返回",C+"back",g.PAPER)
  g.button(322,386,582,59,"带我去白沙滩" if i==0 else "带我去枫叶公园",C+"go",g.GOLD,"compass")
  return
 match i:
  0:fishing(g,f,r)
  1:garden(g,f,r)
  2:song(g,f,r)
  3:pet(g,f,r)

static func fishing(g,f,r):
 g.card(g.rect(20,148,884,147),Color("96dce4"),16,1)
 for i in 18:
  if i%6>1 and i/6>0:continue
  var x=52+i%6*145+sin(g.time+i)*11
  var y=174+(i/6)*43+sin(g.time*2.+i)*3
  g.ui.draw_line(g.origin+Vector2(x,y),g.origin+Vector2(x+52,y),Color("dff7ff"),3.,true)
 var bite=f.fishing and f.timer>=f.bite
 var px=240+sin(f.timer*1.6)*16.
 var bob=211+(27. if bite else 5.*sin(f.timer*5.))
 g.ui.draw_line(g.origin+Vector2(99,152),g.origin+Vector2(px,bob),BLUE,2,true)
 oval(g,Vector2(px,bob+11),36,7,Color("5ca8ba"))
 oval(g,Vector2(px,bob),10,17,PAPER)
 oval(g,Vector2(px,bob-6),10,12,g.CORAL)
 if f.fishing:
  var approach=clampf(f.timer/f.bite,0.,1.)
  fish(g,Vector2(lerpf(82.,px-38.,approach),bob+26),2)
 else:fish(g,Vector2(122,250),maxi(0,f.last))
 var note=f.note
 if f.fishing:note="咬钩了！快提竿！" if bite else "盯着浮标，等它沉下去…"
 if note=="":note="每竿 10 分钟，钓到一条鱼可得 1 份食材。"
 g.txt(note,369,208,21,BLUE,0,510)
 g.txt("快慢决定鱼种    ·    成功 %d / %d 次"%[r.get("landed",0),r.get("casts",0)],369,254,17,g.INK,0,510)
 for i in 4:
  var x=20+i*223
  var n=r.get("fish",{}).get(str(i),0)
  g.card(g.rect(x,305,215,69),g.PAPER,12,2)
  fish(g,Vector2(x+57,340),i)
  g.txt(f.FISH[i],x+100,326,17,g.INK)
  g.txt("未钓到" if n==0 else "最长 %d 厘米"%n,x+100,352,15,g.SLATE)
 g.button(21,388,245,58,"收竿离开",C+"back",g.PALE)
 if f.fishing:
  g.button(280,388,624,58,"提竿！" if bite else "提竿",C+"pull",g.GOLD if bite else g.MINT)
 else:
  g.button(280,388,206,58,"浮潜探险",C+"dive",g.MINT,"compass")
  g.button(500,388,187,58,"赶海",C+"tide",g.PAPER)
  g.button(701,388,203,58,"抛竿",C+"cast",g.GOLD)

static func garden(g,f,r):
 var selected=r.get("plots",{}).get(str(f.plot))
 for i in 3:
  var b=r.get("plots",{}).get(str(i))
  var x=20+i*298
  var box=g.rect(x,146,287,173)
  g.card(box,TINT[1] if i==f.plot else g.PAPER,17,2,g.TEAL if i==f.plot else g.PALE,3)
  g.txt("0%d"%(i+1),x+18,168,16,g.TEAL)
  var ready=b!=null and b.count>b.crop and b.water<g.s.day
  var wet=b!=null and b.water==g.s.day
  oval(g,Vector2(x+144,236),74,13,Color("815236" if wet else "bd8555"))
  if b!=null:
   for j in 3:
    sprout(g,Vector2(x+103+j*41,231-absf(j-1)*4),int(b.crop) if ready else -1,1.04 if ready else .56+.14*b.count)
  else:g.txt("+",x+144,196,34,g.SLATE,1)
  var title="空地" if b==null else f.CROPS[b.crop]+"   ·   浇水 %d/%d"%[b.count,b.crop+1]
  g.txt(title,x+144,267,18,g.INK,1)
  var hint="选这里播种" if b==null else ("可以收获" if ready else ("今天浇过了" if wet else "需要浇水"))
  g.txt(hint,x+144,295,16,g.TEAL,1)
  g.hit(box,C+"bed:"+str(i))
 g.txt(f.note if f.note!="" else "每天可浇一次，最后一次浇水后隔天成熟。每次操作用时 5 分钟。",462,350,17,g.SLATE,1,859)
 g.button(20,386,192,60,"离开菜园",C+"back",g.PALE)
 if selected==null:
  for i in 3:g.button(225+i*230,386,219,60,"种%s · %d 天"%( [f.CROPS[i],i+1] ),C+"seed:"+str(i),g.GOLD,"",17)
 elif selected.water==g.s.day:g.txt("明天再来吧",563,416,19,g.TEAL,1)
 elif selected.count<=selected.crop:g.button(225,386,679,60,"浇水",C+"water",g.MINT)
 else:g.button(225,386,679,60,"收获    ·    食材 +%d"%(selected.crop+1),C+"pick",g.GOLD)

static func song(g,f,r):
 g.card(g.rect(20,148,884,167),Color("49396b"),17)
 var beat=f.timer/f.BEAT-2
 for i in 6:
  var x=119+i*136
  var live=f.singing and absf(beat-i)<.23/f.BEAT
  var color=g.MINT if i in f.hits else (g.GOLD if live else Color("655785"))
  g.card(g.rect(x-59,210,118,65),color,14,1)
  g.txt(f.VERSES[f.verse][i],x,242,23,g.NAVY if live or i in f.hits else PAPER,1,114)
  if i in f.hits:g.txt("✓",x,295,18,g.MINT,1)
 if f.singing:
  var x=119+136*beat
  if x>=50:oval(g,Vector2(x,186),12,12,g.GOLD)
  else:g.txt("准备   %d"%ceili(-beat),462,181,18,g.GOLD,1)
 else:g.txt("开口唱，金色圆点到达时按一下节拍    ·    最佳 %d / 6"%r.get("best",0),462,181,17,g.WHITE,1)
 g.txt(f.note if f.note!="" else "每词一拍，合拍 3 次可练习音乐。按键计分，不录音。",462,350,17,g.INK,1)
 g.button(20,386,190,60,"返回",C+"back",g.PALE)
 if not f.singing:g.button(223,386,206,60,"换一句",C+"verse",g.MINT)
 g.button(223 if f.singing else 442,386,681 if f.singing else 462,60,"打拍子  ·  %d / 6"%f.hits.size() if f.singing else "开始唱   ·   8 分钟",C+("beat" if f.singing else "sing"),g.GOLD)

static func pet(g,f,r):
 var dog=r.get("dog")
 var index=f.dog if dog==null else int(dog.id)
 g.card(g.rect(20,148,884,176),TINT[3],16)
 oval(g,Vector2(131,235),68,68,PAPER)
 puppy(g,Vector2(131,235+3.*sin(g.time*4)),index)
 g.txt(f.DOGS[index],237,190,25,g.INK)
 if dog==null:
  g.txt("栗色小狗    ·    爱追浪花" if index==0 else "奶油色小狗    ·    喜欢草地",237,237,20,g.INK)
  g.txt("免费领养一只，选定后会一直陪你生活。",237,279,17,g.SLATE)
  g.button(20,386,208,60,"返回",C+"back",g.PALE)
  g.button(242,386,256,60,"看看另一只",C+"switch",g.PAPER)
  g.button(510,386,394,60,"领养"+f.DOGS[index],C+"adopt",g.GOLD)
 else:
  g.txt("亲密度   %d / 100"%dog.bond,861,192,20,g.INK,2)
  g.bar(237,218,624,dog.bond/100.)
  var d=dog.meters if dog.log==g.s.day else 0.
  g.txt("今日散步    %d / 50 米"%floori(d),237,267,18,g.INK)
  g.txt("已完成" if d>=50 else "步行或慢跑，骑车时暂停",861,267,17,g.SLATE,2)
  for i in 2:
   var k=["feed","pat"][i]
   var done=dog[k]==g.s.day
   var title=(["已喂过","已摸过"][i] if done else ["喂狗粮","摸摸头"][i])
   g.button(223+i*196,386,186,60,title,C+k if not done else "",g.PALE if done else g.MINT)
  g.button(20,386,192,60,"返回",C+"back",g.PAPER)
  g.button(615,386,289,60,"在家等我" if dog.follow else "一起出门",C+"follow",g.GOLD)
 g.txt(f.note if f.note!="" else "每天喂食、摸头和散步都能增进感情。",462,353,17,g.SLATE,1,852)

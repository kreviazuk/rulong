extends RefCounted

const Art=preload("res://scripts/features/festival/tide_art.gd")
const Num=preload("res://scripts/features/learning_book.gd")
const NAMES=["花蛤","寄居蟹","红星海星","小丑鱼","蓝吊鱼","灯笼鱼","珍珠贝","金海马"]
const TIPS=["沙里有一对呼吸孔","背着空螺壳搬家","会用管足在沙上挪动","喜欢钻进海葵","爱在珊瑚旁吃藻","头顶自带一盏灯","软软的外套膜里藏着珍珠","用尾巴勾住水草"]
const THEMES=["珊瑚礁","海草林","蓝月湾"]
var mode="shore"
var home_view=false
var spots=[]
var selected=-1
var turns=8
var score=0
var streak=0
var phase=0.
var feedback=""
var timer=0.
var aimed=0
var dragging=false
var decor=Vector2.ZERO
var bite=-10.
var shine=-10.

static func valid(d):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6 or not d.get("counts") is Array or d.counts.size()!=8:return false
 var catches=0
 for n in d.counts:
  if not Num.integer(n,0,999999):return false
  catches+=int(n)
 if not Num.integer(d.get("food"),0,99) or not Num.integer(d.get("meals"),0,999999):return false
 if d.meals+d.food>catches:return false
 return Num.integer(d.get("theme"),0,2) and Num.integer(d.get("x"),95,665) and Num.integer(d.get("y"),244,355)

func start(h):
 if h.data.is_empty():h.data={"counts":[0,0,0,0,0,0,0,0],"food":0,"meals":0,"theme":0,"x":420,"y":296}
 decor=Vector2(h.data.x,h.data.y)
 var ids=[0,1,2,3,4,5,6,7,0,1,2,3,4,0,1,2,3,4]
 ids.shuffle()
 for i in ids.size():
  var p=Vector2(79+i%6*117,133+i/6*106)+Vector2(randf_range(-9,9),randf_range(-8,8))
  spots.append({"id":ids[i],"pos":p,"open":false})
 show("点礁石或水洼，等浮标进入金色区域再捞")

func show(note):
 feedback=note
 timer=3.4

func sweet():
 return .195 if aimed<5 else .118

func pointer():
 return .5+.46*sin(phase)

func tick(_h,dt):
 timer=maxf(0.,timer-dt)
 if mode=="shore" and selected!=-1:
  phase+=dt*(3.5 if aimed<5 else 4.5)

func scoop(h):
 var delta=absf(pointer()-.5)
 var i=aimed
 spots[selected].open=true
 turns-=1
 if delta<=sweet():
  streak+=1
  var perfect=delta<.052
  var won=(180 if i>=5 else 80)+20*streak+(65 if perfect else 0)
  score+=won
  var counts=h.data.counts
  var first=counts[i]==0
  counts[i]=mini(int(counts[i])+1,999999)
  h.data.food=mini(99,mini(counts.reduce(func(a,b):return a+int(b),0)-int(h.data.meals),int(h.data.food)+1))
  show(("正中！" if perfect else "")+NAMES[i]+("  首次入馆" if first else "  连捞 %d"%streak)+"  +%d"%won)
  h.save()
 else:
  streak=0
  show("溜走啦！下一次在金色区域里出手")
 selected=-1
 if turns==0:h.finish(score,"收潮啦！本趟的收获已安置在私人水族馆")

func discovered(d):
 return d.counts.filter(func(n):return n>0).size()

func input(h,kind,p):
 if mode=="tank":
  tank_input(h,kind,p)
  return
 if kind!="down":return
 if Rect2(765,30,210,57).has_point(p):
  mode="tank"
  timer=0.
 elif selected>=0:
  if Rect2(762,307,215,78).has_point(p):scoop(h)
  elif Rect2(764,388,211,52).has_point(p):selected=-1
 else:
  for i in spots.size():
   if spots[i].open or spots[i].pos.distance_to(p)>49:continue
   selected=i
   aimed=spots[i].id
   phase=-PI*.5
   timer=0.
   return

func tank_input(h,kind,p):
 var d=h.data
 if dragging:
  if kind=="move" or kind=="up":
   decor=p.clamp(Vector2(95,244),Vector2(665,355)).round()
  if kind=="up":
   d.x=int(decor.x)
   d.y=int(decor.y)
   h.save()
  if kind in ["cancel","up"]:
   dragging=false
   decor=Vector2(d.x,d.y)
  return
 if kind!="down":return
 if Rect2(766,368,210,58).has_point(p):
  mode="shore"
  timer=0.
 elif Rect2(767,277,210,63).has_point(p):
  if d.food==0:show("赶海捞到小动物，就能带回鱼粮")
  elif h.time-bite>1.25 and d.meals<999999:
   d.food-=1
   d.meals+=1
   bite=h.time
   if int(d.meals)%3==0:
    shine=h.time
    show("同种已满两只的伙伴，孵出了金色宝宝！" if d.counts.max()>1 else "再捞一只相同伙伴，解锁金色宝宝")
   h.save()
 elif Rect2(768,198,208,57).has_point(p):
  d.theme=(int(d.theme)+1)%3
  h.save()
 elif p.distance_to(decor)<48:dragging=true
 else:
  for i in NAMES.size():
   if d.counts[i]>0 and Art.at(h,i,bite).distance_to(p)<38:
    show("%s × %d  ·  %s"%[NAMES[i],d.counts[i],TIPS[i]])
    return

func draw(h):
 var d=h.data
 if mode=="tank":
  Art.tank(h,d,decor,bite,shine)
  h.text("私人水族馆",871,50,25,"fff5d9")
  h.text("已收集   %d / 8"%discovered(d),871,91,19,"85e4d6")
  h.text("集齐一对，累计喂食三次",871,136,16,"ddf7f1",225)
  h.text("孵出一只金色宝宝",871,162,16,"ffdc82")
  h.btn(768,198,208,57,"换景  ·  "+THEMES[d.theme],"d3f4eb")
  h.btn(767,277,210,63,"喂食  × %d"%d.food)
  h.btn(766,368,210,58,"回收藏柜" if home_view else "回到海滩","fff6df")
  h.text(feedback if timer>0 else "拖动沉船布景   ·   点伙伴看介绍   ·   已喂食 %d 次"%d.meals,373,416,18,"fffcdf",690)
  return
 Art.beach(h,spots,selected)
 h.box(16,15,331,49,"143d50e6",21)
 h.text("剩 %d 次    ·    %d 分    ·    连捞 %d"%[turns,score,streak],181,39,18,"fff6e0")
 h.btn(765,30,210,57,"私人水族馆  %d/8"%discovered(d),"bbf2dd")
 if selected<0:
  h.text("白沙滩  ·  退潮",870,141,23,"fff1bc")
  h.text("翻礁石，捡贝壳",870,201,18,"fff5d7")
  h.text("捞水洼，找小鱼",870,234,18,"fff5d7")
  h.text("有金光的地方更稀有",870,278,18,"ffdb75")
  h.text("每次捞到送一份鱼粮",870,351,17,"c4f1ea")
  h.text("去馆里喂给小伙伴吧",870,382,17,"c4f1ea")
 else:
  Art.animal(h,aimed,869,151,1.13,1,false)
  h.text(NAMES[aimed],870,211,21,"fff4cb")
  h.box(761,250,217,27,"092839",12)
  h.box(870-sweet()*210,250,sweet()*420,27,"f5b940",6)
  h.line(870,251,870,276,"fff0b1",4)
  h.dot(765+210*pointer(),264,11,"fff7ee")
  h.btn(762,307,215,78,"捞起来！","ffcd65","193747",24)
  h.btn(764,388,211,51,"换一个","2e6873","fffdf7")
 h.box(53,397,625,44,"17404de0",19)
 h.text(feedback if timer>0 else ("等白点进入金色区域，点「捞起来」" if selected>=0 else "点礁石或水洼，看看里面藏了谁"),366,419,18,"fffbe5")

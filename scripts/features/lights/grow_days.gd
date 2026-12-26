extends RefCounted

# The daily scene and the regular 30-minute lesson have separate caps.
# Records contain only numeric values; all captions stay in the game.
const Num=preload("res://scripts/features/learning_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const LABEL=["照顾宝宝","牵手学走路","搭彩色积木","放学后的小测","同学来信","青春期的心愿","大学生活","下班回家"]
const TASKS=[
 [["选布书","轻翻书页","指认小鸭"],["铺好软垫","侧躺玩耍","轻轻翻身"],["握住铃柄","轻晃手腕","听听铃声"]],
 [["蘸颜料","印小手","擦干净"],["拉住手","迈半步","抱一抱"],["放大块","叠中块","放屋顶"]],
 [["穿围裙","画云朵","洗画笔"],["排队出发","穿过彩门","领贴纸"],["找方块","搭小桥","过小车"]],
 [["画天空","涂海面","加白帆"],["接棒","跑过弯道","交棒"],["对折纸","折机翼","试飞"]],
 [["排版","写标题","画插图"],["热身","起跑","冲线"],["装底盘","配马达","安车轮"]],
 [["选作品","装画框","挂展墙"],["热身","团队配合","得分"],["装关节","接电路","试抓取"]],
 [["观察实物","画线稿","上色"],["记心率","做测试","写报告"],["画图纸","建模型","测强度"]],
 [["租展厅","布展","开幕"],["讲战术","带队训练","复盘"],["排查故障","更换零件","试车"]]]
# A choice favours study / confidence. Its result is remembered on the next visit.
const STORIES=[
 [
  ["社团招新","我想进乐队，可我还没学会识谱。","陪练一节课","去听公开排练","把音符画成了彩色小鸟","认识了愿意一起练习的鼓手"],
  ["同桌的邀请","同桌约我放学去海边，还有作业没写完。","邀请他一起写","先去海边放松","两个人找到了两种解法","捡到贝壳做成了友谊手链"],
  ["落选之后","接力队的名单里没有我。","一起看录像","陪我去散步吧","找到了交接棒的小窍门","愿意再试试别的位置了"]],
 [
  ["毕业季","想当画师，可老师建议我选理科。","看看专业课程","支持办小画展","发现了很喜欢的动画专业","第一次有人想买这幅画"],
  ["想晚一点回家","同学们想在灯塔下面看日落。","约定回家时间","陪你一起去","自己排好了晚上的时间表","把家人介绍给了好朋友"],
  ["我有自己的打算","这次没考好，我想自己安排复习。","一起找薄弱点","相信你的计划","攻克了最难的一道题","主动邀请大家周末来学习"]],
 [
  ["一张船票","研究小组要去岛上做实地调查。","帮忙列实验清单","支持独自出发","第一篇报告入选校刊","学会了独自安排食宿"],
  ["第一份实习","本地公司的实习和外地交流撞期了。","选择本地实习","远行见识世界","拿到了导师的推荐信","结识了远方的搭档"],
  ["毕业前夜","明天答辩，一想起上台就紧张。","模拟一次答辩","抱抱就好","答辩时讲得特别流利","学会了在台上微笑"]],
 [
  ["下班后的电话","工坊今天关门很晚，我有点想家。","一起准备明天","回家吃顿热饭","把新方案画在了餐巾上","带了儿时爱吃的点心回家"],
  ["第一位徒弟","今天来了个很像小时候的我的学徒。","备一堂示范课","邀请徒弟来做客","学徒带来了一份新点子","餐桌上又多了一副碗筷"],
  ["周末小聚","好久没一起吃早饭了，明天有空吗？","一起做早饭","翻翻旧相册","记下了家传的菜谱","找到了第一次上学的照片"]]]
const CARE=["小嘴一张一合，肚子饿啦","小手揉着眼睛，好困呀","小脚蹬个不停，尿布湿啦"]
const ITEMS=["喂奶","轻轻哄睡","换尿布"]
const COLOR=["ec896f","f6c454","59b79a","78aadb"]
const NAME=["珊瑚红","南瓜黄","树叶绿","海湾蓝"]
var phase=0
var index=0
var stage=0
var misses=0
var sequence=[]
var variant=0
var result=""
var previous=""
var journal_only=false
var solutions=[]
var puzzle=[]

static func fresh():
 return {"day":0,"study":0,"courage":0,"care":0,"turns":[]}

static func valid(a,born,day):
 if not a is Dictionary or a.size()!=5:return false
 for k in ["study","courage","care"]:
  if not Num.integer(a.get(k),0,100):return false
 if not Num.integer(a.get("day"),0,day) or not a.get("turns") is Array or a.turns.size()>8:return false
 if a.turns.is_empty():return a.day==0 and not a.study and not a.courage
 var recent=0
 for v in a.turns:
  if not v is Array or v.size()!=4:return false
  if not Num.integer(v[0],maxi(recent+1,born),day) or not Num.integer(v[1],0,7):return false
  if not Num.integer(v[2],0,2) or not Num.integer(v[3],0,1):return false
  recent=int(v[0])
 return a.day==recent

static func caption(v):
 var t=int(v[1])
 if t<4:return ["在怀里安静了下来","迈出了稳稳的三步","搭起了一座彩色灯塔","独立完成了课后测验"][t]
 return STORIES[t-4][int(v[2])][4+int(v[3])]

static func score(k):
 var a=k.get("diary",{})
 return mini(100,55+int(a.get("study",0))/2+int(k.marks[0]+k.marks[1]+k.marks[2]))

func start(h,k,age_stage,id):
 index=id
 stage=age_stage
 phase=0
 misses=0
 result=""
 var a=k.get("diary",fresh())
 journal_only=a.day==h.s.day
 variant=(int(h.s.day)+int(k.born)+index)%3
 previous=caption(a.turns.back()) if not a.turns.is_empty() else ""
 if stage==0:
  sequence=[0,1,2]
  sequence.shuffle()
 elif stage==1:
  sequence=[0,1,2,3,4]
  sequence.shuffle()
  sequence.resize(3)
 elif stage==2:
  sequence=[0,1,2,3]
  sequence.shuffle()
 elif stage==3:
  for i in 3:
   var x=randi_range(3,9)
   var y=randi_range(1,x-1)
   var n=[x+y,x-y,x*y][i]
   puzzle.append("%d   %s   %d    =    ?"%[x,["+","−","×"][i],y])
   var choices=[n,n+1,n+2]
   if n>1:choices[1]=n-1
   choices.shuffle()
   solutions.append(choices)
   sequence.append(choices.find(n))

func option(i):
 match stage:
  1:return Rect2(515+i*85,246+(i%2)*49,75,75)
  2:return Rect2(520+i*105,279,97,78)
  4,5,6,7:return Rect2(517,230+i*68,417,57)
  _:return Rect2(519+i*140,267,132,78)

func handle(h,p):
 if Rect2(825,98,113,48).has_point(p):return true
 if result!="" or journal_only:return false
 var choice=-1
 for i in [3,5,4,3,2,2,2,2][stage]:
  if option(i).has_point(p):choice=i
 if choice<0:return false
 if stage<4:
  if choice!=sequence[phase]:
   misses+=1
   h.toast(["再看看宝宝需要什么","踩到发光脚印上","看看下一块的颜色","再算一次试试看"][stage])
   return false
  phase+=1
  if phase<sequence.size():return false
  choice=int(misses>0)
 result=finish(h,choice)
 return result==""

func finish(h,choice):
 var host=h.game
 var list=host.profiles(h.s)
 if index>=list.size():return ""
 var child=list[index]
 var a=child.get("diary",fresh())
 if a.day==h.s.day:return ""
 if h.s.time+20>1439:
  h.toast("明天再一起玩吧")
  return ""
 var d=host.read(h)
 child.diary=a
 if index==0:d.first=child
 if not is_same(d,h.data):h.data.merge(d,true)
 var study=mini(100-int(a.study),(3 if choice==0 else 1) if stage!=3 else maxi(1,6-misses))
 var courage=mini(100-int(a.courage),1 if choice==0 else 4)
 a.day=int(h.s.day)
 a.study+=study
 a.courage+=courage
 a.turns.append([a.day,stage,variant,choice])
 if a.turns.size()>8:a.turns.pop_front()
 var bond=host.add_bond(h.s,child.name,5)
 h.sim.advance(20,1)
 host.N.Daily.benefit(h.sim,{"social":12,"fun":9})
 var line=caption(a.turns.back())
 h.sim.event(child.name+"  ·  "+line)
 h.toast("学习 +%d    自信 +%d    亲密 +%d"%[study,courage,bond])
 h.save()
 return line

func draw(h,k):
 var a=k.get("diary",fresh())
 h.text(LABEL[stage],664,123,22,Art.GREEN,285)
 h.btn(825,98,113,48,"返回",Art.PAPER)
 if result!="" or journal_only:
  h.text("成长手记   ·   学习 %d   自信 %d"%[a.study,a.courage],722,175,19,Art.WATER)
  for j in mini(a.turns.size(),4):
   var turn=a.turns[-j-1]
   h.text("第 %d 天    "%turn[0]+caption(turn),725,222+j*44,17,Art.GREEN if j==0 else Art.BLUE,412)
  h.text("今天已经陪伴过了，明天再来吧",725,397,16,Art.CORAL)
  return
 if stage>=4:
  var row=STORIES[stage-4][variant]
  h.text(row[0],727,167,18,Art.CORAL)
  h.text(row[1],727,201,18,Art.BLUE,423)
  for i in 2:
   var r=option(i)
   h.btn(r.position.x,r.position.y,r.size.x,r.size.y,row[i+2],Art.GOLD if not i else "b8e4cf")
 else:
  var expected=sequence[phase]
  h.text("一起完成    %d / %d"%[phase,sequence.size()],728,166,18,Art.WATER)
  match stage:
   0:h.text(CARE[expected],726,216,21,Art.BLUE)
   1:h.text("牵好小手，跟着金色的脚印走",726,207,19,Art.BLUE)
   2:
    for i in 4:
     var x=555+i*111
     h.box(x-39,198,78,54,COLOR[sequence[i]],12)
     h.text("好" if i<phase else ("↓" if i==phase else ""),x,227,20,Art.SHELL)
   3:h.text(puzzle[phase],727,217,26,Art.BLUE)
  for i in [3,5,4,3][stage]:
   var r=option(i)
   var p=r.get_center()
   if stage==1:
    h.dot(p.x,p.y,35,Art.GOLD if i==expected else "e9e4cc")
    h.oval(p.x,p.y+5,9,15,Art.WOOD)
    for j in 4:h.dot(p.x-7+j*5,p.y-12+abs(j-1),2.8,Art.WOOD)
   elif stage==2:h.btn(r.position.x,r.position.y,r.size.x,r.size.y,NAME[i],COLOR[i],Art.BLUE,16)
   else:h.btn(r.position.x,r.position.y,r.size.x,r.size.y,ITEMS[i] if stage==0 else str(solutions[phase][i]),"b9e5cd")
 if previous!="":h.text("上回   ·   "+previous,723,398,15,Art.WATER,421)
 else:h.text("陪伴一次用时 20 分钟，每天一次",725,398,16,Art.WATER)

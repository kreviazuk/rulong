extends RefCounted

const PHONE=[["map","城镇地图","map"],["book","表达手册","book"],["house","人生日记","diary"],["cash","背包","bag"],["chat","镇上朋友","friends"],["compass","设置与玩法","settings"]]
# Static menu entries are in venues.json. Only the context-dependent entries need code.
static func choices(game,index,place,fixed):
 var s=game.s
 var sim=game.sim
 var list=fixed.duplicate(true)
 match place:
  "cafe":
   if not s.employed:list.append(["参加英语面试","apply"])
   else:list.append(["开始工作  ·  3 小时  $"+str(sim.careers.base("barista"))+" 起","work"])
  "home":
   if not sim.housed():
    var deposit=0 if game.Life.LEASE_EVENT in s.done else 80
    if not s.deal:list.append(["用英语谈房租","bargain"])
    list.append(["付一周租金 $"+str(s.rate)+"  + 押金 $"+str(deposit),"rent"])
   else:list.append_array([["用快捷食材做饭  +40","cook"],["回家睡觉","sleep"],["亲子接话","family"],["亲子轮流说","duo"]])
  "inn":
   var price="免费住一晚" if s.day<=3 else ("住一晚  $24" if s.cash>=24 else "申请应急住宿")
   list.push_front([price,"sleep"])
  "garage":
   list.append(["自行车已购入  ·  移速提升","status"] if s.bike else ["购入自行车  $180","buy:3"])
  "post":
   if s.route<0:list.append(["接取送件任务  ·  报酬 $20","accept"])
   else:list.append(["送件至"+game.Life.ZH[s.route],"go:"+str(s.route)])
  "museum":
   list.append(["看海港画展  +18 体力" if s.last_rest!=s.day else "再看一次画展","exhibit"])
 if not sim.has_child():list=list.filter(func(row):return row[1] not in ["family","duo"])
 if s.route==index:list.push_front(["交付包裹  +$20","deliver"])
 var count=sim.talks[index].size()
 list.append(["英语交流  ·  "+str((int(s.count.get(str(index),0))%count)+1)+" / "+str(count),"talk"])
 if s.flowers>0:list.append(["送花给 "+game.Life.PEOPLE[index+1]+"   好感 +8","gift"])
 return list

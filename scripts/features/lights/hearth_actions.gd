extends RefCounted
# IDs 0..32 are the permanent furniture IDs. The first choice also works
# with homes designed before the 3D view was added.
const P=preload("res://scripts/features/lights/build_plan.gd")
const POSES=["walk","sleep","sit","work","wash","sit","eat","eat","sit",
 "sit","play","play","play","work","sit","work","sit","work","work","sit","play","sleep","play","work","sit",
 "play","work","work","sit","sleep","play","work","sit"]
# Object IDs, caption, minutes, energy cost, effects, skill, animation, minimum age.
const EXTRA={
 "rest":[[1,29,21],"躺着看书",20,-15,{"fun":19},"","sit",3],
 "tale":[[1,29,16,25],"睡前故事",20,-6,{"social":22,"fun":18},"","talk",6],
 "cartoon":[[2,9],"看动画片",18,-6,{"fun":22},"","sit",0],
 "dance":[[2,9,11],"跟着跳舞",18,5,{"fun":24,"hygiene":-5},"sport","play",3],
 "bake":[[3,31],"烤海盐蛋糕",35,4,{"fun":13,"hunger":30},"cooking","work",12],
 "party":[[3,7,31],"全家晚餐",40,4,{"social":25,"hunger":57},"cooking","work",12],
 "wash":[[4,26],"洗漱换衣",12,0,{"hygiene":50},"","wash",3],
 "supply":[[6,14],"买食材 ×3  $12",10,0,{},"","work",12],
 "juice":[[6,7,32],"喝一杯果汁",8,-3,{"hunger":12,"fun":5},"","eat",3],
 "edit":[[8,13,14,28],"画家庭肖像",30,3,{"fun":21},"painting","work",3],
 "song":[[12,14],"写一首曲子",35,4,{"fun":18},"music","play",6],
 "novel":[[14,16,28],"写小说",40,4,{"fun":16},"coding","sit",6],
 "cards":[[7,11,25,32],"桌游时间",22,2,{"fun":29,"social":16},"","play",3],
 "train":[[10,20,23],"体能训练",25,8,{"fun":19,"hygiene":-12},"sport","play",6],
 "fish":[[15,19,24],"画小鱼",15,1,{"fun":16},"painting","work",3],
 "tidy":[[5,26,27,32],"打扫全屋",20,4,{"fun":10,"hygiene":8},"","work",6],
 "repair":[[3,6,9,10,11,14,24,26,31],"动手修好",25,3,{"fun":8},"coding","work",12],
 "sow":[[17,18],"播种",15,2,{"fun":9},"","work",3],
 "water":[[17,18],"浇水除虫",12,2,{"fun":12},"","work",3],
 "pick":[[17,18],"摘菜备餐",12,1,{"fun":12},"","work",3],
 "sell":[[17,18],"卖掉收成",15,1,{"fun":12},"","work",6],
 "feed":[[22,30],"添一碗粮",10,1,{"fun":12,"social":6},"","work",3],
 "trick":[[22,30],"练习握手",18,2,{"fun":19,"social":14},"sport","play",6],
 "groom":[[22,30],"洗澡梳毛",15,2,{"fun":15,"social":8},"","wash",6],
 "chat":[[],"聊聊今天",12,0,{"social":28},"","talk",0],
 "joke":[[],"讲个笑话",10,1,{"fun":16,"social":16},"","talk",3],
 "hug":[[],"温暖拥抱",8,0,{"social":23,"fun":10},"","talk",0],
 "makeup":[[],"道歉和好",10,0,{"social":12},"","talk",3],
 "tease":[[],"藏起拖鞋",8,1,{"fun":17},"","play",3],
 "feedbaby":[[],"喂宝宝",16,2,{"social":22},"","talk",12]
}
const FRIEND=["chat","joke","hug","makeup","tease","feedbaby"]
const FARM=["sow","water","pick","sell"]
const PET=["feed","trick","groom"]
const CREATIVE=["song","novel","edit"]
const MOODS=["平静","开心","难过","生气","尴尬","紧张","自信","浪漫","专注","满足","困倦","孤单"]
const GOALS=["甜蜜餐桌","小小艺术家","运动健将","贴心家人","绿色庭院","发明能手"]
const HINTS=["亲手做 5 顿饭","完成 5 次创作","运动 5 次","和家人或来客互动 5 次","收获 5 次蔬果","修理或编程 5 次"]
const CATEGORIES=[["3","31","bake","party"],["12","13","song","novel","edit","fish"],["10","20","dance","train","trick"],["hug","chat","joke","feedbaby","tale","makeup","party"],["pick","sell","18"],["14","repair","23"]]
const NATURE=["美食家","爱艺术","好动","顾家","爱园艺","好奇","爱干净","贪睡","爱玩","慢热"]
const BONUS=["料理更快","创作更快","运动更快","陪伴更快","园艺更快","修理与编程更快","洗浴更快","睡眠恢复更多","玩耍更开心","独处也能恢复社交"]

static func available(id):
 var keys=[str(id)]
 for k in EXTRA:
  if id in EXTRA[k][0]:keys.append(k)
 return keys

static func known(op):
 return op is String and (EXTRA.has(op) or (op.is_valid_int() and str(int(op))==op and int(op) in range(33)))

static func info(op):
 if EXTRA.has(op):return EXTRA[op]
 var i=int(op)
 var r=P.USE[i]
 var age=12 if i in [3,23,26,31] else (6 if i in [10,14,20] else 0)
 return [[i],"走到这里" if not i else r[0],1 if not i else r[1],r[2],{} if not i else r[3],r[4],POSES[i],age]

static func cost(op,persona):
 var n=info(op)[2]
 if (persona<6 and op in CATEGORIES[persona]) or (persona==6 and op in ["4","5","26","wash","tidy"]):return maxi(1,n-5)
 return n

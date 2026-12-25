extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
# Each project is a practical ordering task. Only the last step spends time.
# Advanced work is limited to a single paid request across all disciplines per day.
const PROJECTS=[
 [["番茄汤","Wash the tomatoes.","Chop them.","Simmer the soup."],["花园沙拉","Rinse the lettuce.","Tear the leaves.","Toss with dressing."],["野餐三明治","Slice the bread.","Add the filling.","Wrap it up."]],
 [["钢琴练习","Open the lid.","Find middle C.","Play a scale."],["小镇合唱","Warm up your voice.","Sing the verse.","Take a bow."],["街头演出","Set up the stage.","Perform the song.","Pack up the gear."]],
 [["海湾水彩","Sketch the coast.","Paint the sea.","Let it dry."],["静物写生","Arrange the fruit.","Draw the outline.","Add shadows."],["画展海报","Plan the layout.","Paint the letters.","Hang the poster."]],
 [["晨间慢跑","Warm up.","Run a lap.","Cool down."],["海边骑行","Put on your helmet.","Ride along the coast.","Park the bike."],["带队远足","Check the route.","Lead the hike.","Count everyone on return."]],
 [["第一个程序","Open the editor.","Write the code.","Run the program."],["修复错误","Reproduce the bug.","Fix the code.","Test the fix."],["发布小游戏","Build the game.","Test the controls.","Release the game."]]]
const SOURCES=["家里做饭、共享厨房、超市菜谱","钢琴和唱歌","在画架前作画","跑步、骑行或跑步机","电脑练习和程序员班次"]
const WORDS=[
 ["洗净番茄 / 切碎 / 炖汤","冲洗生菜 / 撕成小片 / 拌入酱汁","切面包 / 加馅 / 包好"],
 ["打开琴盖 / 找到中央 C / 弹音阶","开嗓 / 唱主歌 / 鞠躬","搭舞台 / 表演 / 收好设备"],
 ["勾海岸线 / 画海面 / 晾干","摆好水果 / 勾轮廓 / 加阴影","排版 / 写标题 / 挂海报"],
 ["热身 / 跑一圈 / 放松","戴头盔 / 沿海岸骑行 / 停车","看路线 / 带队 / 返回后清点人数"],
 ["打开编辑器 / 写代码 / 运行","复现问题 / 改代码 / 验证修复","构建 / 测试操作 / 发布"]]
const FEES=[0,0,12,18,25,36]
static func available(sim,id,job):
 if not sim.is_solo() or id not in range(5):return "暂时不能练习"
 if job:
  if Book.level(sim.s,Book.SKILLS[id])<2:return "达到 2 级可接委托"
  if Book.read(sim.s).get("gig",0)==sim.s.day:return "今天已经完成一份委托"
 if sim.s.time+(45 if job else 20)>=1440:return "今天时间不够了，明天再试"
 if sim.s.energy<(8 if job else 4):return "先吃点东西或休息一下吧"
 return ""

static func finish(sim,id,task):
 if task not in [0,1,2] or not available(sim,id,task==2).is_empty():return ""
 var skill=Book.SKILLS[id]
 var before=Book.points(sim.s,skill)
 var rank=Book.level(sim.s,skill)
 var job=task==2
 sim.advance(45 if job else 20,8 if job else 4)
 if job:
  var pay=FEES[rank]
  Book.state(sim).gig=sim.s.day
  sim.s.cash+=pay
  sim.s.pay+=pay
 var changes={"fun":12}
 if id==3:changes.hygiene=-9
 Book.benefit(sim,changes,skill,2)
 var title=PROJECTS[id][task][0]
 sim.event(("完成委托" if job else "练习")+ " · "+title)
 sim.save()
 var amount=Book.points(sim.s,skill)-before
 var text=Book.TITLES[id]+(" +%d"%amount if amount>0 else "已满级")
 if rank!=Book.level(sim.s,skill):text+="   升到 %d 级"%Book.level(sim.s,skill)
 if job:text+="   收入 $%d"%FEES[rank]
 return text

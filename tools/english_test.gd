extends SceneTree

# Opening a pre-English save must not write translated names into its ID fields.
const Legacy=preload("res://scripts/features/legacy_english.gd")
const Kids=preload("res://scripts/features/lights/kids.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL English: ",label)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 for i in Kids.NAMES.size():
  check(Legacy.display(Kids.NAMES[i])==["Piper","Stella","Max","Annie","Isla","Summer"][i],"child ID "+str(i))
 var logs={
  "第 12 天  09:46   Alex  ·  做一顿饭":"Cook a meal",
  "第 12 天    屋顶舞会  ·  2 位来宾，3 星评价":"Rooftop dance",
  "第 12 天    和 Mia 一起散步  ·  奶泡出海了":"Foam at Sea",
  "数数夜里的星星":"Count stars",
  "心愿达成 · 多才多艺":"All-Rounder",
  "完成委托 · 番茄汤":"Tomato soup",
  "搬进了海滩木屋。":"Beach Cabin",
  "奶泡来家里了！":"Froth",
  "和 Alex Smith 温暖拥抱":"Warm hug with Alex Smith",
  "店铺 2 家    出租房 1 处    明信片 8 张":"Rentals 1",
  "现金 42    存款 24    技能总计 9 级":"Skill levels 9"
 }
 for old in logs:
  var text=Legacy.display(old)
  check(text.contains(logs[old]) and not Legacy.han.search(text),"archive "+text)
  check(Legacy.display(text)==text,"repeat "+text)
 var s={"extensions":{"learning":{"bonus":{"reply":["Nice to meet you.","很高兴见到你。",1]}}}}
 var copy=s.duplicate(true)
 var pair=Learning.row(s,"reply")
 check(pair[0]=="Nice to meet you." and not Legacy.han.search(pair[1]),"saved dialogue")
 check(copy==s,"no writes on read")
 print("English: ",checks," checks, failures=",errors)
 quit(mini(errors,1))

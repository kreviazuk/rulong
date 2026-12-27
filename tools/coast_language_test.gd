extends "res://tools/coast_test.gd"

# Smoke never reads or writes the real language preference or game slots.
const Language=preload("res://scripts/features/language.gd")
const Desk=preload("res://scripts/features/lights/desk.gd")
var output=""

func capture(label):
 await frame()
 if not visual:return
 await frame()
 check(root.get_texture().get_image().save_png(output+label+".png")==OK,"capture "+label)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 output="res://output/language/"+("tablet/" if "--tablet" in args else "phone/")
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 g.s.pace=false
 await frame()
 var lang=g.language
 var pref="user://qa-language-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
 lang.start(pref)
 check(not lang.chinese and lang.next_label()=="中文","English default")
 check(lang.display("小禾")=="Piper","legacy English")
 await tap(C+"menu")
 await capture("en")
 var pos=f.point
 var before=g.s.duplicate(true)
 var menu=g.hitboxes.duplicate(true)
 await tap(C+"language")
 await capture("zh")
 check(f.mode=="menu" and f.point==pos and lang.chinese and lang.next_label()=="English","toggle in place")
 check(g.s==before,"no mutation of game or hints")
 check(menu==g.hitboxes,"language-independent input targets")
 var cold=Language.new()
 cold.start(pref)
 check(cold.chinese and cold.display("Town Map")=="小镇地图","cold start preference")
 for label in f.guide.NAMES:
  check(lang.display(label)!=label,"map "+label)
 for pair in [["Lantern Quay","灯港乐园"],["Enter Café","进入咖啡馆"],["Enter Aquarium","进入水族馆"],["Home & Lodging","住宅与住宿"],["Day 25   Mon","第 25 天   周一"],["Age 29   ·   Curious","29 岁   ·   好奇"],["Unknown text 839","Unknown text 839"],["小禾","小禾"],["08:30","08:30"]]:
  check(lang.display(pair[0])==pair[1],pair[0]+" => "+lang.display(pair[0]))
 check(lang.display("Day 1   Mon    08:00      $500")=="第 1 天   周一    08:00      $500","daily header")
 check(lang.display("Café   ·   Set 1    1 / 10")=="咖啡馆   ·   第 1 组    1 / 10","lesson title")
 var desk=Desk.new()
 desk.ui=g.ui
 desk.key="quay"
 check(desk.localized("Aquarium")=="水族馆" and desk.localized("Launch")=="出发","quay context")
 check(lang.display("Visit")=="拜访" and desk.localized("Visit")=="参观","context isolation")
 check("米" in desk.localized("2 m") and "秒" in desk.localized("1.25 s"),"short formats")
 check(lang.hint("I'd like to try the cold brew, please.","Request · cold brew")=="我想尝尝冷萃咖啡，可以吗？","phrase")
 check(lang.definition(["apple"],"fruit")=="苹果","dictionary")
 check(lang.hint("All set?","My own hint","own-0")=="My own hint","never overwrite imported hints")
 check(lang.display("Claim")=="领取奖励" and lang.display("Sam invited you for a walk")=="Sam邀你散步","life actions")
 check(lang.clue(["002-001",2,"Hello","Greetings · H_l_o"])=="你好","clue")
 check(lang.definition(["newword"],"fallback")=="fallback","missing entry")
 await tap(C+"guide")
 await capture("map")
 await tap(C+"quay_map")
 await capture("quay")
 check(f.guide.quay_page,"quay available")
 g.back()
 g.back()
 if f.mode=="walk":await tap(C+"menu")
 await tap(C+"settings")
 await capture("options")
 await tap(C+"language")
 check(f.mode=="options" and not lang.chinese,"settings toggle")
 check(lang.display("Town Map")=="Town Map" and desk.localized("Launch")=="Launch","back to English")
 check(lang.definition(["apple"],"fruit")=="fruit" and lang.hint("Hello","Greeting")=="Greeting","no Chinese leak")
 cold.start(pref)
 check(not cold.chinese,"English persisted")
 await tap(C+"language")
 g.back()
 if f.mode=="walk":await tap(C+"menu")
 await tap(C+"daily")
 await capture("life")
 await tap("screen/daily/lights")
 await capture("town")
 g.back()
 g.back()
 var learning=g.venues.learning
 if f.mode=="menu":await tap(C+"menu")
 await tap(C+"cafe")
 await tap("phone")
 await tap("learning")
 check(g.page==learning.PAGE and learning.mode=="hub","cafe phone opens language log")
 await capture("learning")
 learning.level=0
 learning.cn=true
 await tap(L+"places")
 await tap(L+"place:0")
 await tap(L+"unit:0")
 await capture("practice")
 check(learning.line[0].begins_with("I'd like") and learning.choices[learning.right]==learning.line[0],"English answer preserved")
 check(learning.Book.catalog.cafe[0][1]=="Request · cold brew","source hints unchanged")
 var intended=learning.line[0]
 learning.reveal_words(g)
 await capture("dictionary")
 check("我" in learning.meaning(lang),"contraction lookup")
 check(learning.line[0]==intended and learning.mode=="words","word lookup preserves lesson")
 var original_words=learning.words
 learning.words=["seen","xylophone"]
 learning.term=0
 check("看见" in learning.meaning(lang),"inflected word")
 learning.term=1
 check("本地词典" in learning.meaning(lang),"no dictionary entry")
 learning.term=0
 learning.words=original_words
 g.display("settings")
 await capture("settings")
 await tap("language")
 check(not lang.chinese and g.page=="settings","indoor settings toggle")
 var bad=ConfigFile.new()
 bad.set_value("display","language",35)
 bad.save(pref)
 cold.start(pref)
 check(not cold.chinese,"invalid preference falls back")
 DirAccess.remove_absolute(ProjectSettings.globalize_path(pref))
 desk.ui=null
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Language: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

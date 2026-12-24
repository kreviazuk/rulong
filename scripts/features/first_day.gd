extends RefCounted

const Path=preload("res://scripts/features/life_path.gd")
const PAGE="screen/first_day"
const C=PAGE+"/"
const SEA=Color("102d3bed")
var origin=""

func register(v):
 v.first_day=self
 v.add_screen("first_day",draw,back,command)
 v.add_app("first_day","初到小镇","planner",open,available)
 for shop in ["market","bakery"]:
  v.add_action(shop,"first_order","用英语购物",order,available,true)
 v.occurred.connect(observe)

func available(g):return Path.first_day(g.s)

func observe(g,place,event,_data):
 # Only a confirmed purchase from the shop emits this event. Drafts and
 # practice runs do not change the checklist, the wallet or the diary.
 if event=="english_purchase" and place in ["market","bakery"]:g.sim.record_grocery()

func order(g):
 if g.room not in [2,4] or not available(g):return
 var lesson=g.venues.learning
 lesson.chat_here(g,g.room)
 lesson.chat.menu(g,false)

func world_draw(g):
 if g.room<0 and g.auto_id<0:shortcut(g,false)

func shortcut(g,coast):
 if not available(g):return
 var y=70 if coast or g.s.compact else 260
 var box=g.rect(g.margin,y,221,44)
 g.card(box,SEA,22,2,Color("ffffff47"))
 g.pic("planner",g.margin+23,y+22,27)
 g.txt("初到小镇",g.margin+45,y+21,15,g.GOLD,0,66)
 g.txt(g.sim.quest()[1],g.margin+118,y+21,15,g.PAPER,0,91)
 g.hit(box,"first_day")

func open(g):
 if not available(g) or g.page not in ["","phone","screen/coast"]:return
 origin=g.page
 g.display(PAGE)

func back(g):g.display(origin)

func command(g,op):
 if not available(g):return
 if op=="back":
  back(g)
  return
 if op not in ["job","bakery","market","home","inn"]:return
 if origin=="screen/coast":g.venues.coast.close(g)
 var place=g.Life.KEY.find(op) if op!="job" else g.Life.KEY.find(g.sim.careers.jobs[g.sim.careers.current()].place)
 g.navigate(place)

func draw(g):
 if origin=="screen/coast":
  g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var hired=g.sim.careers.hired(g.sim.careers.current())
 var job=g.sim.careers.jobs[g.sim.careers.current()]
 var working=g.s.shift>0
 var picked=Path.bought_food(g.s)
 var housed=g.sim.housed()
 var w=564
 g.origin=Vector2(g.view.x-g.margin-w,(g.view.y-430)*.5).round()
 g.card(g.rect(0,0,w,430),g.CREAM,25,6,g.PAPER,2)
 g.txt("初到枫叶湾",26,36,26)
 g.txt("DAY  1     /     $"+str(g.s.cash),218,38,16,g.TEAL)
 g.close_btn(w-60,15)
 g.txt("今天想去哪儿？随时可以换个计划。",26,76,16,g.SLATE)
 var title="去"+g.Life.ZH[g.Life.KEY.find(job.place)]+"上一班" if hired else "找 Mia 聊聊咖啡师的工作"
 var info="工作结束，工资已经到账。" if working else ("也可以在手机的职业中心换份工作。" if hired else "进店后选「参加英语面试」。")
 row(g,106,"briefcase","上过班了" if working else title,info,working)
 g.button(402,127,123,48,job.title if hired else "咖啡馆",C+"job",g.MINT,"",16)
 row(g,206,"grocery","已买好食物" if picked else "用英语买点吃的","选「用英语购物」，发出订单后再确认。",picked)
 g.button(354,228,81,48,"面包房",C+"bakery",g.MINT,"",16)
 g.button(444,228,81,48,"超市",C+"market",g.MINT,"",16)
 row(g,306,"moon","回公寓休息" if housed else "找个落脚的地方","回家选「回家睡觉」，写下第一篇日记。" if housed else "旅舍前三晚免费，也可以去公寓谈房租。",false)
 g.button(354,328,81,48,"公寓",C+"home",g.GOLD if housed else g.MINT,"",16)
 g.button(444,328,81,48,"旅舍",C+"inn",g.MINT if housed else g.GOLD,"",16)

func row(g,y,icon,title,info,done):
 g.card(g.rect(17,y,530,91),g.PAPER,17,1)
 g.pic(icon,50,y+45,40)
 g.txt(("✓  " if done else "")+title,82,y+28,19,g.TEAL if done else g.INK,0,260)
 g.txt(info,82,y+60,15,g.SLATE,0,263)

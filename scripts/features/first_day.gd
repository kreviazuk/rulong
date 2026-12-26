extends RefCounted

const Path=preload("res://scripts/features/life_path.gd")
const PAGE="screen/first_day"
const C=PAGE+"/"
var origin=""

func register(v):
 v.first_day=self
 v.add_screen("first_day",draw,back,command)
 v.add_app("first_day","New in Town","planner",open,available)
 for shop in ["market","bakery"]:
  v.add_action(shop,"first_order","Shop in English",order,available,true)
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
 if not lesson.chat.coached():lesson.chat.menu(g,false)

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
 g.txt("New in the Bay",26,36,26)
 g.txt("DAY  1     /     $"+str(g.s.cash),218,38,16,g.TEAL)
 g.close_btn(w-60,15)
 g.txt("Where to today? Change your plans anytime.",26,76,16,g.SLATE)
 var title="Go to "+g.Life.ZH[g.Life.KEY.find(job.place)]+" for a shift" if hired else "Ask Mia about café work"
 var info="Shift done. You've been paid." if working else ("Change jobs in Careers on your phone." if hired else "Choose Apply for job for an interview.")
 row(g,106,"briefcase","Shift done" if working else title,info,working)
 g.button(402,127,123,48,job.title if hired else "Café",C+"job",g.MINT,"",16)
 row(g,206,"grocery","Food bought" if picked else "Buy something to eat","Choose Shop in English. Order, then confirm.",picked)
 g.button(354,228,81,48,"Bakery",C+"bakery",g.MINT,"",16)
 g.button(444,228,81,48,"Market",C+"market",g.MINT,"",16)
 row(g,306,"moon","Rest at home" if housed else "Find a place to stay","Sleep at home to start your journal." if housed else "Three free nights at the inn, or rent a home.",false)
 g.button(354,328,81,48,"Home",C+"home",g.GOLD if housed else g.MINT,"",16)
 g.button(444,328,81,48,"Inn",C+"inn",g.MINT if housed else g.GOLD,"",16)

func row(g,y,icon,title,info,done):
 g.card(g.rect(17,y,530,91),g.PAPER,17,1)
 g.pic(icon,50,y+45,40)
 g.txt(("✓  " if done else "")+title,82,y+28,19,g.TEAL if done else g.INK,0,260)
 g.txt(info,82,y+60,15,g.SLATE,0,263)

extends RefCounted
# Test-only example. Opening a shift in the cafe unlocks an invitation in the phone.
const NAME="sample.shift"

func register(venues):
 venues.add_action("cafe",NAME,"询问排班",apply,can_apply)
 venues.add_greeting("cafe",NAME,greeting)
 venues.add_object("cafe",NAME,"Schedule","排班表",Vector3(-4,1.3,1.76),inspect)
 venues.add_app(NAME,"我的排班","book",show_shift)
 venues.add_screen(NAME,draw_shift,close,command)
 venues.occurred.connect(observe)

func can_apply(game):
 return not game.sim.extension_state(NAME).get("requested",false)
func apply(game):
 game.sim.extension_state(NAME)["requested"]=true
 game.sim.save()
 game.notice("Mia 已收到申请")
func greeting(game):
 if not can_apply(game):return ["Check the schedule by the window.","看看窗边的排班表。"]
 return []
func inspect(game):
 if can_apply(game):
  game.notice("先找 Mia 询问排班")
  return
 game.sim.extension_state(NAME)["read"]=true
 game.sim.save()
 game.respond_line("You're on the morning shift!")
func observe(game,place,event,details):
 if place=="cafe" and event=="task_completed" and details.first:
  game.sim.extension_state(NAME)["last_task"]=details.id
  game.sim.save()
func show_shift(game):game.display("screen/"+NAME)
func close(game):game.display("phone")
func draw_shift(game):
 game.panel(650,320,"我的排班","book")
 var text="Morning shift" if game.sim.extension_state(NAME).get("read",false) else "Ask Mia at the café."
 game.txt(text,325,135,23,game.INK,1)
 game.button(26,218,598,58,"前往咖啡馆","screen/"+NAME+"/visit",game.GOLD)
func command(game,op):
 if op=="visit":game.navigate(game.Life.KEY.find("cafe"))

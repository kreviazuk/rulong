extends "res://tools/lights_family_test.gd"

const Movies=preload("res://scripts/features/lights/cinema.gd")
const Cases=preload("res://scripts/features/lights/cases.gd")

class Screen extends NullCanvas:
 func draw_texture_rect_region(_tex,_r,_src):pass

func show_page(key):
 h.open(sim,key,Movies if key=="cinema" else Cases)
 h.game.draw(h)

func choose(op,arg=null):
 for b in h.game.hot:
  check(Rect2(0,0,1000,450).encloses(b[0]),"visible "+b[1])
  if b[1]!=op or b[2]!=arg:continue
  var p=b[0].get_center()
  tap(p.x,p.y)
  return true
 return check(false,"missing control "+str([op,arg]))

func restore(key):
 var copy=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(copy),"save "+key)
 sim.s=copy
 show_page(key)

func movie():
 show_page("cinema")
 choose("film",0)
 choose("seat",5)
 choose("guest",1)
 check(h.game.seat==-1,"pair cannot span rows")
 choose("seat",5)
 check(h.game.seat==-1,"reject final column")
 choose("seat",0)
 var cash=sim.s.cash
 sim.s.cash=0
 choose("pay")
 check(h.data.active.is_empty(),"reject overdraw")
 sim.s.cash=cash
 sim.s.time=1400
 choose("pay")
 check(h.data.active.is_empty() and sim.s.cash==cash,"late show refused")
 sim.s.time=480
 for i in 15:
  if i:day()
  if i:
   show_page("cinema")
   choose("film",i%3)
   if i%2:choose("guest",-1)
   choose("seat",8)
  if i%2:choose("corn")
  var who=h.game.guest
  var before=sim.s.cash
  var price=h.game.cost()
  var now=sim.s.time
  choose("pay")
  check(sim.s.cash==before-price and sim.s.time==now+75,"charge once")
  restore("cinema")
  check(h.game.guest==who and h.game.film==i%3,"resume same party")
  choose("next")
  choose("end",i%2)
  check(h.data.book[0].end==i%2 and h.data.active.is_empty(),"remember ending")
  restore("cinema")
  var saved=sim.s.duplicate(true)
  choose("album")
  choose("review",0)
  choose("next")
  choose("leave")
  check(h.game.mode=="album" and sim.s==saved,"replay never pays twice")
 check(h.data.book.size()==12,"bounded album")
 var d=h.data.duplicate(true)
 d.book[1].day=d.book[0].day
 check(not Movies.valid(d,sim.s),"duplicate receipt")
 for v in [-1,16,21,2.5,null]:
  d=h.data.duplicate(true)
  d.book[0].guest=v
  check(not Movies.valid(d,sim.s),"reject invalid guest")

func detective(i,choice):
 show_page("cases")
 choose("case",i)
 var t=sim.s.time
 choose("tab",3)
 check(h.game.tab==0,"no guessing before finding clues")
 for k in 3:
  choose("clue",k)
  choose("clue",k)
 restore("cases")
 choose("case",i)
 check(h.game.tab==1,"resume at witnesses")
 for k in [4,3]:choose("ask",k)
 h.game.act(h,"ask",3)
 check(sim.s.time==t+25,"five unique clues")
 choose("tab",2)
 var f=Cases.FILES[i]
 choose("event",f.order.back())
 check(h.game.order.is_empty(),"wrong order offers a retry")
 for k in f.order:choose("event",k)
 restore("cases")
 choose("case",i)
 var row=h.data[str(i)]
 choose("answer",(f.solution+1)%3)
 check(not row.solved,"wrong answer")
 choose("answer",f.solution)
 choose("decide",choice)
 check(sim.s.time==t+40 and row.ending==choice+1 and not row.read,"two outcomes")
 var bad=h.data.duplicate(true)
 bad[str(i)].read=true
 check(not Cases.valid(bad,sim.s),"no early letter")
 day()
 restore("cases")
 choose("case",i)
 choose("letter")
 var bond=sim.greet(f.who[0])
 restore("cases")
 choose("case",i)
 h.game.act(h,"letter",null)
 check(h.data[str(i)].read and sim.greet(f.who[0])==bond,"letter remembered")
 for k in ["bits","read","ending","sorted","day"]:
  bad=h.data.duplicate(true)
  bad[str(i)][k]=null
  check(not Cases.valid(bad,sim.s),"damaged case "+k)

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 h.ui=Screen.new()
 for j in 2:
  sim=Life.new(false)
  check(sim.choose_start("solo"),"single life")
  sim.s.cash=3000
  if j==0:movie()
  for i in 2:detective(i,j)
  persist()
 print("Cinema and Case Files: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

extends RefCounted
# Shared hit testing for the three field trip screens. Consume each frame's
# controls once so two fingers cannot pay the same bill twice.
const Daily=preload("res://scripts/features/daily_book.gd")
const Num=Daily.Learning
const N=preload("res://scripts/features/neighborhood_book.gd")
const INK="193c4d"
const MILK="fff7e5"
const GOLD="ffcb68"
const TEAL="247574"
const MINT="bde7d9"
const CORAL="ffab8c"
const PAPER="f6e8ce"
var hot=[]

func button(h,x,y,w,height,label,op,value=null,c=GOLD,sz=18):
 h.btn(x,y,w,height,label,c,MILK if c==TEAL else INK,sz)
 hot.append([Rect2(x,y,w,height),op,value])

func input(h,kind,p):
 if kind!="down":return
 for btn in hot:
  if btn[0].has_point(p):
   hot=[]
   act(h,btn[1],btn[2])
   return

func act(_h,_op,_value):pass
func tick(_h,_dt):pass

func ready(h,minutes,cost=0):
 if not h.sim.is_solo() or h.sim.source=="blocked":
  h.toast("Please restore your save first")
 elif not h.sim.Lights.Walk.route(h.s).is_empty():
  h.toast("Finish your walk first")
 elif h.s.time+minutes>1439:
  h.toast("Not enough time tonight")
 elif h.s.cash<cost:
  h.toast("You need $%d more"%(cost-h.s.cash))
 else:return true
 return false

static func wave(h,x,y,w,t):
 for i in 4:
  var a=x+w*i/4.
  var b=a+w/4.
  h.line(a,y+sin(i*1.5+t)*2,b,y+sin((i+1)*1.5+t)*2,"fff8d699",2)

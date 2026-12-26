extends RefCounted

const Book=preload("res://scripts/features/cafe_path_book.gd")
const Lab=preload("res://scripts/features/cafe_lab.gd")
const Lead=preload("res://scripts/features/cafe_lead.gd")
const UI=preload("res://scripts/features/cafe_path_ui.gd")
const Board=preload("res://scripts/features/cafe_special_board.gd")
const PAGE="screen/cafe_paths"
const CMD=PAGE+"/"
var origin=""
var mode=""
var path=""
var index=0
var step=0
var task
var issues=[]
var choices=[]
var cn=false
var warning=""
var answered=false
var receipt={}
var board

func register(v):
 v.cafe_paths=self
 v.add_screen("cafe_paths",draw,close,command)

func open(g):
 if g.page==PAGE or not Book.unlocked(g.sim):return
 if g.room!=0 and g.page!="screen/jobs":return
 origin=g.page
 cn=g.s.cn
 _hub(g)

func _hub(g):
 mode="hub"
 path=Book.read(g.s).get("active","")
 task=null
 receipt={}
 warning=""
 g.display(PAGE)

func close(g):
 if mode=="special":
  mode=board.origin
  board=null
  g.display(PAGE)
  return
 if mode in ["work","album"]:
  _hub(g)
  return
 mode=""
 task=null
 g.display(origin)

func _start(g):
 if path=="" or Book.read(g.s).get("active")!=path:return
 if g.room!=0:
  if origin=="screen/jobs":
   close(g)
   g.activate("screen/jobs/go_paths")
  return
 var reason=g.sim.careers.blocked()
 if reason!="":
  warning=reason
  return
 index=Book.next_index(g.s,path)
 task=Lab.new(index) if path=="lab" else Lead.new(index)
 choices=[0,1,2]
 choices.shuffle()
 issues=[false,false,false]
 mode="work"
 answered=false
 _begin(g,0)

func _begin(g,n):
 step=n
 warning=""
 g.display(PAGE)
 g.say_english(prompt())

func prompt():
 if step==1:
  var line=Book.lesson(path,index)
  return line.answers[0][0] if answered else line.ask
 return task.prompt(step)[0]

func _finish(g):
 mode="paid"
 task=null
 var hook=Book.finish.bind(path,index,issues)
 receipt=g.settle_shift("barista",issues.count(false),3,hook)
 if receipt.is_empty():
  _hub(g)
  warning="Couldn't finish the shift. Check the requirements."
  return
 if receipt.coaching.fresh:g.venues.estate.sync(g)
 g.display(PAGE)

func _work(g,op):
 if g.room!=0 or Book.read(g.s).get("active")!=path:return
 if op=="cn":cn=not cn
 elif op=="listen":g.say_english(prompt())
 elif step==1:
  if op=="next" and answered:_begin(g,2)
  elif not answered and op in ["reply:0","reply:1","reply:2"]:
   if choices[int(op.right(1))]!=0:
    issues[1]=true
    warning=Book.lesson(path,index).tip
    return
   answered=true
   warning=""
   g.display(PAGE)
   g.say_english(prompt())
 elif op.begins_with("task:"):
  var result=task.command(self,op.trim_prefix("task:"))
  if result<0:issues[step]=true
  elif result>0:
   if step==0:_begin(g,1)
   else:_finish(g)

func command(g,op):
 if g.page!=PAGE or not Book.unlocked(g.sim):return
 if op=="special" and mode in ["hub","paid","album"] and Board.Special.unlocked(g.s,0):
  board=Board.new(g.s,mode,index if path=="lab" and mode!="hub" else -1)
  mode="special"
  g.display(PAGE)
  return
 match mode:
  "special":board.command(g,self,op)
  "hub":
   if op in ["choose:lab","choose:lead"]:
    var key=op.trim_prefix("choose:")
    if Book.choose(g.sim,key):_hub(g)
   elif op=="start":_start(g)
   elif op=="album":
    var r=Book.read(g.s)
    if r.is_empty() or r.last.is_empty():return
    mode="album"
    path=r.last.path
    index=int(r.last.index)
    g.display(PAGE)
  "album":
   if op=="listen":g.say_english(Book.lesson(path,index).answers[0][0])
   elif op.begins_with("view:"):
    var data=op.split(":")
    if data.size()!=3 or not Book.TITLES.has(data[1]) or data[2] not in ["0","1","2","3"]:return
    var i=int(data[2])
    if i>=Book.read(g.s)[data[1]].shifts:return
    path=data[1]
    index=i
    g.display(PAGE)
  "work":_work(g,op)
  "paid":
   if op=="done":close(g)
   elif op=="hub":_hub(g)
   elif op=="listen":g.say_english(Book.lesson(path,index).answers[0][0])

func draw(g):
 match mode:
  "special":board.draw(g,self)
  "hub":UI.hub(g,self)
  "paid":UI.paid(g,self)
  "album":UI.album(g,self)
  "work":
   g.panel(926,466,Book.TITLES[path],"cup" if path=="lab" else "briefcase")
   g.txt("Step %d / 3    ·    First try %d"%[step+1,step-issues.slice(0,step).count(true)],238,34,17,g.TEAL,0,327)
   g.button(573,12,131,45,"Hide hints" if cn else "Hints",CMD+"cn",g.MINT,"",16)
   g.button(718,12,125,45,"Listen" if step==1 and answered else "Replay",CMD+"listen",g.GOLD,"sound",17)
   if step==1:UI.dialogue(g,self)
   else:task.draw(g,self)

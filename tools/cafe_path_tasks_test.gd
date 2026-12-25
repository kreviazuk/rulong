extends SceneTree

# --headless --audio-driver Dummy -s tools/cafe_path_tasks_test.gd -- --smoke
# Use only the public task commands. No screen, audio or player slot is needed.
const Lab=preload("res://scripts/features/cafe_lab.gd")
const Lead=preload("res://scripts/features/cafe_lead.gd")
const Book=preload("res://scripts/features/cafe_path_book.gd")
const Life=preload("res://scripts/life.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const RECIPES=[
 [0,"Maple",1,1],[6,"Orange",2,0],[5,"Peach",3,2],[2,"Mint",1,0]
]
const NAMES=["Sam","Lena","Dev","Ava"]
const ORDERS=[[0,7],[5,8],[6,9],[1,11]]
const TRAYS=[[2,7],[5,10],[0,9],[1,9]]
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL cafe path tasks ",label)
 return ok

func attempt(task,f,actions,submit,correct,label):
 for op in actions:
  check(task.command(f,op)==0 and f.warning=="",label+" select "+op)
 var outcome=task.command(f,submit)
 check(outcome==(1 if correct else -1),label+" "+str(actions)+" "+submit)
 if outcome<0:check(not f.warning.is_empty(),label+" explain mistake")
 return 1 if outcome==1 else 0

func drinks(i):
 var recipe=RECIPES[i]
 var task=Lab.new(i)
 var f={"step":0,"warning":""}
 var label=Lab.TITLES[i]
 check(Lab.BASES[i]==recipe[0] and Lab.FLAVORS[i][0]==recipe[1],label+" ingredients")
 check(Lab.PUMPS[i]==recipe[2] and Lab.CUBES[i]==recipe[3],label+" recipe card")
 for op in ["base:-1","base:4","flavor:00","flavor:4","pump:1","finish","mix"]:
  check(task.command(f,op)==0 and task.base==-1 and task.flavor==-1,label+" ignored or incomplete "+op)
 for kind in ["base","flavor"]:
  var half=Lab.new(i)
  check(half.command(f,kind+":"+str(i))==0 and half.command(f,"mix")==0,label+" missing ingredient")
 var passed=0
 for base in 4:
  for syrup in 4:
   passed+=attempt(task,f,["base:"+str(base),"flavor:"+str(syrup)],"mix",base==i and syrup==i,label)
 check(passed==1,label+" unique initial mix")
 attempt(task,f,["base:"+str((i+1)%4)],"mix",false,label)
 attempt(task,f,["base:"+str(i),"flavor:"+str(i)],"mix",true,label)
 f.step=2
 var initial=[task.pumps,task.ice]
 for op in ["pump:0","pump:4","ice:-1","ice:3","ice:10","base:0","mix"]:
  check(task.command(f,op)==0 and [task.pumps,task.ice]==initial,label+" ignored "+op)
 var lesson=Book.lesson("lab",i)
 check(task.prompt(2)==[lesson.ask,lesson.cn],label+" recipe matches spoken revision")
 passed=0
 for pumps in [1,2,3]:
  for ice in 3:
   passed+=attempt(task,f,["pump:"+str(pumps),"ice:"+str(ice)],"finish",pumps==recipe[2] and ice==recipe[3],label)
 check(passed==1,label+" unique revised mix")
 attempt(task,f,["pump:"+str(recipe[2]%3+1)],"finish",false,label)
 attempt(task,f,["pump:"+str(recipe[2]),"ice:"+str(recipe[3])],"finish",true,label)

func counter(i,repeat_index):
 var task=Lead.new(i)
 var label="%s shuffle %d"%[NAMES[i],repeat_index]
 var f={"step":0,"warning":""}
 check(task.order.name==NAMES[i] and task.order.items==ORDERS[i] and task.tray==TRAYS[i],label+" priority ticket and mistake")
 if not check(task.queue.size()==3 and task.goods.size()==6,label+" options"):return
 for op in ["order:3","order:00","order:-1","swap:2","serve","prioritize"]:
  check(task.command(f,op)==0 and task.selected==-1,label+" ignored or incomplete "+op)
 var guests=[]
 var times=[]
 for row in task.queue:
  var guest=NAMES.find(row.name)
  check(guest>=0 and row.items==ORDERS[guest],label+" ticket "+row.name)
  check(row.name not in guests and row.minutes>0 and row.minutes not in times,label+" distinct names and times")
  guests.append(row.name)
  times.append(row.minutes)
 var first=times.find(times.min())
 check(guests[first]==NAMES[i],label+" earliest pickup")
 var passed=0
 for j in 3:
  passed+=attempt(task,f,["order:"+str(j)],"prioritize",j==first,label)
 check(passed==1,label+" unique priority")
 attempt(task,f,["order:"+str((first+1)%3)],"prioritize",false,label)
 attempt(task,f,["order:"+str(first)],"prioritize",true,label)
 f.step=2
 for op in ["swap:6","swap:00","swap:-1","order:0","prioritize","serve"]:
  check(task.command(f,op)==0 and task.swap_index==-1 and task.tray==TRAYS[i],label+" ignored or incomplete "+op)
 passed=0
 var right=-1
 for j in 6:
  var id=task.goods[j]
  var slot=j/3
  check(id in (range(7) if slot==0 else range(7,12)),label+" item type")
  check(id!=TRAYS[i][slot] and task.goods.count(id)==1,label+" distinct replacement")
  var expected=TRAYS[i].duplicate()
  expected[slot]=id
  var correct=expected==ORDERS[i]
  if correct:right=j
  passed+=attempt(task,f,["swap:"+str(j)],"serve",correct,label)
  check(task.tray==expected,label+" swap changes one item only")
 if not check(passed==1 and right>=0,label+" unique repair"):return
 check(task.command(f,"reset")==0 and task.tray==TRAYS[i] and task.command(f,"serve")==0,label+" reset")
 attempt(task,f,["swap:"+str((right+1)%6)],"serve",false,label)
 attempt(task,f,["swap:"+str(right)],"serve",true,label)
 check(task.tray==ORDERS[i] and task.order.tray==TRAYS[i],label+" corrected without changing original")

func line(value,max_length):
 return value is String and not value.strip_edges().is_empty() and value.length()<=max_length

func lessons():
 var sim=Life.new(false)
 sim.choose_start("solo")
 var initial=Learning.count_all(sim.s)
 var expressions={}
 for path in ["lab","lead"]:
  if not check(Book.Lines.CASES[path].size()==4,path+" four lessons"):continue
  for i in 4:
   var label="%s %d"%[path,i]
   var q=Book.lesson(path,i)
   check(line(q.get("ask"),72) and line(q.get("cn"),32) and line(q.get("tip"),36),label+" bilingual prompt and tip")
   if not check(q.get("answers") is Array and q.answers.size()==3,label+" three choices"):continue
   var english=[]
   var chinese=[]
   for pair in q.answers:
    if not check(pair is Array and pair.size()==2 and line(pair[0],72) and line(pair[1],32),label+" bilingual answer"):continue
    var key=Learning.canonical(pair[0])
    check(not key.is_empty() and key not in english and pair[1] not in chinese,label+" distinct choices")
    english.append(key)
    chinese.append(pair[1])
   if english.size()!=3:continue
   check(not expressions.has(english[0]),label+" distinct correct phrase")
   expressions[english[0]]=true
   var id="cafe-path-%s-%d"%[path,i]
   var answer=q.answers[0]
   check(Learning.lock_in(sim,id,answer[0],answer[1]),label+" learned")
   check(not Learning.lock_in(sim,id,answer[0],answer[1]),label+" cannot earn twice")
 check(expressions.size()==8 and Learning.count_all(sim.s)==initial+8,"eight distinct expressions")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(246810)
 if check(Lab.TITLES.size()==4 and Lead.TITLES.size()==4,"four scenarios per path"):
  lessons()
  for i in 4:
   drinks(i)
   for j in 20:counter(i,j)
 print("Cafe path tasks: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

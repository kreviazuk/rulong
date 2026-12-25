extends SceneTree

# --headless --audio-driver Dummy -s tools/developer_rules_test.gd -- --smoke
# Exercise the real editor without entering a game, starting a shift or saving.
const Worker=preload("res://scripts/features/developer.gd")
const Lines=preload("res://scripts/features/developer_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
# Original cutoff, revised cutoff, neighbouring increment, comparison.
const RULES=[
 [30,35,0.01,">="],[12,14,1,"<"],[5,8,1,"<="],[7,5,1,">"],
 [8,10,1,"<="],[10,8,1,"<"],[100,120,1,">="],[20,23,0.5,">"]
]
# Independent of the editor's comparison function. Columns mean below, at, above.
const EXPECTED={
 ">=":[false,true,true],"<":[true,false,false],
 "<=":[true,true,false],">":[false,false,true]
}

class FakeGame:
 func display(_page):pass

var checks=0
var failures=0
var game=FakeGame.new()
var worker=Worker.new()
var learned={}

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL developer rules ",label)
 return ok

func boundary(rule,revised,label):
 var cutoff=rule[1 if revised else 0]
 var op=rule[3]
 var delta=rule[2]
 worker.editor(game)
 if not check(worker.choices.size()==3 and worker.SIGNS.size()==4,label+" editor options"):return
 if revised:check(worker.choices[worker.limit]==rule[0],label+" editor starts with old cutoff")
 worker.op=worker.SIGNS.find(op)
 worker.limit=worker.choices.find(cutoff)
 if not check(worker.op>=0 and worker.limit>=0,label+" correct rule available"):return
 worker.run_tests()
 check(worker.tried and worker.passed,label+" correct rule passes")
 check(worker.rows.size()>=3,label+" at least three tests")
 for n in range(1,worker.rows.size()):
  check(worker.rows[n-1]<worker.rows[n],label+" sorted unique tests")
 if revised:
  check(worker.rows.any(func(n):return is_equal_approx(n,rule[0])),label+" previous cutoff retained")
 for side in [-1,0,1]:
  var x=cutoff+side*delta
  check(worker.rows.any(func(n):return is_equal_approx(n,x)),label+" test row "+str(x))
 # Also evaluate the previous cutoff against the new rule and vice versa.
 for center in [rule[0],rule[1]]:
  for side in [-1,0,1]:
   var x=center+side*delta
   var want=EXPECTED[op][0 if x<cutoff else (1 if x==cutoff else 2)]
   check(worker.expected(x)==want and worker.actual(x)==want,label+" independent result at "+str(x))
 if not revised:return
 var passed=0
 for sign_index in 4:
  for choice in 3:
   worker.op=sign_index
   worker.limit=choice
   worker.run_tests()
   var sign_name=worker.SIGNS[sign_index]
   var value=worker.choices[choice]
   var correct=sign_name==op and value==cutoff
   check(worker.passed==correct,label+" alternative "+sign_name+str(value))
   if worker.passed:passed+=1
 check(passed==1,label+" exactly one passing combination")

func text_ok(value,maximum):
 return value is String and not value.strip_edges().is_empty() and value.length()<=maximum and not value.contains("\n")

func question(i,step):
 var q=Lines.question(i,step)
 var label="#%d %s "%[101+i,step]
 if not check(q is Dictionary,label+"question"):return
 check(text_ok(q.get("ask"),72),label+"English prompt")
 check(text_ok(q.get("cn"),32),label+"Chinese prompt")
 check(text_ok(q.get("tip"),36),label+"teaching tip")
 if not check(q.get("answers") is Array and q.answers.size()==3,label+"three answers"):return
 var english={}
 var chinese={}
 for j in 3:
  var pair=q.answers[j]
  if not check(pair is Array and pair.size()==2,label+"bilingual answer "+str(j)):continue
  if not check(text_ok(pair[0],72) and text_ok(pair[1],32),label+"answer length "+str(j)):continue
  var key=Learning.canonical(pair[0])
  check(not key.is_empty() and not english.has(key),label+"distinct English option "+str(j))
  check(not chinese.has(pair[1]),label+"distinct Chinese option "+str(j))
  english[key]=true
  chinese[pair[1]]=true
  if j==0:
   check(not learned.has(key),label+"unique learning credit")
   learned[key]=true

func catalog():
 if not check(worker.tickets.size()==8 and Lines.CHANGES.size()==8,"eight tickets and revisions"):return
 var before=worker.tickets.duplicate(true)
 for i in RULES.size():
  var rule=RULES[i]
  var label="#%d "%[101+i]
  var original=Lines.original(i).duplicate(true)
  var revised=Lines.revised(i)
  check(original==before[i] and original.value==rule[0] and original.op==rule[3],label+"original condition")
  check(revised.value==rule[1] and revised.value!=original.value and revised.op==original.op,label+"revised condition")
  for rank in 4:
   worker.index=i
   worker.tier=rank
   var level=label+"rank %d "%rank
   worker.ticket=worker.tickets[i]
   boundary(rule,false,level+"original")
   worker.ticket=Lines.revised(i)
   boundary(rule,true,level+"revised")
  for step in ["change","review","report"]:question(i,step)
  check(worker.tickets==before and Lines.original(i)==original,label+"original data unchanged")
 check(learned.size()==24,"24 distinct correct responses")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 catalog()
 print("Developer rules: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

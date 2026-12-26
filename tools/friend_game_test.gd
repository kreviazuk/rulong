extends SceneTree

const FONT=preload("res://assets/maple.ttf")

# --headless --audio-driver Dummy -s tools/friend_game_test.gd -- --smoke
# Drive the public commands only. No game scene, save slot or speech service.
const Game=preload("res://scripts/features/friend_game.gd")
const Cases=preload("res://scripts/features/friend_cases.gd")
const EXPECTED=[
 [["Burger","Lemonade"],["Hot dog","Strawberry shake"],["Pizza","Cola"]],
 [["Daisies","Blue ribbon"],["Sunflowers","Gold ribbon"],["Tulips","Red ribbon"]],
 [["Lighthouse","Gold frame"],["Sailboat","Wooden frame"],["Snowy peaks","Black frame"]]
]
var checks=0
var failures=0
var phrases=[]

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL friend game ",label)
 return ok

func valid_line(pair):
 if not pair is Array or pair.size()!=2:return false
 for s in pair:
  if not s is String or s.strip_edges().is_empty() or s.contains("\n"):return false
 # The narrowest speech card has 310 px for its English keyword line.
 for word in pair[1].to_lower().split(" · "):
  if word.is_empty() or not pair[0].to_lower().contains(word):return false
 return pair[0].length()<=56 and FONT.get_string_size(pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=310

func prompts(kind,index,label):
 var item=Cases.get_case(kind,index)
 if not check(item.get("goal") is Array and item.goal.size()==2,label+" two choices"):return
 for key in ["ask","reply"]:
  if not check(valid_line(item.get(key)),label+" speech and hint "+key):continue
  var text=item[key][0].to_lower()
  check(text not in phrases and not text.contains("coffee"),label+" distinct "+key)
  phrases.append(text)
 for row in 2:
  var choices=Cases.OPTIONS[kind][row]
  if not check(item.goal[row] in [0,1,2] and choices.size()==3,label+" choices"):return
  var answer=choices[item.goal[row]][0]
  check(answer==EXPECTED[kind][index][row],label+" goal "+answer)
  for pair in choices:check(valid_line(pair) and choices.count(pair)==1,label+" label "+str(pair))

func incomplete(kind,index,label):
 var ops=["pick","pick:","pick:0","pick:1:","pick:-1:2","pick:2:1","pick:0:3","pick:1:-1",
          "pick:01:1","pick:0:01","pick:0:1:2","pick:bad:1","pick:0:oops","submit:1",""]
 var game=Game.new(kind,index)
 check(game.clean and game.warning=="",label+" start")
 for op in ops:
  check(not game.command(op) and game.clean and game.warning=="",label+" reject "+op)
 check(not game.command("submit") and game.clean and game.warning!="",label+" empty submission")
 for row in 2:
  game=Game.new(kind,index)
  check(not game.command("pick:%d:2"%row),label+" select one")
  check(not game.command("submit") and game.clean and game.warning!="",label+" one missing")
  check(not game.command("pick:%d:0"%row) and game.warning=="",label+" change before submitting")
  check(not game.command("submit") and game.clean,label+" still missing")

func combinations(kind,index,label):
 var options=Cases.OPTIONS[kind]
 var goal=Cases.get_case(kind,index).goal
 var matches=0
 for a in 3:
  for b in 3:
   var game=Game.new(kind,index)
   var note=label+" "+str([a,b])
   var good=[options[0][a][0],options[1][b][0]]==EXPECTED[kind][index]
   check(not game.command("pick:1:"+str(b)),note+" start with second row")
   check(not game.command("pick:0:"+str(a)) and game.clean,note+" tentative selection")
   var passed=game.command("submit")
   if passed:matches+=1
   check(passed==good and game.clean==good,note+" first attempt")
   if not good:
    check(game.warning!="" and not game.command("submit"),note+" retry warning")
    for row in 2:
     if [a,b][row]!=goal[row]:
      check(not game.command("pick:%d:%d"%[row,goal[row]]) and game.warning=="",note+" fix only the mistake")
    check(game.command("submit") and not game.clean,note+" keep result after retry")
   check(not game.command("submit") and not game.command("pick:0:0"),note+" ignore replay")
   check(not game.command("submit") and game.clean==good and game.warning=="",note+" completed once")
 check(matches==1,label+" unique solution")

func lily_exhibit():
 for index in 3:
  var previous={"previous":1,"index":index}
  var task=Cases.activity(20,2,1,previous)
  check(task.palette==index and task.goal==[[0,0],[1,2],[2,1]][index],"art follows the previous bouquet")
  check(valid_line(task.ask) and not Cases.activity(20,2,1,{}).has("palette"),"short prompt, regular museum visits unchanged")
  check(not Cases.activity(6,2,1,previous).has("palette"),"paintings belong to Lily")
  for a in 3:
   for b in 3:
    var game=Game.new(2,1,task)
    game.command("pick:0:"+str(a))
    game.command("pick:1:"+str(b))
    check(game.painted and game.command("submit")==([a,b]==task.goal),"painting and frame must both match")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 for kind in 3:
  for index in 3:
   var label="activity %d case %d"%[kind,index]
   prompts(kind,index,label)
   incomplete(kind,index,label)
   combinations(kind,index,label)
 check(phrases.size()==18,"nine requests and replies")
 lily_exhibit()
 for key in [[-1,0],[0,-1],[3,1],[2,3]]:
  check(Cases.get_case(key[0],key[1]).is_empty(),"invalid scenario")
  check(not Game.new(key[0],key[1]).command("submit"),"invalid game cannot finish")
 print("Friend game: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

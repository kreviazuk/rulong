extends RefCounted
# A ticket describes a broken boundary. Test the actual edited condition on both sides.
const PAGE="screen/shift.developer"
const CMD=PAGE+"/"
const Support=preload("res://scripts/features/developer_support.gd")
const Desk=preload("res://scripts/features/developer_ui.gd")
const SIGNS=["<","<=",">=",">"]
const BRIEF=[
 ["Could you look into this?","Check this?","I'll reproduce the issue first.","I'll mark it as fixed now.","I've already released a fix."],
 ["Can you check the exact cutoff?","Test the cutoff?","I'll test the limit and the values on either side.","I'll skip the edge cases.","I'll delete the test results."],
 ["How will you keep this from happening again?","Prevent a repeat?","I'll add a test for this case.","I'll hide the error message.","I'll keep the old rule."],
 ["Can you take this ticket before our next release?","Take this ticket before release?","Yes, I'll pick it up today.","No, I'm off all week.","I've already closed it."]]
var tickets=Support.Book.Lines.tickets
var ticket
var stage=""
var callback=Callable()
var answers=[]
var prompt=[]
var rows=[]
var choices=[]
var op=0
var limit=0
var score=0
var clean=true
var translated=false
var feedback=""
var passed=false
var tried=false
var tier=0
var index=0
var coach
var audio_only=false

func register(v):v.add_screen("shift.developer",draw,close,command)
func start(g,rank:int,on_finish:Callable,assessment=false):
 callback=on_finish
 tier=rank
 var n=int(g.sim.careers.record("developer").shifts)
 index=n%tickets.size()
 ticket=tickets[index]
 score=0
 tried=false
 passed=false
 audio_only=false
 translated=g.s.cn
 prompt=BRIEF[n%BRIEF.size()]
 coach=Support.new(index,assessment) if g.sim.is_solo() else null
 if coach!=null and assessment:
  stage="assessment"
  g.display(PAGE)
  return
 stage="brief"
 dialogue(g)
func close(g):
 if coach!=null and coach.checking_help:
  coach.command(g,self,"cancel")
  return
 callback=Callable()
 coach=null
 stage=""
 g.display("screen/jobs")
func dialogue(g):
 answers=[2,3,4]
 answers.shuffle()
 clean=true
 feedback=""
 g.display(PAGE)
func editor(g):
 stage="edit"
 op=SIGNS.find(ticket.op)^1
 choices=[]
 for i in [-1,0,1]:choices.append(int(ticket.value+i*ticket.step))
 choices.shuffle()
 # Start a revised ticket at the old cutoff so the requested change is visible.
 if ticket.has("previous"):limit=choices.find(int(ticket.previous))
 else:limit=choices.find(int(ticket.value)) if tier==0 else (choices.find(int(ticket.value))+1)%3
 rows=[]
 # Include the closest possible counterexamples, even for whole-dollar cutoffs.
 var delta=0.01 if ticket.unit=="$" else (0.5 if ticket.has("fractional") else 1)
 for i in ([-1,0,1] if tier<=1 else [-2,-1,0,1,2]):
  rows.append(ticket.value+i*delta)
 if ticket.has("previous") and not rows.any(func(x):return x==ticket.previous):
  rows.append(ticket.previous)
  rows.sort()
 tried=false
 passed=false
 feedback=""
 clean=true
 g.display(PAGE)

func eval_rule(x,sign_name,y):
 match sign_name:
  "<":return x<y
  "<=":return x<=y
  ">=":return x>=y
  _:return x>y
func run_tests():
 passed=true
 for x in rows:
  if actual(x)!=expected(x):passed=false
 tried=true
 if not passed:
  clean=false
  if coach!=null:coach.record("edit")
 feedback="Passed! Submit the fix." if passed else "Find the mismatched row and adjust the rule."
func expected(x):return eval_rule(x,ticket.op,ticket.value)
func actual(x):return eval_rule(x,SIGNS[op],choices[limit])

func toggle_audio(g,line):
 audio_only=not audio_only
 if audio_only:
  translated=false
  g.say_english(line)

func capture_input(g,e):
 if g.page!=PAGE or coach==null or stage not in Support.Book.ASSISTED:return false
 var key=e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_H,KEY_X]
 if key or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X):
  command(g,"ask" if coach.checking_help else "help")
  return true
 return false

func complete(g):
 stage=""
 var done=callback
 callback=Callable()
 if done.is_valid():done.call(g,score,3)
 coach=null

func command(g,cmd):
 if g.page!=PAGE or stage=="":return
 if stage=="assessment":
  if cmd=="start":
   stage="brief"
   dialogue(g)
  return
 if coach!=null and (coach.checking_help or stage in ["change","review","report"] or cmd=="help"):
  coach.command(g,self,cmd)
  return
 var bits=cmd.split(":")
 var n=int(bits[1]) if bits.size()==2 and bits[1].is_valid_int() else -1
 match bits[0]:
  "cn":translated=not translated
  "listen":
   if stage=="edit":g.speak(ticket.en)
   elif stage=="read":g.speak(prompt[2])
   else:g.speak((ticket.bug+" " if stage=="brief" else "")+prompt[0])
  "answer":
   if stage not in ["brief","report"] or n not in range(3):return
   if answers[n]!=2:
    clean=false
    if coach!=null:coach.record("brief")
    feedback="Check the ticket and try again."
    return
   if clean:score+=1
   stage="read"
   g.display(PAGE)
  "next":
   if stage!="read":return
   if coach!=null:coach.open(g,self,"change")
   elif not tried:editor(g)
   else:complete(g)
  "op","limit":
   if stage!="edit" or passed:return
   if bits[0]=="op" and n in range(4):op=n
   if bits[0]=="limit" and n in range(3):limit=n
   feedback=""
   tried=false
  "run":
   if stage!="edit":return
   if not passed:run_tests()
   else:
    if clean:score+=1
    if coach!=null:
     coach.open(g,self,"review")
     return
    stage="report"
    prompt=["What changed in this update?","What's changed?",ticket.done,ticket.wrong,"I haven't made any changes yet."]
    dialogue(g)
func draw(g):
 if stage=="assessment":
  Desk.brief(g,self)
  return
 if coach!=null and (coach.checking_help or stage in ["change","review","report"]):
  coach.draw(g,self)
  return
 var heading="Dev team   /   #"+str(101+index)+"   "+ticket.title
 if coach!=null:
  heading=("#%d   "%(101+index))+ticket.title
  heading+=("   3/5" if stage=="edit" else "   1/5")
 g.panel(846,462,heading,"terminal")
 g.button(590,12,108,46,"Hints "+("on" if translated else "off"),CMD+"cn",g.PAPER,"",16)
 g.button(712,12,54,46,"",CMD+"listen",g.MINT,"sound")
 if stage=="edit":
  draw_editor(g)
  return
 g.card(g.rect(20,73,806,156),g.NAVY,17,2)
 var lead=g.Life.PEOPLE[g.Life.KEY.find(g.sim.careers.jobs.developer.place)+1]
 g.txt(("TEAM CHAT" if not tried else "RELEASE")+"     /     "+lead,41,96,15,g.GOLD)
 g.txt(ticket.en if tried else ticket.bug,41,132,23,g.WHITE,0,755)
 g.txt(prompt[0],41,168,21,g.MINT,0,754)
 if translated:g.txt((ticket.cn if tried else ticket.issue)+"  "+prompt[1],41,205,16,g.CREAM,0,750)
 if stage=="read":
  g.txt(prompt[2],423,279,23,g.TEAL,1,789)
  g.txt("Tap the speaker to practice",423,324,16,g.SLATE,1)
  var action="Rosa's update" if coach!=null else ("View pay" if tried else "Open ticket and fix the rule")
  g.button(22,369,802,65,action,CMD+"next",g.GOLD)
 else:
  for i in 3:g.button(21,241+i*61,804,53,prompt[answers[i]],CMD+"answer:"+str(i),g.PAPER,"",19)
  g.txt(feedback if feedback!="" else "Reply to "+lead+"…",423,436,16,g.CORAL if feedback!="" else g.TEAL,1)
func draw_editor(g):
 if coach!=null:coach.editor_header(g,self)
 g.card(g.rect(20,71,806,74),g.NAVY,14,0)
 g.txt(ticket.en,41,94 if translated else 108,21,g.WHITE,0,766)
 if translated:g.txt(ticket.cn,42,126,16,g.MINT)
 g.card(g.rect(21,159,389,214),g.PAPER,17,1)
 g.txt(ticket.metric+"  "+SIGNS[op]+"  "+ticket.unit+str(choices[limit]),42,188,24,g.TEAL,0,337)
 g.txt("If true    "+ticket.out,42,220,16,g.SLATE,0,338)
 for i in 4:g.button(36+i*91,246,83,49,SIGNS[i],CMD+"op:"+str(i),g.GOLD if op==i else g.PALE,"",21)
 for i in 3:g.button(36+i*121,307,113,48,ticket.unit+str(choices[i]),CMD+"limit:"+str(i),g.MINT if limit==i else g.PALE)
 g.card(g.rect(424,159,401,214),g.PAPER,17,1)
 for i in 3:g.txt([ticket.metric,"Target","Result"][i],497+129*i,184,16,g.SLATE,1,114)
 for j in rows.size():
  var x=rows[j]
  var y=201+(152.0/rows.size())*(j+.5)
  var good=expected(x)==actual(x)
  var number="%.2f"%x if ticket.unit=="$" else (str(x) if x!=int(x) else str(int(x)))
  g.txt(ticket.unit+number,497,y,18,g.INK,1)
  g.txt("YES" if expected(x) else "NO",626,y,16,g.TEAL,1)
  g.txt(("YES" if actual(x) else "NO") if tried else "—",755,y,17,g.TEAL if good or not tried else g.CORAL,1)
 var message=feedback if feedback!="" else "Change the operator or value to match every row."
 if coach!=null and coach.help[1] and not passed:
  message="Rosa    Try "+ticket.metric+" "+ticket.op+" "+ticket.unit+str(int(ticket.value))+", then test."
 g.txt(message,26,412,16,g.TEAL if passed or feedback=="" else g.CORAL,0,513)
 var action="Send for review" if coach!=null else "Submit & reply"
 g.button(564,386,260,54,action if passed else "Run tests",CMD+"run",g.TEAL if passed else g.GOLD)

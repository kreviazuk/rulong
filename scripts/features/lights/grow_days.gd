extends RefCounted

# The daily scene and the regular 30-minute lesson have separate caps.
# Records contain only numeric values; all captions stay in the game.
const Num=preload("res://scripts/features/learning_book.gd")
const Art=preload("res://scripts/features/lights/family_art.gd")
const LABEL=["Baby care","First steps","Color blocks","After-school quiz","Classmate's letter","Teen wishes","College life","Home from work"]
const TASKS=[
 [["Pick a cloth book","Turn a page","Point to duck"],["Lay a mat","Play on side","Roll over"],["Hold rattle","Shake gently","Listen"]],
 [["Dip in paint","Handprint","Clean up"],["Hold hands","Small step","Hug"],["Big block","Medium block","Add roof"]],
 [["Wear apron","Draw clouds","Rinse brush"],["Line up","Pass the arch","Get sticker"],["Find blocks","Build bridge","Drive across"]],
 [["Paint sky","Paint sea","Add a sail"],["Take baton","Run the bend","Pass baton"],["Fold in half","Fold wings","Test flight"]],
 [["Set layout","Add title","Illustrate"],["Warm up","Start running","Finish"],["Fit chassis","Fit motor","Fit wheels"]],
 [["Choose art","Frame","Hang up"],["Warm up","Teamwork","Score"],["Fit joints","Wire up","Test grip"]],
 [["Observe","Draw outlines","Color"],["Log pulse","Test","Write report"],["Draw plans","Build model","Test strength"]],
 [["Rent gallery","Set up","Open show"],["Discuss tactics","Lead training","Review"],["Diagnose","Swap parts","Test drive"]]]
# A choice favours study / confidence. Its result is remembered on the next visit.
const STORIES=[
 [
  ["Club sign-ups","I want to join the band but can't read music yet.","Practice together","Watch rehearsal","Turned the notes into colorful birds","Met a drummer willing to practice together"],
  ["A classmate's invite","My friend wants to go to the beach. I have homework.","Study together","Beach first","We found two ways to solve it","Made friendship bracelets from shells"],
  ["Left out","I didn't make the relay team.","Watch a replay","Take a walk","Learned a trick for passing the baton","Ready to try a new position"]],
 [
  ["Graduation","I want to be an artist. My teacher suggests science.","Check courses","Host an art show","Found an exciting animation program","Someone offered to buy the painting!"],
  ["Home a little late","We're watching the sunset at the lighthouse.","Set a curfew","I'll come too","Planned the evening independently","Introduced friends to the family"],
  ["My own plan","I did badly. I'd like to plan my own revision.","Find weak spots","Trust the plan","Solved the hardest question","Invited classmates over to study this weekend"]],
 [
  ["A boat ticket","Our research group is doing fieldwork on the island.","Make a checklist","Go independently","First report made the school paper","Learned to arrange meals and lodging"],
  ["First internship","My internship clashes with an exchange trip.","Stay local","See the world","Got a mentor's recommendation","Met a new partner far away"],
  ["Graduation eve","My thesis defense is tomorrow. I'm so nervous.","Rehearse","Just a hug","Spoke fluently at the defense","Learned to smile on stage"]],
 [
  ["A late call","The workshop closed late. I miss home.","Plan tomorrow","Come home to eat","Sketched a new idea on a napkin","Brought home a favorite childhood snack"],
  ["First apprentice","The new apprentice reminds me of my younger self.","Plan a demo","Invite them over","The apprentice had a fresh idea","Set an extra place at the table"],
  ["Weekend together","It's been ages. Free for breakfast tomorrow?","Cook together","Browse old photos","Wrote down the family recipe","Found a first-day-of-school photo"]]]
const CARE=["Little mouth opening. Hungry!","Rubbing sleepy eyes","Kicking feet. Wet diaper!"]
const ITEMS=["Feed","Rock to sleep","Change diaper"]
const COLOR=["ec896f","f6c454","59b79a","78aadb"]
const NAME=["Coral","Gold","Leaf","Blue"]
var phase=0
var index=0
var stage=0
var misses=0
var sequence=[]
var variant=0
var result=""
var previous=""
var journal_only=false
var solutions=[]
var puzzle=[]

static func fresh():
 return {"day":0,"study":0,"courage":0,"care":0,"turns":[]}

static func valid(a,born,day):
 if not a is Dictionary or a.size()!=5:return false
 for k in ["study","courage","care"]:
  if not Num.integer(a.get(k),0,100):return false
 if not Num.integer(a.get("day"),0,day) or not a.get("turns") is Array or a.turns.size()>8:return false
 if a.turns.is_empty():return a.day==0 and not a.study and not a.courage
 var recent=0
 for v in a.turns:
  if not v is Array or v.size()!=4:return false
  if not Num.integer(v[0],maxi(recent+1,born),day) or not Num.integer(v[1],0,7):return false
  if not Num.integer(v[2],0,2) or not Num.integer(v[3],0,1):return false
  recent=int(v[0])
 return a.day==recent

static func caption(v):
 var t=int(v[1])
 if t<4:return ["settled in your arms","took three steady steps","built a rainbow lighthouse","finished the quiz independently"][t]
 return STORIES[t-4][int(v[2])][4+int(v[3])]

static func score(k):
 var a=k.get("diary",{})
 return mini(100,55+int(a.get("study",0))/2+int(k.marks[0]+k.marks[1]+k.marks[2]))

func start(h,k,age_stage,id):
 index=id
 stage=age_stage
 phase=0
 misses=0
 result=""
 var a=k.get("diary",fresh())
 journal_only=a.day==h.s.day
 variant=(int(h.s.day)+int(k.born)+index)%3
 previous=caption(a.turns.back()) if not a.turns.is_empty() else ""
 if stage==0:
  sequence=[0,1,2]
  sequence.shuffle()
 elif stage==1:
  sequence=[0,1,2,3,4]
  sequence.shuffle()
  sequence.resize(3)
 elif stage==2:
  sequence=[0,1,2,3]
  sequence.shuffle()
 elif stage==3:
  for i in 3:
   var x=randi_range(3,9)
   var y=randi_range(1,x-1)
   var n=[x+y,x-y,x*y][i]
   puzzle.append("%d   %s   %d    =    ?"%[x,["+","−","×"][i],y])
   var choices=[n,n+1,n+2]
   if n>1:choices[1]=n-1
   choices.shuffle()
   solutions.append(choices)
   sequence.append(choices.find(n))

func option(i):
 match stage:
  1:return Rect2(515+i*85,246+(i%2)*49,75,75)
  2:return Rect2(520+i*105,279,97,78)
  4,5,6,7:return Rect2(517,230+i*68,417,57)
  _:return Rect2(519+i*140,267,132,78)

func handle(h,p):
 if Rect2(825,98,113,48).has_point(p):return true
 if result!="" or journal_only:return false
 var choice=-1
 for i in [3,5,4,3,2,2,2,2][stage]:
  if option(i).has_point(p):choice=i
 if choice<0:return false
 if stage<4:
  if choice!=sequence[phase]:
   misses+=1
   h.toast(["What does the baby need?","Step on the glowing prints","Check the next block's color","Try the math again"][stage])
   return false
  phase+=1
  if phase<sequence.size():return false
  choice=int(misses>0)
 result=finish(h,choice)
 return result==""

func finish(h,choice):
 var host=h.game
 var list=host.profiles(h.s)
 if index>=list.size():return ""
 var child=list[index]
 var a=child.get("diary",fresh())
 if a.day==h.s.day:return ""
 if h.s.time+20>1439:
  h.toast("Let's play again tomorrow")
  return ""
 var d=host.read(h)
 child.diary=a
 if index==0:d.first=child
 if not is_same(d,h.data):h.data.merge(d,true)
 var study=mini(100-int(a.study),(3 if choice==0 else 1) if stage!=3 else maxi(1,6-misses))
 var courage=mini(100-int(a.courage),1 if choice==0 else 4)
 a.day=int(h.s.day)
 a.study+=study
 a.courage+=courage
 a.turns.append([a.day,stage,variant,choice])
 if a.turns.size()>8:a.turns.pop_front()
 var bond=host.add_bond(h.s,child.name,5)
 h.sim.advance(20,1)
 host.N.Daily.benefit(h.sim,{"social":12,"fun":9})
 var line=caption(a.turns.back())
 h.sim.event(child.name+"  ·  "+line)
 h.toast("Study +%d    Confidence +%d    Bond +%d"%[study,courage,bond])
 h.save()
 return line

func draw(h,k,physical=false):
 var a=k.get("diary",fresh())
 h.text(LABEL[stage],664,123,22,Art.GREEN,285)
 h.btn(825,98,113,48,"Back",Art.PAPER)
 if result!="" or journal_only:
  h.text("Journal   ·   Study %d   Confidence %d"%[a.study,a.courage],722,175,19,Art.WATER)
  for j in mini(a.turns.size(),4):
   var turn=a.turns[-j-1]
   h.text("Day %d    "%turn[0]+caption(turn),725,222+j*44,17,Art.GREEN if j==0 else Art.BLUE,412)
  h.text("Already spent time together today",725,397,16,Art.CORAL)
  return
 if stage>=4:
  var row=STORIES[stage-4][variant]
  h.text(row[0],727,167,18,Art.CORAL)
  h.text(row[1],727,201,18,Art.BLUE,423)
  for i in 2:
   var r=option(i)
   h.btn(r.position.x,r.position.y,r.size.x,r.size.y,row[i+2],Art.GOLD if not i else "b8e4cf")
 else:
  var expected=sequence[phase]
  h.text("Together    %d / %d"%[phase,sequence.size()],728,166,18,Art.WATER)
  match stage:
   0:h.text(CARE[expected],726,216,21,Art.BLUE)
   1:h.text("Hold hands and follow the golden footprints",726,207,19,Art.BLUE)
   2:
    for i in 4:
     var x=555+i*111
     h.box(x-39,198,78,54,COLOR[sequence[i]],12)
     h.text("OK" if i<phase else ("↓" if i==phase else ""),x,227,20,Art.SHELL)
   3:h.text(puzzle[phase],727,217,26,Art.BLUE)
  for i in [3,5,4,3][stage]:
   var r=option(i)
   var p=r.get_center()
   if physical:
    if stage==0:h.text(ITEMS[i],p.x,p.y+21,16,Art.BLUE,r.size.x-7)
    elif stage==2:h.text(NAME[i],p.x,p.y+18,17,Art.BLUE)
    elif stage==3:h.text(solutions[phase][i],p.x,p.y,26,Art.BLUE)
   elif stage==1:
    h.dot(p.x,p.y,35,Art.GOLD if i==expected else "e9e4cc")
    h.oval(p.x,p.y+5,9,15,Art.WOOD)
    for j in 4:h.dot(p.x-7+j*5,p.y-12+abs(j-1),2.8,Art.WOOD)
   elif stage==2:h.btn(r.position.x,r.position.y,r.size.x,r.size.y,NAME[i],COLOR[i],Art.BLUE,16)
   else:h.btn(r.position.x,r.position.y,r.size.x,r.size.y,ITEMS[i] if stage==0 else str(solutions[phase][i]),"b9e5cd")
 if previous!="":h.text("Last time   ·   "+previous,723,398,15,Art.WATER,421)
 else:h.text("20 minutes together, once a day",725,398,16,Art.WATER)

extends SceneTree

# --headless --audio-driver Dummy -s tools/hotel_rooms_test.gd -- --smoke
# Use the actual desk and dialogue commands, without a renderer, TTS or saves.
const Life=preload("res://scripts/life.gd")
const Hotel=preload("res://scripts/features/hotel.gd")
const Lines=preload("res://scripts/features/hotel_lines.gd")
const GROUPS=[["arrival","early","checkin"],["twin","double","extend"],["noise","ac","leak"]]
const ROUNDS=6

class Game extends RefCounted:
 var sim=Life.new(false)
 var s
 var page=""
 var time=0.0
 var spoken=""
 var receipts=[]
 func _init():
  sim.choose_start("solo")
  sim.hire("hotel")
  s=sim.s
 func display(dest):page=dest
 func say_english(line):spoken=line
 func completed(_game,correct,total):
  receipts.append([correct,total])
  display("screen/payslip")

var g=Game.new()
var f=Hotel.new()
var checks=0
var failures=0
var context=""
var combinations={}

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<15:printerr("FAIL hotel rooms ",context," guest ",f.guest,": ",label)
 return ok

func tap(op):f.command(g,op)

func conversation(code):
 var a=f.coach
 check(a.question==Lines.CASES[code] and g.spoken==a.question.ask,"correct guest prompt")
 var initial=f.selected
 tap("room:0")
 tap("checkin")
 tap("continue")
 check(f.selected==initial and f.clean and not a.question.is_empty(),"booking waits for a reply")
 tap("reply:"+str(a.options.find(0)))
 tap("continue")
 check(a.question.is_empty() and g.spoken==f.line,"advance to registration")

# Derive the eligible room from the inventory before using the game's answer.
func eligible():
 var matches=[]
 var w=f.wanted
 for i in f.rooms.size():
  var room=f.rooms[i]
  check(room.number==(f.guest+1)*100+i+1,"unique floor and room number")
  if room.occupied:
   var before=f.selected
   tap("room:"+str(i))
   check(f.selected==before and f.clean,"occupied rooms cannot be selected")
  elif room.bed==w.bed and room.view==w.view:matches.append(i)
 if not check(matches.size()==(2 if f.level==3 else 1),"available rooms of the requested type"):return -1
 if matches.size()==2:
  var first=f.rooms[matches[0]].rate
  var second=f.rooms[matches[1]].rate
  check(first!=second,"unique cheapest rate")
  if second<first:matches.reverse()
 check(f.best_room()==matches[0],"desk selects the unique cheapest match")
 return matches[0]

func reservation(code,target):
 var a=f.coach
 var w=f.wanted
 var room=f.rooms[target]
 if f.guest==0:
  check(a.source==-1 and a.original.is_empty() and f.selected==-1,"fresh arrival")
  check(f.nights==1 and f.keys==1 and not f.breakfast,"empty form")
  return
 if not check(a.source>=0 and a.source<f.rooms.size(),"valid original room"):return
 var old=a.original
 var source=f.rooms[a.source]
 for field in ["number","bed","view","rate","occupied"]:
  check(old[field]==source[field],"original "+field)
 check(f.keys==old["keys"] and f.keys==w.keys and f.breakfast==old.breakfast and f.breakfast==w.breakfast,"keep cards and breakfast")
 check(f.nights==old.nights and old.nights>=1 and w.nights==old.nights+(1 if code=="extend" else 0),"change nights only on extension")
 check(old.view==room.view,"preserve view")
 if f.guest==1:
  check(f.selected==a.source and not source.occupied,"existing reservation preselected")
  if code=="extend":check(a.source==target and f.can_edit_nights(),"same room, including trainee extension")
  else:
   check(room.bed==(1 if code=="twin" else 0) and old.bed!=room.bed,"switch bed type")
   if f.level==3:check("cheapest" in f.line and "cheapest" in f.translation.to_lower(),"price constraint disclosed before confirmation")
 else:
  check(f.selected==-1 and source.occupied and old.number!=room.number,"old room unavailable")
  check(old.bed==room.bed and old.rate==room.rate,"same type and rate")
  if code=="noise":check(room.get("quiet",false),"quiet replacement")

func rejected(label):
 var before=f.correct
 tap("checkin")
 check(f.stage=="book" and f.correct==before and not f.clean and f.problem!="",label)
 check(f.coach.issues[f.guest]=="room","record a single booking error")

func register_guest(code,repair):
 conversation(code)
 var target=eligible()
 if target<0:return false
 reservation(code,target)
 var old=f.coach.original.duplicate(true)
 var w=f.wanted.duplicate(true)
 combinations[w.keys+(2 if w.breakfast else 0)]=true
 if f.level==0 and code!="extend":
  tap("night+")
  check(f.nights==1,"fixed one-night stay")
 if f.level<2:
  tap("key+")
  check(f.keys==1,"fixed single key")
 if f.level<3:
  tap("meal")
  check(not f.breakfast,"breakfast unavailable at this rank")
 for step in range(w.nights-f.nights):tap("night+")
 if f.keys!=w.keys:tap("key+")
 if f.breakfast!=w.breakfast:tap("meal")
 check(f.nights==w.nights and f.keys==w.keys and f.breakfast==w.breakfast,"requested details reachable")
 if repair:
  for i in f.rooms.size():
   if i==target or f.rooms[i].occupied:continue
   tap("room:"+str(i))
   check(f.selected==i,"other vacant rooms selectable")
   rejected("wrong bed, view or price rejected")
 tap("room:"+str(target))
 if repair:
  if f.can_edit_nights():
   tap("night-" if w.nights>1 else "night+")
   rejected("wrong stay length")
   tap("night+" if w.nights>1 else "night-")
  if f.level>=2:
   tap("key-" if w.keys==2 else "key+")
   rejected("wrong key count")
   tap("key+" if w.keys==2 else "key-")
  if f.level==3:
   tap("meal")
   rejected("wrong breakfast option")
   tap("meal")
 check(old==f.coach.original and w==f.wanted,"retries preserve original and request")
 tap("checkin")
 if not check(f.stage=="review" and f.selected==target,"issue correct key"):return false
 check(f.correct==(0 if repair else f.guest+1),"first-try score")
 check(str(f.rooms[target].number) in f.translation,"receipt references assigned room")
 check(f.rooms[target].occupied,"new room occupied after successful registration")
 if f.guest==2:
  check(str(old.number) in f.translation,"old room shown on exchange")
  var vacated=f.rooms[f.coach.source]
  check(not vacated.occupied and vacated.hold==("Clean" if code=="noise" else "Repair"),"old room held for housekeeping or repair")
 return true

func play(rank,cases,round_index):
 context="rank %d %s round %d"%[rank,str(cases),round_index]
 var before=g.s.duplicate(true)
 var n=g.receipts.size()
 var exam=rank<3 and round_index%2==1
 f.start(g,rank,g.completed,exam)
 f.coach.cases=cases.duplicate()
 if exam:tap("start")
 else:f.new_arrival(g)
 var repair=round_index%3==1
 for i in 3:
  if not check(f.stage=="book" and f.guest==i,"next guest"):return
  if not register_guest(cases[i],repair):return
  if round_index==5 and i==GROUPS[0].find(cases[0]):
   f.close(g)
   tap("next")
   check(f.coach==null and f.finish.is_null() and g.page=="screen/jobs","abandon clears active shift")
   check(g.receipts.size()==n and g.s==before,"abandon before handoff never pays or saves")
   return
  tap("next")
 tap("next")
 check(g.receipts.size()==n+1 and g.receipts.back()==[0 if repair else 3,3],"one completion only")
 check(g.s==before,"only the career board may write progress")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(48261)
 check(not g.sim.local and g.sim.is_solo(),"isolated solo life")
 for rank in 4:
  combinations.clear()
  for first in GROUPS[0]:
   for second in GROUPS[1]:
    for third in GROUPS[2]:
     for i in ROUNDS:play(rank,[first,second,third],i)
  check(combinations.size()==[1,1,2,4][rank],"key and breakfast combinations")
 print("Hotel rooms: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

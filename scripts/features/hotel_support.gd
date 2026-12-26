extends "res://scripts/features/service_dialogue.gd"

const Book=preload("res://scripts/features/hotel_coaching.gd")
const Lines=preload("res://scripts/features/hotel_lines.gd")
var exam=false
var cases=[]
var issues=["","",""]
var original={}
var source=-1

func _init(assessment,prior):
 exam=assessment
 for i in 3:
  var pool=Book.GROUPS[i].duplicate()
  if not prior.is_empty():pool.erase(prior.cases[i])
  cases.append(pool.pick_random())

# Generate the new room list first. The old reservation is a separate
# snapshot so a retry cannot silently change what the guest originally had.
func prepare(g,f):
 var i=f.guest
 var code=cases[i]
 source=-1
 original={}
 if i==1:
  if code=="extend":
   f.wanted.nights=maxi(2,f.wanted.nights)
   source=f.best_room()
  else:
   # The request fixes the new bed type, keeping the existing view.
   var bed=1 if code=="twin" else 0
   if f.wanted.bed!=bed:
    for room in f.rooms:room.bed=1-room.bed
    f.wanted.bed=bed
    f.wanted.layout=bed+2*f.wanted.view
   for j in f.rooms.size():
    var room=f.rooms[j]
    if not room.occupied and room.view==f.wanted.view and room.bed!=bed:
     source=j
     break
  f.selected=source
 elif i==2:
  # One room is still occupied by the guest. A free replacement at the
  # original rate is guaranteed, even for a trainee with four room options.
  var target=f.rooms[f.best_room()]
  if f.rooms.size()==4:
   var prior_room=target.duplicate()
   prior_room.occupied=true
   var other=f.rooms.filter(func(room):return room.bed!=target.bed)[0].duplicate()
   other.occupied=true
   f.rooms.append_array([prior_room,other])
   f.rooms.shuffle()
   for j in f.rooms.size():f.rooms[j].number=301+j
  for j in f.rooms.size():
   var room=f.rooms[j]
   if room.occupied and room.view==target.view and room.bed==target.bed and room.rate==target.rate:
    source=j
    break
  if code=="noise":target.quiet=true
 if i>0:
  f.nights=f.wanted.nights-(1 if code=="extend" else 0)
  f.keys=f.wanted.keys
  f.breakfast=f.wanted.breakfast
  original=f.rooms[source].duplicate()
  original.merge({"nights":f.nights,"keys":f.keys,"breakfast":f.breakfast})
  var data=Lines.CASES[code]
  f.line=data.ask
  f.translation=data.cn
  if i==1 and f.level==3 and code!="extend":
   f.line+=" The cheapest one, please."
   f.translation=("Twin beds" if code=="twin" else "Double bed")+", same view, cheapest rate."
  elif i==2:
   f.line+=" Same type and rate, please."
   f.translation={"noise":"Quieter room","ac":"Broken AC. Move","leak":"Bathroom leak. Move"}[code]+", same type and rate."
 ask(g,f,Lines.CASES[code])

func command(g,f,op):
 if f.stage=="brief":
  if op=="start":f.new_arrival(g)
  return true
 if f.stage!="book":return false
 if request_help(g,f,op,exam):return true
 if question.is_empty():return false
 if op=="continue" and answered:
  if wrong>=0:issues[f.guest]="reply"
  question={}
  g.display(f.PAGE)
  g.say_english(f.line)
 else:respond(g,f,op)
 return true

func record_error(i):
 issues[i]="both" if issues[i] in ["reply","both"] else "room"

func hint(f):
 if f.selected!=f.best_room():
  var room=f.rooms[f.best_room()]
  return "Room %d, %s."%[room.number,f.room_name(room)]
 if f.nights!=f.wanted.nights:return "Set nights to %d."%f.wanted.nights
 if f.keys!=f.wanted.keys:return "Keys needed · %d."%f.wanted.keys
 if f.breakfast!=f.wanted.breakfast:return "Add breakfast." if f.wanted.breakfast else "Remove breakfast."
 return "Booking looks right. Confirm it."

func settle(sim,pay):
 Book.finish(sim,pay,cases,issues,help,exam)

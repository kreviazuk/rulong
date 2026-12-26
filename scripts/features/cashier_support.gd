extends "res://scripts/features/service_dialogue.gd"

const Book=preload("res://scripts/features/cashier_coaching.gd")
const Lines=preload("res://scripts/features/cashier_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

# Everything here is temporary until the board accepts a completed shift.
var issues=[[],[],[]]
var exam=-1
var kind=""
var product=""
var phrases={}
var phrase_id=""

func _init(assessment):
 if assessment:exam=0

func hint(f):
 if f.stage=="scan":
  for item in f.scanned:
   if item not in f.order:return "Extra "+f.products[item][1]+". Tap again to undo."
  for item in f.order:
   if item not in f.scanned:return "Scan "+f.products[item][0]+"."
  return "Items match. Ready to check."
 if f.coupon and not f.applied:return "Apply $%d coupon. Due $%d."%[f.coupon,f.due()]
 var expected=f.tender-f.due()
 var gap=expected-f.change()
 if gap==0:return "Exact change! Ready to hand over."
 return "$%d − $%d = $%d. %s $%d."%[f.tender,f.due(),expected,"Take" if gap>0 else "Return",abs(gap)]

func complaint(g,f,code,item):
 if code in issues[f.guest]:return
 issues[f.guest].append(code)
 product=item
 kind=code
 _ask(g,f,Lines.COMPLAINTS[code],"repair-"+code)

func assess(g,f):
 kind="exam"
 product=""
 var variant=randi_range(0,Lines.EXAM[f.guest].size()-1)
 _ask(g,f,Lines.EXAM[f.guest][variant],"exam-%d-%d"%[f.guest,variant])

func _ask(g,f,data,id):
 phrase_id="cashier-"+id
 ask(g,f,data)

func command(g,f,op):
 if f.stage=="brief":
  if op=="start":f.new_order(g)
  return true
 if f.stage in ["scan","pay"] and request_help(g,f,op,exam>=0):return true
 if question.is_empty():return false
 if op=="continue" and answered:
  question={}
  if kind=="exam":f.advance_guest(g)
  else:g.display(f.PAGE)
 else:
  var was_answered=answered
  respond(g,f,op)
  if not was_answered and answered and wrong<0:
   if kind=="exam":exam+=1
   if not help[f.guest]:phrases[phrase_id]=question.answers[0]
 return true

func settle(sim,pay):
 Book.finish(sim,pay,issues,help,exam)
 for id in phrases:
  var pair=phrases[id]
  if Learning.lock_in(sim,id,pair[0],pair[1]):pay.coaching.fresh+=1

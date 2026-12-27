extends RefCounted

# Deliberately detached from Desk.data. Until Lights registers this key, even
# the trial balance lives only in the host's session. A future save adapter
# can atomically compare "before", debit cost and publish "after" or reject it.
const Num=preload("res://scripts/features/learning_book.gd")
const KEY="bay32_yacht"
const PRICE=320
const MAX_TRIPS=999999999
var data=initial()
var cash=0
var opened=false
var commit=Callable()
var _writing=false

static func initial():
 return {"owned":false,"trips":0,"rescues":0,"finds":0}

static func valid(d,_s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=4 or not d.has_all(initial().keys()) or not d.owned is bool:return false
 return Num.integer(d.trips,0,MAX_TRIPS) and Num.integer(d.rescues,0,d.trips) and Num.integer(d.finds,0,7 if d.trips>0 else 0)

func open(saved,balance):
 if _writing or not valid(saved,null) or not Num.integer(balance,0,9007199254740991):return false
 data=initial()
 if not saved.is_empty():
  data.owned=saved.owned
  for key in ["trips","rescues","finds"]:data[key]=int(saved[key])
 cash=int(balance)
 opened=true
 return true

func _publish(next,cost):
 if not opened or _writing or cash<cost or not valid(next,null):return false
 _writing=true
 # An empty adapter is the in-memory preview. A stale bound method must
 # never silently downgrade an actual transaction to the preview.
 var ok=commit.is_null()
 if commit.is_valid():
  var accepted=commit.call(data.duplicate(),next.duplicate(),cost)
  ok=accepted is bool and accepted
 if ok:
  cash-=cost
  data=next
 _writing=false
 return ok

func purchase():
 if data.owned:return false
 var next=data.duplicate()
 next.owned=true
 return _publish(next,PRICE)

func land(number,passenger,discoveries):
 if not Num.integer(number,1,MAX_TRIPS) or number!=data.trips+1:return false
 if not passenger is bool or not Num.integer(discoveries,0,7):return false
 var next=data.duplicate()
 next.trips=int(number)
 next.rescues+=int(passenger)
 next.finds|=int(discoveries)
 return _publish(next,0)

extends "res://tools/lights_roots_test.gd"
const Sea=preload("res://scripts/features/lights/marina.gd")
const Tales=preload("res://scripts/features/lights/letters.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")

func show(key):
 h.open(sim,key,Sea if key=="marina" else Tales)
 h.game.draw(h)
 check(sim.valid(h.s),"open "+key)

func load_again():
 var s=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(s),"restore from JSON")
 sim.s=s
 show(h.key)

func choose(op,v=null):
 if not press(op,v):return false
 for b in h.game.hot:check(Desk.FIELD.encloses(b[0]),"on screen")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid after "+op)
 return true

func advance_until(state):
 for i in 160:
  if h.game.st.m==state:
   h.game.draw(h)
   return true
  h.step(.05)
 return check(false,"wait for "+state)

func reel_in():
 for i in 650:
  if h.game.st.m=="result":break
  if h.game.st.sg==h.game.st.rl:
   h.game.draw(h)
   if not choose("reel",not h.game.st.sg):return
  h.step(.05)
 h.game.draw(h)
 check(h.game.st.m=="result" and h.game.won and not h.data.active,"landed")

func fishing():
 fresh()
 check(Sea.valid({},sim.s),"old save")
 show("marina")
 choose("log")
 choose("close")
 choose("spot",2)
 choose("bait",2)
 var clock=h.s.time
 var money=h.s.cash
 choose("cast")
 check(h.s.time==clock+20 and h.s.cash==money-8 and h.data.casts==1,"one payment")
 var id=h.game.st.id
 var length=h.game.st.cm
 choose("wait")
 load_again()
 check(h.game.paused and h.game.st.id==id and h.game.st.cm==length,"same fish")
 choose("resume")
 if not advance_until("bite"):return
 h.game.suspend()
 var frozen=JSON.stringify(h.data)
 for i in 180:h.step(.05)
 check(JSON.stringify(h.data)==frozen,"frozen on background")
 h.game.draw(h)
 choose("resume")
 choose("hook")
 for i in 22:h.step(.05)
 var dist=h.game.st.d
 var tension=h.game.st.ten
 for i in 40:h.game.act(h,"reel",true)
 check(h.game.st.d==dist and h.game.st.ten==tension,"tapping cannot accelerate physics")
 load_again()
 check(h.game.paused and is_equal_approx(dist,h.game.st.d),"resume at same distance")
 choose("resume")
 reel_in()
 check(h.data.best[id]==length and h.data.caught==1 and h.data.bcnt==1,"first record")
 h.game.finish(h,true,"","")
 check(h.data.caught==1 and h.s.cash==money-8 and h.s.time==clock+20,"no duplicate reward")
 choose("done")
 choose("log")
 check(h.game.back(h),"close album")
 h.game.draw(h)
 choose("cast")
 check(h.game.back(h) and h.game.paused,"back pauses")
 h.game.draw(h)
 choose("quit")
 check(h.data.casts==2 and h.data.caught==1 and not h.data.active,"used bait")
 choose("cast")
 if not advance_until("bite"):return
 if not advance_until("result"):return
 check(not h.game.won and not h.data.active,"missed bite")
 choose("done")
 choose("cast")
 if not advance_until("bite"):return
 choose("hook")
 if not advance_until("result"):return
 check(not h.game.won and h.game.headline=="Line snapped","break")
 choose("done")
 choose("cast")
 if not advance_until("bite"):return
 choose("hook")
 choose("reel",false)
 if not advance_until("result"):return
 check(not h.game.won and h.game.headline=="Fish escaped","escape")
 load_again()

func collection():
 fresh()
 sim.s.cash=3000
 show("marina")
 for spot in 3:
  h.game.act(h,"spot",spot)
  for i in 80:
   if h.s.time>1380:day()
   h.game.act(h,"bait",i%3)
   h.game.act(h,"cast",null)
   if not advance_until("bite"):return
   h.game.act(h,"hook",null)
   var st=h.game.st
   var previous=h.data.best[st.id]
   reel_in()
   check(h.data.best[st.id]==maxi(previous,st.cm) and h.data.bcnt<=3,"record and reward cap")
   h.game.act(h,"done",null)
   if h.game.seen(h)==(spot+1)*3:break
 check(h.game.seen(h)==9,"all nine species")
 load_again()
 check(h.data.bcnt==3,"three daily rewards")
 var before=h.data.best.duplicate()
 N.Daily.state(sim)
 sim.s.day+=120
 check(Legacy.inherit_home(sim),"pass on fishing log")
 load_again()
 check(h.data.best==before,"family records inherited")
 day()
 h.game.act(h,"bait",0)
 choose("cast")
 if not advance_until("bite"):return
 choose("hook")
 reel_in()
 check(h.data.bcnt==1 and h.data.bday==h.s.day,"next day rewards")

func stories():
 fresh()
 show("letters")
 var money=h.s.cash
 for round_id in 2:
  for start in [0,3,6]:
   var remaining=mini(3,7-start)
   var before=h.s.time
   for i in remaining:
    var index=start+i
    choose("story",index)
    choose("choose",round_id)
    check(h.data.wait[index]==round_id and h.data.due[index]==h.s.day+1,"next day")
    h.game.act(h,"choose",round_id)
    check(h.game.back(h),"back to chapter")
    h.game.draw(h)
    choose("peek",index)
    choose("home",0)
   check(h.s.time==before+20*remaining,"read once")
   if remaining==3:
    choose("story",start+3)
    choose("choose",round_id)
    check(h.s.time==before+60 and h.data.cnt==3,"daily cap")
    choose("home",0)
   load_again()
   day()
   load_again()
   for i in remaining:
    var index=start+i
    choose("story",index)
    var clock=h.s.time
    var cash=h.s.cash
    choose("open",index)
    h.game.act(h,"open",index)
    check(h.data.end[index]==[1,3][round_id] and h.s.time==clock+10,"single ending")
    choose("story",index)
    choose("replay",round_id)
    choose("story",index)
    choose("choose",round_id)
    check(h.s.time==clock+10 and h.s.cash==cash,"review costs nothing")
    choose("home",0)
 load_again()
 check(h.data.end.all(func(n):return n==3),"14 endings")
 check(h.s.cash<=money-42,"chapter fees")
 sim.s.day+=120
 check(Legacy.inherit_home(sim),"next generation")
 check(not sim.s.extensions.lights.has("letters") and N.Daily.read(sim.s).archive.back().memories.lights.letters.end.size()==7,"store old edition in family history")

func guards():
 fresh()
 for script in ["letters","marina"]:
  fresh()
  show(script)
  sim.s.cash=0
  if script=="letters":
   choose("story",0)
   choose("choose",0)
  else:
   choose("bait",2)
   choose("cast")
  check(h.s.time==480,"insufficient cash")
  sim.s.cash=120
  sim.s.time=1421
  h.game.act(h,"cast" if script=="marina" else "choose",0)
  check(sim.s.cash==120 and sim.s.time==1421,"too late")
  sim.s.time=480
  check(Walk.begin(sim,1,17,""),"walk")
  h.game.act(h,"cast" if script=="marina" else "choose",0)
  check(h.s.cash==120 and h.s.time==480,"no interruption")
  Walk.cancel(sim)
  h.game.act(h,"cast" if script=="marina" else "choose",0)
  var book=Sea if script=="marina" else Tales
  for k in h.data:
   for bad in [null,-1,1.25,{},[0],""]:
    if k=="active" and bad is Dictionary:continue
    var copy=h.data.duplicate(true)
    copy[k]=bad
    check(not book.valid(copy,h.s),"bad "+k)
  if script=="marina":
   for k in h.data.active:
    var copy=h.data.duplicate(true)
    copy.active[k]=null
    check(not Sea.valid(copy,h.s),"invalid active "+k)
  else:
   var copy=h.data.duplicate(true)
   copy.end[0]=1
   check(not Tales.valid(copy,h.s),"already opened pending mail")
   copy=h.data.duplicate(true)
   copy.due[0]+=1
   check(not Tales.valid(copy,h.s),"impossible postmark")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 fishing()
 collection()
 stories()
 guards()
 print("Marina and letters: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

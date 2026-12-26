extends SceneTree

# Exercise the real serializer with a unique test slot and no main scene.
const Life=preload("res://scripts/life.gd")
const Hall=Life.Lights.Hall
const Passport=Hall.Passport
const Desk=preload("res://scripts/features/lights/desk.gd")
const FIXTURES="res://tools/quay_fixture/"
const CODES=["rings","stars","dash","wheel","aquarium","glass","radio","photos"]
var checks=0
var failures=0

func _init():
 if not ("--smoke" in OS.get_cmdline_user_args() and "--coast" in OS.get_cmdline_user_args()):
  quit(2)
  return
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func invalid(sim):
 var before=sim.s.duplicate(true)
 var bad=sim.s.duplicate(true)
 var entry={"best":0,"plays":1}
 for value in [null,false,0,1.4,[],[entry],"rings",{"rings":null},{"rings":{}},{"rings":1},{"rings":[1]},{"fish":entry},{"lanes":entry},{"25":entry},{"rings":{"best":20}},{"stars":{"plays":9}},{"rings":{"best":0,"plays":1,"stamp":true}}]:
  bad.extensions.lights.quay=value
  check(not sim.valid(bad),"reject malformed passport "+str(value))
 for key in ["best","plays"]:
  for value in [-1,1000000,NAN,INF,-INF,1.5,null,"20",[],true,{}]:
   var row=entry.duplicate()
   row[key]=value
   bad.extensions.lights.quay={"photos":row}
   check(not sim.valid(bad),"reject "+key+" "+str(value))
 bad.extensions.lights.quay={"glass":{"best":0,"plays":0}}
 check(not sim.valid(bad),"cannot forge a stamp before finishing")
 check(before==sim.s,"validation did not modify the live slot")

func click(h,r):
 h.event("down",r.get_center())
 h.event("up",r.get_center())

func rounds(sim):
 var h=Desk.new()
 h.open(sim,"quay",Hall)
 var hall=h.game
 check(not hall.mount(h,root,24,FIXTURES) and not hall.mount(h,root,28,FIXTURES),"no old venues or lanes in new passport")
 if not check(hall.mount(h,root,25,FIXTURES),"fixture ready"):return
 var game=hall.game
 for bad in [null,-1,1000000,3.2,NAN,"14",true]:
  game.score=bad
  game.done=true
  h.step(.02)
  check(hall.mode=="result" and not hall.recorded and h.data.is_empty(),"reject live score "+str(bad))
  click(h,Hall.REPLAY)
 check(not Passport.record(h,"lanes",42) and h.data.is_empty(),"reject unknown code")
 var n=0
 var best=0
 for score in [0,49,16,49,999999]:
  n+=1
  best=maxi(best,score)
  game.score=score
  game.done=true
  for i in 4:
   h.step(.05)
   h.event("up",Hall.REPLAY.get_center())
  check(hall.mode=="result" and hall.first==(n==1) and h.data.rings=={"best":best,"plays":n},"single settlement and best "+str(score))
  check(Passport.station(sim.s,25).stamps==1 and sim.saved and not sim.dirty,"stamp even at zero")
  var cold=Life.new(true,sim.path)
  check(cold.source=="primary" and cold.s.extensions.lights.quay.rings.plays==n and cold.s.extensions.lights.quay.rings.best==best,"reloaded "+str(score))
  click(h,Hall.REPLAY)
  check(not game.done and game.mounts==1 and hall.mode=="play","replay cleared the finish")
 var previous=h.data.duplicate(true)
 h.event("down",Vector2(610,320))
 hall.suspend()
 h.event("up",Vector2(610,320))
 check(game.cancels==1 and previous==h.data and not game.dragging,"direct pause cancels")
 click(h,Hall.RETRY)
 check(h.data==previous and hall.back(h) and hall.mode=="paused","restart before finishing")
 click(h,Hall.LEAVE)
 hall.release()
 hall.release()
 h.step(.04)
 check(game.releases==1 and h.data==previous,"release twice without extra settlement")
 for key in CODES:
  check(Passport.record(h,key,7),"record "+key)
 check(sim.valid(sim.s) and sim.s.extensions.lights.quay.size()==8,"exact key set")
 check(Passport.station(h.s,32)=={"stamps":4,"total":4,"plays":4,"best":7},"hall summary")
 h.data.wheel.plays=999999
 check(Passport.record(h,"wheel",91) and h.data.wheel=={"best":91,"plays":999999},"cap plays without blocking a new best")

func deferred_save(sim):
 # A failed disk write may retry, but must never manufacture a second play.
 var h=Desk.new()
 h.open(sim,"quay",Hall)
 if not check(h.game.mount(h,root,26,FIXTURES),"load game for save interruption"):return
 var actual=sim.path
 var count=sim.s.extensions.lights.quay.stars.plays
 sim.path=actual+"/missing/slot.json"
 h.game.game.score=199
 h.game.game.done=true
 h.step(.05)
 check(sim.dirty and not sim.saved and h.data.stars.plays==count+1,"dirty after failed write")
 for i in 4:h.step(.05)
 sim.path=actual
 sim.save()
 var current=Life.new(true,actual)
 check(current.source=="primary" and current.s.extensions.lights.quay.stars.plays==count+1 and current.s.extensions.lights.quay.stars.best==199,"retry writes the same round once")
 h.game.release()

func run():
 var path="user://qa-quay-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix):
   quit(2)
   return
 var family=Life.new(false)
 family.choose_start("family")
 check(family.valid(family.s),"old family still valid")
 family.s.extensions.lights={"quay":{}}
 check(not family.valid(family.s),"solo data rejected for a family")
 var old=Life.new(true,path,true)
 check(old.choose_start("solo"),"unique solo test slot")
 var before=old.s.duplicate(true)
 for id in range(25,33):
  check(Passport.station(old.s,id).stamps==0,"blank stop "+str(id))
 check(before==old.s and not old.s.extensions.has("lights"),"map does not enroll an old save")
 var lanes={"plays":[1,2,0],"best":[30,0,0],"outing":1}
 old.s.extensions.lights={"lanes":lanes.duplicate(true)}
 old.save()
 var sim=Life.new(true,path)
 check(sim.source=="primary" and not sim.s.extensions.lights.has("quay"),"old arcade save loads without a passport")
 check(Passport.station(sim.s,28).best==30 and Passport.station(sim.s,29).stamps==1 and Passport.station(sim.s,30).stamps==0,"old cabinets retain independent records")
 invalid(sim)
 rounds(sim)
 deferred_save(sim)
 await process_frame
 var cold=Life.new(true,path)
 check(cold.source=="primary" and cold.valid(cold.s),"complete passport loads as primary")
 check(cold.s.extensions.lights.lanes==JSON.parse_string(JSON.stringify(lanes)),"lanes preserved through cold load")
 check(cold.s.extensions.lights.quay==JSON.parse_string(JSON.stringify(sim.s.extensions.lights.quay)),"all eight scores survived reload")
 check(cold.s.time==before.time and cold.s.cash==before.cash and cold.s.day==before.day,"no reward or clock mutation")
 var good=cold.s.extensions.lights.quay.duplicate(true)
 cold.save()
 cold.s.extensions.lights.quay.rings.plays=-1
 cold.save()
 var recovered=Life.new(true,path)
 check(recovered.fallback and recovered.source=="backup" and recovered.s.extensions.lights.quay==good,"broken primary falls back to last good passport")
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(path+suffix):DirAccess.open("user://").remove(path+suffix)
 print("Quay passport: ",checks," checks, passed=",checks-failures,", failures=",failures)
 quit(mini(1,failures))

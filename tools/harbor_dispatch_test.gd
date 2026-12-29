extends "res://tools/coast_test.gd"

# Exercise the same settlement callbacks as the lighthouse and rescue desk.
const Book=preload("res://scripts/features/passport/book.gd")
const Dispatch=Book.Dispatch
const Pier=Dispatch.Pier
const CREW="ext/diner/crew"

func dispatch_checks():
 var sim=g.sim
 var s=sim.s
 var office=g.venues.passport
 check(Dispatch.valid(s) and not Dispatch.pending(s) and not Dispatch.invited(s),"pre-dispatch saves")
 for broken in [null,{},{"watch":0},{"watch":1.5},{"watch":1,"meal":1},{"watch":1,"tow":2},{"watch":1,"tow":1,"meal":1},{"watch":1,"other":0}]:
  check(not Dispatch.valid({"day":1,"extensions":{Dispatch.KEY:broken}}),"reject malformed record")
 check(Book.certify_tier(sim,Book.track_by_id("ocean"),3),"qualified")
 office.settle(g,"rescue")
 check(not s.extensions.has(Dispatch.KEY),"rescue before watch creates no invitation")
 var balance=s.cash
 sim.path=slot+"/missing"
 office.settle(g,"beacon")
 check(s.cash==balance and not Dispatch.pending(s) and "beacon" not in Book.read_state(s).paid,"unwritten watch rolls back")
 sim.path=slot
 office.settle(g,"beacon")
 check(Dispatch.pending(s) and not Dispatch.invited(s),"crew calls after the watch")
 var restarted=g.Life.new(true,slot,true)
 check(restarted.source=="primary" and Dispatch.pending(restarted.s),"call survives reload")
 balance=s.cash
 office.settle(g,"rescue")
 check(not Dispatch.pending(s) and s.extensions.get(Dispatch.KEY,{}).get("tow")==s.day and s.cash==balance,"second tow advances story with no duplicate money")
 for i in 3:check(Pier.choose(sim,i,1),"negotiate night market")
 var news=["Day 1    Town news"]
 var clippings=[[1,"Old article"]]
 check(not Dispatch.invited(s) and Dispatch.editions(s,news,false)==news and Dispatch.editions(s,clippings,true)==clippings,"no premature news")
 check(sim.sleep_at(3) and Dispatch.invited(s),"invitation on the following morning")
 var edition=Dispatch.editions(s,news,false)
 var archive=Dispatch.editions(s,clippings,true)
 check(edition==["Day 2    "+Dispatch.CREW,"Day 2    "+Dispatch.MARKET[3],news[0]],"two headlines and existing news")
 check(archive.size()==3 and archive[0][0]==2 and news.size()==1 and clippings.size()==1,"history retained without mutating logs")
 for n in 4:
  var branch={"day":2,"extensions":{Pier.KEY:{"choices":[n%2,n%2,int(n>=2)],"settled":1}}}
  check(Dispatch.editions(branch,[],true)==[[2,Dispatch.MARKET[n]]],"correct headline for branch "+str(n))
 s.time=1060
 s.energy=25
 g.activate(CREW)
 check(Dispatch.invited(s),"cannot eat from the street")
 f.point=f.guide.goal(f.stage.district,11)
 f.guide.frame_stop(f,11)
 f.stage.update(0.,f.point,f.heading,false,true)
 await tap(C+"door:11")
 await frame()
 check(g.room==11 and g.page=="site","walk into Sunset Diner")
 s.time=1380
 check(not g.choices_for(11).any(func(row):return row[1]==CREW),"no dinner at closing time")
 s.time=1060
 check(g.choices_for(11)[0][1]==CREW,"crew saves a seat")
 balance=s.cash
 var bond=sim.greet(12)
 sim.path=slot+"/missing"
 g.activate(CREW)
 check(Dispatch.invited(s) and s.energy==25 and s.time==1060 and sim.greet(12)==bond,"failed meal leaves invite intact")
 sim.path=slot
 await tap(CREW)
 await frame()
 check(g.page=="result" and not Dispatch.invited(s) and s.cash==balance and sim.greet(12)==bond+2 and s.energy==70,"free crew dinner")
 restarted=g.Life.new(true,slot,true)
 check(restarted.source=="primary" and not Dispatch.invited(restarted.s) and restarted.greet(12)==bond+2,"meal saved")
 g.display("site")
 g.activate(CREW)
 check(s.energy==70 and not g.choices_for(11).any(func(row):return row[1]==CREW),"no repeat dinner")
 check(sim.sleep_at(3) and Dispatch.editions(s,news,false)==news and Dispatch.editions(s,clippings,true)==archive,"next edition keeps only clippings")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 root.size=Vector2i(1544,696)
 slot="user://qa-dispatch-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 3:await frame()
 await dispatch_checks()
 g.sim.local=false
 g.queue_free()
 for i in 3:await process_frame
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
 print("Harbor dispatch: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

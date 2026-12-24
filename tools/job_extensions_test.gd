extends SceneTree

# Run with --headless -s tools/job_extensions_test.gd -- --smoke.
# Fixtures and reloads are in memory. No real catalog or player files are edited.
const Life=preload("res://scripts/life.gd")
var checks=0
var failures=0

func check(condition,title):
 checks+=1
 if not condition:
  failures+=1
  printerr("FAIL ",title)

func sample(id,route,models=[]):
 var actions=[]
 for target in route:actions.append([target,"Spot","提示","Thanks."])
 return {"id":id,"title":id,"steps":actions,"carry":models,"end":"I finished "+id+"."}

func fixtures():
 return [
  sample("cafe.birthday",[0,2],["prop_cake"]),
  sample("cafe.muffin",[2,0,1],["prop_slip","prop_cake"]),
  sample("cafe.receipt",[1,2],["prop_slip"])]

func extra():
 # More than three actions, a repeated target, and no prop after the third action.
 return sample("cafe.takeaway",[2,1,0,1],["prop_parcel","prop_slip"])

func legacy(plays,waypoint):
 var sim=Life.new(false)
 sim.tasks.jobs["0"].jobs=fixtures()
 sim.s.local_jobs["0"]=plays
 if waypoint:sim.s.waypoint["0"]=waypoint
 return sim

func reload_state(sim,options):
 var state=JSON.parse_string(JSON.stringify(sim.s))
 var fresh=Life.new(false)
 fresh.tasks.jobs["0"].jobs=options
 check(fresh.valid(state),"save accepted after editing catalog")
 for key in ["local_jobs","waypoint","job_progress"]:
  if state.has(key):fresh.s[key]=state[key]
 fresh.s.cash=int(state.cash)
 return fresh

func advance(sim):
 var t=sim.tasks
 var point=int(t.job(0).steps[t.stage(0)][0])
 check(t.task_step(sim,0,point),"tap "+str(point))
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"updated progress survives JSON")

func finish(sim):
 var remaining=sim.tasks.job(0).steps.size()-sim.tasks.stage(0)
 for i in remaining:advance(sim)

func test_add_and_reorder():
 var sim=legacy(1,1)
 var edited=fixtures()
 edited.reverse()
 edited.push_front(extra())
 sim=reload_state(sim,edited)
 var t=sim.tasks
 check(t.job(0).id=="cafe.muffin" and t.stage(0)==1,"legacy active ID after reorder")
 check(t.held_model(0)=="prop_slip" and t.cleared(0)==1,"legacy prop and reward history")
 advance(sim)
 check(t.held_model(0)=="prop_cake","second prop")
 edited.push_back(edited.pop_front())
 sim=reload_state(sim,edited)
 t=sim.tasks
 check(t.job(0).id=="cafe.muffin" and t.stage(0)==2,"stable ID in new save")
 finish(sim)
 check(t.cleared(0)==2 and sim.s.cash==508,"first completion")
 check(t.first_time(0) and t.job(0).id not in ["cafe.birthday","cafe.muffin"],"next unseen")
 finish(sim)
 finish(sim)
 check(t.cleared(0)==4 and not t.first_time(0) and sim.s.cash==524,"clear exactly four")
 t.jobs["0"].jobs.reverse()
 for i in 4:finish(sim)
 check(t.done(0)==8 and t.cleared(0)==4 and sim.s.cash==524,"reordering cannot pay again")

func test_replay():
 var sim=legacy(7,1)
 var t=sim.tasks
 var baseline=t.total_jobs()
 t.jobs["0"].jobs.append(extra())
 check(t.count_for(0)==4 and t.total_jobs()==baseline+1,"new task visible in totals")
 check(t.completed()==3 and not t.first_time(0),"replay excluded from first clears")
 check(t.job(0).id=="cafe.muffin" and t.stage(0)==1,"finish started v0.2 replay")
 finish(sim)
 check(sim.s.cash==500 and t.job(0).id=="cafe.takeaway","only new job eligible")
 for prop in ["prop_parcel","prop_slip",""]:
  advance(sim)
  check(t.held_model(0)==prop,"optional carry at intermediate step")
 finish(sim)
 check(t.stage(0)==0 and t.held_model(0)=="" and t.completed()==4,"return empty handed")
 check(sim.s.cash==508 and t.done(0)==9,"one new reward")
 var idle=legacy(7,0)
 idle.tasks.jobs["0"].jobs.append(extra())
 check(idle.tasks.job(0).id=="cafe.takeaway","a new task outranks an unstarted replay")

func test_action_changes():
 var sim=legacy(1,2)
 var changed=fixtures()
 changed[1]=sample("cafe.muffin",[2,1,0,1])
 sim=reload_state(sim,changed)
 check(sim.tasks.stage(0)==1,"keep the common route prefix")
 advance(sim)
 var shorter=fixtures()
 shorter[1]=sample("cafe.muffin",[2,1])
 sim=reload_state(sim,shorter)
 check(sim.tasks.stage(0)==1 and sim.s.cash==500,"shorter task still needs final tap")
 finish(sim)
 check(sim.tasks.cleared(0)==2 and sim.s.cash==508,"shortened task pays once")
 var retired=reload_state(sim,[extra()])
 check(retired.tasks.cleared(0)==0,"retired IDs excluded from display")
 finish(retired)
 var back=reload_state(retired,fixtures())
 check(back.tasks.cleared(0)==2 and back.tasks.job(0).id=="cafe.receipt","restored IDs keep credits")
 var removed=reload_state(legacy(1,2),[sample("cafe.single",[1])])
 check(removed.tasks.stage(0)==0 and removed.tasks.held_model(0)=="","no inherited checkpoint")
 finish(removed)
 check(removed.s.cash==508 and removed.tasks.done(0)==2,"one-step job")
 var bad=removed.s.duplicate(true)
 bad.job_progress["0"].finished.append("cafe.single")
 check(not removed.valid(bad),"reject duplicate credits")
 bad=legacy(2,7).s
 check(not removed.valid(bad),"reject corrupt old waypoint")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 test_add_and_reorder()
 test_replay()
 test_action_changes()
 print("Job extension tests: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends "res://tools/coast_test.gd"

# Optional exhaustive pass after adding storefronts. Stage only the departure.
# Each leg then uses the same steering, lights, traffic and camera as normal play.
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 f.open(g)
 var total=f.guide.NAMES.size()
 g.s.bike=true
 var modes=["walk","run","bike"]
 if args.size()>2:
  if args.size()!=3 or args[2] not in modes:
   quit(2)
   return
  modes=[args[2]]
 for style in modes:
  f.menu(g)
  f.command(g,style)
  for i in total:
   for j in total:
    if i==j:continue
    check(trip(i,j,style),"%s from %d to %d stopped at %s"%[style,i,j,f.point])
    if failed:break
   print(style," from ",i," checked=",checks," failures=",failed)
   await process_frame
   if failed:break
  if failed:break
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("All coast routes: ",checks," checks, failures=",failed)
 quit(mini(failed,1))

func trip(i,j,style):
 var d=f.stage.district
 var start=f.guide.goal(d,i)
 f.point=start
 var goal=f.guide.goal(d,j)
 var across=start.x*goal.x<0.
 var waited=false
 var crossed=false
 f.heading=0.
 f.stage.update(0.,f.point,0.,false,true)
 f.guide.start(g,f,j)
 if f.point!=start or f.guide.destination!=j or f.guide.enter_on_arrival or f.stage.travel!=style:return false
 # Allow for the extra bridge and switchbacks on cross-town walks.
 var limit=4200 if style=="walk" and (i>=20 or j>=20) else 2600
 for step in limit:
  var prev=f.point
  f.tick(g,.06)
  if f.point.distance_to(prev)>.42 or f.stage._blocked(f.point):return false
  if f.mode=="wait":waited=true
  if absf(f.point.x)<6.5:
   if f.mode!="cross" or not waited or f.stage.traffic.blocks(f.point):return false
   crossed=true
  if f.guide.destination<0:
   if g.room>=0 or g.nearest()!=(j if j<15 else -1):return false
   return across==crossed and f.mode=="walk" and f.point.distance_to(goal)<.26
 return false

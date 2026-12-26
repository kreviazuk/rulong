extends "res://tools/coast_stories_test.gd"
# One save through five jobs, a remodel, a visit, a cold restart and a family walk.
const Calls=preload("res://scripts/features/lights/call_book.gd")

func pastime(i,j):
 if not await press("start",i):return false
 if i==1:await capture("hosting_hobby" if host.desk.data.hosting else "hobby")
 if not await press("pick",j):return false
 var room=host.desk.game
 var captured=false
 for n in 340:
  g._process(.05)
  if i==1 and not captured and room.elapsed>.7:
   captured=true
   await capture("hosting_together" if host.desk.data.hosting else "together")
  if room.pick<0:break
 return check(room.pick<0 and (int(host.desk.data.bits)&(1<<i))!=0,"shared activity "+str(i))

func visits():
 g.sim.reward(1,12)
 if not await enter() or not await tap(C+"visits"):return false
 click(250,37)
 click(101,114)
 click(521,299)
 if not check(Calls.active(g.s)==1,"visit Mia"):return false
 for i in 8:g._process(.06)
 await capture("invited")
 click(586,35)
 if not check(host.desk.key=="calls","walk inside"):return false
 await capture("visit")
 if not await press("leave") or not await press("stay"):return false
 var time=g.s.time
 if not await press("start",0) or not await press("pick",1) or not await press("cancel"):return false
 if not check(time==g.s.time and host.desk.data.bits==0,"no payment before finishing"):return false
 if not await pastime(0,0):return false
 if not await tap(C+"back") or not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 g.sim.save()
 coast=null
 host=null
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and Calls.read(g.s).bits==1,"visit survived restart"):return false
 if not await enter() or not await tap(C+"visits"):return false
 click(584,34)
 if not await press("zoom") or not await pastime(1,1) or not await pastime(2,0):return false
 await capture("souvenir")
 if not check(g.s.time==time+60 and host.desk.data.album==1,"one hour and one keepsake"):return false
 if not await tap(C+"back"):return false
 click(398,33)
 click(389,403)
 await capture("keepsakes")
 if not check(host.desk.game.panel=="shelf","keepsake collection"):return false
 click(100,113)
 if not check(host.desk.game.who==1 and host.desk.game.tab==1,"return to the sender"):return false
 click(649,299)
 if not check(Calls.V.N.villa_visitor(g.s)==1,"guest at remodeled villa"):return false
 for i in 8:g._process(.06)
 click(586,36)
 if not check(host.desk.key=="calls" and host.desk.data.bits==0 and host.desk.data.hosting,"host a return visit"):return false
 await capture("hosting")
 if not await pastime(1,0):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 return check(g.sim.valid(g.s),"valid state after visits")

func love_lives():
 if not await tap(C+"residents"):return false
 var desk=host.desk
 var R=g.sim.Lights.Residents
 click(295,39)
 var p=desk.game.seat(R.IDS.find(int(desk.data.order[12]))).get_center()
 click(p.x,p.y)
 if not check(desk.game.love,"open Love Lives"):return false
 await capture("love")
 click(570,395)
 if not check(desk.data.help==g.s.day,"neighbors heard our advice"):return false
 await capture("advice")
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 return true

func lead():
 g.sim.reward(20,18)
 if not family_setup():return false
 if not await enter() or not await tap(C+"hearth"):return false
 await frame()
 click(310,424)
 if not check(host.desk.data.selected=="cSky","control child in Home Life "+str(host.desk.game.world.members.keys())+" / "+host.desk.data.selected):return false
 await capture("family")
 var child=host.desk.data.actors.cSky
 var previous=child.queue.size()
 click(466,424)
 await frame()
 click(920,145)
 if not check(child.queue.size()==previous+1 and child.queue.back()[1]=="5","assign bathroom task to selected child"):return false
 await capture("needs")
 if not await tap(C+"walk"):return false
 var f=host.desk.game
 if not check(f.who==20 and f.kid=="Sky","bring selected child along"):return false
 var dest=f.cell(16).get_center()
 click(dest.x,dest.y)
 click(284,389)
 if not check(coast.mode=="walk" and coast.stroll.age==6,"family on foot"):return false
 if not check(Routes.leader(g.s)==2,"child keeps the lead out of the house"):return false
 for i in [2,1,0]:
  if i!=2 and not await tap(H+"lead:"+str(i)):return false
  for n in 200:
   g._process(.06)
   if Routes.route(g.s).get("relay",[0,0,0,0])[i+1]==Routes.LEG:break
  if not check(Routes.leader(g.s)==i and Routes.route(g.s).relay[i+1]==Routes.LEG,"walked together "+str(i)):return false
  var follower=[null,coast.stroll.escort.adult,coast.stroll.escort.child][i]
  if not check(coast.stage.family.walk_leader==follower,"correct rig leads"):return false
  if i:await capture("lead_"+str(i))
 # The crossing handles its own controls until everyone is on the pavement.
 for step in 210:
  if coast.mode not in ["wait","cross"]:break
  g._process(.06)
 if not await tap(H+"lead:2"):return false
 if not travel():return false
 if not await tap(H+"walk_b"):return false
 await capture("return")
 check("Sky led" in coast.stroll.result,"each family bonus")
 if not await tap(H+"walk_close"):return false
 return check(coast.stage.family.walk_leader==null and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"back at street with valid save")

func exercise():
 await setup()
 if not await preload("res://tools/openhouse_work.gd").exercise(self):return false
 if not await preload("res://tools/openhouse_studio.gd").exercise(self):return false
 if not await visits() or not await love_lives():return false
 return await lead()

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/openhouse_tablet/" if "--tablet" in flags else "res://output/openhouse/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"open house")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast open house: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

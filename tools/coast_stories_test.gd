extends "res://tools/coast_walk_test.gd"
# Real pointer path, including a cold restart and return to the street.

func press(op,v=null):
 await frame()
 var game=host.desk.game
 for b in game.hot:
  if b[1]!=op or b[2]!=v:continue
  if not check(Rect2(0,0,1000,450).encloses(b[0]),"within bounds"):return false
  var p=b[0].get_center()
  click(p.x,p.y)
  return true
 return check(false,"missing "+op+" "+str(v))

func home():
 if not await tap(C+"build"):return false
 var b=host.desk.game
 click(613,423)
 if not check(b.workshop!=null,"new workshop on the floor plan"):return false
 var p=host.origin(g)+Vector2(0,50)
 touch_at(p+b.Art.pos(0),true)
 touch_at(p+b.Art.pos(53),false)
 var btn=b.workshop.option(7).get_center()
 click(btn.x,btn.y)
 await capture("rooms")
 if not check(b.workshop.draft.placed==5,"furnished room preview"):return false
 click(903,34)
 click(911,90)
 click(914,295)
 await capture("yard")
 click(905,416)
 if not check(not host.desk.data.is_empty() and b.plan.cells[0][0]>=8,"yard committed"):return false
 click(202,420)
 click(76,422)
 if not await tap(C+"hearth"):return false
 if not check(host.desk.game.mode=="welcome","preview"):return false
 await frame()
 click(820,324)
 await capture("hearth")
 if not check(host.desk.game.world.plan.owned,"buy cabin"):return false
 if not await tap(C+"stories"):return false
 if not check(host.trail.back().game.suspended,"stories pause family time"):return false
 if not await tap(C+"back"):return false
 if not check(host.desk.key=="hearth" and not host.desk.game.suspended,"home resumed"):return false
 return (await tap(C+"back")) and (await tap(C+"back"))

func later_years():
 # Existing outings, white beach date, wedding and first child.
 g.sim.reward(20,18)
 if not family_setup():return false
 if not await enter() or not await tap(C+"bonds"):return false
 click(910,41)
 click(870,123)
 await capture("parenting")
 if not check(host.desk.game.who==20 and host.desk.game.topic==2,"choose child's routine"):return false
 click(680,255)
 await capture("plan")
 if not check(not host.desk.data.house.is_empty(),"parenting plan"):return false
 if not await tap(C+"back") or not await tap(C+"hearth"):return false
 var room=host.desk.game
 var plan=room.world.plan
 if not check(room.world.members.size()==3,"family under one roof"):return false
 g.s.meals=5
 plan.wear[1]=posmod(-int(g.s.day),4)
 Life.Daily.state(g.sim).skills.cooking=0
 var town=Life.Lights.Town.read(g.s)
 # An urgent kitchen incident must surface ahead of a pending story.
 Life.Daily.benefit(g.sim,{},"coding",12)
 if not room.world.queue(host.desk,"me",6,"bake"):return false
 for t in 380:
  if room.current(host.desk).queue.is_empty():break
  g._process(.05)
 await capture("family")
 if not check(town.events.any(func(c):return c.key=="smoke"),"story from cooking in home"):return false
 var hazard=room.panel.hot.filter(func(b):return b[1]=="incident")
 if not check(hazard.size()==1,"alert projected over the cooker"):return false
 var point=hazard[0][0].get_center()
 click(point.x,point.y)
 await capture("kitchen")
 if not await press("choose",2) or not await press("confirm"):return false
 if not check(plan.wear[1]==0 and town.events.any(func(c):return c.key=="inspect"),"coding unlocked a third choice"):return false
 if not await press("close") or not await tap(C+"back"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 return check(g.sim.valid(g.s),"family after the fire")

func exercise():
 await setup()
 if not await enter():return false
 await capture("directory")
 if not await tap(C+"stories"):return false
 var f=host.desk.game
 var d=host.desk.data
 if not check(d.people.size()==19 and f.tab==2,"town living from first visit"):return false
 await capture("choice")
 var key=d.events[0].key
 if not await press("choose",0):return false
 await capture("confirm")
 if not await tap(C+"back"):return false
 if not check(d.events[0].key==key and f.option==-1,"back leaves decision open"):return false
 if not await press("choose",0) or not await press("confirm"):return false
 if not check(not d.log.is_empty() and not d.events.any(func(c):return c.key==key),"story resolved"):return false
 await capture("result")
 if not await press("close") or not await press("tab",0):return false
 await capture("invite")
 var id=d.invite.who
 if not await press("answer","later") or not await press("close"):return false
 if not await press("tab",1) or not await press("who",id):return false
 await capture("town")
 if not await press("more","bonds"):return false
 if not check(host.desk.game.who==id,"same person"):return false
 await capture("feelings")
 for i in [1,2,3]:
  click(545+i*121,41)
  await capture(["","promise","keepsakes","council"][i])
  check(host.desk.game.tab==i,"relationships tab")
 if not await tap(C+"back") or not await press("tab",3):return false
 await capture("journal")
 if not await tap(C+"back") or not await tap(C+"vitality"):return false
 await capture("health")
 click(797,169)
 if not check(host.desk.data.body.sessions==1,"strength circuit"):return false
 g.sim.hire("barista")
 click(375,33)
 await capture("team")
 click(664,401)
 click(465,397)
 await capture("project")
 if not check(host.desk.data.offices.barista.due>0,"started team project"):return false
 if not await tap(C+"back") or not await home():return false
 if not await tap(C+"back"):return false
 g.back()
 await frame()
 if not check(coast.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"outdoor lifecycle"):return false
 g.sim.advance(1025-int(g.s.time))
 g.sim.save()
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and g.sim.valid(g.s),"reload after time jump"):return false
 if not await enter() or not await tap(C+"stories") or not await press("tab",0):return false
 d=host.desk.data
 if not check(d.invite.who==id and d.invite.later,"deferred invitation restored"):return false
 if not await press("answer","join") or not await press("close"):return false
 if not check(d.invite.is_empty() and g.sim.greet(id)>=3,"kept promise"):return false
 if not await tap(C+"back"):return false
 g.sim.sleep_at(4)
 if not await tap(C+"stories"):return false
 await capture("tomorrow")
 if not check(d.day==2 and not d.invite.is_empty(),"next morning"):return false
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 if not check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"valid restart and next day"):return false
 return await later_years()

func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/stories_tablet/" if "--tablet" in flags else "res://output/stories/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"town stories")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast stories: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

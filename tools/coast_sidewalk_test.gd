extends "res://tools/coast_stories_test.gd"
const E=preload("res://scripts/features/lights/street_events.gd")
const Together=preload("res://scripts/features/lights/hearth_together.gd")

func join_group(a,b):
 var old=coast.point
 if not await press("find",a):return false
 if not check(coast.point==old and coast.guide.destination==E.T.person(E.T.read(g.s),a).at,"real walk to group"):return false
 for i in 3400:
  if coast.guide.destination<0:break
  g._process(.066)
 if not check(coast.guide.destination<0 and g.room<0 and g.page==coast.PAGE,"street arrival"):return false
 for i in 2400:
  g._process(.065)
  if coast.neighbors.paired(a)==b:break
 for i in 16:g._process(.04)
 var action=coast.primary(g)
 var id=int(action.get_slice(":",1))
 if not check(action.begins_with("neighbor:") and id in [a,b] and coast.neighbors.paired(a)==b,"reach duo "+str([action,a,b,coast.point,coast.neighbors.paths[a].pos,coast.neighbors.paths[b].pos])):return false
 if not check(coast.neighbors.label(id).begins_with("Join "),"pair action"):return false
 await capture("friends" if not E.pending(E.read(g.s)) else "reunion")
 if not await tap(H+action):return false
 return check(host.desk.key=="sidewalk","two-person invitation")

func leave_menu():
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 return check(g.page==coast.PAGE,"street after menu")

func projects():
 await setup()
 g.sim.extension_state("seasons").seed=29
 if not await enter() or not await tap(C+"stories") or not await press("tab",4):return false
 var groups=E.groups(g.s)
 if not check(not groups.is_empty(),"new friendships available on day one"):return false
 var a=groups[0]
 var b=E.live(g.s,a)
 if not await press("focus",a):return false
 await capture("circles")
 if not await press("album") or not await tap(C+"back"):return false
 if not check(not host.desk.game.street.album and host.desk.key=="stories","back leaves album"):return false
 if not await join_group(a,b):return false
 if not await tap(C+"back") or not check(not host.opened and g.page==coast.PAGE,"direct dismissal"):return false
 if not await tap(H+coast.primary(g)):return false
 var card=host.desk.game
 if not check(card.page=="roles","arrange jobs"):return false
 await capture("jobs")
 var pref=E.preferences(g.s,a,b)
 for i in 2:
  if not await press("swap",i*3+pref[i]):return false
 if not check(E.matches(g.s,a,b,card.roles)==2,"everyone happy"):return false
 await capture("match")
 var before=g.s.time
 if not await press("start"):return false
 if not check(E.pending(E.read(g.s)) and g.s.time==before+20,"book the pop-up"):return false
 await capture("booked")
 if not await press("leave"):return false
 if not check(not host.opened and g.sim.valid(g.s),"return to street with plans"):return false
 g.sim.sleep_at(3)
 coast=null
 host=null
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and E.pending(E.read(g.s)),"cold resume, plan intact"):return false
 if not await enter() or not await tap(C+"stories") or not await press("tab",4):return false
 if not await press("wait",600) or not await tap(C+"back"):return false
 if not check(g.s.time==480,"cancel waiting"):return false
 if not await press("wait",600) or not await press("later"):return false
 if not check(E.reunion(g.s,a,b) and E.groups(g.s)[0]==a,"opening day at ten"):return false
 await capture("today")
 if not await join_group(a,b):return false
 if not check(host.desk.game.page=="opening","same group, new choice"):return false
 await capture("opening")
 var money=g.s.cash
 if not await press("open",2):return false
 await capture("split")
 if not check(g.s.cash==money+18 and E.read(g.s).end==2,"earned once"):return false
 if not await press("talk") or not check(g.page!=host.PAGE and not host.opened,"return to individual talk"):return false
 g.back()
 if not check(g.page==coast.PAGE,"street again"):return false
 if not await enter() or not await tap(C+"stories") or not await press("tab",4) or not await press("album"):return false
 await capture("passport")
 if not check(host.desk.game.street.count(E.read(g.s))==1,"one stamp"):return false
 if not await press("recall",int(E.read(g.s).at)):return false
 await capture("postcard")
 if not await press("recall",-1):return false
 return await tap(C+"back") and await leave_menu()

func together():
 if not await enter() or not await tap(C+"hearth"):return false
 await frame()
 click(820,324)
 if not check(host.desk.game.world.plan.owned,"bought house"):return false
 if not await leave_menu():return false
 g.sim.reward(20,18)
 if not family_setup():return false
 g.s.energy=88
 g.sim.Daily.state(g.sim).needs=g.sim.Daily.DEFAULT.duplicate()
 if not await enter() or not await tap(C+"hearth"):return false
 var room=host.desk.game
 var d=host.desk.data
 d.speed=1
 for key in d.actors:
  d.actors[key].free=key=="p20"
  d.actors[key].queue.clear()
  d.actors[key].progress=0
 d.actors.p20.needs=[80,90,80,80,18,75]
 for i in 92:g._process(.05)
 await frame()
 click(241,18)
 if not check(room.stage.zoomed,"follow conversation"):return false
 var pair=Together.current(d)
 if not check(Together.ready(room.world,pair) and pair.to=="me" and pair.progress<0,"invitation, waiting for consent "+str(pair)):return false
 await capture("invitation")
 var hit=room.panel.hot.filter(func(btn):return btn[1]=="together" and btn[2]==true)
 if not check(hit.size()==1,"join button"):return false
 var p=hit[0][0].get_center()
 click(p.x,p.y)
 if not check(pair.progress>=0,"accepted"):return false
 for i in 30:g._process(.05)
 await capture("answer")
 for i in 39:g._process(.05)
 await capture("reply")
 for i in 70:g._process(.05)
 if not check(Together.current(d).is_empty() and g.sim.valid(g.s),"together finished"):return false
 if not check(d.log.any(func(l):return l.contains(Together.ACTIVITIES[pair.kind][0])),"story in log"):return false
 return await leave_menu()

func exercise():
 return (await projects()) and (await together())
func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/sidewalk_tablet/" if "--tablet" in flags else "res://output/sidewalk/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"street life")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast street life: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

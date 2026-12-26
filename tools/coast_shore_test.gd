extends "res://tools/coast_openhouse_test.gd"

# One isolated life from a new shop to a second generation. Use the real
# directory, coast, overnight settlement and a cold restart after handover.
const F=preload("res://scripts/features/lights/forecast.gd")
const Fund=preload("res://scripts/features/lights/bequest.gd")

func new_neighbors():
 if not await enter():return false
 await capture("directory")
 if not await tap(C+"shopfront") or not await preload("res://tools/shore_shopfront.gd").exercise(self):return false
 if not await tap(C+"back") or not await tap(C+"moving"):return false
 if not await preload("res://tools/shore_moving.gd").exercise(self):return false
 if not await press("visit"):return false
 click(521,299)
 for i in 7:g._process(.06)
 await frame()
 click(584,34)
 if not check(host.desk.key=="calls","step into the new home"):return false
 await capture("moving_home")
 for i in 3:
  if not await tap(C+"back"):return false
 return check(host.desk.key=="","return to directory")

func sky_game():
 if not await tap(C+"forecast") or not await press("day",2):return false
 if not await press("barrel"):return false
 await capture("forecast")
 if not await press("day",0):return false
 var early=g.s.time
 if not await press("wait") or not check(g.s.time==early,"confirm first"):return false
 if not await press("wait") or not check(g.s.time==810 and g.sim.weather()=="Breezy","wind picks up"):return false
 var money=g.s.cash
 if not await press("watch"):return false
 await frame()
 var watch=coast.sky_watch
 if not check(coast.mode=="sky_watch" and watch.kind==1,"observe real sky"):return false
 for i in 3:
  for t in 120:
   if watch.freeze<=0. and watch.inside(g.view):break
   g._process(.03125)
  if not await tap(H+"snap"):return false
  if i==0:
   for t in 21:g._process(.04)
   await capture("watch")
 await capture("watch_result")
 if not check(watch.hits()==3 and g.s.cash==money+10 and g.s.time==825,"wind observation"):return false
 if not await tap(H+"watch_exit") or not await enter():return false
 if not await tap(C+"forecast") or not await press("journal"):return false
 await capture("journal")
 if not await tap(C+"back") or not await tap(C+"back"):return false
 g.back()
 # Compare weather on the same street, returning the live date afterwards.
 var old=[g.s.day,g.s.time]
 for day in [3,4,24]:
  g.s.day=day
  g.s.time=480.
  await frame()
  var field=coast.stage.shower
  if not check(field.visible==(day!=4) and coast.stage.rain==(day==3),"outdoor sky "+str(day)):return false
  await capture({3:"rain",4:"clouds",24:"snow"}[day])
 g.s.day=old[0]
 g.s.time=old[1]
 await frame()
 return true

func nursery():
 g.sim.reward(20,18)
 if not family_setup():return false
 if not await enter() or not await tap(C+"hearth"):return false
 await frame()
 click(853,316)
 if not check(host.desk.game.world.plan.owned,"new house"):return false
 if not await tap(C+"back") or not await tap(C+"pets"):return false
 if not await preload("res://tools/shore_pets.gd").exercise(self):return false
 if not await tap(C+"back") or not await tap(C+"hearth"):return false
 await frame()
 if not check(host.desk.game.stage.party.little!=null,"baby at home"):return false
 await capture("pets_home")
 return await tap(C+"back")

func handover():
 g.s.cash+=500
 if not await tap(C+"bequest"):return false
 if not await press("amount",2) or not await press("transfer",1) or not await press("rate",1):return false
 await capture("savings")
 if not await press("tab",1) or not await press("staged",true):return false
 await capture("will")
 if not await press("album",0):return false
 if not check(g.venues.daily.mode=="legacy","review before handover"):return false
 var before=int(g.s.bank)
 var local=g.sim.local
 g.sim.local=false
 for i in 110:
  if Fund.Daily.age(g.s)>=70:break
  if not g.sim.sleep_at(4):return false
 g.sim.local=local
 if not await tap(T+"pass"):return false
 await capture("inherit")
 if not await tap(T+"inherit"):return false
 if not check(Fund.Daily.name_of(g.s)=="Sky" and g.s.bank==before+34,"first installment"):return false
 coast=null
 host=null
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and Fund.read(g.s).left==66,"new generation from disk"):return false
 if not g.sim.sleep_at(4) or not g.sim.sleep_at(4):return false
 if not await enter() or not await tap(C+"bequest") or not await press("tab",2):return false
 await capture("inherit_paid")
 var business=g.s.extensions.lights.business
 return check(g.s.bank==before+100 and business.stores.size()==1 and g.sim.valid(g.s),"three deposits and one shop")

func exercise():
 await setup()
 if not await new_neighbors():return false
 if not await sky_game():return false
 if not await nursery():return false
 return await handover()
func run():
 var flags=OS.get_cmdline_user_args()
 if not ("--smoke" in flags and "--coast" in flags):
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 out="res://output/shore_tablet/" if "--tablet" in flags else "res://output/shore/"
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
 check(await exercise(),"shore life")
 coast=null
 host=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast shore life: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

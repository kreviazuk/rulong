extends "res://tools/coast_test.gd"

# Exercise the production nearby action, not the directory shortcuts. The
# walking suite covers geometry; here each visit begins at the exact threshold.
const Slots=preload("res://scripts/features/life_slots.gd")
const Position=preload("res://scripts/features/coast_position.gd")
const KEYS=["ranch","drive","metro","cinema","cases","hearth","build","journal",
 "festival","foodtruck","grooming","camp","craft","islet","league","forecast","marina"]
const PREFIX="harbor:"
var lights
var harbor

func launch():
 g=load("res://main.tscn").instantiate()
 g.sim=Slots.new(slot).open_life()
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 lights=g.venues.lights
 harbor=f.stage.district.harbor
 for i in 3:await frame()
 check(g.testing and g.sim.local and g.sim.path==slot and g.sim.is_solo(),"isolated life")
 check(g.page==f.PAGE and f.active and f.mode=="walk","street loaded")

func unload():
 if lights.opened:lights.release(g)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame

func street():
 return g.page==f.PAGE and f.mode=="walk" and not lights.opened and not g.venues.social33.busy() \
  and not g.workshop.busy() and g.quest.groom.activity==null and g.room<0

func views():
 var ids=[]
 for node in root.find_children("*","SubViewport",true,false):ids.append(node.get_instance_id())
 ids.sort()
 return ids

func checkpoint(key):
 g.sim.save()
 check(g.sim.saved and g.sim.valid(g.s),key+" valid live save")
 var file=JSON.parse_string(FileAccess.get_file_as_string(slot))
 if not file is Dictionary or not file.get("state") is Dictionary:
  check(false,key+" save readable")
  return
 check(g.sim.valid(file.state),key+" valid disk round trip")
 var pose=file.state.extensions.get(Position.KEY,{}).get("street",[])
 check(pose.size()==3 and Vector2(pose[0],pose[1]).distance_to(harbor.doors[key])<.01,key+" exterior saved")

func active_at(key):
 var market=g.venues.festival
 match key:
  "festival":return g.page==market.PAGE and market.sim==g.sim and market.id=="" and market.source=="street"
  "foodtruck":return g.page==market.PAGE and market.id=="night" and g.workshop.truck!=null
  "grooming":return g.page==g.quest.groom.PAGE and g.quest.groom.activity!=null
  "camp":return g.page==g.venues.camp.PAGE and g.venues.camp.mode=="friends"
  "journal":return g.venues.social33.journal.page=="camera" and is_instance_valid(g.venues.social33.journal.canvas)
 return g.page==lights.PAGE and lights.opened and lights.desk.key==key and lights.desk.game!=null

func metro_button(op,value=null):
 await frame()
 for button in lights.desk.game.hot:
  if button[1]==op and button[2]==value:
   var p=lights.origin(g)+Vector2(0,50)+button[0].get_center()
   touch(2,p,true)
   touch(2,p,false)
   return
 check(false,"Metro control "+op)

func nested(key):
 var original=lights.desk
 var inner=""
 match key:
  "metro":
   inner="cinema"
   await metro_button("walk",1)
   for i in 75:g._process(.05)
   check(original.game.available(),"Metro walk to cinema")
   await metro_button("enter")
  "ranch","build":
   inner="trails" if key=="ranch" else "interior"
   await tap(lights.C+inner)
  "cases":
   await tap(lights.C+"mystery:street")
   check(g.quest.mystery.page=="desk","detective notebook")
   g.back()
   await frame()
   check(g.quest.mystery.page=="" and lights.desk==original,"notebook returns to the agency")
   return
  _:return
 for i in 3:await frame()
 check(lights.desk.key==inner and lights.trail.back()==original,key+" opens "+inner)
 if lights.desk.key!=inner:return
 if key=="metro":
  check(original.game.room.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"market suspended")
 if key=="ranch":check(lights.desk.game.phase=="select","horse and mountain bike selection")
 g.back()
 for i in 3:await frame()
 check(lights.desk==original and lights.opened and active_at(key),key+" parent resumed")
 if key=="metro" and lights.desk==original:
  check(original.game.room.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"market visible again")

func leave():
 if lights.opened:await tap(lights.C+"back")
 else:g.back()
 for i in 3:await frame()

func visit(key):
 var pos=harbor.doors[key]
 f.point=pos
 if key=="grooming":
  g.s.bike=true
  g.s.ride_on=true
  f._travel(g)
  check(f.stage.travel=="bike","arrive at salon by bike")
 harbor.frame(f,key)
 f.stage.update(0.,pos,f.heading,false,true)
 await frame()
 var expected=PREFIX+key
 check(f.action(g)==expected,key+" nearby action at door")
 var before=views()
 var lens=Vector3(f.stage.orbit,f.stage.elevation,f.stage.zoom)
 var heading=f.heading
 var cash=g.s.cash
 await tap(C+expected)
 for i in 3:await frame()
 check(active_at(key),key+" live activity")
 if key=="grooming":check(not g.cycling() and f.stage.travel=="walk","park only on entry")
 if not active_at(key):return
 if key!="journal":
  check(f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,key+" street frozen")
 checkpoint(key)
 await nested(key)
 await leave()
 check(street() and g.ui.visible,key+" returns to street")
 check(f.point.is_equal_approx(pos) and is_equal_approx(f.heading,heading),key+" original position and facing")
 check(lens.is_equal_approx(Vector3(f.stage.orbit,f.stage.elevation,f.stage.zoom)),key+" original camera")
 check(g.s.cash==cash and g.sim.valid(g.s),key+" no charge on preview")
 check(lights.trail.is_empty() and lights.desk.game==null and g.venues.festival.sim==null,key+" releases host")
 check(f.stage.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED and views()==before,key+" returns all viewports")
 check(g.tap_id<0 and f.action(g)==expected,key+" input restored")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 seed(3417)
 slot="user://qa-harbor-entry-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=Slots.new(slot)
 for path in [files.primary,files.other,files.selector]:
  for suffix in ["",".bak",".writing"]:
   if FileAccess.file_exists(path+suffix):
    quit(2)
    return
 await launch()
 check(harbor.doors.size()==KEYS.size() and harbor.doors.has_all(KEYS),"all 17 entrances")
 for key in KEYS+["unknown"]:
  g.activate(C+PREFIX+key)
  check(street() and f.point==f.STOPS[0][1],key+" stale action rejected at cafe")
 var visited=0
 for key in KEYS:
  if not harbor.doors.has(key) or not street():break
  await visit(key)
  visited+=1
 check(visited==KEYS.size(),"all doors visited")
 await unload()
 if failed==0:
  await launch()
  check(g.sim.source=="primary" and street() and f.point.distance_to(harbor.doors[KEYS.back()])<.01,"cold start at last pier door")
  await unload()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
 print("Harbor entrances: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

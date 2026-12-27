extends "res://tools/bay32/seasons/fixture.gd"

# Run with -- --smoke --coast. --auto plays the same shortcuts and exits.
const SAMPLES=[[1,480],[3,710],[3,725],[3,1050],[3,1143],[24,480],[22,1230]]
const BREEZY_DAYS=[2,12,15,26]
var sample_index=-1
var breeze_index=-1
var camera_index=0
var quiet=false
var closing=false
var linked
var controls

class Controls extends Node:
 var host
 var suspended=false
 func _input(event):
  if not suspended:host.handle(event)
 func _process(dt):
  if not suspended:host.step(dt)
 func _notification(what):
  if host==null or host.closing:return
  if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
   suspended=true
   host.g.clear_inputs()
   host.module.suspend()
  elif what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
   suspended=false
   host.module.resume()
  elif what==NOTIFICATION_WM_CLOSE_REQUEST:
   host.module.release()

func run():
 if not boot():return
 var auto="--auto" in OS.get_cmdline_user_args()
 viewpoint(CAFE)
 link()
 advance()
 print("1-4 seasons / 5 seasonal breezes / T hour / V rain or snow / F forecast sample / 0 reset")
 print("C viewpoint (fifth: north) / J reduced motion / G quality / L language / Esc exit")
 print("WASD move / QE orbit / drag and wheel / H scenic")
 controls=Controls.new()
 controls.host=self
 root.add_child(controls)
 controls.set_process(not auto)
 controls.set_process_input(not auto)
 title()
 if auto:await auto_walk()

func link():
 if linked==f.stage:return
 module.release()
 linked=f.stage
 if is_instance_valid(linked):
  module.attach(g,f)
  module.set_reduced_motion(quiet)

func step(dt):
 if closing:return
 g._process(dt)
 link()
 if is_instance_valid(linked) and g.page==f.PAGE:module.tick(g,f,minf(dt,.067))

func title():
 var state=module.stats().state
 var lang=g.language
 var place=["Café","Coast Avenue","Pine Ridge","Bay Airport","North"][camera_index]
 # The Chinese command "Clear" refers to clearing a selection.
 var weather="Sunny" if lang.chinese and state.weather=="Clear" else state.weather
 var keys=[lang.display("Maple Bay"),"1-4 "+lang.display(Climate.SEASONS[state.season]),"5 "+lang.display("Breezy"),
  "T %02d:%02d"%[int(state.minutes)/60,int(state.minutes)%60],"V "+lang.display(weather),
  "F "+lang.display("Forecast"),"C "+lang.display(place),"J "+lang.display("Low motion" if quiet else "Normal"),
  "G "+lang.display(f.hud.LEVEL[f.quality]),"L "+lang.next_label(),"0 "+lang.display("Reset"),"Esc"]
 root.title="   ·   ".join(keys)

func handle(event):
 if closing:return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_ESCAPE:
   finish()
   return
  if g.page==f.PAGE and f.mode in ["walk","photo"] and shortcut(event.keycode):
   advance()
   title()
   return
 # Keep the game's own stick, tap, camera, map and menus. Release before
 # the stock video options can replace the viewport from a click.
 if f.mode=="options" and not (event is InputEventMouseMotion):
  module.release()
  linked=null
 g._input(event)
 link()

func shortcut(key):
 match key:
  KEY_1,KEY_2,KEY_3,KEY_4:preview(key-KEY_1,1,false)
  KEY_5:
   breeze_index=(breeze_index+1)%BREEZY_DAYS.size()
   sample(BREEZY_DAYS[breeze_index],630)
  KEY_T,KEY_V:
   if not g.sky.preview:preview(Climate.season(g.s.day),1,false)
   if key==KEY_T:g.sky.period=(g.sky.period+1)%4
   else:g.sky.wet=not g.sky.wet
  KEY_F:
   sample_index=(sample_index+1)%SAMPLES.size()
   sample(SAMPLES[sample_index][0],SAMPLES[sample_index][1])
  KEY_0:
   sample(initial.day,initial.time)
   sample_index=-1
   breeze_index=-1
   camera_index=0
   viewpoint(CAFE)
  KEY_C:
   camera_index=(camera_index+1)%LOOKOUTS.size()
   viewpoint(LOOKOUTS[camera_index])
  KEY_J:
   quiet=not quiet
   module.set_reduced_motion(quiet)
  KEY_G:
   rebuild((f.quality+1)%3)
   link()
  KEY_L:g.toggle_language()
  _:return false
 return true

func press_key(key,down=true):
 var e=InputEventKey.new()
 e.keycode=key
 e.pressed=down
 controls._input(e)

func auto_walk():
 var start=f.point
 press_key(KEY_Q)
 press_key(KEY_D)
 for i in 8:step(.05)
 press_key(KEY_D,false)
 press_key(KEY_Q,false)
 check(f.point.distance_to(start)>.2 and f.stage.orbit!=CAFE[1],"live movement and orbit")
 for k in [KEY_1,KEY_2,KEY_3,KEY_4]:
  press_key(k)
  step(.05)
  check(module.stats().state.season==k-KEY_1,"preview via keyboard")
 press_key(KEY_V)
 check(f.stage.front==2,"snow preview")
 press_key(KEY_T)
 check(f.stage.hours==1,"sunset")
 press_key(KEY_T)
 step(.05)
 var lit=false
 for pair in f.stage.lights:
  if pair[0].visible and pair[0].light_energy>0.:
   lit=true
   break
 check(camera_index==0 and f.stage.hours==2 and lit,"cafe street lamps remain lit in a night preview")
 for i in 3:press_key(KEY_C)
 check(f.point==WEST[0],"west coast")
 for i in 3:press_key(KEY_F)
 check(module.stats().feedback.rainbow,"after the shower")
 press_key(KEY_F)
 for i in 85:step(.05)
 press_key(KEY_J)
 check(module.stats().state.reduced_motion,"gentle mode")
 press_key(KEY_L)
 check(g.language.chinese and root.title.contains(g.language.display("Forecast")),"localized forecast")
 press_key(KEY_L)
 var before=module.stats().clock
 press_key(KEY_W)
 controls.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 controls._process(.05)
 check(g.held.is_empty() and module.stats().clock==before,"background clears movement")
 controls.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 for i in 3:
  press_key(KEY_G)
  await process_frame
  check(module.stats().state.quality==f.quality and module.stats().attached,"quality and re-entry")
 press_key(KEY_J)
 press_key(KEY_C)
 check(f.point==NORTH[0] and not quiet,"north end with motion")
 var field=f.stage.shower.multimesh
 var original=f.stage.shower.material_override
 for i in 4:
  press_key(KEY_5)
  step(.05)
  var state=module.stats().state
  check(not state.preview and state.weather=="Breezy" and state.season==i and state.minutes==630,"forecast breeze "+str(i))
  check(f.stage.front==4+i and f.stage.shower.multimesh==field and f.stage.shower.material_override!=original,"seasonal wind uses the native shower")
 press_key(KEY_0)
 check(g.s.day==initial.day and g.s.time==initial.time and not g.sky.preview and not g.sim.local,"return to the original date")
 check(f.point==CAFE[0] and f.stage.shower.material_override==original and breeze_index==-1,"reset after wind")
 check(root.title.contains("V Clear"),"English clear sky")
 press_key(KEY_L)
 check(g.language.chinese and root.title.contains("V "+g.language.display("Sunny")),"Chinese clear sky")
 press_key(KEY_L)
 press_key(KEY_ESCAPE)

func finish():
 if closing:return
 closing=true
 controls.queue_free()
 await shutdown("Seasons play")

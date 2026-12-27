extends "res://scripts/features/lights/hearth.gd"

# Home Life retains its original recipe shortcuts. The extra station
# uses that same live queue, including the job already at the front.
const Kitchen=preload("res://scripts/features/bay33/kitchen/main.gd")
const MODE="cook_along"
var checkpoints={}

func command(h,op,value=null):
 if mode==MODE or suspended:return
 if op!="kitchen33":return super.command(h,op,value)
 if mode not in ["use","queue"]:return
 var first=current(h).queue
 var from_queue=value==""
 if from_queue and (first.is_empty() or first[0][1] not in Cook.RECIPES):return
 var target=int(first[0][0]) if from_queue else pick
 if target<0 or target>=world.plan.cells.size():return
 var dish=first[0][1] if from_queue else value
 if dish not in Cook.RECIPES or int(world.plan.cells[target][1]) not in Kitchen.A.info(dish)[0]:return
 var draft=checkpoints.get(h.data.selected,{})
 if from_queue and not draft.is_empty() and is_same(first[0],draft.job):
  dish=draft.session.dish
 else:draft={}
 kitchen=Kitchen.new()
 kitchen.configure(target,dish,from_queue,draft)
 kitchen.start(h)
 kitchen.mount(h,root)
 mode=MODE
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func close_kitchen(h,next):
 if mode!=MODE:return
 var draft=kitchen.checkpoint(h)
 if not draft.is_empty():checkpoints[kitchen.chef]=draft
 elif kitchen.served:checkpoints.erase(kitchen.chef)
 kitchen.release()
 kitchen=null
 level=int(current(h).cell)/54
 floor_follow=true
 change(next)
 refresh(h,0.)

func tick(h,dt):
 if mode!=MODE:return super.tick(h,dt)
 if not suspended:kitchen.tick(h,dt)

func draw(h):
 if mode==MODE:return kitchen.draw(h)
 super.draw(h)
 if mode not in ["queue","use"]:return
 # Only offer the 3D station where the existing cook action is allowed.
 # Keep the original quick recipe and its hit box intact.
 for button in panel.hot:
  if button[1]!="cook":continue
  var title="3D Kitchen"
  if root.language.chinese:title="3D "+String(Kitchen.Hud.ZH.get_message("Cook along"))
  var draft=checkpoints.get(h.data.selected,{})
  var jobs=current(h).queue
  if mode=="queue" and not draft.is_empty() and not jobs.is_empty() and is_same(jobs.front(),draft.job):
   var dish=draft.session.recipe.name
   if root.language.chinese:dish=String(Kitchen.Hud.ZH.get_message(dish))
   title+="  ·  "+dish
  panel.button(h,18,54,304,50,title,"kitchen33",button[2],panel.SEA,18)
  break

func input(h,kind,p):
 if mode!=MODE:return super.input(h,kind,p)
 if not suspended:kitchen.input(h,kind,p)

func capture_input(g,e):
 if mode!=MODE or not (e is InputEventKey):return false
 var lights=g.venues.lights
 if not lights.opened or lights.desk.game!=self or g.page!=lights.PAGE:return false
 if e.pressed and not e.echo and not suspended:
  if e.keycode in [KEY_ESCAPE,KEY_B]:back(lights.desk)
  else:kitchen.key(lights.desk,e.keycode)
 return true

func back(h):
 if mode!=MODE:return super.back(h)
 if not suspended:kitchen.command(h,"back")
 return true

func suspend(h):
 if mode==MODE:kitchen.suspend()
 super.suspend(h)

func refocus():
 if mode!=MODE:return super.refocus()
 suspended=false
 kitchen.resume()

func resume(h):
 # Returning from Life Stories should not reset an unfinished recipe.
 if mode==MODE:refocus()
 else:super.resume(h)

func release():
 if kitchen is Kitchen:kitchen.release()
 kitchen=null
 checkpoints.clear()
 super.release()

extends "res://scripts/features/lights/hearth.gd"

# Preview adapter for the unmodified 0.32 Desk. Keep the live Home Life
# instance's simulation, pick buffers, camera and view. Only replace the
# Cook along dispatch. This is also the integration seam for the real host.
const Kitchen=preload("res://scripts/features/bay33/kitchen/main.gd")
const MODE="cook_along"
var checkpoints={}

static func install(g):
 var desk=g.venues.lights.desk
 if desk.key!="hearth" or not desk.game:return null
 if desk.game.has_method("close_kitchen"):return desk.game
 var home=new()
 for key in ["world","stage","panel","root","level","mode","pick","partner","page","priority",
   "floor_follow","brush","moving","undo","suspended","pairs","kitchen"]:
  home.set(key,desk.game.get(key))
 desk.game=home
 g.venues.inputs.push_front(home)
 return home

func command(h,op,value=null):
 if mode==MODE or suspended:return
 if op!="cook":return super.command(h,op,value)
 if mode not in ["use","queue"]:return
 var first=current(h).queue
 var from_queue=value==""
 if from_queue and (first.is_empty() or first[0][1] not in Cook.RECIPES):return
 var target=int(first[0][0]) if from_queue else pick
 var dish=first[0][1] if from_queue else value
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
 # The underlying stove job is shared by three dishes. While its original
 # queue entry survives, label the existing resume button with the variant.
 if mode!="queue" or not checkpoints.has(h.data.selected):return
 var draft=checkpoints[h.data.selected]
 if current(h).queue.is_empty() or not is_same(current(h).queue.front(),draft.job):return
 if draft.session.dish==draft.session.recipe.base:return
 for button in panel.hot:
  if button[1]!="cook":continue
  var box=button[0]
  var title="Cook along"
  var dish=draft.session.recipe.name
  if root.language.chinese:
   title=String(Kitchen.Hud.ZH.get_message(title))
   dish=String(Kitchen.Hud.ZH.get_message(dish))
  h.btn(box.position.x,box.position.y,box.size.x,box.size.y,title+"   ·   "+dish,panel.GOLD,panel.INK,18)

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
 if is_instance_valid(root):root.venues.inputs.erase(self)
 super.release()

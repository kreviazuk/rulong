extends RefCounted

# The pet studio borrows its own screen. The detective notebook and Word
# Hunt temporarily cover their existing pages, which remain on the stack.
const Bridge=preload("grooming/bridge.gd")
const Mystery=preload("mystery/main.gd")
const Hunt=preload("wordhunt/main.gd")
const Save=preload("save.gd")
var groom
var mystery=Mystery.new()
var hunt
var pauses={}

func attach(g):
 if not is_instance_valid(groom):
  groom=Bridge.new()
  groom.attach(g)
 _sync(g,g.venues.coast)

func _sync(g,f):
 if not mystery._same_life(g,f):
  if not mystery.attach(g,f):return false
  mystery.persist=func(d):return Save.commit(g,Mystery.Book.KEY,d)
  if not pauses.is_empty():mystery.suspend()
 return true

func open(g,f,key,from_pier=false):
 if not g.sim.is_solo() or not f.active or g.page!=f.PAGE or f.mode!="walk" or not pauses.is_empty():return
 if f.stroll.active() or f.commons.on_site or f.guide.destination>=0 or g.venues.lights.opened:return
 match key:
  "grooming":
   if f.companions.open(g,f,"pets") and not groom.open(g,from_pier):g.notice("Finish your outing first.")
  "mystery":
   var lights=g.venues.lights
   g.venues.daily.open(g)
   lights.open(g)
   lights.command(g,"explore")
   lights.command(g,"cases")
   cases(g)
  "wordhunt":
   if f.nearby()=="word_park":arrive(g,f)
   else:f.guide.start(g,f,f.guide.WORD_PARK,false,"quest:wordhunt")

func arrive(g,f):
 if g.page!=f.PAGE or f.mode!="walk" or f.nearby()!="word_park":return
 f.command(g,"word_park")
 var park=g.venues.word_park
 if g.page!=park.PAGE:return
 park.preview(g,park.level,park.book.missed_count>0)
 start_hunt(g)

func start_hunt(g):
 var park=g.venues.word_park
 if g.page!=park.PAGE or park.mode!="preview" or not g.sim.is_solo():return
 if hunt or mystery.page!="" or not pauses.is_empty():return
 hunt=Hunt.new()
 hunt.start(g)
 if not hunt.mount(g,g):_close_hunt(g)
 g.ui.queue_redraw()

func _close_hunt(g):
 if not hunt:return
 hunt.release()
 hunt=null
 g.clear_inputs()
 g.ui.queue_redraw()

func case_button(g):
 var desk=g.venues.lights
 if not g.sim.is_solo() or not is_instance_valid(groom):return
 g.button(343,2,189,44,mystery.ui.t(g,"Street cases"),desk.C+"mystery:street",g.GOLD,"compass",17,true)

func cases(g):
 var f=g.venues.coast
 if not Mystery.Street.office(g) or not _sync(g,f):return
 mystery.open(g,f,{})

func nearby(g,f):
 return mystery.nearby(g,f)

func command(g,f,op):
 if op=="grooming:open":
  if is_instance_valid(groom):groom.open(g)
  return true
 if not op.begins_with("mystery:site:"):return false
 mystery.activate(g,f,op)
 return true

func back(g):
 if hunt:
  if not hunt.paused:hunt.back()
  return true
 return mystery.back(g,g.venues.coast)

func capture_input(g,e):
 if hunt:
  hunt.capture_input(g,g.venues.coast,e)
  return true
 return mystery.capture_input(g,g.venues.coast,e)

func draw(g):
 if hunt:
  hunt.draw(g)
  return true
 return mystery.draw(g,g.venues.coast)

func tick(g,dt):
 if not is_instance_valid(groom):return false
 if hunt:
  if g.page!=g.venues.word_park.PAGE or g.sim!=hunt._life or hunt.leaving:_close_hunt(g)
  else:hunt.tick(g,dt)
  return true
 var f=g.venues.coast
 return _sync(g,f) and mystery.tick(g,f,dt)

func suspend(what):
 if not is_instance_valid(groom):return
 groom._pause(what,true)
 pauses[what]=true
 if hunt:hunt.suspend()
 mystery.suspend()

func resume(what):
 var reason=Node.NOTIFICATION_APPLICATION_PAUSED if what==Node.NOTIFICATION_APPLICATION_RESUMED else Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT
 if what==0:pauses.clear()
 else:pauses.erase(reason)
 if is_instance_valid(groom):groom._pause(reason,false)
 if not pauses.is_empty():return
 if hunt:hunt.resume()
 mystery.resume()

func release(g):
 _close_hunt(g)
 mystery.release()
 pauses.clear()
 if is_instance_valid(groom):groom.detach()
 groom=null

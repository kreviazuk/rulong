extends RefCounted

const Book=preload("res://scripts/features/dive_book.gd")
const Stage=preload("res://scripts/features/dive_stage.gd")
const UI=preload("res://scripts/features/dive_ui.gd")
const PAGE="screen/dive"
const NOTE=["May this brass compass always lead you home.","May this brass compass always show you the way home."]
var stage=Stage.new()
var mode=""
var zone=-1
var selected=-1
var target=-1
var translated=false
var practice=false
var message=""
var flash=0.
var water=Rect2()
var backdrop

func register(v):
 v.dive=self
 v.add_screen(Book.KEY,draw,back,command)

func here(g):
 var c=g.venues.coast
 return c.guide.destination<0 and g.venues.pastimes.location(g,"fish")

func open(g):
 var p=g.venues.pastimes
 if g.page!=p.PAGE or not g.sim.is_solo() or p.fishing or p.mode not in ["fish","hub"]:return
 var c=g.venues.coast
 if not c.active or c.mode not in ["walk","home"]:return
 backdrop=c.home.stage if c.mode=="home" else c.stage
 if is_instance_valid(backdrop):backdrop.set_rendering(false)
 zone=-1
 translated=false
 if p.mode=="fish" and here(g):swim(g,Book.start_zone(g.s))
 else:album(g)

func show(g,next):
 mode=next
 if next!="photo":practice=false
 message=""
 flash=0.
 water=Rect2()
 g.display(PAGE)

func release():
 stage.release()
 if is_instance_valid(backdrop):backdrop.set_rendering(true)
 backdrop=null
 mode=""
 zone=-1

func back(g):
 if g.page!=PAGE:return
 match mode:
  "photo","treasure":swim(g,zone)
  "memory","relic":album(g)
  "album":
   if zone>=0:
    swim(g,zone)
    return
   leave(g)
  _:leave(g)

func leave(g):
 release()
 # Return to the original hobby panel, keeping the last catch on display.
 g.display(g.venues.pastimes.PAGE)

func album(g):
 stage.album(g)
 show(g,"album")

func depart(g):
 if here(g):
  swim(g,zone if zone>=0 else Book.start_zone(g.s))
  return
 var c=g.venues.coast
 release()
 if c.mode=="home":c.leave_home(g)
 else:c.show(g,"walk")
 c.guide.start(g,c,c.guide.BEACH)

func swim(g,area):
 if not here(g) or area<0 or area>=Book.ZONES.size():return
 zone=area
 target=Book.target(g.s,zone)
 selected=-1
 stage.compose(g,zone)
 show(g,"swim")

func photo(g,id,review):
 if not Book.found(g.s,id):return
 selected=id
 stage.compose(g,id/3,id)
 show(g,"memory" if review else "photo")

func next_zone(s):
 if Book.target(s,zone)>=0:return zone
 for offset in [1,2]:
  var other=(zone+offset)%3
  if Book.target(s,other)>=0:return other
 return 2 if not Book.claimed(s) else zone

func listen_line(g):
 if mode in ["relic","treasure"]:return NOTE
 if mode in ["photo","memory"]:return Book.ROWS[selected].slice(4)
 if target>=0:return Book.ROWS[target].slice(2,4)
 if Book.count(g.s)==Book.ROWS.size() and not Book.claimed(g.s):
  if zone==2:return ["Open the chest beside the shipwreck.","Unlock the chest beside the wreck."]
  return ["Swim back to the shipwreck.","Swim back to the wreck."]
 return ["Tap a sea creature for a closer look.","Tap a creature for a closer look."]

func observe(g,id):
 if id/3!=zone:return
 message=""
 selected=id
 if target<0 or (practice and id==target):photo(g,id,false)

func quiz(g):
 if not Book.claimed(g.s) or (mode=="photo" and not practice):return
 var choices=Stage.RESIDENTS[zone].duplicate()
 choices.erase(target)
 swim(g,zone)
 practice=true
 translated=false
 target=choices.pick_random()
 g.say_english(listen_line(g)[0])

func shutter(g):
 if practice or target<0 or selected!=target:return
 message=Book.capture(g.sim,zone,selected)
 if message!="":return
 photo(g,selected,false)
 flash=.23

func chest(g):
 if zone!=2:return
 if not Book.claimed(g.s):
  message=Book.claim(g.sim)
  if message!="":return
 stage.reef.open_chest()
 show(g,"treasure")

func command(g,op):
 if mode=="" or g.page!=PAGE or not g.sim.is_solo():return
 if op=="back":
  back(g)
  return
 if mode=="album":
  if op=="go":depart(g)
  elif op=="relic" and Book.claimed(g.s):
   stage.release()
   show(g,"relic")
  elif op.begins_with("card:") and op.length()==6 and op.right(1).is_valid_int():
   photo(g,int(op.right(1)),true)
  return
 if op=="listen":
  var prefix=Book.ROWS[selected][0]+". " if mode in ["photo","memory"] else ""
  g.say_english(prefix+listen_line(g)[0])
 elif op=="translate":translated=not translated
 elif op=="album" and mode in ["swim","photo","treasure"]:album(g)
 elif mode in ["swim","photo"] and here(g):
  if op=="quiz":quiz(g)
  elif op=="next" and (mode=="photo" or target<0):swim(g,next_zone(g.s))
  elif mode=="swim":
   if op in ["zone:0","zone:1","zone:2"]:swim(g,int(op.right(1)))
   elif op.begins_with("look:") and op.length()==6 and op.right(1).is_valid_int():observe(g,int(op.right(1)))
   elif op=="snap":shutter(g)
   elif op=="chest" and not practice:chest(g)

# Only take over a completed horizontal swipe. Ordinary touches, mouse clicks
# and the controller continue through the game's usual hit testing.
func capture_input(g,e):
 if mode!="swim" or g.page!=PAGE or g.tap_id<0:return false
 if e is InputEventScreenTouch:
  if e.index!=g.tap_id or e.pressed:return false
 elif e is InputEventMouseButton:
  if e.device==-1 or g.tap_id!=99 or e.pressed or e.button_index!=MOUSE_BUTTON_LEFT:return false
 else:return false
 if not water.has_point(g.pressed_at):return false
 var move=e.position-g.pressed_at
 if not e.canceled and move.length()<24.:return false
 g.clear_inputs()
 if not e.canceled and absf(move.x)>=64. and absf(move.x)>=1.5*absf(move.y):
  swim(g,(zone+(1 if move.x<0 else 2))%3)
 return true

func tick(g,dt):
 if mode=="":return
 if g.page!=PAGE:
  release()
  return
 stage.tick(dt)
 flash=maxf(0.,flash-dt)

func draw(g):
 if mode=="album":UI.album(g,self)
 else:UI.scene(g,self)

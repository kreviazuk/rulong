extends RefCounted

const PAGE="screen/pool"
const Book=preload("res://scripts/features/pool_book.gd")
const Rack=preload("res://scripts/features/pool_match.gd")
const UI=preload("res://scripts/features/pool_ui.gd")
const Shots=preload("res://scripts/features/legend_shots.gd")
const FINE=PI/540.
var mode=""
var level=0
var translated=false
var game
var starter=0
var bond=false
var aim=Vector2.RIGHT
var power=.9
var spot=Vector2.ZERO
var wait=0.
var drag=-1
var sliding=false
var stage=preload("res://scripts/features/pool_stage.gd").new()

func register(v):
 v.pool=self
 v.add_screen("pool",draw,back,command)

func open(g):
 if not g.sim.is_solo() or not g.venues.arcade.at_pool(g):return
 translated=false
 show(g,"lobby")

func show(g,next):
 mode=next
 if mode not in ["play","rules"]:stage.release()
 if mode in ["","lobby","invite"]:game=null
 g.display(g.venues.arcade.PAGE if mode=="" else PAGE)

func back(g):
 if mode=="play":show(g,"rules")
 elif mode=="rules":show(g,"play")
 elif mode in ["invite","result"]:show(g,"lobby")
 else:show(g,"")

func line():
 if mode=="result":return Book.REMARKS[level][game.winner]
 return Book.ASK

func name_of(g):
 return g.sim.PEOPLE[Book.RIVALS[level]]

func invite(g,i):
 if not Book.available(g.s):return
 level=i
 show(g,"invite")
 g.say_english(line()[0])

func start(g,who):
 if not Book.available(g.s):return
 game=Rack.new(level,int(Book.read(g.s,level).get("played",0)))
 starter=who
 game.turn=who
 show(g,"play")
 g.say_english(Book.REPLIES[who][0])
 prepare()

func lesson(g,index):
 game=Shots.new(index)
 aim=game.start_dir
 power=game.start_power
 show(g,"play")

func prepare():
 drag=-1
 wait=0.
 if game.hand:spot=game.free_position()
 if game.turn==1:
  # Let the player see the foul before the opponent places the cue ball.
  if game.hand:wait=.72
  else:plan()
 else:
  power=.91 if game.opening else .53
  if not game.hand:aim=game.table.pos[0].direction_to(game.table.pos[game.legal_targets()[0]])

func plan():
 var shot=game.ai_shot()
 aim=shot.dir
 power=shot.power
 wait=1.15

func ready():
 return mode=="play" and game.turn==0 and not game.table.moving and game.winner<0

func strike(g):
 if game.shoot(aim,power):
  drag=-1
  g.hitboxes.clear()
  g.focus=-1

func tick(g,dt):
 if g.page!=PAGE or mode!="play":return
 if game.table.moving:
  game.tick(dt)
  if game.table.moving:return
  if game is Shots:
   var result=game
   stage.release()
   game=null
   mode=""
   g.venues.legend.settle(g,result)
   return
  if game.winner>=0:
   show(g,"result")
   var who=Book.RIVALS[level]
   var previous=g.sim.greet(who)
   Book.finish(g.sim,game,starter)
   bond=g.sim.greet(who)>previous
   g.venues.update_clock(g)
   g.say_english(line()[0])
  else:prepare()
 elif game.turn==1:
  wait-=dt
  if wait>0:return
  if game.hand:
   game.place(spot)
   plan()
  else:strike(g)
 elif drag<0:
  var pads=Input.get_connected_joypads()
  if pads.is_empty():return
  var stick=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
  if stick.length()>.28:
   if game.hand:spot=(spot+stick.limit_length()*dt*420.).clamp(Vector2.ZERO,game.table.SIZE)
   else:aim=stick.normalized()

func command(g,op):
 if g.page!=PAGE or not is_instance_valid(g.venues.arcade.hall):return
 if op=="translate":translated=not translated
 elif op=="listen" and mode in ["invite","result"]:g.say_english(line()[0])
 elif mode=="lobby" and op=="walter":g.venues.legend.at_table(g)
 elif mode=="lobby" and op in ["pick0","pick1","pick2"]:invite(g,int(op.right(1)))
 elif mode=="invite" and op in ["me","you"]:start(g,0 if op=="me" else 1)
 elif mode=="result" and op=="again":invite(g,level)
 elif op=="leave" and mode in ["result","rules"]:show(g,"")
 elif mode=="rules" and op=="resume":show(g,"play")
 elif mode=="play" and op=="rules":show(g,"rules")
 elif ready() and drag<0:
  if game.hand:
   if op=="place" and game.place(spot):
    prepare()
    g.hitboxes.clear()
   elif op=="hint":spot=game.free_position()
   elif op in ["left","right","up","down"]:
    var step={"left":Vector2.LEFT,"right":Vector2.RIGHT,"up":Vector2.UP,"down":Vector2.DOWN}[op]
    spot=(spot+step*10.).clamp(Vector2.ZERO,game.table.SIZE)
  elif op in ["ccw","cw"]:aim=aim.rotated(PI/24.*(1 if op=="cw" else -1)).normalized()
  elif op=="left" or op=="right":aim=aim.rotated(FINE if op=="right" else -FINE).normalized()
  elif op=="up" or op=="down":power=clampf(power+(.05 if op=="up" else -.05),.05,1.)
  elif op=="hint" and game is Shots:g.venues.legend.hint(g,self)
  elif op=="hint":
   var shot=game.ai_shot(2)
   aim=shot.dir
   power=shot.power
  elif op=="shoot":strike(g)

func point(g,p):
 if sliding:
  var bar=UI.gauge(g)
  power=clampf((p.x-bar.position.x)/bar.size.x,.05,1.)
  return
 var box=UI.cloth(g)
 var pos=(p-box.position)*game.table.SIZE/box.size
 if game.hand:spot=pos.clamp(Vector2.ZERO,game.table.SIZE)
 elif pos.distance_to(game.table.pos[0])>5.:aim=game.table.pos[0].direction_to(pos)

func pointer(g,id,p,down):
 if id==drag:
  if down==false:drag=-1
  else:point(g,p)
  return true
 if drag>=0:return true
 if down!=true or not ready() or g.tap_id>=0:return false
 sliding=not game.hand and UI.gauge(g).grow(16).has_point(p)
 if not sliding and not UI.cloth(g).grow(19).has_point(p):return false
 drag=id
 point(g,p)
 return true

func capture_input(g,e):
 if g.page!=PAGE or mode!="play":return false
 if e is InputEventScreenTouch:return pointer(g,e.index,e.position,e.pressed)
 if e is InputEventScreenDrag:return pointer(g,e.index,e.position,null)
 if e is InputEventMouseMotion and e.device!=-1:return pointer(g,99,e.position,null)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  return pointer(g,99,e.position,e.pressed)
 var key=""
 if e is InputEventKey and e.pressed:
  key={KEY_LEFT:"left",KEY_RIGHT:"right",KEY_UP:"up",KEY_DOWN:"down",KEY_A:"left",KEY_D:"right",KEY_W:"up",KEY_S:"down",KEY_SPACE:"shoot",KEY_ENTER:"shoot",KEY_Q:"ccw",KEY_E:"cw",KEY_H:"hint"}.get(e.keycode,"")
  if key=="shoot" and e.echo:return true
 elif e is InputEventJoypadButton and e.pressed:
  key={JOY_BUTTON_DPAD_LEFT:"left",JOY_BUTTON_DPAD_RIGHT:"right",JOY_BUTTON_DPAD_UP:"up",JOY_BUTTON_DPAD_DOWN:"down",JOY_BUTTON_A:"shoot",JOY_BUTTON_X:"hint"}.get(e.button_index,"")
 if key=="":return false
 if key=="shoot" and game.hand:key="place"
 command(g,key)
 return true

func draw(g):
 if game is Shots:g.venues.legend.draw_lesson(g,self)
 else:UI.draw(g,self)

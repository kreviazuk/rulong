extends RefCounted

const Book=preload("res://scripts/features/midnight_book.gd")
const Stage=preload("res://scripts/features/midnight_stage.gd")
const UI=preload("res://scripts/features/midnight_ui.gd")
const PAGE="screen/midnight"
const C=PAGE+"/"
const DOORS={"post":Vector2(-5,0),"clock":Vector2.ZERO,"cafe":Vector2(5,0)}
const TIMES=[1395,1425,15]
var stage=Stage.new()
var mode=""
var progress
var elapsed=0.
var cn=false
var platform=0
var departure=-1
var stamp=-1
var rings=0
var hint=""
var pos=Vector2.ZERO
var target=null

func register(v):
 v.midnight=self
 v.add_screen("midnight",draw,back,command)

func open(g):
 var visit=g.venues.visit
 if not g.sim.is_solo() or g.page!=visit.PAGE or not visit.at_train(g):return
 progress=Book.read(g.s)
 platform=0
 departure=-1
 if progress.home:show(g,"souvenir")
 elif not progress.boarded:show(g,"ticket")
 else:travel(g,"train" if progress.called else "walk")

func show(g,next):
 mode=next
 target=null
 elapsed=0.
 cn=false
 hint=""
 g.display(PAGE)

func travel(g,next):
 stage.build(g)
 pos=Vector2(0,1.85)
 show(g,next)
 update_scene(g,0.,Vector2.ZERO)

func back(g):
 if mode in ["post","cafe","clock"]:
  show(g,"walk")
  return
 stage.release()
 mode=""
 g.venues.visit.resume_walk(g)

func nearby():
 if target!=null:return ""
 for key in DOORS:
  if pos.distance_squared_to(DOORS[key])<=1.44:return key
 return ""

func tap(g,point):
 if mode!="walk":return
 var p=stage.floor_at(g,point)
 if p!=null and absf(p.x)<=7.5 and p.y>=-.8 and p.y<=2.78:
  target=p.clamp(Vector2(-7,-.55),Vector2(7,2.25))

func walk(g,dt):
 var dir=Vector2(g.held.get("right",0)-g.held.get("left",0),g.held.get("down",0)-g.held.get("up",0))+g.finger_axis
 var pads=Input.get_connected_joypads()
 if not pads.is_empty():
  var stick=Vector2(Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_X),Input.get_joy_axis(pads[0],JOY_AXIS_LEFT_Y))
  if stick.length()>.2:dir+=stick
 if dir.length()>.08:
  target=null
  pos=(pos+dir.limit_length()*dt*3.35).clamp(Vector2(-7,-.55),Vector2(7,2.25))
 elif target!=null:
  pos=pos.move_toward(target,dt*3.8)
  if pos.is_equal_approx(target):target=null

func update_scene(g,dt,step):
 var close=0.
 var x=24.
 match mode:
  "arrival":
   close=1.-smoothstep(.91,3.54,elapsed)
   x=19.*pow(smoothstep(.57,3.6,elapsed),1.68)
  "returning":
   close=smoothstep(0.,2.7,elapsed)
   x=-18.*pow(1.-clampf(elapsed/3.,0.,1.),2)
  "train":
   close=1.
   x=0.
 stage.update(g,dt,pos,step,close,x)

func tick(g,dt):
 if g.page!=PAGE:
  if mode!="":
   mode=""
   stage.release()
  return
 elapsed+=dt
 if mode not in ["walk","arrival","returning","train"]:return
 var old=pos
 if mode=="walk":walk(g,dt)
 if mode=="arrival" and elapsed>=3.6:show(g,"walk")
 if mode=="returning" and elapsed>=3.:show(g,"train")
 update_scene(g,dt,pos-old)

func listen(g,op):
 var key=mode
 match mode:
  "ticket":key="board"
  "train":key="summon"
  "souvenir":key="home"
  "clock":
   key="cafe" if op=="listen_cafe" else "post"
   if not progress[key]:return
  "post","cafe":pass
  _:return
 g.say_english(Book.line(progress,key)[0])

func command(g,op):
 if not g.sim.is_solo() or not g.venues.visit.at_train(g):return
 if op=="cn":
  cn=not cn
  return
 if op in ["listen","listen_cafe"]:
  listen(g,op)
  return
 match mode:
  "ticket":
   if op in ["platform:1","platform:2","platform:3"]:
    platform=int(op.right(1))
    hint=""
   elif op in ["time:0","time:1","time:2"]:
    departure=int(op.right(1))
    hint=""
   elif op=="board":
    if platform==0 or departure<0:hint="Pick a platform and departure time first."
    elif platform!=3:hint="Listen for the number after “platform.”"
    elif TIMES[departure]!=1425:hint="“A quarter to” means 15 minutes before the hour."
    elif Book.board(g.sim,platform,TIMES[departure]):
     progress=Book.read(g.s)
     travel(g,"arrival")
  "arrival","returning":
   if op=="skip":
    show(g,"walk" if mode=="arrival" else "train")
    update_scene(g,0.,Vector2.ZERO)
  "walk":
   if op.begins_with("go:") and DOORS.has(op.substr(3)):target=DOORS[op.substr(3)]
   elif op=="use" and nearby()!="":
    rings=0
    stamp=-1
    show(g,nearby())
  "post","cafe":
   if op=="keep" and (progress[mode] or Book.clue(g.sim,mode)):
    progress=Book.read(g.s)
    show(g,"walk")
  "clock":
   if not progress.post or not progress.cafe:
    if op in ["go:post","go:cafe"]:
     show(g,"walk")
     target=DOORS[op.substr(3)]
    return
   hint=""
   match op:
    "stamp:0","stamp:1":stamp=int(op.right(1))
    "ring":rings=mini(3,rings+1)
    "reset":rings=0
    "call":
     if stamp<0:hint="Stamp your ticket first."
     elif stamp!=progress.stamp:hint="Wrong stamp. Check the letter again."
     elif rings!=progress.rings:hint="Wrong number of rings. Replay the café message."
     elif progress.home or Book.summon(g.sim,stamp,rings):
      progress=Book.read(g.s)
      show(g,"returning")
  "train":
   if op=="home" and (progress.home or Book.home(g.sim)):
    progress=Book.read(g.s)
    stage.release()
    show(g,"souvenir")
  "souvenir":
   if op=="revisit":travel(g,"walk")

func draw(g):
 if is_instance_valid(stage.viewport):stage.draw(g)
 UI.draw(g,self)

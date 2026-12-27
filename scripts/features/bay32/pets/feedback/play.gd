extends RefCounted

# Timings are local simulation seconds. advance receives the walker result
# for the previous command; present is called after posing both skeletons.
const Toys=preload("toys.gd")
const ZH=preload("res://assets/coast/bay32/pets/feedback/cues.tres")
const LABELS={"walk":"Walk","end":"End walk","follow":"Let's go!","stay":"Stay!",
 "come":"Come here!","pet":"Pet","fetch":"Fetch!","wand":"Catch it!"}
const RELEASE=.35
const GRAVITY=9.81
const BOUNCE=.29
const HOP=.12

var command:="follow"
var action:="follow"
var target:=Vector2.ZERO
var age:=0.
var ball_visible:=false
var leashed:=true
var busy:=false

var _kit
var _young:=false
var _cat:=false
var _wand_time:=0.
var _origin:=Vector2.ZERO
var _launch:=Vector3.INF
var _flight:=0.
var _praise:=0.
var _rest:=0.
var _line:=""
var _time:=0.

func mount(parent:Node3D,profile:Dictionary,quality:int):
 release()
 _young=profile.young
 _cat=profile.species=="cat"
 _kit=Toys.new()
 _kit.mount(parent,profile,quality)

func release():
 cancel()
 if _kit and is_instance_valid(_kit.root):_kit.root.free()
 _kit=null

func _phrase(english:String,chinese:bool)->String:
 if not chinese or english=="":return english
 return english+"  "+String(ZH.get_message(english))

func label(op:String,chinese:bool)->String:
 var text:String=LABELS.get(op,"")
 if chinese and op in ["walk","end","pet"]:return String(ZH.get_message(text))
 return _phrase(text,chinese)

func hint(chinese:bool)->String:
 return _phrase(_line,chinese) if _time>0. else ""

func _cue(text:String,duration:=1.85):
 _line=text
 _time=duration

func _phase(op:String,move:String):
 action=op
 command=move
 age=0.
 _rest=0.

func cancel():
 _phase("follow","follow")
 _time=0.
 _praise=0.
 _launch=Vector3.INF
 _wand_time=0.
 busy=false
 leashed=true
 ball_visible=false
 if _kit:_kit.hide_all()

func start(op:String,owner:Vector2,goal:Vector2):
 cancel()
 target=goal
 _origin=owner
 busy=op not in ["follow","stay"]
 leashed=op not in ["fetch","wand"]
 ball_visible=op=="fetch"
 _cue(LABELS[op])
 match op:
  "fetch":
   _flight=.59+.049*owner.distance_to(goal)
   _phase("fetch","stay")
   if _young:_cue("Ready?")
  "wand":
   _phase("wand","stay")
   _cue("Over here!")
  "pet":
   _phase("come","pet")
   _cue("Come here!")
  _:_phase(op,op)

func _finish(praise:=true):
 _phase("follow","follow")
 busy=false
 leashed=true
 ball_visible=false
 if _kit:_kit.hide_all()
 if praise:
  _praise=.96
  _cue("Good job!")

func advance(dt:float,motion:Dictionary):
 if dt<=0.:return
 age+=dt
 _time=maxf(0.,_time-dt)
 _praise=maxf(0.,_praise-dt)
 # A lost path, a crossing or a forced recovery cancels the toy. The
 # walker can then form up beside the owner without a stranded prop.
 if motion.waiting or not motion.visible or motion.recovered or (command=="stay" and motion.heel):
  if action!="follow":cancel()
  return
 if busy and age>5.5:
  cancel()
  _cue("Let's go!")
  return
 _rest=_rest+dt if motion.arrived else 0.
 if action in ["wand","pounce"]:_wand_time+=dt
 match action:
  "come":
   if command=="pet" and motion.arrived:
    _phase("pet","pet")
    _cue("Good kitty!" if _cat else "Good pup!",1.95)
   elif _rest>=.55:_finish()
  "pet":
   if not motion.arrived and age>.16:cancel()
   elif age>=1.95:_finish(false)
   elif age>=.36 and age<.36+dt:_praise=.96
  "fetch":
   if age>=RELEASE and command=="stay":
    command="fetch"
    if _young:_cue("Fetch!",1.18)
   if motion.arrived and age>=RELEASE+_flight+BOUNCE+HOP:
    _phase("pickup","fetch")
  "pickup":
   if age>=.50:
    _phase("return","return")
    _cue("Bring it back!")
  "return":
   if motion.arrived:
    _phase("deliver","return")
    _cue("Drop it!")
  "deliver":
   if age>=.78:_finish()
  "wand":
   if age>=.32:
    if command=="fetch" and motion.arrived:
     _phase("pounce","fetch")
     _cue("Catch it!")
    command="fetch"
  "pounce":
   if age>=.65:
    _kit.hide_all()
    _phase("come","come")
    _cue("Come here!")

# The last two hops lose both height and horizontal speed. The ball comes
# to rest at the checked goal, not at a point past it on the far pavement.
func _throw(hand:Vector3,end:Vector3)->Vector3:
 var t:=age-RELEASE
 if t<=0.:return hand
 if not _launch.is_finite():_launch=hand
 var u:=minf(t/_flight,1.)
 var p:=_launch.lerp(end,.84*u)
 p.y=lerpf(_launch.y,end.y,u)+.5*GRAVITY*_flight*_flight*u*(1.-u)
 if t<_flight:return p
 var a:=t-_flight
 var h:=clampf(a/BOUNCE,0.,1.)
 var b:=clampf((a-BOUNCE)/HOP,0.,1.)
 p=_launch.lerp(end,.84+.13*h+.03*b)
 p.y=end.y+.5*GRAVITY*(BOUNCE*BOUNCE*h*(1.-h)+HOP*HOP*b*(1.-b))
 return p

func _ball(stage,hand:Vector3,mouth:Vector3):
 var ball:MeshInstance3D=_kit.ball
 var end:=Vector3(target.x,stage.ground_height(target)+_kit.radius,target.y)
 var center:=mouth
 var size:=1.
 var compression:=0.
 match action:
  "fetch":
   center=_throw(hand,end)
   var t:=clampf(age-RELEASE,0.,_flight+BOUNCE+HOP)
   var impact:=t-_flight
   compression=.16*(1.-smoothstep(0.,.045,absf(impact)))+.07*(1.-smoothstep(0.,.036,absf(impact-BOUNCE)))
   var aim:=target-_origin
   var axis:=Vector3(aim.y,0.,-aim.x).normalized()
   ball.basis=Basis(axis,t*10.)
  "pickup":
   center=end.lerp(mouth,smoothstep(.15,.32,age))
  "deliver":
   center=mouth.lerp(hand,smoothstep(.30,.61,age))
   size=1.-smoothstep(.62,.78,age)
 ball.position=center-Vector3.UP*_kit.radius*compression
 if compression>0.:
  var width:=1./sqrt(1.-compression)
  ball.basis=ball.basis.scaled(Vector3(width,1.-compression,width))
 else:ball.scale=Vector3.ONE*maxf(size,.001)

func _wand(stage,hand:Vector3,mouth:Vector3):
 var f:=target-_origin
 var side:=Vector3(f.y,0,-f.x).normalized()
 var end:=Vector3(target.x,stage.ground_height(target)+(.31 if _young else .46),target.y)
 var u:=1. if action=="pounce" else smoothstep(.02,.48,age)
 var w:=_wand_time*7.4
 # Raise the pole as the cat springs. Keep the loose end of the string
 # in front of its ears, with enough room for the two paws to meet it.
 var aim:=(end-hand).slide(Vector3.UP).normalized()
 var tip:=hand+(aim+Vector3.UP*(.34+.09*sin(w))+side*(.14*cos(w))).normalized()*1.16
 var feather:=end+side*(.18*cos(w)) + Vector3.UP*(.09*sin(w*1.56))
 feather=tip.lerp(feather,u)
 if action=="pounce":
  var caught:=mouth+aim*.06+Vector3.UP*.036+side*(.031+.019*cos(w))
  feather=feather.lerp(caught,smoothstep(0.,.16,age))
  feather=feather.lerp(tip,smoothstep(.44,.65,age))
 _kit.tease(hand,tip,feather,w)

func present(stage,hand:Vector3,mouth:Vector3,crown:Vector3):
 if not _kit or not is_instance_valid(_kit.root):return
 if _kit.ball:
  _kit.ball.visible=ball_visible
  if ball_visible:_ball(stage,hand,mouth)
 else:
  var play:=action in ["wand","pounce"]
  _kit.stem.visible=play
  _kit.feather.visible=play
  _kit.cord.visible=play
  if play:_wand(stage,hand,mouth)
 # Let the heart rise behind the ears instead of through the bending face.
 var mark=crown
 if action=="pet":
  var away=Vector2(crown.x,crown.z)-_origin
  mark+=Vector3(away.x,0.,away.y).normalized()*.31
 _kit.praise(stage.cam,mark,1.-_praise/.96)

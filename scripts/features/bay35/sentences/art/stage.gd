extends RefCounted

const Studio = preload("res://scripts/features/bay35/sentences/art/scenery.gd")
const BEAT = 2.1
var viewport: SubViewport
var items = []
var step_index = 0
var busy = false
var yaw = .07
var _pitch = .37
var _studio
var _actor
var _mia
var _batch
var _tray
var _jobs = []
var _time = 0.
var _clock = 0.
var _paused = false
var _zoom = 0.
var _current = 0
var _wants_open = false
var _stand = false
var _giving = false

func mount(g,room:String,pixels:Vector2i,quality:int):
 release()
 viewport = SubViewport.new()
 viewport.name = "SentenceStage"
 viewport.own_world_3d = true
 viewport.size = pixels
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 if quality>0:viewport.msaa_3d = Viewport.MSAA_2X
 g.add_child(viewport)
 _studio = Studio.new()
 viewport.add_child(_studio)
 _studio.setup()
 _studio.dress(room,quality)
 _actor = _studio.player()
 _mia = _studio.player(true)
 _studio.camera.current = true
 yaw = .07
 _pitch = .37
 _clock = 0.
 _paused = false
 prepare({"steps":[{"item":"cup","verb":"put","place":"box","prep":"in","count":1}]})
 return true

func prepare(task:Dictionary):
 _reset(task.steps,false)

func play(steps:Array):
 _reset(steps,true)

func _reset(steps,animate):
 if not is_instance_valid(viewport) or steps.is_empty():return
 if is_instance_valid(_batch):_batch.free()
 _batch = Node3D.new()
 _studio.add_child(_batch)
 items.clear()
 _jobs.clear()
 _time = 0.
 _zoom = 0.
 _current = 0
 step_index = 0
 busy = animate
 _giving = steps[0].verb=="give"
 _mia.body.visible = _giving
 _wants_open = steps.any(func(s):return s.prep=="in")
 _stand = steps.any(func(s):return s.prep=="under")
 _tray = []
 if not _giving:
  _tray = _studio.container(_batch,steps[0].place)
  _tray[2].visible = _stand
  if _stand:_tray[0].position.y += Studio.LIFT
 # Wrong-but-grammatical alternatives can put both objects in one
 # place (e.g. in + into). Assign two real slots in that case, too.
 var paired = steps.size()==2
 var shared = paired and steps[0].prep==steps[1].prep
 for index in steps.size():
  var cmd = steps[index]
  for n in cmd.count:
   var object = _studio.flashcard(_batch,cmd.label) if cmd.item=="card" else _studio.prop(cmd.item,_batch)
   var start = Vector3(-.77,Studio.TABLE,.295)
   var slot = -1
   if shared or cmd.count==2:
    slot = items.size()
    start.x = -.746-.681*slot
   elif paired:
    # Reversing the clauses must leave the initial still life unchanged.
    start = Vector3(-1.297,Studio.TABLE,.531) if cmd.prep=="next to" else Vector3(-.559,Studio.TABLE,.13)
   var end = _destination(cmd,slot,paired)
   var flat = cmd.item in Studio.FLAT
   var grip = Vector3(-.11,.083 if flat else .19,-.137)
   if cmd.item in ["cup","mug"]:grip = Vector3(-.267,.197,-.077)
   elif cmd.item in ["bowl","hat"]:grip = Vector3(-.155,.153,-.189)
   elif cmd.item=="bottle":grip = Vector3(-.097,.319,-.14)
   elif cmd.item=="rock":grip = Vector3(-.091,.141,-.124)
   var patch = _studio.shadow(_batch,.63,.48)
   _jobs.append({"start":start,"end":end,"cmd":cmd,"sequence":index,"patch":patch,"grip":grip})
   items.append(object)
 _pose()

func _destination(cmd,slot,paired):
 var p = Studio.HOME
 if slot>=0:p.x += (.5-slot)*.579
 match cmd.prep:
  "in":p.y += Studio.DEPTH
  "on":p.y += Studio.LID
  "under":p.z += .004
  "next to":
   p.x -= 1.07 if slot<0 else 1.362
   p.z += .42 if paired else .094
  "to":p = Vector3(.719,1.305,.136)
 return p

func tick(dt):
 if _paused or not is_instance_valid(viewport):return
 _clock += dt
 if busy:
  _time = minf(_jobs.size()*BEAT,_time+dt)
  busy = _time<_jobs.size()*BEAT
 _pose()

func _blend(a,bp,t):
 return smoothstep(a,bp,t)

# Staging is sampled from one clock, so a paused, cancelled or replayed
# sentence cannot leave an independent tween holding an old object.
func _pose():
 _current = mini(floori(_time/BEAT),_jobs.size()-1)
 var job = _jobs[_current]
 var t = clampf(_time/BEAT-_current,0.,1.)
 step_index = job.sequence
 var blink = _blink(_clock)
 var breath = sin(_clock*3.65)
 var done = _blend(.79,.98,t)
 var delight = done if _current == _jobs.size()-1 else .0
 var transfer = _blend(.32,.655,t)
 var progress = _blend(.018,.2,t)*(1.-_blend(.767,.971,t))
 var reach_y = _blend(.193,.33,t)*(1.-_blend(.649,.774,t))
 var obj = job.start.lerp(job.end,transfer)
 if job.cmd.prep=="under":
  obj.y += .058*reach_y
 elif job.cmd.prep=="on":obj.y = lerpf(obj.y,job.end.y+.154,reach_y)
 else:obj.y = lerpf(obj.y,1.583,reach_y)
 # A card faces the viewer when first presented. Bring the wrist along
 # as the card tips flat before landing (or rests tilted in Mia's hands).
 var tilt = 0.
 if job.cmd.item=="card":
  tilt = .49 if _giving else .49*(1.-_blend(.33,.64,t))
  obj.y += .2025*sin(tilt)*(1.-transfer if _giving else 1.)
 for i in items.size():
  var item = items[i]
  var task = _jobs[i]
  var p = (task.end if i<_current else task.start) if i!=_current else obj
  if _giving:p.y += .012*breath*done
  if task.cmd.item=="card":item.rotation.x = tilt
  item.position = p
  item.rotation.y = 2.91 if task.cmd.item in ["cup","mug"] else -.185
  if task.cmd.item in ["pencil","pen","ruler"]:item.rotation.y = .701
  item.rotation.z = -.072*sin(transfer*TAU)*reach_y if i==_current else 0.
  var floor_y = task.end.y if (i<_current or (i==_current and transfer>.75)) and not _giving else Studio.TABLE
  task.patch.position = Vector3(p.x,floor_y+.004,p.z)
  task.patch.transparency = clampf((p.y-floor_y)*1.97,.06,.92)
 if not _giving:
  # Hinge on the right, away from both hands. The free edge is at
  # negative local X and rises through a negative rotation around Z.
  _tray[1].rotation.z = -1.91 if _wants_open else 0.
  if _wants_open and _current==0:_tray[1].rotation.z *= .72+.28*_blend(.02,.27,t)
 var body = _actor.body
 var walk = transfer*(1.-done)
 var actor_x = lerpf(-.643,clampf(obj.x-.507,-1.371,.422),progress)
 var strain = progress*(1.-.524*reach_y)
 body.position = Vector3(actor_x,.024*sin(walk*PI*4.)-.086*strain,-.691+.103*progress)
 body.rotation = Vector3(.11*strain+.014*breath,.127+.163*transfer*progress,-.061*sin(walk*PI*2.)+.039*breath)
 var watch = obj+Vector3.UP*.146
 # Start with eye contact, then track the working hand and the landing.
 var eye_contact = clampf(1.-_blend(0.,.169,t)+delight,0.,1.)
 watch = watch.lerp(body.position+Vector3(.224,2.153,2.076),eye_contact)
 if _giving and done>.01:watch = watch.lerp(Vector3(.925,1.9,-.37),done)
 _studio.look_at_prop(_actor,watch,breath,blink,delight)
 var anchor = body.to_global(Vector3(.325,-body.position.y+1.066,.44))
 var hand = obj+job.grip
 if job.cmd.prep=="in":
  # Retract above the inside rim before the arm swings back to rest.
  hand.y += .516*_blend(.767,.845,t)*(1.-_blend(.846,.933,t))
 _studio.reach(_actor,1,anchor.lerp(hand,progress))
 var rest = Vector3(actor_x-.418,1.072+.006*breath,-.239)
 _studio.reach(_actor,-1,rest)
 if _giving:
  _mia.body.position = Vector3(.987,-.055,-.625)
  _mia.body.rotation = Vector3(.016*breath,-.336,0)
  _studio.look_at_prop(_mia,watch,-breath,_blink(_clock+.71),done)
  for s in [-1,1]:
   var idle = Vector3(.981+.31*s,1.072,-.175)
   var receive = obj+Vector3(.165*s,-.002,-.031)
   _studio.reach(_mia,s,idle.lerp(receive,_blend(.29,.742,t)))
 _zoom = _blend(.14,.79,t) if _current==0 else 1.
 _frame()

func _blink(seconds):
 return 1.-smoothstep(.031,.105,absf(fposmod(seconds+.62,3.67)-1.61))

func rotate_view(delta:Vector2):
 yaw = clampf(yaw-2.96*delta.x,-1.24,1.24)
 _pitch = clampf(_pitch+1.59*delta.y,.059,1.066)
 _frame()

func resize(pixels):
 if is_instance_valid(viewport):
  viewport.size = pixels
  _frame()

func _frame():
 var aspect = float(viewport.size.x)/viewport.size.y
 var camera = _studio.camera
 var pitch = _pitch
 if _wants_open:pitch += .278*_zoom
 if _stand:pitch = maxf(.05,pitch-.214*_zoom)
 var target = Vector3(.137*_zoom,1.407,.02)
 var height = maxf(3.61,4.31/aspect)*(1.-.057*_zoom)
 var orbit = Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
 camera.position = target+orbit*7.3
 camera.look_at(target)
 camera.set_perspective(rad_to_deg(2.*atan(height/14.6)),.05,70.)

func suspend():
 _paused = true
 if is_instance_valid(viewport):viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func resume():
 _paused = false
 if is_instance_valid(viewport):viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func release():
 if is_instance_valid(viewport):viewport.queue_free()
 viewport = null
 busy = false
 _studio = null
 _actor = null
 _mia = null
 _batch = null
 _tray = null
 items.clear()
 _jobs.clear()

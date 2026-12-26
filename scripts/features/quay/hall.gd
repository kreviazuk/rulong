extends RefCounted

# One Desk and at most one attraction viewport. Only this host writes the
# passport. Attractions own their transient state and signal a finish via done.
const Passport=preload("res://scripts/features/quay/passport.gd")
const Live=preload("res://scripts/features/lights/live_stage.gd")
const TITLES={"rings":"Ring Toss","stars":"Star Catch","dash":"Harbor Dash","wheel":"Sky Wheel",
 "aquarium":"Aquarium","glass":"Glass Studio","radio":"Bay Radio","photos":"Photo Gallery"}
const HINTS={"aquarium":"Find fish","glass":"Craft a lantern","radio":"Lost and found","photos":"Match the view"}
const TINT={"aquarium":"90e2da","glass":"ffc079","radio":"f7a797","photos":"c8b8ec"}
const LEAVE=Rect2(225,293,171,57)
const RETRY=Rect2(414,293,172,57)
const REPLAY=Rect2(604,293,171,57)
const API={"mount":2,"draw":1,"tick":2,"input":3,"restart":0,"release":0}
static var modules={}
var foyer=Live.new()
var choices=[]
var directory=""
var desk
var station=-1
var code=""
var game
var mode=""
var leaving=false
var pressed=""
var touching=false
var points=0
var first=false
var high=false
var recorded=false
var elapsed=0.

# Resolve only known codes, never a player-supplied path. Cache misses too:
# the street can ask for availability every frame near the same door.
static func _resolve(key,folder):
 if not TITLES.has(key):return null
 var path=folder.path_join(key+".gd")
 if modules.has(path):return modules[path]
 modules[path]=null
 if not ResourceLoader.exists(path,"Script"):return null
 var script=load(path)
 if not script is GDScript or not script.can_instantiate() or script.get_instance_base_type()!=&"RefCounted":return null
 var required=API.duplicate()
 var base=script
 while base:
  for method in base.get_script_method_list():
   var name=String(method.name)
   if name=="_init" and method.args.size()>method.default_args.size():return null
   if required.has(name):
    if method.args.size()!=required[name]:return null
    required.erase(name)
  base=base.get_base_script()
 if not required.is_empty():return null
 var probe=script.new()
 if not probe or not probe.get("done") is bool or probe.done or not probe.get("score") is int or probe.score<0 or probe.score>Passport.MAXIMUM:return null
 modules[path]=script
 return script

static func available(id,folder):
 if id in [28,29,30]:return true
 if id in Passport.STOPS:return _resolve(Passport.STOPS[id],folder)!=null
 if id==32:
  for key in Passport.HALL:
   if _resolve(key,folder)!=null:return true
 return false

func start(_h):
 leaving=false

func mount(h,g,id,folder):
 if desk or not h.sim.is_solo() or not Passport.valid(h.data,h.s):return false
 if id!=32 and id not in Passport.STOPS:return false
 if not available(id,folder):return false
 station=id
 desk=weakref(h)
 foyer.mount(g)
 directory=folder
 if station!=32:return _open(h,Passport.STOPS[station])
 for key in Passport.HALL:
  if _resolve(key,directory)!=null:choices.append(key)
 mode="lobby"
 return true

func title():
 return TITLES.get(code,"Lantern Hall")

func _open(h,key):
 var script=_resolve(key,directory)
 if not script or game!=null:return false
 foyer.clear()
 game=script.new()
 code=key
 mode="play"
 h.time=0.
 h.until=0.
 game.mount(h,foyer.host)
 return true

func _close():
 if game!=null:game.release()
 game=null
 code=""
 pressed=""
 touching=false

func release():
 _close()
 foyer.release()
 choices.clear()
 desk=null
 mode=""
 station=-1

func _leave():
 if station==32 and game!=null:
  _close()
  mode="lobby"
 else:leaving=true

func suspend():
 pressed=""
 if mode!="play":return
 mode="paused"
 if touching:game.input(desk.get_ref(),"cancel",Vector2.ZERO)
 touching=false

func back(_h):
 pressed=""
 match mode:
  "play":suspend()
  "paused":mode="play"
  "result":_leave()
  _:return false
 return not leaving

func _complete(h):
 if mode!="play" or not game.done:return
 # Close the round before saving, even if the score is bad, a save fails
 # or the last touch and the next frame both report the same finish.
 mode="result"
 touching=false
 pressed=""
 elapsed=0.
 var previous=h.data.get(code,{})
 first=previous.is_empty()
 points=game.score
 recorded=Passport.record(h,code,points)
 high=recorded and points>previous.get("best",0)

func tick(h,dt):
 if leaving:return
 if mode=="play":
  if not game.done:game.tick(h,dt)
  _complete(h)
 elif mode=="result":elapsed+=dt

func card(i):
 return Rect2(500+(i-choices.size()*.5)*240+8,71,224,354)

func _button(p):
 if mode=="lobby":
  for i in choices.size():
   if card(i).has_point(p):return choices[i]
 elif mode in ["paused","result"]:
  if LEAVE.has_point(p):return "leave"
  if REPLAY.has_point(p):return "resume" if mode=="paused" else "restart"
  if mode=="paused" and RETRY.has_point(p):return "restart"
 return ""

func input(h,kind,p):
 if leaving:return
 if mode=="play":
  if game.done:
   _complete(h)
   return
  if kind=="down":touching=true
  elif not touching:return
  if kind in ["up","cancel"]:touching=false
  game.input(h,kind,p)
  _complete(h)
  return
 # A release from a previous screen or a canceled drag is never a choice.
 if kind=="down":
  pressed=_button(p)
  return
 var action=pressed
 if kind!="move" or _button(p)!=action:pressed=""
 if kind!="up" or action=="" or action!=_button(p):return
 if action in choices:_open(h,action)
 elif action=="leave":_leave()
 elif action=="resume":mode="play"
 elif action=="restart":
  game.restart()
  if not game.done:
   h.time=0.
   h.until=0.
   mode="play"

func draw(h):
 if mode=="lobby":
  _lobby(h)
  return
 if game==null:return
 game.draw(h)
 if mode in ["paused","result"]:_overlay(h)

func _overlay(h):
 h.box(0,0,1000,450,"10283bbf")
 h.box(194,61,612,331,"10233375",28)
 h.box(194,54,612,331,"ffefc8",28)
 h.box(201,61,598,317,"fffbeb",23)
 for side in [-1,1]:
  h.dot(500+side*297,270,12,"163545")
 for i in 35:h.box(221+16*i,269,9,2,"d8bb94")
 var paused=mode=="paused"
 var heading="Round paused" if paused else ("First stamp!" if first else ("Personal best!" if high else "Round complete"))
 if not paused and not recorded:heading="No score recorded"
 h.text(heading,500,104,29,"195752",476)
 var label=title()
 if not paused and recorded:label+="   ·   %d"%points
 h.text(label,500,170,37,"173848",460)
 var detail="Resume to keep playing. Restart or leave to discard this round."
 if not paused:
  detail="Try another round." if not recorded else "Best   %d      /      Plays   %d"%[h.data[code].best,h.data[code].plays]
  if recorded:
   _seal(h,726,109,1.+.18*sin(PI*minf(1.,elapsed*4.)))
   if h.sim.local and not h.sim.saved:detail+="     ·     Save pending"
 h.text(detail,500,229,18,"426661",555)
 _button_face(h,LEAVE,"Hall" if station==32 else "Leave","leave","e3ede6")
 if paused:_button_face(h,RETRY,"Restart","restart","ffd6ae")
 _button_face(h,REPLAY,"Resume" if paused else "Play again","resume" if paused else "restart","ffbf54")

func _button_face(h,r,label,action,tint):
 var down=pressed==action
 h.btn(r.position.x,r.position.y+(2 if down else 0),r.size.x,r.size.y,label,Color(tint).darkened(.1 if down else 0.),"214852",20)

func _seal(h,x,y,k):
 h.dot(x,y,23*k,"c35239")
 h.dot(x,y,20*k,"fff2cc")
 h.dot(x,y,18*k,"c35239")
 var star=PackedVector2Array()
 for j in 10:star.append(Vector2(x,y)+Vector2.from_angle(j*TAU/10.-PI*.5)*k*(15. if j%2==0 else 7.))
 h.poly(star,"fff2cc")

func _lobby(h):
 if foyer.begin("lanterns",h.FIELD,"214d57"):_build_gallery(h.sim.night())
 for i in choices.size():
  var toy=foyer.nodes[choices[i]]
  toy.rotation.y=.23*sin(h.time*.9+i*1.8)
  toy.position.y=.83+.05*sin(h.time*2.+i)
  if pressed==choices[i]:toy.position.y+=.16
 foyer.paint(h)
 h.box(249,8,502,44,"113742f6",22)
 h.text("Pick an exhibit to earn a passport stamp",500,29,20,"fff0c6",465)
 for i in choices.size():
  var key=choices[i]
  var x=card(i).get_center().x
  var entry=h.data.get(key,{})
  h.box(x-112,271,224,154,"112b36a0",19)
  h.box(x-112,266,224,154,"fff6dc",19)
  h.text(TITLES[key],x,290,23,"184853",192)
  h.text(HINTS[key],x,318,17,"48646a",202)
  h.text("Best  %d     Plays  %d"%[entry.best,entry.plays] if entry else "No stamp yet",x,344,16,"216c69",193)
  h.btn(x-100,365,200,45,"Play again" if entry else "Visit",TINT[key] if pressed!=key else "ffce62","143e49",19)
  if entry:_seal(h,x+89,267,.82)

# A small wood-paneled gallery. The 20 m wide orthographic view maps each
# display center to the same tap target even if only one exhibit is ready.
func _build_gallery(night):
 var p=foyer.painter()
 foyer.ortho(9.,Vector3(0,4,22))
 # Warm pools of light fall across the paneling behind each lantern.
 if night:
  for node in foyer.room.get_children():
   if node is DirectionalLight3D:node.light_energy=.68
   if node is WorldEnvironment:node.environment.ambient_light_energy=.6
 var wall="254457" if night else "357475"
 var brass="ffbd61"
 var timber="89483c"
 p.b(0,1,-3,23,14,.4,wall)
 p.b(0,-3,5.44,22,3.8,.26,"663f39")
 p.b(0,-1.18,5.55,22,.092,.16,brass)
 for j in 45:
  var x=(j-22)*.5
  p.b(x,1,-2.75,.044,12,.12,"1f4050" if night else "326568")
  p.b(x,-1.24,1,.487,.21,11,"925443" if j%2 else "a36349")
 for y in [-.77,3.36]:
  p.b(0,y,-2.49,21,.18,.4,timber)
  p.b(0,y+.1,-2.27,21,.04,.06,brass)
 # Strings of warm bulbs and paper lanterns between the display bays.
 for i in choices.size()+1:
  var x=(i-choices.size()*.5)*4.8
  if night:
   var bulb=OmniLight3D.new()
   bulb.position=Vector3(x,2.12,-.73)
   bulb.light_color=Color("ffb552")
   bulb.light_energy=2.5
   bulb.omni_range=4.6
   foyer.room.add_child(bulb)
  p.tube(x,1.4,-1.97,.14,6,timber)
  p.tube(x,2.98,-1.56,.025,.95,"583831")
  p.oval(x,2.14,-1.57,.36,.5,.36,"ef7943")
  p.oval(x,2.14,-1.56,.256,.46,.377,"ffb938")
  for k in [-1,1]:
   p.tube(x,2.14+k*.46,-1.57,.19,.11,"623330")
   p.tube(x,2.14+k*.17,-1.57,.35,.049,"ffe094")
   for j in 3:
    p.oval(x+.17*k*(1+j),-.05+.23*j,-1.2,.16,.58,.18,"629455" if j==1 else "408364",-k*(19+10*j))
  p.tapered(x,-.58,-1.15,.32,.68,"dc8252")
  p.tube(x,-.2,-1.15,.45,.17,"ffbb77")
 for i in choices.size():
  var x=(card(i).get_center().x-500.)/50.
  for j in 13:
   var y=3.24-.57*sin(PI*j/12.)
   if j<12:
    var next_y=3.24-.57*sin(PI*(j+1)/12.)
    p.b(x+(j-5.5)*.35,(y+next_y)*.5,-2.18,.397,.04,.04,"723d32",rad_to_deg(atan2(next_y-y,.35)))
   p.oval(x+(j-6)*.35,y,-2.05,.072,.09,.075,"fff3bb" if j%2 else brass)
  p.tube(x,-.97,.05,1.86,.34,timber)
  p.tube(x,-.78,.05,1.79,.12,brass)
  p.tube(x,-.63,.05,1.75,.24,"fff1cb")
  p.tube(x,-.53,.05,1.64,.09,TINT[choices[i]])
  p.oval(x,-.46,.05,1.16,.025,.71,"8b705a")
 foyer.put("gallery",p)
 for i in choices.size():
  var key=choices[i]
  _souvenir(p,key)
  foyer.put(key,p,Vector3((card(i).get_center().x-500.)/50.,.83,0))
 foyer.finish(p)

# A rounded rectangular shell facing the visitor, batched with its trim.
func _shell(p,y,z,w,h,d,r,color):
 p.b(0,y,z,w-2.*r,h,d,color)
 for side in [-1,1]:
  var x=side*(w*.5-r)
  p.b(x+side*r*.5,y,z,r,h-2.*r,d,color)
  for top in [-1,1]:p.tube(x,y+top*(h*.5-r),z,r,d,color,0,90)

func _souvenir(p,key):
 var cream="fff1cc"
 var ink="233950"
 var gold="ffb137"
 match key:
  "aquarium":
   for sign_y in [-1,1]:
    p.oval(-1.04,sign_y*.26,0,.55,.34,.19,"e76746",sign_y*-34)
    p.oval(-.16,sign_y*.59,0,.55,.35,.14,"ec6a37",sign_y*-22)
   p.oval(.11,0,0,1.13,.74,.62,"ff8735")
   p.oval(-.15,0,0,.28,.754,.66,cream,8)
   p.oval(.04,-.2,.55,.42,.24,.17,"eb6a30",15)
   p.oval(.74,.14,.46,.2,.21,.1,ink)
   p.oval(.8,.21,.55,.069,.076,.041,"ffffff")
   for i in 3:p.oval(1.3+.18*(i%2),.24+.33*i,.1,.085+.034*i,.085+.034*i,.1,"baf6f0")
  "glass":
   for k in [-1,1]:
    p.tube(0,k*.92,0,.77,.17,ink)
    p.tube(0,k*.8,0,.81,.08,gold)
   for i in 12:
    var a=i*TAU/12.
    p.oval(.63*cos(a),0,.63*sin(a),.32,.89,.32,["ff8940","ffd566","ffb138"][i%3])
   p.tube(0,0,0,.98,.062,"fff19a")
   for j in 11:
    var a=PI*j/10.
    p.oval(.34*cos(a),.99+.33*sin(a),0,.067,.066,.08,gold)
  "radio":
   p.b(.63,.84,-.17,.053,1.02,.065,cream,-25)
   p.oval(.85,1.32,-.17,.09,.09,.09,gold)
   _shell(p,0.,0.,2.43,1.61,.91,.24,"a74434")
   _shell(p,.02,.42,2.28,1.45,.17,.18,"fa8057")
   for x in [-.81,.81]:p.oval(x,-.82,0,.22,.09,.29,ink)
   p.tube(-.46,0,.54,.62,.17,cream,0,90)
   p.tube(-.46,0,.64,.51,.09,ink,0,90)
   for j in range(-3,4):p.b(-.46,.124*j,.7,.97-.04*j*j,.052,.04,"d99968")
   p.b(.59,.34,.54,.85,.29,.1,ink)
   for j in 7:p.b(.29+.1*j,.34,.611,.034,.115,.04,cream if j!=4 else gold)
   for x in [.38,.88]:
    p.tube(x,-.26,.59,.2,.23,cream,0,90)
    p.b(x,-.22,.723,.046,.14,.02,ink,20)
  "photos":
   _shell(p,0.,.03,2.47,1.56,1.,.18,ink)
   _shell(p,.55,.05,2.53,.51,1.06,.13,"ffe2ab")
   for j in 5:p.b(-1.+.1*j,-.2,.54,.04,.72,.024,"415567")
   p.b(-.22,.87,0,.83,.45,.83,ink)
   p.b(-.22,.87,.46,.49,.21,.08,"8fcfcd")
   p.tube(.83,.86,.03,.21,.18,"f97648")
   p.b(-.94,.57,.62,.36,.22,.12,"ffffff")
   for i in 4:p.tube(.17,-.12,.61+i*.13,.75-.13*i,.19,[cream,ink,"439da8","15334c"][i],0,90)
   p.oval(.02,.01,1.131,.11,.11,.056,"a9f0e9")

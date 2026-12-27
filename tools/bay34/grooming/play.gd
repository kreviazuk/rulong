extends SceneTree

# Real Coast menus and input. The only new connection in this preview is
# the workshop door on the original Pet walk sheet. No user slot is opened.
const Bridge=preload("res://scripts/features/bay34/grooming/bridge.gd")
const Family=preload("res://scripts/features/lights/pets_book.gd")
const PREFIX="screen/coast/"
const AREAS=["back","side","paws","tail"]

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

var g
var f
var bridge
var a
var old={}
var checks=0
var failed=0
var errors=Errors.new()
var headless=DisplayServer.get_name()=="headless"
var visual=false

func _init():
 run.call_deferred()

func run():
 var args=OS.get_cmdline_user_args()
 var auto="--auto" in args
 if not await start_game(auto):return
 if not auto:
  if "--demo" not in args:
   await household()
  if "--zh" in args:g.toggle_language()
  root.title="Maple Bay  |  Grooming  |  Clock > Bay Life > Pet walk"
  print("Choose the workshop on the Pet walk sheet. Drag tools over the animal, release and calm after the shake. Esc to leave. In-memory practice only.")
  if await pet_menu():return
 else:
  check(await circuit()==true,"full player and shop visits")
 await finish("play")

func start_game(auto):
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (headless and (visual or not auto)):
  printerr("Use -- --smoke --coast. Manual play and --visual require a graphics display.")
  quit(2)
  return false
 OS.add_logger(errors)
 if headless:
  # The dummy DisplayServer otherwise reports a square 1x1 window.
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
  root.content_scale_size=Vector2i(1000,500)
 seed(3428)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 f=g.venues.coast
 bridge=Bridge.new()
 bridge.attach(g)
 await frames(4)
 check(g.testing and g.sim.is_solo() and not g.sim.local and g.slots==null and g.language.path=="","in-memory life, slots and preferences")
 check(f.integrated and f.active and f.mode=="walk" and g.page==f.PAGE,"real Coast")
 print("GROOMING display=",DisplayServer.get_name()," view=",g.view)
 return true

# Adopt with the real household APIs. My Puppy's Cream is also usable in
# a household which already has Froth and her kitten.
func household():
 check(Family.act(g.sim,"adopt",1)!="","adopt Froth")
 check(Family.act(g.sim,"pair",2)!="" and g.sim.sleep_at(3) and g.sim.sleep_at(3),"kitten born")
 check(Family.act(g.sim,"name",6)!="" and Family.act(g.sim,"groom")!="","name Miso and collect original care once")
 await puppy()

func puppy():
 var p=g.venues.pastimes
 p.mode="pet"
 p.pet(g,"switch")
 p.pet(g,"adopt")
 p.mode="hub"
 var data=JSON.parse_string(JSON.stringify(g.s))
 check(g.sim.valid(data) and Family.H.dog(data).get("id")==1,"legacy My Puppy JSON")
 g.s.extensions=data.extensions
 await frames(6)
 var pet=f.companions.pets.snapshot()
 check(pet.name=="Cream" and pet.visible and pet.leashed and Family.H.dog(g.s).follow,"one following legacy dog")

func check(ok,label):
 checks+=1
 if ok:return true
 failed+=1
 printerr("FAIL ",label," / ",f.mode if f!=null else "closed"," / ",a.state.phase if a and not a.state.is_empty() else "outside")
 return false

func frames(n=2):
 for i in n:
  await process_frame
  if headless:RenderingServer.force_draw(false)

func touch(p,pressed,id=3,canceled=false):
 var e=InputEventScreenTouch.new()
 e.position=p
 e.pressed=pressed
 e.index=id
 e.canceled=canceled
 root.push_input(e,true)

func motion(p,delta,id=3):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=p
 e.relative=delta
 root.push_input(e,true)

func tap(p):
 touch(p,true)
 touch(p,false)

func key(code,down):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 root.push_input(e,true)

func visible_point(p):
 return p.is_finite() and Rect2(Vector2.ZERO,g.view).has_point(p)

func street(op):
 for item in g.hitboxes:
  if item[1]!=PREFIX+op:continue
  var p=item[0].get_center()
  if not check(visible_point(p) and g.get_hit(p)==item[1],"street target "+op):return false
  tap(p)
  await frames()
  return true
 return check(false,"missing street button "+op)

func pet_menu():
 await frames()
 for op in ["menu","bay32","pets"]:
  if not await street(op):return false
 return check(g.page==f.PAGE and f.mode=="pets","clock opens Pet walk")

func counts():
 return [get_node_count(),root.find_children("*","SubViewport",true,false).size()]

func enter():
 if f.mode=="walk" and not await pet_menu():return false
 var p=bridge.entry_rect.get_center()
 if not check(f.mode=="pets" and bridge.entry_rect.has_area() and visible_point(p),"workshop entry on pet sheet"):return false
 old={"life":g.s.duplicate(true),"point":f.point,"heading":f.heading,"camera":f.stage.cam.transform,
  "lens":[f.stage.orbit,f.stage.elevation,f.stage.zoom],"pet":f.companions.pets.snapshot(),
  "counts":counts(),"render":f.stage.viewport.render_target_update_mode}
 tap(p)
 await frames(3)
 a=bridge.activity
 if not check(a!=null and a.active and a.state.phase=="welcome","open welcome"):return false
 check(not g.is_processing() and f.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"street frozen")
 check(counts()[1]==old.counts[1]+1 and is_instance_valid(a.vp),"one workshop viewport")
 print("GROOMING mount ",a.state.profile.name," [nodes, views] ",old.counts," -> ",counts()," tier=",f.quality," vp=",a.vp.size)
 return true

func press(op):
 var p=a.ui.center(op)
 if not check(visible_point(p) and a.ui.hit(p)==op,"visible action "+op):return false
 tap(p)
 await frames()
 return true

func leave():
 var vp=a.vp
 if not await press("done" if a.state.phase=="review" else "exit"):return false
 await frames(3)
 a=null
 if not check(bridge.activity==null and g.page==f.PAGE and f.mode=="pets" and g.is_processing(),"return to pet menu"):return false
 check(not is_instance_valid(vp) and counts()==old.counts,"workshop nodes and viewport released")
 check(f.stage.viewport.render_target_update_mode==old.render,"original street rendering restored")
 check(f.point==old.point and f.heading==old.heading and [f.stage.orbit,f.stage.elevation,f.stage.zoom]==old.lens,"position and lens settings restored")
 check(f.stage.cam.transform.is_equal_approx(old.camera),"camera restored")
 var pet=f.companions.pets.snapshot()
 for prop in ["id","name","action","pos","leashed","visible"]:
  check(pet[prop]==old.pet[prop],"companion restored "+prop)
 check(g.s==old.life and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"unchanged valid life, including progress, rewards and identity")
 print("GROOMING release [nodes, views] ",counts()," pet=",pet.id)
 return true

# A pass is a real drag on the projected surface. Use the fur direction,
# shorten near the edge of a paw and lift before returning for another pass.
func strip(zone,reverse=false):
 var p=a.art.point(zone)
 var d=a.art.grain(zone)
 if not visible_point(p) or a.art.pick(p)!=zone or a.ui.hit(p)!="" or not d.is_normalized():return []
 var ends=[]
 for sign_ in [-1.,1.]:
  var end=p
  for i in range(3,34,3):
   var q=p+d*sign_*i
   if not visible_point(q) or a.art.pick(q)!=zone or a.ui.hit(q)!="":break
   end=q
  ends.append(end)
 if reverse:ends.reverse()
 return ends

func swipe(zone,reverse=false,photo=""):
 var path=strip(zone,reverse)
 if path.is_empty() or path[0].distance_to(path[1])<3.:
  return check(false,"unreachable "+zone+" at "+str(a.art.point(zone)))
 var p=path[0]
 touch(p,true)
 var steps=ceili(p.distance_to(path[1])/18.)
 for i in steps:
  var q=path[0].lerp(path[1],float(i+1)/steps)
  motion(q,q-p)
  p=q
 if photo!="":await shoot(photo)
 touch(p,false)
 await frames(1)
 return true

func shoot(_label):
 # Screenshots and metrics belong to the test runner.
 pass

func pass_all(tool,photo):
 var field={"soap":"dirt","rinse":"foam","dryer":"wet","brush":"brush"}[tool]
 var goal=1. if tool=="brush" else 0.
 if not check(a.state.tool==tool,"tool "+tool):return false
 for zone in AREAS:
  var part=a.state.zones[zone]
  var n=0
  while part[field]!=goal and n<65 and not a.state.tense:
   var capture=photo if zone=="side" and n==0 else ""
   if not await swipe(zone,false,capture):return false
   n+=1
  if not check(part[field]==goal and n>0,tool+" "+zone+" "+str(part)):return false
 return true

func visit(tag):
 var s=a.state
 if not await press("next") or not check(s.phase=="inspect","coat inspection"):return false
 if tag=="kitten":await shoot("kitten-inspect-zh-low")
 if not await press("next") or not check(s.phase=="wash","wash station"):return false
 var dog=tag=="dog"
 if not await pass_all("soap","dog-soap-en-high" if dog else ""):return false
 if not await press("rinse"):return false
 if not await pass_all("rinse","dog-rinse-en-high" if dog else ""):return false
 if not check(s.phase=="dry" and s.shake>0. and s.tense,"shake after final rinse"):return false
 if dog:await shoot("dog-shake-en-high")
 if not await press("calm") or not check(not s.tense and s.comfort==1. and s.shake==0.,"reassured after release"):return false
 if s.direction!=s.preferred and not await press("direction"):return false
 if not await pass_all("dryer","dog-dry-en-high" if dog else ""):return false
 if not await pass_all("brush","dog-brush-en-high" if dog else ""):return false
 if not check(s.phase=="style","ready to style"):return false
 if not await press("gold") or not check(s.scarf=="gold" and s.hint=="scarf","try a different scarf"):return false
 if dog:await shoot("dog-gold-en-high")
 if not await press(s.wanted) or not await press("next"):return false
 if not check(s.phase=="review" and s.scarf==s.wanted,"requested scarf in mirror"):return false
 if dog:await shoot("dog-review-en-high")
 if tag=="cat":await shoot("cat-review-zh-low")
 if tag=="demo":await shoot("demo-review-en")
 print("GROOMING complete ",tag," ",s.profile.name," scarf=",s.scarf," tier=",f.quality)
 return true

func circuit():
 if not await enter() or not check(a.state.profile.demo,"shop pet"):return false
 if not await visit("demo") or not await leave():return false
 if not await street("pets:close") or not check(Family.current(g.s)==0,"no implicit adoption"):return false
 await puppy()
 if not await enter() or not check(a.state.profile.name=="Cream" and not a.state.profile.demo,"own dog"):return false
 if not await visit("dog") or not await leave():return false
 if not await enter() or not check(a.state.profile.name=="Cream" and a.state.scarf=="","fresh visit"):return false
 if not await leave() or not await street("pets:close"):return false
 return check(f.mode=="walk" and f.companions.pets.snapshot().visible and Family.H.dog(g.s).follow,"back on foot with Cream")

func finish(label):
 bridge.detach()
 a=null
 bridge=null
 if f.active:f.close(g)
 g.queue_free()
 f=null
 g=null
 await frames(5)
 check(not errors.found,"no runtime, resource or shader errors")
 OS.remove_logger(errors)
 print("GROOMING ",label," checks=",checks," failures=",failed)
 quit(mini(1,failed))

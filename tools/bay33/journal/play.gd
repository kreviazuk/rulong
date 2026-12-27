extends SceneTree

# Bridge only the missing 0.33 routes. The clock menu, H key, walking,
# residents, viewports, lighting and Pocket Phone data belong to main.tscn.
const Journal=preload("res://scripts/features/bay33/journal/main.gd")
const Book=preload("res://scripts/features/bay33/journal/rules/book.gd")
const Phone=preload("res://scripts/features/lights/phone.gd")
const KEY="bay33_journal"

class Relay extends Node:
 var host
 func _process(dt):
  if not host:return
  if host.j.page!="":
   host.j.tick(host.g,host.f,dt)
  elif host.g.page==host.f.PAGE and host.f.mode=="photo":
   host.f.back(host.g)
   host.open_book("camera")
 func _input(event):
  if not host:return
  if host.j.page!="":
   if host.j.capture_input(host.g,host.f,event):get_viewport().set_input_as_handled()
  elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_J,KEY_F1,KEY_F2]:
   if host.g.page==host.f.PAGE and host.f.mode=="walk":
    if event.keycode==KEY_J:host.open_book("album")
    else:host.visit(event.keycode==KEY_F2)
    get_viewport().set_input_as_handled()
 func _notification(what):
  if not host:return
  # Multiple desktop test windows can trade focus while running in parallel.
  if what==NOTIFICATION_APPLICATION_PAUSED or (what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and not host.automatic):
   host.j.suspend()
  elif what==NOTIFICATION_APPLICATION_RESUMED or (what==NOTIFICATION_WM_WINDOW_FOCUS_IN and not host.automatic):
   host.j.resume()
  elif what==NOTIFICATION_WM_CLOSE_REQUEST:
   host.j.release()

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

var g
var f
var j
var relay
var disk:FileAccess
var errors=Errors.new()
var checks=0
var failed=0
var writes=0
var reject=false
var mock_count=0
var automatic=false
var headless=DisplayServer.get_name()=="headless"

func _init():run.call_deferred()

func run():
 automatic="--auto" in OS.get_cmdline_user_args()
 if not start():return
 if not automatic:
  root.title="Maple Bay   |   H Photo   J Journal   F1 Café   F2 Quay   Esc Back"
  print("Clock > Photo or H. Drag to compose, pinch or scroll to zoom. Try a portrait at the café or beside a nearby neighbor. Use F1 for the café, F2 for the south quay, or walk there. Keep a picture, edit its English note and save. J reopens the album. Esc goes back. This preview uses a temporary life.")
  return
 await frames(3)
 var complete=await demo()
 check(complete==true,"completed camera, edit, return and re-entry")
 await finish("Journal play")

func start():
 var args=OS.get_cmdline_user_args()
 if "--coast" not in args or "--smoke" not in args or (headless and ("--visual" in args or not automatic)):
  printerr("Pass -- --smoke --coast and use --auto for headless previews")
  quit(2)
  return false
 OS.add_logger(errors)
 seed(3320)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 f=g.venues.coast
 j=Journal.new()
 j.attach(g,f)
 relay=Relay.new()
 relay.host=self
 root.add_child(relay)
 check(g.testing and g.sim.is_solo() and not g.sim.local and g.slots==null and g.language.path=="","isolated life and locale")
 check(f.active and f.integrated and f.mode=="walk","real coast")
 return true

# Two reproducible walking positions in this preview, with no progress award.
func visit(south):
 g.clear_inputs()
 f.guide.clear()
 f.jump(g,0)
 if south:
  f.point=Vector2(-63.,52.)
  f.heading=PI-.09
  f.stage.orbit=f.heading
  f.stage.elevation=.02
  f.stage.zoom=8.
  f.stage.update(0.,f.point,f.heading,false,true)
 f.tick(g,0.)

# A throwaway transaction stands in for registration of the new key.
# Validate the old save separately. Never feed an unknown key to Life.save.
func unpack(file):
 if not file:return {}
 file.seek(0)
 var parsed=JSON.parse_string(file.get_as_text())
 if not parsed is Dictionary:return {}
 var lights=parsed.get("extensions",{}).get("lights",{})
 var data=lights.get(KEY)
 lights.erase(KEY)
 if not g.sim.valid(parsed) or not Book.valid(data,parsed):return {}
 return {"state":parsed,"data":data}

func persist(phone,data):
 if reject:return false
 var state=g.s.duplicate(true)
 var lights=state.extensions.get_or_add("lights",{})
 lights.phone=phone
 if not g.sim.valid(state) or not Book.valid(data,state):return false
 lights[KEY]=data
 var next=FileAccess.create_temp(FileAccess.READ_WRITE,"maple_bay33_20","json")
 if not next:return false
 next.store_string(JSON.stringify(state))
 next.flush()
 if next.get_error()!=OK or unpack(next).is_empty():return false
 disk=next
 writes+=1
 return true

func open_book(page):
 var saved=unpack(disk)
 if disk and saved.is_empty():
  check(false,"refuse corrupt temporary save")
  return
 var context={"page":page,"data":saved.get("data",{}),"persist":persist}
 if headless:context.mock=mock_shot
 j.open(g,f,context)

func mock_shot():
 mock_count+=1
 var image=Image.create(420,210,false,Image.FORMAT_RGB8)
 image.fill(Color.from_hsv(fposmod(mock_count*.23,1.),.45,.7))
 return Marshalls.raw_to_base64(image.save_jpg_to_buffer(.8))

func check(ok,label):
 checks+=1
 if ok:return
 failed+=1
 printerr("FAIL ",label," [",f.mode," / ",j.page," / ",j.mode,"]")

func frames(n=2):
 for i in n:
  await process_frame
  if headless:RenderingServer.force_draw(false)

func touch(p,down,id=4,canceled=false):
 var event=InputEventScreenTouch.new()
 event.index=id
 event.position=p
 event.pressed=down
 event.canceled=canceled
 root.push_input(event,true)

func key(code):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=true
 root.push_input(event,true)
 event.pressed=false
 root.push_input(event,true)

func tap(point):
 touch(point,true)
 touch(point,false)

func street_button(name):
 await frames()
 var cmd="screen/coast/"+name
 for item in g.hitboxes:
  if item[1]==cmd:
   var center=item[0].get_center()
   check(g.get_hit(center)==cmd,"street hit "+name)
   tap(center)
   return true
 check(false,"missing street control "+name)
 return false

func press(name):
 await frames()
 var id="journal:"+name
 if not j.hot.has(id):
  check(false,"missing "+id+" in "+str(j.hot.keys()))
  return false
 var button=j.hot[id]
 check(Rect2(Vector2.ZERO,g.view).grow(.5).encloses(button),"visible "+id)
 tap(button.get_center())
 return true

func enter_clock():
 if not await street_button("menu"):return false
 if not await street_button("eye"):return false
 await frames(3)
 check(j.page=="camera" and not g.ui.visible,"Photo opens the viewfinder")
 return j.page=="camera"

func shutter():
 if not await press("shutter"):return false
 for i in 8:
  await frames(1)
  if j.page=="review":break
 check(j.page=="review" and j.pending.size()==6,"one reviewable photo")
 return j.page=="review"

func demo():
 if not await enter_clock():return false
 if not await press("selfie") or not await shutter():return false
 if not await press("keep") or not await press("edit"):return false
 if not await press("suggest") or not await press("save"):return false
 var note=j.note
 var row=j.album[0].duplicate()
 if not await press("back") or not await press("back"):return false
 check(j.page=="" and g.ui.visible,"back on the street")
 key(KEY_J)
 await frames(3)
 check(j.page=="album" and j.album.size()==1 and j.album[0]==row and j.note==note and not note.is_empty(),"original image and diary reopen")
 return true

func finish(label):
 relay.host=null
 relay.queue_free()
 j.release()
 j.release()
 disk=null
 f.close(g)
 g.queue_free()
 for i in 4:await process_frame
 check(not errors.found,"no script, shader or rendering errors")
 OS.remove_logger(errors)
 print(label,": ",checks," checks, commits=",writes,", failures=",failed)
 quit(mini(1,failed))

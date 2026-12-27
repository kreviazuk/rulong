extends "res://tools/coast_test.gd"

# Production input, save validators and game screens. The only substitutes
# are a scripted voice device and one synthetic JPEG when running headless.
const Voice=preload("res://tools/bay33/dialogue/voice.gd")
var social
var j
var chat
var v
var output=""

func shot(label):
 if not visual:return
 for i in 4:await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.get_size()==DisplayServer.window_get_size() and img.save_jpg(output+label+".jpg",.92)==OK,"visual "+label)

func pause_cycle(module):
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(module._paused,"stay paused until app resumes")
 g._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not module._paused,"resume after both notifications")

func open_feature(key):
 await tap(C+"menu")
 await tap(C+"bay32")
 await tap(C+"bay33")
 await tap(C+"more:"+key)
 await frame()

func overlay(id,journal=false):
 await frame()
 var targets=j.hot if journal else v.targets
 if not targets.has(id):
  check(false,"missing "+id+" on "+j.page+" / "+v.panel)
  return
 var p=targets[id].get_center()
 touch(2,p,true)
 touch(2,p,false)
 await frame()

func photo():
 var img=Image.create(420,210,false,Image.FORMAT_RGB8)
 img.fill(Color("4488c0"))
 return Marshalls.raw_to_base64(img.save_jpg_to_buffer(.8))

func notice_buttons():
 var lights=g.venues.lights
 for key in ["phone","hearth","family"]:
  g.venues.daily.open(g)
  lights.open(g)
  lights.push_page(g,key)
  check(v.open(g,f,{"notice":true}),"incoming on "+key)
  await frame()
  var box=v.targets.get("open",Rect2())
  check(box.has_area() and Rect2(lights.origin(g),Vector2(1000,50)).encloses(box),"incoming stays in header "+key)
  var clear=true
  for pair in g.hitboxes:
   if pair[0].intersects(box):clear=false
  check(clear,"incoming clear of existing controls "+key)
  await shot("notice-"+key)
  await overlay("open")
  check(v.busy(),"open from "+key)
  v.back(g,f)
  lights.street(g)
  await frame()

func visitors():
 await open_feature("visitors")
 check(v.panel=="offer" and v.busy(),"active invitation")
 if not v.busy():return
 pause_cycle(v)
 await shot("visitors")
 var old=g.s.duplicate(true)
 g.sim.path=slot+"/not-a-directory/file"
 await overlay("accept")
 check(g.s==old and not g.sim.saved and v.panel=="offer" and v.error!="","visitor rollback")
 g.sim.path=slot
 await overlay("defer")
 check(v.panel=="result" and v.latest().get("choice")=="defer","defer invitation")
 check(g.Life.new(true,slot).s.extensions.lights.get(v.Book.KEY)==JSON.parse_string(JSON.stringify(v.latest())),"reload invitation")
 await overlay("close")
 check(not social.busy(),"back from invitation")

func dialogue():
 var old=g.venues.learning.chat
 await open_feature("dialogue")
 check(g.venues.learning.mode=="dialogue","new directory")
 check(g.hitboxes.filter(func(row):return row[1].begins_with(L+"talk:")).size()==19,"all adult contacts")
 await shot("neighbors")
 chat.simulated=true
 chat.voice=Voice.new()
 chat.voice.plugin.missing=true
 await tap(L+"talk:0")
 await frame()
 check(g.page==chat.PAGE and chat.state.phase=="idle","open neighborhood chat")
 if g.page!=chat.PAGE:return
 pause_cycle(chat)
 await shot("dialogue")
 check(not chat.state.mic and chat.memory_data.has("people"),"existing event and no mic")
 var disk=g.Life.new(true,slot)
 check(disk.s.extensions.lights.get(chat.Book.KEY)==JSON.parse_string(JSON.stringify(chat.memory_data)),"reload chat index")
 g.venues.learning.input.text="Do you like flowers?"
 await tap("dialogue:send")
 for i in 3:await frame()
 check(chat.state.source=="missing" and chat.state.phase=="reply","missing model uses local prompts")
 chat.voice.plugin.missing=false
 chat.voice.plugin.delay=1
 g.venues.learning.input.text="What color would you pick?"
 await tap("dialogue:send")
 for i in 4:await frame()
 check(chat.state.source=="mock","voice bridge routed")
 g.back()
 await frame()
 check(g.venues.learning.chat==old and g.venues.learning.mode=="dialogue","restore old learning objects")
 await tap(L+"talk:19")
 await frame()
 check(chat.state.get("npc")==19,"last contact")
 g.back()
 g.back()
 await frame()
 check(g.page==f.PAGE and f.mode=="walk","back to street")
 await tap(C+"menu")
 await tap(C+"casual")
 await tap(L+"dialogue")
 await frame()
 check(g.venues.learning.mode=="dialogue","entry from existing casual contacts")
 g.back()
 await frame()
 check(g.venues.learning.mode=="contacts","return to existing contacts")
 g.back()
 await frame()

func journal():
 var original=g.s.duplicate(true)
 await open_feature("journal")
 check(j.page=="camera" and not g.ui.visible,"camera through real menu")
 if j.page!="camera":return
 pause_cycle(j)
 await shot("camera")
 if DisplayServer.get_name()=="headless":j._mock=photo
 await overlay("journal:shutter",true)
 for i in 3:await frame()
 check(j.page=="review" and original==g.s,"shutter preview only")
 g.sim.path=slot+"/not-a-directory/file"
 await overlay("journal:keep",true)
 check(j.page=="review" and original==g.s and not g.sim.saved,"photo transaction rollback")
 g.sim.path=slot
 await overlay("journal:keep",true)
 check(j.page=="album" and j.album.size()==1,"save a photo")
 await overlay("journal:edit",true)
 if not is_instance_valid(j.editor):
  check(false,"editor mounted")
  return
 j.editor.text="I walked by the harbor."
 await overlay("journal:save",true)
 var disk=g.Life.new(true,slot)
 var town=disk.s.extensions.lights
 check(disk.source=="primary" and disk.valid(disk.s),"integrated save loads on disk")
 check(j.Book.entry(town.get(j.Book.KEY,{}),town.get("phone",{}).get("album",[]),0).get("text")=="I walked by the harbor.","caption and photo reload together")
 g.back()
 g.back()
 await frame()
 check(j.page=="" and g.ui.visible and g.page==f.PAGE,"restore HUD on back")
 var lights=g.venues.lights
 g.venues.daily.open(g)
 lights.open(g)
 lights.push_page(g,"phone")
 var h=lights.desk
 var row=h.data.album[0].duplicate(true)
 var before=g.s.duplicate(true)
 g.sim.path=slot+"/not-a-directory/file"
 check(not social.keep_photo(h,row) and before==g.s,"legacy camera rollback")
 g.sim.path=slot
 check(social.keep_photo(h,row),"insert identical legacy frame")
 var captions=g.s.extensions.lights[j.Book.KEY]
 check(j.Book.entry(captions,h.data.album,0).is_empty() and j.Book.entry(captions,h.data.album,1).get("text")=="I walked by the harbor.","same-minute photo preserves original caption")
 h.game.act(h,"tab",3)
 h.game.act(h,"flip",1)
 await frame()
 var hits=h.game.hot.filter(func(row):return row[1]=="journal")
 check(hits.size()==1,"phone album journal action")
 if not hits:return
 var p=lights.origin(g)+Vector2(0,50)+hits[0][0].get_center()
 touch(2,p,true)
 touch(2,p,false)
 await frame()
 check(j.page=="album" and j.album.size()==2 and j.index==1 and not lights.opened,"phone jump into shared album")
 await shot("album")
 g.back()
 g.back()

func home():
 f.enter_home(g)
 await frame()
 var old=g.s.duplicate(true)
 await tap(C+"visitors")
 await frame()
 check(f.mode=="home" and g.s==old and not v.busy() and g.expires>g.time,"home entry shows no second invitation")
 f.leave_home(g)
 await frame()

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:
  if DisplayServer.get_name()=="headless":
   quit(2)
   return
  var size=DisplayServer.window_get_size()
  output=ProjectSettings.globalize_path("user://bay33-social/%dx%d/"%[size.x,size.y])
  DirAccess.make_dir_recursive_absolute(output)
  print("SOCIAL VISUAL ",output)
 seed(3320)
 slot="user://qa-bay33-social-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 g=load("res://main.tscn").instantiate()
 var sim=g.Life.new(false)
 sim.choose_start("solo")
 sim.s.pace=false
 sim.s.rent=7
 sim.s.time=480.
 sim.extension_state("seasons").seed=3319
 var plans=g.Life.FriendBook
 plans.plan(sim,1,1,sim.s.day)
 plans.finish(sim,1,1,plans.PLACES[1],true)
 for id in sim.Lights.Residents.IDS:sim.reward(id,12)
 sim.local=true
 sim.path=slot
 sim.save()
 g.sim=g.Life.new(true,slot)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 social=g.venues.social33
 j=social.journal
 chat=social.dialogue
 v=social.visitors
 if "--zh" in args and not g.language.chinese:g.toggle_language()
 await frame()
 check(g.sim.source=="primary" and g.sim.valid(g.s) and not g.s.extensions.get("lights",{}).has(j.Book.KEY),"load pre-update life")
 if not failed:await notice_buttons()
 if not failed:await visitors()
 if not failed:await dialogue()
 if not failed:await journal()
 if not failed:await home()
 var final=g.Life.new(true,slot)
 check(final.source=="primary" and final.valid(final.s),"final slot valid")
 g.queue_free()
 await process_frame
 await process_frame
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
 print("Bay33 social: %d checks, failures=%d"%[checks,failed])
 quit(1 if failed else 0)

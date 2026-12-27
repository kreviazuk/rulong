extends RefCounted

# Activity hosted over Gallery / Tour. The host routes input here instead of
# walking, and owns the return to the very same tour page and camera.
const Book = preload("rules/book.gd")
const Stage = preload("art/stage.gd")
const LabUI = preload("feedback/panel.gd")
const Gestures = preload("gestures.gd")
const QUIZ = [2,6,0,4,7,5,3,1]
const TOOLS = ["brush","tap","pick"]
const OFF = Vector2(-1,-1)

var book
var stage
var panel
var controls = Gestures.new()
var field := Rect2()
var area := Rect2()
var origin := Vector2.ZERO
var hot := {}
var paused := false
var leaving := true
var blocked := false
var confirm := false
var hint := false
var zh := false
var elapsed := 0.
var message := ""
var selected := -1
var tool := "brush"
var yaw := 0.
var zoom := 1.
var target := -1
var found := 0
var contact := OFF
var pressed := ""
var drag := OFF

var _game
var _pocket := {}
var _quality := -1
var _notice := 0.
var _linger := 0.
var _scores := [0,0]

static func entry_label(g) -> String:
 return LabUI.entrance(g.language.chinese)

func start(h):
 release()
 book = Book.new()
 panel = LabUI.new()
 # Deliberately separate from Desk.open and life.s. Only our host can
 # promote a candidate snapshot into its isolated copy of the extension.
 _pocket = h.data
 blocked = not book.restore(_pocket.get("fossil", {}))
 # JSON decodes numbers as floats. Normalize only the desk's local copy
 # before comparing it to the integer snapshot on subsequent changes.
 if not blocked: _pocket.fossil = book.snapshot()
 book.commit = _publish
 leaving = false
 paused = false
 confirm = false
 hint = false
 elapsed = 0.
 _scores = [0,0]
 _focus()

func _publish(draft: Dictionary) -> bool:
 if blocked or leaving or not Book.valid(draft,null): return false
 if _pocket.get("fossil") != book.snapshot(): return false
 if _pocket.has("save_fossil"):
  var save = _pocket.save_fossil
  if not save is Callable or not save.is_valid(): return false
  var saved = save.call(draft.duplicate(true))
  if not saved is bool or not saved: return false
 _pocket.fossil = draft.duplicate(true)
 return true

func mount(_h,g):
 if leaving: return
 _game = g
 _game.clear_inputs()
 _mount_stage()

func _mount_stage():
 controls.forget_meshes()
 if stage != null: stage.release()
 stage = Stage.new()
 _quality = clampi(_game.venues.coast.quality,0,2)
 stage.mount(_game,_quality)
 area = Rect2()
 _resize()
 _sync(0.)
 _freeze()

func _resize():
 var size = _game.get_viewport().get_visible_rect().size
 origin = Vector2(roundf((size.x-1000.)*.5),50.)
 field = Rect2(-origin,size)
 var next = Rect2(field.position.x,0.,size.x-244.,size.y-(178. if book.phase=="build" else 122.))
 if area == next: return
 controls.clear(self)
 hot.clear()
 area = next
 stage.resize(area.size)

func _freeze():
 if stage != null and is_instance_valid(stage.viewport):
  var freeze = paused or leaving or confirm or blocked
  stage.viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if freeze else SubViewport.UPDATE_ALWAYS

func suspend():
 if leaving: return
 paused = true
 controls.clear(self)
 _freeze()

func resume():
 if leaving: return
 paused = false
 _freeze()

func release():
 controls.clear(self)
 controls.forget_meshes()
 leaving = true
 _freeze()
 if book != null: book.commit = Callable()
 if stage != null: stage.release()
 if is_instance_valid(_game): _game.clear_inputs()
 stage = null
 _game = null
 _pocket = {}
 hot.clear()

func back():
 if not paused and not leaving: command("no" if confirm else "exit")

func tick(_h,dt):
 if leaving or paused or not is_instance_valid(_game): return
 if _quality != clampi(_game.venues.coast.quality,0,2): _mount_stage()
 _resize()
 if confirm or blocked: return
 if not is_finite(dt): return
 dt = clampf(dt,0.,.1)
 elapsed += dt
 _notice = maxf(0.,_notice-dt)
 if _notice <= 0.: message = ""
 _linger = maxf(0.,_linger-dt)
 if _linger <= 0. and pressed == "": contact = OFF
 _sync(dt)

func _sync(dt):
 if stage == null: return
 stage.tick({"model":book.model, "label":LabUI.MODELS[book.model], "phase":book.phase, "depth":book.depth,
  "sorted_mask":book.sorted_mask, "slots":book.slots, "turns":book.turns,
  "selected":selected, "hint":hint, "tool":tool, "contact":contact,
  "yaw":yaw, "zoom":zoom},dt)

func draw(h):
 if leaving or stage == null or not is_instance_valid(stage.viewport): return
 _resize()
 zh = _game.language.chinese
 hot.clear()
 h.ui.draw_texture_rect(stage.viewport.get_texture(),area,false)
 if not blocked and not confirm:
  _targets()
 panel.draw(h,self)

# Screen space hit boxes follow joints, including on the far side. Overlap
# is resolved by distance in Gestures. A clipped joint is never a HUD hit.
func _targets():
 var phase = book.phase
 if phase == "kit": return
 var span = {"dig":122.,"sort":128.,"build":54.,"show":67.}[phase]
 for i in 8:
  var p = area.position + stage.point(i)
  if not p.is_finite() or not area.has_point(p): continue
  var id = ("slot:" if phase=="build" else "part:")+str(i)
  hot[id] = Rect2(p-Vector2.ONE*span*.5,Vector2.ONE*span)
 if phase == "build" and selected >= 0:
  var radius = minf(area.size.x*.104,area.size.y*.20)
  hot.preview = Rect2(area.position+stage.preview_point()-Vector2.ONE*radius,Vector2.ONE*radius*2.)

func input(_h,kind,p):
 if leaving: return false
 if not paused: controls.touch(self,kind,p,0)
 return true

func capture_input(_g,_f,e) -> bool:
 if leaving: return false
 if not paused: controls.capture(self,e)
 return true

func _say(code:String):
 message = code
 _notice = 2.8 if code=="save" else 1.7

func _next_piece():
 selected = -1
 var mask = book.slots if book.phase=="build" else book.sorted_mask
 for i in 8:
  if not (mask & (1<<i)):
   selected = i
   return

func _next_label():
 found = _scores[book.model]
 target = -1
 for i in QUIZ:
  if not (found & (1<<i)):
   target = i
   return

func _focus():
 controls.clear(self)
 selected = -1
 yaw = 0.
 zoom = 1.
 tool = "brush"
 _notice = 0.
 message = ""
 target = -1
 if book.phase in ["sort","build"]: _next_piece()
 if book.phase == "show": _next_label()

func _act(op:String,i:int=-1,j:int=-1):
 var old = book.phase
 var previous_turns = book.turns
 var previous_slots = book.slots
 var previous_sort = book.sorted_mask
 var previous_depth = book.depth
 var result = book.act(op,i,j)
 if result != "":
  _say(result)
  return
 message = ""
 if op=="reset": _scores[book.model]=0
 if op=="switch" or old != book.phase: controls.forget_meshes()
 if old != book.phase or op in ["switch","reset","undo"]:
  _focus()
  if op=="undo":
   # Keep the item the player just recovered in the loupe, even if they
   # worked in a different order than the tray's default selection.
   for n in 8:
    var bit = 1<<n
    if book.phase=="build" and not (book.slots & bit):
     if previous_slots & bit or previous_turns[n]!=book.turns[n]: selected=n
    elif book.phase=="sort" and previous_sort & bit and not (book.sorted_mask & bit):
     selected=n
    elif book.phase=="dig" and previous_depth[n]!=book.depth[n]:
     selected=n
     tool=Book.TOOL[book.depth[n]]
  # Until the new projected controls have been drawn, a second release
  # cannot hit the previous stage's buttons.
  hot.clear()
  _resize()
 elif op in ["sort","attach"]:
  _next_piece()
  if op=="attach": _say("snap")
 elif op=="detach":
  selected = i
 _sync(0.)

func stroke(i:int,p:Vector2):
 if book.phase!="dig" or blocked or confirm or not area.has_point(p): return
 contact = p-area.position
 _linger = .45
 if i<0 or book.depth[i]==5: return
 selected = i
 _act(tool,i)

func _inspect(i):
 selected = i
 if target < 0: return
 if i != target:
  _say("wrong")
  return
 _scores[book.model] |= 1<<i
 _say("correct")
 _next_label()

func place(piece:int,slot:int):
 if piece < 0 or slot < 0:
  _say("miss")
  return
 selected = piece
 _act("attach",piece,slot)

func _piece(i):
 match book.phase:
  "sort":
   if not (book.sorted_mask & (1<<i)): selected = i
  "build":
   if book.slots & (1<<i): _act("detach",i)
   else: selected = i
  "show": _inspect(i)

func orbit(delta:float):
 if book.phase in ["kit","show"]:
  yaw = wrapf(yaw+delta,-PI,PI)
  _sync(0.)

func magnify(scale:float):
 if book.phase in ["kit","show"]:
  zoom = clampf(zoom*scale,.8,1.5)
  _sync(0.)

func command(id:String):
 if leaving or paused or id=="": return
 if blocked and id not in ["lang","exit"]: return
 if confirm and id not in ["yes","no"]: return
 message = ""
 match id:
  "exit":
   controls.clear(self)
   leaving = true
   _freeze()
  "lang": _game.toggle_language()
  "hint": hint = not hint
  "switch": _act("switch",1-book.model)
  "reset","yes","no":
   controls.clear(self)
   if id=="yes" and confirm: _act("reset")
   confirm = id=="reset"
   hot.clear()
   _freeze()
  "kit","tag","undo": _act(id)
  "brush","tap","pick": tool = id
  "left","right":
   var sign = 1 if id=="right" else -1
   if book.phase=="build" and selected>=0: _act("turn",selected,sign)
   else: orbit(sign*PI/6.)
  "plus","minus": magnify(1.15 if id=="plus" else 1./1.15)
  _:
   var i = int(id.get_slice(":",1))
   match id.get_slice(":",0):
    "part": _piece(i)
    "slot":
     if book.slots & (1<<i): _act("detach",i)
     else: place(selected,i)
    "cat": _act("sort",selected,i)

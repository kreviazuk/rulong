extends RefCounted

# A transient Desk on top of Build a Home or Home Life. Never open an
# extension for this view: the deed, furniture and family already exist.
const Yard=preload("res://scripts/features/bay32/villa/rules/yard.gd")
const Stage=preload("res://scripts/features/bay32/villa/stage.gd")
const Paths=preload("res://scripts/features/bay32/villa/paths.gd")
const Life=preload("res://scripts/features/bay32/villa/feedback/life.gd")
const Hud=preload("res://scripts/features/bay32/villa/panel.gd")
const H=Yard.Hearth
const ACTIONS={"garden":["sow","water","pick","sell","18"],"pool":["20"],"garage":["23"]}
const TIMES=["Daylight","Sunset","Night"]
var field=Rect2(0,0,1000,450)
var stick_center=Vector2(85,365)
var yard=Yard.new()
var life=Life.new()
var stage=Stage.new()
var paths=Paths.new()
var panel=Hud.new()
var spec={}
var members={}
var pos=Paths.DOOR
var heading=PI
var route=[]
var page=""
var hot={}
var actor="me"
var leaving=false
var paused=false
var message=""
var notice=0.
var motion=""
var progress=0.
var garage_open=false
var slot=2
var chosen=17
var crop=0
var selected_theme=0
var preview_time=-1
var request=0
var feedback=""
var placement_error=""
var stick=Vector2.ZERO
var pressed=""
var began=Vector2.ZERO
var last=Vector2.ZERO
var dragged=false
var elapsed=0.

func start(h):
 release()
 yard=Yard.new()
 stage=Stage.new()
 field=Rect2()
 feedback=""
 members=H.roster(h.sim)
 actor="me"
 pos=Paths.DOOR
 heading=PI
 leaving=false
 paused=false
 garage_open=false
 message=""
 notice=0.
 elapsed=0.
 progress=0.
 motion=""
 page=""
 slot=2
 chosen=17
 preview_time=-1
 _read(h)
 crop=spec.crop
 selected_theme=spec.theme
 request=posmod(int(h.s.day)-1+spec.site,Life.REQUESTS.size())

func _read(h):
 var state=h.s
 var draft=h.data.get("preview",{})
 if not draft.is_empty() and not draft.get("owned",true) and state.extensions.get("lights",{}).get("build",{}).is_empty():
  # Build a Home keeps the selected, unpurchased lot outside its save.
  state=h.s.duplicate(true)
  state.extensions.get_or_add("lights",{}).build=draft
 var view=yard.read(state,actor)
 var lights=h.s.extensions.get("lights",{})
 var home=lights.get("hearth",{})
 var tick_time=h.s.time
 var period=2 if tick_time<360 or tick_time>=1170 else (1 if tick_time<405 or tick_time>=1020 else 0)
 var items=[]
 var turns=[]
 for cell in Yard.SLOTS:
  items.append(int(view.plan.cells[cell][1]))
  turns.append(int(home.get("turns",{}).get(str(cell),0)))
 var previous=spec
 spec={"owned":view.owned,"site":int(view.plan.style),"theme":view.theme,"cells":view.plan.cells,
  "pool":view.pool>=0,"garden":view.garden>=0,"tree":view.tree>=0,"garage":view.garage>=0,
  "car":view.car>=0 and view.garage>=0,"plants":H.plants(h.s,home) if home.has("plant") else 0,
  "crop":int(home.get("crop",0)),"items":items,"turns":turns,"quality":spec.get("quality",1),
  "facing":home.get("turns",{}).duplicate(),"paint":int(lights.get("drive",{}).get("paint",0)),
  "night":period if preview_time<0 else preview_time,
  "style":h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0])}
 if previous==spec:return
 paths.layout(spec)
 if not paths.free_at(pos):pos=paths.snap(pos)
 if not spec.garage:garage_open=false
 stage.layout(spec)

func mount(_h,g):
 if g.get("venues")!=null:spec.quality=clampi(int(g.venues.coast.quality),0,2)
 stage.start(g,spec,members)
 _resize(g.get_viewport().get_visible_rect().size)
 stage.update(self,0.)
 pause(paused)

func _resize(view):
 var area=Rect2(-roundf((view.x-1000.)*.5),0.,view.x,view.y-50.)
 if area==field:return
 field=area
 stick_center=Vector2(85,field.size.y-85.)
 _cancel()
 stage.resize(field,spec.quality)

func pause(value:bool):
 paused=value
 _cancel()
 if is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if value else SubViewport.UPDATE_ALWAYS

func release():
 pause(true)
 route.clear()
 hot.clear()
 stage.clear()
 members.clear()
 spec.clear()
 leaving=true

func draw(h):
 hot.clear()
 if is_instance_valid(stage.viewport):
  _resize(h.ui.get_viewport().get_visible_rect().size)
  panel.draw(h,self)

func nearby():
 if pos.distance_to(Paths.DOOR)<1.94:return "home"
 if spec.garage and absf(pos.x+9.)<2.93 and pos.y<2.98:return "garage"
 if spec.pool and Paths.closest(pos,Paths.WATER).distance_to(pos)<1.16:return "pool"
 if spec.garden and Paths.closest(pos,Paths.BED).distance_to(pos)<1.34:return "garden"
 if pos.y>10.3:return "decor"
 return ""

func walk_to(target:Vector2):
 if leaving or paused or page!="" or motion!="" or not target.is_finite():return false
 if not Paths.LIMITS.grow(.55).has_point(target):return false
 route=paths.path(pos,paths.snap(target))
 return not route.is_empty()

func _say(text):
 message=text
 notice=3.1
 return false

func _close():
 if page=="style" and selected_theme!=spec.theme:stage.layout(spec)
 if page=="decor":stage.sample(-1,0,false)
 page=""
 feedback=""
 hot.clear()

func _show(h,id):
 _close()
 page=id
 route.clear()
 if page=="style":selected_theme=spec.theme
 if page=="decor":
  slot=clampi(roundi((pos.x+9.)/3.),0,6)
  _sample(h)
 return true

func _sample(h):
 placement_error=yard.check(h.s,Yard.SLOTS[slot],chosen)
 stage.sample(slot,chosen if not spec.items[slot] else 0,placement_error=="")

func _done(h,error,success):
 if error!="":return _say(Hud.ERRORS.get(error,error))
 if page=="style":selected_theme=spec.theme
 _close()
 _read(h)
 _say(success)
 return true

func _act(h,op):
 if op not in ACTIONS.get(page,[]) or nearby()!=page:return false
 if not spec.owned:return _say("Visit only")
 if op=="23" and not garage_open:return _say("Open the garage first")
 # Walk around the beds to the actual tree. The player may have opened
 # the garden from the opposite edge. Never cut straight through a bed.
 var approach=[]
 if op in ["18","23"]:
  var edge=Vector2(-9.,4.04) if op=="18" else Vector2(-9.36,.7)
  approach=paths.path(pos,edge)
  if approach.is_empty():return _say("Keep the path clear")
 var error=life.perform(h,actor,op,crop)
 if error!="":return _say(error)
 _close()
 _read(h)
 motion=op
 route=approach
 progress=0.
 _say(life.receipt)
 return true

func _decorate(h,id):
 if id=="place":
  var matching=Life.REQUESTS[request][1]==chosen
  var ok=_done(h,yard.place(h,Yard.SLOTS[slot],chosen),"Request complete" if matching else "Installed")
  if ok and matching:request=(request+1)%Life.REQUESTS.size()
  return ok
 if id=="next":
  request=(request+1)%Life.REQUESTS.size()
  feedback=""
  return true
 for i in Yard.SLOTS.size():
  if id=="slot_"+str(i):
   slot=i
   _sample(h)
   return true
 for item in Yard.MATERIALS:
  if id=="item_"+str(item):
   chosen=item
   feedback="Perfect fit" if Life.REQUESTS[request][1]==chosen else "Try another item"
   _sample(h)
   return true
 return false

func command(h,id:String):
 if paused or leaving or motion!="":return false
 notice=0.
 if id=="back":
  _close()
  return true
 if id=="undo" and page in ["","tour","style","decor"]:
  return _done(h,yard.undo(h),"Change undone")
 if page in ["","tour"]:
  if id=="tour":return _show(h,id)
  if id=="view":
   stage.change_view()
   return true
  if id=="light":
   var normal=2 if h.s.time<360 or h.s.time>=1170 else (1 if h.s.time<405 or h.s.time>=1020 else 0)
   spec.night=(spec.night+1)%3
   preview_time=-1 if spec.night==normal else spec.night
   stage.layout(spec)
   _say(TIMES[preview_time])
   return true
  if id=="style" or id=="family":return _show(h,id)
  if id.begins_with("go_"):
   var stop=id.trim_prefix("go_")
   if not Paths.STOPS.has(stop):return false
   if stop in ACTIONS and not spec[stop]:return _say("Missing fixture")
   _close()
   return walk_to(Paths.STOPS[stop])
  if id!="" and id==nearby():
   if id=="home":
    leaving=true
    return true
   return _show(h,id)
 if page=="family" and id.begins_with("as_"):
  var who=id.trim_prefix("as_")
  if not members.has(who) or not H.roster(h.sim).has(who):return false
  actor=who
  _close()
  _read(h)
  return true
 if page=="style":
  if id=="apply":return _done(h,yard.style(h,selected_theme),"Palette saved")
  for i in 4:
   if id=="theme_"+str(i):
    if selected_theme==i:return true
    selected_theme=i
    var sketch=spec.duplicate()
    sketch.theme=i
    stage.layout(sketch)
    return true
 if page=="decor":return _decorate(h,id)
 if page=="garage" and id=="door" and nearby()=="garage":
  if not spec.owned:return _say("Visit only")
  if yard.read(h.s,actor).garage<0:return _say("Missing fixture")
  garage_open=not garage_open
  return true
 if page=="garden" and not spec.plants:
  for i in 3:
   if id=="crop_"+str(i):
    crop=i
    return true
 if id.begins_with("do_"):return _act(h,id.trim_prefix("do_"))
 return false

func _cancel():
 stick=Vector2.ZERO
 pressed=""
 dragged=false

func _hot_at(p):
 for key in hot:
  if hot[key].has_point(p):return key
 return ""

func _tap(p):
 var at=stage.ground(p)
 if not at.is_finite():return
 if spec.pool and Paths.WATER.has_point(at):at=Paths.STOPS.pool
 elif spec.garden and Paths.BED.has_point(at):at=Paths.STOPS.garden
 elif at.y<.65 and at.y>-5.:
  if absf(at.x)<2.:at=Paths.DOOR
  elif absf(at.x+9.)<3. and spec.garage:at=Paths.STOPS.garage
 walk_to(at)

func input(h,kind,p):
 if kind=="cancel":
  _cancel()
  if motion=="":route.clear()
  return
 if paused or leaving or motion!="":return
 if kind=="down":
  _cancel()
  began=p
  last=p
  pressed=_hot_at(p)
  if pressed=="" and page=="":
   if p.distance_to(stick_center)<79.:
    pressed="_walk"
    route.clear()
    stick=((p-stick_center)/52.).limit_length()
   else:pressed="_scene"
 elif kind=="move":
  if pressed=="_walk":stick=((p-stick_center)/52.).limit_length()
  if p.distance_to(began)>7.:dragged=true
  if pressed=="_scene" and dragged:stage.turn(p-last)
  last=p
 elif kind=="up":
  var key=pressed
  var tapped=not dragged and began.distance_to(p)<12.
  _cancel()
  if key=="_scene" and tapped:_tap(p)
  elif key!="" and key==_hot_at(p) and not dragged:command(h,key)

func _follow(dt):
 pos=pos.move_toward(route[0],dt*3.95)
 if pos==route[0]:route.pop_front()

func _walk(dt):
 var dir=stick
 if dir.length()<.1 and is_instance_valid(stage.viewport) and stage.viewport.get_window().has_focus():
  dir=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
   int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))).limit_length()
 var before=pos
 if dir.length()>.09:
  route.clear()
  var step=dir.rotated(-stage.camera_yaw)*dt*3.95
  pos=paths.slide(pos,step)
 elif not route.is_empty():_follow(dt)
 if pos!=before:heading=atan2(before.x-pos.x,before.y-pos.y)

func tick(_h,dt):
 if leaving or paused:return
 dt=clampf(dt,0.,.05)
 elapsed+=dt
 notice=maxf(notice-dt,0.)
 if motion!="" and not route.is_empty():
  var before=pos
  _follow(dt)
  if pos!=before:heading=atan2(before.x-pos.x,before.y-pos.y)
  notice=3.1
 elif motion!="":
  progress+=dt/(4.65 if motion=="20" else 3.1)
  if progress>=1.:
   progress=0.
   motion=""
 elif page=="":_walk(dt)
 stage.update(self,dt)

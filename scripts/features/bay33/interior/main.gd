extends RefCounted

const Draft=preload("res://scripts/features/bay33/interior/rules/draft.gd")
const Visit=preload("res://scripts/features/bay33/interior/visit.gd")
const Stage=preload("res://scripts/features/bay33/interior/art/stage.gd")
const Hud=preload("res://scripts/features/bay33/interior/feedback/panel.gd")
const P=Draft.P
const CATALOG={1:[2,32,16,8,15,9],2:[29,27,8,1,28,25],3:[3,6,7,31,32,8],
 4:[4,5,26,30,25,8],5:[10,11,12,13,14,16]}
var draft
var stage
var panel
var tour
var root
var view=Vector2(1000,500)
var field=Rect2()
var quality=1
var level=0
var room=1
var mode="edit"
var page="catalog"
var selected=-1
var source=-1 # The global cell travels with a piece when changing floors.
var item=0
var rotation=0
var hover=-1
var elapsed=0.
var notice=0.
var issue=""
var message=""
var prompt=false
var destination=""
var leaving=true
var paused=true
var hot={}
var style=[]
var members={}
var actor="me"
var people=[]
var follow=true
var arrived=-1
var receipt=""

func start(h):
 release()
 draft=Draft.new()
 stage=Stage.new()
 panel=Hud.new()
 tour=Visit.new()
 level=0
 room=1
 mode="edit"
 page="catalog"
 _clear()
 elapsed=0.
 notice=0.
 prompt=false
 leaving=false
 paused=false
 actor="me"
 follow=true
 receipt=""
 destination=""
 members=Visit.H.roster(h.sim)
 style=h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0])
 var problem=draft.begin(h)
 if problem!="":warn(problem)
 tour.setup(self)

func mount(_h,g):
 if leaving:return
 root=g
 quality=clampi(int(g.venues.coast.quality),0,2)
 stage.start(g,self)
 field=Rect2()
 _resize()
 stage.update(self,0.)
 if paused:suspend()

func _resize():
 if not is_instance_valid(root):return
 view=root.get_viewport().get_visible_rect().size
 var area=panel.area(self)
 var detail=clampi(int(root.venues.coast.quality),0,2)
 if field==area and detail==quality:return
 field=area
 quality=detail
 cancel_input()
 stage.resize(field,quality)

func draw(h):
 if leaving or not is_instance_valid(stage.viewport):return
 _resize()
 hot.clear()
 panel.draw(h,self)

func tick(h,dt):
 if paused or leaving:return
 dt=clampf(dt,0.,.05)
 elapsed+=dt
 if notice>0.:
  notice=maxf(notice-dt,0.)
  if notice==0. and hover<0:
   issue=""
   message=""
 if mode=="walk" and not prompt:
  tour.advance(h,self,dt)
  if destination=="yard":
   # Stay with the walker through the stairwell, then hand control to
   # the real courtyard at its matching doorstep.
   _level(tour.party[actor].cell/P.SIZE)
   if arrived==P.ENTRY:leaving=true
 stage.update(self,dt)

func suspend():
 paused=true
 cancel_input()
 if stage and is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume():
 if leaving:return
 paused=false
 _resize()
 if is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func release():
 suspend()
 if stage:stage.clear()
 people.clear()
 members.clear()
 hot.clear()
 tour=null
 root=null
 panel=null
 draft=null
 leaving=true

func busy():
 return tour!=null and tour.busy()

func show_message(text):
 message=text
 issue=""
 notice=2.6
 return true

func warn(code):
 issue=code
 message=""
 notice=3.2
 return false

func _clear():
 item=0
 source=-1
 selected=-1
 hover=-1
 rotation=0
 issue=""
 message=""

func cancel_input():
 if panel:panel.cancel()
 if hover>=0:issue=""
 hover=-1

func input(h,kind,p):
 if kind=="cancel":
  cancel_input()
  return
 if leaving or paused or not p.is_finite():return
 panel.input(h,self,kind,p)

func key(h,event):
 if leaving or paused:return false
 return panel.key(h,self,event)

func back(h):
 if leaving:return false
 cancel_input()
 if prompt:return command(h,"cancel")
 if destination=="yard":
  tour.stop(self)
  destination=""
  return true
 if mode=="edit" and item>0:
  _clear()
  return true
 if draft.dirty:return command(h,"exit")
 return false

func _leave(where):
 destination=where
 if draft.dirty:
  prompt=true
  hot.clear()
 elif where=="yard" and mode=="walk":
  var result=tour.approach(self,P.ENTRY)
  if result!="":
   destination=""
   return warn(result)
  _clear()
  follow=true
  _level(tour.party[actor].cell/P.SIZE)
 else:leaving=true
 return true

func _level(n):
 if n not in range(3):return false
 if n==level:return true
 level=n
 hover=-1
 if mode=="edit":
  selected=source%P.SIZE if source>=0 and source/P.SIZE==n else -1
 else:_clear()
 tour.show_floor(self)
 stage.layout(self)
 return true

# Aim at the centre of the actual room, even on lots remodelled in Build.
func _focus(kind):
 var group=[]
 var centre=Vector2.ZERO
 for i in P.SIZE:
  if draft.plan.cells[level*P.SIZE+i][0]!=kind:continue
  group.append(i)
  centre+=Visit.World.point(i)
 if group.is_empty():return -1
 centre/=group.size()
 var best=group[0]
 for i in group:
  if Visit.World.point(i).distance_squared_to(centre)<Visit.World.point(best).distance_squared_to(centre):best=i
 return best

func _room(n):
 if not CATALOG.has(n):return false
 room=n
 page="catalog"
 _clear()
 if n==5:stage.focus(-1)
 else:stage.focus(_focus(n))
 return true

func _layout(result):
 if result!="":return warn(result)
 tour.setup(self)
 stage.layout(self)
 return true

func choose(i):
 if i<0 or i>=P.SIZE:return false
 var at=level*P.SIZE+i
 var id=int(draft.plan.cells[at][1])
 if Draft.price(id)<=0:return false
 _clear()
 selected=i
 source=at
 item=id
 rotation=int(draft.home.turns.get(str(at),0))
 return true

func sample(i):
 hover=i
 notice=0.
 message=""
 issue=draft.check(source,level*P.SIZE+i,item,rotation) if i>=0 else ""
 return issue==""

func drop(i):
 hover=-1
 if i<0 or i>=P.SIZE or not item:return false
 var at=level*P.SIZE+i
 var result=draft.place(source,at,item,rotation)
 if not _layout(result):return false
 return choose(i)

func _cell(i):
 if i<0 or i>=P.SIZE:return false
 var at=level*P.SIZE+i
 var id=int(draft.plan.cells[at][1])
 if mode=="walk":
  var result=tour.approach(self,at)
  if result!="":return warn(result)
  _clear()
  selected=i
  item=id if Draft.price(id)>0 else 0
  return true
 if source>=0 and source==at:
  _clear()
  return true
 if item>0 and (source<0 or id==0):return drop(i)
 if id>0:
  if choose(i):return true
  return warn("yard")
 _clear()
 return true

func _walk():
 _clear()
 mode="walk"
 follow=true
 tour.setup(self)
 stage.focus(-1)
 _resize()
 _landing()
 return true

func _landing():
 if tour.party[actor].cell/P.SIZE==level:return true
 var result=tour.approach(self,level*P.SIZE+P.ENTRY)
 if result!="":return warn(result)
 return true

func _edit():
 tour.stop(self)
 _clear()
 mode="edit"
 page="catalog"
 stage.focus(-1)
 _resize()
 return true

func _commit(h):
 if not _layout(draft.commit(h)):return false
 prompt=false
 _walk()
 return show_message("saved")

func command(h,id:String):
 if paused or leaving:return false
 if prompt and id not in ["discard","cancel","language"]:return false
 if not prompt and destination=="yard":
  if id=="exit":return back(h)
  if id!="language":return false
 if mode=="walk" and id=="use" and (tour.requested or tour.action_time>0.):return false
 message=""
 issue=""
 notice=0.
 match id:
  "language":
   root.toggle_language()
   return true
  "exit":return _leave("")
  "yard":return _leave("yard")
  "discard":
   leaving=true
   return true
  "cancel":
   prompt=false
   destination=""
   _clear()
   return true
  "view":
   if mode=="walk":follow=not follow
   stage.focus(-1 if stage.zoom>=0 or mode=="walk" else (selected if selected>=0 else _focus(room)))
   return true
 var parts=id.split(":")
 var n=-1
 if parts.size()==2 and parts[1].is_valid_int():n=int(parts[1])
 if mode=="walk":
  if id=="use":
   var reason=tour.request(self)
   if reason!="":return warn(reason)
   return true
  if id=="edit":return _edit()
  if tour.requested or tour.action_time>0.:return warn("busy")
  if parts[0]=="actor" and parts.size()==2 and members.has(parts[1]):
   tour.stop(self)
   actor=parts[1]
   _clear()
   return _level(tour.party[actor].cell/P.SIZE)
  if parts[0]=="level":
   tour.stop(self)
   _clear()
   return _level(n) and _landing()
  if parts[0]=="cell":return _cell(n)
  return false
 match parts[0]:
  "walk":return _walk()
  "commit":return _commit(h)
  "level":return _level(n)
  "room":return _room(n)
  "item":
   if Draft.price(n)<=0:return false
   _clear()
   item=n
   return true
  "cell":return _cell(n)
  "catalog","swatches":
   _clear()
   page=id
   return true
  "walls","floors":return _layout(draft.paint(level,parts[0],n))
  "rotate":
   if item==0:return false
   var turn=(rotation+1)%4
   if source>=0 and not _layout(draft.place(source,source,item,turn)):return false
   rotation=turn
   return true
  "remove":
   if source<0:return false
   if not _layout(draft.place(source,source,0,0)):return false
   _clear()
   return true
  "undo","redo":
   _clear()
   return _layout(draft.undo() if id=="undo" else draft.redo())
 return false

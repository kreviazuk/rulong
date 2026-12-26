extends RefCounted

const World=preload("res://scripts/features/lights/hearth_sim.gd")
const Stage=preload("res://scripts/features/lights/hearth_stage.gd")
const Panels=preload("res://scripts/features/lights/hearth_ui.gd")
const B=World.B
const P=B.P
const A=B.A
const V=B.Visits
var world=World.new()
var stage=Stage.new()
var panel=Panels.new()
var mode="home"
var level=0
var pick=-1
var partner=""
var priority=false
var floor_follow=true
var page=0
var brush=-1
var moving=-1
var undo=[]
var suspended=false
var root
var pairs
const Pairs=preload("res://scripts/features/lights/hearth_pairs.gd")

func start(h):
 world.prepare(h)
 level=int(current(h).cell)/54
 if not world.plan.owned:mode="welcome"

func mount(h,node):
 root=node
 stage.start(node)
 refresh(h,0.)

func release():
 stage.clear()
 root=null

func suspend(h):
 suspended=true
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 h.save()

func refocus():
 suspended=false
 if is_instance_valid(stage.viewport) and mode!="pairs":stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS

func resume(h):
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 suspended=false
 world.prepare(h)
 mode="home" if world.plan.owned else "welcome"
 level=int(current(h).cell)/54
 moving=-1
 pick=-1
 undo.clear()
 refresh(h,0.)

func current(h):
 return h.data.actors[h.data.selected]

func refresh(h,dt):
 if not is_instance_valid(stage.viewport):return
 stage.sync(world.plan.cells,level,world.people(h,level),world.decor(h),h.s.time,dt)

func tick(h,dt):
 if suspended:return
 if mode=="pairs":
  pairs.tick(h,world,dt)
  return
 if mode in ["home","queue","use","family"]:
  world.step(h,dt)
  if floor_follow:level=int(current(h).cell)/54
 refresh(h,dt)

func back(h):
 if mode=="home" or mode=="welcome":return false
 if mode in ["paint","move","rotate"]:change("edit")
 elif mode=="confirm":change("profile")
 elif mode=="use" and not world.plan.owned:change("welcome")
 else:change("home" if world.plan.owned else "welcome")
 priority=false
 moving=-1
 pick=-1
 brush=-1
 return true

func change(next):
 if is_instance_valid(stage.viewport):
  stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED if next=="pairs" else SubViewport.UPDATE_ALWAYS
 if next!="pairs":pairs=null
 mode=next
 page=0

func draw(h):
 if mode=="pairs":pairs.draw(h)
 else:panel.draw(h,self)

func enqueue(h,id,op,to=""):
 if world.queue(h,h.data.selected,id,op,to,priority):
  change("queue")
  priority=false
  floor_follow=true

func choose(h,k):
 if k=="guest":
  h.action.call("visits",V.visitor(h.s))
  return
 if not world.members.has(k) or not world.plan.owned:return
 h.data.selected=k
 floor_follow=true
 level=int(current(h).cell)/54
 change("home")
 pick=-1
 priority=false
 moving=-1
 h.save()

func input(h,kind,p):
 if kind!="down" or suspended:return
 if mode=="pairs":
  pairs.input(self,kind,p)
  return
 for button in panel.hot:
  if button[0].has_point(p):
   command(h,button[1],button[2])
   return
 if not Rect2(0,43,710,358).has_point(p):return
 if mode=="welcome":return
 var pt=p-Vector2(0,43)
 if mode not in ["edit","paint","move","rotate"]:
  var who=stage.actor_at(pt)
  if who!="":
   if who=="guest":choose(h,who)
   elif who==h.data.selected:change("profile")
   else:
    partner=who
    change("family")
   return
 var i=stage.furniture_at(pt)
 if i<0 or mode in ["paint","move"]:i=stage.cell_at(pt)
 if i<0:return
 target(h,level*54+i)

func target(h,id):
 var obj=int(world.plan.cells[id][1])
 if mode=="paint":
  if brush<0:return h.toast("先选家具，再点摆放位置")
  place(h,id,brush)
  return
 if mode=="move":
  if obj!=0:return h.toast("请选择没有家具的空地")
  place(h,id,int(world.plan.cells[moving][1]))
  return
 pick=id
 if mode in ["edit","rotate"]:
  change("rotate")
  return
 if obj==0:enqueue(h,id,"0")
 else:
  floor_follow=false
  change("use")

func snapshot(h):
 var d=h.data
 return [world.plan.cells.duplicate(true),d.turns.duplicate(),d.quality.duplicate(),d.locks.duplicate(),level]

func place(h,id,furniture):
 if id%54==P.ENTRY:return h.toast("这里是楼梯口，请留出通道")
 var prev=snapshot(h)
 var cells=world.plan.cells.duplicate(true)
 if moving>=0:cells[moving][1]=0
 if furniture!=0 and cells[id][1]!=0:return h.toast("已有家具，请先移走")
 cells[id][1]=furniture
 if not world.edit(h,level,cells):return
 for tag in ["turns","quality","locks"]:
  var dict=h.data[tag]
  dict.erase(str(id))
  if moving>=0 and dict.has(str(moving)):dict[str(id)]=dict[str(moving)]
  if moving>=0:dict.erase(str(moving))
 undo.append(prev)
 if undo.size()>15:undo.pop_front()
 moving=-1
 pick=id
 change("rotate")
 h.save()

func undo_move(h):
 if undo.is_empty():return h.toast("没有需要撤销的摆放")
 var old=undo.back()
 if not world.edit(h,old[4],old[0]):return
 undo.pop_back()
 h.data.turns=old[1]
 h.data.quality=old[2]
 h.data.locks=old[3]
 level=old[4]
 pick=-1
 change("edit")
 h.save()

func command(h,op,value=null):
 var d=h.data
 var k=d.selected
 var r=current(h)
 var plan=world.plan
 match op:
  "back":back(h)
  "select":choose(h,value)
  "go":
   if value=="family":partner=""
   change(value)
   if value=="edit":
    brush=-1
    pick=-1
    moving=-1
  "pairs":
   if h.s.time+20>1439 and d.play!=h.s.day:return h.toast("太晚了，明天再玩吧")
   if world.members[k].age<3:return h.toast("满三岁就能一起翻牌啦")
   if value!="" and (value==k or not world.members.has(value) or world.members[value].age<3):return
   pairs=Pairs.new()
   pairs.deal(h,world,k,value)
   change("pairs")
  "mate":partner=value
  "visit":h.action.call("visits",value)
  "plan":h.action.call("design",0)
  "games":h.action.call("visit_game",value)
  "floor":
   level=value
   floor_follow=false
   stage.set_zoom(false)
   if mode in ["paint","move","edit","rotate"]:change("edit")
   elif plan.owned:change("home")
   pick=-1
   moving=-1
  "focus":
   stage.set_zoom(not stage.zoomed)
   if stage.zoomed:
    level=int(r.cell)/54
    floor_follow=true
  "speed":
   if h.s.time>=1439 and value!=0:return h.toast("今天结束啦，请过夜")
   d.speed=value
   h.save()
  "buy":
   if plan.owned or not h.sim.pay(P.SITES[plan.style][1]):return h.toast("现金不够，可以先试画设计图")
   plan.owned=true
   plan.clean=h.s.day
   h.sim.event("搬进了"+P.SITES[plan.style][0])
   B.note(h,"欢迎回家  ·  点地面走动，点家具互动")
   change("home")
   h.save()
  "queue":enqueue(h,pick,value)
  "friend":enqueue(h,int(d.actors[partner].cell),value,partner)
  "switch":choose(h,partner)
  "auto":
   r.free=not r.free
   h.toast("会自己找事做，仍可手动安排" if r.free else "完成已有安排后等待指令")
   h.save()
  "cancel":world.cancel(h,k,value)
  "up":
   if value>0 and value<r.queue.size():
    if value==1:world.reset(h,k)
    var task=r.queue.pop_at(value)
    r.queue.insert(value-1,task)
    h.save()
  "first":
   priority=not priority
   change("home")
   h.toast("点家具安排优先任务" if priority else "已取消插队")
  "clear":
   r.queue.clear()
   world.reset(h,k)
   h.save()
  "trait","goal":
   r[op]=value
   change("profile")
   h.save()
  "page":page=value
  "theme":
   d.theme=(int(d.theme)+1)%4
   h.save()
  "undo":undo_move(h)
  "brush":
   brush=value
   h.toast("在空地摆放"+P.STUFF[brush])
  "erase":place(h,pick,0)
  "move":
   moving=pick
   change("move")
  "turn":
   d.turns[str(pick)]=(int(d.turns.get(str(pick),0))+1)%4
   h.save()
  "lock":
   if d.locks.get(str(pick))==k:d.locks.erase(str(pick))
   else:d.locks[str(pick)]=k
   for who in world.members:world.visual[who].route.clear()
   h.save()
  "upgrade":
   var quality=int(d.quality.get(str(pick),0))
   if quality>=2:return
   if not h.sim.pay(15*(quality+1)):return h.toast("现金不足")
   d.quality[str(pick)]=quality+1
   undo.clear()
   h.save()
  "adopt":world.adoption(h,value)
  "pet_swap":
   if d.cat and not B.dog(h.s).is_empty():
    d.show_cat=not d.show_cat
    h.save()
  "crop":
   if d.plant==0:d.crop=(int(d.crop)+1)%3
   h.save()
  "find":
   for idx in 162:
    if int(plan.cells[idx][1]) in value:
     level=idx/54
     floor_follow=false
     pick=idx
     stage.set_zoom(false)
     change("use")
     return
   h.toast("在布置页摆放"+P.STUFF[value[0]]+"就能用了")
  "sleep":
   if not plan.owned:return
   if h.sim.sleep_at(4):
    world.prepare(h)
    d.speed=1
    h.save()
    change("home")
    h.toast("早安，看看今天谁来敲门")
  "sell":
   if not plan.owned or B.N.villa_visitor(h.s)>0:return h.toast("请先送走客人")
   var value_out=sale_value()
   h.s.cash+=value_out
   var fresh=P.create(int(plan.style))
   fresh.cells=plan.cells
   plan.merge(fresh,true)
   d.sale=h.s.day
   d.quality={}
   d.locks={}
   d.plant=0
   d.water=0
   undo.clear()
   world.prepare(h)
   change("welcome")
   h.toast("卖出住宅，收回 $%d，保留户型草图"%value_out)
   h.save()

func sale_value():return int(P.SITES[world.plan.style][1]*.65)

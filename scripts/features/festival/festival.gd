extends RefCounted

const Catalog=preload("res://scripts/features/festival/catalog.gd")
const Stage=preload("res://scripts/features/festival/stage.gd")
const Tickets=preload("res://scripts/features/festival/tickets.gd")
const Cabinet=preload("res://scripts/features/festival/cabinet.gd")
const PAGE="screen/festival"
const C=PAGE+"/"
var stage=Stage.new()
var sim
var id=""
var finger=-1
var paused=false
var settled=false
var new_best=false
var cabinet=false
var source="street"
var companion=-1

func register(v):
 v.festival=self
 v.add_screen(Catalog.KEY,draw,back,command)

func open(g):
 var coast=g.venues.coast
 if not g.sim.is_solo() or not coast.active or g.page!=coast.PAGE or coast.mode!="menu":return
 coast.show(g,"walk")
 coast.stage.set_rendering(false)
 sim=g.sim
 source="street"
 lobby(g)

func from_club(g,key):
 var lights=g.venues.lights
 if g.page!=lights.PAGE or (lights.desk.key!="clubs" and not (lights.desk.key=="league" and key=="kart")) or not g.sim.is_solo():return
 source="club"
 sim=g.sim
 play(g,key)

func with_guest(g,who):
 if not g.sim.is_solo() or not g.Life.FirstDate._adult(who):return
 source="club"
 companion=int(who)
 sim=g.sim
 play(g,"ghost")

func from_beach(g):
 var f=g.venues.pastimes
 if g.page!=f.PAGE or f.mode!="fish" or f.fishing or not f.location(g,"fish") or not g.sim.is_solo():return
 source="beach"
 sim=g.sim
 g.venues.coast.stage.set_rendering(false)
 play(g,"tide")

func from_home(g):
 var c=g.venues.coast
 if g.page!=c.PAGE or c.mode!="home" or c.home.mode!="roam" or c.home.editor.trial or not g.sim.is_solo():return
 c.home.cancel(g)
 c.home.stage.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 source="home"
 sim=g.sim
 cabinet=true
 g.display(PAGE)

func exit_to_world(g):
 var route=source
 var completed=settled
 release(g)
 match route:
  "beach":g.venues.pastimes.show(g,"fish")
  "club":
   g.venues.lights.return_game(completed)
   g.display(g.venues.lights.PAGE)
  "home":g.venues.coast.home.cancel(g)
  _:g.venues.coast.show(g,"walk")

func cancel():
 if finger>=0:stage.event("cancel",Vector2.ZERO)
 finger=-1

func suspend():
 if sim==null or id=="" or stage.done:return
 if cabinet:
  cancel()
  return
 cancel()
 paused=true

func reset():
 cancel()
 if stage.game and stage.game.has_method("release"):stage.game.release()
 stage.game=null
 stage.persist=Callable()
 id=""
 paused=false

func release(g):
 reset()
 companion=-1
 sim=null
 cabinet=false
 if source=="home" and is_instance_valid(g.venues.coast.home.stage):
  g.venues.coast.home.stage.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 if source!="club" and is_instance_valid(g.venues.coast.stage):g.venues.coast.stage.set_rendering(true)
 source="street"

func lobby(g):
 if source in ["beach","club"]:
  exit_to_world(g)
  return
 reset()
 g.display(PAGE)

func play(g,key):
 if not Catalog.GAMES.has(key):return
 reset()
 id=key
 paused=false
 settled=false
 new_best=false
 stage.persist=commit_round
 stage.begin(Catalog.GAMES[id],Catalog.read(sim.s,id).data)
 if id=="ghost" and companion>0:stage.game.friend=companion
 if stage.game.has_method("mount"):stage.game.mount(stage,g)
 g.display(PAGE)

func commit_round():
 if settled or id=="" or sim==null:return
 if not Catalog.GAMES[id].valid(stage.data):
  push_error("Invalid festival progress for "+id)
  return
 var old=Catalog.read(sim.s,id)
 var row={"rounds":int(old.rounds),"best":int(old.best),"data":stage.data.duplicate(true)}
 if stage.done:
  settled=true
  if id=="kart":sim.Lights.CITY.league.record(sim,id,stage.score)
  if id=="ghost" and companion>0:sim.Lights.Hearth.Visits.remember(sim,companion,"Explore the old inn together")
  new_best=stage.score>row.best
  if id!="auction" or not stage.game.withdrawn:row.rounds=mini(999999999,row.rounds+1)
  row.best=maxi(row.best,stage.score)
 if row==old:return
 sim.extension_state(Catalog.KEY)[id]=row
 sim.dirty=true
 sim.save()

func back(g):
 if g.page!=PAGE:return
 if cabinet and id!="":lobby(g)
 elif cabinet and source!="home":
  cabinet=false
  lobby(g)
 elif id!="":
  if paused:paused=false
  elif stage.done:lobby(g)
  else:suspend()
 else:
  exit_to_world(g)

func command(g,op):
 if g.page!=PAGE or sim==null:return
 if op=="foodtruck:open":
  g.workshop.foodtruck(g)
  return
 if op=="back":
  back(g)
  return
 if id=="":
  if cabinet:
   if op=="tank":
    play(g,"tide")
    stage.game.home_view=true
    stage.game.mode="tank"
    stage.game.timer=0.
  elif op=="cabinet":
   cabinet=true
   g.display(PAGE)
  elif op.begins_with("play:"):play(g,op.trim_prefix("play:"))
 elif paused or stage.done:
  match op:
   "lobby":lobby(g)
   "resume":paused=false
   "retry":play(g,id)
 elif op=="pause":suspend()

func tick(g,dt):
 if sim==null:return
 if g.page!=PAGE:
  release(g)
  return
 if not paused and id!="":stage.step(dt)

func origin(g):
 return ((g.view-Vector2(1000,500))*.5).round()

func touch(g,pointer,kind,pos):
 var p=pos-origin(g)-Vector2(0,50)
 if finger>=0:
  if pointer==finger:
   if kind in ["up","cancel"]:finger=-1
   stage.event(kind,p)
  return true
 if g.tap_id>=0:return false
 if kind!="down" or paused or stage.done or not Stage.FIELD.has_point(p):return false
 finger=pointer
 stage.event("down",p)
 if cabinet and stage.game.mode=="shore":lobby(g)
 return true

func capture_input(g,e):
 if g.page!=PAGE or id=="":return false
 if e is InputEventScreenTouch:
  return touch(g,e.index,"cancel" if e.canceled else ("down" if e.pressed else "up"),e.position)
 if e is InputEventScreenDrag:return touch(g,e.index,"move",e.position)
 if e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT:
  return touch(g,99,"down" if e.pressed else "up",e.position)
 if e is InputEventMouseMotion and e.device!=-1:return touch(g,99,"move",e.position)
 return false

func draw(g):
 g.origin=origin(g)
 var o=g.origin
 var bg=Color("12313e")
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),bg)
 stage.ui=g.ui
 if id=="":
  g.ui.draw_set_transform(o)
  if cabinet:Cabinet.draw(g,stage,C,source=="home")
  else:Tickets.draw(g,stage,Catalog,C)
  g.ui.draw_set_transform(Vector2.ZERO)
  stage.ui=null
  return
 g.ui.draw_set_transform(o+Vector2(0,50))
 stage.game.draw(stage)
 g.ui.draw_set_transform(Vector2.ZERO)
 stage.ui=null
 # Clip moving sprites to the playfield even on wider phones and tablets.
 if o.x>0:
  g.ui.draw_rect(Rect2(0,0,o.x,g.view.y),bg)
  g.ui.draw_rect(Rect2(o.x+1000,0,o.x+1,g.view.y),bg)
 if o.y>0:g.ui.draw_rect(Rect2(0,o.y+500,g.view.x,o.y+1),bg)
 g.ui.draw_rect(Rect2(0,0,g.view.x,o.y+50),bg)
 var record=Catalog.read(sim.s,id)
 g.txt(Catalog.TICKETS[id][0],122,24,22,g.PAPER,1,208)
 if id=="night" and g.workshop.can_sell(g):
  g.button(286,3,258,43,g.workshop.Truck.title(g),C+"foodtruck:open",g.GOLD,"",19,true)
 else:g.txt(Catalog.TICKETS[id][1],415,24,17,g.MINT,1,360)
 g.txt("Best  %d    ·    %d games"%[record.best,record.rounds],746,24,16,g.GOLD,1,252)
 if cabinet:
  g.button(875,2,112,44,"Collection",C+"back",g.CREAM,"",17)
  return
 if not paused and not stage.done:
  g.button(875,2,112,44,"Pause",C+"pause",g.CREAM,"",17)
  return
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("09242fa8"))
 g.card(g.rect(192,123,616,254),g.PAPER,28,6)
 var title="Take a break" if paused else ("New record!" if new_best else "Round over")
 g.txt(title,500,164,28,g.TEAL,1)
 g.txt("Festival  ·  "+Catalog.TICKETS[id][0] if paused else stage.summary,500,209,20,g.INK,1,566)
 g.txt("Your prizes and completed scores are saved" if paused else "Score  %d     /     Best  %d"%[stage.score,record.best],500,251,18,g.SLATE,1,555)
 g.button(220,294,166,56,{"beach":"White Beach","club":"Club"}.get(source,"Festival"),C+"lobby",g.PALE)
 if paused:
  g.button(409,294,166,56,"Restart",C+"retry",g.MINT)
  g.button(598,294,180,56,"Resume",C+"resume",g.GOLD)
 else:g.button(408,294,370,56,"Play again",C+"retry",g.GOLD)

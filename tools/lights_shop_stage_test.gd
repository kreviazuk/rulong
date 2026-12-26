extends "res://tools/lights_visits_test.gd"

const Counter=preload("res://scripts/features/lights/shopfront.gd")
const Moving=preload("res://scripts/features/lights/moving.gd")
class Canvas extends NullCanvas:
 func draw_texture_rect(_tex,_rect,_tile):pass
var views=[]

func open(sim,key):
 h=Desk.new()
 h.ui=Canvas.new()
 h.open(sim,key,Counter if key=="shopfront" else Moving)
 h.game.mount(h,root)
 h.game.draw(h)

func close():
 for scene in [h.game.stage,h.game.second if h.key=="moving" else null]:
  if scene and scene.view:views.append(weakref(scene.view))
 h.game.release()
 check(h.game.stage==null,"release stage")
 h.game=null

func press(op,v=null):
 h.game.draw(h)
 for button in h.game.hot:
  if button[1]!=op or button[2]!=v:continue
  check(Desk.FIELD.encloses(button[0]),"button on screen")
  var pos=button[0].get_center()
  h.event("down",pos)
  h.event("up",pos)
  h.game.draw(h)
  return true
 return check(false,"missing "+str([op,v]))

func shops():
 for id in 10:
  var sim=fresh()
  sim.s.cash=10000
  open(sim,"shopfront")
  if not press("shop",id) or not press("open"):return
  var f=h.game
  var s=f.stage
  check(s.view.own_world_3d and s.nodes.has("bay"),"real stockroom")
  for product in 4:
   press("choose",product)
   press("order",3)
   check(s.incoming==product and s.nodes[product].mesh.get_surface_count()==1,"order "+str(product))
  press("slot",1)
  press("tab",4)
  press("color",2)
  check(s.nodes.has("shop"),"awning")
  press("sign")
  press("tab",2)
  var v=f.visitor
  check(s.current.id==v.who and s.nodes.has("counter"),"real order")
  var p=Vector2(117,240)
  h.event("down",p)
  h.event("move",Vector2(334,204))
  f.draw(h)
  check(f.moving and s.nodes[0].position.x>0,"drag")
  h.event("up",Vector2(651+int(v.gift)*205,313))
  h.time+=.48
  f.draw(h)
  check(s.departing.id==v.who and s.current.id==f.visitor.who,"handoff")
  check(s.nodes["bag"+str(int(v.gift))].visible and f.store.stock==10,"bag or wrapped parcel")
  h.time+=1.4
  f.draw(h)
  check(not s.departing and not s.nodes.bag1.visible and not s.nodes.bag0.visible,"finish")
  press("pass")
  h.time+=.61
  f.draw(h)
  check(s.handed==-1 and f.store.sold==1,"pass")
  press("tab",3)
  check(sim.valid(JSON.parse_string(JSON.stringify(h.s))),"sale saved")
  close()
  await process_frame

func moving():
 for board_id in 6:
  var sim=fresh()
  open(sim,"moving")
  var f=h.game
  var o=h.data.offer
  o.van=board_id
  check(f.stage.nodes.has("address") and f.second.nodes.has("address"),"two homes")
  press("pick",board_id%2)
  var s=f.stage
  check(s.helper.id==o.who and s.nodes.has("van"),"van and owner")
  for i in 3:
   var code=f.LOADS[board_id][i]
   press("take",i)
   if code>=12:press("turn")
   press("hint")
   check(s.nodes[12+code%12].visible,"hint")
   press("hint")
   press("cell",code%12)
   check(o.items[i]==code and s.nodes["load"+str(i)].visible,"load")
   press("cell",code%12)
   check(o.items[i]<0 and not s.nodes["load"+str(i)].visible,"remove")
   if code>=12:press("turn")
   press("cell",code%12)
  var copy=JSON.parse_string(JSON.stringify(h.s))
  check(sim.valid(copy),"packed save")
  close()
  sim.s=copy
  open(sim,"moving")
  check(h.game.stage.nodes.load0.visible and h.game.stage.nodes.load2.visible,"resume cargo")
  press("move")
  check(h.game.stage.nodes.has("address") and h.data.log.size()==1,"new address")
  close()
  await process_frame

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 await shops()
 await moving()
 await process_frame
 await process_frame
 for token in views:check(not is_instance_valid(token.get_ref()),"viewport released")
 print("Shops & moving in 3D: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)

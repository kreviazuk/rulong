extends "res://scripts/features/lights/outing_panel.gd"
const Scene=preload("res://scripts/features/lights/destination_scene.gd")
const PAD=Vector2(87,354)
var host
var world
var strolling=false
var pad_down=false
var overlay=false

func mount(h,g):
 host=g
 if h.key=="trips" and h.data.p in [3,4]:enter_world(h,h.data.d)

func enter_world(h,area):
 if not is_instance_valid(host):return
 if not world or world.area!=area:
  close_world()
  world=Scene.new()
  world.start(h,host,area)
 elif area==Scene.ISLAND:world.refresh(h)
 world.viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 strolling=true
 overlay=false
 suspend()

func suspend():
 pad_down=false
 hot.clear()
 if world:world.stop()

func desk_view():
 suspend()
 if world:world.viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
 strolling=false
 overlay=false

func close_world():
 desk_view()
 if world:world.release()
 world=null

func release():
 close_world()
 host=null

func tick(h,dt):
 if strolling:world.frame(h,dt)

func input(h,kind,p):
 if not strolling:return super.input(h,kind,p)
 if kind in ["up","cancel"]:
  pad_down=false
  world.stick=Vector2.ZERO
  if kind=="cancel":world.stop()
  return
 if kind=="down":
  for b in hot:
   if b[0].has_point(p):return super.input(h,kind,p)
  if overlay or p.y<73:return
  if p.distance_to(PAD)<81.:
   pad_down=true
   world.stop()
  else:
   world.pick(p)
   return
 if pad_down:
  var move=(p-PAD)/52.
  world.stick=move.limit_length() if move.length()>.11 else Vector2.ZERO

func scenery(h,name,sub,desk_label):
 h.ui.draw_texture_rect(world.viewport.get_texture(),Rect2(0,0,1000,450),false)
 if overlay:return
 h.box(13,11,487,62,"173746e7",17)
 h.text(name,256,30,20,MILK,463)
 h.text(sub,256,54,16,GOLD,461)
 button(h,663,14,143,51,"Close view" if world.wide else "Vista","angle",null,MINT,17)
 button(h,818,14,168,51,desk_label,"desk",null,PAPER,18)
 h.dot(PAD.x,PAD.y,68,"1b415756")
 h.dot(PAD.x,PAD.y,62,"fff7df4d")
 h.dot(PAD.x,PAD.y,57,"12354149")
 h.dot(PAD.x+world.stick.x*38,PAD.y+world.stick.y*38,29,"fffbe4e5")
 h.dot(PAD.x+world.stick.x*38,PAD.y+world.stick.y*38,22,"3c807da4")

func aim_button(h,x,w,label,i):
 var c=MINT if world.near(world.approach(i)) else (GOLD if world.goal==i else PAPER)
 button(h,x,377,w,58,label,"lead",i,c,17)

func pin(h,where,label,op,id,active):
 if world.near(where):return
 var px=world.pixel(where,.524)
 if px.x<78 or px.x>922 or px.y<102 or px.y>350 or px.distance_to(PAD)<94:return
 var tint=GOLD if active else MILK
 h.line(px.x,px.y+8,px.x,px.y+31,INK,3)
 h.dot(px.x,px.y+28,7,INK)
 h.dot(px.x,px.y+28,4,tint)
 h.box(px.x-35,px.y-21,70,43,"183b47db",14)
 h.text(label,px.x,px.y,19,tint,63)
 hot.append([Rect2(px.x-37,px.y-23,74,54),op,id])

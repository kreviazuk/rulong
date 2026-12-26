extends "res://scripts/features/lights/hearth_stage.gd"

# Keep the floor exactly under Build's existing grid, including drag-to-paint
# and the uncommitted workshop preview. The tilt accounts for rectangular tiles.
const Grid=preload("res://scripts/features/lights/build_art.gd")
const FIELD=Rect2(0,20,698,430)
var last_time=0.

func _frame(_dt):
 var slope=float(Grid.H)/Grid.W
 room.camera.size=FIELD.size.y*PITCH/Grid.W
 room.camera.position=Vector3(0,slope,sqrt(1.-slope*slope))*30.
 room.camera.look_at(Vector3.ZERO)

func person(key,id,pos,moving):
 var tile=(pos-Grid.pos(0))/Vector2(Grid.W,Grid.H)
 return {"key":key,"id":int(id),"age":28,"x":tile.x,"y":tile.y,"target":-1,
  "pose":"walk" if moving else "idle","active":id==0}

func show(h,b):
 var people=[]
 if not b.design:
  people.append(person("me",0,b.walk,not b.route.is_empty()))
  if b.visiting(h):people.append(person("guest",b.plan.host,b.guest_pos,not b.guest_path.is_empty()))
 var cells=b.plan.cells
 var base=b.level*54
 if b.workshop and not b.workshop.draft.is_empty():
  cells=cells.duplicate()
  for i in 54:cells[base+i]=b.workshop.draft.rows[i]
 var home=h.s.extensions.lights.get("hearth",{}) if b.plan.owned else {}
 var decor={"style":h.s.extensions.get("wardrobe",{}).get("style",[0,0,0,0]),
  "theme":home.get("theme",0),"turns":home.get("turns",{}),"locks":home.get("locks",{}),
  "plants":2 if b.ripe(h) else 0,"body":h.sim.Lights.Vitality.body(h.s)}
 sync(cells,b.level,people,decor,h.s.time,clampf(h.time-last_time,0.,.1))
 last_time=h.time
 var sky="25465f" if hour==2 else Grid.P.SITES[b.site][2]
 env.background_color=Color(sky)
 viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
 h.box(0,0,698,450,sky)
 h.ui.draw_texture_rect(texture(),FIELD,false)
 if b.design:
  for j in 10:
   var x=Grid.X+j*Grid.W
   h.line(x,Grid.Y,x,Grid.Y+6*Grid.H,"4a302c52",1.)
  for j in 7:
   var y=Grid.Y+j*Grid.H
   h.line(Grid.X,y,Grid.X+9*Grid.W,y,"4a302c52",1.)
  var entry=Grid.pos(Grid.P.ENTRY)
  h.box(entry.x-24,entry.y-12,48,24,Grid.WOOD,7)
  h.text("Entry",entry.x,entry.y,15,Grid.PAPER)
 for i in 54:
  var id=int(cells[base+i][1])
  if not id:continue
  var wear=Grid.P.USE[id][5]
  var broken=wear and b.plan.wear[wear]>=4
  if not broken and not (id==18 and b.ripe(h)):continue
  var v=Grid.pos(i)+Vector2(21,-14)
  h.dot(v.x,v.y,10,Grid.CLAY if broken else Grid.GOLD)
  h.text("!" if broken else "★",v.x,v.y,14,Grid.PAPER if broken else Grid.INK)
 Grid.selection(h,b)

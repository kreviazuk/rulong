extends RefCounted

# Exercise the same touch events that the town directory and floor plan use.
static func drag(t,a,z):
 var p=t.host.origin(t.g)+Vector2(0,50)
 t.touch_at(p+a,true)
 var e=InputEventScreenDrag.new()
 e.index=3
 e.position=p+a.lerp(z,.5)
 t.g._input(e)
 t.touch_at(p+z,false)

static func exercise(t) -> bool:
 var g=t.g
 var host=t.host
 g.s.cash=maxi(600,int(g.s.cash))
 if not await t.enter() or not await t.tap(t.C+"build"):return false
 var b=host.desk.game
 var cash=g.s.cash
 t.click(866,410)
 if not t.check(b.prompt=="buy" and not b.plan.owned,"offer to buy the cabin"):return false
 t.click(622,305)
 if not t.check(b.plan.owned and not b.design and g.s.cash==cash-180,"paid for cabin once"):return false
 # Enter the house to initialize item turns, upgrades and the owner's location.
 if not await t.tap(t.C+"hearth") or not await t.tap(t.C+"back"):return false
 if not t.check(host.desk.game==b and b.plan.owned,"back to my property"):return false
 t.click(776,36)
 t.click(613,423)
 t.click(848,32)
 var w=b.workshop
 if not t.check(w!=null and w.studio!=null,"studio accessible"):return false
 var initial=b.plan.cells.duplicate(true)
 drag(t,Vector2(313,182),Vector2(601,182))
 if not t.check(not w.draft.is_empty() and w.draft.issue!="" and w.studio.openings==2,"two doors needed"):return false
 await t.capture("studio_wall")
 t.click(537,422)
 if not t.check(w.draft.issue=="" and b.plan.cells==initial,"draft with safe exits"):return false
 t.click(848,88)
 t.click(421,130)
 if not t.check(w.studio.area.size()==8 and w.draft.rows[14][0]==10,"fill the room with cedar"):return false
 await t.capture("studio_floor")
 t.click(912,142)
 t.click(421,130)
 if not t.check(w.draft.issue=="" and w.draft.rows[14][0]==10 and w.draft.rows[4][3]==7,"new brick finish"):return false
 await t.capture("studio_trim")
 t.click(912,415)
 if not t.check(w.draft.is_empty() and b.plan.cells!=initial and b.edits.size()==1,"combined renovation saved"):return false
 var remodeled=b.plan.cells.duplicate(true)
 t.click(940,88)
 drag(t,b.Art.pos(1),b.Art.pos(2))
 t.click(836,293)
 if not t.check(w.draft.rows[1][1]==8 and w.draft.rows[2][1]==1 and w.studio.current.decor.turns.get("2")==1,"swap furniture and turn bed"):return false
 await t.capture("studio_move")
 t.click(912,415)
 if not t.check(b.plan.cells[2][1]==1 and g.s.extensions.lights.hearth.turns.get("2")==1,"3D angle stored"):return false
 t.click(210,422)
 if not t.check(b.plan.cells==remodeled and not g.s.extensions.lights.hearth.turns.has("2"),"revert one edit and keeps room"):return false
 t.click(920,142)
 drag(t,b.Art.pos(2),b.Art.pos(3))
 if not t.check(w.draft.rows[3][1]==8 and w.draft.rows[2][1]==8,"copy lamp"):return false
 t.click(912,415)
 if not t.check(b.plan.cells[3][1]==8 and b.edits.size()==2 and g.s.cash==cash-180,"copy committed without another purchase"):return false
 t.click(210,422)
 t.click(76,421)
 if not t.check(b.workshop==null and b.plan.cells==remodeled and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"house still loads"):return false
 if not await t.tap(t.C+"hearth"):return false
 await t.capture("studio_home")
 if not t.check(host.desk.game.world.plan.cells==remodeled,"3D room uses the same floor"):return false
 for i in 3:
  if not await t.tap(t.C+"back"):return false
 g.back()
 return t.check(g.page==t.coast.PAGE and t.coast.mode=="walk","from Studio to street")

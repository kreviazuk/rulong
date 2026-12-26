extends RefCounted

# Enter from the town directory with a family in an owned home.
static func exercise(t) -> bool:
 var host=t.host
 var desk=host.desk
 if not t.check(desk.key=="routines","daily routines page"):return false
 var game=desk.game
 var members=game.B.roster(t.g.sim)
 if not t.check(members.has("cSky"),"Sky available"):return false
 var parent="p20"
 if not await t.press("member",parent) or not await t.press("suggest"):return false
 await t.capture("routine_suggest")
 if not await t.press("apply"):return false
 var actor=game.actor(desk)
 var restore=actor.get("free",false)
 if restore and not await t.press("auto"):return false
 if not await t.press("member","cSky") or not await t.press("suggest") or not await t.press("apply"):return false
 var child=game.actor(desk)
 if not t.check(not child.is_empty(),"opened home before configuring"):return false
 if not child.free and not await t.press("auto"):return false
 var slot=game.period(t.g.sim)
 if slot<5:
  if not await t.press("slot",slot+1) or not await t.press("focus",2):return false
 if not await t.press("slot",slot) or not await t.press("focus",2):return false
 if not t.check(game.due(t.g.s,"cSky",slot)==2,"choose today's activity"):return false
 await t.capture("routine_plan")
 if not await t.press("follow"):return false
 if not t.check(host.desk.key=="hearth" and host.desk.data.selected=="cSky" and host.desk.game.stage.zoomed,"follow selected member in 3D"):return false
 var old=host.desk.data.speed
 if old==0:
  await t.frame()
  t.click(544,421)
 var diary=game.row_for(t.g.s,"cSky")
 var before=diary.wins
 var captured=false
 for n in 530:
  t.g._process(.05)
  if not captured and child.progress>1:
   await t.capture("routine_follow")
   captured=true
  if diary.wins>before:break
 if not t.check(captured and diary.wins==before+1,"watch a scheduled task finish"):return false
 if old==0:
  await t.frame()
  t.click(482,421)
 if not await t.tap(t.C+"back") or not t.check(host.desk==desk,"back to routines"):return false
 if restore:
  if not await t.press("member",parent) or not await t.press("auto"):return false
 if not await t.press("journal"):return false
 await t.capture("routine_notes")
 if not await t.press("journal"):return false
 return t.check(t.g.sim.valid(JSON.parse_string(JSON.stringify(t.g.s))),"routine save valid")

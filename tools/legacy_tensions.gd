extends RefCounted

# Called on the Family Matters desk with an established household.
static func exercise(t) -> bool:
 var h=t.host.desk
 if not t.check(h.key=="tensions","open Family Matters"):return false
 var game=h.game
 if game.notice(h.s)=="":
  if not await t.press("who","cSky") or not await t.press("open",3):return false
 await t.capture("family_talk")
 if not await t.press("space",0):return false
 for i in 2:
  if not await t.press("hear",i):return false
 await t.capture("family_mediation")
 var match_plan=int(game.NEED[h.data.talk.topic])
 if not await t.press("plan",match_plan):return false
 if not t.check(game.notice(h.s)=="Follow up","agreement pending"):return false
 await t.capture("family_promise")
 if not await t.press("join",0):return false
 if not t.check(game.notice(h.s)=="" and h.data.log[0][4]==match_plan+3 and h.sim.valid(h.s),"followed through"):return false
 await t.capture("family_peace")
 return true

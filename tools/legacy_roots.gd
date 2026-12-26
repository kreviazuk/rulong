extends RefCounted

# Entry point shared by the coast integration test and desktop gallery.
static func exercise(t) -> bool:
 var desk=t.host.desk
 if not t.check(desk.key=="roots","Family Roots page"):return false
 var r=desk.game
 var person="cSky" if r.members.has("cSky") else "me"
 if not await t.press("person",person) or not await t.press("tab",0):return false
 var p=desk.data[person]
 if not t.check(r.who==person and (person=="me" or p.source>0),"select member and show inherited traits"):return false
 await t.capture("roots_tree")
 var stamp=t.g.s.time
 var id=r.scenario(t.g.s,person,r.members[person].age)
 if not await t.press("tab",1):return false
 await t.capture("roots_story")
 var skill=r.ROWS[id][2][1]
 if not await t.press("choose",0):return false
 if not t.check(t.g.s.time==stamp+20 and r.daily_done(t.g.s,p) and p.practice[skill]>=1,"daily choice recorded"):return false
 await t.capture("roots_lesson")
 if not await t.press("tab",2) or not await t.press("focus",skill):return false
 await t.capture("roots_gifts")
 return t.check(p.focus==skill and t.g.sim.valid(JSON.parse_string(JSON.stringify(t.g.s))),"focus and roots persisted")

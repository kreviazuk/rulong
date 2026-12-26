extends RefCounted

static func exercise(t) -> bool:
 var h=t.host.desk
 if not t.check(h.key=="moving" and not h.data.offer.is_empty(),"resident needs a hand"):return false
 var o=h.data.offer
 var who=int(o.who)
 var old=t.g.s.time
 var cash=t.g.s.cash
 await t.capture("moving_offers")
 if not await t.press("pick",0):return false
 await t.capture("moving_van")
 for i in 3:
  var pos=h.game.LOADS[o.van][i]
  if not await t.press("take",i):return false
  if pos>=12 and not await t.press("turn"):return false
  if not await t.press("cell",pos%12):return false
  if not t.check(o.items[i]==pos,"load piece "+str(i)):return false
 await t.capture("moving_packed")
 if not await t.press("move"):return false
 await t.capture("moving_keys")
 if not t.check(h.game.person(t.g.s,who).home==o.want and h.data.offer.is_empty(),"move into first choice"):return false
 if not t.check(t.g.s.time==old+35 and t.g.s.cash==cash and t.g.sim.valid(JSON.parse_string(JSON.stringify(t.g.s))),"resident covers costs"):return false
 if not await t.press("visit"):return false
 if not t.check(t.host.desk.key=="visits" and t.host.desk.game.who==who,"visit new address"):return false
 if not await t.tap(t.C+"back"):return false
 return t.check(t.host.desk.key=="moving","return to moving day")

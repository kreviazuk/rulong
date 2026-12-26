extends RefCounted

static func exercise(t) -> bool:
 var pets=t.host.desk.game
 var sim=t.g.sim
 if not t.check(t.host.desk.key=="pets" and pets.litter(sim.s).is_empty(),"pet nursery"):return false
 if pets.current(sim.s)==0:
  await t.capture("pets_adopt")
  if not await t.press("adopt",1):return false
 if not await t.press("mate",2):return false
 await t.capture("pets_pair")
 var cash=sim.s.cash
 if not await t.press("pair",2) or not await t.press("bed"):return false
 var p=pets.litter(sim.s)
 if not t.check(cash-24==sim.s.cash and p.bed,"pair and prepare a blanket"):return false
 await t.capture("pets_wait")
 for i in 2:
  if not t.check(sim.sleep_at(4 if sim.s.extensions.lights.get("build",{}).get("owned",false) else 3),"sleep until the baby arrives"):return false
 if not await t.press("pick",6):return false
 await t.capture("pets_name")
 if not await t.press("name",6) or not await t.press("train"):return false
 await t.capture("pets_toys")
 if not await t.press("hide"):return false
 for i in pets.cues:
  if not await t.press("cue",i):return false
 if not await t.press("feed"):return false
 await t.capture("pets_care")
 return t.check(p.id==6 and p.tricks==1 and p.bond==12 and sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"Miso remembered the toys")

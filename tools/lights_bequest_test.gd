extends "res://tools/lights_roots_test.gd"

# Use the actual family, age, bank and succession logic. All Life instances
# run without a save path. Reopen pages after swapping the save for its JSON.
const Fund=preload("res://scripts/features/lights/bequest.gd")

func open_fund():
 h.open(sim,"bequest",Fund)
 h.game.draw(h)

func wealth():
 var d=Fund.read(sim.s)
 return int(sim.s.cash)+int(sim.s.bank)+int(d.get("pot",0))+int(d.get("left",0))

func reload_fund():
 var record=JSON.parse_string(JSON.stringify(sim.s))
 if not check(sim.valid(record),"fund and full save survive JSON roundtrip"):return
 sim.s=record
 open_fund()

func transfers():
 fresh()
 var before=wealth()
 check(Fund.read(sim.s).is_empty() and sim.valid(sim.s),"legacy save without family fund")
 check(not Fund.move(sim,-1) and Fund.read(sim.s).is_empty(),"no overdraft")
 open_fund()
 for i in 3:
  press("amount",i)
  var cash=sim.s.cash
  press("transfer",1)
  check(sim.s.cash==cash-Fund.AMOUNTS[i] and wealth()==before,"set aside")
  reload_fund()
  press("amount",i)
  press("transfer",-1)
  check(sim.s.cash==cash and h.data.pot==0 and wealth()==before,"withdraw")
 check(Fund.move(sim,7),"odd savings from a small paycheck")
 reload_fund()
 press("transfer",-1)
 check(h.data.pot==0 and wealth()==before,"withdraw the last few dollars")
 for i in 10:
  check(Fund.move(sim,37) and Fund.move(sim,-37),"repeated transfers")
 check(h.data.log.size()==12 and h.data.log[0][1]==1 and h.data.log[1][1]==0,"recent activity bounded")
 press("tab",2)
 press("next",1)
 press("next",-1)
 for n in [0,-1,501,-Fund.MAXIMUM-1,Fund.MAXIMUM+1,1.01,"10",true,null,{},[]]:
  var old=sim.s.duplicate(true)
  check(not Fund.move(sim,n) and sim.s==old,"reject invalid amount "+str(n))
 sim.source="blocked"
 check(not Fund.move(sim,1) and wealth()==before,"blocked slot")
 fresh()
 sim.s.cash=Fund.MAXIMUM+900
 before=wealth()
 check(Fund.move(sim,Fund.MAXIMUM) and not Fund.move(sim,1),"capacity")
 check(wealth()==before and Fund.move(sim,-Fund.MAXIMUM) and wealth()==before,"large transfers")
 reload_fund()

func earnings():
 for rate in 3:
  for cash in [0,99,100,101,123,300]:
   fresh()
   open_fund()
   press("rate",rate)
   sim.s.cash=cash
   sim.s.pay=115
   var expected=mini(maxi(0,cash-100),[0,11,28][rate])
   day()
   check(h.data.pot==expected and sim.s.cash==cash-expected,"floor and percentage "+str([rate,cash]))
   check(h.data.date==sim.s.day and sim.s.pay==0,"settle yesterday's pay")
   var old=sim.s.duplicate(true)
   Fund.overnight(sim,999)
   check(old==sim.s,"no duplicate deduction")
   reload_fund()
   day()
   check(h.data.pot==expected,"no earnings today")
 fresh()
 open_fund()
 press("rate",2)
 sim.s.cash=Fund.MAXIMUM+120
 check(Fund.move(sim,Fund.MAXIMUM-2),"fill to within two dollars")
 sim.s.pay=200
 var before=wealth()
 day()
 check(h.data.pot==Fund.MAXIMUM and wealth()==before and h.data.log[0][2]==2,"cap automatic deposits")
 reload_fund()

func prepare_family():
 fresh()
 solo()
 if not couple():return false
 if not check(N.finish(sim,20,"baby","Sky"),"first pregnancy"):return false
 day()
 day()
 if not check(N.finish(sim,20,"birth"),"first child"):return false
 h.open(sim,"kids",Kids)
 tap(790,42)
 confirm(700,351)
 day()
 day()
 h.open(sim,"kids",Kids)
 tap(790,42)
 confirm(700,305)
 return check(Kids.profiles(sim.s).size()==3,"three children")

func succession():
 fresh()
 N.Daily.state(sim)
 sim.s.day+=120
 var old=wealth()
 check(Legacy.inherit_home(sim) and wealth()==old and Fund.read(sim.s).is_empty(),"hand over an old save without a fund")
 fresh()
 N.Daily.state(sim)
 check(Fund.move(sim,101),"single saver")
 open_fund()
 press("tab",1)
 press("share",2)
 press("staged",true)
 var plan=Fund.preview(sim.s)
 check(plan.heir=="River" and plan.now==35 and plan.later==66 and plan.names.is_empty(),"single heir")
 old=sim.s.duplicate(true)
 check(not Legacy.inherit_home(sim) and sim.s==old,"cannot inherit early")
 sim.s.day+=120
 var sum_before=wealth()
 if not check(Legacy.inherit_home(sim),"single transfer"):return
 check(sim.s.bank==35 and wealth()==sum_before and Fund.read(sim.s).left==66,"first share")
 reload_fund()
 for due in [1,0]:
  var before=sim.s.bank
  day()
  check(sim.s.bank==before+33 and h.data.left==due*33 and h.data.due==due,"installment "+str(due))
  Fund.overnight(sim,500)
  check(sim.s.bank==before+33,"no duplicate installments")
  reload_fund()
 day()
 check(sim.s.bank==101,"payments ended")
 if not prepare_family():return
 sim.s.day+=120
 sim.s.cash=1000
 if not check(Fund.move(sim,307),"family fund deposit"):return
 var family=sim.s.duplicate(true)
 for kid in Kids.profiles(family):
  for share in 3:
   for staged in [false,true]:
    sim.s=family.duplicate(true)
    sim.s.extensions.lights.kids.heir=kid.name
    open_fund()
    press("tab",1)
    press("share",share)
    press("staged",staged)
    plan=Fund.preview(sim.s)
    var gift=[0,38,76][share]
    var net=307-2*gift
    var later=net/3*2 if staged else 0
    check(plan.heir==kid.name and plan.names.size()==2 and kid.name not in plan.names,"exclude chosen heir")
    check(plan.now==net-later and plan.later==later and plan.each==gift,"gifts and rounding")
    sum_before=wealth()
    var bank=sim.s.bank
    if not check(Legacy.inherit_home(sim),"pass to "+kid.name):return
    var d=Fund.read(sim.s)
    check(sim.s.bank==bank+net-later and d.pot==0 and d.left==later,"correct transfer")
    check(wealth()+2*gift==sum_before and d.rate==0 and d.share==0 and not d.staged,"money conserved and heir picks new settings")
    var archive=N.Daily.read(sim.s).archive.back()
    check(archive.heir==kid.name and archive.memories.bequest==plan,"signed plan archived")
    reload_fund()
    press("tab",2)
    check(not Legacy.inherit_home(sim),"handover cannot be repeated")
 # A second legitimate handover while payments are outstanding, for example
 # after a long age jump, must credit the remaining balance exactly once.
 sim.s.day+=120
 sum_before=wealth()
 check(Legacy.inherit_home(sim) and wealth()==sum_before and Fund.read(sim.s).left==0,"remaining balance follows successor")
 reload_fund()

func malformed():
 fresh()
 open_fund()
 check(Fund.move(sim,25),"seed valid fund")
 var d=h.data
 for k in d:
  var missing=d.duplicate(true)
  missing.erase(k)
  check(not Fund.valid(missing,sim.s),"missing "+k)
  for bad in [-1,3.4,null,{},true,"0",Fund.MAXIMUM+1]:
   if k=="staged" and bad is bool:continue
   var copy=d.duplicate(true)
   copy[k]=bad
   check(not Fund.valid(copy,sim.s),"invalid "+k)
 for pair in [[0,2],[1,2],[1,0],[3,3]]:
  var copy=d.duplicate(true)
  copy.left=pair[0]
  copy.due=pair[1]
  check(not Fund.valid(copy,sim.s),"mismatched payment state")
 for row in [[1,0],[1,0,0],[0,1,2],[2,0,2],[1,5,3],[1,"2",4],[1,2,1.2]]:
  var copy=d.duplicate(true)
  copy.log=[row]
  check(not Fund.valid(copy,sim.s),"invalid log row")
 var bad_save=sim.s.duplicate(true)
 bad_save.extensions.lights.bequest.share=3
 check(not sim.valid(bad_save),"save validates family fund")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 transfers()
 earnings()
 succession()
 malformed()
 print("Family fund: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)

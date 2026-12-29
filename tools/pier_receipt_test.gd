extends "res://tools/coast_test.gd"

# A paid meal and a refund on the same shift. Only the completed meal
# receives the negotiated tip. All money and receipt checks use real saves.
const Story=preload("res://scripts/features/breakwater/story.gd")

func shift(rate):
 var w=g.workshop
 var harbor=f.stage.district.harbor
 f.point=harbor.doors.foodtruck
 harbor.frame(f,"foodtruck")
 f.stage.update(0.,f.point,f.heading,false,true)
 await tap(C+"harbor:foodtruck")
 await frame()
 var a=w.truck
 check(a!=null,"walk up to food truck")
 if not a:return
 check(a.market_rate()==rate and (a.market_label()!="")==bool(rate),"night market agreement")
 var cash=g.s.cash
 for op in ["prepare","open","stop","refund:1","cook:0"]:
  check(a.command(w,op),"foodtruck "+op)
 a.tick(w,2.6)
 check(a.command(w,"flip:0"),"turn")
 a.tick(w,2.6)
 var ticket=a.shop.orders[0]
 for item in ["onion","cheese"]:
  if ticket[item]:check(a.command(w,item+":0"),"follow edited order")
 check(a.command(w,"pack:0:"+str(int(ticket.bag))),"package")
 check(a.command(w,"serve:0:"+str(ticket.change)),"give change")
 a.tick(w,3.)
 await frame()
 check(a.phase=="review" and a.shop.served==1 and a.shop.refunded==1,"one served and one refunded")
 if a.phase!="review":return
 check(a.shop.audit() and a.market_tip()==rate,"only served order eligible")
 var balance=cash+a.shop.net+rate
 var invoice=a._receipt.duplicate(true)
 check(a.command(w,"settle") and g.s.cash==balance,"payout includes one tip")
 check(not w.settle_foodtruck(invoice) and g.s.cash==balance,"no duplicate receipt")
 var saved=g.Life.new(true,slot,true)
 check(saved.source=="primary" and saved.s.cash==balance and Story.market_bonus(saved.s)==rate,"reload after sale")
 g.back()
 await frame()
 check(g.page==f.PAGE and f.action(g)=="harbor:foodtruck","returns to same stall")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 slot="user://qa-market-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 for i in 3:await frame()
 await shift(0)
 if not failed:
  for i in 3:check(Story.choose(g.sim,i,1),"cooperative stalls")
  await shift(4)
 g.workshop.release(g)
 f.close(g)
 g.sim.local=false
 g.queue_free()
 for i in 3:await process_frame
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(slot+suffix)
 print("Pier receipts: ",checks," checks, failures=",failed)
 quit(mini(1,failed))

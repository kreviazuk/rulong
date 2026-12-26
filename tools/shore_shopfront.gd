extends RefCounted

# A new branch, a restock and two sales through the real pointer surface.
static func exercise(t)->bool:
 var h=t.host.desk
 if not t.check(h.key=="shopfront","enter Shop Counter"):return false
 var f=h.game
 var before=h.s.cash
 if f.mode!=0 and not await t.press("tab",0):return false
 await t.capture("shop_street")
 if not await t.press("shop",0) or not await t.press("open"):return false
 if not t.check(h.s.cash==before-125 and f.store.stock==8,"found cafe once"):return false
 if not await t.press("tab",4) or not await t.press("mark",1) or not await t.press("color",1):return false
 await t.capture("shop_sign")
 if not await t.press("sign"):return false
 if not t.check(f.branch.mark==1 and f.store.style==1 and h.s.cash==before-140,"install Seashell Cafe awning"):return false
 if not await t.press("choose",3) or not await t.press("order",3):return false
 if not await t.press("price",-1) or not await t.press("slot",2):return false
 if not t.check(f.branch.stock[2]==3 and f.branch.shelf==[0,1,3],"put mugs on display"):return false
 await t.capture("shop_display")
 if not await t.press("tab",2):return false
 await t.capture("shop_counter")
 if not await t.press("pick",0) or not await t.press("pay",int(f.visitor.gift)):return false
 if not t.check(f.store.stock==7 and f.branch.sales.size()==1,"serve a visitor"):return false
 await t.frame()
 var item=f.visitor.item
 if not await t.press("tab",1) or not await t.press("choose",item):return false
 if not await t.press("order",1) or not await t.press("slot",1):return false
 if not await t.press("tab",2) or not await t.press("pick",item):return false
 await t.capture("shop_sale")
 if not await t.press("pay",int(f.visitor.gift)) or not await t.press("tab",3):return false
 await t.capture("shop_ledger")
 return t.check(f.store.sold==2 and f.branch.sales.size()==2 and h.sim.valid(JSON.parse_string(JSON.stringify(h.s))),"shared counter sales valid")

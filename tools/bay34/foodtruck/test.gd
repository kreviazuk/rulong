extends "res://tools/bay34/foodtruck/play.gd"

const Shop=preload("res://scripts/features/bay34/foodtruck/rules/shop.gd")
var nights=0

func _init():
 expanded=true
 super()

func _sell_all(day,menu,peak):
 var shop=Shop.new()
 if not check(shop.begin(peak,menu,3,day),"valid day and menu"):return -1
 var actual=[0,0,0]
 var total=0
 for wave in (3 if peak else 2):
  for slot in 2:
   var ticket=shop.orders[slot]
   var dish=ticket.dish
   actual[dish]+=ticket.qty
   total+=ticket.qty*Shop.PRICE[dish]
   while shop.stock[dish]<ticket.qty:
    if not check(shop.act("restock",slot,dish)=="","restock before a double"):return -1
   if not check(shop.act("cook",slot,dish)=="","matching portions"):return -1
  shop.tick(2.55)
  for slot in 2:
   if not check(shop.act("flip",slot)=="","flip on time"):return -1
  shop.tick(2.55)
  for slot in 2:
   var ticket=shop.orders[slot]
   for item in ["onion","cheese"]:
    if ticket[item]:shop.act(item,slot)
   if not check(shop.act("pack",slot,int(ticket.bag))=="" and shop.act("serve",slot,ticket.change)=="","serve after correction"):return -1
  shop.tick(Shop.DEPARTURE)
 check(shop.done() and shop.served==(6 if peak else 4) and shop.audit(),"closed and reconciled")
 check(actual==Shop.forecast(day,menu,peak) and total==shop.income,"forecast at unchanged prices")
 return shop.net

func _rotation():
 for peak in [false,true]:
  var last={}
  for day in range(1,8):
   var earnings=[]
   for menu in [[0],[1],[2],[0,1],[1,2],[0,2],[0,1,2]]:
    var preview=Shop.new()
    preview.begin(peak,menu,3,day)
    var fresh=preview.orders.duplicate(true)
    # User-visible fields must vary even when selling only one dish.
    for ticket in fresh:ticket.erase("guest")
    check(last.get(str(menu))!=fresh,"requests change overnight")
    last[str(menu)]=fresh
    earnings.append(_sell_all(day,menu,peak))
   check(earnings[6]>earnings[0],"a full menu outsells burgers at default stock")
   check(earnings.slice(3,6).max()>earnings[0],"a well chosen pair outsells burgers")

func rules():
 _rotation()
 for invalid in [[],[1,1],[3],[-1]]:
  check(not Shop.new().begin(true,invalid,1),"invalid menu "+str(invalid))
 var shop=Shop.new()
 if not check(shop.begin(true,[2],1) and not shop.begin(true,[0],2),"single opening"):return false
 var short=Shop.new()
 short.begin(true,[1,2],1)
 var before=short.ledger.duplicate(true)
 check(short.act("cook",1,2)=="stock" and short.stock==[0,1,1] and before==short.ledger,"short order preserves stock")
 before=shop.ledger.duplicate(true)
 check(shop.act("cook",0,1)=="dish" and shop.act("cook",0,2)=="","matching ingredient")
 check(shop.act("flip",0)=="early" and shop.orders[0].step=="front","no raw food")
 shop.tick(2.1)
 check(shop.act("flip",0)=="","turn inside window")
 shop.tick(2.1)
 check(shop.act("pack",0,0)=="bag" and shop.act("pack",0,1)=="","takeaway required")
 check(shop.act("serve",0,0)=="change" and shop.ledger==before,"reject wrong change")
 check(shop.act("serve",0,3)=="" and shop.act("serve",0,3)=="empty","single handover")
 shop.tick(2.4)
 check(shop.orders[0].is_empty(),"pickup time before next customer")
 shop.tick(.2)
 check(shop.orders[0].id==3,"queue replacement")
 shop.tick(500.)
 check(shop.done() and shop.served==1 and shop.refunded==5 and shop.income==7 and shop.net==5 and shop.audit(),"long frame crosses all timeouts")
 check(shop.ledger.filter(func(r):return r.kind=="timeout").size()==5,"every timeout fully refunded")
 before=shop.ledger.duplicate(true)
 shop.tick(10.)
 check(shop.act("refund",1)=="closed" and before==shop.ledger,"no stale transaction")
 shop.ledger[1].amount+=1
 shop.income+=1
 shop.net+=1
 return check(not shop.audit(),"detect altered tender despite matching totals")

func blocked_payment():
 var before=state()
 var filename=h.slot
 var bytes=FileAccess.get_file_as_bytes(filename)
 var backup=FileAccess.get_file_as_bytes(filename+".bak")
 var calls=h.calls
 var writes=h.writes
 await frame()
 var p=target("settle")
 if p==null:return false
 var settled=h.deposits.duplicate()
 # Only this script's new random fixture is corrupted, then restored.
 var corrupt=FileAccess.open(filename,FileAccess.WRITE)
 if not check(corrupt!=null,"prepare invalid fixture"):return false
 corrupt.store_string("{")
 corrupt.close()
 tap(p)
 check(a.phase=="review" and h.calls==calls+1 and h.writes==writes and FileAccess.get_file_as_string(filename)=="{" and state()==before,"bad primary stays intact")
 var restored=FileAccess.open(filename,FileAccess.WRITE)
 restored.store_buffer(bytes)
 restored.close()
 # Force Life.save()'s real FileAccess.open() failure, not a simulated
 # successful disk write followed by an artificial false result.
 if not check(DirAccess.make_dir_absolute(filename+".writing")==OK,"obstruct isolated staging file"):return false
 tap(p)
 check(DirAccess.remove_absolute(filename+".writing")==OK,"clear fixture obstruction")
 check(h.calls==calls+2 and h.writes==writes+1 and a.phase=="review" and a.error=="save" and h.deposits==settled and state()==before,"failed write rolls back cash and receipt")
 return check(FileAccess.get_file_as_bytes(filename)==bytes and FileAccess.get_file_as_bytes(filename+".bak")==backup,"save pair intact")

func settle():
 if not check(a.phase=="review" and a.pages()>1,"itemized balance"):return false
 if not await press("next") or not check(a.page==1,"next page") or not await press("prev"):return false
 if nights==0 and not await blocked_payment():return false
 if not await super():return false
 var before=state()
 check(not a.command(h,"settle") and not h.settle_foodtruck(h.receipt) and state()==before,"stale receipt cannot be collected twice")
 nights+=1
 return check(h.deposits.size()==nights,"one unique receipt per night")

func interruption():
 if not await press("prepare") or not await press("open"):return false
 advance(1.2)
 await frame()
 var source=target("cook:0")
 var dest=target("grill:0")
 if source==null or dest==null:return false
 var before=a.shop.orders.duplicate(true)
 touch(source,"down",3)
 touch(dest,"move",3)
 touch(dest,"cancel",3)
 touch(dest,"up",3)
 check(a.shop.orders==before,"cancelled drag leaves stock alone")
 touch(source,"down",3)
 touch(dest,"move",3)
 h.focus_changed(Node.NOTIFICATION_APPLICATION_PAUSED)
 advance(12.)
 check(a.paused and a.shop.orders==before and a.stage.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background freezes clocks and viewport")
 h.focus_changed(Node.NOTIFICATION_APPLICATION_RESUMED)
 touch(dest,"up",3)
 check(not a.paused and a.shop.orders==before and a.stage.viewport.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"release from old touch ignored")
 await frame()
 var second=target("cook:1")
 var right=target("grill:1")
 if second==null or right==null:return false
 touch(source,"down",10)
 touch(second,"down",11)
 touch(dest,"move",10)
 touch(right,"move",11)
 touch(right,"cancel",11)
 touch(dest,"up",10)
 touch(right,"up",11)
 check(a.shop.orders[0].step=="front" and a.shop.orders[1]==before[1] and a.shop.stock==[2,3,3],"independent fingers, cancel right while left cooks")
 advance(1.)
 var key=InputEventKey.new()
 key.keycode=KEY_ESCAPE
 key.pressed=true
 g._input(key)
 var left=a.shop.orders[0]
 if not check(a.overlay=="exit" and left.step=="front","escape confirms mid-shift exit"):return false
 var wait=left.wait
 advance(10.)
 if not check(left.wait==wait and g.s.cash==start_cash,"confirmation freezes shift"):return false
 var old_deposits=h.deposits.duplicate()
 if not await leave("leave"):return false
 a.release()
 return check(h.deposits==old_deposits and not a.command(h,"settle") and g.s.cash==start_cash,"abandoned shift cannot settle")

func practice(low):
 if not await press("practice") or not await press("dish:0"):return false
 if not check(a.menu==[1,2] and not a.rush,"custom practice menu"):return false
 if not await press("prepare") or not await press("open"):return false
 advance(.9)
 var shop=a.shop
 if not check(shop.orders[0].dish==1 and shop.orders[1].dish==2 and shop.orders[1].limit>90.,"practice orders and pace"):return false
 for slot in 2:
  if not await press("cook:"+str(slot)):return false
 advance(2.7)
 for slot in 2:
  if not await press("flip:"+str(slot)):return false
 advance(2.75)
 if low:await snap("practice-zh-low")
 if not await bag(1) or not await hand_over(1):return false
 if not await press("refund:0"):return false
 check(shop.refunded==1 and shop.wasted==1 and shop.ledger.back().kind=="refund","refund after cooking")
 advance(2.9)
 if not check(a.phase=="closing" and shop.orders[0].id==3 and shop.orders[1].id==4,"queue drains after pickup"):return false
 for slot in 2:
  if not await press("cook:"+str(slot)):return false
 advance(2.75)
 for slot in 2:
  if not await press("flip:"+str(slot)):return false
 advance(2.75)
 for slot in 2:
  if not await bag(slot):return false
 for slot in 2:
  if not await hand_over(slot):return false
 advance(3.)
 if not check(shop.done() and shop.served==3 and shop.refunded==1 and shop.income==30 and shop.cost==15 and shop.net==15,"independent practice balance"):return false
 return await settle()

func keypress(code):
 var event=InputEventKey.new()
 event.keycode=code
 for down in [true,false]:
  event.pressed=down
  g._input(event)

func keyboard():
 var zh=a.zh
 for i in a.hot.size():
  keypress(KEY_TAB if i==0 else KEY_RIGHT)
  if a.panel.focus=="rush":break
 keypress(KEY_ENTER)
 if not check(a.rush and a.phase=="setup","keyboard selects dinner rush"):return false
 keypress(KEY_LEFT)
 keypress(KEY_ENTER)
 if not check(not a.rush and a.phase=="setup","keyboard selects practice"):return false
 keypress(KEY_L)
 check(a.zh!=zh and g.language.chinese==a.zh,"keyboard toggles locale")
 keypress(KEY_L)
 return check(a.zh==zh and g.language.chinese==zh,"keyboard restores locale")

func suite():
 if not rules() or not keyboard():return false
 if a.zh and not await press("language"):return false
 advance(1.5)
 await snap("truck")
 if not await rush() or not await leave():return false
 f.quality=0
 if not await enter() or not await press("language"):return false
 if not check(a.zh and g.language.chinese,"Chinese UI") or not await practice(true):return false
 if not await leave():return false
 f.quality=1
 if not await enter() or not await interruption():return false
 if not await enter() or not await press("language"):return false
 if not check(not a.zh and not g.language.chinese,"English UI restored") or not await practice(false):return false
 var previous=a.shop
 var before=state()
 var writes=h.writes
 if not await press("again"):return false
 check(a.phase=="setup" and a.shop!=previous and a.shop.ledger.is_empty() and h.writes==writes and state()==before,"new shift clears till without charging twice")
 if not await leave():return false
 return check(nights==3 and (not visual or photos>=8),"complete high, low and medium visits")

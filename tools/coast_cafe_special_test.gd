extends "res://tools/coast_cafe_paths_test.gd"

const Special=preload("res://scripts/features/cafe_special_book.gd")
const Lines=preload("res://scripts/features/cafe_special_lines.gd")
const M="screen/cafe_menu/"
const OUTPUT="res://output/cafe_special/"

func photo(label):
 if not visual or label in ["mix","lab_talk","adjust"]:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(OUTPUT+label+".png")==OK,"capture "+label)

func taps(ids):
 for id in ids:
  if not (await tap(id)):return false
 return true

func unlock(i):
 if not (await tap("cafe_paths")):return false
 if i==0:
  g.activate(P+"special")
  check(paths.mode=="hub","no menu for unfinished recipes")
  if not (await tap(P+"choose:lab")):return false
 if not (await tap(P+"start")) or not check(paths.index==i,"independent research"):return false
 if not (await prepare(false)) or not (await discuss(false)) or not (await deliver(false)):return false
 if i==0:
  await photo("unlocked")
  if not (await tap(P+"special")):return false
  g.activate(P+"pick:1")
  check(paths.board.selected==0,"no unpublished recipe")
  await photo("first")
  if not (await taps([P+"publish",P+"remove","back"])):return false
  check(paths.mode=="paid" and Special.current(g.s)==-1,"withdraw before sale and restore receipt")
 if not (await taps([P+"hub",P+"album"])):return false
 if i==3:await photo("album")
 if not (await taps([P+"view:lab:"+str(i),P+"special"])):return false
 check(paths.board.selected==i and paths.mode=="special","album selection")
 if i>0:
  if not (await taps([P+"pick:0",P+"publish",P+"pick:"+str(i)])):return false
  check(Special.current(g.s)==0,"preview changes nothing")
 if not (await tap(P+"publish")):return false
 if i==3:await photo("listed")
 check(Special.current(g.s)==i and Special.sold(g.s)==0 and g.sim.valid(g.s),"publish before first sale")
 if not (await tap("back")) or not check(paths.mode=="album","back to album"):return false
 return await taps(["back","back"])

func counter_chat():
 var f=g.venues.learning
 var cash=g.s.cash
 f.chat_here(g,0)
 for request in ["What's today's special?","Could I get one iced maple latte, please?"]:
  f.input.text=request
  if not (await tap(L+"send")):return false
  if not check(f.chat.world.get("special")==0 and f.chat.order.is_empty() and "$7" in f.chat.line[0],"Mia offers today's exact special"):return false
  if request.begins_with("What"):await photo("mia")
  f.input.text="I'll think about it."
  if not (await tap(L+"world")):return false
  check(g.page=="screen/cafe_menu" and g.venues.cafe.menu.tab==3 and not g.venues.cafe.menu.review,"preview, not checkout")
  if not (await tap("back")):return false
  check(g.page==f.PAGE and f.input.text=="I'll think about it." and g.s.cash==cash,"preserve editor draft and cash")
 return await tap("back")

func buy():
 var menu=g.venues.cafe.menu
 var before=g.s.duplicate(true)
 if not (await taps(["cafe_menu",M+"tab:3",M+"listen",M+"special_cn",M+"special_cn"])):return false
 await photo("menu")
 g.activate(M+"special_buy")
 if not (await tap(M+"special_review")):return false
 await photo("confirm")
 if not (await tap("back")):return false
 check(not menu.review and g.s==before,"no payment without confirmation")
 if not (await tap(M+"special_review")):return false
 g.s.cash=6
 if not (await tap(M+"special_buy")):return false
 check(menu.review and menu.message!="" and g.s.coffee==before.coffee and g.s.cash==6,"insufficient cash")
 g.s.cash=before.cash
 # A draft that outlives the listing cannot purchase the replacement.
 Special.select(g.sim,-1)
 g.activate(M+"special_buy")
 check(menu.tab==0 and not menu.review and g.s.cash==before.cash,"stale payment refused")
 Special.select(g.sim,0)
 if not (await taps([M+"tab:3",M+"special_review",M+"special_buy"])):return false
 g.activate(M+"special_buy")
 check(g.s.cash==before.cash-7 and g.s.coffee==before.coffee+1 and g.s.time==before.time+3,"one purchase on repeated taps")
 check(g.s.shift==before.shift and g.s.pay==before.pay and menu.tab==0 and not menu.review,"ordinary menu restored")
 for key in [Special.KEY,"trade","cafe_pastries","learning","cafe_guests"]:
  check(g.s.extensions.get(key)==before.extensions.get(key),"separate personal purchase "+key)
 if not (await taps([M+"tab:1",M+"choose:0","back","back"])):return false
 await unload()
 await setup_shift()
 paths=g.venues.cafe_paths
 return check(g.sim.source=="primary" and Special.current(g.s)==0 and g.s.coffee==before.coffee+1,"purchase and listing restored")

func first(i,miss):
 if shift.step=="practice":
  if not (await tap(C+"begin")):return false
 if not check(shift.step=="reply" and shift.row.special==i and Lab.NAMES[i].to_lower() in shift.row.en,"guest orders the right special"):return false
 if not (await taps([C+"listen",C+"cn"])):return false
 if i==2:await photo("order")
 if miss and not (await tap(C+"say:"+str(shift.choices.find(2)))):return false
 if not (await tap(C+"say:"+str(shift.choices.find(0)))):return false
 g.activate(C+"item:0")
 g.activate(C+"ice:4")
 if not (await tap(C+"serve")):return false
 check(shift.step=="tray" and shift.tray==[-1,-1] and shift.issue==("reply" if miss else ""),"incomplete doesn't count")
 var item=shift.goods.find(shift.row.goal[1])
 var n=Lab.PUMPS[i]
 var ice=Lab.CUBES[i]
 if not (await tap(C+"item:"+str(item))):return false
 if miss:
  if not (await taps([C+"pump:"+str(n%3+1),C+"ice:"+str(ice),C+"serve"])):return false
  check(shift.step=="tray" and shift.issue=="both" and shift.warning!="","retry syrup")
  if not (await taps([C+"pump:"+str(n),C+"ice:"+str((ice+1)%3),C+"serve"])):return false
  check(shift.step=="tray" and "ice" in shift.warning,"retry ice")
  if not (await taps([C+"ice:"+str(ice),C+"item:"+str(3+(item+1)%3),C+"serve"])):return false
  check(shift.step=="tray" and "snack" in shift.warning,"retry pastry")
  if not (await tap(C+"item:"+str(item))):return false
 if not (await taps([C+"pump:"+str(n),C+"ice:"+str(ice)])):return false
 if i==2:await photo("mix_special")
 if not (await taps([C+"serve",C+"taste"])):return false
 if i==2:await photo("tasting")
 return check(shift.step=="next" and shift.handled[0].special==i,"guest reacts to delivery")

func travel():
 if not (await tap("leave")):return false
 if visual:await frame()
 g.enter(4)
 if not (await taps(["phone","app/jobs",B+"paths",P+"special",P+"service"])):return false
 if visual:await frame()
 for n in 2400:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 if not check(g.room==0 and g.page==paths.PAGE and paths.mode=="special" and paths.board.selected==0,"navigate to today's menu"):return false
 if not (await taps([P+"service","back"])):return false
 if not check(g.page=="screen/jobs" and Special.sold(g.s)==0,"return to career center on cancellation"):return false
 return await tap("back")

func service(i,miss=false):
 var sold=Special.sold(g.s)
 var count=Special.sales(g.s,i)
 var clean=Special.perfect(g.s,i)
 var cash=g.s.cash
 var rate=g.sim.careers.base("barista")
 var earned=Coach.Learning.count_all(g.s)
 var before=g.s.duplicate(true)
 if not (await tap("cafe_job")) or not (await first(i,miss)):return false
 check(g.s==before,"tasting alone has no side effects")
 var guest=shift.row.guest
 if not (await tap(C+"next")) or not (await serve_three(["both" if miss else "","",""],false,1)):return false
 check(g.s.cash==cash+rate+(6 if miss else 9) and g.s.time==before.time+180,"no double salary or sales revenue")
 for key in ["cafe_pastries","trade","cafe_guests",Book.KEY]:
  check(g.s.extensions.get(key)==before.extensions.get(key),"no changes to "+key)
 check(g.s.coffee==before.coffee and Special.sold(g.s)==sold+1 and Special.sales(g.s,i)==count+1,"one guest sale")
 check(Special.perfect(g.s,i)==clean+(0 if miss else 1),"first-try stats")
 check(Coach.Learning.count_all(g.s)==earned+(1 if clean==0 and not miss else 0),"one tasting phrase per recipe")
 var receipt=Special.last(g.s)
 check(receipt.index==i and receipt.guest==guest and receipt.issue==("both" if miss else ""),"saved feedback")
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and Special.read(disk.s)==JSON.parse_string(JSON.stringify(Special.read(g.s))),"sales committed with payroll")
 if i==2:await photo("pay")
 if not (await taps([C+"journal",J+"view:0",J+"order",J+"listen"])):return false
 var order=shift.journal_ticket(g)
 check(order.special==i and order.guest==guest and Lab.TITLES[i] in order.zh,"journal has actual special")
 if i==2:await photo("journal")
 if not (await taps(["back",C+"done","cafe_paths",P+"special",P+"review"])):return false
 if i==3:await photo("sales")
 g.activate(P+"remove")
 g.activate(P+"pick:"+str((i+1)%4))
 g.activate(P+"publish")
 check(Special.current(g.s)==i and Special.sold(g.s)==sold+1,"cannot change a sold special")
 return await taps(["back","back"])

func cycle():
 if not check(g.sim.hire(),"barista hired"):return false
 for j in 2:g.sim.shift(3,3)
 for i in 4:
  start_day()
  if not (await unlock(i)):return false
  if i==0:
   if not (await counter_chat()) or not (await buy()) or not (await travel()):return false
   if not (await taps(["cafe_paths",P+"special",P+"service"])):return false
   if not (await first(0,false)) or not (await tap("back")):return false
   check(g.cafe_free() and Special.sold(g.s)==0 and Coach.read(g.s).is_empty(),"abort after tasting")
  if not (await service(i,i==1)):return false
 start_day()
 if not (await tap("cafe_menu")):return false
 g.activate(M+"tab:3")
 check(Special.current(g.s)==-1 and Special.sold(g.s)==0 and g.venues.cafe.menu.tab==0,"next day removes special tab")
 if not (await taps(["back","cafe_paths",P+"special",P+"pick:1",P+"publish","back","back"])):return false
 for n in 2:
  if not (await service(1)):return false
 check(Special.sold(g.s)==2 and Special.sales(g.s,1)==3 and Special.perfect(g.s,1)==2,"two sales one day")
 start_day()
 var last=Special.last(g.s).duplicate(true)
 if not (await taps(["cafe_job",C+"begin"])):return false
 if not check(shift.special==null,"ordinary orders resume"):return false
 if not (await serve_three(["","",""])) or not (await taps([C+"journal",J+"view:0"])):return false
 return check(Special.last(g.s)==last and not shift.journal_ticket(g).has("special"),"ordinary journal and old feedback coexist")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or files().any(func(p):return FileAccess.file_exists(p)):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
 await setup_shift()
 paths=g.venues.cafe_paths
 seed(12025)
 check(await cycle(),"daily special cycle")
 await unload()
 paths=null
 shift=null
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Cafe daily special: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)

extends "res://tools/trade_test.gd"

const Book=preload("res://scripts/features/learning_book.gd")
const Life=preload("res://scripts/life.gd")
const SOLO_OUT="res://output/coast_021/game/"

func snap(label):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(SOLO_OUT+"solo_"+label+".png")==OK,"save "+label)

func check_book():
 var family=Life.new(false)
 check(Book.lookup(family,family.talks[11][0][3])=="b:11-0","warm up family index")
 var forbidden=RegEx.create_from_string("(?i)\\b(?:daughter|son|ruby|husband|your child|my child|my little girl|the kids)\\b")
 for site in 15:
  for j in 30:
   var id="b:%d-%d"%[site,j]
   var line=g.sim.talks[site][j]
   check(Book.row(g.s,id)==[line[3],line[2],line[0],line[1]],"permanent ID "+id)
   check(Book.lookup(g.sim,line[3])==id,"personal index "+id)
   check(line[3]!=line[4] and line[3]!=line[5] and line[4]!=line[5],"distinct choices "+id)
   check(forbidden.search(" ".join(line))==null,"no family-only dialogue "+id)
 for i in Book.AREAS.size()*Book.CAP:
  var id=str(i)
  var entry=Book.row(g.s,id)
  check("Dad" not in entry[2] and "dad" not in entry[3].to_lower() and Book.lookup(g.sim,entry[0])==id,"personal practice "+id)
 check("Dad" in Book.row(family.s,"8")[2] and "child" in Book.row(family.s,"b:11-0")[0],"unchanged family catalog")
 check(Book.lookup(family,family.talks[11][0][3])=="b:11-0","independent family index")

func check_cards():
 check(t.practice_title(g)=="Shopping List" and t.roster.size()==24,"personal list")
 for shop in t.Catalog.SHOPS:
  for entry in t.Phrases.ROWS[shop]:
   var card=t.Phrases.for_trip(entry,false)
   check(card.id==entry.id and card.cue!=entry.cue and card.cue_zh!=entry.cue_zh,"independent cue "+entry.id)
   var all=JSON.stringify(card).to_lower()
   for word in ["爸爸","女儿","ruby","dad","daughter"]:
    check(word not in all,"personal phrasing "+entry.id+" "+word)
   var expected=t.Catalog.quote(shop,t.Parser.parse(shop,entry.say))
   for text in [card.say]+card.variants:
    check(t.matches(shop,card,text) and t.Catalog.quote(shop,t.Parser.parse(shop,text))==expected,"same quote "+text)
   for text in [card.other,card.other2]:check(not t.matches(shop,card,text),"distractor "+text)

func coast_menu():
 await frame()
 var visible=g.hitboxes.map(func(box):return box[1])
 if not check(g.page=="screen/coast" and g.venues.coast.mode=="walk","coast walk"):return false
 for op in ["shops","town","slots"]:check(H+op not in visible,"no shortcut "+op)
 if not (await tap(H+"menu")):return false
 await frame()
 var options=g.hitboxes.map(func(box):return box[1])
 return check(H+"slots" not in options and H+"shops" in options and H+"town" not in options,"coast menu actions")

func solo_tour():
 if not check(g.venues.coast.active,"start on the coast"):return false
 if not (await coast_menu()) or not (await tap(H+"shops")):return false
 if not (await tap(C+"exit_trade")):return false
 if not (await coast_menu()) or not (await tap(H+"shops")):return false
 await snap("shops")
 if not (await challenge_round()):return false
 check(not g.s.extensions.life_path.groceries,"practice and cancellation leave first-day task open")
 for shop in [0,10,11,7,2,4]:
  if not (await tap(C+"shop:"+str(shop))):return false
  var before=g.s.cash
  for i in 5:
   if not (await tap(C+"example")):return false
   check("daughter" not in f.input.text and "Dad" not in f.input.text,"independent sample")
  var card=t.Phrases.for_trip(t.Phrases.ROWS[shop][-1],false)
  if not (await reply(card.say)):return false
  if shop==0:
   if not check(f.chat.field=="size" and f.chat.order.is_empty() and g.s.cash==before,"three hot mochas still need a size"):return false
   if not (await reply("Medium, please.")):return false
   check(f.chat.order.get("qty")==3 and f.chat.order.get("cost")==15,"keep all three hot mochas")
  var cost=f.chat.order.get("cost",0)
  if not check(cost>0 and g.s.cash==before,"draft only "+str(shop)):return false
  if not (await tap(C+"buy")):return false
  g.activate(C+"buy")
  check(g.s.cash==before-cost and f.chat.order.is_empty(),"pay once "+str(shop))
  var restored=Life.new(true,slot,true)
  check(restored.is_solo() and not restored.fallback and restored.s.cash==g.s.cash,"reload "+str(shop))
  check(restored.s.extensions.life_path.groceries==(shop in [2,4]),"confirmed food only "+str(shop))
  check(restored.talks[11][0]==g.sim.talks[11][0] and Extra.info(restored.s,picked).due>0,"preserve cues and schedule")
  if not (await tap("back")):return false
 if not (await tap(C+"exit_trade")):return false
 if not check(g.venues.coast.active and g.page=="screen/coast","exit to same coast"):return false
 g.enter(0)
 if not (await tap("cafe_more")) or not (await tap("site_more")):return false
 if not check(g.cafe_free(),"return to the café after closing More"):return false
 if not (await tap("phone")) or not (await tap("learning")):return false
 if not (await tap(C+"chat")) or not (await tap(C+"switch")):return false
 await snap("residents")
 await frame()
 var buttons=g.hitboxes.map(func(box):return box[1])
 for i in 15:check(C+"npc:"+str(i) in buttons,"resident "+str(i))
 check(C+"npc:15" not in buttons,"no family prompt")
 g.activate(C+"npc:15")
 check(f.mode=="people","unavailable contact cannot open by command")
 if not (await tap(C+"npc:6")):return false
 check(f.chat.npc==6 and "evening class" in f.chat.sample(g),"adult school")
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SOLO_OUT))
 slot="user://qa-solo-trade-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for ext in SUFFIXES:
  if FileAccess.file_exists(slot+ext):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(true,slot,true)
 if not g.sim.choose_start("solo"):
  quit(2)
  return
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.learning
 t=f.trade
 check_book()
 check_cards()
 check(await solo_tour(),"personal shopping tour")
 g.sim.local=false
 if g.venues.coast.active:g.venues.coast.close(g)
 f.close_input()
 f.voice.cancel()
 f.stage.release()
 g.queue_free()
 for i in 2:await process_frame
 for ext in SUFFIXES:
  if FileAccess.file_exists(slot+ext):DirAccess.open("user://").remove(slot+ext)
 print("Solo trade tests: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

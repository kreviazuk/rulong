extends "res://tools/coast_home_layout_test.gd"

const Words=preload("res://scripts/features/home_word_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const FOX=Layout.FOX
const SIDE=[28,5,0]

func locked():
 var probe=Life.new(false)
 probe.choose_start("solo")
 probe.rent()
 var before=probe.s.duplicate(true)
 var items=Layout.read(probe.s)
 check(not Layout.owned(probe.s,FOX) and FOX not in Layout.catalogue(probe.s)[-1],"not for sale")
 for trial in [true,false]:
  check(Layout.apply(probe,items,FOX,SIDE,trial)!="" and FOX not in items,"cannot place locked prize")
 Words.record_result(probe,FOX,Words.LISTEN,true,null)
 check(probe.s==before and probe.valid(before),"no purchase, award or migration")
 var fake=before.duplicate(true)
 fake.extensions[Layout.KEY]={"items":{FOX:SIDE}}
 check(not g.sim.valid(fake),"reject unearned placement")
 fake.extensions.erase(Layout.KEY)
 fake.extensions[Words.KEY]={FOX:3}
 check(not g.sim.valid(fake),"reject unearned lesson")
 fake.extensions.erase(Words.KEY)
 fake.extensions[Layout.UPGRADES]={"appliances":[FOX]}
 check(not g.sim.valid(fake),"prize cannot be an appliance purchase")

func touch_fox():
 await frame()
 var model=h.stage.furniture.pieces[FOX]
 var box=model.global_transform*model.get_aabb()
 var pos=h.stage.screen(g,box.get_center())
 var hit=h.stage.furniture.pick_item(h.stage.cam,pos*Vector2(h.stage.viewport.size)/g.view)
 if not check(Rect2(Vector2.ZERO,g.view).has_point(pos) and g.get_hit(pos)=="" and hit==FOX,"visible prize tap in "+h.mode):return false
 press(pos,true)
 press(pos,false)
 return true

func play():
 locked()
 g.s.pace=false
 if not await enter_home():return false
 if not await actions(["furnish","tab:3"]):return false
 await frame()
 check(not g.hitboxes.any(func(row):return row[1]==H+"piece:"+FOX),"hidden before a win")
 g.activate(H+"piece:"+FOX)
 check(editor.pick=="","no hidden preview")
 if not await actions(["finish","back"]):return false
 if visual:await frame()
 # Start from the same prize record as a trip back from the arcade.
 check(Layout.Prize.award(g.sim) and not Layout.Prize.award(g.sim),"only the first win unlocks the plush")
 var before=g.s.duplicate(true)
 if not await enter_home() or not await actions(["furnish","tab:3","piece:"+FOX,"put","finish"]):return false
 check(editor.trial and FOX in editor.items and before==g.s,"winner can preview without a lease")
 if not await tap(H+"back"):return false
 if visual:await frame()
 g.sign_lease()
 if not await enter_home():return false
 var cash=g.s.cash
 var models=h.stage.furniture
 check(FOX not in editor.items and not editor.trial and editor.pages[-1].count(FOX)==1,"one prize in storage")
 check(models.pieces.size()==35 and Rect2(Vector2.ZERO,models.atlas.size).encloses(models.symbols[FOX]),"thumbnail fits atlas")
 if not await actions(["furnish","tab:3","piece:"+FOX,"listen"]):return false
 var target=editor._pixel(g,h.stage,Vector2(29.5,6.5))
 press(target,true)
 press(target,false)
 if not check(editor.cursor==SIDE and editor.problem=="","preview next to the bed"):return false
 await shot("fox_catalogue")
 if not await actions(["put","finish"]):return false
 check(g.s.cash==cash and editor.items[FOX]==SIDE and g.sim.valid(g.s),"place free by the bed")
 var model=models.pieces[FOX]
 var bounds=model.global_transform*model.get_aabb()
 var footprint=Layout.world(Layout.rect(FOX,SIDE)).grow(.01)
 check(footprint.encloses(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z)) and absf(bounds.position.y)<.06,"model fits its floor space")
 if not await touch_fox():return false
 for i in 200:
  g._process(.055)
  if h.paths[0].is_empty():break
 if not check(h.nearby()==FOX and h.walking_to==FOX,"walk up to the prize"):return false
 Daily.state(g.sim).needs.fun=35
 var start=g.s.time
 if not await tap(H+"use"):return false
 check(g.s.time==start+5 and Daily.value(g.s,"fun")>35 and h.pulse_id==FOX,"hug the plush")
 h.stage.zoom=3.45
 h.stage.orbit=-.45
 await shot("fox_home")
 if not await tap(H+"words"):return false
 var f=h.words
 if not await touch_fox():return false
 check(f.current==FOX and f.total==35 and f.word()=="Maple fox plush","learn by tapping")
 if not await actions(["word:sound","word:example","word:meaning"]):return false
 check(f.translated and f.word() in f.LINES[FOX][0] and f.LINES[FOX][2].length()<=46,"name, example and clue")
 await shot("fox")
 Words.record_result(g.sim,FOX,Words.RIDDLE,false,null)
 if not await actions(["word:back","furnish","tab:3","piece:"+FOX,"store","finish","words"]):return false
 check(FOX not in f.ids and Layout.owned(g.s,FOX) and not model.visible,"stored but still owned")
 if not await tap(H+"word:review"):return false
 if not check(f.questions==[FOX] and f.ids.size()==35,"review stored prize in All"):return false
 if not await tap(H+"word:item:"+FOX):return false
 check(Words.read(g.s)[FOX]==Words.RIDDLE and Words.Learning.has(g.s,"room-word-"+FOX),"review adds one expression")
 if not await actions(["word:back","word:back","furnish","tab:3","piece:"+FOX,"turn"]):return false
 editor.move(h,Vector2i(28,5))
 if not await actions(["put","finish","back"]):return false
 if visual:await frame()
 await unload()
 launch()
 g.s.pace=false
 if not await enter_home():return false
 await frame()
 check(g.sim.source=="primary" and editor.items.get(FOX)==[28,5,1] and g.s.cash==cash,"restart keeps rotation and position")
 check(h.stage.furniture.pieces[FOX].visible and Words.read(g.s).get(FOX)==Words.RIDDLE,"restored plush and English progress")
 return check(g.sim.valid(g.s),"valid prize save")

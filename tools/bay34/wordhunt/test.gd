extends "res://tools/bay34/wordhunt/play.gd"

const Rounds=preload("res://scripts/features/bay34/wordhunt/rules/round.gd")
const ABOUT=["Say your name","Spell your name","Print your name","Type your name","Sign your name","address"]
var shots=0
var out_dir=""
var occluded=0
var highest=0

func run():
 visual="--visual" in flags
 if not await setup(true):return
 if visual:
  var size=DisplayServer.window_get_size()
  out_dir="res://docs/screenshots/bay34/wordhunt/%dx%d/"%[size.x,size.y]
  check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))==OK,"local screenshot folder")
 var complete=await suite()
 check(complete==true,"full gate, review, free practice, original cards and rewards")
 if visual:check(shots>=5 and highest>0,"nonempty render statistics and both languages")
 print("Word Hunt captures=",shots," peak draws=",highest," occlusion samples=",occluded)
 await finish("Word Hunt tests")

func suite():
 if not await tour():return false
 if not await practice_rooms():return false
 if not await originals():return false
 return await rapid_returns()

func snap(label):
 if not visual:return
 await frames(4)
 var image=root.get_texture().get_image()
 var name=label+("-zh" if g.language.chinese else "-en")
 var calls=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var tris=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 if host.hunt:highest=maxi(highest,calls)
 var viewport=host.hunt.scene.viewport if host.hunt else coast.stage.viewport
 print("Word Hunt render ",name," q=",coast.quality," ",image.get_size()," viewport=",viewport.size,
   " draws=",calls," primitives=",tris," [nodes, views]=",load_stats())
 check(image.get_size()==DisplayServer.window_get_size() and image.save_jpg(out_dir+name+".jpg",.94)==OK,"render "+name)
 shots+=1

func injected_failure(p):
 var h=host.hunt
 var before=g.s.duplicate(true)
 var progress=[book.studied,book.cleared,book.missed_count,book.progress.missed.keys()]
 var original=FileAccess.get_file_as_bytes(slot)
 g.sim.path=slot+"-missing/save.json"
 tap(p)
 await frames()
 g.sim.path=slot
 check(h.save_failed and h.phase=="find" and not g.sim.saved,"write failure keeps question retryable")
 check(g.s==before and progress==[book.studied,book.cleared,book.missed_count,book.progress.missed.keys()],"roll back award, counters and review order")
 check(h.history.size()==1 and h.earned==0 and FileAccess.get_file_as_bytes(slot)==original,"no half-answer or overwritten slot")

func catalog():
 var rounds=Rounds.new()
 var catalog_by_room=rounds.catalog(book)
 var seen={}
 check(book.words.size()==4866 and book.levels.size()==561 and park.regions.size()==4866,"original catalog and visual index sizes")
 for name in ["cafe","market","home"]:
  var items=catalog_by_room.get(name,[])
  check(items.size()==15,"15 objects in "+name)
  var terms={}
  var groups={}
  for item in items:
   var w=book.words.get(item.id)
   var label={"fries":"French fries","plate":"dish / plate"}.get(item.key,item.key.replace("_"," "))
   check(w!=null and w[0]==item.id and w[2]==label and book.levels[book.owner[item.id]].words.has(w),"catalog identity "+item.key)
   check(not seen.has(item.id) and not terms.has(label),"unique sense "+item.id)
   check(park.regions[item.id][0]==label,"picture index "+item.id)
   seen[item.id]=name
   terms[label]=true
   groups[item.group]=groups.get(item.group,0)+1
  for count in groups.values():check(count>=2,"same-category distractors")
  check(rounds.begin(book,name,true,[book.words[SPELL]]) and rounds.remaining()==5 and rounds.fallback==[book.words[SPELL]],"unmatched review supplements "+name)
  var order=rounds.layout.duplicate()
  check(rounds.begin(book,name,true,[book.words[SPELL]]) and rounds.layout!=order,"new position order "+name)
  for i in 4:rounds.record(true)
  var last=rounds.current()
  var old=rounds.layout.find(last)
  rounds.record(false)
  check(rounds.current()!=last and rounds.remaining()==2,"interleave late mistake "+name)
  rounds.record(true)
  check(rounds.current()==last and rounds.layout.find(last)!=old,"move last object on retry "+name)
  rounds.record(false)
  check(rounds.current().is_empty() and rounds.remaining()==0,"second miss bounded "+name)
 check(seen.size()==45,"45 distinct stable meanings")
 for pair in [["066-005","187-023","market"],["055-019","235-003","home"]]:
  var object=book.words[pair[0]]
  var other=book.words[pair[1]]
  check(object[2]==other[2] and object[3]!=other[3] and seen[object[0]]==pair[2] and not seen.has(other[0]),"same English spelling, different meanings "+object[2])
  rounds.begin(book,pair[2],true,[other,object])
  check(rounds.current().id==object[0] and rounds.fallback==[other],"no spelling-only match "+object[2])

func practice_rooms():
 catalog()
 var prior=g.s.duplicate(true)
 var saved=FileAccess.get_file_as_bytes(slot)
 var setting=coast.quality
 for config in [["market",0],["home",2],["cafe",1]]:
  coast.quality=config[1]
  if not await enter():return false
  var h=host.hunt
  check(h.review and h.matches.values().max()==0,"only abstract mistakes remain")
  if not await press(config[0]):return false
  if config[0]=="market":
   var previous=g.language.chinese
   if not await press("language"):return false
   check(g.language.chinese!=previous,"in-session language switch")
   await snap("menu")
   if not await press("cards"):return false
   check(h.phase=="card" and h.card_words==[book.words[SPELL]] and h.last_spoken=="Spell your name","abstract prompt returns to original card")
   check(h.scene.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"paused while viewing card")
   if not await press("back"):return false
  if not await press("practice"):return false
  if not check(h.phase=="find" and h.practice and h.room==config[0],"start free "+config[0]):return false
  check(h.rounds.remaining()==5 and h.rounds.fallback==[book.words[SPELL]],"five supplements, abstract phrase retained")
  check(not h.hot.has("card") and h.image==null and h.picked.is_empty(),"no revealed picture or selection before answer")
  for i in 15:
   check(valid_pick(i),"visible object "+h.room+" "+h.rounds.layout[i].key)
   check(h.scene.location(i)!="","position hint "+h.room+" "+str(i))
   var point=object_point(i)
   check(not h.hot.values().any(func(box):return box.has_point(point)),"no HUD intercept "+h.room+" "+str(i))
  if config[0]!="cafe":await snap(config[0])
  if config[0]=="market":
   if not await gestures():return false
  inspect_occlusion(h)
  for n in 5:
   if not check(valid_pick(h.target),"practice target "+h.word[2]):return false
   var id=h.word[0]
   mouse(object_point(h.target))
   await frames()
   if not check(h.phase=="hit" and h.earned==0 and h.history.size()==n+1 and h.picked[0]==id,"practice response "+id):return false
   if n==0 and config[0]=="home":await snap("found")
   if not await press("next"):return false
  check(h.phase=="result" and g.s==prior and FileAccess.get_file_as_bytes(slot)==saved,"free practice changes neither life nor slot")
  if not await press("again") or not await press("exit") or not await restored():return false
 coast.quality=setting
 check(occluded>0,"turning can hide a back-row target")
 return check(g.s==prior and park.cards==[book.words[SPELL]],"practice preserves the original list")

func mouse(p):
 var e=InputEventMouseButton.new()
 e.position=p
 e.button_index=MOUSE_BUTTON_LEFT
 e.pressed=true
 root.push_input(e,true)
 e.pressed=false
 root.push_input(e,true)

func gestures():
 var h=host.hunt
 var p=object_point(h.target)
 touch(p,true,1)
 touch(p,false,1,true)
 touch(p,false,1)
 check(h.finger<0 and h.phase=="find" and h.history.is_empty(),"cancelled tap")
 var angle=h.scene.yaw
 touch(p,true,2)
 host.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
 await frames()
 check(h.paused and h.finger<0 and h.scene.viewport.render_target_update_mode==SubViewport.UPDATE_DISABLED,"background freezes view and pointer")
 drag(p+Vector2(110,0),2)
 touch(p,false,2)
 tap(p)
 g.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 host.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
 await frames()
 check(not h.paused and h.history.is_empty() and h.scene.yaw==angle and h.scene.viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED,"foreground discards stale touches")
 key(KEY_RIGHT)
 await frames()
 check(not is_equal_approx(h.scene.yaw,angle),"keyboard orbit")
 key(KEY_0)
 await frames()
 check(is_equal_approx(h.scene.yaw,angle),"keyboard reset")
 var zoom=h.scene.zoom
 var center=h.field.get_center()
 touch(center-Vector2(50,0),true,6)
 touch(center+Vector2(50,0),true,7)
 drag(center+Vector2(150,0),7)
 touch(center-Vector2(50,0),false,6)
 check(h.finger==7,"second finger owns remaining drag")
 touch(center+Vector2(150,0),false,7)
 await frames()
 check(h.scene.zoom>zoom and h.finger<0 and h.phase=="find" and h.history.is_empty(),"pinch zoom cannot answer a word")
 if not await press("reset"):return false
 check(is_equal_approx(h.scene.zoom,zoom),"reset after pinch")
 await orbit(130.)
 check(not is_equal_approx(h.scene.yaw,angle),"diagonal view by dragging")
 await snap("angle")
 await orbit(-85.)
 if not await press("zoom_in") or not await press("zoom_in"):return false
 var close=h.scene.zoom
 check(close>zoom,"zoom for small props")
 await snap("zoom")
 if not await press("zoom_out"):return false
 check(h.scene.zoom<close,"zoom out one step")
 if not await press("reset"):return false
 check(is_equal_approx(h.scene.zoom,zoom) and is_equal_approx(h.scene.yaw,angle),"back to full size and front view")
 var text=h.word[2]
 if not await press("hint"):return false
 check(h.hint and h.word[2]==text and not h.location.is_empty() and h.last_spoken.contains(h.location),"location sentence keeps English target")
 await snap("hint")
 if not await press("language"):return false
 return check(h.word[2]==text and h.phase=="find" and h.history.is_empty(),"no answer on language switch")

func inspect_occlusion(h):
 # Probe projected centres in extreme views as well as the real drag above.
 # The test counts only centres still inside the viewport.
 var size=Vector2(h.scene.viewport.size)
 for dx in [-350,-275,-210,-135,0,135,210,275,350]:
  h.scene.reset_view()
  h.scene.orbit(Vector2(dx,-190))
  var reachable=0
  for i in 15:
   var p=h.scene.point(i)
   if not Rect2(Vector2.ZERO,size).has_point(p):continue
   var in_front=h.scene.pick(p)
   if in_front>=0 and in_front!=i:occluded+=1
   if in_front==i:
    var center=h.field.position+p*h.field.size/size
    if not h.hot.values().any(func(box):return box.has_point(center)):reachable+=1
  if abs(dx)==350:
   print("Word Hunt low angle ",h.room," dx=",dx," reachable=",reachable)
   check(reachable>0,"room remains playable at low angle "+h.room+" "+str(dx))
 h.scene.reset_view()
 for i in 15:check(valid_pick(i),"visibility restored after orbit "+str(i))

func originals():
 var prior=g.s.duplicate(true)
 if not await route("back") or not await route(P+"zone:0") or not await route(P+"level:5"):return false
 if not check(park.mode=="preview" and park.level==5 and park.cards.size()==6,"About Me level 6"):return false
 var regions=park.regions
 var originals_loaded=park.pictures.size()
 var entries={}
 for i in 6:
  var id="004-%03d"%(21+i)
  var part=regions.get(id)
  check(park.cards[i][0]==id and park.cards[i][2]==ABOUT[i],"About Me ID "+id)
  check(part is Array and part.size()>=7 and part[0]==ABOUT[i] and int(part[2])==4 and not entries.has(str(part.slice(2,7))),"six unique picture references "+id)
  entries[str(part.slice(2,7))]=true
  if not await route(P+"speak:"+str(i)):return false
  check(park.spoken==i,"original listen "+id)
 print("Word Hunt About Me pictures=",originals_loaded,"/6; unique index entries=",entries.size())
 if originals_loaded==6:
  if not await route(P+"picture:1") or not await route(P+"before"):return false
  check(park.mode=="picture" and park.spoken==0,"original enlarged picture and previous")
  if not await route(P+"after") or not await route("back"):return false
  check(park.mode=="preview" and park.spoken==1,"original next and return")
 else:
  check("--with-pictures" not in flags,"optional original picture set")
 # Explicitly remove only the temporary UI's image index to test fallback on
 # machines where the private scans do exist. Never capture or copy scans.
 park.regions={}
 park.preview(g,5)
 await frames()
 if not await enter() or not await press("cards"):return false
 var h=host.hunt
 check(h.phase=="card" and h.card_words==park.cards and h.image==null and not h.review,"missing index retains six original study cards")
 for i in 6:
  check(h.card_index==i and h.last_spoken==ABOUT[i] and h.image==null,"text fallback and listening "+ABOUT[i])
  if not await press("more"):return false
 check(h.card_index==0,"original cards wrap")
 if not await press("back") or not await press("exit") or not await restored():return false
 check(park.level==5 and not park.review and park.pictures.is_empty() and g.s==prior,"original level and state after missing-image fallback")
 park.regions=regions
 if not await route("back") or not await route(P+"level:2"):return false
 # Public supplemental art exercises the same viewer without copying a scan.
 var image=park.pictures.get(0)
 if not check(park.cards[0][0]=="003-007" and park.cards[0][2]=="Good morning" and image is AtlasTexture and image.region.has_area(),"level 3 real supplemental picture"):return false
 if not await route(P+"picture:0"):return false
 check(park.mode=="picture" and park.spoken==0,"original image zoom")
 if not await route("back") or not await enter() or not await press("cards"):return false
 h=host.hunt
 check(h.card_words[h.card_index][0]=="003-007" and h.image is AtlasTexture and h.image.atlas==image.atlas and h.image.region==image.region and h.portrait==null,"same atlas and region in Word Hunt")
 if not await press("back") or not await press("exit") or not await restored():return false
 check(park.level==2 and park.pictures.has(0) and g.s==prior,"original image remains usable")
 if not await route("back") or not await route("back"):return false
 var level=book.levels[book.owner[TEA]]
 var area=book.areas[level.zone]
 if not await route(P+"zone:"+str(level.zone)):return false
 var page=(level.number-area.start)/park.PER_PAGE
 for i in abs(page-park.sheet):
  if not await route(P+("more" if page>park.sheet else "prev")):return false
 if not await route(P+"level:"+str(level.number)) or not await route(P+"start"):return false
 for w in level.words:
  if not check(park.mode=="quiz" and park.pictures.is_empty() and park.options.size()==4,"original quiz hides cards"):return false
  var cmd=P+"pick%d:%d"%[park.serial,park.right]
  if not await route(cmd):return false
  g.activate(cmd)
  if not await route(P+"next:"+str(park.serial)):return false
 check(park.mode=="result" and park.earned==0 and g.s==prior,"complete original level pays nothing twice")
 if not await route(P+"home") or not await route(P+"review"):return false
 return check(park.cards==[book.words[SPELL]],"mistake list remains usable after quiz")

func rapid_returns():
 var prior=g.s.duplicate(true)
 for i in 3:
  if not await enter() or not await press("practice"):return false
  var p=object_point(host.hunt.target)
  touch(p,true)
  key(KEY_ESCAPE)
  touch(p,false)
  await frames()
  if not await restored():return false
  check(g.s==prior,"rapid exit ignores pending tap "+str(i))
 if not await route(P+"exit") or not await route(GATE):return false
 check(park.mode=="home" and book.missed_count==1 and g.s==prior,"reopen original gate and old history")
 if not await route(P+"exit"):return false
 return check(g.page==coast.PAGE and coast.mode=="walk" and position()==pose and g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"street, camera, original save JSON")

extends "res://tools/store_door_test.gd"

# Exercise the actual coast and touch controls, without opening a player's save.
const P="screen/word_park/"
const PICTURE_OUT="res://output/word_park_checks/"
var park

func capture_card(label):
 if not visual:return true
 await frame()
 var image=root.get_texture().get_image()
 var path=PICTURE_OUT+label+("_zh" if g.language.chinese else "_en")+".png"
 return check(image!=null and image.save_png(path)==OK,"capture "+path)

# Level 6 uses six separate illustrations from page 4. Test it before
# the optional full catalog pass so missing packaged images fail early.
func about_me():
 var cash=g.s.cash
 if not (await tap(P+"zone:0")) or not (await tap(P+"level:5")):return false
 if not check(park.mode=="preview" and park.level==5 and park.cards.size()==6 and park.pictures.size()==6 and park.grid,"About Me illustrated preview"):return false
 for i in 6:
  var texture=park.pictures.get(i)
  var id="004-%03d"%(21+i)
  if not check(park.cards[i][0]==id and texture is Texture2D and texture.get_width()>0 and texture.get_height()>0,"About Me picture "+id):return false
 if not (await capture_card("level_06_preview")):return false
 if not (await tap(P+"picture:1")):return false
 if not check(park.mode=="picture" and park.spoken==1 and park.cards[park.spoken][2]=="Spell your name","open Spell your name"):return false
 if not (await capture_card("level_06_spell")):return false
 if not (await tap(P+"before")) or not check(park.spoken==0 and park.cards[0][2]=="Say your name","previous card"):return false
 if not (await tap(P+"after")) or not check(park.spoken==1,"return to Spell your name"):return false
 if not (await tap("back")):return false
 return check(park.mode=="preview" and park.level==5 and park.spoken==1 and park.pictures.size()==6 and g.s.cash==cash,"close picture and retain all six free cards")

func pictures():
 var cash=g.s.cash
 # Validate the complete index and built-in illustrations even without local scans.
 var original=park.regions
 if not check(original.size()==park.book.words.size(),"one visual per dictionary entry"):return false
 for key in park.book.words:
  var entry=original.get(key)
  if not check(entry is Array and entry.size()>=3 and entry[0]==park.book.words[key][2],"visual index "+key):return false
  if entry[1] in ["art","number","symbol"]:
   var visual=park.visual(entry)
   if entry[1]=="art":
    if not check(visual is AtlasTexture and visual.region.has_area() and Rect2(Vector2.ZERO,visual.atlas.get_size()).encloses(visual.region),"art "+key):return false
   elif not check(visual is String and not visual.is_empty(),"glyph "+key):return false
  elif not check(entry.size()>=7 and entry[2]>=2 and entry[2]<=247,"source "+key):return false
 # If a player has no local scanned images, cards must still be usable.
 park.regions={}
 park.preview(g,0)
 g.activate(P+"picture:0")
 if not check(park.mode=="preview" and park.pictures.is_empty() and not park.grid,"no pictures installed"):return false
 park.regions=original
 park.preview(g,0)
 if park.pictures.is_empty():return check(not OS.get_cmdline_user_args().has("--with-pictures"),"optional image set")
 if not check(park.grid and park.pictures.size()==10,"first illustrated lesson"):return false
 if not (await tap(P+"picture:5")):return false
 if not check(park.mode=="picture" and park.cards[park.spoken][2]=="hug","enlarge the selected image"):return false
 if not (await tap(P+"listen")) or not (await tap(P+"before")):return false
 if not check(park.spoken==4,"previous image"):return false
 if not (await tap(P+"after")) or not (await tap("back")):return false
 if not check(park.mode=="preview" and park.spoken==5,"return to study"):return false
 park.regions=original.duplicate()
 for key in ["003-007","003-008","003-012"]:park.regions.erase(key)
 park.preview(g,2)
 g.activate(P+"picture:0")
 if not check(park.mode=="preview" and not park.grid,"unillustrated card in mixed level"):return false
 if not (await tap(P+"picture:2")) or not (await tap(P+"before")):return false
 if not check(park.spoken==4 and g.s.cash==cash,"skip gaps, wrap and study for free"):return false
 if not (await tap("back")):return false
 park.regions=original
 if OS.get_cmdline_user_args().has("--with-pictures"):
  var seen={}
  for level in park.book.levels:
   park.preview(g,level.number)
   await frame()
   for i in park.cards.size():
    var key=park.cards[i][0]
    var item=park.pictures.get(i)
    var ok=item is String and not item.is_empty()
    if item is Texture2D:ok=item.get_width()>0 and item.get_height()>0
    if not check(ok,"picture "+key):return false
    for action in ["picture:","speak:"]:
     var id=P+action+str(i)
     var hit=g.hitboxes.filter(func(b):return b[1]==id)
     if not check(hit.size()==1 and g.get_hit(hit[0][0].get_center())==id and Rect2(Vector2.ZERO,g.view).encloses(hit[0][0]),"tap "+id+" "+key):return false
    seen[key]=true
  if not check(seen.size()==original.size(),"no orphan mappings"):return false
 park.preview(g,0)
 return true

func pick(correct):
 var pos=park.right if correct else (park.right+1)%4
 var cmd=P+"pick%d:%d"%[park.serial,pos]
 var next=P+"next:"+str(park.serial)
 if not (await tap(cmd)):return false
 if not check(park.picked==pos,"accepted answer"):return false
 var paid=g.s.cash
 g.activate(cmd)
 if not check(g.s.cash==paid,"ignored double tap"):return false
 if not (await tap(next)):return false
 g.activate(cmd)
 g.activate(next)
 return check(g.s.cash==paid and (park.mode=="result" or park.picked==-1),"stale buttons are inert")

func round_trip():
 var coast=g.venues.coast
 if not (await walk_to_door(coast.guide.WORD_PARK,"word_park")):return false
 var point=coast.point
 var cash=g.s.cash
 if not check(g.page==park.PAGE and park.mode=="home","physical entrance"):return false
 if "--zh" in OS.get_cmdline_user_args():
  if not check(g.language.chinese and g.language.clue(park.book.words["002-001"])=="你好","localized clue"):return false
  if not check(park.book.words["002-001"][2]=="Hello","English target remains intact"):return false
 if "--with-pictures" in OS.get_cmdline_user_args():
  if not (await about_me()):return false
  if not (await tap("back")) or not (await tap("back")):return false
 for zone in 13:
  if not (await tap(P+"zone:"+str(zone))):return false
  if not check(park.zone==zone and park.sheet==0,"first page of zone"):return false
  if not (await tap(P+"more")) or not (await tap(P+"prev")):return false
  if not (await tap("back")):return false
 if not (await tap(P+"resume")) or not (await tap(P+"speak:0")):return false
 if not check(park.spoken==0 and park.cards.size()==10 and g.s.cash==cash,"free study"):return false
 if not (await pictures()):return false
 if not (await tap(P+"start")) or not (await tap(P+"listen")):return false
 if not check(park.pictures.is_empty(),"no illustration or answer text on quiz"):return false
 var wrong=park.queue[0]
 if not (await pick(false)):return false
 if not check(park.queue.back()==wrong and park.queue.size()==10 and g.s.cash==cash,"wrong answer revisits"):return false
 if not (await pick(true)):return false
 if not check(g.s.cash==cash+1 and park.book.studied==1 and park.book.progress.missed.size()==1,"first word reward"):return false
 for n in 4:g.back()
 if not check(coast.active and coast.point==point and g.page==coast.PAGE and coast.mode=="walk","return to same spot"):return false
 if not (await tap(H+"word_park")) or not (await tap(P+"resume")) or not (await tap(P+"start")):return false
 if not check(park.queue.size()==9 and park.queue.has(wrong),"resume only unfinished words"):return false
 for i in 3:g.back()
 if not (await tap(P+"review")):return false
 if not park.pictures.is_empty():
  if not (await tap(P+"picture:0")) or not (await tap("back")):return false
  if not check(park.review and park.cards==[wrong] and g.s.cash==cash+1,"single picture in mistake review"):return false
 if not (await tap(P+"start")):return false
 if not check(park.queue==[wrong] and park.review,"review only mistakes"):return false
 if not (await pick(true)):return false
 if not check(park.mode=="result" and g.s.cash==cash+2 and park.book.progress.missed.is_empty(),"clear mistake"):return false
 if not (await tap(P+"home")) or not (await tap(P+"resume")) or not (await tap(P+"start")):return false
 if not check(park.round_size==8,"resume after review"):return false
 for i in 8:
  if not (await pick(true)):return false
 if not check(park.mode=="result" and park.earned==13 and g.s.cash==cash+15 and g.s.pay==15,"first clear bonus"):return false
 if not (await tap(P+"again")) or not (await tap(P+"start")):return false
 for i in 10:
  if not (await pick(true)):return false
 if not check(park.mode=="result" and park.earned==0 and g.s.cash==cash+15,"replay pays nothing"):return false
 if not (await tap(P+"next")) or not check(park.level==1,"next level"):return false
 for i in 2:g.back()
 if not (await tap(P+"zone:12")) or not (await tap(P+"more")):return false
 if not (await tap(P+"level:"+str(park.book.levels.size()-1))):return false
 if not (await tap(P+"start")):return false
 if not check(park.queue[0][1]==250,"last lesson loaded"):return false
 if not (await tap(P+"exit")):return false
 g.activate(P+"start")
 return check(g.page==coast.PAGE and coast.point==point and g.sim.valid(g.s) and not g.sim.local,"return and validate")

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 if "--zh" in flags:g.toggle_language()
 park=g.venues.word_park
 visual="--visual" in flags
 if visual:check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PICTURE_OUT))==OK,"create picture output")
 if visual and "--with-pictures" not in flags:
  park.open(g)
  check(await about_me(),"level 6 picture smoke")
 else:
  check(await round_trip(),"walk, study, play and leave")
 await unload()
 print("Word Park tests: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

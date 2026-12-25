extends "res://tools/coast_home_layout_test.gd"

const Words=preload("res://scripts/features/home_word_book.gd")
const Phrase=Words.Lines.LINES
const W="screen/coast/word:"
const HERE="res://output/home_words/"
var f

func capture(label):
 if not visual:return
 for n in 3:await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(HERE+label+".png")==OK,"capture "+label)

func content():
 var keys=Words.pool({},true)
 check(keys.size()==34 and Layout.FOX not in keys and Phrase.size()==keys.size()+1,"base catalogue plus arcade prize")
 var clues={}
 for id in keys:
  var row=Phrase[id]
  check(row.size()==3 and row[0].length()<=46 and row[1]!="" and row[2].length()<=46,"short lines "+id)
  var name=Layout.english(id).to_lower()
  check(name in row[0].to_lower() and name not in row[2].to_lower() and not clues.has(row[2]),"example and distinct clue "+id)
  clues[row[2]]=id
  check(Words.valid({"extensions":{"life_path":g.s.extensions.life_path,Words.KEY:{id:7.}}}),"valid id "+id)
 check(Words.pool({},false)==[] and Words.pool({"bed":[1,1,0]},false)==["bed"],"room scope")
 var data=g.s.duplicate(true)
 check(g.sim.valid(data) and not data.extensions.has(Words.KEY),"old solo without word book")
 for bad in [null,[],{"fake":2},{"pot":1.5},{"pot":8},{"pot":0},{"bed":"4"},{34:1}]:
  data.extensions[Words.KEY]=bad
  check(not g.sim.valid(data),"invalid record "+str(bad))
 var family=Life.new(false)
 family.choose_start("family")
 Words.record_result(family,"bed",1,true,null)
 check(not family.s.extensions.has(Words.KEY),"family mode left alone")
 family.s.extensions[Words.KEY]={"bed":2}
 check(not family.valid(family.s),"family cannot own solo record")
 var probe=Life.new(false)
 probe.choose_start("solo")
 probe.rent()
 var n=Words.Learning.count_all(probe.s)
 for id in keys:
  Words.record_result(probe,id,1,true,null)
  Words.record_result(probe,id,2,true,null)
  check(Words.read(probe.s)[id]==3,"both skills "+id)
 check(Words.Learning.count_all(probe.s)==n+34 and probe.valid(JSON.parse_string(JSON.stringify(probe.s))),"34 unique English memories")
 Words.record_result(probe,"pan",1,false,null)
 check(Words.deck(keys,Words.read(probe.s),2)[0]=="pan","missed item before familiar ones")
 check(Words.deck(keys,Words.read(probe.s),2,true)==["pan"],"review only")
 Words.record_result(probe,"pan",2,true,null)
 check(Words.read(probe.s).pan==3 and Words.Learning.count_all(probe.s)==n+34,"retry clears flag, keeps skills, no double credit")

func touch_object(id):
 await frame()
 var obj=h.stage.furniture.pieces[id]
 var box=obj.global_transform*obj.get_aabb()
 for fraction in [Vector3(.5,.5,.5),Vector3(.4,.3,.6),Vector3(.6,.3,.4),Vector3(.5,.1,.5)]:
  var point=h.stage.screen(g,box.position+box.size*fraction)
  if f.pick(g,h,point)!=id or g.get_hit(point)!="":continue
  press(point,true)
  press(point,false)
  return true
 return check(false,"no direct tap on "+id)

# Check the fallback picture row independently of the on-object pins.
func picture(id):
 await frame()
 for pair in g.hitboxes:
  var box=pair[0]
  if pair[1]!=W+"item:"+id or box.size.x<90:continue
  var p=box.get_center()
  if not check(g.get_hit(p)==pair[1] and Rect2(Vector2.ZERO,g.view).encloses(box),"thumbnail "+id):return false
  press(p,true)
  press(p,false)
  return true
 return check(false,"picture unavailable "+id)

func practice():
 g.s.pace=false
 if not await enter_home():return false
 var before=g.s.duplicate(true)
 if not await tap(H+"words"):return false
 f=h.words
 check(f.practice is Dictionary and f.ids.size()==editor.items.size(),"showroom practice")
 if not await tap(W+"guess") or not await picture(f.current):return false
 check(f.mode=="answer" and f.practice.has(f.current) and g.s==before,"temporary credit only")
 g.back()
 if not check(f.mode=="browse" and h.mode=="words","close quiz only"):return false
 g.back()
 if not check(h.mode=="roam" and not h.stage.editing and g.s==before,"exit trial"):return false
 if not await tap(H+"back"):return false
 if visual:await frame()
 g.sign_lease()
 if not await enter_home():return false
 # Store one item and rotate another before starting a lesson.
 if not await actions(["furnish","piece:kettle","store","piece:pot","turn","put","finish"]):return false
 if not check(not editor.items.has("kettle") and editor.items.pot[2]==1,"custom room"):return false
 await capture("entrance")
 var state=g.s.duplicate(true)
 var home=h.stage.spots[0]
 var old=editor.items.duplicate(true)
 var clock=h.stage.hours
 if not await tap(H+"words"):return false
 f=h.words
 if not check(not f.all_items and "kettle" not in f.ids and f.practice==null and h.stage.editing,"fresh roster"):return false
 for id in ["sofa","bath","pot","bed"]:
  if not await touch_object(id) or not check(f.current==id and not f.translated,"learn by tapping "+id):return false
 if not await touch_object("pan"):return false
 await capture("card")
 if not await actions(["word:sound","word:example","word:meaning"]):return false
 check(f.translated and f.current=="pan" and g.s==state,"opt-in translation, speech does not change game")
 await capture("meaning")
 if not await tap(W+"all"):return false
 check(f.ids.size()==34 and "kettle" in f.ids and not f.translated,"all items")
 if not await actions(["word:next","word:prev","word:room","word:hear"]):return false
 check(f.questions.size()==5 and f.mode=="ask" and f.prompt()==f.word(),"first listening round")
 await capture("listen")
 var target=f.current
 var other=f.options[0] if f.options[0]!=target else f.options[1]
 g.activate(W+"item:kettle")
 check(f.index==0 and f.wrong.is_empty() and g.s==state,"stored answer rejected")
 if not await picture(other) or not await picture(other):return false
 check(f.wrong==[other] and f.misses==[target] and Words.read(g.s).get(target)==4,"repeat wrong answer")
 await capture("retry")
 if not await actions(["word:sound","word:reveal"]):return false
 check(f.revealed and f.misses.size()==1,"show word marks review once")
 if not await picture(target):return false
 if not check(f.mode=="answer" and not Words.Learning.has(g.s,"room-word-"+target),"assisted answer cannot award mastery"):return false
 for step in 4:
  if not await tap(W+"advance"):return false
  var id=f.current
  if not check(f.mode=="ask" and id in old and id in f.options and f.options.size()==3,"available quiz options"):return false
  if not await picture(id):return false
  if not check(f.mode=="answer" and Words.read(g.s)[id]==1,"unaided listening"):return false
  var led=g.s.duplicate(true)
  g.activate(W+"item:"+id)
  check(led==g.s,"no repeated answer")
  if step==0:await capture("answer")
 if not await tap(W+"advance"):return false
 check(f.mode=="score" and f.misses==[target] and g.sim.valid(g.s),"score and valid save")
 await capture("results")
 if not await tap(W+"review"):return false
 if not check(f.questions==[target],"review only mistakes"):return false
 if not await picture(target) or not await tap(W+"advance"):return false
 check(Words.read(g.s)[target]==1 and f.mode=="score" and Words.Learning.has(g.s,"room-word-"+target),"review recovered the sentence")
 if not await actions(["word:explore","word:guess"]):return false
 if not check(f.mode=="ask" and f.prompt()==Phrase[f.current][2],"riddle from content"):return false
 await capture("riddle")
 if not await tap(W+"reveal"):return false
 var missed=f.current
 await tap(W+"back")
 if not await tap(W+"back"):return false
 check(h.mode=="roam" and not h.stage.editing and h.stage.hours==clock and h.stage.spots[0]==home,"restore camera, light and position")
 check(editor.items==old and g.s.time==state.time and g.s.cash==state.cash and g.s.energy==state.energy,"no layout or cost changes")
 if visual:await frame()
 await unload()
 launch()
 g.s.pace=false
 if not await enter_home() or not await tap(H+"words"):return false
 f=h.words
 if not await tap(W+"guess"):return false
 check(g.sim.source=="primary" and f.current==missed and Words.count_for(Words.read(g.s),4)==1,"mistake given priority after reload")
 if not await tap(W+"pin:"+f.current):return false
 check((Words.read(g.s)[missed]&2)!=0 and (Words.read(g.s)[missed]&4)==0,"riddle cleared")
 if not await actions(["word:back","word:guess","word:reveal"]):return false
 var stored=f.current
 if not await actions(["word:back","word:back","furnish"]):return false
 if not await actions(["tab:"+str(Layout.PAGES.find_custom(func(row):return stored in row)),"piece:"+stored,"store","finish","words"]):return false
 check(stored not in editor.items and stored not in f.ids,"stored object is not offered in room")
 if not await tap(W+"review"):return false
 if not check(f.all_items and f.questions==[stored] and f.current==stored,"review from shelf includes stored object"):return false
 if not await picture(stored):return false
 check(Words.count_for(f.record(g),4)==0,"reviewed after moving to storage")
 if not await actions(["word:back","word:room","word:guess"]):return false
 if not await touch_object(f.current):return false
 check(f.mode=="answer","correct direct 3D tap during active question")
 if not await actions(["word:back","word:back"]):return false
 if visual:await frame()
 return g.sim.valid(g.s)

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(HERE))
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 launch()
 content()
 check(await practice(),"room English session")
 await unload()
 clean()
 slots=null
 Life=null
 print("Home words: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

extends "res://tools/word_park_test.gd"

# --headless -s tools/viu_test.gd -- --smoke --coast --zh --pages
# Add --visual without --headless for phone-layout captures.
const Book=preload("res://scripts/features/word_park_book.gd")
const TARGETS={"e":1790,"i":2970}

func shot(name):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 var suffix="_zh" if g.language.chinese else "_en"
 check(im!=null and im.save_png("res://output/viu/"+name+suffix+".png")==OK,"capture "+name)

func validate_book(code,pages):
 var life=Life.new(false)
 life.choose_start("solo")
 var b=Book.new(code)
 if not check(b.load_catalog(),"load "+code):return
 b.sync(life)
 var cash=life.s.cash
 var xp=0
 var archive=ZIPReader.new()
 if pages:
  if not check(archive.open("res://assets/viu_"+code+".zip")==OK,"open book pages"):return
  var end=158 if code=="e" else 245
  check(archive.get_files().size()==end-8,"complete archive")
  for n in range(8,end):
   var im=Image.new()
   check(im.load_jpg_from_buffer(archive.read_file(str(n)+".jpg"))==OK and im.get_width()>=1000 and im.get_height()>1300,"render p. "+str(n))
  archive.close()
 check(b.areas.size()==Book.COURSES[code] and b.words.size()==TARGETS[code],"unit and word count")
 for i in b.areas.size():
  var area=b.areas[i]
  for name in [area.title,b.glosses["unit"+str(i+1)]]:
   var lines=park.ui.unit_lines(g,name)
   check(" ".join(lines)==name and lines.size()<=2,"entire title "+name)
   for line in lines:check(g.FONT.get_string_size(line,0,-1,10).x<=188,"unit width "+line)
  check(area.levels.size()>0 and area.answers.size() in [1,2],"answer reference")
  for piece in area.answers:
   check(piece[0]>=8+2*b.areas.size() and piece[0]<(158 if code=="e" else 245) and piece[1]>=0 and piece[1]<piece[2] and piece[2]<=1004,"key bounds")
  for level in area.levels:
   b.progress.last=level.words[0][0]
   check(b.resume_index()==level.number,"resume "+str(level.number))
   for card in level.words:
    var id=card[Book.ID]
    check(card[Book.SOURCE]==8+i*2 and b.owner[id]==level.number and card[Book.IPA]!="" and b.glosses[id]!="","card "+id)
    var box=card[Book.BOX]
    if not box.is_empty():
     check(box[0]>=0 and box[2]<=768 and box[2]>box[0] and box[3]>box[1] and box[3]<=1004,"location "+id)
    var ipa_width=park.ui.IPA_FONT.get_string_size("/"+card[4]+"/",0,-1,10).x
    var word_width=g.FONT.get_string_size(b.label(card),0,-1,10).x
    var hint_width=g.FONT.get_string_size(b.glosses[id],0,-1,10).x
    check(word_width<=364 and (word_width+ipa_width<=376 or hint_width+ipa_width<=350),"card width "+id)
    var choices=b.choices(card)
    var en={}
    var zh={}
    var clues={}
    for candidate in choices:
     en[candidate[2].to_lower()]=true
     zh[b.glosses[candidate[0]]]=true
     clues[candidate[3]]=true
    check(choices.size()==4 and choices.count(card)==1 and en.size()==4 and zh.size()==4 and clues.size()==4,"options "+id)
    check(b.submit(life,card,false)==0 and b.review_list()==[card],"miss "+id)
    xp+=b.submit(life,card,true)
    check(b.submit(life,card,true)==0 and b.missed_count==0,"replay "+id)
  check(area.done==area.total,"unit complete "+str(i))
 check(xp==TARGETS[code]+5*b.levels.size() and life.s.cash==cash+xp and b.cleared==b.levels.size(),"first rewards "+code)
 var data=JSON.parse_string(JSON.stringify(life.s))
 check(life.valid(data),"saved state "+code)
 life.s.extensions=data.extensions
 b.sync(life)
 check(b.studied==TARGETS[code] and b.cleared==b.levels.size(),"reload totals")
 data.extensions[b.save_key()].known={"bad":false}
 check(not life.valid(data),"malformed progress")
 print(code," units=",b.areas.size()," cards=",b.words.size()," levels=",b.levels.size()," paid=",xp)

func visit(pages):
 if not await walk_to_door(g.venues.coast.guide.WORD_PARK,"word_park"):return false
 var old=park.book.progress.duplicate(true)
 var cash=g.s.cash
 await shot("home")
 for code in ["e","i"]:
  if not await tap(P+"course:"+code):return false
  if not check(park.mode=="units" and park.book.course==code and park.book.studied==0,"switch to "+code):return false
  await shot(code+"_units")
  if not await tap(P+"more") or not await tap(P+"prev"):return false
  if not await tap(P+"zone:0") or not await tap(P+"next_set") or not await tap(P+"prior_set"):return false
  if not await tap(P+"speak:1"):return false
  if not check(park.spoken==1 and park.level==0 and park.pictures.is_empty(),"pronunciation"):return false
  await shot(code+"_cards")
  if pages:
   if not await tap(P+"read"):return false
   var read=park.reader
   if not check(park.mode=="reader" and read.page==8 and read.texture!=null,"lesson"):return false
   await shot(code+"_lesson")
   await frame()
   var before=read.offset
   var touch=InputEventScreenTouch.new()
   touch.pressed=true
   touch.position=g.origin+Vector2(200,230)
   touch.index=3
   g._input(touch)
   var drag=InputEventScreenDrag.new()
   drag.index=3
   drag.position=touch.position-Vector2(0,110)
   g._input(drag)
   touch.pressed=false
   g._input(touch)
   if not check(read.offset.y>before.y and read.pointer==-1,"touch scrolling"):return false
   if not await tap(P+"down") or not await tap(P+"zoom"):return false
   var previous=read.offset
   if not await tap(P+"exercise"):return false
   if not check(read.page==9,"exercise"):return false
   if not await tap(P+"key"):return false
   if not check(read.page==(128 if code=="e" else 208),"key"):return false
   await shot(code+"_key")
   if not await tap(P+"lesson") or not check(previous==read.offset and read.zoom==2,"restore position"):return false
   if not await tap("back") or not check(park.spoken==1 and read.texture==null,"release page"):return false
   var on_exercise=park.book.words.values().filter(func(w):return w[6].size()==5)[0]
   park.preview(g,park.book.owner[on_exercise[0]])
   if not await tap(P+"speak:"+str(park.cards.find(on_exercise))) or not await tap(P+"read"):return false
   if not check(read.tab==1 and read.page==on_exercise[1]+1 and read.marker.has_area(),"locate expression on exercise page"):return false
   if not await tap("back"):return false
   park.preview(g,0)
  if not await tap(P+"start"):return false
  await shot(code+"_quiz")
  if not await pick(false):return false
  var wrong=park.queue.back()
  if not await tap("back") or not await tap("back") or not await tap(P+"review"):return false
  if not check(park.cards==[wrong],"only review selected course"):return false
  if not await tap(P+"start") or not await pick(true):return false
  cash+=1
  if not check(g.s.cash==cash and park.mode=="result","first reward"):return false
  if not await tap(P+"home") or not await tap(P+"resume") or not await tap(P+"start"):return false
  var left=park.queue.size()
  if not check(left==park.cards.size()-1 and not park.queue.has(wrong),"resume unfinished"):return false
  for i in left:
   if not await pick(true):return false
  cash+=left+5
  if not check(g.s.cash==cash and park.book.cleared==1 and park.mode=="result","set bonus"):return false
  if not await tap(P+"next") or not check(park.level==1,"continue in unit"):return false
  if not await tap("back"):return false
  var split=1 if code=="e" else 2
  if pages:
   if not await tap(P+"zone:"+str(split)) or not await tap(P+"read") or not await tap(P+"key"):return false
   for n in 5:
    if not await tap(P+"down"):return false
   if not check(park.reader.part==1,"cross-page answer key"):return false
   if not await tap("back") or not await tap("back"):return false
  var last=park.book.areas.size()-1
  for n in int(last/park.PER_PAGE):
   if not await tap(P+"more"):return false
  if not await tap(P+"zone:"+str(last)):return false
  if not check(park.zone==last and park.cards.front()[1]==8+2*last,"final unit"):return false
  if not await tap("back") or not await tap("back"):return false
  if not check(park.book==park.opd and park.book.progress==old,"OPD unchanged"):return false
  if not await tap(P+"course:"+code) or not await tap(P+"resume"):return false
  if not check(park.level==1 and park.book.studied==left+1,"reload course"):return false
  if not await tap("back") or not await tap("back"):return false
 if not await tap(P+"exit"):return false
 return check(g.sim.valid(g.s) and g.page==g.venues.coast.PAGE,"valid return to street")

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 if "--zh" in args:g.toggle_language()
 park=g.venues.word_park
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://output/viu"))
 var pages="--pages" in args
 if "--ui-only" not in args:
  for code in TARGETS:validate_book(code,pages)
 check(await visit(pages),"book tour")
 await unload()
 print("Vocabulary in Use: ",checks," checks, failures=",failures)
 quit(mini(1,failures))

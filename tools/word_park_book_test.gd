extends SceneTree

# Run with --headless -s tools/word_park_book_test.gd -- --smoke.
# Life(false) keeps all award, replay and recovery checks off the player's disk.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/word_park_book.gd")
const WORDS=4866
const LEVELS=561
const TOTAL=WORDS+5*LEVELS
var checks=0
var errors=0
var book=Book.new()
var sim=Life.new(false)

func check(ok,message):
 checks+=1
 if ok:return
 errors+=1
 if errors<=15:printerr("FAIL Word Park: ",message)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 seed(8703)
 check(not sim.local and sim.choose_start("solo"),"in-memory solo game")
 check(sim.valid(sim.s) and Book.KEY not in sim.s.extensions,"pre-park save remains valid")
 check(book.load_catalog(),"load park catalog")
 if not errors:
  book.sync(sim)
  catalog()
  records()
 if not errors:play_all()
 print("Word Park book: ",checks," checks, failures=",errors,
  ", studied=",book.studied,", cleared=",book.cleared,", earned=$",sim.s.pay)
 quit(mini(errors,1))

func catalog():
 check(book.areas.size()==13 and book.levels.size()==LEVELS,"area and level counts")
 check(book.words.size()==WORDS and book.owner.size()==WORDS,"stable IDs and owners")
 check(book.studied==0 and book.cleared==0 and book.resume_index()==0,"empty progress")
 var seen={}
 var number=0
 for zone in book.areas.size():
  var area=book.areas[zone]
  check(area.start==number and area.title!="" and area.icon!="","area "+str(zone))
  var count=0
  for level in area.levels:
   check(level.zone==zone and level.number==number and level.title!="","ordered level "+str(number))
   check(level.words.size() in range(5,11) and level.done==0,"level size "+str(number))
   for card in level.words:
    var id=card[Book.ID]
    var page=card[Book.SOURCE]
    var en=card[Book.EN]
    var clue=card[Book.CLUE]
    check(book.words[id]==card and book.owner[id]==number,"lookup "+id)
    check(page==int(page) and page>=2 and page<=250 and id.begins_with("%03d-"%page),"source "+id)
    check(not en.strip_edges().is_empty() and not clue.strip_edges().is_empty() and en!=clue,"word and clue text "+id)
    var pair=en+"\n"+clue
    check(not seen.has(pair),"duplicate word and clue card "+id)
    seen[pair]=true
    var choices=book.choices(card)
    var english={}
    var clues={}
    for choice in choices:
     english[choice[Book.EN].to_lower()]=true
     clues[choice[Book.CLUE]]=true
    check(choices.size()==4 and choices.count(card)==1 and english.size()==4 and clues.size()==4,"four unique options either way "+id)
    count+=1
   number+=1
  check(area.total==count and area.done==0,"area total "+area.title)
 check(number==LEVELS and seen.size()==WORDS and sim.s.pay==0,"no rewards for reading cards")

func records():
 for bad in [null,[],true,{"last":1},{"known":[]},{"missed":"x"},{"known":{7:true}},
   {"known":{"002-001":false}},{"missed":{"002-001":1}},{"known":{"002-001":"true"}}]:
  var state=sim.s.duplicate(true)
  state.extensions[Book.KEY]=bad
  check(not Book.valid(bad) and not sim.valid(state),"reject malformed progress "+str(bad))
 # Old IDs must not count towards completion or displace current review cards.
 var other=Life.new(false)
 other.choose_start("solo")
 other.s.extensions[Book.KEY]={"known":{"retired":true},"missed":{"retired":true},"last":"retired"}
 book.sync(other)
 check(not book.studied and not book.cleared and book.review_list().is_empty() and book.missed_count==0 and book.resume_index()==0,"unavailable IDs")
 for i in 12:book.submit(other,book.levels[i].words[0],false)
 check(book.review_list().size()==10 and book.missed_count==12 and book.studied==0 and other.s.pay==0,"review batch cap")
 for word in book.review_list():book.submit(other,word,true)
 check(book.review_list().size()==2 and book.missed_count==2 and other.s.pay==10,"remaining review cards")
 book.sync(sim)
 check(book.review_list().is_empty() and not book.studied,"different saves do not share scores")

func reload_memory():
 var bytes=JSON.stringify({"version":1,"state":sim.s},"",false)
 var state=JSON.parse_string(bytes).state
 var restored=Life.new(false)
 check(restored.valid(state),"full save accepted after JSON round trip")
 for key in restored.s:
  if state.has(key):
   restored.s[key]=int(state[key]) if restored.s[key] is int else state[key]
 sim=restored
 var previous=[book.studied,book.cleared,book.resume_index()]
 book=Book.new()
 check(book.load_catalog(),"reopen catalog")
 book.sync(sim)
 check(sim.is_solo() and previous==[book.studied,book.cleared,book.resume_index()],"reconstruct totals and resume target")

func play_all():
 var cash=sim.s.cash
 var pay=sim.s.pay
 var earned=0
 for i in LEVELS:
  var level=book.levels[i]
  var cards=level.words
  # Leave a different card unanswered in each level, even the very last one.
  var missed=cards[-1] if i==LEVELS-1 else cards[i%cards.size()]
  var id=missed[Book.ID]
  book.progress.last=cards[0][Book.ID]
  check(book.submit(sim,missed,false)==0 and book.submit(sim,missed,false)==0,"no payment for misses "+id)
  for card in cards:
   if card==missed:continue
   check(book.submit(sim,card,true)==1,"first success "+card[Book.ID])
   earned+=1
   check(book.submit(sim,card,true)==0 and sim.s.cash==cash+earned and sim.s.pay==pay+earned,"repeat "+card[Book.ID])
  check(level.done==cards.size()-1 and book.cleared==i and book.resume_index()==i,"unfinished level "+str(i+1))
  if i==LEVELS-1:
   check(book.studied==WORDS-1 and earned==TOTAL-6 and sim.s.cash==cash+earned,"one card short of completion")
   reload_memory()
  check(book.review_list()==[missed],"one review entry "+id)
  check(book.submit(sim,book.review_list()[0],true)==6,"review releases exactly one bonus "+id)
  earned+=6
  check(book.cleared==i+1 and book.review_list().is_empty() and sim.s.cash==cash+earned and sim.s.pay==pay+earned,"level income "+str(i+1))
  check(book.submit(sim,missed,true)==0 and book.submit(sim,missed,false)==0 and book.submit(sim,missed,true)==0,"known word retry "+id)
  check(book.review_list().is_empty() and sim.s.cash==cash+earned and sim.s.pay==pay+earned,"no replay bonus "+id)
  if i<LEVELS-1:check(book.resume_index()==i+1,"next level "+str(i+2))
  if errors:return
 reload_memory()
 check(book.studied==WORDS and book.cleared==LEVELS and book.progress.known.size()==WORDS,"all cards mastered")
 check(book.next_open(LEVELS)==0 and book.resume_index() in range(LEVELS),"safe wrap after final level")
 for area in book.areas:check(area.done==area.total,"area clear "+area.title)
 for level in book.levels:
  for card in level.words:check(book.submit(sim,card,true)==0,"replay after reload "+card[Book.ID])
 check(earned==TOTAL and sim.s.cash==cash+TOTAL and sim.s.pay==pay+TOTAL,"all rewards exactly once")

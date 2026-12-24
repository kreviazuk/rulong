extends SceneTree

const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/playhouse_book.gd")
var book=Book.new()
var checks=0
var errors=0

func check(ok,what):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",what)

func json_copy(value):
 return JSON.parse_string(JSON.stringify(value))

func valid(sim,what):
 check(Book.valid(json_copy(book.read(sim)),sim.s.day),what+" JSON")
 check(sim.valid(sim.s),what+" Life")

# Drive the existing family book, not an imitation of its growth counters.
func daily(sim,index,choice):
 var family=book.family
 if index>0:check(family.wait_for(sim,index),"wait for daily activity")
 var id=family.current(sim,index)
 var destination=family.place(sim,family.ROOMS[index])
 check(family.start(sim,id,destination),"family activity "+id)
 check(family.advance_step(sim,id,destination,"find"),"family found")
 check(family.advance_step(sim,id,destination,"say"),"family answered")
 check(not family.finish(sim,id,destination,choice).is_empty(),"family choice "+choice)
 return id

func opening():
 var sim=Life.new(false)
 var legacy=sim.s.duplicate(true)
 legacy.erase("extensions")
 check(sim.valid(legacy),"load a game without extensions")
 check(Book.shows.keys()==Book.PLAYS and Book.PLAYS.size()==7,"show order")
 var before=sim.s.duplicate(true)
 check(book.next_show(sim)=="meadow" and book.condition(sim,"meadow")=="","opening")
 check(book.stats(sim)=={"tickets":0,"stars":0,"endings":0,"weak":0},"empty ticket album")
 check(book.family_counts(sim)=={"together":0,"solo":0} and book.director(sim)=="together","default family")
 check(book.yesterday(sim).is_empty() and book.records(sim).is_empty() and book.pending(sim).is_empty(),"no history")
 for id in Book.PLAYS.slice(1):
  check(not book.unlock(sim,id) and book.condition(sim,id)!="","locked "+id)
  check(book.begin(sim,id,"cn").is_empty(),"cannot start locked "+id)
 check(not book.unlock(sim,"absent") and book.begin(sim,"absent","audio").is_empty(),"unknown play")
 check(book.begin(sim,"meadow","fr").is_empty(),"unknown language")
 check(sim.s==before,"browsing or denied requests must not write progress")
 var p=book.begin(sim,"meadow","audio")
 check(p.i==0 and p.stars==7 and p.phase=="prop" and p.debut and p.cast=="together","new family")
 check(book.finish(sim,"meadow",p,0,false).is_empty(),"cannot skip props")
 var held=p.duplicate(true)
 check(not book.speak_line("meadow",p,[0,1,2]) and p==held,"cannot skip to speech")
 check(book.begin(sim,"meadow","cn")==held and p.language=="audio","resume without resetting language")
 valid(sim,"start")

func unlocks():
 for branch in Book.CAST:
  var sim=Life.new(false)
  var lane=Book.CAST.find(branch)
  for n in 3:
   daily(sim,n,branch)
   check(book.director(sim)==branch,"active director "+branch)
   check(book.family_counts(sim)[branch]==n+1,"growth "+branch)
   for i in 6:
    var id=Book.PLAYS[i+1]
    check(book.unlock(sim,id)==(i%2==lane and i/2<=n),"branch "+branch+" gate "+id)
   var show=Book.PLAYS[1+lane+n*2]
   var p=book.begin(sim,show,"en")
   check(p.cast==branch and not p.debut,"family opens "+show)
   check(book.next_show(sim)==Book.PLAYS[1+lane],"resume earlier unfinished play")
   valid(sim,"unlock "+show)
  check(book.pending(sim).size()==3 and book.records(sim).is_empty(),"separate unfinished shows")

func week():
 var sim=Life.new(false)
 for i in 3:daily(sim,i,"together")
 var pending=book.begin(sim,"train","cn")
 check(pending.cast=="together" and not pending.debut,"initial casting")
 for n in 6:check(sim.sleep_at(3),"sleep until day seven")
 var story=daily(sim,0,"solo")
 check(book.director(sim)=="together" and sim.s.day==7,"includes day one")
 check(sim.sleep_at(3) and book.director(sim)=="solo","previous week expires")
 check(book.cast_for(sim,"train")=="together" and book.cast_for(sim,"castle")=="solo","pending cast is frozen")
 check(book.unlock(sim,"train") and book.unlock(sim,"castle"),"lifetime unlocks survive week rollover")
 var cast=book.director(sim)
 check(book.family.review(sim,story,true) and book.director(sim)==cast,"practice does not change casting")
 for n in 6:check(sim.sleep_at(3),"sleep through quiet week")
 check(sim.s.day==14 and book.director(sim)=="together","no recent activity uses lifetime choices")
 var id=daily(sim,0,"together")
 check(id==story and book.family_counts(sim)=={"together":4,"solo":1},"revisited family story")
 check(book.director(sim)=="together","latest route wins")
 valid(sim,"two weeks")

# Each bit marks one scene where help was used. Repeated help never removes
# a star in another scene, and placing the same prop twice cannot skip a line.
func perform(sim,id,p,help_mask):
 var expected=Book.ALL
 for i in 3:
  var cue=Book.shows[id].cues[i]
  var note=id+" scene "+str(i)
  check(p.i==i and p.phase=="prop" and p.stars==expected,note+" starts")
  var help=(help_mask&(1<<i))!=0
  if help and i==0:
   check(not book.place(id,p,Book.shows[id].cues[1].item,cue.spot),note+" wrong item")
   check(not book.place(id,p,cue.item,(int(cue.spot)+1)%3),note+" wrong side")
  if help and i==1:
   book.miss(p)
   book.miss(p)
  if help:expected&=~(1<<i)
  check(book.place(id,p,cue.item,cue.spot) and p.phase=="say",note+" placement")
  check(not book.place(id,p,cue.item,cue.spot) and p.phase=="say",note+" double placement")
  if help and i==2:
   for tiles in [[0,2,1],[1,1,2],[0,1],[0,1,2,3]]:
    check(not book.speak_line(id,p,tiles) and p.phase=="say",note+" wrong line")
   book.miss(p)
  check(p.stars==expected,note+" assistance only affects this cue")
  check(book.speak_line(id,p,[0,1,2]) and p.i==i+1,note+" correct line")
  check(not book.speak_line(id,p,[0,1,2]) and p.stars==expected,note+" double line")
  valid(sim,note)
 check(p.phase=="end" and p.i==3,id+" ending unlocked")
 book.miss(p)
 check(p.stars==expected,id+" no ending penalty")

func campaign():
 var sim=Life.new(false)
 sim.reward(16,95)
 var expected_stars=0
 for index in Book.PLAYS.size():
  var id=Book.PLAYS[index]
  var ending=index%2
  var row=Book.shows[id]
  var language=["cn","en","audio"][index%3]
  var previous=sim.s.duplicate(true)
  var old_bond=sim.greet(16)
  check(book.unlock(sim,id) and book.next_show(sim)==id,"ticket path "+id)
  var p=book.begin(sim,id,language)
  check(p.language==language and p.debut and p.started==sim.s.day,id+" start state")
  var help_mask=index+1
  perform(sim,id,p,help_mask)
  for bad in [-1,2]:
   check(book.finish(sim,id,p,bad,false).is_empty(),id+" invalid ending")
  check(book.finish(sim,id,p,ending,true).is_empty(),id+" cannot pass premiere as replay")
  check(book.records(sim).size()==index and sim.s.time==previous.time and sim.s.xp==previous.xp,id+" no early award")
  var reward=book.finish(sim,id,p,ending,false)
  check(reward.first and reward.ending==ending and reward.new_ending and reward.stars==7-help_mask,id+" first ending")
  check(reward.xp==18 and reward.bond==mini(3,100-old_bond) and sim.greet(16)==old_bond+reward.bond,id+" reward cap")
  check(sim.s.xp==previous.xp+18 and sim.s.time==previous.time+20 and sim.s.energy==previous.energy and sim.s.cash==previous.cash,id+" cost")
  check(sim.s.today.back().contains(row.name) and p.phase=="done" and not book.pending(sim).has(id),id+" diary")
  var rec=book.record(sim,id)
  check(rec.ending==ending and rec.seen==1<<ending and rec.visits==1 and rec.debut,id+" original ticket")
  var gained=3-book.star_count(help_mask)
  expected_stars+=gained
  check(reward.gained==gained and book.stats(sim)=={"tickets":index+1,"stars":expected_stars,"weak":index+1,"endings":index+1},id+" totals")
  var after=sim.s.duplicate(true)
  check(book.finish(sim,id,p,ending,false).is_empty() and book.finish(sim,id,p,1-ending,true).is_empty() and sim.s==after,id+" cannot pay twice")
  valid(sim,id+" completed")
 check(book.yesterday(sim)==[] and sim.sleep_at(3),"curtain")
 check(book.yesterday(sim)==Book.PLAYS and sim.s.diary.back().lines.size()==7,"seven premieres in order")
 daily(sim,0,"solo")
 sim.s.time=1439.
 for index in Book.PLAYS.size():
  var id=Book.PLAYS[index]
  var r=book.record(sim,id)
  check(book.next_show(sim)==id and book.cast_for(sim,id)=="together",id+" replay recommendation")
  for attempt in 2:
   var before=sim.s.duplicate(true)
   var p=book.begin(sim,id,"audio")
   check(p.debut and p.cast==r.cast and p.language=="audio" and p.stars==7,id+" original cast in encore")
   perform(sim,id,p,0 if attempt==0 else 7)
   check(sim.s==before and book.pending(sim).is_empty(),id+" rehearsal stays separate")
   var alt=1-index%2
   check(book.finish(sim,id,p,alt,false).is_empty(),id+" replay cannot request premiere award")
   var reward=book.finish(sim,id,p,alt,true)
   check(not reward.first and reward.new_ending==(attempt==0) and reward.bond==0 and reward.xp==0,id+" alternate ending")
   var expected=before.extensions.playhouse.record[id]
   check(reward.gained==3-book.star_count(expected.stars),id+" only missing stars gained")
   expected.stars=7
   expected.visits+=1
   expected.seen=3
   check(sim.s==before and r.day==1 and r.ending==index%2,id+" preserve original and world")
   check(book.finish(sim,id,p,alt,true).is_empty() and sim.s==before,id+" encore double tap")
   valid(sim,id+" encore")
 check(book.stats(sim)=={"tickets":7,"stars":21,"endings":14,"weak":0},"complete collection")
 check(book.next_show(sim)=="meadow" and book.yesterday(sim)==Book.PLAYS,"encores preserve first memories")
 check(sim.sleep_at(3) and book.yesterday(sim).is_empty(),"encores do not trigger another following day")

func deadlines():
 var sim=Life.new(false)
 var id="meadow"
 sim.s.time=1419.25
 var before=sim.s.duplicate(true)
 check(book.begin(sim,id,"cn").is_empty() and sim.s==before,"less than twenty minutes left")
 sim.s.time=1419.
 var p=book.begin(sim,id,"en")
 check(p.id==id and not p.is_empty(),"exactly twenty minutes")
 perform(sim,id,p,0)
 check(book.finish(sim,id,p,0,false).first and sim.s.time==1439.,"last minute finish")
 check(book.unlock(sim,"forest") and book.begin(sim,"forest","cn").is_empty(),"new show waits overnight")
 check(not book.begin(sim,id,"en").is_empty(),"replay is still free at midnight")
 check(sim.sleep_at(3),"new day")
 var late=book.begin(sim,"forest","audio")
 perform(sim,"forest",late,4)
 sim.s.time=1430.
 before=sim.s.duplicate(true)
 check(book.finish(sim,"forest",late,1,false).is_empty() and sim.s==before,"not enough time at curtain")
 check(sim.sleep_at(3) and book.begin(sim,"forest","cn")==late,"resume at curtain")
 var award=book.finish(sim,"forest",late,1,false)
 check(award.stars==3 and book.record(sim,"forest").day==3,"stamp on completion day")
 check(sim.sleep_at(3) and book.yesterday(sim)==["forest"],"memory on day following delayed show")

func concurrent():
 var sim=Life.new(false)
 daily(sim,0,"solo")
 var a=book.begin(sim,"meadow","audio")
 var b=book.begin(sim,"castle","audio")
 check(not a.debut and a.cast=="solo" and not b.debut,"experienced family")
 var before=sim.s.duplicate(true)
 check(not book.place("meadow",b,"socks",0) and sim.s==before,"prop belongs to matching show")
 perform(sim,"meadow",a,0)
 perform(sim,"castle",b,0)
 before=sim.s.duplicate(true)
 check(book.finish(sim,"meadow",b,0,false).is_empty() and sim.s==before,"cannot settle another show")
 check(book.finish(sim,"castle",b,1,false).first and book.next_show(sim)=="meadow","last play finished first")
 check(book.finish(sim,"meadow",a,0,false).first and sim.sleep_at(3),"finish overlapping performances")
 check(book.yesterday(sim)==["castle","meadow"],"memories in completion order")
 var trial=book.begin(sim,"meadow","cn")
 perform(sim,"meadow",trial,2)
 check(book.finish(sim,"castle",trial,0,true).is_empty(),"rehearsal cannot be reassigned")
 check(book.finish(sim,"meadow",trial,1,true).gained==0,"proper replay")
 valid(sim,"concurrent")

func reject(sim,data,note):
 var state=sim.s.duplicate(true)
 state.extensions.playhouse=data
 check(not Book.valid(data,state.day),"reject "+note)
 check(not sim.valid(state),"Life rejects "+note)

func validation():
 var sim=Life.new(false)
 sim.s.day=4
 var p=book.begin(sim,"meadow","cn")
 var d=book.read(sim)
 reject(sim,[],"not dictionary")
 for test in [["order",false],["record",[]],["pending",null],["order",["meadow"]],["pending",{"other":p}]]:
  var bad=d.duplicate(true)
  bad[test[0]]=test[1]
  reject(sim,bad,"structure "+str(test[0]))
 for test in [["id","forest"],["started",0],["started",5],["debut",1],["cast","both"],["phase","done"],["phase","end"],["stars",3],["stars",8],["stars",1.5],["language","es"],["i",-1],["i",.5],["i",3],["i","0"]]:
  var bad=d.duplicate(true)
  bad.pending.meadow[test[0]]=test[1]
  reject(sim,bad,"pending "+str(test))
 var saved=p.duplicate(true)
 perform(sim,"meadow",p,0)
 book.finish(sim,"meadow",p,0,false)
 for test in [["day",0],["day",4.5],["day",5],["debut","true"],["cast","both"],["visits",-1],["visits",0],["visits",true],["ending",2],["ending",-1],["seen",0],["seen",2],["seen",3],["seen",5],["stars",-1],["stars",8],["stars","3"]]:
  var bad=d.duplicate(true)
  bad.record.meadow[test[0]]=test[1]
  reject(sim,bad,"ticket "+str(test))
 var duplicate=d.duplicate(true)
 duplicate.pending.meadow=saved
 reject(sim,duplicate,"both active and recorded")
 sim.sleep_at(3)
 p=book.begin(sim,"forest","cn")
 perform(sim,"forest",p,1)
 book.finish(sim,"forest",p,1,false)
 for order in [["forest","meadow"],["meadow","meadow"],["meadow","missing"],["meadow"]]:
  var bad=d.duplicate(true)
  bad.order=order
  reject(sim,bad,"order "+str(order))
 valid(sim,"source records intact")

func disk_sequence(slot):
 var sim=Life.new(false,slot)
 sim.s.extensions.independent={"points":17}
 var id="meadow"
 var p=book.begin(sim,id,"audio")
 check(book.place(id,p,"socks",0) and book.speak_line(id,p,[0,1,2]),"first cue")
 check(book.place(id,p,"shoes",2),"second placement")
 book.miss(p)
 sim.local=true
 sim.save()
 sim.local=false
 var expected=json_copy(p)
 var active=Life.new(true,slot)
 active.local=false
 check(sim.saved and not active.fallback and book.pending(active).get(id)==expected,"pending persists")
 var q=book.begin(active,id,"cn")
 check(q.phase=="say" and q.language=="audio" and q.stars==5,"retained step, speech and assistance")
 check(not book.speak_line("forest",q,[0,1,2]) and q==expected,"reject crossed speech")
 check(book.speak_line(id,q,[0,1,2]) and book.place(id,q,"teddy",1) and book.speak_line(id,q,[0,1,2]),"complete from disk")
 check(book.finish(active,id,q,0,false).first,"finish stored progress")
 active.local=true
 active.save()
 active.local=false
 var saved=Life.new(true,slot)
 saved.local=false
 check(active.saved and not saved.fallback and book.record(saved,id)==json_copy(book.record(active,id)),"completed ticket persists")
 var backup=FileAccess.get_file_as_string(slot+".bak")
 var corrupt=JSON.parse_string(FileAccess.get_file_as_string(slot))
 corrupt.state.extensions.playhouse.record[id].day+=1
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if file==null:
  check(false,"open scratch primary")
  return
 file.store_string(JSON.stringify(corrupt))
 file.close()
 var recovered=Life.new(true,slot)
 check(recovered.fallback and book.pending(recovered).get(id)==expected and book.records(recovered).is_empty(),"backup restores exact cue")
 if not recovered.fallback:return
 check(recovered.sleep_at(3) and not recovered.fallback and recovered.saved,"save recovered data across midnight")
 check(FileAccess.get_file_as_string(slot+".bak")==backup,"protect good backup")
 recovered.local=false
 var next=Life.new(true,slot)
 next.local=false
 check(not next.fallback and next.s.day==2 and book.pending(next).get(id)==expected,"repaired primary")
 daily(next,0,"solo")
 var restored=book.begin(next,id,"en")
 check(restored.debut and restored.cast=="together" and book.director(next)=="solo","family changed in the meantime")
 check(book.speak_line(id,restored,[0,1,2]) and book.place(id,restored,"teddy",1) and book.speak_line(id,restored,[0,1,2]),"resume before choice")
 var xp=next.s.xp
 var award=book.finish(next,id,restored,1,false)
 check(award.first and award.stars==5 and next.s.xp==xp+18,"recovered award")
 next.local=true
 check(next.sleep_at(3) and next.saved,"save replacement ending")
 next.local=false
 var last=Life.new(true,slot)
 last.local=false
 check(not last.fallback and book.yesterday(last)==[id] and book.record(last,id).ending==1,"new ending after restoration")
 check(book.record(last,id).seen==2 and book.record(last,id).visits==1 and book.record(last,id).debut,"only one premiere")
 check(last.s.extensions.independent.points==17 and last.s.xp==xp+18 and last.s.day==3,"other extensions and rewards preserved")
 valid(last,"restored")

func serialization():
 var slot="user://qa-playhouse-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if FileAccess.file_exists(path):
   check(false,"scratch file collision")
   return
 disk_sequence(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"remove scratch file")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 opening()
 unlocks()
 week()
 campaign()
 deadlines()
 concurrent()
 validation()
 serialization()
 print("Playhouse book tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

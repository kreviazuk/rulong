extends SceneTree

# --headless --audio-driver Dummy -s tools/stars_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/stars_book.gd")
const Patterns=Book.Patterns
const Camp=preload("res://scripts/features/camp_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL stars book ",label)
 return ok

func solo():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func camp(sim,who,site):
 if not check(Camp.plan(sim,who,site)=="","plan trip"):return false
 for step in 4:
  if not check(Camp.advance(sim,step)=="","prepare trip"):return false
 return check(Camp.finish(sim,0)=="" and Camp.today(sim.s).who==who,"complete trip")

func reject(sim,book):
 var copy=sim.s.duplicate(true)
 copy.extensions[Book.KEY]=book
 check(not Book.valid(copy) and not sim.valid(copy) and Book.count(copy)==0 and Book.friends(copy).is_empty(),"reject "+str(book))

func denied(sim,id,label):
 var before=sim.s.duplicate(true)
 check(Book.blocked(sim,id)!="" and Book.finish(sim,id)!="" and sim.s==before,label)

func patterns():
 for table in [Patterns.NAMES,Patterns.PATHS,Patterns.LINKS,Patterns.OTHER]:
  if not check(table.size()==6,"six island charts"):return
 for id in 6:
  var name=Patterns.NAMES[id][0]
  var path=Patterns.PATHS[id]
  var stars=path+Patterns.OTHER[id]
  var colors=Patterns.palette(id)
  if not check(path.size()>=3 and stars.size()==path.size()+3 and colors.size()==stars.size(),name+" path and spare stars"):return
  var boxes=[]
  for i in stars.size():
   var point=stars[i]
   var label="%s %d"%[name,i]
   check(point.x>=75 and point.x<=625 and point.y>=72 and point.y<=350,"star center "+label)
   if not check(Learning.integer(colors[i],0,Patterns.COLORS.size()-1),"color "+label):return
   var box=Rect2(point-Vector2(26,26),Vector2(52,52))
   for j in boxes.size():check(not box.intersects(boxes[j]),"52 px targets overlap "+label+" / "+str(j))
   boxes.append(box)
  for link in Patterns.LINKS[id]:
   check(link.size()==2 and link[0]!=link[1] and link[0] in range(path.size()) and link[1] in range(path.size()),"closing line "+name)
  # Only connected stars are unavailable. Include every spare star and
  # every future point when checking the spoken instruction.
  for step in path.size():
   var text=Patterns.clue(id,step,colors)
   var color=Patterns.COLORS[colors[step]]
   check(text[0].contains(color[0]) and text[1].contains(color[1]),"spoken color "+name)
   var direction=-1
   if step>0:
    direction=Patterns.direction(path[step]-path[step-1])
    var words=Patterns.DIRECTIONS[direction]
    check(text[0].contains(words[0]) and text[1].contains(words[1]),"spoken direction "+name)
   var options=[]
   for i in range(step,stars.size()):
    if colors[i]!=colors[step]:continue
    if step==0 or Patterns.direction(stars[i]-path[step-1])==direction:options.append(i)
   check(options==[step],"%s clue %d has one answer, got %s"%[name,step,str(options)])

func validation():
 var sim=solo()
 var s=sim.s
 var old=s.duplicate(true)
 old.erase("extensions")
 check(sim.valid(old) and Book.valid(old) and Book.count(old)==0 and Book.first(old,0).is_empty(),"legacy without extensions")
 var before=s.duplicate(true)
 check(Book.friends(s).is_empty() and Book.date(s,1,0)==0 and s==before,"no write on read")
 check(Book.wait_for_night(sim)!="" and s==before,"no waiting without a companion")
 denied(sim,0,"no camp")
 var row={"who":2,"id":1,"day":1}
 var family=Life.new(false)
 family.choose_start("family")
 denied(family,0,"old family mode cannot observe")
 reject(family,{"entries":[row]})
 for bad in [3,null,[],{},{"entries":null},{"entries":{}},{"entries":[],"extra":1}]:reject(sim,bad)
 for bad in [null,[],{},row.merged({"extra":false})]:reject(sim,{"entries":[bad]})
 for key in row:
  var missing=row.duplicate()
  missing.erase(key)
  reject(sim,{"entries":[missing]})
  for bad in [null,"1",true,.25,NAN,INF]:
   reject(sim,{"entries":[row.merged({key:bad},true)]})
 for bad in [{"who":0},{"who":16},{"who":21},{"id":-1},{"id":6},{"day":0},{"day":2}]:
  reject(sim,{"entries":[row.merged(bad,true)]})
 s.day=2
 # A second island, another companion or a duplicate pair cannot be part of
 # the same trip. Numeric keys must still match after JSON decoding.
 for patch in [{"day":1.,"who":2.,"id":1.},{"day":2},{"id":3},{"who":1}]:
  reject(sim,{"entries":[row,row.merged(patch,true)]})
 reject(sim,{"entries":[row.merged({"day":2,"id":0},true),row]})
 s.extensions[Book.KEY]={"entries":[row,row.merged({"id":0},true)]}
 check(sim.valid(s) and Book.friends(s)==[row],"same-day original order without a camp photo")
 Book.first(s,1).day=2
 Book.friends(s)[0].id=4
 check(Book.date(s,2,1)==1 and Book.friends(s)==[row],"readers cannot edit the collection")

func clock_rules():
 var sim=solo()
 var s=sim.s
 for t in [0.,1.,359.9,360.,480.25,1169.99,1170.,1439.]:
  s.time=t
  var night=t<360 or t>=1170
  check(Book.night(s)==night and Book.wait_minutes(s)==(0 if night else 1170-int(t)),"clock "+str(t))
 s.time=480.25
 if not check(Camp.plan(sim,1,17)=="","invited"):return
 var before=s.duplicate(true)
 check(Book.wait_for_night(sim)!="" and s==before,"cannot wait with only an invitation")
 for step in 4:Camp.advance(sim,step)
 denied(sim,0,"finish the campfire story first")
 if not check(Camp.finish(sim,0)=="","eat dinner"):return
 denied(sim,0,"daylight")
 before=s.duplicate(true)
 check(Book.wait_minutes(s)==600 and s==before,"preview leaves time alone")
 sim.source="blocked"
 check(Book.wait_for_night(sim)!="" and s==before,"no wait in a blocked slot")
 sim.source="new"
 if not check(Book.wait_for_night(sim)=="" and s.time==1170 and s.day==1,"wait exactly until dusk"):return
 check(s.cash==before.cash and Camp.today(s)==Camp.today(before) and not s.extensions.has(Book.KEY),"no automatic discovery")
 before=s.duplicate(true)
 check(Book.wait_for_night(sim)!="" and s==before,"waiting cannot skip to a later night")
 sim.choosing=true
 denied(sim,0,"choosing slot")
 sim.choosing=false
 for bad in [6,-1,.5,null,true,"0",INF,NAN]:
  check(Book.site(bad)==-1 and Book.date(s,1,bad)==0 and Book.first(s,bad).is_empty(),"invalid pattern")
  denied(sim,bad,"invalid choice")
 for id in [3,4,5]:denied(sim,id,"other island")
 for t in [350.,359.,360.,1169.9,1429.25,1430.,1439.]:
  s.time=t
  denied(sim,1,"not enough darkness "+str(t))
 s.time=349.
 check(Book.finish(sim,2)=="" and s.time==359,"last ten minutes before dawn")
 s.time=1429.
 check(Book.finish(sim,1)=="" and s.time==1439,"last ten minutes before midnight")
 before=s.duplicate(true)
 check(Book.finish(sim,2)=="" and Book.finish(sim,1)=="" and s==before,"free replays before midnight")
 s.time=359.9
 before=s.duplicate(true)
 check(Book.finish(sim,1)=="" and s==before,"free replay before sunrise")
 s.time=600.
 denied(sim,1,"no replay in daylight")
 check(sim.sleep_at(3),"new day")
 s.time=1200.
 denied(sim,1,"yesterday's friend is not at camp")

func collect_all():
 var sim=solo()
 var s=sim.s
 s.cash=0
 var people=[20]
 for who in range(1,20):
  if who!=16:people.append(who)
 var first_friends=[]
 var first_shapes={}
 for who in people:
  first_friends.append({"who":who,"day":s.day,"id":2})
  for order in [[2,0,1],[4,5,3]]:
   var place=17 if order[0]==2 else 18
   s.time=1080.
   if not camp(sim,who,place):return
   var companion=sim.greet(who)
   for id in order:
    var label="%d / %d"%[who,id]
    var known=Learning.count_all(s)
    var fresh=int(not first_shapes.has(id))+int(id==2)
    if not first_shapes.has(id):first_shapes[id]={"who":who,"day":s.day,"id":id}
    var time=s.time
    if not check(Book.site(id)==place and Book.blocked(sim,id)=="" and Book.finish(sim,id)=="","discover "+label):return
    check(s.time==time+10 and s.cash==0 and sim.greet(who)==companion and sim.valid(s),"one charge "+label)
    check(Book.date(s,who,id)==s.day and Book.first(s,id)==first_shapes[id] and Book.count(s)==first_shapes.size(),"first sighting "+label)
    check(Book.friends(s)==first_friends,"chronological friends "+label)
    check(Learning.count_all(s)==known+fresh and Learning.has(s,"stars-shape-%d"%id),"learn each shape once "+label)
    check(Learning.row(s,"stars-tale-%d"%who).slice(0,2)==Book.Patterns.TALES[who],"one story per companion "+label)
    var paid=s.duplicate(true)
    check(Book.finish(sim,id)=="" and s==paid,"double completion "+label)
   check(sim.sleep_at(3),"next trip")
 var data=JSON.parse_string(JSON.stringify(s))
 check(sim.valid(data) and data.extensions[Book.KEY].entries.size()==114 and Book.count(data)==6 and Book.friends(data)==first_friends,"114 pairs survive JSON")
 check(Camp.record(data,17,0).day!=1 and Book.date(data,20,2)==1,"new camp photo preserves the old star chart")
 for id in 6:check(Book.first(data,id)==first_shapes[id],"original pattern companion")
 s.time=1080.
 if not camp(sim,20,17):return
 var unchanged=s.duplicate(true)
 check(Book.finish(sim,2)=="" and s==unchanged and Book.date(s,20,2)==1,"return trip is free")

func failed_write(sim,slot,wait):
 var other=Life.new(false,slot)
 other.s.merge(sim.s.duplicate(true),true)
 other.local=true
 var before=other.s.duplicate(true)
 var error=Book.wait_for_night(other) if wait else Book.finish(other,5)
 check(error!="" and not other.saved and not other.dirty and other.s==before,"save conflict restores time, album and lessons")

func round_trip(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch life") or not camp(sim,8,18):return
 failed_write(sim,slot,true)
 if not check(Book.wait_for_night(sim)=="" and sim.saved,"save dusk"):return
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and sim.s.time==1170 and Book.count(sim.s)==0,"reload before tracing"):return
 failed_write(sim,slot,false)
 if not check(Book.finish(sim,5)=="" and sim.saved,"write chart and tale"):return
 sim=Life.new(true,slot)
 var before=sim.s.duplicate(true)
 check(sim.source=="primary" and Book.finish(sim,5)=="" and sim.s==before and sim.s.time==1180,"replay from disk")
 sim.s.day=97
 if not camp(sim,2,17) or not check(Book.finish(sim,0)=="","second trip"):return
 if not check(Legacy.inherit_home(sim) and sim.saved,"hand over chart"):return
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Camp.today(sim.s).is_empty() and Book.count(sim.s)==2,"archive only the camp photos"):return
 check(Book.date(sim.s,8,5)==1 and Book.friends(sim.s).size()==2 and Learning.has(sim.s,"stars-tale-8"),"inherited stories and chart")
 denied(sim,5,"successor needs a camp of their own")
 if not camp(sim,3,18):return
 denied(sim,5,"one companion per day across succession")
 if not check(sim.sleep_at(3),"first full day for successor") or not camp(sim,8,18):return
 if not check(Book.wait_for_night(sim)=="" and Book.finish(sim,5)=="" and sim.s.time==1170,"heir can replay for free"):return
 sim.save()
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].entries[0].who=16
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 check(sim.fallback and Book.date(sim.s,8,5)==1 and Book.finish(sim,5)=="" and sim.s.time==1170,"recover chart from backup")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 patterns()
 validation()
 clock_rules()
 collect_all()
 var slot="user://qa-stars-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")
 print("Stars book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

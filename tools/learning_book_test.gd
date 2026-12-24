extends SceneTree

const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/learning_book.gd")
var checks=0
var errors=0

func check(ok,message):
 checks+=1
 if ok:return
 errors+=1
 if errors<=15:printerr("FAIL learning ",message)

func rt(value):return JSON.parse_string(JSON.stringify(value))

func legacy():
 var sim=Life.new(false)
 var s=sim.s
 s.day=14
 s.book={"0-0":19,"15-49":2}
 s.bad=["15-49","4-1"]
 s.talk=2
 var before=s.duplicate(true)
 check(sim.valid(rt(s)),"load pre-learning save")
 var pending=Book.due(s)
 pending.sort()
 check(Book.count_all(s)==2 and pending==["b:15-49","b:4-1"],"count old answers once and keep practice mistakes")
 check(Book.report(s)==[0,0,0,0,0,0,0],"do not invent dates for legacy expressions")
 check(Book.read(s).is_empty() and Book.saved(s).is_empty(),"empty extensions")
 for key in ["0-0","15-49"]:
  var p=key.split("-")
  var id="b:"+key
  var line=sim.talks[int(p[0])][int(p[1])]
  check(Book.row(s,id)==[line[3],line[2],line[0],line[1]],"legacy pair "+id)
  check(Book.has(s,id) and not Book.lock_in(sim,id,line[3],line[2]),"no double award "+id)
  check(Book.lookup(sim,line[3].to_upper())==id,"legacy lookup "+id)
  check(not Book.lock_in(sim,"visit-"+key,line[3].to_upper()+"!","重复项"),"reject legacy duplicate "+id)
 check(before==s and not sim.dirty,"old progress untouched by browsing")
 var phrase=sim.talks[3][4]
 check(Book.lock_in(sim,"trip-3",phrase[3],phrase[2]),"map event back into the base book")
 check(Book.count_all(s)==3 and s.book.has("3-4") and Book.bonus(s).is_empty(),"no event copy of a base answer")
 check(Book.report(s)==[0,0,0,0,0,0,1] and sim.valid(rt(s)),"legacy and new dates coexist")
 check(not sim.mastered(3,4) and Book.count_all(s)==3 and Book.report(s)[6]==1,"same answer repeated")
 sim.mastered(15,49,16,true)
 check("b:15-49" not in Book.due(s) and Book.report(s)[6]==1,"review an undated original without changing earnings")
 sim.mistake(3,4)
 sim.mastered(3,4,4,false)
 check(Book.due(s).count("b:3-4")==1,"prompted answer becomes due")
 sim.mastered(3,4,4,true)
 check("b:3-4" not in Book.due(s) and Book.count_all(s)==3,"correct retry clears mistake and reschedules")

func catalog():
 var sim=Life.new(false)
 var s=sim.s
 var before=s.duplicate(true)
 Book.load_data()
 check(Book.AREAS.size()==25 and Book.ZH.size()==25 and Book.CAP==200,"location count")
 check(Book.AREAS.slice(0,15)==Life.KEY and Book.catalog.keys()==Book.AREAS,"place order")
 check(Book.GOALS==[50,100,300,500,1000,3000,5000] and Book.PRIZES.size()==7,"asset milestones")
 check(Book.count_all(s)==0 and not s.extensions.has("learning"),"empty starting state")
 var count=0
 var passed=[]
 for i in Book.AREAS.size():
  var name=Book.AREAS[i]
  check(Book.catalog.has(name) and Book.catalog[name].size()==Book.CAP,"area "+name)
  if errors>0:return
  check(Book.span(s,i)==0,"area starts empty "+name)
  for j in Book.CAP:
   var id=str(count)
   var phrase=Book.row(s,id)
   if count==0:check(s==before,"preview does not mark an answer")
   var content=phrase==Book.catalog[name][j] and phrase.size()==4
   var fresh=Book.lock_in(sim,id,phrase[0],phrase[1])
   count+=1
   check(content and Book.lookup(sim,phrase[0])==id and fresh and Book.known(s).get(id)==s.day and Book.count_all(s)==count and not Book.lock_in(sim,id,phrase[0],phrase[1]),"stable id, grant and dedup "+name+" "+id)
   if errors>0:return
   if count in Book.GOALS:
    passed.append(count)
    check(Book.count_all(s)==count and sim.valid(rt(s)),"milestone survives serialization "+str(count))
  check(Book.span(s,i)==Book.CAP,"complete area "+name)
 check(passed==Book.GOALS and count==5000,"private island reachable without bonus or import")
 check(Book.report(s)==[0,0,0,0,0,0,5000] and s.book.is_empty(),"catalog alone earns 5000")
 for i in sim.talks.size():
  for j in sim.talks[i].size():
   var p=sim.talks[i][j]
   var id="b:%d-%d"%[i,j]
   check(Book.lookup(sim,p[3])==id and Book.lock_in(sim,id,p[3],p[2]),"original phrase accessible "+id)
 check(Book.count_all(s)==5500 and Book.report(s)[6]==5500 and sim.valid(rt(s)),"combined base and expansion")
 var bonus="We saved a seat for you on the ferry."
 check(Book.lock_in(sim,"journey-9-1",bonus,"我们在渡船上给你留了个位子。"),"earn a narrative expression")
 check(not Book.lock_in(sim,"journey-9-2",bonus.to_upper()+"!","再来一次。"),"same sentence in another event")
 check(Book.count_all(s)==5501 and Book.row(s,"journey-9-1")[0]==bonus,"unique extra expression")
 check(Book.import_text(sim,bonus.to_upper()+"|旧句不重复导入。")==0,"bonus excluded from imports")
 var old=s.duplicate(true)
 check(not Book.lock_in(sim,"gift-1",Book.row(s,"4999")[0],"测试") and old==s,"no duplicate numbered expression")
 var phrase=Book.row(s,"0")
 var other=Life.new(false)
 check(Book.lock_in(other,"ruby-4-0",phrase[0],phrase[1]),"recognized before catalog practice")
 check(Book.known(other.s)=={"0":1} and Book.bonus(other.s).is_empty() and Book.span(other.s,0)==1,"recognized by generated ID")

func intervals():
 var sim=Life.new(false)
 var s=sim.s
 var first=Book.row(s,"3")
 Book.lock_in(sim,"3",first[0],first[1])
 check(Book.WAITS==[1,3,7,14,30],"spaced intervals")
 for level in range(6):
  var step=mini(4,level)
  var due=s.day+Book.WAITS[step]
  Book.review(sim,"3",true)
  check(Book.read(s).reviews["3"]==[due,step] and Book.due(s).is_empty(),"clean schedule "+str(level))
  Book.review(sim,"3",true)
  check(Book.read(s).reviews["3"]==[due,step],"same-day repeat cannot skip "+str(level))
  s.day=due-1
  check(Book.due(s).is_empty(),"not due one day early")
  s.day=due
  check(Book.due(s)==["3"],"available on due date")
 Book.review(sim,"3",false)
 check(Book.read(s).reviews["3"]==[s.day,0] and Book.due(s)==["3"],"miss resets level")
 check(Book.count_all(s)==1 and Book.has(s,"3"),"mistake keeps earned asset credit")
 Book.review(sim,"79",false)
 check(not Book.has(s,"79") and Book.due(s).has("79"),"skip creates no asset")
 sim.mistake(0,1)
 Book.review(sim,"b:0-1",false)
 check(Book.due(s).count("b:0-1")==1 and Book.due(s).size()==3,"merge old mistakes once")
 s.day+=1
 Book.review(sim,"4999",false)
 check(Book.due(s).back()=="4999","earliest due date first")
 check(Book.count_all(s)==1 and sim.valid(rt(s)),"review and old mistakes serialize")
 Book.pin(sim,"79")
 Book.pin(sim,"b:15-49")
 check(Book.saved(s)==["79","b:15-49"] and Book.count_all(s)==1,"pin does not grant credit")
 Book.pin(sim,"79")
 check(Book.saved(s)==["b:15-49"] and sim.valid(rt(s)),"unpin exactly one")

func report():
 var sim=Life.new(false)
 var s=sim.s
 for day in range(1,10):
  s.day=day
  var id=str(day*100)
  var line=Book.row(s,id)
  check(Book.lock_in(sim,id,line[0],line[1]),"add day "+id)
  if day%2==0:sim.mastered(0,day)
  if day==7:Book.lock_in(sim,"ruby-7-0","Let's compare our two drawings.","咱们比比这两张画。")
  if day==8:
   check(Book.report(s)==[2,1,2,1,2,2,2],"day 8 excludes first day")
 check(Book.report(s)==[1,2,1,2,2,2,1],"rolling week spans calendar boundary")
 sim.mastered(0,8)
 Book.review(sim,"100",true)
 check(Book.report(s)==[1,2,1,2,2,2,1] and Book.count_all(s)==14,"reviews never rewrite first completion")
 s.day+=7
 check(Book.report(s)==[0,0,0,0,0,0,0] and Book.count_all(s)==14 and sim.valid(rt(s)),"expired report retains assets")

func imports():
 var sim=Life.new(false)
 var s=sim.s
 var sample="Please put your socks in the little basket."
 var tab="Where did the tiny blue buttons go?"
 var missing="No divider\n |没有英语\nBlank meaning|  \nA|字母\nNot|just|two"
 var large="a".repeat(77)+"|太长\nToo long|"+"长".repeat(36)
 var old=sim.talks[15][3][3]+"|既有句子"
 var generated=Book.row(s,"405")[0]+"|内置句子"
 var valid="  "+sample+"    | 请把袜子放进小篮子。  \r\n"+tab+"\t蓝色的小纽扣去哪儿了？\n"
 var mixed=valid+missing+"\n"+large+"\n"+old+"\n"+generated+"\n"+sample.to_upper()+"!|重复"
 check(Book.import_text(sim,mixed)==2,"pipe, tab, CRLF, duplicates, empty and overlength")
 var d=Book.read(s)
 check(d.custom.size()==2 and d.custom["own-0"]==[sample,"请把袜子放进小篮子。"] and d.custom["own-1"][0]==tab,"stable trimmed imported IDs")
 check(Book.import_text(sim,valid)==0 and Book.count_all(s)==0,"paste twice, no credit on import")
 check(Book.row(s,"own-1")[0]==tab and Book.row(s,"own-0")[1]=="请把袜子放进小篮子。","read imported pair")
 Book.pin(sim,"own-0")
 check(Book.lock_in(sim,"own-0",sample,"请把袜子放进小篮子。"),"reward learned import")
 check(not Book.lock_in(sim,"own-0",sample,"请把袜子放进小篮子。") and Book.count_all(s)==1,"one reward per import")
 check(Book.saved(s)==["own-0"] and Book.report(s)[6]==1 and sim.valid(rt(s)),"saved imported pair")
 var paste=[]
 for i in 215:paste.append("Can we catch bus number %d?|一起去坐公交车好吗？"%i)
 check(Book.import_text(sim,"\n".join(paste))==198,"stop at 200 imports")
 check(Book.import_text(sim,"Read with me.|陪我读书。")==0 and d.custom.size()==200,"hard cap")
 check(d.custom["own-0"][0]==sample and d.custom.has("own-199") and sim.valid(rt(s)),"capacity keeps old work")

func invalid():
 var sim=Life.new(false)
 var good={"known":{"0":1,"4999":3},"bonus":{"journey-9-0":["A quiet voyage.","安静的旅程。",2]},
  "bookdays":{"15-49":3},"reviews":{"4999":[33,4],"b:15-49":[3,0]},
  "custom":{"own-0":["A little down the road.","往前走一点。"]},
  "saved":["0","b:15-49","journey-9-0","own-0"],
  "people":{"cafe":{"day":2,"name":"Jo","like":"cocoa","order":"one cocoa"}}}
 check(Book.valid({},1) and Book.valid(rt(good),3),"valid empty and populated schema")
 var cases=[null,[],"bad",{"known":[]},{"saved":{}},{"bookdays":false},{"bonus":"x"},{"people":[]},{"reviews":[]},{"custom":null}]
 for key in ["-1","01","+25","5000","b:1-2","3.14",42]:
  cases.append({"known":{key:1}})
 for value in [null,false,0,4,2.1,"3",INF,NAN]:
  cases.append({"known":{"0":value}})
 for key in ["0-30","15-50","16-1","0--1","a-b","1-2-3","b:1-2","00-1","+0-0","0-01"]:
  cases.append({"bookdays":{key:1}})
  cases.append({"saved":["b:"+key]})
 for value in [null,"bad",[],["x"],[0,0],[1,-1],[1,5],[34,0],[4.5,0],[1,0.5],["1",2],[1,true]]:
  cases.append({"reviews":{"5":value}})
 for key in ["5000","b:16-0","own-99","bonus-99","-1","1.5"]:
  cases.append({"reviews":{key:[2,0]}})
  cases.append({"saved":[key]})
 for value in [null,["x"],["en","中"],["","中",1],["x","中",4],[0,"中",1],["en",0,1],["x".repeat(161),"中",1],["abc","长".repeat(97),3]]:
  cases.append({"bonus":{"trip-5-0":value}})
 for key in ["0","b:0-1","x".repeat(65),false]:
  cases.append({"bonus":{key:["A line.","一句话。",1]}})
 for value in [null,"x",[],["x"],["bad","bad",1],["","中"],[1,"中"],["ABC",false]]:
  cases.append({"custom":{"own-0":value}})
 cases.append({"custom":{"own-1":["Missing index zero.","序号不连续。"]}})
 var too_many={}
 for i in 201:too_many["own-"+str(i)]=["Entry %d."%i,"超过上限。"]
 cases.append({"custom":too_many})
 for p in [null,[],{},{"day":0},{"day":4},{"day":1,"like":true},{"day":1,"name":123},{"day":2,"order":"x".repeat(81)}]:
  cases.append({"people":{"cafe":p}})
 for n in cases.size():
  check(not Book.valid(cases[n],3),"invalid state "+str(n))
 sim.s.extensions.learning={"known":{"-1":1}}
 check(not sim.valid(sim.s),"Life rejects corrupt learning state")

func storage():
 var slot="user://qa-learning-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   check(false,"reserved test slot")
   return
 var sim=Life.new(true,slot)
 var first=Book.row(sim.s,"4999")
 Book.lock_in(sim,"4999",first[0],first[1])
 Book.review(sim,"4999",true)
 Book.pin(sim,"4999")
 check(sim.saved and not sim.dirty,"save favorite")
 Book.import_text(sim,"Let's spot a comet tonight.|今晚咱们找颗彗星吧。")
 var clean=Life.new(true,slot)
 check(not clean.fallback and Book.count_all(clean.s)==1 and Book.saved(clean.s)==["4999"],"reopen main save")
 check(Book.read(clean.s).custom.has("own-0") and Book.read(clean.s).reviews["4999"][0]==2,"review and imports persisted")
 var broken=clean.s.duplicate(true)
 broken.extensions.learning.known["5000"]=1
 var f=FileAccess.open(slot,FileAccess.WRITE)
 f.store_string(JSON.stringify({"version":1,"state":broken}))
 f.close()
 var rescue=Life.new(true,slot)
 check(rescue.fallback and Book.count_all(rescue.s)==1 and Book.saved(rescue.s)==["4999"] and Book.read(rescue.s).get("custom",{}).is_empty(),"load good backup after corrupt ID")
 rescue.save()
 var final_load=Life.new(true,slot)
 check(not final_load.fallback and Book.count_all(final_load.s)==1,"repair main save from backup")
 for file in files:
  if FileAccess.file_exists(file):check(DirAccess.open("user://").remove(file)==OK,"remove isolated save")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 legacy()
 catalog()
 intervals()
 report()
 imports()
 invalid()
 storage()
 print("Learning book tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))

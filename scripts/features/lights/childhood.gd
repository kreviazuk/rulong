extends "res://scripts/features/lights/childhood_book.gd"

const School=preload("res://scripts/features/lights/school_book.gd")
const Art=preload("res://scripts/features/lights/childhood_art.gd")
const INK="213d4b"
const SEA="216960"
const MINT="bce3d2"
const GOLD="ffcf66"
const PAPER="fff9eb"
const OAT="f1e2c9"
const PEACH="ffc3a2"
const TABS=["Everyday","Birthdays","Letters","Album"]
const ITEMS=["socks","apple","book","milk","teddy","hat","shoes","bag","pencil","ball"]
var children=[]
var selected=0
var hot=[]
var tab=0
var page=0
var active=-1
var sparks=0.
var hint=false
var cards=[]
var finds=[]
var packing=false
var note=0
var stage=preload("res://scripts/features/lights/childhood_stage.gd").new()

func mount(_h,g):
 stage.mount(g)

func release():
 stage.release()

func start(h):
 children=Kids.profiles(h.s)
 if children.is_empty():return
 # Resume in the correct child's book, but do not initialize story data
 # until the player actually finds an object or makes a choice.
 for i in children.size():
  var work=h.data.get(children[i].name,{}).get("work",{})
  if not work.is_empty():
   selected=i
   var id=int(work.keys().back())
   _locate(id)
   return
 _select(h,0)

func _select(h,id):
 packing=false
 selected=id
 active=-1
 var k=children[id]
 var work=profile(h).work
 if not work.is_empty():return _locate(int(work.keys().back()))
 if k.get("away",false):
  tab=2
  page=2
  return
 tab=0
 page=0
 var p=profile(h)
 for i in FIRST:
  if index_of(p,i)<0:
   page=i/3
   break

func _locate(id):
 active=-1
 if id<FIRST:
  tab=0
  page=id/3
 elif id<SCHOOL:
  tab=1
  page=(id-FIRST)/3
 else:
  tab=2
  page=(id-SCHOOL)/3

func tick(_h,dt):
 sparks=maxf(0.,sparks-dt)

func back(_h):
 if packing:
  packing=false
  hot.clear()
  return true
 if active<0:return false
 active=-1
 hot.clear()
 return true

func profile(h):
 var k=children[selected]
 return h.data.get(k.name,fresh(k))

func _work(h):
 return profile(h).work.get(str(active),[0,0])

func _name():
 return English.display(children[selected].name)

func _say(text):
 return text if children.is_empty() else personalize(text,_name())

func _open(h,id):
 var p=profile(h)
 var i=index_of(p,id)
 if i<0:
  var reason=locked(p,children[selected],h.s,id)
  if reason!="":return h.toast(reason)
 active=id
 hint=false
 cards=range(pieces(id).size())
 cards.shuffle()
 if cards==range(cards.size()) and cards.size()>1:cards.reverse()
 if id<FIRST:
  var pool=ITEMS.duplicate()
  pool.erase(row(id).item)
  pool.shuffle()
  finds=[row(id).item,pool[0],pool[1]]
  finds.shuffle()

func _stage(h,step,choice=0):
 var k=children[selected]
 var p=h.data.get_or_add(k.name,fresh(k))
 p.work[str(active)]=[step,choice]
 hint=false
 h.save()

func _finish(h,choice):
 var id=active
 var k=children[selected]
 var p=profile(h)
 var step=_work(h)
 if index_of(p,id)>=0 or step[0]!=limit(id):return
 if birthday(id):choice=int(step[1])
 if not h.sim.Lights.Walk.route(h.s).is_empty():return h.toast("Finish your walk first.")
 if h.s.time+cost(id)>1439:return h.toast("Too late. Your progress is saved for tomorrow.")
 p.log.append([id,int(h.s.day),choice])
 p.work.erase(str(id))
 var bonus=Kids.add_bond(h.s,k.name,3)
 h.sim.advance(cost(id),1)
 Kids.N.Daily.benefit(h.sim,{"social":14,"fun":8})
 h.sim.event(_name()+"  ·  "+_say(title(id)))
 h.save()
 h.toast("Saved to Album   ·   %d min   ·   Bond +%d"%[cost(id),bonus])
 sparks=2.

func _play(h,op,value):
 if active<0:return
 var p=profile(h)
 if index_of(p,active)>=0:return
 var reason=locked(p,children[selected],h.s,active)
 if reason!="":return h.toast(reason)
 var w=_work(h)
 var n=int(w[0])
 var r=row(active)
 match op:
  "find":
   if active>=FIRST or n!=0:return
   if value!=r.item:
    hint=true
    return h.toast("Try again. Look for the "+r.item+".")
   _stage(h,1)
  "word":
   if birthday(active) or (active<FIRST and n==0):return
   var at=n-int(active<FIRST)
   if at>=pieces(active).size():return
   if value!=at:
    hint=true
    return h.toast("Try the highlighted phrase next.")
   _stage(h,n+1)
  "wish":
   if birthday(active) and not n:_stage(h,1,value)
  "light":
   if not birthday(active) or n<1 or n>3:return
   if ORDERS[age_for(active)-4][n-1]!=value:return h.toast("Check the candle color and position.")
   _stage(h,n+1,int(w[1]))
  "finish":_finish(h,value)

func _count(h):
 return [7,9,4,maxi(1,profile(h).log.size())][tab]

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var value=b[2]
  match b[1]:
   "child":_select(h,value)
   "school":
    packing=not packing
    note=0
   "note":note+=value
   "pack":
    var name=children[selected].name
    var why=School.reason(h.sim,name)
    if why!="":h.toast(why)
    elif not School.pack(h.sim,name,value):h.toast("Read the clue and try a different item.")
    else:h.toast("Packed! Ready for the walk.")
   "depart":
    var name=children[selected].name
    var why=School.reason(h.sim,name)
    if why!="":h.toast(why)
    elif h.action.is_valid() and not School.today(h.s,name).is_empty():h.action.call("school",name)
   "tab":
    packing=false
    active=-1
    tab=value
    page=2 if tab==2 and children[selected].get("away",false) else 0
   "page":page=posmod(page+value,_count(h))
   "open":_open(h,value)
   "close":active=-1
   "album":
    page=profile(h).log.size()-1-index_of(profile(h),active)
    tab=3
    active=-1
   "help":hint=true
   _:_play(h,b[1],value)
  # Stale targets must never accept a second finger before the next frame.
  hot.clear()
  return

func _button(h,x,y,w,height,label,op,value,bg=MINT,size=18):
 h.btn(x,y,w,height,label,bg,PAPER if bg==SEA else INK,size)
 hot.append([Rect2(x,y,w,height),op,value])

func _wrap(h,text,y,width=531,size=20,color=INK,x=682):
 var line=""
 var lines=[]
 for word in _say(text).split(" "):
  var next=word if line=="" else line+" "+word
  if h.FONT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
   lines.append(line)
   line=word
  else:line=next
 lines.append(line)
 for i in lines.size():h.text(lines[i],x,y+(i-(lines.size()-1)*.5)*(size+3),size,color,width)

func _family(h):
 var k=children[selected]
 var age=Kids.Years.age(h.s,k.born)
 var mode="post" if tab==2 else "normal"
 var lit=0
 var order=[]
 if active>=0 and index_of(profile(h),active)<0:
  var n=int(_work(h)[0])
  if birthday(active):
   mode="cake"
   lit=maxi(0,n-1)
   order=ORDERS[age_for(active)-4]
  elif active<FIRST and n==0:mode="find"
 var blow=active>=0 and birthday(active) and index_of(profile(h),active)>=0
 if stage.host:
  if blow:
   mode="cake"
   order=ORDERS[age_for(active)-4]
   lit=3
  var items=[]
  if mode=="find":items=finds
  elif mode=="post":items=["mail"]
  elif mode!="cake":items=[row(active).item] if active>=0 and active<FIRST else ["teddy","book"]
  h.box(14,12,361,346,PAPER,19)
  stage.show(h,k.name,age,mode,items,order,lit,row(active).item if hint and mode=="find" else "",blow,sparks)
 else:Art.scene(h,Kids.NAMES.find(k.name) if k.name in Kids.NAMES else Kids.N.CHILDREN.find(k.name)+1,age,mode,lit,order,sparks)
 if mode=="find":
  for i in 3:
   var x=46+i*106
   if stage.host:
    if hint and finds[i]==row(active).item:h.box(x,292,86,6,GOLD,3)
   else:
    h.btn(x,224,86,75,"",GOLD if hint and finds[i]==row(active).item else PAPER)
    Art.item(h,x+43,260,finds[i])
   hot.append([Rect2(x,224,86,75),"find",finds[i]])
 elif mode=="cake" and int(_work(h)[0]) in [1,2,3]:
  for i in 3:hot.append([Rect2(90+i*71,157,68,93),"light",i])
 h.box(34,311,322,36,PAPER,14)
 h.text("%s   ·   Age %d   ·   Bond %d"%[_name(),age,Kids.bond(h.s,k.name)],195,329,18,INK,309)
 var w=360./children.size()
 for i in children.size():
  var name=children[i].name
  var data=h.data.get(name,{})
  var label=English.display(name)
  if not data.get("work",{}).is_empty():label+="  *"
  _button(h,17+i*w,374,w-7,57,label,"child",i,SEA if selected==i else PAPER)

func _guide(h):
 if stage.host:stage.show(h,"guest",7,"normal",["book","ball"],[],0,"",false,0.)
 else:Art.scene(h,-1,0,"normal",0,[],0.)
 h.text("Growing Together",196,398,26,INK,351)
 h.text("Stories to share, at your own pace",681,66,25,SEA,540)
 _wrap(h,"You can stay single. Try a community class in Family Tree, or explore the town with a friend.",139)
 h.line(428,200,935,200,OAT,2)
 for i in 3:
  var y=244+i*62
  h.dot(444,y,19,[GOLD,MINT,PEACH][i])
  h.text(str(i+1),444,y,19,INK)
  h.text(["If you choose to marry, visit Family Tree › Baby.","Come back at age 3 for your first shared story.","At age 4, make a wish and light the candles."][i],710,y,19,INK,468)

func _pager(h,caption):
 if _count(h)>1:
  _button(h,404,85,72,48,"Prev","page",-1,OAT,16)
  _button(h,888,85,72,48,"Next","page",1,OAT,16)
 h.text(caption,682,109,21,SEA,391)

func _list(h):
 var k=children[selected]
 var p=profile(h)
 var start_id=page*3+[0,FIRST,SCHOOL][tab]
 var heading=""
 match tab:
  0:heading="Day %d of 7    ·    Find and reply"%(page+1)
  1:heading="Age %d    ·    %s"%[page+4,title(start_id)]
  2:heading=["School days   ·   1 / 2","School days   ·   2 / 2","Letters from home   ·   1 / 2","Letters from home   ·   2 / 2"][page]
 _pager(h,heading)
 for i in 3:
  var id=start_id+i
  if id>=TOTAL:break
  var y=147+i*77
  var idx=index_of(p,id)
  var reason=locked(p,k,h.s,id)
  var label=_say(title(id))
  var topic=""
  if tab==0:topic=Daily.LABELS[i]
  if tab==1:
   topic=["Birthday","Story 1","Story 2"][i]
   if not i:label="Make a wish"
  if tab==2:topic="Age %d+"%age_for(id)
  var bg=MINT if idx>=0 else (OAT if reason!="" else GOLD)
  if idx>=0:reason="Read reply" if p.log[idx][1]<h.s.day else "Saved today"
  elif reason=="":reason=("Resume" if p.work.has(str(id)) else "Start")+"   ·   %d min"%cost(id)
  _button(h,405,y,554,65,"","open",id,bg)
  h.box(415,y+10,110,46,PAPER,13)
  h.text(topic,470,y+33,16,SEA,99)
  h.text(label,728,y+20,19,INK,384)
  h.text(reason,728,y+45,16,SEA,395)
 if page==3 and tab==2:_wrap(h,"Even after moving out, your children can write to you. Check the Album the next day for their replies.",288,470,19,SEA)
 var count=0
 for entry in p.log:
  if entry[1]==h.s.day-1:count+=1
 var caption=["One story per time of day. Pick any day in the book.","Choose a wish to open both stories. Older years stay open.","One school story and one letter from home each day."][tab]
 if count:caption="%d new %s in Album   ·   Day %d"%[count,"reply" if count==1 else "replies",h.s.day]
 elif Kids.Years.age(h.s,k.born)<3:caption="Try Family Tree now. These stories start at age 3."
 h.text(caption,682,406,17,SEA,548)

func _record(h,p,i,album):
 var entry=p.log[i]
 var id=int(entry[0])
 var day=int(entry[1])
 var choice=int(entry[2])
 var echo=recall(p,i)
 if album:_pager(h,"Day %d    ·    %s"%[day,_say(title(id))])
 else:h.text(_say(title(id)),681,106,23,SEA,526)
 var yours="You   ·   "+option(id,choice)
 _wrap(h,yours,166,531,18,SEA)
 h.box(409,200,544,68,"e5f2e5",13)
 _wrap(h,_name()+"   ·   "+reply(p,i,false),234,512,19,INK)
 if h.s.day>day:
  _wrap(h,("Diary" if birthday(id) else "Next day")+"   ·   "+reply(p,i,true),310,531,18,INK)
 elif echo>=0:h.text("Remembered   ·   "+title(echo),682,311,19,SEA,537)
 else:h.text("Come back tomorrow for a new note.",682,311,18,SEA)
 if not album:
  _button(h,408,363,262,53,"Back to stories","close",0,OAT)
  _button(h,691,363,262,53,"See in Album","album",0,GOLD)
 else:
  var scores={"art":0,"science":0,"nature":0,"kindness":0}
  for part in p.log:
   var tag=interest(int(part[0]),int(part[2]))
   if tag!="":scores[tag]+=2 if birthday(int(part[0])) else 1
  h.text("Remembered   ·   "+title(echo) if echo>=0 else "Interests   ·   %d / %d memories"%[p.log.size(),TOTAL],682,364,16,SEA,535)
  for j in 4:
   var key=scores.keys()[j]
   h.box(406+j*139,384,132,36,[PEACH,GOLD,MINT,"d9def3"][j],10)
   h.text(Growth.TAGS[key]+" "+str(scores[key]),472+j*139,402,16,INK,119)

func _choice(h,index,label,op):
 var y=223+index*90
 _button(h,406,y,552,76,"",op,index,MINT if not index else GOLD)
 _wrap(h,label,y+38,524,19)

func _activity(h):
 var p=profile(h)
 var i=index_of(p,active)
 if i>=0:return _record(h,p,i,false)
 var r=row(active)
 var w=_work(h)
 var n=int(w[0])
 var title_text=title(active)
 if active>=FIRST and active<SCHOOL:title_text="Age %d   ·   "%age_for(active)+title_text
 h.text(_say(title_text),635,105,21,SEA,448)
 _button(h,868,82,94,46,"Pause","close",0,OAT,16)
 var ask=prompt(active)
 if active<FIRST and n==limit(active):ask=r.question[0]
 _wrap(h,ask,166)
 if birthday(active):
  if n==0:
   for j in 2:_choice(h,j,option(active,j),"wish")
  else:
   _wrap(h,option(active,int(w[1])),246,507,19,SEA)
   if n<4:
    var target=ORDERS[age_for(active)-4][n-1]
    h.box(409,294,544,86,"f9edcd",14)
    h.text(["Tap the red candle on the left.","Tap the green candle in the middle.","Tap the blue candle on the right."][target],681,322,20,INK,514)
    h.text("%d of 3 lit"%(n-1),681,357,18,SEA)
   else:_button(h,408,309,546,69,"Blow out the candles","finish",0,GOLD,21)
 elif active<FIRST and n==0:
  h.box(408,224,546,128,"f9edcd",15)
  h.text("Tap the matching object in the picture.",681,259,20,INK,510)
  if hint:_wrap(h,r.hint[0],306,506,18,SEA)
  else:_button(h,612,285,140,49,"Clue","help",0,MINT)
 elif n<limit(active):
  var at=n-int(active<FIRST)
  var phrase=" ".join(pieces(active).slice(0,at))
  h.box(408,209,545,63,"e5f2e5",12)
  _wrap(h,"Build the sentence in order." if at==0 else phrase,241,520,18,SEA)
  var cols=2 if cards.size() in [2,4] else 3
  var width=555./cols
  for j in cards.size():
   var k=cards[j]
   var x=407+(j%cols)*width
   var y=283+(j/cols)*63
   if k<at:h.box(x,y,width-8,53,OAT,13)
   else:_button(h,x,y,width-8,53,pieces(active)[k],"word",k,GOLD if hint and k==at else MINT,18)
 elif active<FIRST or active>=SCHOOL:
  for j in 2:_choice(h,j,option(active,j),"finish")
 else:
  _wrap(h,option(active,0),260,505,21,SEA)
  _button(h,413,316,538,61,"Tell "+_name(),"finish",0,GOLD,21)
 h.text("%d min on completion   ·   Progress saves as you play"%cost(active),682,419,16,SEA,545)

func _bag(h):
 var k=children[selected]
 var topic=School.lesson(h.s,k)
 var records=School.profile(h.s,k.name).log
 var why=School.reason(h.sim,k.name)
 var r=School.today(h.s,k.name)
 var current=School.TOPICS[topic]
 h.text("Oak School   ·   "+current[0],682,104,22,SEA,534)
 if why!="":
  _wrap(h,why,164)
  _button(h,453,212,460,53,"Back to stories","school",0,OAT)
 elif r.is_empty():
  _wrap(h,_name()+"   ·   "+current[1],158,526,19)
  for j in 3:
   _button(h,405+j*188,204,179,59,School.ITEMS[j],"pack",j,GOLD,17)
  h.text("Choose one item for the school bag.",682,288,16,SEA)
 else:
  h.text("Packed   ·   "+School.ITEMS[topic],682,154,19,SEA,490)
  _button(h,433,192,493,62,("Continue to school" if r[2]+r[3] else "Walk to school")+"   ·   10 min","depart",0,GOLD,20)
  h.text("Take turns leading for a bonus. Walk at least 5 m.",683,284,16,SEA,535)
 h.box(408,311,548,109,"e3f1e8",15)
 if records.is_empty():
  h.text("You'll find a note here after your first walk.",682,366,18,SEA,500)
  return
 var entry=records[records.size()-1-note]
 var topic_row=School.TOPICS[entry[1]]
 h.text("Day %d    ·    %s"%[entry[0],topic_row[0]],683,339,18,SEA,325)
 if note<records.size()-1:_button(h,419,316,81,46,"Older","note",1,MINT,16)
 if note>0:_button(h,862,316,82,46,"Newer","note",-1,MINT,16)
 var line="Come back tomorrow for a reply." if entry[0]==h.s.day else topic_row[4+int(entry[2])]
 _wrap(h,line,387,504,18)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,OAT)
 h.box(388,12,596,424,PAPER,21)
 if children.is_empty():return _guide(h)
 _family(h)
 if active<0 and (School.eligible(h.s,children[selected].name) or not School.profile(h.s,children[selected].name).log.is_empty()):
  _button(h,33,29,168,50,"Close school bag" if packing else "School bag","school",0,SEA,17)
 for i in 4:_button(h,403+i*141,22,134,47,TABS[i],"tab",i,SEA if i==tab else OAT)
 if packing:_bag(h)
 elif active>=0:_activity(h)
 elif tab==3:
  var p=profile(h)
  if p.log.is_empty():_wrap(h,"Start a story together. Your first memory will appear here, followed by a note the next day.",242)
  else:_record(h,p,p.log.size()-page-1,true)
 else:_list(h)

extends "res://scripts/features/lights/chapters_book.gd"
const Art=preload("res://scripts/features/lights/chapters_art.gd")
const TABS=["College","Studio","Later Life","Family","Album"]
var tab=0
var mode=""
var major=0
var hall=0
var brand=0
var child=0
var children=[]
var activity=0
var step=0
var pieces=[]
var wrong=false
var proposed=""
var scene=0
var page=0
var generation=0
var meeting=0
var message=""

var diorama=preload("res://scripts/features/lights/town_stage.gd").new()
func mount(_h,g):diorama.mount(g)
func release():diorama.release()

func start(h):
 children=Kids.profiles(h.s)
 generation=Daily.read(h.s).get("archive",[]).size()
 if not h.data.get("firm",{}).get("order",[]).is_empty():tab=1

func back(_h):
 if mode=="":return false
 hot=[]
 mode=""
 step=0
 return true

func _begin(name,n=0):
 mode=name
 activity=n
 step=0
 wrong=false
 pieces=[0,1,2,3]
 pieces.shuffle()
 if pieces[0]==0:pieces.reverse()

func _result(h,id,status):
 scene=id
 mode="result"
 message=status
 h.toast(status)

func _journal(h):
 var old=Daily.read(h.s).get("archive",[])
 if generation>=old.size():return h.data.get("notes",[])
 # The old archive format allowed other versions to keep arbitrary notes.
 var lights=old[generation].memories.get("lights",{})
 if not lights is Dictionary or not lights.get(KEY) is Dictionary:return []
 var entries=lights[KEY].get("notes",[])
 return entries if safe_notes(entries,h.s.day) else []

func preview_kind(h):
 if mode=="invite":return 4
 var rows=_journal(h)
 return 4 if rows.is_empty() else int(rows[rows.size()-1-page][1])

func _position(h):
 if mode=="class":return int(h.data.school.step)
 if mode=="order":return int(h.data.firm.order[2])
 return step

func _task(h):
 match mode:
  "class":
   var c=h.data.school
   return COURSES[int(c.major)][c.dates.size()]
  "order":
   var f=h.data.firm
   return PRODUCTS[int(f.type)][client(f,f.order[0],f.order[1])]
  "club":return CLUBS[activity]
  "visit":return VISITS[activity]
 return []

func _part(h,value):
 if mode not in ["class","order","club","visit"]:return
 var at=_position(h)
 if at>=3:return
 wrong=value!=at
 if mode=="order":craft(h,value)
 elif not wrong:
  if mode=="class":course(h,value)
  else:step+=1
 if wrong:h.toast("Check the sequence. The next step is highlighted.")

func _complete(h):
 if _position(h)!=3:return
 match mode:
  "class":
   if course(h,3):
    _result(h,0,"Course credit %d of 3   ·   Skill improved"%h.data.school.dates.size())
  "order":
   var f=h.data.firm
   var profit=price(f,f.order[1],f.order[3])-materials(f.order[1])
   if craft(h,3):_result(h,1,"Order delivered   ·   +$%d profit"%profit)
  "club":
   if volunteer(h,activity):_result(h,2,"Volunteer allowance   ·   +$%d"%(8+h.data.retired.years))
  "visit":
   if visit(h,child,activity):_result(h,3,GUEST_NAMES[child]+" added a family memory")

func act(h,op,value):
 match op:
  "tab":
   mode=""
   tab=value
   major=0
   page=0
   generation=Daily.read(h.s).get("archive",[]).size()
  "close","done":mode=""
  "major":
   major=value
   mode="hall"
  "room":hall=value
  "enroll":
   if mode=="hall" and enroll(h,major,hall):
    mode=""
    h.toast("Welcome to Maple College!")
  "class":_begin("class")
  "degree":mode="degree"
  "graduate":
   if mode=="degree" and graduate(h,value):_result(h,0,"Diploma   ·   "+("Photo and bond +5" if value else "$36 scholarship"))
  "part":_part(h,value)
  "commit":_complete(h)
  "field":
   major=value
   mode="sign"
  "brand":brand=value
  "launch":
   if mode=="sign" and launch(h,major,brand):
    mode=""
    h.toast("Your studio is open.")
  "order":
   if accept(h,value):_begin("order")
  "resume":_begin("order")
  "upgrade":mode="expand"
  "expand":
   if mode=="expand" and improve(h):_result(h,1,"Better equipment   ·   +$7 per order")
  "retire":
   proposed=Work.job(h.s)
   mode="confirm"
  "leave":
   if mode=="confirm" and retire(h,proposed):_result(h,2,"Welcome to retirement")
  "club":_begin("club",value)
  "child":
   child=value
   mode=""
  "welcome":mode="welcome"
  "agree":
   if mode=="welcome" and welcome(h,child):_result(h,3,"A new branch on the family tree")
  "visit":_begin("visit",stage(h.s,h.data.kin[children[child].name]))
  "generation":
   generation=posmod(generation+value,Daily.read(h.s).get("archive",[]).size()+1)
   page=0
  "page":page=posmod(page+value,_journal(h).size())
  "reunion":
   mode="invite"
   meeting=0
  "next":meeting=posmod(meeting+1,invitations(h).size())
  "reply":
   if mode=="invite" and reunion(h,meeting,value):
    page=0
    generation=Daily.read(h.s).get("archive",[]).size()
    _result(h,4,"Old friends   ·   Bond +3")

func _text(h,text,y,size=18,color=INK):
 h.text(text,711,y,size,color,501)

func _wrap(h,text,y,size=18,color=INK):
 var rows=[]
 var line=""
 for word in English.display(text).split(" "):
  var next=word if line=="" else line+" "+word
  if h.FONT.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>491:
   rows.append(line)
   line=word
  else:line=next
 rows.append(line)
 for i in rows.size():_text(h,rows[i],y+(i-(rows.size()-1)*.5)*(size+4),size,color)

func _wide(h,y,label,op,value=null,c=GOLD):
 button(h,459,y,505,51,label,op,value,c,18)

func _half(h,i,y,label,op,value=null,c=MINT):
 button(h,459+i*257,y,248,51,label,op,value,c,18)

func _options(h,names,op,selected,y):
 for j in names.size():
  var w=513./names.size()
  button(h,459+j*w,y,w-8,51,English.display(names[j]),op,j,TEAL if selected==j else PAPER,17)

func _scene(h):
 var title="Maple College"
 var note=Daily.name_of(h.s)+"    ·    Age %d"%Daily.age(h.s)
 var topic=scene if mode=="result" else tab
 var c=h.data.get("school",{})
 var f=h.data.get("firm",{})
 match topic:
  0:
   if mode=="hall":title=MAJORS[major]
   elif not c.is_empty():title=MAJORS[int(c.major)]+"   ·   "+ROOMS[int(c.room)]
  1:
   title=VENTURES[int(f.get("type",major))]
   if not f.is_empty():note="Sales $%d   ·   Costs $%d   ·   Net $%d"%[f.gross,f.spent,f.gross-f.spent]
  2:
   title="Seaside community center"
   note+="   ·   %d shifts credited"%shifts(h.s)
  3:
   title="Family visits"
   if not children.is_empty():note=children[child].name+"   ·   Age %d"%Daily.Years.age(h.s,children[child].born)
  4:
   title="Remember when?"
   if mode!="invite" and mode!="result":
    var archive=Daily.read(h.s).get("archive",[])
    note="Generation %d   ·   "%(generation+1)+(archive[generation].name if generation<archive.size() else Daily.name_of(h.s))
 if diorama.host:
  if tab==4 and mode!="result":topic=preview_kind(h)
  diorama.story(h,"chapter",topic,mode,Rect2(22,82,397,277),[0,16] if topic==3 and children else [0])
  h.text(title,220,385,20,INK,374)
  h.text(note,220,411,16,TEAL,370)
 else:Art.render(h,self,title,note)

func _result_page(h):
 var n=h.data.notes.back()
 _text(h,EVENTS[scene]+"   ·   Day %d"%n[0],122,23,TEAL)
 _wrap(h,n[2],196,21)
 h.box(461,245,501,60,PAPER,15)
 _wrap(h,message,275,19,TEAL)
 _text(h,"Look in Album tomorrow for a follow-up.",335,17,TEAL)
 _wide(h,364,"Continue","done")

func _game(h):
 var task=_task(h)
 var at=_position(h)
 _text(h,task[0],113,22,TEAL)
 var cost="25 min   ·   Volunteer allowance"
 if mode=="class":cost="%d min   ·   One class a day"%duration(h.data.school)
 elif mode=="order":
  var f=h.data.firm
  var order=f.order
  cost="%d min   ·   Supplies $%d   ·   Pay $%d"%[30+20*order[1],materials(order[1]),price(f,order[1],order[3])]
 elif mode=="visit":cost="30 min   ·   "+GUEST_NAMES[child]+" and "+children[child].name
 _text(h,cost,145,17,TEAL)
 for i in 3:
  var x=461+i*169
  h.box(x,169,161,53,TEAL if at>i else PAPER,13)
  h.text(task[i+1],x+80,195,16,MILK if at>i else INK,152)
 if at>=3:
  _text(h,"All three steps are ready.",266,19,TEAL)
  _wide(h,307,{"order":"Deliver order","class":"Submit project","club":"Finish activity","visit":"Save our memory"}[mode],"commit")
 else:
  _text(h,"Tap in order. Each mistake costs $4, up to $12." if mode=="order" else "Follow the steps from left to right.",248,17,TEAL)
  for j in 4:
   var part=pieces[j]
   var x=460+j%2*257
   var y=272+j/2*57
   if part<at:h.box(x,y,246,48,PAPER,13)
   else:button(h,x,y,246,48,task[part+1],"part",part,GOLD if wrong and part==at else MINT,18)
 _text(h,"Progress saved. Use Back to pause." if mode in ["order","class"] else "Use Back to leave without spending time.",409,16,TEAL)

func _school(h):
 var c=h.data.get("school",{})
 if mode=="hall":
  _text(h,"Choose where to study",125,24,TEAL)
  _options(h,ROOMS,"room",hall,161)
  _text(h,CHOICES[hall],246,19)
  _text(h,"Campus housing keeps your home and furniture.",283,17,TEAL)
  _text(h,"Tuition $48   ·   Room $%d   ·   One payment"%ROOM_FEES[hall],324,17)
  _wide(h,364,"Enroll   ·   $%d   ·   20 min"%tuition(hall),"enroll")
 elif mode=="degree":
  _text(h,"Graduation day",125,24,TEAL)
  _wrap(h,"You earned three credits. How would you like to celebrate with your class?",195,19)
  _wide(h,249,"Collect a $36 scholarship","graduate",0)
  _wide(h,317,"Take a photo with "+h.sim.PEOPLE[FRIENDS[int(c.major)]]+"   ·   Bond +5","graduate",1,MINT)
  _text(h,"Both choices take 30 min and grant a diploma.",403,16,TEAL)
 elif c.is_empty():
  _text(h,"Choose your major",119,25,TEAL)
  _text(h,"Three classes   ·   One per day   ·   Ages 18+",159,17,TEAL)
  for i in 3:_wide(h,190+i*65,MAJORS[i]+"    ·    "+COURSES[i][0][0],"major",i,[GOLD,MINT,"bbdded"][i])
  _text(h,"Keep your job while studying. Tuition starts at $48.",410,16,TEAL)
 else:
  _text(h,"Graduated" if c.grad else "Credits   ·   %d / 3"%c.dates.size(),117,23,TEAL)
  for i in 3:
   var y=155+i*52
   h.box(464,y,495,44,MINT if i<c.dates.size() else PAPER,12)
   var status="Day %d"%c.dates[i] if i<c.dates.size() else "Class %d"%(i+1)
   h.text(status,531,y+22,17,TEAL,120)
   h.text(COURSES[int(c.major)][i][0],769,y+22,19,INK,337)
  if c.grad:
   _text(h,"Matching studio   ·   $30 off opening costs",332,17,TEAL)
   _half(h,0,363,"Visit Studio","tab",1,GOLD)
   _half(h,1,363,"Class album","tab",4)
  elif c.dates.size()==3:_wide(h,349,"Attend graduation   ·   30 min","degree")
  elif passed(c,h.s.day):_text(h,"Come back tomorrow for class %d."%(c.dates.size()+1),362,19,TEAL)
  else:_wide(h,347,("Resume class" if c.step else "Go to class")+"   ·   %d min"%duration(c),"class")

func _studio(h):
 var f=h.data.get("firm",{})
 if mode=="sign":
  _text(h,"Name your business",129,23,TEAL)
  _options(h,THEMES,"brand",brand,165)
  _text(h,VENTURES[major],250,22)
  _text(h,"Your degree saves $30." if degree(h.data,major) else "A matching diploma saves $30.",292,18,TEAL)
  _text(h,"This is separate from your regular shops.",329,16)
  _wide(h,365,"Launch   ·   $%d   ·   35 min"%startup(h.data,major),"launch")
 elif mode=="expand":
  _text(h,"Add new equipment",132,23,TEAL)
  _wrap(h,"Every new order will pay $7 more, with the same materials cost.",218,20)
  _wide(h,296,"Upgrade   ·   $%d   ·   25 min"%upgrade_fee(f),"expand")
  _wide(h,361,"Keep current tools","close",null,MINT)
 elif f.is_empty():
  _text(h,"Start a business",121,23,TEAL)
  _text(h,"Choose one studio for this generation.",163,18)
  for i in 3:_wide(h,199+i*65,VENTURES[i]+"    ·    $%d"%startup(h.data,i),"field",i,[GOLD,MINT,"bbdded"][i])
  _text(h,"One order per day. No degree required.",408,17,TEAL)
 else:
  _text(h,"Level %d   ·   %d orders delivered"%[f.rank,f.sales],119,22,TEAL)
  if not f.order.is_empty():
   _text(h,"Day %d order   ·   %d of 3 steps"%[f.order[0],f.order[2]],200)
   _wide(h,273,"Resume order","resume")
  elif f.last==h.s.day:
   _wrap(h,"Today's delivery is complete. New requests arrive tomorrow.",225,19)
  else:
   _text(h,"Pick a client. Pay for materials on delivery.",161,16,TEAL)
   for i in 2:
    var who=client(f,h.s.day,i)
    var y=187+i*81
    button(h,460,y,504,69,"","order",i,GOLD if i else MINT)
    _text(h,CLIENTS[who]+"   ·   "+PRODUCTS[int(f.type)][who][0],y+21,18)
    _text(h,"%d min   ·   Supplies $%d   ·   Up to $%d profit"%[30+i*20,materials(i),price(f,i,0)-materials(i)],y+47,16,TEAL)
  if f.rank==3:_text(h,"Your studio is fully equipped.",387,18,TEAL)
  elif f.sales>=2*f.rank and f.order.is_empty():_wide(h,361,"Upgrade tools   ·   $%d"%upgrade_fee(f),"upgrade",null,TEAL)
  elif f.order.is_empty():_text(h,"%d more orders until the next upgrade."%(2*f.rank-f.sales),385,17,TEAL)

func _later(h):
 var t=h.data.get("retired",{})
 if mode=="confirm":
  _text(h,"Confirm retirement?",127,23,TEAL)
  var line="No contract will change. Your studio and shops stay open."
  if proposed!="":line="Leave your "+h.sim.careers.jobs[proposed].title+" position today? Your rank stays on file. You can apply again."
  _wrap(h,line,205,19)
  _text(h,"Other jobs and family savings stay as they are.",287,17,TEAL)
  _half(h,0,349,"Keep things as they are","close")
  _half(h,1,349,"Retire   ·   20 min","leave",null,GOLD)
 elif t.is_empty():
  _text(h,"A slower pace",123,25,TEAL)
  _wrap(h,"From age 60, you can retire and lead community activities. Your past shifts count toward a daily volunteer allowance.",217,20)
  _text(h,"Today's estimate   ·   $%d per activity"%(8+shifts(h.s)),311,19,TEAL)
  if Daily.age(h.s)>=60:_wide(h,362,"Review retirement options","retire")
  else:_text(h,"You are %d. Retiring is always optional."%Daily.age(h.s),386,18,TEAL)
 else:
  _text(h,"Community mornings",119,24,TEAL)
  _text(h,"One activity a day   ·   25 min   ·   +$%d"%(8+t.years),160)
  if t.last==h.s.day:
   _wrap(h,"Thanks for volunteering. Tomorrow's group will be glad to see you.",254,19)
   _wide(h,353,"See your memories","tab",4,MINT)
  else:
   for i in 3:_wide(h,203+i*67,CLUBS[i][0],"club",i,[GOLD,MINT,"bbdded"][i])

func _family(h):
 if children.is_empty():
  _text(h,"Visits across generations",142,23,TEAL)
  _wrap(h,"If you choose to raise children, they can introduce a grandchild from age 22. Visiting relatives keep their own home.",242,19)
  _wide(h,350,"Explore other memories","tab",4,MINT)
  return
 _options(h,children.map(func(k):return k.name),"child",child,98)
 var k=children[child]
 var entry=h.data.get("kin",{}).get(k.name,[])
 var guest=GUEST_NAMES[child]
 if mode=="welcome":
  _text(h,"Meet "+guest+"?",197,24,TEAL)
  _wrap(h,k.name+" would like to introduce a grandchild. This opens family visits and leaves the household and heir unchanged.",268,18)
  _half(h,0,352,"Another day","close")
  _half(h,1,352,"Welcome   ·   15 min","agree",null,GOLD)
 elif entry.is_empty():
  _text(h,"A new generation",203,22,TEAL)
  _wrap(h,"From age 22, "+k.name+" can bring a new grandchild to visit. You decide when the story starts.",274,19)
  if eligible(h.s,k):_wide(h,352,"Open the invitation","welcome")
  else:_text(h,k.name+" is %d. Come back at 22."%Daily.Years.age(h.s,k.born),380,18,TEAL)
 else:
  _text(h,guest+"   ·   Age %d   ·   %d visits"%[Daily.Years.age(h.s,entry[0]),entry[2]],199,23,TEAL)
  _text(h,VISITS[stage(h.s,entry)][0],260,21)
  if entry[1]==h.s.day:_text(h,"Another visit tomorrow. Look in Album.",351,18,TEAL)
  else:_wide(h,346,"Invite "+guest+" and "+k.name+"   ·   30 min","visit")

func _album(h):
 var people=invitations(h)
 if mode=="invite" and not people.is_empty():
  var contact=people[meeting]
  _text(h,contact[1]+"   ·   "+h.sim.PEOPLE[contact[0]],121,22,TEAL)
  _wrap(h,contact[2],188,20)
  _half(h,0,248,"Look back","reply",0,GOLD)
  _half(h,1,248,"Make plans","reply",1,MINT)
  if people.size()>1:_wide(h,320,"Next invitation","next",null,PAPER)
  _text(h,"30 minutes   ·   One reunion a day",407,16,TEAL)
  return
 var list=_journal(h)
 var generations=Daily.read(h.s).get("archive",[]).size()+1
 if generations>1:
  _half(h,0,94,"Previous generation","generation",-1,PAPER)
  _half(h,1,94,"Next generation","generation",1,PAPER)
 else:_text(h,"Your life in pictures",121,22,TEAL)
 if list.is_empty():
  _wrap(h,"The first memory appears after you take a step in any chapter.",227,19)
 else:
  var n=list[list.size()-1-page]
  _text(h,"Day %d   ·   "%n[0]+EVENTS[int(n[1])],171,17,TEAL)
  _wrap(h,n[2],210,18)
  _wrap(h,n[3] if n[0]<h.s.day else "Check back tomorrow for a new note.",270,17,TEAL)
  if list.size()>1:
   _half(h,0,304,"Earlier","page",1,PAPER)
   _half(h,1,304,"Later","page",-1,PAPER)
 if h.data.get("meet",0)==h.s.day:_text(h,"Already met up today.",397,18,TEAL)
 elif not people.is_empty():_wide(h,371,"Reunion   ·   %d invitations"%people.size(),"reunion")
 else:_wrap(h,"Reunite after graduation, a sale, leaving a job at 60 or reaching bond 8 with a friend.",393,16,TEAL)

func draw(h):
 hot=[]
 h.box(0,0,1000,450,PAPER)
 for i in 5:button(h,15+i*195,13,187,52,TABS[i],"tab",i,TEAL if tab==i else MILK,19)
 _scene(h)
 h.box(438,77,546,362,MILK,20)
 if mode=="result":return _result_page(h)
 if mode in ["class","order","club","visit"]:return _game(h)
 match tab:
  0:_school(h)
  1:_studio(h)
  2:_later(h)
  3:_family(h)
  4:_album(h)

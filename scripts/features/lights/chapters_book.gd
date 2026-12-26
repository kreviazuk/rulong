extends "res://scripts/features/lights/outing_panel.gd"
# A generation owns its coursework, personal studio and visits.
# Legacy archives the whole book. Homes, contracts and existing shops
# remain authoritative in their original modules.
const Kids=preload("res://scripts/features/lights/kids.gd")
const Health=preload("res://scripts/features/lights/vitality.gd")
const Work=Health.Work
const English=preload("res://scripts/features/legacy_english.gd")
const KEY="chapters"
const MAJORS=["Culinary Arts","Illustration","Engineering"]
const SKILLS=["cooking","painting","coding"]

const FRIENDS=[1,5,10]
const ROOMS=["Commute","Dawn Hall","Harbor Hall"]
const ROOM_FEES=[0,24,24]
const CHOICES=["Keep your morning free","Cut class travel by 15 min","Get extra time with friends"]
const COURSES=[
 [["Sunrise bread","Weigh the flour","Knead until smooth","Bake in the oven","Slice the lemon"],
  ["Lemon tart","Line the tin","Pour in the filling","Chill until set","Add more salt"],
  ["Graduation cake","Bake the sponge","Wait until cool","Pipe the icing","Boil the milk"]],
 [["Pier sketches","Mark the horizon","Draw the boats","Shade the ripples","Erase the sky"],
  ["A poster for two","Block out the title","Paint the main figure","Sign the corner","Cover the date"],
  ["Picture book","Sketch the panels","Ink the outlines","Bind the pages","Fold the canvas"]],
 [["Tide clock","Read the sensor","Convert the units","Show the tide","Hide the screen"],
  ["Rover lab","Mount the wheels","Connect the motor","Test the steering","Remove the axle"],
  ["Harbor beacon","Place the lens","Set the timer","Test the flash","Cover the lens"]]]
const VENTURES=["Picnic boxes","Print studio","Boat workshop"]
const THEMES=["Seaglass","Honeycomb","Wild rose"]
const CLIENTS=["The ferry crew","The museum","The local school"]
const PRODUCTS=[
 [["A picnic for two","Two rolls","A cheese board","Two napkins","One napkin"],
  ["A fruit hamper","A bamboo basket","Four pears","A cloth cover","An ice pack"],
  ["A beach party","Six buns","Berry jam","Six cups","Three cups"]],
 [["A tour brochure","A folded map","A ferry sketch","A blue cover","A red cover"],
  ["A gallery poster","A gold frame","A pencil portrait","A date stamp","A price tag"],
  ["A class yearbook","A green cover","Class photos","A ribbon","A brass clip"]],
 [["A model ferry","A white hull","Twin propellers","A small flag","A single propeller"],
  ["A lighthouse kit","A round tower","A red roof","A clear lens","A green roof"],
  ["A toy sailboat","A wooden hull","A short mast","A yellow sail","A blue sail"]]]
const GUEST_NAMES=["Pip","Fern","Wren"]
const VISITS=[
 ["The first lullaby","Hum softly","Hold a tiny hand","Tuck in the bear","Clap loudly"],
 ["A cardboard ship","Fold the hull","Plant the mast","Raise the sail","Hide the boat"],
 ["A lighthouse walk","Check the map","Find the red roof","Draw the view","Turn away"],
 ["A school project","Read the question","Compare two ideas","Build a model","Throw it away"],
 ["The first interview","Choose an outfit","Practice a greeting","Ask a question","Talk over them"]]
const CLUBS=[
 ["Garden club","Dig a hole","Plant the seedling","Water the soil","Pull the roots"],
 ["Mentor hour","Hear the problem","Share a tip","Let them try","Take over"],
 ["Sea rescue drill","Read the flag","Pick a life jacket","Practice a signal","Hide the flag"]]
const DAYS_OFF=["The first seedling is standing tall.","My student brought a question of their own.","We taught two families the harbor signals."]
const EVENTS=["Campus","Studio","Retirement","Family visit","Reunion"]
const MAX_NOTES=32

static func initial():
 return {"school":{},"firm":{},"retired":{},"kin":{},"meet":0,"notes":[]}

static func state(h):
 if h.data.is_empty():
  Daily.state(h.sim)
  h.data.merge(initial())
 return h.data

static func age_on(s,day):
 var p=Daily.read(s)
 return mini(100,(22 if p.get("archive",[]).is_empty() else 18)+Daily.Years.age(s,p.get("start",s.day),day))

static func safe_notes(notes,today):
 if not notes is Array or notes.size()>MAX_NOTES:return false
 var last=1
 for n in notes:
  if not n is Array or n.size()!=4 or not Num.integer(n[0],last,today) or not Num.integer(n[1],0,EVENTS.size()-1):return false
  if not n[2] is String or n[2].is_empty() or n[2].length()>165:return false
  if not n[3] is String or n[3].is_empty() or n[3].length()>165:return false
  last=int(n[0])
 return true

static func valid_school(c,s,first):
 if c.is_empty():return true
 if c.size()!=7 or not Num.integer(c.get("start"),first,s.day):return false
 if not Num.integer(c.get("major"),0,2) or not Num.integer(c.get("room"),0,2):return false
 if not Num.integer(c.get("step"),0,3) or not Num.integer(c.get("grad"),0,s.day) or not Num.integer(c.get("gift"),-1,1):return false
 if not c.get("dates") is Array or c.dates.size()>3:return false
 var last=int(c.start)-1
 for completed in c.dates:
  if not Num.integer(completed,last+1,s.day):return false
  last=int(completed)
 if c.step and (last==s.day or c.dates.size()==3):return false
 if c.grad and (c.dates.size()!=3 or c.grad<last):return false
 return (c.gift>=0)==(c.grad>0)

static func valid_firm(f,s,first):
 if f.is_empty():return true
 if f.size()!=9 or not Num.integer(f.get("start"),first,s.day):return false
 if not Num.integer(f.get("type"),0,2) or not Num.integer(f.get("brand"),0,2) or not Num.integer(f.get("rank"),1,3):return false
 if not Num.integer(f.get("sales"),0,s.day-f.start+1) or not Num.integer(f.get("last"),0,s.day):return false
 if f.sales<(f.rank-1)*2 or (f.sales>0)!=(f.last>0) or (f.sales and f.last<f.start+f.sales-1):return false
 if not Num.integer(f.get("spent"),60,210+f.sales*20) or not Num.integer(f.get("gross"),f.sales*18,f.sales*80):return false
 if not f.get("order") is Array:return false
 if f.order.is_empty():return true
 var k=f.order
 return k.size()==4 and Num.integer(k[0],maxi(f.start,f.last+1),s.day) and Num.integer(k[1],0,1) and Num.integer(k[2],0,3) and Num.integer(k[3],0,3)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=6 or not d.has_all(initial().keys()):return false
 for key in ["school","firm","retired","kin"]:
  if not d[key] is Dictionary:return false
 var start=int(Daily.read(s).get("start",s.day))
 if not valid_school(d.school,s,start) or not valid_firm(d.firm,s,start):return false
 if not Num.integer(d.meet,0,s.day) or (d.meet and d.meet<start):return false
 if not safe_notes(d.notes,s.day) or d.notes.is_empty() or d.notes[0][0]<start:return false
 var t=d.retired
 if not t.is_empty():
  if t.size()!=4 or not Num.integer(t.get("start"),start,s.day) or age_on(s,int(t.start))<60:return false
  if not Num.integer(t.get("job"),-1,4) or not Num.integer(t.get("years"),0,12):return false
  if not Num.integer(t.get("last"),0,s.day) or (t.last and t.last<t.start):return false
 if not d.kin.is_empty():
  if not Kids.valid(Kids.stored(s),s):return false
  var family={}
  for k in Kids.profiles(s):family[k.name]=k
  for name in d.kin:
   if not family.has(name):return false
   var entry=d.kin[name]
   if not entry is Array or entry.size()!=3 or not Num.integer(entry[0],start,s.day):return false
   if Daily.Years.age(s,family[name].born,int(entry[0]))<22:return false
   if not Num.integer(entry[1],0,s.day) or not Num.integer(entry[2],0,s.day-entry[0]+1):return false
   if (entry[1]==0)!=(entry[2]==0) or (entry[1] and entry[1]<entry[0]+entry[2]-1):return false
 return true

static func note(h,topic,message,later):
 var d=state(h)
 var day=int(h.s.day)
 var text=English.display(message)
 d.notes.append([day,topic,text,English.display(later)])
 if d.notes.size()>MAX_NOTES:d.notes.pop_front()
 h.sim.event(text)
 h.save()

static func tuition(room):return 48+ROOM_FEES[room]
static func duration(c):return 30 if c.room==1 else 45
static func passed(c,day):return not c.dates.is_empty() and c.dates.back()==day
static func degree(d,subject):
 var c=d.get("school",{})
 return c.get("grad",0)>0 and c.major==subject

func enroll(h,major,room):
 if not h.data.get("school",{}).is_empty() or Daily.age(h.s)<18:return false
 if not Num.integer(major,0,2) or not Num.integer(room,0,2):return false
 var fee=tuition(room)
 if not ready(h,20,fee) or not h.sim.pay(fee):return false
 state(h).school={"start":int(h.s.day),"major":major,"room":room,"step":0,"dates":[],"grad":0,"gift":-1}
 h.sim.advance(20)
 note(h,0,"I enrolled in "+MAJORS[major]+" at Maple College.",["I found a quiet seat on the bus.","My hall is a short walk from class.","The whole hall saved me a seat."][room])
 return true

func course(h,part):
 var c=h.data.get("school",{})
 if c.is_empty() or c.dates.size()>=3 or passed(c,h.s.day) or c.step!=part:return false
 if part<3:
  c.step+=1
  h.save()
  return true
 if not ready(h,duration(c)):return false
 var course_name=COURSES[int(c.major)][c.dates.size()][0]
 c.dates.append(int(h.s.day))
 c.step=0
 h.sim.advance(duration(c),3)
 Daily.benefit(h.sim,{"social":15 if c.room==2 else 5,"fun":8},SKILLS[int(c.major)],2)
 if c.room==2:h.sim.reward(FRIENDS[int(c.major)],1)
 note(h,0,"I finished "+course_name+" in "+MAJORS[int(c.major)]+".","My classmate pinned our work on the studio wall.")
 return true

func graduate(h,gift):
 var c=h.data.get("school",{})
 if c.is_empty() or c.dates.size()!=3 or c.grad or not Num.integer(gift,0,1) or not ready(h,30):return false
 c.grad=int(h.s.day)
 c.gift=gift
 if gift:h.sim.reward(FRIENDS[int(c.major)],5)
 else:h.s.cash+=36
 h.sim.advance(30)
 Daily.benefit(h.sim,{"fun":24,"social":20},SKILLS[int(c.major)],3)
 note(h,0,"I graduated in "+MAJORS[int(c.major)]+".","The alumni group invited me to a reunion." if not gift else "My mentor framed our graduation photo.")
 return true

static func startup(d,kind):return 60 if degree(d,kind) else 90

func launch(h,kind,brand):
 if not h.data.get("firm",{}).is_empty() or not Num.integer(kind,0,2) or not Num.integer(brand,0,2):return false
 var fee=startup(h.data,kind)
 if not ready(h,35,fee) or not h.sim.pay(fee):return false
 state(h).firm={"start":int(h.s.day),"type":kind,"brand":brand,"rank":1,"sales":0,"last":0,"order":[],"spent":fee,"gross":0}
 h.sim.advance(35)
 note(h,1,"I opened "+THEMES[brand]+"   ·   "+VENTURES[kind]+".","A visitor stopped to read our new sign.")
 return true

static func client(f,day,package):return (int(day)+int(f.brand)+int(package))%3
static func materials(package):return 8+10*int(package)
static func price(f,package,errors):
 return 31+int(package)*19+7*(int(f.rank)-1)-int(errors)*4
static func upgrade_fee(f):return 40 if f.rank==1 else 75

func improve(h):
 var f=h.data.get("firm",{})
 if f.is_empty() or f.rank>=3 or f.sales<f.rank*2 or not f.order.is_empty():return false
 var fee=upgrade_fee(f)
 if not ready(h,25,fee) or not h.sim.pay(fee):return false
 f.spent+=fee
 f.rank+=1
 h.sim.advance(25)
 note(h,1,"We upgraded "+THEMES[int(f.brand)]+" to level %d."%f.rank,"Our new equipment adds $7 to each order.")
 return true

func accept(h,package):
 var f=h.data.get("firm",{})
 if f.is_empty() or not f.order.is_empty() or f.last==h.s.day or not Num.integer(package,0,1):return false
 if not ready(h,0,materials(package)):return false
 f.order=[int(h.s.day),package,0,0]
 h.save()
 return true

func craft(h,part):
 var f=h.data.get("firm",{})
 if f.is_empty() or f.order.is_empty() or f.last==h.s.day or not Num.integer(part,0,3):return false
 var job=f.order
 var step=int(job[2])
 if step<3:
  if part==step:job[2]+=1
  else:job[3]=mini(3,int(job[3])+1)
  h.save()
  return step==part
 if part!=3:return false
 var fee=materials(job[1])
 var time=30+20*int(job[1])
 if not ready(h,time,fee) or not h.sim.pay(fee):return false
 var pay=price(f,job[1],job[3])
 var who=client(f,job[0],job[1])
 var product=PRODUCTS[int(f.type)][who][0]
 h.s.cash+=pay
 h.s.pay+=pay-fee
 f.sales+=1
 f.spent+=fee
 f.gross+=pay
 f.last=int(h.s.day)
 f.order=[]
 h.sim.advance(time,3)
 Daily.benefit(h.sim,{"social":8,"fun":8},SKILLS[int(f.type)])
 note(h,1,"%s ordered %s   ·   +$%d."%[CLIENTS[who],product.to_lower(),pay-fee],"The client sent back a photo of the finished order.")
 return true

static func shifts(s):
 var total=0
 var jobs=s.extensions.get("careers",{})
 for k in Work.KEYS:total+=int(jobs.get(k,{}).get("shifts",int(s.orders/3) if k=="barista" else 0))
 return mini(12,total)

func retire(h,job):
 if Daily.age(h.s)<60 or not h.data.get("retired",{}).is_empty() or not ready(h,20):return false
 if job!=Work.job(h.s):return false
 if job!="":
  if Work.read(h.s,job).get("due",0):
   h.toast("Finish your open work project first.")
   return false
  Health.state(h.sim)
  if not Work.leave(h.sim,job,false):return false
 state(h).retired={"start":int(h.s.day),"job":Work.KEYS.find(job),"years":shifts(h.s),"last":0}
 h.sim.advance(20)
 note(h,2,"I started retirement at age %d."%Daily.age(h.s),"The community center sent a list of volunteer mornings.")
 return true

func volunteer(h,activity):
 var t=h.data.get("retired",{})
 if t.is_empty() or t.last==h.s.day or not Num.integer(activity,0,2) or not ready(h,25):return false
 t.last=int(h.s.day)
 var amount=8+int(t.years)
 h.s.cash+=amount
 h.sim.advance(25,1)
 Daily.benefit(h.sim,{"social":20,"fun":12},["cooking","coding","sport"][activity])
 note(h,2,"I joined "+CLUBS[activity][0]+"   ·   +$%d."%amount,DAYS_OFF[activity])
 return true

static func eligible(s,k):
 return Daily.Years.age(s,k.born)>=22

func welcome(h,index):
 var kids=Kids.profiles(h.s)
 if not Num.integer(index,0,kids.size()-1):return false
 var k=kids[index]
 if not eligible(h.s,k) or h.data.get("kin",{}).has(k.name) or not ready(h,15):return false
 state(h).kin[k.name]=[int(h.s.day),0,0]
 h.sim.advance(15)
 note(h,3,k.name+" introduced me to my grandchild "+GUEST_NAMES[index]+".","I left a basket of little toys by the door.")
 return true

static func stage(s,entry):
 var age=Daily.Years.age(s,entry[0])
 return 0 if age<3 else (1 if age<7 else (2 if age<13 else (3 if age<18 else 4)))

func visit(h,index,scene):
 var kids=Kids.profiles(h.s)
 if not Num.integer(index,0,kids.size()-1):return false
 var k=kids[index]
 var v=h.data.get("kin",{}).get(k.name,[])
 if v.is_empty() or v[1]==h.s.day or stage(h.s,v)!=scene or not ready(h,30):return false
 v[1]=int(h.s.day)
 v[2]+=1
 Kids.add_bond(h.s,k.name,3)
 h.sim.advance(30)
 Daily.benefit(h.sim,{"social":18,"fun":16})
 var response=["The little bear came back for another song.","Our cardboard ship made it all the way to the kitchen.","A lighthouse drawing came in the mail.","The class loved our little model.","The interview went well!"][scene]
 var stories=h.s.extensions.lights.get("childhood",{}).get(k.name,{}).get("log",[])
 if not stories.is_empty():
  var chapter=preload("res://scripts/features/lights/childhood_book.gd")
  var story=chapter.title(int(stories.front()[0]))
  response=k.name+" shared a childhood story with "+GUEST_NAMES[index]+": "+chapter.personalize(story,k.name)+"."
 note(h,3,GUEST_NAMES[index]+" visited with "+k.name+"   ·   "+VISITS[scene][0]+".",response)
 return true

# A reunion needs a real shared event and at least one night apart.
static func invitations(h):
 var list=[]
 var d=h.data
 var c=d.get("school",{})
 if c.get("grad",0) and c.grad<h.s.day:
  var major=int(c.major)
  list.append([FRIENDS[major],"Graduation","Remember "+COURSES[major][2][0].to_lower()+"?","We found our old class photo.","We recreated our graduation project."])
 var f=d.get("firm",{})
 if f.get("sales",0) and f.last<h.s.day:
  list.append([[5,14,8][int(f.type)],"The studio","How is "+THEMES[int(f.brand)]+" doing?","Our first invoice is still on the wall.","We sketched the next collection together."])
 var t=d.get("retired",{})
 if t.get("start",0) and t.start<h.s.day and t.job>=0:
  var id=Work.PEOPLE[Work.KEYS[int(t.job)]][0]
  list.append([id,"Old colleagues","What do you miss about working together?","We laughed about our first shift.","I passed a tip on to the new team."])
 for id in [1,3,4,5,8,10,11,12,14,15,17,18,19,20,2,6,7,9,13]:
  if h.sim.greet(id)>=8:
   list.append([id,"An old friend","Do you remember when we first met?","We found our old meeting spot.","We planned another walk by the sea."])
   break
 return list

func reunion(h,index,choice):
 var list=invitations(h)
 if not Num.integer(index,0,list.size()-1) or not Num.integer(choice,0,1) or h.data.get("meet",0)==h.s.day or not ready(h,30):return false
 var contact=list[index]
 state(h).meet=int(h.s.day)
 h.sim.advance(30)
 h.sim.reward(contact[0],3)
 Daily.benefit(h.sim,{"social":24,"fun":12})
 note(h,4,"I caught up with "+h.sim.PEOPLE[contact[0]]+". "+contact[3+choice],["A signed photo arrived in my mailbox.","An invitation for next summer arrived."][choice])
 return true

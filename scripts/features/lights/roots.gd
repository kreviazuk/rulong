extends "res://scripts/features/lights/roots_book.gd"
# The tree is also the household picker. Frames show the starting point
# of each trait, while the filled markers follow the player's choices.
const A=preload("res://scripts/features/lights/family_art.gd")
const Words=preload("res://scripts/features/lights/walk_art.gd")
const SKY="b5e1df"
const SEA="21665e"
const INK="193e4a"
const PAPER="fff9eb"
const OAT="f1e7d5"
const GOLD="ffd06e"
const MINT="c1e6cf"
const PEACH="f9c0ac"
const HINTS=["Paint or play music","Dance or swim","Use a PC or build blocks"]
const GUIDE=[["Books and gardening","Dance and swimming"],["Quiet reading","Games and stories"],["Repairs and coding","Art and music"]]
var who="me"
var members={}
var present={}
var tab=0
var hot=[]
var page=0
var reward=""

func start(h):
 members=sync(h.sim)
 present=House.roster(h.sim)
 var selected=h.s.extensions.lights.get("hearth",{}).get("selected","me")
 if members.has(selected):who=selected
 h.save()

func tick(_h,_dt):pass

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if not b[0].has_point(p):continue
  var v=b[2]
  match b[1]:
   "person":
    who=v
    page=0
    reward=""
   "tab":
    tab=v
    page=0
   "choose":
    var r=choose(h.sim,who,v)
    if r=="":
     if not present.has(who):return h.toast("Wait until they return home.")
     if daily_done(h.s,h.data[who]):return
     return h.toast("Save this moment for tomorrow.")
    page=0
    reward=r
    h.toast(r)
   "focus":
    var person=h.data[who]
    if person.focus!=v:
     person.focus=v
     h.save()
     h.toast("Home practice  ·  "+PASSIONS[v])
   "earlier":page=mini(h.data[who].log.size()-1,page+1)
   "later":page=maxi(0,page-1)
  return

func _button(h,x,y,w,height,label,op,value,bg):
 h.btn(x,y,w,height,label,bg,PAPER if bg==SEA else INK,18)
 hot.append([Rect2(x,y,w,height),op,value])

func _face(h,k,x,y,size):
 var m=members[k]
 if m.id==16:A.actor(h,x,y+size*.45,int(m.portrait),size/110.,.25+.1*sin(h.time*1.8))
 else:h.face(m.id,x,y,size)

func _branch(h,k,x,y):
 var chosen=who==k
 h.dot(x,y+3,42,"11364355")
 h.dot(x,y,42,GOLD if chosen else PAPER)
 h.dot(x,y,37,PAPER if chosen else "efe2c6")
 _face(h,k,x,y-3,77)
 h.box(x-51,y+30,102,29,GOLD if chosen else PAPER,12)
 h.text(members[k].name,x,y+44,17,INK,94)
 if not daily_done(h.s,h.data[k]) and present.has(k):
  h.dot(x+30,y-26,9,PAPER)
  h.dot(x+30,y-26,6,"e96f4c")
 hot.append([Rect2(x-51,y-42,102,101),"person",k])

func _tree(h):
 var solo=members.size()==1
 h.box(16,15,345,419,SKY,18)
 h.dot(307,80,25,"fff0be")
 for i in 2:
  var x=47+162*i+6*sin(h.time*.5+i)
  for j in 5:h.dot(x+j*9,71+18*i-5*sin(j*.8),6+j%3*2,"fff9eadc")
 h.box(16,301,345,133,"79c0b1",18)
 h.box(16,352,345,82,"85a962",18)
 h.oval(188,371,132,13,"597345")
 h.box(165,180,47,192,"986145",15)
 for sign_ in [-1,1]:
  h.line(188,274,188+sign_*93,191,"986145",24)
  h.line(188,322,188+sign_*116,266,"865639",19)
  h.line(188,355,188+sign_*45,371,"865639",14)
 h.line(179,315,179,362,"c88353",5)
 for i in 13:
  var phase=i*TAU/13.
  var x=188.+106.*cos(phase)
  var y=186.+79.*sin(phase)+2*sin(h.time*.7+phase)
  h.dot(x,y,55,"488569" if i<7 else "75af6c")
 h.oval(188,178,106,91,"619d63")
 for i in 27:
  var phi=TAU*i/27.
  var x=188+131*cos(phi)
  var y=183+104*sin(phi)
  h.oval(x,y,8,4.5,"9abc71")
  if i%3==0:
   h.dot(x-3,y+6,7,"ef8356")
   h.dot(x-5,y+3,2,"ffdc91")
 h.text("Generation %d"%(D.read(h.s).get("archive",[]).size()+1),188,40,22,INK)
 if solo:_branch(h,"me",188,169)
 else:
  var keys=members.keys()
  _branch(h,"me",110,144)
  _branch(h,keys[1],267,144)
  var n=members.size()-2
  for i in n:_branch(h,keys[2+i],188+(i-(n-1)/2.)*109,275)
 h.box(25,386,327,40,PAPER,12)
 h.text("A new moment each day" if solo else "Choose a face  ·  Orange means new",188,406,17,SEA,307)

func _donor(h,bit):
 if who.begins_with("c"):return members[members.keys()[bit]].name
 var archive=D.read(h.s).get("archive",[])
 if not archive.is_empty():
  var e=archive.back()
  return h.sim.PEOPLE[int(e.partner)] if bit else e.name
 return "Family"

func _nature(h,p):
 h.text("Outline at birth    /    Filled today",685,166,16,SEA)
 var source=int(p.source)
 for i in 3:
  var cy=206+i*53
  var x=511
  h.text(LABELS[i][0],447,cy,17,INK,105)
  h.text(LABELS[i][1],787,cy,17,INK,92)
  h.line(x,cy,x+216,cy,"c7cfbd",5)
  for j in 7:h.dot(x+j*36,cy,5,"aec1ae")
  var old=x+(int(p.base[i])+3)*36
  h.dot(old,cy,14,INK)
  h.dot(old,cy,11,PAPER)
  h.dot(x+(int(p.now[i])+3)*36,cy,9,["e48747","279a89","548abb"][i])
  h.box(847,cy-17,123,34,OAT,11)
  var detail=GUIDE[i][int(p.now[i]>0)] if p.now[i]!=0 else "Balanced"
  if source:detail="From "+_donor(h,(source>>i)&1)
  h.text(detail,908,cy,15,SEA,113)
 var option=preference(h.s,who)
 var hint=option[2].split("  ·  ")[0] if not option.is_empty() else "Free time"
 h.text("At home  ·  "+hint,542,380,19,SEA,283)
 h.text("Shapes autonomous choices",542,405,15,INK,276)
 _button(h,701,361,263,55,"Today's moment","tab",1,GOLD)

func _moments(h,p):
 var away=not present.has(who)
 if not daily_done(h.s,p) and not away:
  var id=scenario(h.s,who,members[who].age)
  var row=ROWS[id]
  h.text(row[0],680,181,25,SEA,555)
  Words.lines(h,row[1],680,237,28,19,INK)
  for i in 2:
   var option=row[i+2]
   var x=398+290*i
   _button(h,x,284,277,82,"","choose",i,MINT if not i else GOLD)
   h.text(option[0],x+138,311,20,INK,256)
   h.text(LABELS[id%3][i]+"  ·  "+PASSIONS[option[1]],x+138,342,16,SEA,249)
  h.text("20 minutes  ·  One decision per person each day",680,400,17,INK,558)
  return
 if p.log.is_empty():
  Words.lines(h,"Away for now. Plan a new moment when everyone is home.",681,280,25,20,SEA)
  return
 var record=p.log[p.log.size()-1-page]
 var story=ROWS[record[1]]
 var choice=story[int(record[2])+2]
 h.text("Day %d   ·   "%record[0]+story[0],680,184,22,SEA,553)
 h.text(choice[0],680,232,21,INK,544)
 Words.lines(h,choice[2],680,285,28,18,INK)
 h.text(reward if page==0 and reward!="" else LABELS[int(record[1])%3][record[2]]+"  ·  "+PASSIONS[choice[1]],680,336,18,SEA)
 if page+1<p.log.size():_button(h,399,367,134,50,"Earlier","earlier",null,MINT)
 if page>0:_button(h,825,367,136,50,"Later","later",null,MINT)
 h.text("Away today" if away else "Another moment tomorrow",680,392,17,INK,278)

func _talents(h,p):
 h.text("Choose a pursuit to practice in Home Life",680,170,19,SEA)
 for i in 3:
  var y=192+i*55
  _button(h,395,y,574,49,"","focus",i,GOLD if int(p.focus)==i else OAT)
  h.text(PASSIONS[i],464,y+24,18,INK,118)
  h.text(HINTS[i],655,y+24,16,INK,229)
  for j in TARGET:h.dot(790+j*19,y+24,7,SEA if p.practice[i]>j else PAPER)
  var badge="Gift" if p.gift==i else ("Learned" if p.practice[i]>=TARGET else "%d / 3"%p.practice[i])
  h.text(badge,910,y+24,17,SEA,104)
 var line="Pass on "+PASSIONS[passed(p)]+"  ·  Master a pursuit to pass it on instead"
 if who.begins_with("c"):line="Family Tree classes give +1 for a gift or learned skill"
 h.text(line,680,377,17,SEA,554)
 h.text("Practice done today" if p.last==h.s.day else "One home practice daily. Moments count too.",680,407,16,INK,564)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,OAT)
 _tree(h)
 h.box(375,16,609,419,PAPER,18)
 for i in 3:
  _button(h,387+i*198,26,190,49,["Personality","Moments","Talents"][i],"tab",i,SEA if tab==i else MINT)
 var p=h.data[who]
 var m=members[who]
 _face(h,who,427,112,60)
 h.text(m.name+"   ·   Age %d"%m.age,556,110,20,INK,190)
 var lineage=PASSIONS[p.gift]+" gift"
 if p.source:lineage+=" from "+_donor(h,int(p.source)&1)
 h.text(lineage,810,110,18,SEA,304)
 h.line(393,148,968,148,OAT,2)
 match tab:
  0:_nature(h,p)
  1:_moments(h,p)
  2:_talents(h,p)

extends "res://scripts/features/lights/pets_book.gd"

const INK="183e48"
const SEA="207268"
const GOLD="ffca65"
const MINT="bee7d9"
const OAT="f2e8d7"
const MILK="fffbef"
const PINK="ffc3ac"
const SKY="c8e6ed"
var hot=[]
var mate=0
var pick=0
var view=""
var candidate=-1
var cues=[]
var progress=0
var shown=true
var hint=""

var diorama=preload("res://scripts/features/lights/town_stage.gd").new()
func mount(_h,g):diorama.mount(g)
func release():diorama.release()

func start(_h):pass
func tick(_h,_dt):pass

func button(h,x,y,w,height,text,op,value=null,color=MINT):
 h.btn(x,y,w,height,text,color,MILK if color==SEA else INK,18)
 hot.append([Rect2(x,y,w,height),op,value])

func input(h,kind,p):
 if kind!="down":return
 for b in hot:
  if b[0].has_point(p):
   hot.clear()
   hint=""
   command(h,b[1],b[2])
   if hint!="":h.toast(hint)
   return

func command(h,op,v):
 var p=litter(h.s)
 match op:
  "mate":mate=v
  "pick":pick=v
  "view":
   view=v
   candidate=-1
   hint=""
  "visit":candidate=v
  "train":
   view="train"
   shown=true
   progress=0
   cues.clear()
   var seed_value=V.Residents.number(h.s,h.s.day*239+int(p.id)*13+int(p.tricks))
   for i in 3+int(p.tricks):
    cues.append(seed_value%3)
    seed_value=seed_value/3
  "hide":shown=false
  "cue":
   if v!=cues[progress]:
    shown=true
    progress=0
    hint="Try again. Watch the order from left to right."
    return
   progress+=1
   if progress==cues.size():
    view=""
    hint=act(h.sim,"trick")
    if hint=="":hint="A little late. Try again tomorrow."
  _:
   hint=act(h.sim,op,v)
   if hint=="":
    hint="You need $24 for the nursery" if op=="pair" and h.s.cash<FEE else "Try again tomorrow"
    return
   view="album" if op=="place" else ""
   candidate=-1

func face(h,x,y,z,k,coat):
 var a=Color(coat)
 var dark=a.darkened(.31)
 var cream="ffeed6"
 h.oval(x,y+z*.98,z*.82,z*.17,"25574625")
 h.box(x-z*.6,y+z*.55,z*1.2,z*.38,SEA,int(z*.16))
 h.dot(x,y+.91*z,z*.14,GOLD)
 for i in [-1,1]:
  if k==1:
   h.poly([Vector2(x+z*i*.96,y-.97*z),Vector2(x+z*i*.87,y),Vector2(x+z*i*.16,y-z*.61)],a)
   h.poly([Vector2(x+z*i*.85,y-.79*z),Vector2(x+z*i*.78,y-.19*z),Vector2(x+z*i*.3,y-z*.55)],PINK)
  else:h.oval(x+z*i*.84,y-.05*z,z*.36,z*.73,dark)
 h.oval(x,y+.04*z,z,z*.79,a)
 h.oval(x,y+.26*z,z*.95,z*.62,a)
 if k==1:
  for i in [-1,0,1]:h.oval(x+.26*z*i,y-z*.57+abs(i)*.05*z,z*.079,z*.16,dark)
 else:h.oval(x,z*-.08+y,.17*z,.62*z,cream)
 for i in [-1,1]:
  var xx=x+i*z*.395
  h.oval(xx,y+.05*z,z*.135,z*.17,"382d35")
  h.dot(xx-.037*z,y-.022*z,.046*z,MILK)
  h.oval(x+i*z*.63,y+.275*z,.144*z,.074*z,"ef9476")
  h.oval(x+i*z*.14,y+.37*z,z*.244,z*.187,cream)
  h.line(x,y+.4*z,x+.088*z*i,y+.451*z,INK,maxf(1.,z*.026))
 h.oval(x,y+.292*z,.127*z,.082*z,INK if k==2 else "b96858")

func scene(h,p,kind):
 h.box(15,14,353,421,"d3ece5",21)
 if diorama.host:diorama.pets(h,self,p,kind)
 else:
  h.dot(298,74,39,"ffdb89")
  for i in 3:
   var x=75+i*96+sin(h.time*.45)*7
   var y=63+(i%2)*41
   h.oval(x,y,35,10,MILK)
   h.dot(x-7,y-8,14,MILK)
   h.dot(x+9,y-7,11,MILK)
  h.oval(193,233,173,74,"b3dba7")
  h.box(15,210,353,225,"bbdfa8",21)
  for i in 6:
   var x=47+i*55
   var y=234+sin(i*1.7)*22
   h.dot(x,y,6,MILK)
   h.dot(x,y,3,GOLD)
 h.box(28,292,327,129,MILK,17)
 if kind==0:
  if not diorama.host:face(h,119,187,65,1,"ef9146")
  if not diorama.host:face(h,258,185,60,2,"ba8557")
  h.text("Meet your best friend",192,329,23,INK,298)
  h.text("Cats and dogs can move in",192,369,17,SEA)
  h.text("even if you live alone.",192,392,17,SEA)
  return
 var raised=not p.is_empty() and age(h.s,p)>=0
 var fur="ef9146" if kind==1 else ("f0d09f" if parent(h.s,kind)=="Cream" else "b88656")
 if not diorama.host:face(h,122,177,71,kind,fur)
 if not diorama.host:face(h,263,178,61,kind,coat(p) if not p.is_empty() else COATS[mate])
 if raised and not diorama.host:face(h,193,222+sin(h.time*3)*3,44,kind,coat(p))
 h.text(parent(h.s,kind)+"  +  "+MATES[kind-1][p.get("mate",mate)],192,321,22,INK,306)
 if raised:
  h.text(name_of(p)+"   ·   "+TRAITS[p.mate],192,354,20,SEA,296)
  h.text("Bond  %d / 100"%p.bond,192,380,16,INK)
  h.box(58,396,268,9,OAT,4)
  h.box(58,396,268*p.bond/100.,9,SEA,4)
 else:
  h.text("One "+("kitten" if kind==1 else "puppy")+"   ·   Two days",192,363,17,SEA)
  h.text("Coat and nature from the guest",192,391,16,INK)

func adoption(h):
 h.text("Pick a companion",684,120,26,INK)
 for i in 2:
  var x=413+284*i
  face(h,x+128,218,63,i+1,["ef9146","ba8557"][i])
  button(h,x,313,256,57,["Adopt Froth","Adopt Chestnut"][i],"adopt",i+1,GOLD if not i else MINT)
 h.text("Adoption is free. Your pet stays in Home Life.",685,399,18,SEA,540)

func pairing(h,kind):
 h.text("Choose a visiting "+("cat" if kind==1 else "dog"),685,116,23,INK)
 for i in 3:
  var x=404+187*i
  var bg=MINT if mate==i else OAT
  button(h,x,146,175,153,"","mate",i,bg)
  face(h,x+87,202,43,kind,COATS[i])
  h.text(MATES[kind-1][i],x+87,263,20,INK)
  h.text(TRAITS[i],x+87,284,15,SEA)
 h.text("A "+TRAITS[mate].to_lower()+" little one will love "+["brushing","snacks","tricks"][mate]+".",685,332,18,SEA,550)
 button(h,411,362,547,53,"Start a family    ·    $24    ·    20 min","pair",mate,GOLD)

func waiting(h,p):
 h.text("Getting ready",686,124,24,INK)
 for i in 3:
  var x=491+i*193
  if i<2:h.line(x,203,x+193,203,OAT,9)
  h.dot(x,203,31,SEA if age(h.s,p)+2>=i else OAT)
  h.text(str(i+1),x,202,21,MILK if age(h.s,p)+2>=i else INK)
  h.text(["Pair up","Wait","Welcome"][i],x,263,18,INK)
 h.text("Due on Day %d. Sleep at home to advance."%(p.start+2),685,320,19,SEA,547)
 if not p.bed:button(h,411,356,547,54,"Sew a blanket   ·   Bonus bond   ·   15 min","bed",null,GOLD)
 else:h.text("Your cozy blanket is ready!",685,383,21,INK)

func naming(h,p):
 h.text("A new "+("kitten" if p.kind==1 else "puppy")+"! Pick a name.",685,130,25,INK)
 for i in NAMES.size():
  button(h,407+i%4*139,183+i/4*71,133,59,NAMES[i],"pick",i,SEA if i==pick else OAT)
 button(h,411,353,546,56,"Welcome "+NAMES[pick],"name",pick,GOLD)

func nursery(h,p):
 var stage=["Newborn","Growing","Junior","Grown"][mini(age(h.s,p),3)]
 h.text(stage+"   ·   Day %d   ·   Tricks %d / 3"%[age(h.s,p)+1,p.tricks],685,114,23,INK,543)
 for i in 3:
  var x=407+184*i
  var done=p[CARE[i]]==h.s.day
  var task=["Feed","Brush","Train"][i]
  var favorite=i==[1,0,2][int(p.mate)]
  var label="Done today" if done else ("Favorite" if favorite else "Care")
  h.box(x,153,176,108,OAT,16)
  h.text(label,x+88,178,16,SEA)
  if not done:button(h,x+6,200,164,53,task+"  %d min"%[10,15,20][i],"train" if i==2 else CARE[i],null,GOLD if favorite else MINT)
  else:h.text(task,x+88,220,18,INK)
 if not ready(h.s,p):
  h.text("Keep growing together",685,318,21,INK)
  h.text("After 3 days, 12 bond and one trick, you can",685,360,17,SEA)
  h.text("keep your pet or meet adoptive families.",685,388,17,SEA)
 else:
  h.text("Stay together or meet potential adopters.",685,312,18,SEA)
  button(h,414,356,545,53,"Meet neighbors","view","homes",GOLD)

func toy(h,x,y,i,z=1.):
 if i==0:
  h.dot(x,y,24*z,"ed805a")
  h.dot(x-6*z,y-8*z,7*z,"ffb49c")
 elif i==1:
  var pts=[]
  for n in 10:pts.append(Vector2(x,y)+Vector2.UP.rotated(n*PI*.2)*(30 if n%2==0 else 14)*z)
  h.poly(pts,GOLD)
 else:
  h.oval(x,y,27*z,17*z,"54a6ad")
  h.poly([Vector2(x+15*z,y),Vector2(x+36*z,y-18*z),Vector2(x+36*z,y+18*z)],"54a6ad")
  h.dot(x-12*z,y-2*z,3.4*z,INK)

func training(h,p):
 h.text(LESSONS[mini(2,p.tricks)]+"   ·   "+("Remember the toys" if shown else "Repeat the order"),684,117,22,INK,529)
 for i in cues.size():
  var x=685+(i-(cues.size()-1)*.5)*91
  h.dot(x,187,37,OAT)
  if shown or progress>i:toy(h,x,187,cues[i])
  else:h.text("?",x,187,25,SEA)
 for i in 3:
  var x=410+185*i
  if not shown:button(h,x,257,175,81,"","cue",i,MINT)
  toy(h,x+87,283,i,.76)
  h.text(TOYS[i],x+87,319,17,INK)
 button(h,410,365,175,48,"Later","view","",OAT)
 if shown:button(h,600,365,357,48,"Ready","hide",null,GOLD)
 else:h.text("%d / %d correct"%[progress,cues.size()],779,389,18,SEA)

func rehome(h,p):
 if candidate>=0:
  h.text("A new home for "+name_of(p)+"?",685,127,24,INK,550)
  h.face(candidate,684,213,109)
  h.text(h.sim.PEOPLE[candidate]+" will keep "+name_of(p)+". This is permanent.",685,300,18,SEA,547)
  button(h,407,354,254,54,"Keep at home","view","",MINT)
  button(h,676,354,282,54,"Move in   ·   30 min","place",candidate,GOLD)
  return
 h.text("Choose a new family",685,130,24,INK)
 var ids=homes(h.s)
 for i in 3:
  var x=409+185*i
  h.face(ids[i],x+87,215,93)
  button(h,x,278,175,48,h.sim.PEOPLE[ids[i]],"visit",ids[i])
 button(h,410,360,546,51,"Keep at home","view","",OAT)

func album(h):
 var rows=h.data.get("album",[])
 if rows.is_empty():
  h.text("No adoptions yet",685,201,24,INK)
  h.text("Your last six placements will appear here.",685,252,18,SEA)
 for i in rows.size():
  var row=rows[i]
  var y=118+i*52
  h.box(403,y-23,562,48,OAT,11)
  face(h,438,y,18,row[1],COATS[row[2]])
  h.text(NAMES[row[3]],508,y,16,INK,80)
  h.face(row[4],591,y,42)
  h.text(h.sim.PEOPLE[row[4]],659,y,16,INK,90)
  h.text("%d tricks   ·   Day %d"%[row[5],row[0]],830,y,16,SEA,210)

func draw(h):
 hot.clear()
 h.box(0,0,1000,450,OAT)
 var p=litter(h.s)
 var kind=p.get("kind",current(h.s))
 scene(h,p,kind)
 h.box(382,14,603,421,MILK,21)
 button(h,404,28,267,49,"Nursery","view","",SEA if view!="album" else MINT)
 button(h,681,28,282,49,"Family album","view","album",SEA if view=="album" else MINT)
 if view=="album":album(h)
 elif view=="train":training(h,p)
 elif view=="homes":rehome(h,p)
 elif not kind:adoption(h)
 elif p.is_empty():pairing(h,kind)
 elif age(h.s,p)<0:waiting(h,p)
 elif p.id<0:naming(h,p)
 else:nursery(h,p)

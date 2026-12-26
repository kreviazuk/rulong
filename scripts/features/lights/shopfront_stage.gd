extends "res://scripts/features/lights/live_stage.gd"
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
const IVORY="fff3d8"
const GOLD="ffbd4c"
const CUP="7cbdbc"
const PEACH="ef9b71"
const RED="d4534b"
const TEAL="227571"
const BARK="75433b"
const INK="28435a"
const LEAF="6ba458"
const WOOD="c88150"
const DECK="ecb474"
const SKY="94d8df"
const SHADES=[TEAL,PEACH,INK,"e68298"]
var team
var current
var departing
var handoff=-1.
var wrap=false
var handed=-1
var incoming=-1
var bought=-1.
var added=0
var chosen=-1
var ready_at=-1.

func model(p,f,item):
 var icon=f.DESIGNS[f.shop] if item==0 else f.ICONS[f.shop][item-1]
 var c=f.COLORS[f.shop] if not item else SHADES[(item+f.shop)%4]
 match icon:
  "cup":
   p.tapered(0,.255,0,.236,.437,c)
   p.tube(0,.489,0,.174,.048,IVORY)
   p.tube(0,.518,0,.146,.012,BARK)
   p.tube(0,.199,0,.222,.058,GOLD)
   for j in 10:p.oval(.218+.096*cos(j*TAU/10),.297+.112*sin(j*TAU/10),0,.034,.036,.043,c)
  "bun":
   for j in 3:
    var x=(j-1)*.15
    p.oval(x,.167+j%2*.174,0,.197,.164,.198,DECK if j!=1 else PEACH)
    for k in 3:p.oval(x+(k-1)*.064,.287+j%2*.174,.066,.015,.031,.063,IVORY,17)
  "jar":
   p.tube(0,.246,0,.203,.447,c)
   p.tube(0,.254,0,.211,.189,IVORY)
   p.tube(0,.491,0,.216,.089,RED)
   p.oval(0,.248,.205,.068,.072,.037,GOLD)
   p.oval(-.044,.29,.213,.051,.019,.031,TEAL,-33)
  "cake":
   p.tube(0,.041,0,.36,.057,IVORY)
   for j in 3:p.tube(0,.12+j*.088,0,.297,.087,c if j%2==0 else IVORY)
   for j in 6:p.oval(.203*cos(j*TAU/6),.386,.203*sin(j*TAU/6),.084,.072,.081,IVORY)
   p.oval(0,.455,0,.092,.127,.102,RED)
  "flowers","pot","plant":
   p.tapered(0,.15,0,.188,.276,c)
   p.tube(0,.273,0,.191,.052,IVORY)
   p.tube(0,.301,0,.169,.012,BARK)
   if icon!="pot":
    for j in 5:
     var k=(j-2)
     p.oval(k*.081,.422,.073*sin(j),.064,.194,.102,LEAF,-k*19)
     if icon=="flowers":p.oval(k*.107,.573+.043*sin(j),.101*sin(j),.087,.087,.087,RED if j%2 else GOLD)
  "toy":
   p.oval(0,.198,0,.174,.216,.17,c)
   p.oval(0,.444,0,.246,.21,.204,c)
   for side in [-1,1]:
    p.oval(side*.193,.569,0,.103,.098,.078,c)
    p.oval(side*.144,.088,.067,.115,.087,.134,c)
    p.oval(side*.097,.446,.194,.026,.031,.019,INK)
   p.oval(0,.371,.181,.091,.064,.034,IVORY)
   p.oval(0,.394,.211,.031,.022,.012,BARK)
  "car","wheel":
   if icon=="car":
    p.b(0,.228,0,.636,.174,.347,c)
    p.b(0,.366,0,.351,.169,.331,SKY)
    p.b(0,.47,0,.37,.041,.351,c)
   for side in [-1,1]:
    var r=.168 if icon=="wheel" else .108
    for z in [-1,1]:
     p.tube(side*.191,r,z*.155,r,.083,INK,0,90)
     p.tube(side*.191,r,z*.173,r*.64,.096,IVORY,0,90)
     p.tube(side*.191,r,z*.2,r*.335,.073,RED,0,90)
  "frame","ticket":
   p.b(0,.276,0,.552,.468,.115,c)
   p.b(0,.276,.064,.461,.39,.068,IVORY)
   if icon=="frame":
    p.b(0,.304,.105,.384,.247,.02,SKY)
    p.oval(-.09,.336,.131,.061,.063,.019,GOLD)
    p.b(0,.228,.138,.317,.083,.017,TEAL)
   else:
    p.tube(-.087,.283,.105,.096,.036,c,0,90)
    for j in 3:p.b(.105,.218+j*.061,.113,.112,.038,.029,INK)
  "cloth":
   for j in 3:
    p.b(0,.098+j*.142,0,.573,.141,.356,[c,IVORY,TEAL][j])
    p.b(0,.12+j*.142,.18,.459,.022,.032,DECK)
  "paw":
   p.b(0,.26,0,.479,.47,.293,c)
   p.b(0,.504,0,.489,.053,.303,GOLD)
   p.oval(0,.212,.153,.116,.079,.041,IVORY)
   for k in 3:p.oval((k-1)*.106,.322+k%2*.046,.151,.038,.045,.027,IVORY)
  _:parcel(p,true,c)

func parcel(p,ribbon,c=TEAL):
 if ribbon:
  p.b(0,.227,0,.555,.402,.448,c)
  p.b(0,.438,0,.586,.087,.493,RED)
  p.b(0,.265,0,.099,.469,.496,GOLD)
  for side in [-1,1]:p.oval(side*.083,.537,0,.118,.055,.049,GOLD,side*28)
 else:
  p.b(0,.257,0,.474,.456,.328,DECK)
  p.b(0,.456,0,.491,.046,.35,WOOD)
  p.oval(0,.27,.179,.102,.092,.023,TEAL)
  for side in [-1,1]:
   p.tube(side*.114,.525,0,.023,.176,BARK)
  p.b(0,.62,0,.274,.046,.043,BARK)

func frame(p,f,style):
 p.b(0,1.682,-1.232,6.6,4.68,.211,"ffebcb")
 for j in 18:p.b((j-8.5)*.35,1.621,-1.104,.32,4.55,.107,"f5d5ab")
 for side in [-1,1]:
  var x=side*1.639
  p.b(x,2.376,-.901,1.452,2.025,.16,BARK)
  p.b(x,2.389,-.808,1.318,1.869,.111,SKY)
  p.b(x,2.34,-.691,.089,1.901,.062,IVORY)
  p.b(x,2.555,-.691,1.34,.088,.06,IVORY)
  p.b(x,1.581,-.649,1.611,.142,.413,WOOD)
  for j in 5:
   p.oval(x+.251*(j-2),1.804+.075*sin(j),-.57,.239,.208,.144,LEAF)
   p.oval(x+.251*(j-2),1.947+.075*sin(j),-.48,.074,.082,.071,RED if j%2 else GOLD)
 for i in 17:
  var x=(i-8)*.338
  var tint=f.U.SEAS[style] if i%2 else IVORY
  p.b(x,3.65,-.61,.337,.143,1.25,tint,0,0,12)
  p.oval(x,3.444,0,.169,.141,.123,tint)

func stock_area(h,f):
 if begin(str(["supply",f.shop]),Rect2(21,121,461,306),"f4cd9e"):
  ortho(3.06,Vector3(0,3.13,10.),Vector3(0,1.53,0))
  var p=painter()
  p.b(0,1.48,-.719,5,4,.163,BARK)
  for j in 17:p.b((j-8)*.295,1.48,-.58,.281,3.64,.116,WOOD)
  for j in 3:p.b(-2.265+j*2.263,1.47,0,.073,3.62,1.132,BARK)
  for j in 2:
   p.b(0,.473+j*1.54,0,5,.141,1.183,DECK)
   p.b(0,.394+j*1.54,.487,5,.071,.132,BARK)
  put("bay",p)
  for j in 4:
   var x=-1.747+j%2*2.292
   var y=2.146-j/2*1.54
   model(p,f,j)
   put(j,p,Vector3(x,y,0))
   p.tube(0,0,0,.387,.075,TEAL)
   put("tray"+str(j),p,Vector3(x,y-.031,0))
   for k in 3:
    p.b(0,0,0,.183,.155,.187,IVORY if k%2 else DECK)
    p.b(0,.011,0,.032,.159,.193,RED)
    put(Vector2i(j,k),p,Vector3(x-.232+k*.229,y-.008,.438))
  finish(p)
 for i in 4:
  var selected=i==f.picked
  nodes[i].rotation.y=.366*sin(h.time*1.787+i)
  nodes[i].scale=Vector3.ONE*(1.31 if selected else 1.046)
  nodes[i].position.y=2.14-i/2*1.54+(.046+.037*sin(h.time*4.) if selected else 0.)
  var count=f.stock(f.store,f.branch,i)
  for j in 3:
   var obj=nodes[Vector2i(i,j)]
   obj.visible=count>j
   var delta=clampf((h.time-bought-j*.084)*2.96,0.,1.)
   obj.position.y=2.16-i/2*1.54+(.67*pow(1.-delta,2.) if i==incoming and j<added else 0.)
 paint(h)
 for i in 4:
  var x=27+i%2*229
  var y=124+i/2*154
  var slot=f.slot_for(f.branch,i)
  var qty=f.stock(f.store,f.branch,i)
  h.box(x+94,y+8,123,104,f.U.GOLD if f.picked==i else IVORY,11)
  h.text(f.goods(f.shop,i)[0],x+155,y+26,17,INK,114)
  h.text("$%d each"%f.retail(f.store,f.branch,f.shop,i),x+155,y+54,16,TEAL,114)
  h.text("%d in stock"%qty,x+155,y+83,16,INK if qty else f.BRICK,118)
  h.box(x,y+115,217,28,TEAL if f.picked==i else BARK,7)
  h.text("Shelf %d"%(slot+1) if slot>=0 else "In storage",x+108,y+129,15,IVORY,206)
  f.hot.append([Rect2(x,y,219,143),"choose",i])

func visitor(h,id):
 var member=team._new_actor(room,{"key":"shopper"+str(id),"id":id,"age":25},[])
 member.yaw=PI
 member.scale=.9
 return member

func walk(person,x,y,pose,t):
 team.animation.clock=t
 team._move(person,{"pose":pose,"x":4.+x*.5,"y":2.369,"target":-1},{},12,.033)
 person.actor.body.position.y+=y

func depart(h,item,kind):
 if scene_key=="" or current==null:return
 handoff=h.time
 wrap=kind==1
 handed=item if kind>=0 else -1
 if departing:departing.actor.body.queue_free()
 departing=current
 current=null

func counter(h,f):
 if begin(str(["sale",f.shop,f.store.style]),Rect2(14,73,526,363)):
  team=Family.new()
  current=null
  departing=null
  handoff=-5.
  chosen=-1
  ortho(3.63,Vector3(0,3.43,10),Vector3(0,1.812,0))
  var p=painter()
  frame(p,f,f.store.style)
  p.b(0,.947,.78,5.373,1.954,1.118,TEAL)
  p.b(0,1.887,.79,5.383,.144,1.383,DECK)
  for j in 22:p.b((j-10.5)*.247,1.02,1.4,.236,1.57,.121,WOOD if j%2 else DECK)
  for j in 3:
   p.b((j-1)*1.6,1.102,1.54,1.53,1.501,.155,IVORY)
   p.b((j-1)*1.6,1.409,1.981,1.456,.128,.982,TEAL)
  put("counter",p)
  for j in 4:
   model(p,f,j)
   put(j,p)
  for j in 2:
   parcel(p,j==1,RED)
   put("bag"+str(j),p)
  finish(p)
 var time=h.time-handoff
 if not f.visitor.is_empty() and (not current or current.id!=f.visitor.who):
  if current:current.actor.body.queue_free()
  current=visitor(h,f.visitor.who)
 if current:
  var arrival=smoothstep(.64,1.48,time)
  walk(current,(1.-arrival)*3.58,1.614,"walk" if arrival<1. else "talk",h.time)
 if departing:
  var leave=smoothstep(.61,1.56,time)
  walk(departing,-3.62*leave,1.614,"walk" if leave>0 else "listen",h.time)
  if leave>=1.:
   departing.actor.body.queue_free()
   departing=null
 if chosen!=f.picked:
  chosen=f.picked
  ready_at=h.time
 var y=1.496
 for j in 4:
  var slot=f.slot_for(f.branch,j)
  nodes[j].visible=slot>=0 and f.stock(f.store,f.branch,j)>0
  if slot<0:continue
  nodes[j].scale=Vector3.ONE*1.184
  nodes[j].position=Vector3((slot-1)*1.6,y,1.953)
  nodes[j].rotation.y=.34*sin(h.time*1.75+j)
  if j==chosen:nodes[j].position.y+=.108*smoothstep(0.,.15,h.time-ready_at)
  if f.moving and j==chosen and rect.has_point(f.pointer):
   nodes[j].position=Vector3((f.pointer.x-277.)*.01,1.883+(254.5-f.pointer.y)*.01013,2.528)
  if j==handed and time<.37:
   var amount=smoothstep(0.,.37,time)
   nodes[j].visible=true
   nodes[j].position=nodes[j].position.lerp(Vector3(0,1.966,.69),amount)
   nodes[j].position.y+=.277*sin(PI*amount)
 for i in 2:
  var obj=nodes["bag"+str(i)]
  obj.visible=handed>=0 and time>.32 and time<1.55 and i==int(wrap)
  if not obj.visible:continue
  obj.scale=Vector3.ONE*(.25+.85*smoothstep(.32,.57,time))
  obj.position=Vector3(-3.62*smoothstep(.61,1.56,time),1.989+.11*sin(time*6.),.644)
  obj.rotation.y=.26*sin(h.time*3.)
 paint(h)
 for j in 3:
  var item=int(f.branch.shelf[j])
  var x=42+j*160
  var qty=f.stock(f.store,f.branch,item)
  h.box(x,208,150,33,f.U.GOLD if item==f.picked else IVORY,8)
  h.text(f.goods(f.shop,item)[0],x+75,224,17,INK,141)
  if not qty:h.text("Empty",x+75,277,18,f.BRICK,137)
  h.box(x+3,316,144,36,f.MINT if qty else "f4bba9",10)
  h.text("$%d   ·   %d left"%[f.retail(f.store,f.branch,f.shop,item),qty],x+75,334,17,INK,134)
  if f.visitor:f.hot.append([Rect2(x,182,150,177),"pick",item])
 var fee=f.overhead(h.s,f.shop)
 var label="Next sale includes $%d in wages and ads"%fee if fee else "Gift orders earn $3 extra with wrapping"
 h.box(25,376,504,48,INK,12)
 h.text(f.receipt if f.receipt else label,277,400,18,IVORY,486)

func shop(h,f,field,style):
 if begin(str(["front",field,f.shop,style]),field,SKY):
  ortho(4.02,Vector3(2.86,3.75,10.),Vector3(0,1.15,0))
  var p=painter()
  p.b(0,-.113,0,16,.211,16,"91ba78")
  p.b(0,.001,1.622,3.,.04,2.,DECK)
  p.b(0,1.21,0,3.86,2.424,2.086,"eed3a7")
  p.b(0,2.55,0,4.,.281,2.326,f.U.SEAS[style])
  p.b(0,1.,1.094,.822,2.011,.183,BARK)
  p.b(0,1.25,1.204,.64,1.218,.061,SKY)
  for side in [-1,1]:
   p.b(side*1.155,1.046,1.071,1.23,1.228,.094,IVORY)
   p.b(side*1.155,1.053,1.137,1.074,1.081,.064,TEAL)
   p.b(side*1.155,1.053,1.18,.099,1.169,.046,IVORY)
   p.b(side*1.156,.467,1.248,1.246,.093,.351,WOOD)
   for j in 5:p.oval(side*1.13+(j-2)*.208,.597,1.241,.168,.179,.134,LEAF if j%2 else RED)
  for j in 17:
   var tone=f.U.SEAS[style] if j%2==0 else IVORY
   var x=(j-8)*.24
   p.b(x,2.169,1.31,.241,.112,.974,tone,0,0,16)
   p.oval(x,2.004,1.726,.123,.162,.119,tone)
  put("shop",p)
  finish(p)
 paint(h)

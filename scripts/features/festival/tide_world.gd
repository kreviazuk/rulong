extends "res://scripts/features/lights/live_stage.gd"
const Marina=preload("res://scripts/features/lights/models/marina.gd")
const GOLD="ffbf46"
const MILK="fff3dc"
const OCEAN="204c62"
const TONES=["efad84","eb6342","ff7253","ff803f","5188d5","825add","bd84d1","ffc64d"]

func beach(p,g):
 ortho(9.,Vector3(0,24,14))
 p.b(0,-.17,0,16,.275,14,"efcc91")
 p.b(0,-.022,-4.4,16,.08,1.84,"4db6c3")
 for j in 26:
  var x=-7.5+j*.602
  p.oval(x,.011,-3.93+sin(j)*.159,.63,.044,.392,"fff8cd")
  p.oval(x,.033,-4.131+sin(j)*.139,.628,.054,.493,"7edae1")
 for i in 164:
  var x=posmod(i*109,149)*.1-7.41
  var z=posmod(i*i*31,90)*.1-3.471
  p.oval(x,.015,z,.046,.026,.029,"c09a6c" if i%2 else "fff2cf")
 put("sand",p)
 for i in g.spots.size():
  var s=g.spots[i]
  var pos=Vector3((s.pos.x-370.)*.02,0.,(s.pos.y-225.)*.02315)
  p.oval(0,.009,0,.891,.039,.758,"c99164")
  p.oval(0,.036,0,.811,.044,.694,"dcad7c")
  put("dug"+str(i),p,pos)
  if s.id in [0,1,6]:
   p.oval(.07,.117,.131,.73,.183,.529,"746762")
   p.oval(-.058,.286,-.032,.713,.379,.55,"b3a28a")
   p.oval(-.119,.574,-.05,.434,.098,.313,"cfbca2")
   p.oval(.437,.177,.357,.273,.141,.218,"958772")
   for j in 3:p.oval(.195+j*.113,.55-j*.057,.334,.054,.058,.05,MILK)
  else:
   p.oval(0,.072,0,.923,.037,.771,"fff3d0")
   p.oval(0,.082,0,.862,.052,.704,"419ea8")
   p.oval(0,.133,0,.793,.033,.62,"76d3cc")
   p.oval(0,.159,0,.36,.031,.167,"327f94")
   p.oval(-.357,.164,0,.133,.024,.159,"327f94")
   for j in 3:p.oval(.26+j*.088,.185,.26-.162*j,.058,.024,.046,MILK)
  put(i,p,pos)
  if s.id>=5:
   for j in 4:p.oval(0,.091,0,.043,.181,.039,"ffe074",45*j)
   p.oval(0,.11,0,.123,.12,.11,"fff3ba")
   put("shine"+str(i),p,pos+Vector3(.456,.45,-.231))
 p.oval(0,.037,0,1.033,.03,.982,GOLD)
 put("selected",p)

func animal(p,i,baby):
 var tone=GOLD if baby else TONES[i]
 match i:
  0,6:
   p.oval(0,-.114,0,.593,.263,.269,tone)
   for j in 7:
    var a=j*.43-1.29
    p.oval(sin(a)*.264,.02+cos(a)*.119,0,.127,.384,.15,tone,-rad_to_deg(a))
    p.oval(sin(a)*.226,.046+cos(a)*.094,.144,.026,.297,.025,MILK,-rad_to_deg(a))
   if i==6:p.oval(0,-.047,.285,.236,.236,.236,"fff6fd")
  1:
   p.oval(-.186,.024,-.08,.471,.467,.334,"b97046" if not baby else GOLD)
   for j in 3:p.oval(-.235,.043,.14+j*.071,.346-j*.115,.346-j*.115,.14,"eeae68" if j%2==0 else "a5673e")
   p.oval(.286,-.102,.122,.325,.275,.233,tone)
   for side in [-1,1]:
    p.oval(.281+.186*side,.106,.196,.065,.098,.057,OCEAN)
    p.oval(.27+.361*side,-.136,.15,.107,.135,.113,tone)
   for j in 4:p.oval(-.11+j*.142,-.356,.086,.058,.131,.099,tone)
  2:
   for j in 5:
    var a=j*TAU/5.
    p.oval(sin(a)*.328,cos(a)*.328,0,.142,.337,.092,tone,-rad_to_deg(a))
    p.oval(sin(a)*.464,cos(a)*.464,.071,.039,.047,.039,MILK)
   p.oval(0,0,0,.302,.33,.176,tone)
  3,4,5:
   Marina.fish(p,tone,GOLD if not baby else "fff1cc")
   if i==5:
    p.oval(-.357,.402,0,.032,.258,.035,tone,36)
    p.oval(-.516,.621,0,.101,.099,.087,"ffef7a")
   elif i==3:
    for j in 2:p.oval(-.37+j*.395,0,.015,.063,.31,.253,MILK)
  7:
   p.oval(-.092,.302,0,.233,.229,.154,tone)
   p.oval(-.301,.203,0,.232,.077,.072,tone)
   p.oval(.08,-.043,0,.19,.352,.151,tone,12)
   p.oval(.276,.024,-.059,.117,.173,.059,"ff8a51",-31)
   p.oval(-.126,.352,.132,.04,.051,.041,OCEAN)
   for j in 11:p.oval(.253-.205*cos(j*.477),-.306-.207*sin(j*.477),0,.079,.078,.069,tone)

func tank(p,theme):
 ortho(9.,Vector3(0,1.,10.))
 var reef=["e38271","5bba91","c08fdb"][theme]
 p.b(0,-3.309,0,16,.911,12,"eabe83")
 p.b(0,-1.913,-3.37,16,4.786,.419,["247e97","216967","2e4881"][theme])
 for i in 24:
  var x=i*.674-7.5
  p.oval(x,-2.809,.603,.512,.269,.86,"f5d29e")
  for j in 4:
   var angle=sin(i*6.+j*1.823)
   p.oval(x+.102*j,-2.525+j*(.162+.119*angle),-1.14,.121,.479,.123,reef if i%2 else "339987",angle*24)
 put("reef",p)
 Marina.boat(p)
 var wreck=put("wreck",p)
 wreck.rotation=Vector3(.127,.14,-.205)
 wreck.scale=Vector3.ONE*.64
 for i in 8:
  for baby in [false,true]:
   animal(p,i,baby)
   put(i+int(baby)*8,p)
 p.oval(0,0,0,.046,.046,.046,"bcf7f4")
 put("bubble",p).visible=false
 for i in 28:copy("bubble"+str(i),"bubble")

func render(h,g):
 var home=g.mode=="tank"
 var theme=int(h.data.theme)
 var field=Rect2(0,0,740,450)
 if begin([g.mode,theme],field,["46bed5","50bca5","385d99"][theme]):
  var p=painter()
  if home:tank(p,theme)
  else:beach(p,g)
  finish(p)
 h.box(0,0,1000,450,"164457")
 if home:
  nodes.wreck.position=Vector3((g.decor.x-370.)*.02,(225.-g.decor.y)*.0201,-.39)
  for j in 28:
   var b=nodes["bubble"+str(j)]
   b.position=Vector3(-7.224+posmod(j*101,145)*.1+sin(h.time+j)*.11,-2.61+fposmod(h.time*(.5+(j%5)*.079)+j*1.371,7.47),-.511)
   b.scale=Vector3.ONE*(.57+(j%4)*.287)
  for i in 8:
   var pos=g.Art.at(h,i,g.bite)
   var turn=1 if cos(i+h.time*(.52+i*.083))>=0 else -1
   for n in 2:
    var fish=nodes[i+n*8]
    fish.visible=h.data.counts[i]>n and (not n or h.data.meals>=3)
    if not fish.visible:continue
    fish.position=Vector3((pos.x-370-n*turn*41)*.02,(225-pos.y-13*n)*.0201+.086,.83+.36*sin(i+h.time*.96))
    fish.rotation=Vector3(.082*sin(h.time),.231*sin(i+h.time*3.),.145*sin(i+h.time*1.57))
    var size=(.848 if i in [3,4,5] else 1.08)*(.536 if n else 1.)
    fish.scale=Vector3(size*(turn if i==1 else -turn),size,size)
 else:
  nodes.selected.visible=g.selected>=0
  for i in g.spots.size():
   var open=g.spots[i].open
   nodes[i].visible=not open
   nodes["dug"+str(i)].visible=open
   if i==g.selected:
    nodes.selected.position=nodes[i].position
    nodes[i].position.y=.163+sin(h.time*3)*.059
   else:nodes[i].position.y=0.
   if nodes.has("shine"+str(i)):
    var point=nodes["shine"+str(i)]
    point.visible=not open
    point.scale=Vector3.ONE*(1.09+.288*sin(h.time*4+i))
 paint(h)
 if home:
  if h.time-g.bite<2.2:
   for j in 13:h.dot(317+posmod(j*89,130),10+(h.time-g.bite)*(64+j*4),3,"ffde88")
  if h.time-g.shine<2.:
   for j in 15:h.text("★",75+j*41,145+j%3*20-(h.time-g.shine)*54,20,"ffdf86")
  h.box(0,389,740,61,"163f58")
  h.text("My underwater home",133,33,22,"fffadd")

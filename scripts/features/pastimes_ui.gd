extends RefCounted

const C="screen/pastimes/"
const PAPER=Color("fffaf0")
const NIGHT=Color("143a50")
const LEAF=Color("277957")
const BLUE=Color("155378")
const DARK=Color("2e303b")
const TINT=[Color("b6e3ed"),Color("cfedc4"),Color("ddcff4"),Color("f7dbb6")]
const TITLE=["White Beach Fishing","Maple Park Garden","Sing to the Beat","My Dog"]
const SUB=["Shore fishing","Community garden","Sing along","Puppy pals"]

static func oval(g,p,rx,ry,color,angle=0.):
 g.ui.draw_set_transform(g.origin+p,angle,Vector2(float(rx)/ry,1.))
 g.ui.draw_circle(Vector2.ZERO,ry,color,true,-1,true)
 g.ui.draw_set_transform(Vector2.ZERO)

static func fish(g,p,i):
 var tint=[Color("6a99b3"),Color("e26a5c"),Color("407f75"),Color("306395")][i]
 oval(g,p+Vector2(-35,-6),14,6,tint,.67)
 oval(g,p+Vector2(-35,6),14,6,tint,-.67)
 oval(g,p+Vector2(-7,-13),14,6,tint,.38)
 oval(g,p,30,17,tint)
 oval(g,p+Vector2(2,9),22,6,Color("ffffffaa"))
 oval(g,p+Vector2(17,-3),5,5,PAPER)
 oval(g,p+Vector2(18,-3),3,3,NIGHT)
 for j in 3:oval(g,p+Vector2(-17+j*8,-2),2,4,Color("ffd474"),.26)

static func sprout(g,p,crop,scale):
 var root=p+Vector2.UP*27*scale
 g.ui.draw_line(g.origin+p,g.origin+root,LEAF,5.*scale,true)
 for side in [-1,1]:
  oval(g,root+Vector2(side*10,-5)*scale,16*scale,7*scale,LEAF if side==1 else Color("57aa66"),side*-.59)
 if crop==-1:return
 if crop==2:
  for i in [-1,1,0]:oval(g,p+Vector2(i*13,-9)*scale,14*scale,18*scale,g.GOLD if i==0 else Color("ef8b31"))
 else:
  if crop==0:oval(g,p,13*scale,18*scale,PAPER)
  oval(g,p+Vector2.UP*10*scale,(17+crop*4)*scale,18*scale,Color("e25568") if crop==0 else Color("e44928"))
  oval(g,p+Vector2(-6,-18)*scale,5*scale,3*scale,Color("ffffff95"),-.36)

static func puppy(g,p,i):
 var fur=[Color("c87536"),Color("ffe3a9")][i]
 var ear=[Color("80432c"),Color("c79350")][i]
 oval(g,p+Vector2(0,31),25,8,g.TEAL)
 oval(g,p,39,35,fur)
 for s in [-1,1]:
  oval(g,p+Vector2(s*33,-9),13,23,ear,-s*.47)
  oval(g,p+Vector2(s*16,-2),4,6,DARK)
  oval(g,p+Vector2(s*16+1,-4),1.5,1.5,PAPER)
  oval(g,p+Vector2(s*22,8),5,2,Color("ed9770"))
 oval(g,p+Vector2(0,16),16,12,PAPER)
 oval(g,p+Vector2(0,11),6,4,DARK)
 oval(g,p+Vector2(0,24),4,6,Color("da515b"))

static func mic(g,p):
 for i in 9:
  var len=8.+absf(sin(g.time*3.+i*1.7))*29.
  g.ui.draw_line(g.origin+p+Vector2((i-4)*10,-len),g.origin+p+Vector2((i-4)*10,len),Color("9475bc"),4.,true)
 g.ui.draw_line(g.origin+p+Vector2(-21,31),g.origin+p+Vector2(9,-14),NIGHT,14,true)
 oval(g,p+Vector2(9,-14),19,19,PAPER)
 oval(g,p+Vector2(9,-14),15,15,Color("e66074"))
 oval(g,p+Vector2(4,-20),6,3,PAPER,-.42)

static func illustration(g,p,i,f):
 match i:
  0:fish(g,p,1)
  1:sprout(g,p+Vector2(0,20),2,1.28)
  2:mic(g,p)
  3:puppy(g,p,int(f.read(g.s).get("dog",{}).get("id",f.dog)))

static func draw(g,f):
 var c=g.venues.coast
 if c.active:
  var stage=c.home.stage if c.mode=="home" else c.stage
  if is_instance_valid(stage):g.ui.draw_texture_rect(stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 var i=f.KEYS.find(f.mode)
 var r=f.read(g.s)
 if i<0:
  g.panel(926,466,"Hobbies")
  g.button(553,12,286,46,"White Beach  ·  Marine Guide",C+"dive",g.MINT,"book",18)
  var pet=r.get("dog",{})
  var summaries=[
   "Caught %d    ·    Guide %d / 4"%[r.get("landed",0),r.get("fish",{}).size()],
   "Planted %d / 3    ·    Harvests %d"%[r.get("plots",{}).size(),r.get("harvests",0)],
   "Best %d / 6    ·    Songs %d"%[r.get("best",0),r.get("rounds",0)],
   "Adopt a companion" if pet.is_empty() else "%s    ·    Bond %d"%[f.DOGS[pet.id],pet.bond]]
  for j in 4:
   var x=20+(j%2)*448
   var y=73+(j/2)*161
   var box=g.rect(x,y,436,148)
   g.card(box,TINT[j],18,3)
   oval(g,Vector2(x+73,y+74),55,55,Color("ffffff8c"))
   illustration(g,Vector2(x+73,y+74),j,f)
   g.txt(SUB[j],x+146,y+33,17,g.SLATE)
   g.txt(TITLE[j],x+146,y+70,23,g.INK)
   g.txt(summaries[j],x+146,y+111,17,g.SLATE,0,260)
   g.txt("→",x+402,y+66,23,g.INK,1,43)
   g.hit(box,C+f.KEYS[j])
  g.txt("Cook your catch at home. For chess or mahjong, visit Harbor Inn.",23,424,17,g.SLATE)
  g.button(710,398,195,49,"My Life",C+"back",g.MINT,"",17)
  return
 g.panel(926,466,TITLE[i]+"   /   "+SUB[i])
 g.txt(g.sim.day_label()+"   "+g.sim.time_label(),842,34,17,g.SLATE,2,280)
 var words=[" ".join(f.VERSES[f.verse]),f.TRANSLATIONS[f.verse]] if i==2 else f.LINES[i]
 g.card(g.rect(20,70,884,66),g.NAVY,16,1)
 g.txt(words[0],40,103,20,g.WHITE,0,432)
 g.txt(words[1],491,103,17,g.MINT,0,323)
 if not f.fishing and not f.singing:g.button(831,79,58,48,"",C+"listen",g.GOLD,"sound")
 if i<2 and not f.location(g,f.mode):
  g.card(g.rect(20,150,884,222),TINT[i],17)
  illustration(g,Vector2(174,263),i,f)
  g.txt("Reel in when a fish bites. Cook your catch at home." if i==0 else "Plant and water your crops. Check on them after a night's sleep.",290,220,21,g.INK,0,574)
  g.txt("At White Beach, tap Fishing & Snorkeling." if i==0 else "At Maple Park, tap Tend garden.",290,277,18,g.SLATE)
  g.button(21,386,286,59,"Back",C+"back",g.PAPER)
  g.button(322,386,582,59,"Go to White Beach" if i==0 else "Go to Maple Park",C+"go",g.GOLD,"compass")
  return
 match i:
  0:fishing(g,f,r)
  1:garden(g,f,r)
  2:song(g,f,r)
  3:pet(g,f,r)

static func fishing(g,f,r):
 g.card(g.rect(20,148,884,147),Color("96dce4"),16,1)
 f.stage.fishing(g,f)
 if g.experiences.outdoor.can_dive(g):g.button(172,160,171,45,g.experiences.outdoor.ROV.entry_label(g),C+"rov:station",g.NAVY,"",17,true)
 var bite=f.fishing and f.timer>=f.bite
 var note=f.note
 if f.fishing:note="A bite! Reel in now!" if bite else "Watch for the float to sink…"
 if note=="":note="10 min per cast. Each fish adds 1 ingredient."
 g.txt(note,369,208,21,BLUE,0,510)
 g.txt("Timing decides the fish    ·    Caught %d / %d"%[r.get("landed",0),r.get("casts",0)],369,254,17,g.INK,0,510)
 for i in 4:
  var x=20+i*223
  var n=r.get("fish",{}).get(str(i),0)
  g.card(g.rect(x,305,215,69),g.PAPER,12,2)
  fish(g,Vector2(x+57,340),i)
  g.txt(f.FISH[i],x+100,326,17,g.INK)
  g.txt("Not caught" if n==0 else "Longest %d cm"%n,x+100,352,15,g.SLATE)
 g.button(21,388,245,58,"Pack up",C+"back",g.PALE)
 if f.fishing:
  g.button(280,388,624,58,"Reel in!" if bite else "Reel in",C+"pull",g.GOLD if bite else g.MINT)
 else:
  g.button(280,388,206,58,"Snorkeling",C+"dive",g.MINT,"compass")
  g.button(500,388,187,58,"Tide Pools",C+"tide",g.PAPER)
  g.button(701,388,203,58,"Cast",C+"cast",g.GOLD)

static func garden(g,f,r):
 var selected=r.get("plots",{}).get(str(f.plot))
 for i in 3:
  var b=r.get("plots",{}).get(str(i))
  var x=20+i*298
  var box=g.rect(x,146,287,173)
  g.card(box,TINT[1] if i==f.plot else g.PAPER,17,2,g.TEAL if i==f.plot else g.PALE,3)
  var ready=b!=null and b.count>b.crop and b.water<g.s.day
  var wet=b!=null and b.water==g.s.day
  var title="Empty" if b==null else f.CROPS[b.crop]+"   ·   Water %d/%d"%[b.count,b.crop+1]
  g.txt(title,x+144,267,18,g.INK,1)
  var hint="Plant here" if b==null else ("Ready to harvest" if ready else ("Watered today" if wet else "Needs water"))
  g.txt(hint,x+144,295,16,g.TEAL,1)
  g.hit(box,C+"bed:"+str(i))
 f.stage.garden(g,f,r)
 for i in 3:
  g.txt("0%d"%(i+1),38+i*298,168,16,g.TEAL)
  if not r.get("plots",{}).has(str(i)):g.txt("+",164+i*298,194,28,g.SLATE,1)
 g.txt(f.note if f.note!="" else "Water once a day. Crops ripen the day after the last watering. Each action takes 5 min.",462,350,17,g.SLATE,1,859)
 g.button(20,386,192,60,"Leave garden",C+"back",g.PALE)
 if selected==null:
  for i in 3:g.button(225+i*230,386,219,60,"Plant %s · %d days"%( [f.CROPS[i],i+1] ),C+"seed:"+str(i),g.GOLD,"",17)
 elif selected.water==g.s.day:g.txt("Try tomorrow",563,416,19,g.TEAL,1)
 elif selected.count<=selected.crop:g.button(225,386,679,60,"Water",C+"water",g.MINT)
 else:g.button(225,386,679,60,"Harvest    ·    Food +%d"%(selected.crop+1),C+"pick",g.GOLD)

static func song(g,f,r):
 g.card(g.rect(20,148,884,167),Color("49396b"),17)
 f.stage.song(g,f)
 var beat=f.timer/f.BEAT-2
 for i in 6:
  var x=119+i*136
  var live=f.singing and absf(beat-i)<.23/f.BEAT
  g.txt(f.VERSES[f.verse][i],x,242,23,g.NAVY if live or i in f.hits else PAPER,1,114)
  if i in f.hits:g.txt("✓",x,295,18,g.MINT,1)
 if f.singing:
  var x=119+136*beat
  if x<50:g.txt("Ready   %d"%ceili(-beat),462,181,18,g.GOLD,1)
 else:g.txt("Sing and tap when the gold dot arrives    ·    Best %d / 6"%r.get("best",0),462,181,17,g.WHITE,1)
 var text="每词点一次，连点会漏拍。命中 3 次记为练习。只检测点击，不录音。" if g.language.chinese else "Tap once per word. Extra taps lose the beat. Hit 3 to practice. No audio recording."
 if f.singing and f.timer<f.feedback_until:
  var cues={"clean":["Perfect!","正中节拍！"],"good":["On beat","跟上了"],"early":["Too early","早了半步"],"late":["Too late","晚了半步"],"repeat":["Extra tap · wait for the next word","重复点击 · 等下一个词"]}
  text=cues[f.beat_feedback][int(g.language.chinese)]
 if f.note!="":g.txt(f.note,462,350,17,g.INK,1,861)
 else:g.raw_txt(text,462,350,17,g.INK,1,861)
 g.button(20,386,190,60,"Back",C+"back",g.PALE)
 if not f.singing:g.button(223,386,206,60,"Next line",C+"verse",g.MINT)
 g.button(223 if f.singing else 442,386,681 if f.singing else 462,60,"Tap the beat  ·  %d / 6"%f.hits.size() if f.singing else "Sing   ·   8 min",C+("beat" if f.singing else "sing"),g.GOLD)

static func pet(g,f,r):
 var dog=r.get("dog")
 var index=f.dog if dog==null else int(dog.id)
 g.card(g.rect(20,148,884,176),TINT[3],16)
 f.stage.puppy(g,index)
 g.txt(f.DOGS[index],237,190,25,g.INK)
 if dog==null:
  g.txt("Chestnut pup    ·    Loves chasing waves" if index==0 else "Cream pup    ·    Loves grassy fields",237,237,20,g.INK)
  g.txt("Adopt one for free. Your choice is permanent.",237,279,17,g.SLATE)
  g.button(20,386,208,60,"Back",C+"back",g.PALE)
  g.button(242,386,256,60,"See other pup",C+"switch",g.PAPER)
  g.button(510,386,394,60,"Adopt"+f.DOGS[index],C+"adopt",g.GOLD)
 else:
  g.txt("Bond   %d / 100"%dog.bond,861,192,20,g.INK,2)
  g.bar(237,218,624,dog.bond/100.)
  var d=dog.meters if dog.log==g.s.day else 0.
  g.txt("Walk today    %d / 50 m"%floori(d),237,267,18,g.INK)
  g.txt("Done" if d>=50 else "Walk or jog. Cycling pauses progress.",861,267,17,g.SLATE,2)
  for i in 2:
   var k=["feed","pat"][i]
   var done=dog[k]==g.s.day
   var title=(["Fed","Petted"][i] if done else ["Feed","Pet"][i])
   g.button(223+i*196,386,186,60,title,C+k if not done else "",g.PALE if done else g.MINT)
  g.button(20,386,192,60,"Back",C+"back",g.PAPER)
  g.button(615,386,289,60,"Wait at home" if dog.follow else "Go out together",C+"follow",g.GOLD)
 g.txt(f.note if f.note!="" else "Grow closer each day with food, pats and walks.",462,353,17,g.SLATE,1,852)

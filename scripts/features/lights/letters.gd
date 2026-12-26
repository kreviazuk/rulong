extends "res://scripts/features/lights/outing_panel.gd"
const NIGHT="204b5e"
const SAGE="85b8a8"
const CREAM="fbf2df"
const BERRY="b95047"
const SKY="cfe9e4"
const TALES=[
 {"t":"One Minute Late","p1":"Arthur misses the eight o'clock tram. A basket of","p2":"peaches rolls down the hill towards his shoes.",
  "o":["Walk Mrs. Lin home","Hail a cab"],
  "n":[["Arthur carries the basket up two flights of stairs.","He reaches work late with a peach in his pocket."],["Arthur helps Mrs. Lin into a yellow cab. He catches","the last peach just before it rolls under the wheel."]],
  "d":[["A jar of peach jam arrives with a note from Mrs. Lin.","'That tram broke down on the bridge anyway.'"],["The driver delivers a scarf that Mrs. Lin knitted.","The receipt says 'Paid in smiles.'"]]},
 {"t":"Room 404","p1":"Harbor Inn has three floors. Your key says 404.","p2":"Behind a pile of towels you spot a narrow stair.",
  "o":["Climb up and knock","Leave the key"],
  "n":[["In a rooftop greenhouse, lost umbrellas bloom","among lanterns. A little blue kettle boils."],["You set the key beside the guest book. When you","look again, a pressed clover lies in its place."]],
  "d":[["At breakfast the innkeeper hands you a silver pen.","You lost it three winters ago. It has fresh ink."],["Someone pushed a note under your door. 'We had","a quiet guest in 404. Thank you for our secret.'"]]},
 {"t":"Thirty Years Unsent","p1":"A letter from thirty years ago lies behind a postbox.","p2":"It still smells of lavender. Clara lives nearby.",
  "o":["Hand it to Clara","Slip it under the door"],
  "n":[["Clara reads the apology over rising dough. She laughs","through tears and dusts flour across your sleeve."],["You slide the envelope beneath the bakery door.","A kettle whistles inside. Then you hear a laugh."]],
  "d":[["Clara leaves a loaf on your step. Its wrapper says","'I have been waiting thirty years to bake this.'"],["The bakery chalkboard reads 'Free jam tarts today!","An old friend finally wrote back.'"]]},
 {"t":"Two Homes for One Cat","p1":"The bookshop calls him Captain. The tailor calls","p2":"him Duchess. Both think they feed him first.",
  "o":["Invite both to tea","Keep the secret"],
  "n":[["Both guests arrive with sardines. They start to laugh","as the cat settles into the sunniest chair."],["You wink at the cat. He nods like a mayor,","then heads east in search of a third breakfast."]],
  "d":[["The new collar reads 'Captain Duchess'. The two","shopkeepers take turns feeding him by the window."],["Two mice sit on your mat. One is sewn from tweed.","The other is folded from a page of poetry."]]},
 {"t":"The Slow Clock","p1":"Bram keeps his clock an hour slow so people","p2":"who rush past his shop might catch the sunset.",
  "o":["Set it right","Leave it slow"],
  "n":[["You turn the minute hand. Three commuters catch","the early bus. The street suddenly feels empty."],["You put away your wrench. Three strangers share","a fig tart as golden light floods the cobbles."]],
  "d":[["Bram hangs up a second clock for 'Sunset Time'.","At dusk, a crowd gathers to hear both bells."],["Someone paints 'The Late Hour' under the clock.","Two people from yesterday are back for a picnic."]]},
 {"t":"The Broke Tycoon","p1":"His shipping company is gone. Mr. Vance now","p2":"sells lemonade for fifty cents a glass.",
  "o":["Buy a pitcher","Share a recipe"],
  "n":[["He pours with a flourish and soaks his shirt.","You both laugh until you have to sit down."],["You explain your trick with mint and ginger.","He writes it down in a gold leather ledger."]],
  "d":[["A crooked sign reads 'Vance & Friends'. By noon,","the jug is empty and the tip jar is full."],["A crate of fresh lemons arrives with a note.","'Your first dividend, picked at sunrise.'"]]},
 {"t":"Ten Years Later","p1":"You find a postcard in your own handwriting.","p2":"It is dated ten years from now. 'Walk tonight.'",
  "o":["Write a reply","Take the walk"],
  "n":[["You list three things you hope you still love.","Warm bread, rain on a tin roof and slow mornings."],["At the harbor, little paper boats drift out to sea.","Each carries a tiny light. You count ten."]],
  "d":[["There is a maple leaf where you left your note.","In the margin, 'All three. Especially the bread.'"],["A faded ferry ticket sits in your pocket.","On the back, 'Same time next year?'"]]}
]
var page=0
var sel=0
var branch=0
var mode=0

func ensure(h):
 if h.data.is_empty():
  h.data.merge({"end":[0,0,0,0,0,0,0],"wait":[-1,-1,-1,-1,-1,-1,-1],"due":[0,0,0,0,0,0,0],"day":0,"cnt":0})

var diorama=preload("res://scripts/features/lights/town_stage.gd").new()
func mount(_h,g):diorama.mount(g)
func release():diorama.release()

func start(h):
 ensure(h)
 page=0
 sel=0
 branch=0
 mode=0

func back(_h):
 hot.clear()
 if page>0:
  page-=1
  return true
 return false

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=5 or not Num.integer(d.get("day"),0,s.day) or not Num.integer(d.get("cnt"),0,3):return false
 if (d.day==0)!=(d.cnt==0):return false
 for k in ["end","wait","due"]:
  if not d.get(k) is Array or d[k].size()!=7:return false
 var active={}
 var total=0
 for i in 7:
  if not Num.integer(d.end[i],0,3) or not Num.integer(d.wait[i],-1,1):return false
  var w=int(d.wait[i])
  var m=int(d.end[i])
  total+=(m&1)+((m>>1)&1)
  if w==-1:
   if not Num.integer(d.due[i],0,0):return false
  else:
   if m&(1<<w) or not Num.integer(d.due[i],2,d.day+1):return false
   var when=int(d.due[i])-1
   active[when]=active.get(when,0)+1
   if active[when]>3:return false
   total+=1
 if d.day==s.day and active.get(int(d.day),0)!=d.cnt:return false
 return total>=d.cnt and total<=maxi(0,int(d.day)-1)*3+int(d.cnt)

func act(h,op,v):
 ensure(h)
 if op=="home":
  page=0
  return
 if op=="story":
  if v==null or not Num.integer(v,0,6):
   return
  sel=int(v)
  page=1
  return
 if op=="peek":
  var pw=int(h.data["wait"][sel])
  if page==1 and pw>=0:
   branch=pw
   mode=0
   page=2
  return
 if op=="replay":
  if page!=1 or v==null or not Num.integer(v,0,1):
   return
  var b=int(v)
  if (int(h.data["end"][sel])&(1<<b))!=0:
   branch=b
   mode=2
   page=2
  return
 if op=="choose":
  if page!=1 or v==null or not Num.integer(v,0,1):
   return
  if int(h.data.end[sel])&(1<<int(v)):
   act(h,"replay",v)
   return
  if int(h.data["wait"][sel])!=-1:
   h.toast("This tale already awaits tomorrow's post")
   return
  var cnt=int(h.data["cnt"]) if int(h.data["day"])==h.s.day else 0
  if cnt>=3:
   h.toast("Three chapters today. Save some for tomorrow.")
   return
  if not ready(h,20,3):
   return
  var ch=int(v)
  h.sim.pay(3)
  h.sim.advance(20)
  Daily.benefit(h.sim,{"fun":5})
  h.data["wait"][sel]=ch
  h.data["due"][sel]=h.s.day+1
  h.data["day"]=h.s.day
  h.data["cnt"]=cnt+1
  h.sim.event("Read "+TALES[sel]["t"]+" at the storybook parlor.")
  h.save()
  h.toast("Choice sealed! Return tomorrow for the letter.")
  branch=ch
  mode=0
  page=2
  return
 if op=="open":
  if page!=1 or v!=sel:return
  var w=int(h.data["wait"][sel])
  var due=int(h.data["due"][sel])
  if w<0 or due>h.s.day:
   h.toast("No morning letter ready yet")
   return
  if not ready(h,10,0):
   return
  h.sim.advance(10)
  var mask=int(h.data["end"][sel])
  h.data["end"][sel]=mask|(1<<w)
  h.data["wait"][sel]=-1
  h.data["due"][sel]=0
  Daily.benefit(h.sim,{"fun":6})
  h.sim.event("Unsealed the next-day outcome of "+TALES[sel]["t"]+".")
  h.save()
  h.toast("Ending saved to your storybook!")
  branch=w
  mode=1
  page=2

func draw(h):
 hot=[]
 ensure(h)
 h.box(0,0,1000,450,NIGHT,0)
 for i in 10:
  var fx=40.0+i*104.0+sin(h.time*0.8+i)*12.0
  var fy=24.0+fmod(i*53.0,390.0)+cos(h.time*1.1+i)*6.0
  h.dot(fx,fy,2.5,GOLD if i%2==0 else MINT)
 if page==0:
  draw_shelf(h)
 elif page==1:
  draw_chapter(h)
 else:
  draw_outcome(h)

func draw_book(h):
 h.box(22,16,956,418,TEAL,18)
 h.box(34,26,460,398,CREAM,12)
 h.box(506,26,460,398,PAPER,12)
 h.box(494,26,12,398,SAGE,0)
 var sw=sin(h.time*2.0)*4.0
 h.poly([Vector2(495,424),Vector2(505,424),Vector2(506+sw,446),Vector2(500+sw,439),Vector2(494+sw,446)],CORAL)

func draw_shelf(h):
 var ends=0
 var mail=0
 for i in 7:
  var m=int(h.data["end"][i])
  ends+=(m&1)+((m>>1)&1)
  if int(h.data["wait"][i])>=0 and int(h.data["due"][i])<=h.s.day:
   mail+=1
 h.box(24,14,952,66,TEAL,16)
 var sway=sin(h.time*2.2)*3.0
 h.line(58,16,58+sway,32,GOLD,2)
 h.oval(58+sway,46,12,15,GOLD)
 h.dot(58+sway,46,6,MILK)
 h.text("Seven Letters",375,36,24,MILK,540)
 h.text("Read a chapter today. Open your letter tomorrow.",375,61,16,MINT,560)
 h.box(726,24,234,46,PAPER,12)
 h.text("Endings %d/14 · Mail %d"%[ends,mail],843,47,15,INK,220)
 var today_c=int(h.data["cnt"]) if int(h.data["day"])==h.s.day else 0
 h.box(25,272,98,158,TEAL,14)
 h.oval(74,344,22,16,MILK)
 h.box(52,326,44,20,MILK,4)
 h.line(74,316,74+sin(h.time*2.0)*4.0,300,MINT,2)
 h.box(44,368,60,12,GOLD,4)
 h.box(48,382,52,12,CORAL,4)
 h.text("Cozy Tea",74,412,13,MILK,88)
 h.box(877,272,98,158,TEAL,14)
 h.box(896,294,60,44,PAPER,8)
 h.poly([Vector2(896,294),Vector2(926,318),Vector2(956,294)],GOLD)
 h.dot(926,316,6,BERRY)
 h.text("Today",926,364,14,MINT,86)
 h.text("%d / 3"%today_c,926,388,20,GOLD,86)
 h.text("Chapters",926,412,12,MILK,86)
 for i in 7:
  var cx=25+i*242 if i<4 else 140+(i-4)*248
  var cy=96 if i<4 else 272
  var w=int(h.data["wait"][i])
  var due=int(h.data["due"][i])
  var m=int(h.data["end"][i])
  var sc=(m&1)+((m>>1)&1)
  var ready_m=w>=0 and due<=h.s.day
  h.box(cx,cy,224,158,CREAM,14)
  h.box(cx+8,cy+8,208,54,SKY,10)
  art(h,i,cx+112,cy+35,0.26)
  if ready_m:
   h.dot(cx+208,cy+18,7.0+sin(h.time*5.0)*1.5,BERRY)
  h.text(TALES[i]["t"],cx+112,cy+78,17,INK,204)
  var st="Morning letter ready!" if ready_m else ("Letter on Day %d"%due if w>=0 else "%d/2 endings saved"%sc)
  h.text(st,cx+112,cy+98,14,BERRY if ready_m else TEAL,204)
  var lbl="Open Mail" if ready_m else ("Check Tale" if w>=0 else ("Revisit" if sc==2 else "Read Tale"))
  var col=CORAL if ready_m else (MINT if w>=0 or sc==2 else GOLD)
  button(h,cx+12,cy+110,200,44,lbl,"story",i,col,15)

func draw_chapter(h):
 draw_book(h)
 var t=TALES[sel]
 var w=int(h.data["wait"][sel])
 var due=int(h.data["due"][sel])
 var m=int(h.data["end"][sel])
 var sc=(m&1)+((m>>1)&1)
 h.text("Chapter %d of 7"%(sel+1),264,50,14,TEAL,380)
 h.text(t["t"],264,78,24,INK,420)
 h.box(64,102,400,210,SKY,14)
 if diorama.host:diorama.story(h,"letters",sel,0,Rect2(64,102,400,210),[0])
 else:art(h,sel,264,207,1.0)
 h.text("Saved endings  ·  %d / 2"%sc,264,340,15,INK,380)
 for b in 2:
  var bx=64 if b==0 else 272
  if (m&(1<<b))!=0:
   button(h,bx,366,192,44,"Replay Ending "+("A" if b==0 else "B"),"replay",b,MINT,14)
  else:
   h.box(bx,366,192,44,PAPER,10)
   h.text("Ending "+("A" if b==0 else "B")+" · Unread",bx+96,388,13,SAGE,180)
 var tc=int(h.data["cnt"]) if int(h.data["day"])==h.s.day else 0
 h.text("Day %d · %d/3 chapters today"%[h.s.day,tc],666,60,14,TEAL,290)
 button(h,830,38,120,44,"All Tales","home",0,MILK,15)
 h.box(526,96,420,118,CREAM,12)
 h.text(t["p1"],736,136,18,INK,396)
 h.text(t["p2"],736,174,18,INK,396)
 if w>=0 and due<=h.s.day:
  h.box(556,232,360,108,MILK,12)
  h.line(556,236,736,274,GOLD,2)
  h.line(916,236,736,274,GOLD,2)
  h.dot(736,274,8.0+sin(h.time*5.0)*1.5,BERRY)
  h.text("A morning letter has arrived!",736,300,16,BERRY,330)
  h.text("After   ·   "+t["o"][w],736,324,13,TEAL,330)
  button(h,556,358,360,50,"Unseal Morning Letter (10m)","open",sel,CORAL,16)
 elif w>=0:
  h.box(536,238,400,104,CREAM,12)
  h.text("Your choice   ·   "+t["o"][w],736,272,16,INK,376)
  h.text("Return on Day %d for the next-day letter."%due,736,308,14,TEAL,376)
  button(h,576,360,320,48,"Peek at Today's Scene","peek",sel,MINT,16)
 else:
  h.text("Pick a path. Saved endings are free.",736,234,17,TEAL,395)
  for i in 2:
   var cost="   ·   Replay" if m&(1<<i) else "   ·   $3 / 20 min"
   button(h,530,256+i*78,412,62,t.o[i]+cost,"choose",i,GOLD if not i else TEAL,17)

func draw_outcome(h):
 draw_book(h)
 var t=TALES[sel]
 var head="Your choice" if mode==0 else ("Your reply arrived!" if mode==1 else "From your collection")
 h.text(head,264,50,15,BERRY if mode==1 else TEAL,400)
 h.text(t["t"]+" · "+t["o"][branch],264,80,19,INK,420)
 h.box(64,106,400,210,SKY,14)
 if diorama.host:diorama.story(h,"letters",sel,branch,Rect2(64,106,400,210),[0,1+branch])
 else:art(h,sel,264,211,1.0)
 if mode>=1:
  for k in 5:
   h.dot(100+k*82,126+sin(h.time*3.0+k)*6.0,4,GOLD)
 button(h,84,356,360,48,"Back to Chapter","story",sel,MINT,16)
 h.box(526,46,420,134,CREAM,12)
 h.text("That afternoon",736,70,15,TEAL,380)
 h.text(t["n"][branch][0],736,108,18,INK,396)
 h.text(t["n"][branch][1],736,144,18,INK,396)
 h.box(526,198,420,142,MILK,12)
 if mode==0:
  h.text("Tomorrow Morning...",736,226,15,BERRY,380)
  h.dot(736,258,7,BERRY)
  h.text("Your choice is in motion. Come back on Day %d"%int(h.data["due"][sel]),736,292,14,INK,392)
  h.text("to unseal the morning post and save this ending.",736,318,14,TEAL,392)
 else:
  h.text("The next morning",736,224,15,BERRY,380)
  h.text(t["d"][branch][0],736,264,18,INK,396)
  h.text(t["d"][branch][1],736,302,18,INK,396)
 button(h,556,356,360,48,"Return to All Tales","home",0,GOLD,16)

func art(h,i,cx,cy,sc):
 var tm=h.time
 if i==0:
  var dx=sin(tm*1.4)*12.0*sc
  h.box(cx-150*sc,cy+44*sc,300*sc,28*sc,SAGE,6*sc)
  h.box(cx-10*sc+dx,cy-34*sc,130*sc,68*sc,TEAL,10*sc)
  h.box(cx+8*sc+dx,cy-20*sc,34*sc,26*sc,MILK,4*sc)
  h.box(cx+54*sc+dx,cy-20*sc,34*sc,26*sc,MILK,4*sc)
  h.dot(cx+116*sc+dx,cy+10*sc,8*sc,GOLD)
  h.oval(cx-94*sc,cy+34*sc,30*sc,18*sc,GOLD)
  for k in 3:
   h.dot(cx-(54-k*28)*sc,cy+(46+sin(tm*3.0+k)*4.0)*sc,10*sc,CORAL)
 elif i==1:
  h.box(cx-58*sc,cy-54*sc,116*sc,124*sc,NIGHT,16*sc)
  h.box(cx-44*sc,cy-40*sc,88*sc,102*sc,TEAL,12*sc)
  h.dot(cx+26*sc,cy+14*sc,7*sc,GOLD)
  for k in 3:
   var lx=cx+(-96+k*96)*sc+sin(tm*2.0+k)*5.0*sc
   h.line(lx,cy-76*sc,lx,cy-30*sc,INK,maxf(1.5,2.0*sc))
   h.oval(lx,cy-14*sc,14*sc,18*sc,GOLD if k%2==0 else CORAL)
  if sc>0.5:
   h.text("404",cx,cy-6,22,MILK,70)
 elif i==2:
  h.box(cx-90*sc,cy-38*sc,180*sc,104*sc,MILK,10*sc)
  h.poly([Vector2(cx-90*sc,cy-38*sc),Vector2(cx,cy+18*sc),Vector2(cx+90*sc,cy-38*sc)],PAPER)
  h.dot(cx,cy+16*sc,14*sc,BERRY)
  for k in 3:
   var sx=cx+(-50+k*50)*sc
   h.line(sx,cy-38*sc,sx+sin(tm*2.0+k)*8.0*sc,cy-68*sc,SAGE,maxf(1.5,3.0*sc))
   h.dot(sx+sin(tm*2.0+k)*8.0*sc,cy-70*sc,7*sc,CORAL)
 elif i==3:
  h.box(cx-140*sc,cy+38*sc,280*sc,34*sc,CORAL,6*sc)
  h.oval(cx,cy+16*sc,44*sc,30*sc,INK)
  h.oval(cx,cy+22*sc,16*sc,18*sc,MILK)
  h.dot(cx,cy-18*sc,24*sc,INK)
  h.poly([Vector2(cx-22*sc,cy-30*sc),Vector2(cx-8*sc,cy-54*sc),Vector2(cx-2*sc,cy-34*sc)],INK)
  h.poly([Vector2(cx+22*sc,cy-30*sc),Vector2(cx+8*sc,cy-54*sc),Vector2(cx+2*sc,cy-34*sc)],INK)
  h.dot(cx-8*sc,cy-20*sc,4*sc,GOLD)
  h.dot(cx+8*sc,cy-20*sc,4*sc,GOLD)
  h.line(cx+38*sc,cy+20*sc,cx+74*sc,cy+(sin(tm*2.5)*16.0-8.0)*sc,INK,maxf(2.0,6.0*sc))
  h.oval(cx-88*sc,cy+34*sc,20*sc,7*sc,MILK)
  h.oval(cx+88*sc,cy+34*sc,20*sc,7*sc,MILK)
 elif i==4:
  h.oval(cx,cy+16*sc,110*sc,54*sc,CORAL)
  h.dot(cx,cy-4*sc,56*sc,TEAL)
  h.dot(cx,cy-4*sc,46*sc,CREAM)
  var a=tm*0.7
  h.line(cx,cy-4*sc,cx+cos(a)*30*sc,cy-4*sc+sin(a)*30*sc,INK,maxf(1.5,3.0*sc))
  h.line(cx,cy-4*sc,cx+cos(a*0.2-1.2)*20*sc,cy-4*sc+sin(a*0.2-1.2)*20*sc,BERRY,maxf(2.0,4.0*sc))
  h.dot(cx,cy-4*sc,5*sc,GOLD)
 elif i==5:
  h.box(cx-100*sc,cy+14*sc,200*sc,56*sc,GOLD,8*sc)
  for k in 5:
   h.box(cx-104*sc+k*42*sc,cy-66*sc,40*sc,26*sc,CORAL if k%2==0 else MILK,4*sc)
  h.line(cx-88*sc,cy-40*sc,cx-88*sc,cy+14*sc,INK,maxf(2.0,4.0*sc))
  h.line(cx+88*sc,cy-40*sc,cx+88*sc,cy+14*sc,INK,maxf(2.0,4.0*sc))
  h.box(cx-24*sc,cy-22*sc,48*sc,36*sc,MILK,8*sc)
  h.box(cx-18*sc,cy-10*sc,36*sc,20*sc,GOLD,4*sc)
  h.dot(cx+54*sc,cy+(2+sin(tm*3.0)*4.0)*sc,12*sc,GOLD)
  if sc>0.5:
   h.text("50c",cx,cy+42,20,INK,80)
 else:
  h.box(cx-120*sc,cy+22*sc,240*sc,44*sc,TEAL,10*sc)
  wave(h,cx-104*sc,cy+44*sc,208*sc,tm*2.0)
  var fy=sin(tm*1.8)*7.0*sc
  h.box(cx-76*sc,cy-54*sc+fy,152*sc,72*sc,CREAM,8*sc)
  h.box(cx+34*sc,cy-42*sc+fy,26*sc,26*sc,GOLD,4*sc)
  h.line(cx-56*sc,cy-26*sc+fy,cx+14*sc,cy-26*sc+fy,TEAL,maxf(1.5,3.0*sc))
  h.line(cx-56*sc,cy-8*sc+fy,cx+24*sc,cy-8*sc+fy,SAGE,maxf(1.5,3.0*sc))
  h.dot(cx+96*sc,cy-48*sc-fy,9*sc,CORAL)

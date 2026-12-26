extends "res://scripts/features/lights/craft_art.gd"

const Stage=preload("res://scripts/features/lights/craft_stage.gd")
var stage

func mount(_h,g):
 stage=Stage.new()
 stage.mount(g)

func release():
 if stage:stage.release()
 stage=null

func draw(h):
 hot.clear()
 var d=h.data
 h.box(0,0,1000,450,INK)
 for i in 4:
  var x=14+i*194
  button(h,x,9,185,47,TABS[i],"tab",i,GOLD if i==tab else MINT)
  if d.active.get("tab")==i or (i==2 and (d.prize>=0 or d.turns)):h.dot(x+165,21,6,RUST)
 h.box(794,10,191,45,MILK,9)
 for x in [794,985]:h.dot(x,33,8,INK)
 h.text("%d ticket%s"%[d.tickets,"" if d.tickets==1 else "s"],890,32,19,INK,163)
 V.card(h,612,68,373,365)
 if tab==2:
  if stage:stage.show(h,self,{})
  else:machine(h)
  shelf(h)
  return
 var a=d.active
 var local=a if a.get("tab")==tab else {}
 if stage:stage.show(h,self,local)
 else:
  match tab:
   0:studio(h,local)
   1:locomotive(h,local)
   3:excavator(h,local)
 if local and paused:
  title(h,"Workshop paused","Back keeps your place.")
  h.text("Time and fees already paid",799,193,18,TEAL,329)
  button(h,631,236,336,69,"Resume","resume",null,GOLD,21)
  button(h,631,330,336,57,"Abandon this round","quit",null,PAPER)
 elif a and not local:
  title(h,"Round in progress","Return to your previous activity.")
  h.text("Find it under the red dot.",799,228,18,TEAL,329)
  button(h,631,319,336,69,TABS[a.tab],"tab",a.tab,GOLD,21)
 elif not a:menu(h)
 else:
  match tab:
   0:wheel(h,a)
   1:train(h,a)
   3:yard(h,a)

func title(h,name,subtitle):
 h.text(name,799,103,24,INK,339)
 h.text(subtitle,799,140,17,TEAL,340)

func menu(h):
 var d=h.data
 var price="$3" if tab==0 else "Free"
 title(h,"Round complete" if result else ["Pick a shape","All aboard!","","Move some sand"][tab],
  result if result else "Earn up to 3 tickets per round")
 if tab==0:
  for i in 3:
   button(h,630+i*115,176,106,59,SHAPES[i],"shape",i,TEAL if i==shape else PAPER,17)
   h.text("%d made"%d.clay[i],683+i*115,258,16,TEAL,101)
  h.text("Shape the clay, glaze and fire.",799,308,19,INK,333)
 elif tab==1:
  h.text("Three stops, nine passengers",799,188,20,INK,337)
  h.text("Brake within 15 m and open the doors.",799,229,17,INK,335)
  h.text("Within 6 m earns a precise stop.",799,261,17,INK,335)
  h.text("%d journeys    ·    Best %d/3"%[d.rail,d.best],799,306,19,TEAL,333)
 else:
  h.text("Drag the bucket or use the controls.",799,191,18,INK,332)
  h.text("Scoop from the gold ring.",799,229,18,INK,332)
  h.text("Tip it into the truck three times.",799,264,18,INK,332)
  h.text("%d jobs complete"%d.loads,799,306,19,TEAL,332)
 var op=["Start wheel","Board riders","","Start engine"][tab]
 button(h,630,347,337,63,"%s   ·   %s   ·   %d min"%[op,price,MINUTES[tab]],"begin",null,GOLD,18)

func wheel(h,a):
 var rings=precision(a)
 if a.stage==0:
  title(h,"01   /   Shape the clay",SHAPES[a.shape]+"   ·   %d/5 rings"%rings)
  for i in 5:
   var delta=RADII[a.shape][i]-a.r[i]
   h.box(632,168+i*34,334,30,MINT if absf(delta)<=9 else PAPER,9)
   h.text(["Rim","Neck","Belly","Heel","Foot"][i],697,183+i*34,16,INK)
   h.text("Ready" if absf(delta)<=9 else ("Widen" if delta>0 else "Pinch"),877,183+i*34,17,INK)
  button(h,630,353,337,57,"Trim the edge" if rings>=3 else "Match at least 3 rings","trim",null,GOLD if rings>=3 else PAPER)
 elif a.stage==1:
  title(h,"02   /   Brush on glaze","Pick a finish before firing.")
  for i in 3:
   var x=632+i*114
   h.dot(x+53,193,26,COLORS[i])
   h.dot(x+43,184,9,SHINE[i])
   button(h,x,230,106,51,GLASS[i],"glaze",i,TEAL if a.glaze==i else PAPER,17)
  button(h,630,299,337,46,"Reshape","reshape",null,MINT)
  button(h,630,357,337,53,"Fire in kiln","fire",null,GOLD if a.glaze>=0 else PAPER)
 else:
  title(h,"03   /   Fire in the kiln","Lift the pot while the needle is green.")
  h.box(642,214,313,46,CORAL,11)
  h.box(817,214,75,46,TEAL,7)
  h.box(795+sin(a.heat)*156,203,8,69,INK,4)
  h.text("Cool",674,296,17,RUST)
  h.text("Hot",926,296,17,RUST)
  button(h,630,343,337,66,"Lift from kiln","lift",null,GOLD,21)

func train(h,a):
 var gap=DIST[a.stop]-a.x
 var arrived=in_zone(a)
 var slowing=a.speed*a.speed/52.
 var cue="Open the doors" if arrived else ("Reverse" if gap<0 else "Forward")
 if not arrived and absf(a.speed)>.01:
  if not a.gear:cue="Braking"
  elif (a.speed*gap)<=0 or absf(gap)<=slowing+7:cue="Brake now!"
 title(h,"Stop %d of 3   /   %s"%[a.stop,STOPS[a.stop]],"%d on board    ·    %d precise stops"%[BOARD[a.stop-1],a.perfect])
 h.text("%d m %s    /    %d km/h"%[roundi(absf(gap)),"ahead" if gap>=0 else "behind",roundi(absf(a.speed)*3.6)],799,175,18,INK,332)
 h.box(639,205,318,22,PAPER,11)
 h.box(799-32,205,64,22,MINT,5)
 h.box(799-13,205,26,22,TEAL,3)
 h.dot(799+clampf(gap*2.13,-154,154),216,9,RUST)
 h.text(cue,799,257,21,RUST if cue=="Brake now!" else TEAL,338)
 for i in 3:
  button(h,631+i*114,282,107,56,["Reverse","Brake","Forward"][i],"gear",i-1,TEAL if a.gear==i-1 else MINT,17)
 button(h,631,352,335,59,"Open doors" if arrived else "Stop within 15 m","doors",null,GOLD if arrived else PAPER,19)

func yard(h,a):
 title(h,"Fill the truck","%d of 3 loads    ·    %d retries"%[a.load,a.miss])
 h.text("Bucket full" if a.full else "Bucket empty",799,185,20,RUST,333)
 for i in 4:
  button(h,632+i%2*172,215+i/2*63,162,53,["Left","Right","Raise","Lower"][i],"nudge",i,MINT)
 button(h,631,350,335,60,"Tip into truck" if a.full else "Scoop sand","scoop",a.full,GOLD if at_target(a) else PAPER,20)

func shelf(h):
 var d=h.data
 var full=d.shelf.size()==TOYS.size()
 h.text("Miniatures    ·    %d/12"%d.shelf.size(),799,99,23,INK,336)
 for i in TOYS.size():
  var x=628+i%4*87
  var y=125+i/4*69
  var has=d.shelf.has(i)
  h.box(x,y,80,61,GOLD if i==toy or i==d.prize else PAPER,12)
  if has:
   figurine(h,i,x+40,y+32,1.05)
   if d.prize<0:hot.append([Rect2(x,y,80,61),"inspect",i])
  else:
   h.dot(x+40,y+30,17,"e6d2ac")
   h.text("?",x+40,y+30,20,OAK)
 if toy>=0 or d.prize>=0:
  button(h,631,349,335,60,"Keep on shelf" if d.prize>=0 else "Back to machine","shelf")
 elif full:
  h.text("Collection complete!",799,361,21,TEAL,334)
  h.text("Tap a toy to look closer.",799,399,17,INK,334)
 else:
  h.text("No duplicates    ·    Tap a toy to inspect",799,347,16,TEAL,342)
  var label="Turn the dial   ·   %d/3"%(int(d.turns)+1) if d.turns else "Start a spin   ·   2 tickets"
  button(h,631,369,335,49,label,"spin",null,GOLD if d.tickets>=2 or d.turns else PAPER,18)

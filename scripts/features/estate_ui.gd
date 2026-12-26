extends RefCounted
const Book=preload("res://scripts/features/estate_book.gd")
const C="screen/estate/"
const GLASS=Color("13383eef")
const SHINE=Color("fffaf0f4")
const GLAZE=Color("f8ddb4")
const BORDER=Color("ffffff64")
const ICONS=["house","play_forest","keyring","stand","banking","map","play_island"]

func paint(g,f):
 var w=minf(g.view.x,g.view.y*2.22)
 var h=minf(g.view.y,g.view.x/1.91)
 var box=Rect2((g.view.x-w)*.5,(g.view.y-h)*.5,w,h)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("227aa7"))
 if not f.stage or not is_instance_valid(f.stage.viewport):return
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),box,false)
 if f.hide:
  g.hit(Rect2(Vector2.ZERO,g.view),C+"show")
  return
 var mid=g.view.x*.5
 var x=mid-460.
 if f.index<0:
  atlas(g,f,box,x)
  return
 var unlocked=Book.owned(g.s,f.index)
 header(g,f,x,unlocked)
 if not unlocked:
  var gap=Book.GOALS[f.index]-f.total
  g.card(g.rect(x,g.view.y-77,920,64),GLASS,19,2)
  var description=Book.PLACES[f.index]
  if not g.sim.has_child():
   if f.index==2:description="Adopt a puppy and stay at the villa"
   elif f.index==6:description="Follow clues to find six shells"
  g.txt(description,x+20,g.view.y-45,18,g.WHITE,0,428)
  g.txt("%d phrases left"%gap,x+704,g.view.y-45,19,g.GOLD,2,231)
  g.button(x+726,g.view.y-69,181,48,"Back to bay","back",g.MINT,"map",17)
  return
 if f.modal!="":
  modal(g,f)
  return
 match f.index:
  0:living(g,f,box,x)
  1:garden(g,f,box,x)
  2:villa(g,f,x)
  3:diner(g,f,box,x)
  4,5:travel(g,f)
  6:island(g,f,box,x)
func center(box,marker):return box.position+box.size*marker

func atlas(g,f,box,x):
 g.card(g.rect(x,11,285,50),SHINE,16,2)
 g.pic("keyring",x+28,36,34)
 g.txt("My Bay",x+53,35,22)
 g.txt("Owned %d / 7"%f.tier(),x+268,36,16,g.TEAL,2,117)
 g.button(x+740,13,115,46,"Scenic view",C+"hide",g.MINT,"",16)
 g.close_btn(x+878,15)
 for i in 7:
  var p=center(box,f.stage.markers[i])
  var ready=Book.owned(g.s,i)
  var px=p.x
  var py=p.y-(5 if i<4 else 0)
  var label=Book.NAMES[i]
  var info="Owned" if ready else "%d phrases"%Book.GOALS[i]
  g.card(g.rect(px-80,py-21,160,42),SHINE if ready else GLASS,18,2,Color("fff0c3") if ready else BORDER,1)
  g.txt(label,px-35,py,17,g.INK if ready else g.WHITE,1,84)
  g.txt(info,px+41,py,15,g.TEAL if ready else g.GOLD,1,68)
  # The silhouette and its label are one target on both mouse and touch.
  var width=minf(201.,box.size.x*.193)
  var height=minf(154.,box.size.y*.271)
  g.hit(g.rect(px-width*.5,py-height+23,width,height),C+"place:"+str(i))
 var y=g.view.y-71
 g.card(g.rect(x,y,920,58),GLASS,19,3)
 g.pic("book",x+30,y+28,33)
 g.txt("Mastered  %d phrases"%f.total,x+56,y+29,19,g.CREAM,0,173)
 var tier=f.tier()
 if tier<7:
  var goal=Book.GOALS[tier]
  g.bar(x+232,y+25,247,float(f.total)/float(goal),g.GOLD)
  g.txt("Learn %d more phrases to unlock %s"%[maxi(0,goal-f.total),Book.NAMES[tier]],x+501,y+29,16,g.MINT,0,264)
  g.button(x+771,y+6,141,46,"Preview",C+"place:"+str(tier),g.GOLD,"",17)
 else:
  g.txt("All seven are yours!",x+455,y+29,19,g.GOLD,1,297)
  g.button(x+716,y+6,196,46,"Private Island",C+"place:6",g.GOLD,"play_island",17)

func header(g,f,x,owned):
 g.card(g.rect(x,13,174,63),SHINE,16,2)
 g.pic(ICONS[f.index],x+25,44,32)
 g.txt(Book.NAMES[f.index],x+46,31,19,g.INK,0,115)
 var info=f.info(g) if owned else "Preview  ·  %d phrases"%Book.GOALS[f.index]
 g.txt(info,x+46,58,14,g.TEAL,0,117)
 g.card(g.rect(x+185,10,554,69),GLASS,16,2)
 var line=f.line(g)
 var row=line[0]
 var cn=f.cn and not line[1].is_empty()
 g.txt(row,x+202,32 if cn else 44,18,g.PAPER,0,468)
 if cn:g.txt(line[1],x+202,59,15,g.MINT,0,470)
 g.button(x+677,21,50,47,"",C+"listen",g.GOLD,"sound",16)
 g.button(x+749,18,58,51,"Tips" if f.cn else "EN",C+"cn",g.MINT,"",17)
 g.button(x+814,18,54,51,"View",C+"hide",g.PAPER,"",16)
 g.close_btn(x+877,23)

func modal(g,f):
 var x=g.view.x*.5-233
 var y=g.view.y*.5-109
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("102d3b5e"))
 g.card(g.rect(x,y,466,218),g.CREAM,21,5)
 var sleep=f.modal=="sleep"
 g.pic("moon" if sleep else "briefcase",x+47,y+46,37)
 g.txt("Stay at villa" if sleep else "Hire a helper",x+81,y+45,23)
 g.txt("Stay free. Wake up on day %d."%(g.s.day+1) if sleep else "Pay $60 once. Take one extra order daily and earn $4 more per order.",x+28,y+96,17,g.SLATE,0,411)
 g.button(x+21,y+139,201,57,"Go back","back",g.PAPER)
 g.button(x+237,y+139,208,57,"Sleep till morning" if sleep else "Confirm payment",C+"confirm",g.TEAL)
func choice(g,x,y,w,row,op,active=false):
 g.card(g.rect(x,y,w,60),g.GOLD if active else SHINE,16,3)
 g.txt(row[0],x+w*.5,y+20,18,g.INK,1,w-17)
 g.txt(row[1],x+w*.5,y+44,15,g.INK if active else g.TEAL,1,w-14)
 g.hit(g.rect(x,y,w,60),C+op)
func marker(g,p,label,id,selected,w=128):
 g.card(g.rect(p.x-w*.5,p.y-19,w,38),g.GOLD if selected else GLASS,19,2)
 g.txt(label,p.x,p.y,16,g.INK if selected else g.PAPER,1,w-12)
 g.hit(g.rect(p.x-w*.5,p.y-24,w,48),C+id)
func living(g,f,box,x):
 var y=g.view.y-76
 for i in 3:
  var p=center(box,f.stage.markers[i])
  var id=Book.furnishing(g.s,i)
  var side=["Left","Middle","Right"][i]
  marker(g,p,side+"  ·  "+Book.Plan.FURNITURE[id][0],"slot:"+str(i),f.slot==i,148)
  var item=Book.ROOMS[f.slot][i]
  var row=Book.Plan.FURNITURE[item]
  choice(g,x+226*i,y,216,[row[0],row[1]],"item:"+str(i),Book.furnishing(g.s,f.slot)==item)
 g.button(x+678,y,242,60,"Colors  ·  "+["Sea mint","Apricot sun","Wisteria dusk"][Book.theme(g.s)],C+"theme",g.MINT,"house",17)

func garden(g,f,box,x):
 var y=g.view.y-76
 var phase=Book.phase(g.s,f.slot)
 for i in 3:
  var p=center(box,f.stage.markers[i])
  var k=Book.phase(g.s,i)
  var label=["Empty","Water me","Growing","Ready"][k]
  if k>0:label=Book.SEEDS[int(Book.plot(g.s,i).crop)][1]+"  ·  "+label
  var target=p-Vector2(0,36)
  marker(g,target,label,"slot:"+str(i),i==f.slot)
  g.hit(g.rect(target.x-96,target.y-115,192,134),C+"slot:"+str(i))
 if phase==0:
  for i in 3:choice(g,x+226*i,y,216,Book.SEEDS[i],"sow:"+str(i))
 elif phase==1:g.button(x,y,668,60,"Water this plot",C+"water",g.GOLD,"rain")
 elif phase==2:
  if Book.owned(g.s,2):g.button(x,y,668,60,"Harvest tomorrow    ·    Villa",C+"place:2",g.GOLD,"moon")
  else:g.button(x,y,668,60,"Harvest tomorrow    ·    Bay","back",g.PAPER,"moon")
 else:g.button(x,y,668,60,"Harvest a basket",C+"pick",g.GOLD,"grocery")
 var stocked=Book.basket(g.s)>0
 g.button(x+678,y,242,60,"Sell one   +$5" if stocked else "No baskets",C+"sell" if stocked else "",g.MINT if stocked else GLAZE,"grocery",17)

func villa(g,_f,x):
 var y=g.view.y-76
 if Book.pet(g.s)<0:
  for i in 2:choice(g,x+i*339,y,329,[Book.PETS[i],"Adopt golden pup" if i==0 else "Adopt gray pup"],"adopt:"+str(i))
 else:
  for i in 3:choice(g,x+226*i,y,216,Book.ACTIONS[i],"care:"+str(i))
 g.button(x+678,y,242,60,"Stay at villa",C+"sleep",g.MINT,"moon",18)
func diner(g,f,box,x):
 var y=g.view.y-76
 if f.mode=="served":
  g.button(x+146,y,628,60,"Next guest" if Book.served(g.s)<Book.capacity(g.s) else "All orders done",C+"next",g.GOLD,"chat",18)
 elif Book.served(g.s)>=Book.capacity(g.s):
  g.button(x+146,y,628,60,"Reopen tomorrow    ·    Bay","back",g.PAPER,"stand")
 else:
  for i in 3:
   var p=center(box,f.stage.markers[i])
   choice(g,p.x-110,y,220,Book.DISHES[i],"dish:"+str(i))
   g.hit(g.rect(p.x-84,p.y-90.,168,84),C+"dish:"+str(i))
 if Book.staff(g.s):
  g.card(g.rect(x+744,88,176,42),GLASS,15,1)
  g.txt("Sales  $%d"%int(Book.read(g.s).get("sales",0)),x+832,109,16,g.GOLD,1,155)
 else:g.button(x+744,88,176,46,"Hire help   ·   $60",C+"hire",g.MINT,"briefcase",17)

func travel(g,f):
 var mid=g.view.x*.5
 g.button(mid-181,g.view.y-78,362,61,"Visit the shops" if f.index==4 else "Fly abroad",C+"depart",g.GOLD,"map",19)
func island(g,f,box,x):
 var y=g.view.y-76
 if f.mode=="found":
  g.button(x,y,920,60,"Find another shell" if Book.finds(g.s)<3 else "All shells found today",C+"next",g.GOLD,"play_island")
 elif Book.finds(g.s)>=3:
  g.button(x,y,920,60,"Search tomorrow    ·    Bay","back",g.PAPER,"play_island")
 else:
  for i in 3:
   var p=center(box,f.stage.markers[i])
   var row=[["Umbrella","Parasol"],["Hut","Cottage"],["Boat","Boat"]][i]
   choice(g,x+310*i,y,300,row,"dig:"+str(i))
   g.hit(g.rect(p.x-81,p.y-77,162,106),C+"dig:"+str(i))

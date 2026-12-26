extends RefCounted

const Art=preload("res://scripts/features/handover_art.gd")
const C="screen/donki/"
const WIDTH=546.
const ROLES=[["Checkout","Checkout"],["Deli","Deli"],["Travel","Travel goods"]]
const CREAM=Color("fff8e8")
const PEACH=Color("ffdfc5")
const LAKE=Color("d7edf5")
const NAVY=Color("183d50")
const RUST=Color("a43824")

static func art_id(f,p):
 if f.scene in ["boat","letter"]:return 3
 if f.scene=="plan":return 4+p.ending
 if f.scene=="truth":return 1
 return f.who

static func words(g,text,x,y,w):
 var lines=[""]
 for word in text.split(" "):
  var joined=word if lines[-1]=="" else lines[-1]+" "+word
  if g.FONT.get_string_size(joined,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x>w:lines.append(word)
  else:lines[-1]=joined
 for i in lines.size():
  g.txt(lines[i],x,y+(i-(lines.size()-1)*.5)*26,19,NAVY,0,w)

static func prompt(g,f,p):
 var zh=int(f.translated)
 if f.message=="save":return ["Couldn't save. Please try again.","Couldn't · save · again"][zh]
 if f.message=="retry":return f.Lines.CLUES[f.scene][zh]
 match f.scene:
  "brief","tess_note","finn_note":return ("Clues found   %d / 2" if zh else "Clues   ·   %d / 2")%(int(p.deli)+int(p.travel))
  "reason":return ["Deli  9:00 pm     /     Ferry  9:10 pm","Deli closes  21:00      /      Ferry arrives  21:10"][zh]
  "tess":return ["How many boxes?","How many boxes?"][zh]
  "finn":return ["When does the ferry arrive?","Does · ferry · arrive"][zh]
  "choice":return ["Supper for six","Supper for six"][zh]
  "plan":return [["Counter pickup","Pickup"],["Delivery to the pier","Delivery to the pier"]][p.ending][zh]
  "letter","boat":return ["A paper boat  ·  Bay Ferries","Paper · boat · ferries"][zh]
 return ["Shift change","Shift change"][zh]

static func draw(g,f,p):
 var zh=int(f.translated)
 var quiz=f.choices.size()==3
 var large=f.scene in ["plan","letter","boat","truth"]
 var height=462 if quiz or large else 408
 g.origin=Vector2(g.view.x-g.margin-WIDTH-7,(g.view.y-height)*.5).round()
 g.card(g.rect(0,0,WIDTH,height),CREAM,22,6,g.PAPER,2)
 var name=f.NAMES[f.who]+"  ·  "+ROLES[f.who][zh]
 if f.scene=="letter":name=["A note from the crew","A note from the crew"][zh]
 g.txt(name,22,36,22,NAVY,0,287)
 g.button(335,14,56,44,"",C+"listen",g.GOLD,"sound")
 g.button(401,14,71,44,"EN" if zh else "Hints",C+"translate",g.MINT,"",16)
 g.close_btn(486,15)
 var bg=[LAKE,PEACH,g.MINT][f.who]
 g.card(g.rect(17,72,512,132),g.PAPER if large else bg,16,1)
 var id=art_id(f,p)
 var x=34 if large else 151
 if not large:Art.draw(g,id,84,137,.93)
 words(g,f.note[0],x,121 if zh else 138,511-x)
 if zh:g.txt(f.note[1],x,180,16,g.SLATE,0,511-x)
 var y=227
 if large:
  var single=f.choices.size()==1
  Art.draw(g,id,273,272 if single else 256,1.25 if single else .98)
  y=351 if single else 314
 g.txt(prompt(g,f,p),273,y,17,g.TEAL if f.message=="" else RUST,1,487)
 var top=y+21
 var row=(height-10-top)/f.choices.size()
 for i in f.choices.size():
  var choice=f.choices[i]
  var op=choice[0]
  var pair=choice[1]
  var box=g.rect(18,top+row*i,510,row-8)
  var color=g.PAPER if quiz or op=="close" else (g.MINT if i else g.GOLD)
  if f.scene in ["plan","letter"]:color=g.GOLD
  g.card(box,color,14,3,Color("173f450f"))
  var center=box.get_center().y-g.origin.y
  g.txt(pair[0],273,center-12 if zh else center-1,19,g.INK,1,480)
  if zh:g.txt(pair[1],273,center+12,15,g.SLATE,1,470)
  g.hit(box,C+op)

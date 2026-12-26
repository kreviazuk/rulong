extends RefCounted

const Book=preload("res://scripts/features/dawn_book.gd")
const Places=preload("res://scripts/features/world_places.gd")
const C="screen/dawn/"
const WIDTH=530.
const DEEP=Color("123a42")
const PAPER=Color("fff8e7")
const SKY=Color("b5e1e0")
const RUST=Color("c75636")
const BUTTER=Color("ffd375")
const LABELS=[
 ["The apartments","Bayview Apartments"],["White Sand Beach","White Beach"],["Lighthouse Island","Lighthouse Island"]]
# Break at a phrase boundary in the portrait panel. Speech and the notebook
# keep the uninterrupted sentence.
const SECOND_LINE={
 "nell":"with the same","pin":"Gus saw","beach_route":"at White Sand Beach",
 "gus":"by the tide pools","island_route":"on Lighthouse Island",
 "rowan":"My sister","dawn":"before the boats"}
const REPLIES={
 "nell":["What did you find?","What did you find?","ask"],
 "pin":["I'll try to return it.","Try · return","take"],
 "beach_route":["Take me to White Sand Beach.","White · sand · beach","go"],
 "gus":["Can I see the sketch?","See · sketch","sketch"],
 "island_route":["Let's go to Lighthouse Island.","Lighthouse · island","go"],
 "rowan":["Here you go. Why so early?","Here · why · early","return_pin"],
 "dawn":["Show me this morning's footage.","Show · morning's · footage","watch"]}

static func draw(g,f):
 g.ui.draw_texture_rect(g.venues.coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 if f.mode=="puzzle":sketch(g,f)
 elif f.mode in ["count","choice","card"]:watch(g,f)
 else:talk(g,f)

static func controls(g,f,w):
 g.button(w-211,12,51,45,"",C+"listen",g.GOLD,"sound")
 g.button(w-150,12,79,45,"Hide" if f.cn else "Hints",C+"cn",g.MINT,"",16)
 g.close_btn(w-58,13)

static func talk(g,f):
 g.origin=Vector2(g.view.x-WIDTH-g.margin-12,(g.view.y-359)*.5).round()
 g.card(g.rect(0,0,WIDTH,359),PAPER,25,7,g.WHITE,2)
 g.txt("Alex" if f.mode=="island_route" else f.actor.name,23,34,25,DEEP,0,220)
 controls(g,f,WIDTH)
 g.txt(LABELS[f.person][int(f.cn)],24,83,17,g.TEAL,0,402)
 g.card(g.rect(21,110,488,127),g.WHITE,17,1)
 var line=f.line()
 var at=line[0].find(SECOND_LINE[f.mode])
 var rows=[line[0].left(at).strip_edges(),line[0].substr(at)] if at>0 else [line[0]]
 for i in rows.size():
  g.txt(rows[i],39,(153 if f.cn else 171)+(i-(rows.size()-1)*.5)*30,22,DEEP,0,452)
 if f.cn:g.txt(line[1],39,209,17,g.SLATE,0,453)
 var reply=REPLIES[f.mode]
 g.button(21,256,488,54,reply[0],C+reply[2],g.TEAL,"",19)
 if f.cn:g.txt(reply[1],265,334,16,g.TEAL,1,477)
 elif f.mode.ends_with("_route"):g.txt("You can also follow the gold label on the map.",265,334,15,g.SLATE,1,470)

static func shape(g,points,tone):
 g.ui.draw_colored_polygon(PackedVector2Array(points),tone)

static func gull(g,p,size,tone):
 var path=PackedVector2Array()
 for i in 31:
  var x=(i-15)/15.
  path.append(p+size*Vector2(x,-.34*sin(absf(x)*PI)-absf(x)*.16))
 g.ui.draw_polyline(path,tone,2.6,true)

# The clue is a paper sketch, with a folded corner that turns with the drawing.
static func drawing(g,center,angle):
 g.ui.draw_set_transform(center,angle,Vector2(-1,1))
 g.card(Rect2(-119,-119,238,238),g.PAPER,6,4,Color("d4b783"),1)
 g.card(Rect2(-105,-105,210,181),SKY,3,0)
 g.ui.draw_circle(Vector2(-58,-55),28,BUTTER,true,-1,true)
 g.ui.draw_rect(Rect2(-105,24,210,52),Color("438e99"))
 for i in 20:
  var x=-97.+fposmod(i*42.3,157.)
  var y=30.+fposmod(i*21.1,41.)
  g.ui.draw_line(Vector2(x,y),Vector2(x+12+i%5*5,y),Color("ffefbcc0"),2,true)
 shape(g,[Vector2(-87,53),Vector2(-38,15),Vector2(-6,30),Vector2(51,22),Vector2(85,53)],DEEP)
 shape(g,[Vector2(14,-54),Vector2(-94,-29),Vector2(-94,-57)],Color("fff1a8c8"))
 for i in 5:
  var a=Vector2(14+i*1.65,0)
  var b=Vector2(15.65+i*1.65,0)
  var top=Vector2(18,-41+i*15)
  shape(g,[top-a,top+a,top+b+Vector2.DOWN*15,top-b+Vector2.DOWN*15],g.PAPER if i%2==0 else RUST)
 g.ui.draw_rect(Rect2(-6,-45,48,6),DEEP)
 g.ui.draw_rect(Rect2(3,-67,30,24),DEEP)
 g.ui.draw_rect(Rect2(7,-63,22,16),BUTTER)
 shape(g,[Vector2(-3,-66),Vector2(18,-87),Vector2(39,-66)],RUST)
 g.ui.draw_circle(Vector2(18,-85),4,DEEP,true,-1,true)
 g.ui.draw_circle(Vector2(18,-4),4,DEEP,true,-1,true)
 gull(g,Vector2(-49,-7),18,DEEP)
 g.ui.draw_line(Vector2(-95,94),Vector2(-3,94),Color("dec49a"),2,true)
 g.ui.draw_line(Vector2(8,94),Vector2(62,94),Color("dec49a"),2,true)
 shape(g,[Vector2(119,82),Vector2(82,119),Vector2(82,82)],Color("f5ddaf"))
 g.ui.draw_set_transform(Vector2.ZERO)

static func sheet(g,f,w,h,title):
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("1124358f"))
 g.origin=((g.view-Vector2(w,h))*.5).round()
 g.card(g.rect(0,0,w,h),PAPER,23,5,g.WHITE,2)
 var caption=f.cn and f.mode in ["choice","count"]
 g.txt(title,24,22 if caption else 34,22,DEEP,0,w-248)
 if caption:g.txt(f.line()[1],25,47,16,g.SLATE,0,w-247)
 controls(g,f,w)

static func sketch(g,f):
 sheet(g,f,808,418,"Seaside sketch" if f.cn else "A sketch from the beach")
 g.card(g.rect(21,75,306,325),Color("dbeae1"),17,1)
 drawing(g,g.origin+Vector2(174,212),(f.turns+2)*PI*.5)
 g.button(58,343,232,46,"Turn sketch",C+"turn",g.GOLD)
 g.txt(f.line()[0],352,101,20,DEEP,0,431)
 if f.cn:g.txt(f.line()[1],352,135,16,g.SLATE,0,432)
 for i in 3:
  var label=Places.name_en(17+i)
  if f.cn:label+="    "+Places.name_zh(17+i)
  g.button(351,164+64*i,433,53,label,C+"guess:"+str(i+17),g.TEAL if f.turns==2 else g.PAPER)
 if not f.error.is_empty():g.txt(f.error[int(f.cn)],568,378,17,RUST,1,425)

static func watch(g,f):
 var card=f.mode=="card"
 var picking=f.mode=="choice"
 var title="Rowan's bird card" if f.cn else "Rowan's field notes"
 if not card:title=f.line()[0]
 sheet(g,f,888,470,title)
 var box=g.rect(59,71,770,300)
 g.card(box.grow(6),DEEP,7,0)
 g.ui.draw_texture_rect(f.flock.viewport.get_texture(),box,false)
 if card:
  g.card(g.rect(353,14,250,39),DEEP,19,2)
  var job=["Sketch","Tally"][f.progress.choice]
  if f.cn:job=["Sketch","Journal"][f.progress.choice]
  var note="%d gulls"%f.progress.birds if not f.cn else "%d gulls"%f.progress.birds
  g.txt(job+"    /    "+note,478,33,17,PAPER,1,218)
  g.txt(f.line()[0],35,407 if f.cn else 419,19,DEEP,0,584)
  if f.cn:g.txt(f.line()[1],35,437,16,g.SLATE,0,596)
  g.button(643,397,211,51,"Watch again" if f.cn else "Watch again",C+"watch",g.TEAL)
  return
 if f.hint:
  var i=1
  for p in f.flock.centers():
   var at=(p*box.size+box.position-g.origin-Vector2(0,58)).round()
   g.ui.draw_circle(g.origin+at,17,DEEP,true,-1,true)
   g.txt(i,at.x,at.y-1,18,g.WHITE,1,30)
   i+=1
 if picking:
  for i in 2:
   var x=25+i*425
   var reply=Book.LINES[4+i]
   g.button(x,392,411,48,reply[0],C+"choice:"+str(i),g.TEAL if i==0 else g.GOLD,"",18)
   if f.cn:g.txt(reply[1],x+205,454,15,g.SLATE,1,380)
  return
 g.button(27,396,144,50,"Hide hints" if f.hint else "Hint",C+"hint",g.MINT,"",17)
 var message=f.error[int(f.cn)] if not f.error.is_empty() else ("Count the gulls on the rocks" if f.cn else "Lighthouse Island   /   Dawn")
 g.txt(message,192,420,17,RUST if not f.error.is_empty() else g.SLATE,0,310)
 for i in 3:
  g.button(521+i*115,395,105,53,str(i+3),C+"count:"+str(i+3),g.GOLD,"",21)

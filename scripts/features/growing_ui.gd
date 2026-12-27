extends RefCounted
const C="screen/growing/"
const Book=preload("res://scripts/features/growth_book.gd")
const INKS={"art":Color("bc4560"),"nature":Color("217555"),"science":Color("31588c"),"kindness":Color("bb5a24")}
const GLASS=Color("19333bed")

func paint(g,f):
 match f.mode:
  "album":album(g,f)
  "stats":stats(g,f)
  "party","celebrate","memory":party(g,f)
  _:story(g,f)

func portrait(g,f):
 g.card(g.rect(17,68,318,381),g.PAPER,14,3)
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),g.rect(25,76,302,365),false)
 var age=mini(f.year,Book.age(g.s))
 g.card(g.rect(238,86,80,64),GLASS,15,0)
 g.txt("Age %d"%age,278,104,19,g.WHITE,1,72)
 g.txt("%d cm"%f.Look.height(age),278,132,16,g.MINT,1,74)

func album(g,f):
 var s=g.s
 var year=f.year
 var next=Book.next_age(s)
 var stars=Book.stars(s)
 var opened=Book.unlocked(s,year)
 var row=f.entry()
 g.panel(926,466,"Ruby Grows Up","ruby")
 portrait(g,f)
 if not f.memories.is_empty():g.button(483,12,158,46,"Yesterday",C+"echo",g.MINT,"chat",17)
 g.button(653,12,191,46,"Stars  %d   ·   Interests"%stars,C+"stats",g.GOLD,"play_stars",17)
 for i in 9:
  var y=i+4
  var ink=g.TEAL if y==year else (g.PAPER if y<next else g.GOLD if y==next and Book.ready(s) else g.PALE)
  g.button(350+i*62,69,57,48,"%d yr"%y,C+"year:"+str(y),ink,"",17)
 g.txt(row.title,354,151,25,g.INK,0,301)
 if opened:
  var day=Book.birthdays(s)[year-4].day
  g.button(677,129,224,46,"Day %d · Replay party"%day,C+"memory",g.MINT,"cupcake",16)
 else:
  g.txt("Birthday at %d"%year,894,151,19,g.TEAL,2,200)
 var chosen=Book.wish(s,year)
 for i in 2:
  var ep=row.episodes[i]
  var record=Book.lessons(s).get(Book.key(year,i),{})
  var top=186+i*78
  var box=g.rect(350,top,553,68)
  g.card(box,g.PAPER if opened else Color("f7e9ce"),15,2)
  g.card(g.rect(365,top+14,68,40),INKS[ep.tag] if opened else g.SLATE,12,0)
  g.txt(Book.TAGS[ep.tag],399,top+34,17,g.WHITE,1)
  g.txt(ep.title,450,top+33,21,g.INK,0,207)
  if opened:
   var label="On your own" if record.get("mastered",false) else "Practice again" if not record.is_empty() else "Birthday wish" if chosen==i else "Let's chat"
   g.txt(label,793,top+34,16,g.TEAL,2,130)
   g.card(g.rect(807,top+11,82,46),g.GOLD if chosen==i and record.is_empty() else g.MINT,13,0)
   g.txt("Start" if record.is_empty() else "Retry",848,top+34,17,g.INK,1)
   g.hit(box,C+"story:"+str(i))
  else:g.txt("After birthday",881,top+34,16,g.SLATE,2,160)
 var target=next if opened else year
 if target<=12:
  var goal=Book.GOALS[target-4]
  var label="Age %d needs %d more stars"%[target,maxi(0,goal-stars)]
  if target>next and goal<=stars:label="Celebrate Ruby turning %d first"%next
  if target==next and Book.ready(s):label="Party ready"
  g.txt(label,356,359,17,g.TEAL,0,390)
  g.txt("%d / %d"%[stars,goal] if goal>0 else "No stars needed",899,359,16,g.SLATE,2,132)
  g.bar(353,377,547,1. if goal==0 else float(stars)/goal)
 else:
  var best=Book.favorite(s)
  g.txt("Favorite · "+Book.TAGS[best]+"    ·    Stories saved %d / 18"%Book.lessons(s).size(),356,363,18,g.TEAL)
 if Book.ready(s):
  var action="Resume party at age %d"%next if not Book.party(s).is_empty() else "Celebrate Ruby turning %d"%next
  g.button(350,395,553,51,action+"    ·    20 min",C+"begin",g.TEAL,"cupcake",19)
 elif next<=12:g.button(350,395,553,51,"Where to earn stars",C+"stats",g.TEAL,"play_stars",18)
 else:g.button(350,395,553,51,"See how Ruby grew",C+"stats",g.TEAL,"book",18)

func stats(g,_f):
 g.panel(838,452,"Stars & interests","play_stars")
 g.card(g.rect(20,69,385,360),g.PAPER,17,2)
 g.txt("Growth stars    %d"%Book.stars(g.s),42,101,22,g.TEAL)
 var row=0
 var counts=Book.sources(g.s)
 for label in counts:
  g.txt(label,44,143+row*35,17,g.INK)
  g.txt(str(counts[label]),376,143+row*35,18,g.TEAL,2)
  row+=1
 g.txt("Earn a star once per activity. Practice doesn't add stars.",43,400,16,g.SLATE,0,347)
 g.card(g.rect(421,69,396,360),g.NAVY,17,2)
 var tag=Book.favorite(g.s)
 var scores=Book.interests(g.s)
 g.txt("Ruby's interests" if tag=="" else "Ruby's favorite · "+Book.TAGS[tag],445,103,22,g.CREAM)
 row=0
 for item in scores:
  var y=155+row*49
  g.txt(Book.TAGS[item],446,y,18,g.MINT)
  g.bar(501,y-4,225,float(scores[item])/maxi(6,scores.values().max()),g.GOLD)
  g.txt(str(scores[item]),784,y,19,g.CREAM,2)
  row+=1
 g.txt("Birthday wish +2   ·   New story +1",444,362,17,g.GOLD,0,352)
 g.txt("Her hair clip changes with her favorite interest.",444,399,16,g.WHITE,0,352)

func voice(g,f,pair,x,y,w,h,dark=true,cmd="listen"):
 g.card(g.rect(x,y,w,h),GLASS if dark else g.PAPER,16,3)
 g.venues.people.ruby.ui.lines(g,pair[0],x+17,y+h*.5-(14 if f.cn else 0),w-89,20,g.WHITE if dark else g.INK,true)
 if f.cn:g.txt(pair[1],x+17,y+h-19,16,g.MINT if dark else g.SLATE,0,w-88)
 g.button(x+w-62,y+h*.5-24,50,48,"",C+cmd,g.GOLD if dark else g.MINT,"sound")
func cn_toggle(g,f,x,y):
 g.button(x,y,94,46,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
func party(g,f):
 var mid=g.view.x*.5
 var b=g.view.y
 var w=clampf(g.view.x,b*1.95,b*2.2)
 var image=Rect2(mid-w*.5,0,w,b)
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("271633"))
 g.ui.draw_texture_rect(f.stage.viewport.get_texture(),image,false)
 if f.photo:
  g.hit(Rect2(Vector2.ZERO,g.view),C+"photo")
  return
 var row=f.entry()
 var x=mid-462
 g.card(g.rect(x,18,145,48),g.GOLD,20,2)
 g.pic("cupcake",x+26,42,35)
 g.txt("Ruby  ·  Age %d"%f.year,x+90,42,18,g.INK,1,96)
 voice(g,f,f.speech,x+158,8,591,82)
 cn_toggle(g,f,x+762,19)
 g.close_btn(x+878,21)
 if f.mode!="party":
  var choice=Book.wish(g.s,f.year)
  var wish=row.wishes[choice]
  voice(g,f,[wish.en,wish.zh],x,b-89,543,80,false,"wish")
  g.button(x+556,b-89,147,80,"Photo",C+"photo",g.MINT,"",19)
  g.button(x+715,b-89,209,80,"Play · "+row.episodes[choice].title,C+"story",g.GOLD,"",19)
  if f.mode=="memory":g.button(x,80,145,45,"Party starts",C+"opening",g.PAPER,"sound",16)
  return
 var p=Book.party(g.s)
 if p.choice<0:
  for i in 2:
   var data=row.wishes[i]
   var a=x+i*470
   var box=g.rect(a,b-98,453,89)
   g.card(box,g.PAPER,17,3)
   g.card(g.rect(a+11,b-91,60,75),INKS[data.tag],13,0)
   g.txt(Book.TAGS[data.tag],a+41,b-54,17,g.WHITE,1)
   g.venues.people.ruby.ui.lines(g,data.en,a+82,b-(67 if f.cn else 54),300,18,g.INK,true)
   if f.cn:g.txt(data.zh,a+82,b-29,15,g.SLATE,0,300)
   g.hit(g.rect(a,b-98,391,89),C+"choose:"+str(i))
   g.button(a+393,b-78,48,49,"",C+"sample:"+str(i),g.MINT,"sound")
 elif p.lit<3:
  if f.prompt:
   var pos=image.position+f.stage.candle_pos(f.stage.order[int(p.lit)])*image.size
   var radius=23.+sin(g.time*6.)*3.
   g.ui.draw_circle(pos,radius+2,Color("ad471775"),false,5,true)
   g.ui.draw_circle(pos,radius,g.WHITE,false,3,true)
  for i in 3:
   var q=image.position+f.stage.candle_pos(i)*image.size
   g.hit(Rect2(q-Vector2(30,33),Vector2(60,86)),C+"light:"+str(i))
  g.card(g.rect(mid-119,b-62,238,46),GLASS,23,2)
  g.txt("Light candles     %d / 3"%p.lit,mid,b-39,19,g.CREAM,1)
 else:g.button(mid-125,b-71,250,56,"Blow out candles",C+"blow",g.GOLD,"cupcake",20)

func story(g,f):
 var ep=f.episode()
 var label="Age %d   ·   "%f.year+ep.title
 if f.mode=="echo":label="Yesterday    ·    "+ep.title
 g.panel(926,466,label,"ruby")
 cn_toggle(g,f,749,12)
 portrait(g,f)
 voice(g,f,f.speech,350,69,554,96)
 if f.mode in ["reply","echo"]:
  voice(g,f,[" ".join(ep.say),ep.meaning],350,179,554,100,false,"answer")
  if f.mode=="echo":
   g.txt("Ruby remembers what you said yesterday",627,329,21,g.TEAL,1)
   var more=f.echo_index+1<f.memories.size()
   g.button(350,381,554,62,"One more" if more else "Back to growth",C+"next" if more else "back",g.GOLD,"book")
   return
  var mark="Growth star +1    ·    "+Book.TAGS[ep.tag]+" +1" if f.fresh else "Practice done"
  g.txt(mark+("    ·    No help" if f.clean else ""),627,331,20,g.TEAL,1,524)
  g.button(350,382,171,62,"Again",C+"again",g.PAPER,"",17)
  g.button(531,382,175,62,"Growing up","back",g.MINT,"book",17)
  g.button(716,382,188,62,"Another story",C+"other",g.GOLD,"",17)
  return
 g.card(g.rect(350,177,554,101),g.PAPER,16,2)
 var complete=f.picked.size()==f.pieces.size()
 if f.cn:g.txt(ep.meaning,366,201,16,g.SLATE,0,445)
 var words=" ".join(f.answer())
 if words.is_empty():words="What would you say?" if f.hidden else "Tap phrases to answer Ruby"
 g.venues.people.ruby.ui.lines(g,words,366,239 if f.cn else 225,446,20,g.TEAL if f.picked.is_empty() else g.INK,not f.picked.is_empty())
 if not f.picked.is_empty():g.button(825,201,66,50,"Undo",C+"undo",g.MINT,"",16)
 if f.hidden:
  g.button(350,316,554,78,"Ready for phrases",C+"reveal",g.GOLD,"",19)
  return
 if complete:
  g.button(350,300,554,56,"Listen, then repeat the sentence",C+"answer",g.MINT,"sound",18)
  g.button(350,373,554,70,"Tell Ruby",C+"respond",g.TEAL,"chat",21)
  return
 var columns=2 if f.pieces.size()==4 else 3
 var w=564./columns-10.
 for j in f.pieces.size():
  var i=f.pieces[j]
  var x=350+(j%columns)*(w+10)
  var y=291+(j/columns)*57+(26 if f.pieces.size()==3 else 0)
  if i in f.picked:g.card(g.rect(x,y,w,49),g.PALE,14,0)
  else:
   var bg=g.GOLD if f.hint and i==f.picked.size() else g.CORAL if i==f.wrong else g.PAPER
   g.button(x,y,w,49,ep.say[i],C+"piece:"+str(i),bg,"",18,true)
 var status="%d / %d    ·    "%[f.picked.size(),f.pieces.size()]
 status+="Try another phrase" if f.wrong>=0 else "Repeat the highlighted phrase" if f.hint else "Say it first, then build the sentence"
 g.txt(status,352,426,16,g.CORAL if f.wrong>=0 else g.TEAL,0,379)
 g.button(756,404,148,44,"Hint",C+"hint",g.MINT,"sound",16)

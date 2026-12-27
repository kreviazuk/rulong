extends RefCounted

const Book=preload("res://scripts/features/word_park_book.gd")
const C="screen/word_park/"
const SKY=Color("d9eff1")
const PEACH=Color("ffddc4")
const LEMON=Color("ffe8a8")
const LILAC=Color("e2e2fc")
const TINT=[SKY,PEACH,Color("d4efde"),LEMON,LILAC,PEACH,SKY,LEMON,Color("d4efde"),SKY,LILAC,PEACH]
const CABINS=[Color("f88669"),Color("ffd266"),Color("70dfc1"),Color("f7a6b8"),Color("80b8ed")]

func draw(g,f):
 var coast=g.venues.coast
 if not coast.active or not is_instance_valid(coast.stage):return
 g.ui.draw_texture_rect(coast.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
 match f.mode:
  "home":home(g,f)
  "levels":levels(g,f)
  "preview":preview(g,f)
  "picture":picture(g,f)
  "quiz":quiz(g,f)
  "result":result(g,f)

func heading(g,f,title,icon):
 if f.mode=="preview":
  g.panel(936,466,"",icon,C+"exit")
  g.txt(title,69,34,24,g.INK,0,345)
  g.button(423,12,160,46,g.quest.Hunt.entry_label(g),C+"wordhunt:open",g.GOLD,"",17,true)
 else:g.panel(936,466,title,icon,C+"exit")
 g.pic("cash",741,35,32)
 g.txt("$%d"%g.s.cash,765,34,20,g.INK,0,102)
 if f.mode!="home":
  g.button(595,12,115,46,"Back","back",SKY,"",17)

# A miniature of the wheel at the gate. Keep each gondola upright.
func wheel(g,x,y):
 var hub=g.origin+Vector2(x,y)
 for i in [-1,1]:
  g.ui.draw_line(hub,hub+Vector2(i*39,67),Color("68bdb3"),7,true)
 g.ui.draw_circle(hub,55,g.GOLD,false,3,true)
 g.ui.draw_circle(hub,49,Color("53ada5"),false,2,true)
 for i in 10:
  var tip=hub+Vector2.from_angle(i*TAU/10.+g.time*.18)*55
  g.ui.draw_line(hub,tip,Color("fff4ce9a"),1.8,true)
  g.ui.draw_circle(tip,3,g.PAPER,true,-1,true)
  g.card(Rect2(tip+Vector2(-8,2),Vector2(16,14)),CABINS[i%5],5,0)
  g.card(Rect2(tip+Vector2(-6,5),Vector2(12,5)),g.NAVY,2,0)
 g.ui.draw_circle(hub,14,g.GOLD,true,-1,true)
 g.ui.draw_circle(hub,10,g.CORAL,true,-1,true)
 g.txt("★",x,y-1,13,g.WHITE,1,20)
 g.card(g.rect(x-57,y+66,114,5),g.GOLD,2,0)

func home(g,f):
 var b=f.book
 heading(g,f,"Word Park","play_castle")
 var count=b.missed_count
 var verbs=b.areas[12]
 g.button(309,12,233,46,"Verb drills  %d/%d"%[verbs.done,verbs.total],C+"zone:12",LEMON,"planner",16)
 if count>0:g.button(554,12,156,46,"Mistakes · %d"%count,C+"review",PEACH,"book",16)
 else:g.txt("No mistakes",636,34,16,g.SLATE,1,146)
 g.card(g.rect(18,69,251,378),g.NAVY,20,2)
 wheel(g,143,147)
 g.txt("W O R D   P A R K",143,242,15,g.GOLD,1,211)
 g.txt("Learned  %d / %d  words"%[b.studied,b.words.size()],143,280,21,g.WHITE,1,219)
 g.bar(41,304,205,float(b.studied)/b.words.size(),g.GOLD)
 g.txt("Cleared  %d / %d"%[b.cleared,b.levels.size()],143,340,17,g.MINT,1,216)
 var label="Resume level %d"%(f.level+1)
 if b.studied==0 and not b.progress.has("last"):label="Start level 1"
 elif b.cleared==b.levels.size():label="All clear · Review"
 g.button(34,375,219,55,label,C+"resume",g.GOLD,"",19)
 for i in 12:
  var area=b.areas[i]
  var x=284+i%4*161
  var y=69+i/4*111
  var box=g.rect(x,y,151,101)
  g.card(box,TINT[i],16,2)
  g.pic(area.icon,x+29,y+28,33)
  g.txt(area.title,x+53,y+28,18,g.INK,0,92)
  g.txt("%d / %d  words"%[area.done,area.total],x+75,y+60,16,g.SLATE,1,135)
  g.bar(x+14,y+80,123,float(area.done)/area.total)
  g.hit(box,C+"zone:"+str(i))
 g.card(g.rect(284,403,634,44),g.CREAM,12,0)
 g.txt("First correct answer +$%d per word    ·    First clear +$%d    ·    No repeat rewards"%[Book.WORD_REWARD,Book.BONUS],601,425,16,g.INK,1,606)

func levels(g,f):
 var a=f.book.areas[f.zone]
 heading(g,f,a.title+"    ·    %d / %d  words"%[a.done,a.total],a.icon)
 var first=f.sheet*f.PER_PAGE
 var total=a.levels.size()
 for n in mini(f.PER_PAGE,total-first):
  var level=a.levels[first+n]
  var complete=level.done==level.words.size()
  var x=18+n%4*227
  var y=70+n/4*106
  var box=g.rect(x,y,217,96)
  g.card(box,g.MINT if complete else (LEMON if level.done else SKY),15,2)
  g.txt("Level %d"%(level.number+1),x+15,y+22,16,g.SLATE,0,107)
  var count=("✓  " if complete else "")+"%d/%d"%[level.done,level.words.size()]
  g.txt(count,x+202,y+22,16,g.TEAL,2,84)
  g.txt(level.title,x+15,y+53,19,g.INK,0,130)
  g.txt("p. %d"%int(level.words[0][Book.SOURCE]),x+201,y+54,14,g.SLATE,2,52)
  g.bar(x+15,y+76,187,float(level.done)/level.words.size())
  g.hit(box,C+"level:"+str(level.number))
 if first>0:g.button(18,395,152,54,"←  Previous",C+"prev",g.PALE,"",17)
 if first+f.PER_PAGE<total:g.button(766,395,152,54,"Next  →",C+"more",g.GOLD,"",17)
 g.txt("%d levels      ·      Page %d / %d"%[total,f.sheet+1,ceili(float(total)/f.PER_PAGE)],468,421,18,g.SLATE,1,548)

func title(f):
 var data=f.book.levels[f.level]
 return "Mistakes" if f.review else "Level %d    ·    %s"%[f.level+1,data.title]

func preview(g,f):
 heading(g,f,title(f),"book")
 var known=f.book.progress.known
 var todo=0
 for word in f.cards:
  if not known.has(word[Book.ID]):todo+=1
 var range_text="Page %d"%int(f.cards.front()[Book.SOURCE])
 if f.cards.back()[Book.SOURCE]!=f.cards.front()[Book.SOURCE]:
  range_text="Pages %d–%d"%[f.cards.front()[Book.SOURCE],f.cards.back()[Book.SOURCE]]
 var info="%d words"%f.cards.size() if f.review else range_text+"    ·    %d new"%todo
 var tip="Tap a card to hear the word." if f.pictures.is_empty() else "Tap a picture to enlarge it or a word to hear it."
 g.txt(info+"    ·    "+tip,26,78,16,g.SLATE,0,870)
 for i in f.cards.size():
  var done=known.has(f.cards[i][Book.ID])
  var bg=LEMON if i==f.spoken else (g.MINT if done else SKY)
  if f.grid:picture_card(g,f,i,bg,done)
  else:list_card(g,f,i,bg,done)
 var note="Up to $%d left to earn"%(todo*Book.WORD_REWARD+Book.BONUS) if todo else "Already cleared. No repeat rewards."
 if f.review:note="Correct answers leave this list. New words still earn rewards."
 g.txt(note,25,425,17,g.TEAL,0,527)
 var label="Review mistakes" if f.review else ("Play %d words"%todo if todo else "Practice again")
 g.button(620,399,298,53,label,C+"start",g.TEAL,"",19)

func illustration(g,texture,box):
 if texture is String:
  var center=box.get_center()-g.origin
  var size=mini(96,int(box.size.y*.65))
  var n=int(texture) if texture.is_valid_int() else 0
  var dots=n>0 and n<=10
  var percent=texture.ends_with("%")
  var offset=box.size.y*.15 if dots or percent else 0
  g.txt(texture,center.x,center.y-offset,size,g.TEAL,1,box.size.x*.94)
  if percent:
   var w=box.size.x*.76
   g.bar(center.x-w*.5,center.y+box.size.y*.26,w,float(texture.trim_suffix("%"))/100.0,g.CORAL)
  if dots:
   var step=minf(box.size.y*.15,box.size.x/11)
   for i in n:
    var p=box.get_center()+Vector2((i-(n-1)*.5)*step,box.size.y*.25)
    g.ui.draw_circle(p,step*.39,g.GOLD if i<5 else g.CORAL,true,-1,true)
  return
 var extent=texture.get_size()
 var size=extent*minf(box.size.x/extent.x,box.size.y/extent.y)
 g.ui.draw_texture_rect(texture,Rect2(box.get_center()-size*.5,size),false)

func picture_card(g,f,i,bg,done):
 var word=f.cards[i]
 var columns=ceili(f.cards.size()/2.0)
 var stride=910.0/columns
 var w=stride-10
 var x=18+i%columns*stride
 var y=99+i/columns*149
 var box=g.rect(x,y,w,140)
 g.card(box,bg,14,2)
 g.card(g.rect(x+3,y+3,w-6,87),g.WHITE,11,0)
 illustration(g,f.pictures[i],g.rect(x+8,y+6,w-16,81))
 var part=f.regions[word[Book.ID]]
 var marker=part[1]
 if part.size()>=7 and marker!="" and f.pictures.values().count(f.pictures[i])>1:
  g.card(g.rect(x+6,y+6,27,22),g.TEAL,8,0)
  g.txt(marker,x+19,y+17,14,g.WHITE,1,24)
 if done:
  g.card(g.rect(x+w-29,y+6,22,22),g.MINT,11,0)
  g.txt("✓",x+w-18,y+17,15,g.TEAL,1,20)
 g.raw_txt(word[Book.EN],x+w/2,y+103,18,g.INK,1,w-14)
 g.raw_txt(g.language.clue(word),x+w/2,y+126,15,g.SLATE,1,w-14)
 g.hit(g.rect(x,y,w,90),C+"picture:"+str(i))
 g.hit(g.rect(x,y+90,w,50),C+"speak:"+str(i))

# Keep the wider list for long phrases and partially illustrated lessons.
func list_card(g,f,i,bg,done):
 var word=f.cards[i]
 var x=18+i%2*455
 var y=101+i/2*59
 var box=g.rect(x,y,445,53)
 g.card(box,bg,12,1)
 var pad=48
 if f.pictures.has(i):
  pad=84
  g.card(g.rect(x+4,y+3,70,47),g.WHITE,9,0)
  illustration(g,f.pictures[i],g.rect(x+8,y+5,62,43))
  g.hit(g.rect(x,y,78,53),C+"picture:"+str(i))
 else:g.pic("sound",x+25,y+26,26)
 g.raw_txt(word[Book.EN],x+pad,y+15,19,g.INK,0,433-pad)
 g.raw_txt(g.language.clue(word),x+pad,y+38,15,g.SLATE,0,396-pad)
 if done:g.txt("✓",x+421,y+36,16,g.TEAL,1,25)
 var inset=78 if f.pictures.has(i) else 0
 g.hit(g.rect(x+inset,y,445-inset,53),C+"speak:"+str(i))

func picture(g,f):
 var word=f.cards[f.spoken]
 var part=f.regions[word[Book.ID]]
 var marker=part[1]
 var order=f.pictures.keys()
 heading(g,f,title(f),"book")
 g.card(g.rect(18,73,458,372),g.WHITE,18,2)
 illustration(g,f.pictures[f.spoken],g.rect(30,85,434,348))
 g.card(g.rect(490,73,428,372),g.NAVY,18,2)
 var source="Page %d"%int(word[Book.SOURCE])
 if marker=="art":source+="    ·    Extra picture"
 elif part.size()>=7:
  if part[2]!=word[Book.SOURCE]:source+="    ·    See page %d"%int(part[2])
  if marker!="":source+="    ·    Picture "+marker
 g.txt(source,515,106,17,g.MINT,0,245)
 g.txt("%d / %d"%[order.find(f.spoken)+1,order.size()],893,106,17,g.MINT,2,108)
 g.raw_txt(word[Book.EN],704,186,34,g.WHITE,1,396)
 g.raw_txt(g.language.clue(word),704,239,24,g.MINT,1,392)
 g.button(606,285,196,53,"Listen",C+"listen",g.GOLD,"sound",18)
 if order.size()>1:
  g.button(512,370,184,53,"←  Previous",C+"before",SKY,"",17)
  g.button(712,370,184,53,"Next  →",C+"after",SKY,"",17)
 else:g.button(606,370,196,53,"Back to cards","back",SKY,"",17)

func quiz(g,f):
 var word=f.queue[0]
 var completed=f.round_size-f.queue.size()
 var checked=f.picked!=-1
 var ok=f.picked==f.right
 var level=f.book.levels[f.book.owner[word[Book.ID]]]
 heading(g,f,title(f),"play_stars")
 g.bar(22,70,760,float(completed+(1 if ok else 0))/f.round_size)
 g.txt("Correct %d / %d"%[completed+(1 if ok else 0),f.round_size],913,73,16,g.SLATE,2,133)
 g.card(g.rect(18,94,900,112),g.NAVY,18,2)
 var direction="Pick the word" if f.reverse else "Pick the clue"
 g.txt("%s    ·    %s    ·    Page %d"%[level.title,direction,int(word[Book.SOURCE])],468,119,16,g.MINT,1,744)
 # Two different answers can share a gloss. Keep the original clue in
 # that round so the player never has to guess between identical options.
 var clues=f.options.map(func(row):return g.language.clue(row))
 var ambiguous=false
 for value in clues:
  if clues.count(value)>1:ambiguous=true
 if ambiguous:clues=f.options.map(func(row):return row[Book.CLUE])
 g.raw_txt(clues[f.right] if f.reverse else word[Book.EN],468,163,34,g.WHITE,1,718)
 if not f.reverse or checked:g.button(836,129,63,55,"",C+"listen",g.GOLD,"sound")
 for i in f.options.size():
  var x=18+i%2*455
  var y=222+i/2*77
  var box=g.rect(x,y,445,66)
  var good=checked and i==f.right
  var bad=checked and i==f.picked and not ok
  var bg=g.MINT if good else (PEACH if bad else SKY)
  g.card(box,bg,16,2,g.TEAL if good else (g.CORAL if bad else null),2)
  g.ui.draw_circle(g.origin+Vector2(x+32,y+33),18,g.PAPER,true,-1,true)
  g.txt("✓" if good else ("×" if bad else "ABCD"[i]),x+32,y+32,19,g.INK,1,30)
  g.raw_txt(f.options[i][Book.EN] if f.reverse else clues[i],x+65,y+32,22,g.INK,0,364)
  if not checked:g.hit(box,C+"pick%d:%d"%[f.serial,i])
 if checked:
  var message="Correct. You know this one!" if ok else "Take another look. Try again soon."
  if f.payout:message="Correct  +$%d"%f.payout
  if f.payout>Book.WORD_REWARD:message+="   Includes $%d clear bonus"%Book.BONUS
  g.txt(message,24,396,18,g.TEAL if ok else g.CORAL,0,609)
  g.raw_txt(word[Book.EN]+"    ·    "+g.language.clue(word),24,431,18,g.INK,0,601)
  g.button(646,386,272,62,"Results" if ok and f.queue.size()==1 else "Next  →",C+"next:"+str(f.serial),g.TEAL,"",20)
 else:
  g.txt("Missed words return. Correct answers save automatically.",25,411,17,g.SLATE,0,610)
  g.txt("Earned  $%d"%f.earned,909,411,19,g.TEAL,2,260)

func result(g,f):
 heading(g,f,title(f),"play_stars")
 g.card(g.rect(18,72,900,294),g.NAVY,20,2)
 wheel(g,180,205)
 g.txt("Review complete" if f.review else "Level cleared!",572,126,31,g.WHITE,1,565)
 g.txt("Correct %d    ·    Retries %d"%[f.round_size,f.errors],572,180,20,g.MINT,1,554)
 g.txt("Earned   +$%d"%f.earned,572,237,30,g.GOLD,1,562)
 var note="Paid"
 if f.bonuses:note="New words $%d    +    First clear $%d"%[f.earned-f.bonuses*Book.BONUS,f.bonuses*Book.BONUS]
 if f.earned==0:note="Rewards claimed. Practice round only."
 g.txt(note,572,294,17,g.WHITE,1,565)
 g.button(18,389,212,58,"Back to park",C+"home",g.PALE,"",18)
 if not f.review:
  g.button(244,389,208,58,"Levels","back",SKY,"",18)
  g.button(466,389,201,58,"Practice again",C+"again",SKY,"",18)
  if f.book.cleared<f.book.levels.size():g.button(682,389,236,58,"Continue  →",C+"next",g.TEAL,"",19)
 elif f.book.missed_count>0:
  g.button(636,389,282,58,"Review mistakes",C+"again",g.TEAL,"",18)

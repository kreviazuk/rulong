extends RefCounted

const Book=preload("res://scripts/features/daily_book.gd")
const Face=preload("res://scripts/features/friend_story_ui.gd")
const Events=preload("res://scripts/features/daily_events.gd")
const Skills=preload("res://scripts/features/daily_skills.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const C="screen/daily/"
const DEEP=Color("204859")
const JADE=Color("217369")
const MILK=Color("fffdf5")
const MINT=Color("d5f1df")
const PEACH=Color("ffdfca")
const PINK=Color("f6d9e1")
const LILAC=Color("ece1fa")
const BLUE=Color("d9eafe")
const GOLD=Color("ffdf90")
const RUST=Color("aa442d")
const TITLES={"home":"My Life","care":"Self Care","profile":"Profile","skills":"Life Skills","practice":"Workshop","event":"Today's Mail","legacy":"Family Album","confirm":"Pass It On"}
const ICONS=["cupcake","bolt","rain","house","chat","play_stars"]
const INKS=[Color("ae591f"),Color("b08813"),Color("2d7dac"),Color("7164ad"),Color("b94b72"),Color("168572")]

static func home(g,f):
 var a=Book.read(g.s)
 var name=Book.name_of(g.s)
 var dream=int(a.get("wish",0))
 var score=Book.progress(g.sim,dream)
 var done=Book.earned(g.s,dream)
 var ready=score>=Book.TARGETS[dream] and not done
 g.card(g.rect(19,70,300,289),DEEP,19,3)
 g.ui.draw_circle(g.origin+Vector2(80,131),46.,GOLD,true,-1,true)
 Face.portrait(g,0,34,82,92)
 g.txt(name,143,104,24,g.WHITE,0,160)
 g.txt("Age %d   ·   %s"%[Book.age(g.s),Book.TRAITS[int(a.get("nature",0))]],143,136,17,MINT,0,154)
 g.txt(Book.mood(g.s),143,164,17,GOLD,0,156)
 if ready:
  g.button(34,201,270,57,Book.DREAMS[dream]+"  ·  Claim",C+"claim",g.GOLD,"",18)
 else:
  g.txt("Wish    "+Book.DREAMS[dream],36,205,17,g.WHITE,0,260)
  g.txt("Done" if done else "%d / %d"%[score,Book.TARGETS[dream]],295,205,15,GOLD,2)
  g.bar(36,223,261,float(score)/Book.TARGETS[dream],GOLD)
  g.txt(Book.MISSIONS[dream],36,253,16,MINT,0,258)
 g.button(34,283,270,57,"Profile, wishes & outfits",C+"profile",MILK,"stand",18)
 for i in 6:
  var x=333+(i%3)*194
  var y=70+(i/3)*91
  var box=g.rect(x,y,185,82)
  var n=Book.value(g.s,Book.NEEDS[i])
  g.card(box,PEACH if n<24 else MILK,15,2)
  g.pic(ICONS[i],x+28,y+30,31)
  g.txt(Book.LABELS[i],x+52,y+29,18,g.INK,0,76)
  g.txt(str(n),x+166,y+29,19,RUST if n<24 else INKS[i],2)
  g.bar(x+14,y+56,156,n/100.,RUST if n<24 else INKS[i])
  g.hit(box,C+"need:"+str(i))
 var event=Events.today(g.s)
 var replied=a.get("response",0)==g.s.day
 var invite=g.Life.Picnic.current(g.s)
 if not invite.is_empty() and invite.sent<g.s.day:
  g.button(220,12,242,44,g.Life.PEOPLE[invite.who]+"'s Birthday Picnic",C+"picnic",g.GOLD,"cupcake",17)
 var letter=g.rect(333,254,573,105)
 g.card(letter,MINT if replied else PEACH,16,3)
 Face.portrait(g,event[1],346,261,87)
 g.txt(g.Life.PEOPLE[event[1]]+"   /   "+Events.ROWS[event[0]][0],445,284,19,DEEP,0,325)
 var booked=event[0]==Events.BIRTHDAY_PICNIC and invite.get("state")=="booked"
 g.txt(g.venues.picnic.summary(g) if booked else Events.ROWS[event[0]][2],445,321,16,g.SLATE,0,327)
 g.button(777,277,112,57,"View" if booked else ("Review" if replied else "Reply"),C+"event",MILK if replied else g.GOLD,"",18)
 g.hit(g.rect(333,254,432,105),C+"event")
 for i in 5:
  var x=19+179*i
  g.button(x,376,170,68,["Life Skills","Family & Friends","Hobbies","Family Album","Town Life"][i],C+["skills","people","hobbies","legacy","lights"][i],[BLUE,PINK,MINT,LILAC,g.GOLD][i],["terminal","chat","play_meadow","stories","house"][i],18)

static func draw(g,f):
 g.panel(926,466,TITLES[f.mode],"house")
 g.txt(f.message if f.message!="" else "%s    %s      $%d"%[g.sim.day_label(),g.sim.time_label(),g.s.cash],842,34,17,RUST if f.message!="" else JADE,2,367 if f.mode=="home" else 582)
 if f.mode=="home":home(g,f)
 elif f.mode=="care":care(g,f.selected)
 elif f.mode=="profile":profile(g,f)
 elif f.mode=="skills":skills(g,f)
 elif f.mode=="practice":practice(g,f)
 elif f.mode=="event":letter(g)
 elif f.mode=="legacy":history(g,f)
 elif f.mode=="confirm":handoff(g)

static func care(g,i):
 var row=Events.CARE[i]
 var value=Book.value(g.s,Book.NEEDS[i])
 g.card(g.rect(20,75,886,276),[PEACH,GOLD,BLUE,LILAC,PINK,MINT][i],22,3)
 g.ui.draw_circle(g.origin+Vector2(151,209),91.,MILK,true,-1,true)
 g.pic(ICONS[i],151,209,101)
 g.txt(Book.LABELS[i]+"    %d / 100"%value,288,131,24,DEEP)
 g.bar(288,169,558,value/100.,INKS[i])
 g.txt(row[1],288,216,19,DEEP,0,590)
 var cost="   ·   $6" if i==0 and g.s.bread<=0 else ""
 g.txt("%d min"%row[2]+cost,288,270,18,JADE)
 g.button(20,376,280,66,"Back",C+"back",MILK)
 g.button(316,376,590,66,row[0] if value<100 else "No need right now.",C+"act" if value<100 else "",g.GOLD if value<100 else g.PALE)

static func profile(g,f):
 var draft=f.draft
 g.card(g.rect(20,69,252,295),MINT,17,3)
 Face.portrait(g,0,65,75,160)
 g.button(33,233,49,50,"←",C+"prev",MILK)
 g.txt(draft.name,146,258,22,DEEP,1,117)
 g.button(209,233,49,50,"→",C+"next",MILK)
 g.txt("Nickname  ·  Age %d"%Book.age(g.s),146,319,17,JADE,1,222)
 g.txt("Personality",297,84,19,DEEP)
 for i in Book.TRAITS.size():
  g.button(297+i*123,106,115,49,Book.TRAITS[i],C+"nature:"+str(i),g.TEAL if i==draft.nature else MILK,"",17)
 g.txt(Book.EFFECT[draft.nature],297,179,17,JADE,0,578)
 g.txt("Life Wish",297,218,19,DEEP)
 for i in Book.DREAMS.size():
  var x=297+(i%2)*309
  var y=241+(i/2)*60
  var completed=Book.earned(g.s,i)
  g.button(x,y,298,51,Book.DREAMS[i]+("   ✓" if completed else ""),C+"wish:"+str(i),g.TEAL if i==draft.wish else MILK,"",18)
 g.button(20,378,252,65,"Wardrobe",C+"wardrobe",BLUE,"stand",18)
 g.txt(Book.MISSIONS[draft.wish],298,411,17,DEEP,0,298)
 g.button(613,378,292,65,"Save profile",C+"save",g.GOLD)

static func skills(g,f):
 for i in Book.SKILLS.size():
  var y=70+i*76
  var key=Book.SKILLS[i]
  var rank=Book.level(g.s,key)
  var box=g.rect(20,y,337,68)
  var active=i==f.selected
  g.card(box,DEEP if active else MILK,14,2)
  g.pic(["cupcake","sound","stories","bolt","terminal"][i],55,y+32,40)
  g.txt(Book.TITLES[i],94,y+21,19,g.WHITE if active else g.INK)
  g.txt("Lv. %d"%rank,333,y+21,17,GOLD if active else JADE,2)
  g.bar(94,y+42,237,Book.points(g.s,key)/25.,g.GOLD if active else JADE)
  g.hit(box,C+"pick:"+str(i))
 var index=f.selected
 var p=Book.points(g.s,Book.SKILLS[index])
 var level=Book.level(g.s,Book.SKILLS[index])
 var goal="Max level reached" if level==5 else "%d more points to level %d"%[Book.RANK[level+1]-p,level+1]
 g.card(g.rect(375,70,531,290),[PEACH,PINK,LILAC,MINT,BLUE][index],18,3)
 g.txt(Book.TITLES[index]+"   /   "+goal,399,110,22,DEEP)
 g.txt("Practice   ·   "+Skills.SOURCES[index],399,157,17,DEEP,0,477)
 g.txt("Practice while happy to earn 1 extra point.",399,197,17,JADE)
 var job=Skills.available(g.sim,index,true)
 g.txt("Job today    "+Skills.PROJECTS[index][2][0],399,259,20,DEEP)
 g.txt("45 min    $%d    One job a day"%Skills.FEES[level] if job=="" else job,399,310,17,JADE,0,460)
 g.button(375,376,261,66,"Practice  ·  20 min",C+"practice",g.GOLD,"",18)
 g.button(648,376,258,66,"Take job",C+"gig" if job=="" else "",g.MINT if job=="" else g.PALE,"",18)

static func practice(g,f):
 var row=Skills.PROJECTS[f.selected][f.task]
 g.card(g.rect(20,70,885,103),DEEP,17,2)
 g.txt(row[0]+"   /   "+Book.TITLES[f.selected],43,100,21,g.WHITE)
 g.txt("Tap all three steps in order. Time passes only once you finish.",43,141,17,MINT)
 g.button(723,94,158,54,"Hear hint",C+"tip",g.GOLD,"sound",17)
 for i in 3:
  var x=20+i*299
  var finished=i<f.step
  var num=f.order[i]
  g.card(g.rect(x,194,287,117),MINT if finished else MILK,16,2)
  g.txt(["First","Next","Finally"][i],x+143,226,18,JADE,1)
  g.txt(row[i+1] if finished else "…",x+143,270,18,DEEP,1,257)
  g.button(x,341,287,93,"✓" if num<=f.step else row[num],C+"do:"+str(num) if num>f.step else "",g.PALE if num<=f.step else g.GOLD,"",18)

static func letter(g):
 var current=Events.today(g.s)
 var row=Events.ROWS[current[0]]
 var a=Book.read(g.s)
 var answer=int(a.choice) if a.get("response",0)==g.s.day else 0
 g.card(g.rect(20,71,886,168),MINT,19,2)
 Face.portrait(g,current[1],35,80,146)
 g.txt(g.Life.PEOPLE[current[1]]+"   ·   "+row[0],202,109,21,JADE)
 g.txt(row[1],202,156,20,DEEP,0,590)
 g.txt(row[2],202,200,17,DEEP,0,589)
 g.button(815,122,62,61,"",C+"listen",MILK,"sound")
 if answer:
  g.card(g.rect(20,254,886,111),MILK,16,2)
  g.txt(row[5] if answer==1 else Events.PASS[2],45,285,20,DEEP,0,830)
  g.txt(row[6] if answer==1 else Events.PASS[3],45,329,17,JADE,0,832)
  g.button(20,383,886,59,"Replied   ·   My Life",C+"back",g.GOLD)
 else:
  for i in 2:
   var x=20+i*451
   var box=g.rect(x,254,435,187)
   g.card(box,PEACH if i==0 else MILK,18,2)
   g.txt(row[3] if i==0 else Events.PASS[0],x+19,293,19,DEEP,0,398)
   g.txt(row[4] if i==0 else Events.PASS[1],x+19,340,18,JADE,0,389)
   g.txt("%d min   ·   %s   ·   Bond +2"%[row[7],"$"+str(row[8]) if row[8] else "Free"] if i==0 else "Decline   ·   No bond loss",x+19,400,16,DEEP)
   g.hit(box,C+("yes" if i==0 else "no"))

static func history(g,f):
 var a=Book.read(g.s)
 var past=a.get("archive",[])
 var family=Legacy.family(g.s)
 g.card(g.rect(20,72,885,122),DEEP,19,3)
 Face.portrait(g,0,34,81,101)
 g.txt("Gen %d    %s   ·   Age %d   %s"%[past.size()+1,Book.name_of(g.s),Book.age(g.s),Legacy.stage(g.s)],151,107,21,MILK)
 g.txt(Book.Years.NAMES[Book.Years.choice(g.s)]+". Hair gradually turns gray after 60.",151,154,16,MINT,0,461)
 if not family.is_empty():
  Face.portrait(g,int(family.who),620,88,86)
  g.txt(g.Life.PEOPLE[int(family.who)],719,108,19,GOLD)
  var years=g.Life.Neighborhood.child_age(g.s)
  g.txt(family.name+"  ·  Age %d"%years if years>=0 else g.Life.FirstDate.relationship(g.s),719,153,16,MILK,0,166)
 g.card(g.rect(20,209,885,141),MILK,18,2)
 if f.album>=0:
  var row=past[f.album]
  g.button(40,252,60,56,"←",C+"prev",g.MINT)
  g.button(825,252,60,56,"→",C+"next",g.MINT)
  g.txt("Gen %d    %s    ·    Lived to %d"%[f.album+1,row.name,row.age],131,248,22,DEEP)
  var partner="With "+g.Life.PEOPLE[int(row.partner)]+"    ·    " if row.partner else ""
  g.txt(partner+"Skill levels %d    ·    Day %d passed on to %s"%[row.stars,row.day,row.heir],131,302,17,JADE,0,678)
 else:
  g.pic("stories",97,278,79)
  g.txt("Your family history starts here.",171,253,22,DEEP)
  g.txt("Stay single or raise a family with a partner. It's up to you.",171,303,17,JADE,0,701)
 var block=Legacy.blocked(g.s)
 g.txt(block if block!="" else "You can keep playing as this character for as long as you like.",25,405,17,JADE,0,534)
 g.button(562,374,343,64,"Pass on to "+Legacy.heir(g.s),C+"pass" if block=="" else "",g.GOLD if block=="" else g.PALE,"",18)

static func handoff(g):
 g.card(g.rect(20,73,885,278),PEACH,20,2)
 g.txt("End this life?",48,111,24,DEEP)
 var next=Legacy.heir(g.s)
 var who="adult child" if Legacy.family(g.s).get("born",0) else "young heir"
 g.txt("%s will pass peacefully. Your %s %s will start a new life at age 18."%[Book.name_of(g.s),who,next],48,162,18,g.INK,0,814)
 g.txt("Keep homes, savings, pets, jobs, diaries and progress.",48,209,18,g.INK)
 g.txt("Relationships and skills will be archived. Your heir starts single with no skills.",48,251,18,g.INK,0,804)
 g.txt("You can't undo this. Cancel to keep playing as usual.",48,305,18,RUST)
 g.button(20,376,465,66,"Cancel and keep playing",C+"back",g.MINT)
 g.button(498,376,407,66,"Pass legacy to "+next,C+"inherit",MILK,"",18)

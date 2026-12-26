extends RefCounted

const Book=preload("res://scripts/features/stars_book.gd")
const Patterns=preload("res://scripts/features/stars_patterns.gd")
const Faces=preload("res://scripts/features/friend_story_ui.gd")
const CampUI=preload("res://scripts/features/camp_ui.gd")
const C="screen/stars/"
const GLASS=Color("101935ee")
const EDGE=Color("99aff755")
const NIGHT=Color("19264e")
const FAINT=Color("c6d4fb")
const GOLD=Color("ffda82")
const LIGHTS=[GOLD,Color("65d9ff"),Color("ff91ba"),Color("ffffff"),Color("66ffc1")]
const ICE=Color("abeae3")

static func sparkle(g,p,r,ink):
 var at=g.origin+p
 for ring in [3.,2.,1.4]:
  g.ui.draw_circle(at,r*ring,Color(ink,.13),true,-1,true)
 var rays=PackedVector2Array()
 for i in 8:
  rays.append(at+Vector2.from_angle(i*PI/4.)*r*(1.52 if i%2==0 else .48))
 g.ui.draw_colored_polygon(rays,ink)
 g.ui.draw_circle(at,r*.33,g.WHITE,true,-1,true)

static func wire(g,a,b,tone,small=false):
 var start=g.origin+a
 var end=g.origin+b
 if not small:g.ui.draw_line(start,end,Color(tone,.20),7,true)
 g.ui.draw_line(start,end,tone,1.5 if small else 2.4,true)

# Inner edges, little sails and a steaming cup appear as the last star lights.
# Use the same outlines for the small album cards and the open night sky.
static func finish_shape(g,id,path,at,scale_factor,ink):
 for link in Patterns.LINKS[id]:
  wire(g,at+path[link[0]]*scale_factor,at+path[link[1]]*scale_factor,ink,scale_factor<1.)
 var detail=[]
 match id:
  0:detail=[[2,4],[3,5]]
  1:detail=[[Vector2(146,318),Vector2(461,318)]]
  2:detail=[[0,Vector2(195,261),Vector2(277,278),0],[0,Vector2(484,265),Vector2(403,279),0]]
  3:detail=[[6,Vector2(336,202)],[5,Vector2(493,225),Vector2(336,225)]]
  4:detail=[[8,Vector2(153,244),0],[Vector2(376,136),Vector2(353,89),Vector2(316,81)],[Vector2(376,136),Vector2(394,87),Vector2(430,76)]]
  5:detail=[[Vector2(268,232),Vector2(401,232)],[Vector2(256,274),Vector2(414,274)]]
 for line in detail:
  var prev=null
  for v in line:
   var p=at+(path[v] if v is int else v)*scale_factor
   if prev!=null:wire(g,prev,p,Color(ink,.72),true)
   prev=p
 if scale_factor<1.:return
 match id:
  1:
   for x in [240,300,360]:
    var steam=PackedVector2Array()
    for k in 18:steam.append(g.origin+Vector2(x+6*sin(k*.38+g.time),112-k*3))
    g.ui.draw_polyline(steam,Color(GOLD,.7),2,true)
  4:sparkle(g,Vector2(447,213),5,GOLD)
  5:
   sparkle(g,Vector2(333,170),11,GOLD)
   for side in [-1,1]:
    g.ui.draw_colored_polygon(PackedVector2Array([g.origin+Vector2(333,170),g.origin+Vector2(333+side*252,137),g.origin+Vector2(333+side*252,200)]),Color(GOLD,.11))

static func badge(g,id,x,y,found):
 var path=Patterns.PATHS[id]
 var at=Vector2(x,y)-Vector2(334,205)*.221
 var tone=GOLD if found else Color("b1ccf2")
 for j in range(1,path.size()):wire(g,at+path[j-1]*.221,at+path[j]*.221,tone,true)
 finish_shape(g,id,path,at,.221,tone)
 for p in path:g.ui.draw_circle(g.origin+at+p*.221,2.6,tone,true,-1,true)

static func panel(g,title):
 g.card(g.rect(665,16,311,468),GLASS,25,5,EDGE,1)
 g.txt(title,686,53,24,g.WHITE,0,216)
 g.close_btn(915,32)

static func atlas(g,f):
 g.card(g.rect(26,16,245,48),GLASS,24,2,EDGE)
 sparkle(g,Vector2(51,40),6,GOLD)
 g.txt("Bay Star Chart    %d / 6"%f.total,76,39,20,g.WHITE)
 if f.total==Patterns.NAMES.size():g.button(284,16,177,48,"Meteor shower",C+"shower",GOLD,"moon",18)
 for i in 6:
  var x=26+i%3*194
  var y=83+i/3*134
  var known=not f.cards[i].is_empty()
  var box=g.rect(x,y,182,123)
  g.card(box,Color("192855de") if known else Color("101c40af"),16,2,GOLD if known else EDGE)
  badge(g,i,x+91,y+44,known)
  g.txt(Patterns.NAMES[i][0],x+91,y+86,18,GOLD if known else g.WHITE,1,158)
  var caption="Found with "+g.Life.PEOPLE[f.cards[i].who] if known else Book.Camp.SITES[Book.site(i)][1]
  g.txt(caption,x+91,y+108,14,FAINT,1,160)
  if known:g.hit(box,C+"card:"+str(i))
 panel(g,"Stargazing")
 var trip=f.trip
 var can_wait=f.here(g) and not Book.night(g.s)
 if trip.is_empty():
  g.pic("moon",820,156,68)
  g.txt("Invite a neighbor to camp",820,227,21,GOLD,1)
  g.txt("Finish your fireside chat to look for stars.",820,269,17,g.WHITE,1,275)
  g.txt("Stargaze at camp from 19:30.",820,305,16,FAINT,1,275)
 else:
  var place=Book.Camp.SITES[trip.site][1]
  Faces.portrait(g,trip.who,684,91,63)
  g.txt(g.Life.PEOPLE[trip.who],759,108,21,GOLD,0,188)
  g.txt(place+"   ·   "+g.sim.time_label(),759,137,17,FAINT,0,190)
  if not f.here(g) or can_wait:
   g.txt("Wait together for the stars" if can_wait else "Back to tonight's camp",820,208,21,g.WHITE,1)
   var minutes=Book.wait_minutes(g.s)
   var delay="Skip %d hr %d min"%[minutes/60,minutes%60]
   g.txt(delay if can_wait else "Open Stargazing on the island to start.",820,248,17,FAINT,1,275)
   g.button(685,284,271,58,"Wait till 19:30" if can_wait else "Guide me to "+place,C+("wait" if can_wait else "go"),GOLD,"moon" if can_wait else "compass",18)
  else:
   for n in 3:
    var index=(trip.site-17)*3+n
    var seen=Book.date(g.s,trip.who,index)>0
    var name=Patterns.NAMES[index]
    var box=g.rect(685,171+n*62,271,54)
    g.card(box,NIGHT if seen else GOLD,15,2,EDGE)
    g.txt(name[0],700,197+n*62,19,GOLD if seen else g.INK,0,148)
    g.txt("Replay" if seen else "Start",939,197+n*62,16,g.WHITE if seen else g.INK,2,85)
    g.hit(box,C+"start:"+str(index))
   g.txt("10 min per new chart. Replays are free.",820,378,15,FAINT,1,272)
 if f.message!="":
  g.card(g.rect(677,358,287,40),NIGHT,12,0)
  g.txt(f.message,820,378,16,GOLD,1,273)
 g.button(685,410,271,54,"Star Stories   %d / 19"%f.people.size(),C+"friends",ICE,"book",18)

static func friends(g,f):
 g.card(g.rect(26,16,948,468),GLASS,26,5,EDGE)
 g.txt("Star Stories    %d / 19"%f.people.size(),49,52,24,GOLD)
 g.txt("Stargaze with different friends to hear their stories.",885,52,17,FAINT,2,557)
 g.close_btn(914,30)
 for i in 19:
  var who=i+1 if i<15 else i+2
  var x=47+i%5*183
  var y=89+i/5*94
  var box=g.rect(x,y,174,84)
  var known=f.people.has(who)
  g.card(box,ICE if known else NIGHT,16,1,EDGE)
  Faces.portrait(g,who,x+5,y+10,65)
  g.txt(g.Life.PEOPLE[who],x+77,y+28,18,g.INK if known else g.WHITE,0,90)
  var name=Patterns.NAMES[f.people[who].id][1] if known else "Unheard"
  g.txt(name,x+77,y+57,15,g.TEAL if known else FAINT,0,88)
  if known:g.hit(box,C+"friend:"+str(who))
 g.button(779,382,174,58,"Star chart",C+"atlas",GOLD,"book",17)

static func chart(g,f,done):
 var ink=GOLD if done else ICE
 var path=f.points
 for i in range(1,f.progress):wire(g,path[i-1],path[i],ink)
 if done:finish_shape(g,f.id,path,Vector2.ZERO,1.,ink)
 elif f.dragging and f.progress>0:
  var p=f.cursor-g.origin
  if p.x<649:wire(g,path[f.progress-1],p,Color(ink,.7))
 var targets=path if done else path+Patterns.OTHER[f.id]
 for i in targets.size():
  var p=targets[i]
  var found=i<f.progress
  var latest=i==f.progress-1 and not done
  var lit=done or latest or (f.hint and i==f.progress)
  var tone=ink if found else LIGHTS[f.tones[i]]
  var pulse=sin(g.time*3.3)
  sparkle(g,p,(8.4 if lit else 6.6)+.6*sin(g.time*2.+i),tone)
  if done:continue
  if latest or (i==0 and f.progress==0) or (f.hint and i==f.progress) or i==f.missed:
   var ring=Color("ff9975") if i==f.missed else tone
   g.ui.draw_circle(g.origin+p,18.+2.*pulse,ring,false,1.8,true)
  g.hit(g.rect(p.x-26,p.y-26,52,52),C+"star:"+str(i))

static func scene(g,f):
 var done=f.mode=="story"
 var name=Patterns.NAMES[f.id]
 var who=f.record.who if done else f.trip.who
 var site=Book.Camp.SITES[Book.site(f.id)]
 g.card(g.rect(26,16,223,48),GLASS,23,2,EDGE)
 g.txt(site[1],40,40,18,g.WHITE,0,120)
 var count="Day %d"%f.record.day if done else "%d / %d"%[f.progress,f.points.size()]
 g.txt(count,230,40,18,GOLD,2,86)
 chart(g,f,done)
 panel(g,name[0])
 Faces.portrait(g,who,682,87,68)
 g.txt(g.Life.PEOPLE[who],763,107,21,GOLD,0,179)
 g.txt("Star Story" if done else "Join the stars",763,137,17,FAINT)
 g.card(g.rect(682,170,277,122),g.PAPER,16,2)
 if done and f.translated:
  var line=f.line()
  CampUI.speech(g,line,820,203,false,255,18)
  var cn=line[1]
  if cn.length()>26 and cn.contains(" "):
   var cut=cn.rfind(" ",cn.length()/2)
   var after=cn.find(" ",cn.length()/2)
   if cut<0 or (after>0 and after+cut<cn.length()):cut=after
   g.txt(cn.left(cut),820,250,16,g.TEAL,1,254)
   g.txt(cn.substr(cut+1),820,272,16,g.TEAL,1,254)
  else:g.txt(cn,820,260,16,g.TEAL,1,254)
 else:CampUI.speech(g,f.line(),820,230,f.translated,255,18 if done else 20)
 g.button(683,305,126,48,"Listen",C+"listen",ICE,"sound",17)
 g.button(819,305,139,48,"Hide hints" if f.translated else "Show hints",C+"translate",g.PAPER,"",17)
 if done:
  g.pic("sound",702,383,22)
  g.txt(Patterns.sentence(f.id),835,383,16,ICE,1,239)
  g.hit(g.rect(683,360,274,44),C+"shape")
  g.button(683,412,274,53,"Star chart",C+"atlas",GOLD,"book")
 else:
  var tip="Tap each star or trace a line."
  if f.hint:tip="Find the next glowing star."
  if f.message!="":tip=f.message
  g.txt(tip,820,384,16,GOLD if f.message!="" else FAINT,1,278)
  g.button(683,412,126,53,"Undo",C+"undo",g.PALE,"",17)
  g.button(819,412,139,53,"Hide clue" if f.hint else "Hint",C+"hint",GOLD,"",17)

# The unlocked panorama is a replay, independent of the walker's location.
static func shower(g,f):
 var t=g.time
 for i in 24:
  var u=fposmod(t*(.58+.10*cos(i*43.))+.3721*i,4.2)
  if u>1.:continue
  var alpha=sin(u*PI)
  var v=Vector2(-1.,.33+fposmod(i*.047,.23))
  var p=Vector2(192+fposmod(i*177.,970.),-66+fposmod(i*237.,281.))+v*u*336.
  var tint=[ICE,GOLD,FAINT,g.WHITE][i%4]
  var length=48.+fposmod(i*103.,100.)
  for j in 12:
   var tail=p-v*length*j/12.
   var fade=(1.-j/12.)*alpha
   g.ui.draw_line(g.origin+tail,g.origin+tail-v*length/12.,Color(tint,.11*fade),6.*fade,true)
   g.ui.draw_line(g.origin+tail,g.origin+tail-v*length/12.,Color(tint,fade),2.*fade,true)
  sparkle(g,p,3.*alpha+.1,Color(tint,alpha))
 g.card(g.rect(26,16,206,48),GLASS,24,2,EDGE)
 g.txt("Make a wish!",113,39,19,GOLD,1)
 g.pic("sound",201,40,24)
 g.hit(g.rect(26,16,206,48),C+"wish")
 g.close_btn(926,18)
 g.card(g.rect(699,420,266,54),GLASS,22,2,EDGE)
 g.txt(Book.Camp.SITES[f.panorama][1]+"    ·    Switch view",832,447,18,g.WHITE,1)
 g.hit(g.rect(699,420,266,54),C+"switch")

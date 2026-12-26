extends RefCounted

const Book=preload("res://scripts/features/friend_book.gd")
const Game=preload("res://scripts/features/friend_game.gd")
const C="screen/friend_plans/"
const THEME=["DINER","FLOWERS","GALLERY"]

static func draw(g,f):
 if f.mode in ["list","album"]:
  directory(g,f)
  return
 var title={"plan":"Send invite","booked":"All set","game":Book.TITLES[f.kind],"result":"Today's photo","memory":"Our memories"}[f.mode]
 var name=g.Life.PEOPLE[f.who]
 g.panel(926,466,name+"   ·   "+title,"chat")
 var points=g.sim.greet(f.who)
 var rel=f.Social.relation(g,f.who-1)
 g.txt(rel+"    Bond %d"%points,444,34,16,g.TEAL,2,144)
 g.bar(456,31,84,points/100.,g.CORAL)
 g.button(733,12,110,46,"Hints "+("On" if f.cn else "Off"),C+"cn",g.MINT,"",16)
 if f.mode=="game":
  g.button(562,12,157,46,"Play again",C+"listen",g.GOLD,"sound",17)
  g.card(g.rect(18,68,348,378),g.PAPER,17,2)
  f.stage.draw(g,52,74,280,270)
  speech(g,f.scene.ask,25,339,334,100,f.cn,false)
  f.game.draw(g,f.cn,C+"task:")
  return
 g.card(g.rect(18,68,348,378),g.PAPER,17,2)
 f.stage.draw(g,25,75,334,321)
 var caption=g.Life.EN[Book.PLACES[f.kind]]
 g.txt(caption,192,420,17,g.INK,1,318)
 if f.mode=="plan":plan(g,f)
 elif f.mode=="booked":booked(g,f)
 else:postcard(g,f)

static func directory(g,f):
 var album=f.mode=="album"
 var entries=Book.read(g.s).get("records",{})
 var offer=Book.offer(g.s)
 g.panel(926,466,"Our memories" if album else "Who's coming along?","planner")
 g.button(270,12,171,46,"Friends' Stories",C+"stories",g.GOLD if g.venues.friend_stories.has_mail(g) else g.PAPER,"envelope",17)
 if album:
  g.button(665,12,178,46,f.label(g),C+("list" if offer.is_empty() else "letter"),g.GOLD,"chat",17)
  g.txt("Latest photo with each friend",640,34,17,g.TEAL,2,190)
 else:
  g.button(665,12,178,46,"Memories  %d / 19"%entries.size(),C+"album",g.MINT,"book",17)
  if offer.is_empty():g.txt("Hear what your friend likes",640,34,17,g.TEAL,2,190)
  else:g.button(457,12,194,46,f.label(g),C+"letter",g.GOLD,"envelope",17)
 var ids=range(1,g.Life.PEOPLE.size())
 ids.erase(16)
 if album:
  ids=ids.filter(func(id):return entries.has(str(id)))
  ids.sort_custom(func(a,b):return entries[str(a)].day>entries[str(b)].day)
  if ids.is_empty():
   g.card(g.rect(19,71,887,373),g.PAPER,20,2)
   for i in 3:Game.art(g,i,i,2-i,261+i*202,196,.9)
   g.txt("Who will you invite first?",463,294,23,g.INK,1)
   g.txt("After a meal, flower arranging or a show, revisit photos and conversations here.",463,344,17,g.SLATE,1,650)
   return
  album_cards(g,f,ids)
  return
 for i in ids.size():
  var id=ids[i]
  var r=Book.record(g.s,id)
  var kind=Book.Lines.favorite(id)
  var x=19+i%5*179
  var y=68+i/5*96
  var box=g.rect(x,y,171,88)
  var accent=Game.ACCENT[kind]
  g.card(box,g.PAPER,16,2)
  var visits=int(r.get("visits",0))
  var goal=Book.Games.get_case(kind,Book.scenario(g.s,id,kind)).goal
  g.card(g.rect(x+7,y+7,65,74),Game.PASTEL[kind],12,0)
  Game.art(g,kind,goal[0],goal[1],x+39,y+44,.38 if kind==1 else .32)
  g.txt(g.Life.PEOPLE[id],x+82,y+20,19,g.INK,0,82)
  g.txt(Book.TITLES[kind],x+82,y+44,15,accent,0,83)
  var detail="Outings %d"%visits if visits else f.Social.relation(g,id-1)
  g.txt(detail,x+82,y+67,15,g.SLATE,0,80)
  g.hit(box,C+"who:"+str(id))
 g.card(g.rect(735,356,171,88),g.NAVY,16,2)
 g.txt("Today   ·   Day %d"%g.s.day,820,383,16,g.MINT,1,154)
 g.txt(g.sim.time_label()+"    $%d"%g.s.cash,820,415,19,g.PAPER,1,155)

static func album_cards(g,f,ids):
 var count=ceili(ids.size()/3.)
 var first=f.album_page*3
 var cards=ids.slice(first,first+3)
 for i in cards.size():
  var id=cards[i]
  var r=Book.record(g.s,id)
  var kind=int(r.kind)
  var scene=Book.Games.activity(id,kind,posmod(Book.scenario(g.s,id,kind)-1,3),r)
  var x=21+i*299+(3-cards.size())*149
  var box=g.rect(x,74,286,302)
  var accent=Game.ACCENT[kind]
  g.card(box,g.PAPER,16,4)
  g.card(g.rect(x+9,83,268,166),Game.PASTEL[kind],12,0)
  Game.art(g,kind,scene.goal[0],scene.goal[1],x+143,165,1.18,scene.has("palette"))
  g.card(g.rect(x+84,67,118,28),accent,12,1)
  g.txt("Day %d"%int(r.day),x+143,80,15,g.WHITE,1,106)
  g.txt(g.Life.PEOPLE[id],x+17,275,23,g.INK,0,127)
  g.txt(Book.TITLES[kind],x+268,275,17,accent,2,115)
  g.ui.draw_line(g.origin+Vector2(x+17,298),g.origin+Vector2(x+268,298),g.PALE,2)
  var line=Book.Returns.reply(id,r.previous,r.index) if r.has("previous") else scene.reply
  sentence(g,line[0],x+143,335,258,17,g.SLATE)
  g.hit(box,C+"who:"+str(id))
 g.txt("Tap a photo to hear what your friend remembers.",463,418,18,g.TEAL,1,368)
 if count>1:
  g.button(21,393,151,50,"Previous",C+"prev",g.PAPER,"",17)
  g.txt("%d / %d"%[f.album_page+1,count],703,417,17,g.SLATE,1,85)
  g.button(755,393,151,50,"Next",C+"next",g.MINT,"",17)

# Split at a word boundary, keeping the text centered in both languages.
static func sentence(g,line,x,y,w,size,ink):
 var split=0
 if g.FONT.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
  for i in line.length():
   if line[i]==" " and absi(i-line.length()/2)<absi(split-line.length()/2):split=i
 if split==0:g.txt(line,x,y,size,ink,1,w)
 else:
  g.txt(line.left(split),x,y-11,size,ink,1,w)
  g.txt(line.substr(split+1),x,y+11,size,ink,1,w)

static func speech(g,pair,x,y,w,h,cn,sound=true,op="listen",mine=false):
 g.card(g.rect(x,y,w,h),g.PAPER if mine else g.NAVY,16,2)
 var tw=w-24-(56 if sound else 0)
 sentence(g,pair[0],x+12+tw*.5,y+h*.5-(14 if cn else 0),tw,18,g.INK if mine else g.WHITE)
 if cn and pair[1]!=pair[0]:g.txt(pair[1],x+12+tw*.5,y+h-19,16,g.SLATE if mine else g.MINT,1,tw)
 if sound:g.button(x+w-59,y+(h-47)*.5,47,47,"",C+op,g.MINT if mine else g.GOLD,"sound")

static func plan(g,f):
 g.button(562,12,157,46,"Switch friends",C+"list",g.PAPER,"chat",16)
 speech(g,f.speech(g),382,68,525,94,f.cn)
 for i in 3:
  var x=382+i*178
  var pick=i==f.kind
  var favorite=i==Book.Lines.favorite(f.who)
  var box=g.rect(x,173,168,113)
  g.card(box,Game.PASTEL[i] if pick else g.PAPER,16,2,Game.ACCENT[i] if pick else null,3)
  Game.art(g,i,i,2-i,x+84,208,.50)
  if favorite:
   g.card(g.rect(x+6,179,43,22),g.GOLD,11,0)
   g.txt("Fave",x+27,189,13,g.INK,1,39)
  g.txt(Book.TITLES[i],x+84,253,17,Game.ACCENT[i],1,151)
  g.txt(g.Life.ZH[Book.PLACES[i]]+"  ·  "+("$%d"%Book.COST[i] if Book.COST[i] else "Free"),x+84,273,14,g.SLATE,1,157)
  g.hit(box,C+"kind:"+str(i))
 speech(g,f.invitation(g),382,296,525,81,f.cn,true,"invite",true)
 var today=f.day==g.s.day
 g.button(382,389,101,55,"Today",C+"today",g.TEAL if today else g.PAPER,"",17)
 g.button(491,389,101,55,"Tomorrow",C+"tomorrow",g.TEAL if not today else g.PAPER,"",17)
 g.txt("45 min",651,415,17,g.SLATE,1,104)
 g.button(707,389,200,55,"Invite "+g.Life.PEOPLE[f.who],C+"send",g.GOLD,"envelope",18)

static func booked(g,f):
 g.button(562,12,157,46,"Our memories",C+"album",g.PAPER,"book",16)
 var i=f.kind
 var today=f.day==g.s.day
 var last=Book.LATEST[i]
 var cost=Book.COST[i]
 var blocked=Book.blocked(g.s)
 var w=Book.window(g.s)
 var date="Today" if today else "Tomorrow"
 g.card(g.rect(382,68,525,155),Game.PASTEL[i],18,2)
 var task=Book.Games.activity(f.who,i,Book.scenario(g.s,f.who,i),Book.pending(g.s))
 if task.has("palette"):Game.Canvas.paint(g,394,105,task.palette,.32)
 else:Game.art(g,i,i,2-i,478,147,.84)
 g.txt(date+"   ·   "+Book.TITLES[i],580,99,23,Game.ACCENT[i],0,314)
 var span=Book.Schedule.label(w) if not w.is_empty() else "08:00 – %02d:%02d"%[last/60,last%60]
 g.txt("Day %d    Starts at %s"%[f.day,span],580,138,18,g.INK,0,315)
 var price="Pay $%d at the end"%cost if cost else "Free"
 g.txt("%d min   ·   "%Book.MINUTES+price+("   ·   Energy +20" if i==0 else ""),580,178,16,g.SLATE,0,316)
 speech(g,f.speech(g),382,234,525,92,f.cn)
 var status="Now "+g.sim.time_label()+"    Wallet $%d"%g.s.cash
 g.txt(blocked if blocked!="" else status,384,355,17,g.SLATE,0,519)
 g.button(382,389,110,55,"Cancel plan",C+"cancel",g.PAPER,"",16)
 g.button(501,389,135,55,"Move to tomorrow" if today else "Move to today",C+"move",g.MINT,"",17)
 var here=g.room==Book.PLACES[i]
 var action="Start "+Book.TITLES[i] if here else "Go to "+g.Life.ZH[Book.PLACES[i]]
 if not w.is_empty() and today and g.s.time<w.start and g.s.cash>=cost:
  g.button(645,389,262,55,"Wait until %02d:%02d"%[w.start/60,w.start%60],C+"wait",g.GOLD,"planner",18)
 else:
  g.button(645,389,262,55,action if blocked=="" else "Got it",C+"go" if blocked=="" else C+"later",g.GOLD,"chat" if here else "compass",18)

static func postcard(g,f):
 var i=f.kind
 var end=f.mode=="result"
 var r=Book.record(g.s,f.who)
 var goal=f.scene.goal
 g.button(562,12,157,46,"Replay",C+"ask",g.PAPER,"sound",16)
 g.card(g.rect(382,68,525,161),Game.PASTEL[i],18,2)
 Game.art(g,i,goal[0],goal[1],486,150,.97,f.scene.has("palette"))
 g.txt("Day %d    /    "%f.day+THEME[i],599,95,15,Game.ACCENT[i],0,296)
 g.txt(Book.TITLES[i]+"    ·    Outing %d"%int(r.visits),599,134,20,g.INK,0,296)
 for k in 2:g.txt(Game.option(i,k,goal[k],f.scene.has("palette"))[0],599,170+k*25,17,g.SLATE,0,288)
 speech(g,f.speech(g),382,241,525,95,f.cn)
 var status="Meals %d     Bouquets %d     Exhibits %d"%r.counts
 if end:
  var note="New phrase collected" if f.result.fresh else ("Phrase collected" if f.result.clean else "We got it after a few tries")
  var bond="Bond +%d"%f.result.bond if f.result.bond else "Bond maxed"
  status=("Favorite activity    " if f.result.favorite else "")+bond+"    ·    "+note
 g.txt(status,645,361,17,g.TEAL,1,516)
 if r.has("previous"):g.button(382,389,165,55,"Keepsake",C+"card",g.GOLD,"envelope",18)
 else:g.button(382,389,165,55,"Memories",C+"album",g.PAPER,"book",17)
 if Book.pending(g.s).is_empty():g.button(557,389,167,55,"Meet again",C+"again",g.MINT,"",17)
 else:g.button(557,389,167,55,f.label(g),C+"list",g.GOLD,"",17)
 g.button(734,389,173,55,"Keep photo" if end else "Done",C+"done",g.TEAL,"",18)

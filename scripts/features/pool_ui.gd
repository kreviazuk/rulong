extends RefCounted

const Book=preload("res://scripts/features/pool_book.gd")
const Faces=preload("res://scripts/features/friend_story_ui.gd")
const Art=preload("res://scripts/features/pool_art.gd")
const C="screen/pool/"
const NIGHT=Color("122738")
const INSET=Color("213e4b")
const LIGHT=Color("b8d5d4")
const LEVELS=[["Beginner","新手"],["Regular","熟手"],["Expert","高手"]]
const FLAGS={"break":"开球","rolling":"球还在滚动","placed":"白球已摆好","rerack":"开球进黑，重新摆球",
 "scratch":"白球落袋，对方获自由球","miss":"未碰球，对方获自由球","wrong":"先碰错球，对方获自由球",
 "no_rail":"碰球后未进袋或碰库，对方获自由球","switch":"换人击球","assigned":"已分组，继续击球",
 "continue":"好球！继续击球","black":"清完本组，八号球入袋","early_black":"提前打进八号球，击球方负",
 "foul_black":"八号球入袋时犯规，击球方负"}
const RULES=[
 ["Tap or drag to aim. Adjust power, then tap Shoot.","点按或拖动桌面瞄准，滑动力度条，再点击击球。"],
 ["The break leaves the table open. An eight on the break means a new rack.","开球不分组。开球打进八号球就重新摆球。"],
 ["After the break, the first legal pot decides solids (1–7) and stripes (9–15).","开球后，第一次合法进球决定全色球（1–7）和花色球（9–15）归属。"],
 ["Hit your group first. Pot one of yours to shoot again.","先碰本组球。打进本组球就能继续击球。"],
 ["A scratch, a miss or the wrong first ball gives your rival ball in hand.","白球落袋、没碰到球或先碰错球，对手可以自由摆放白球。"],
 ["After contact, a ball must hit a rail or go in. Otherwise it's a foul.","碰球后至少有一颗球碰库或进袋，否则也算犯规。"],
 ["Clear your group, then pot the eight on a later shot. Any pocket counts.","清完本组后，下一杆起可打八号球。六个袋口都算。"],
 ["Pot the eight too soon or with a foul and you lose.","提前打进八号球，或打进八号球时犯规，都会输掉这局。"]]

static func translate(g,f,x,y):
 g.button(x,y,64,44,"EN" if f.translated else "中文",C+"translate",g.MINT,"",16)

static func record_text(s,i,zh):
 var r=Book.read(s,i)
 if r.is_empty():return "还没交过手" if zh else "First game"
 if zh:return "胜 %d  ·  共 %d 局"%[r.wins,r.played]
 return "%d %s in %d %s"%[r.wins,"win" if r.wins==1 else "wins",r.played,"game" if r.played==1 else "games"]

static func lobby(g,f):
 var zh=f.translated
 g.panel(814,418,"八球  ·  邀请街坊" if zh else "8-Ball  ·  Choose a rival")
 translate(g,f,674,13)
 g.venues.legend.lobby(g,f)
 var available=Book.available(g.s)
 for i in 3:
  var x=22+i*261
  var mid=x+124
  var r=Book.read(g.s,i)
  g.card(g.rect(x,72,248,290),[Color("d8eee4"),Color("ffe7ba"),Color("e5e3fa")][i],20,2)
  Faces.portrait(g,Book.RIVALS[i],mid-53,76,106)
  g.txt(g.sim.PEOPLE[Book.RIVALS[i]],mid,201,25,g.INK,1)
  g.txt(LEVELS[i][int(zh)],mid,230,18,g.TEAL,1)
  g.txt(record_text(g.s,i,zh),mid,257,16,g.SLATE,1)
  if r.get("best",0)>0:
   g.txt(("最快获胜  ·  全局 %d 杆" if zh else "Best win  ·  %d total shots")%r.best,mid,281,16,g.INK,1)
  if available:g.button(x+17,299,214,49,"邀请" if zh else "Invite",C+"pick"+str(i),g.TEAL)
 var note="一局 15 分钟  ·  中途离开不计成绩" if zh else "15 minutes per game  ·  Only finished games count"
 if not available:note="今天时间不够了，明天再来吧。" if zh else "Too late for a full game. Come back tomorrow."
 g.txt(note,407,389,17,g.SLATE,1)

static func chat(g,f):
 var zh=f.translated
 var result=f.mode=="result"
 var title="谁来开球？" if zh else "Who breaks?"
 if result:
  title=("你赢了！" if zh else "You win!") if f.game.winner==0 else f.name_of(g)+(" 赢了！" if zh else " wins!")
 g.panel(636,378 if result else 328,title)
 translate(g,f,496,13)
 g.card(g.rect(21,72,594,114),g.PAPER,18,1)
 Faces.portrait(g,Book.RIVALS[f.level],25,76,104)
 g.txt(f.name_of(g),137,98,20,g.TEAL)
 g.txt(f.line()[0],137,132,21,g.INK,0,452)
 if zh:g.txt(f.line()[1],137,162,16,g.SLATE)
 g.button(550,80,54,44,"",C+"listen",g.GOLD,"sound")
 if not result:
  for i in 2:
   var x=22+302*i
   g.button(x,208,290,59,Book.REPLIES[i][0],C+["me","you"][i],g.TEAL if i==0 else g.GOLD)
   if zh:g.txt(Book.REPLIES[i][1],x+145,293,17,g.INK,1)
  return
 var reason=FLAGS[f.game.reason] if zh else f.game.status
 g.txt(reason,318,211,19,g.INK,1)
 var info=record_text(g.s,f.level,zh)+("    ·    全局 %d 杆" if zh else "    ·    %d total shots")%f.game.shots
 g.txt(info,318,242,18,g.TEAL,1)
 var time="15 分钟" if zh else "15 min"
 if f.bond:time+=("    ·    好感 +1" if zh else "    ·    Friendship +1")
 g.txt(time,318,273,16,g.SLATE,1)
 g.button(22,303,185,52,"回大厅" if zh else "Leave",C+"leave")
 g.button(221,303,191,52,"换对手" if zh else "Rivals","back",g.MINT)
 if Book.available(g.s):g.button(426,303,188,52,"再来一局" if zh else "Rematch",C+"again",g.GOLD)
 else:g.txt("明天再来" if zh else "See you tomorrow!",520,329,16,g.TEAL,1,179)

static func rules(g,f):
 var zh=f.translated
 g.panel(814,456,"已暂停  ·  八球规则" if zh else "Paused  ·  House rules")
 translate(g,f,674,13)
 for i in RULES.size():
  var y=86+36*i
  Art.ball(g,g.origin+Vector2(41,y),11,i+1)
  g.txt(RULES[i][int(zh)],66,y,18,g.INK,0,724)
 g.button(22,386,365,50,"放弃本局，回大厅" if zh else "Discard game and leave",C+"leave")
 g.button(403,386,388,50,"继续对局" if zh else "Resume",C+"resume",g.TEAL)

# Use the same cloth and power bounds for the drawing and touch controls.
static func cloth(g):
 var width=minf(g.view.x-2*g.margin-254.,2.*(g.view.y-156.))
 return Rect2((g.view.x-width-200.)*.5,(g.view.y-width*.5)*.5+5.,width,width*.5)

static func gauge(g):
 return Rect2(cloth(g).end.x+62.,g.view.y*.5-65.,148.,14.)

static func side(g,f,box,hint_text=""):
 var game=f.game
 var zh=f.translated
 var x=box.end.x+45.
 var y=g.view.y*.5-178.
 var mid=x+91
 g.button(x,y-55,109,44,"暂停" if zh else "Pause",C+"rules",g.PAPER)
 translate(g,f,x+118,y-55)
 g.card(g.rect(x,y,182,372),INSET,22,4)
 var turn="你击球" if zh else "Your turn"
 if game.turn==1:turn=f.name_of(g)+(" 击球" if zh else "'s turn")
 g.txt(turn,mid,y+30,21,g.GOLD,1,164)
 if game.hand:
  g.txt("自由球" if zh else "Ball in hand",mid,y+80,19,g.WHITE,1)
  Art.ball(g,Vector2(mid,y+126),19.,0)
  if game.turn==0:
   var valid=game.table.can_place(f.spot)
   var hint="点桌面摆放白球" if zh else "Tap to position"
   if not valid:hint="这里不能放" if zh else "Try another spot"
   g.txt(hint,mid,y+184,17,g.CREAM,1,158)
   g.button(x+13,y+298,156,48,"推荐位置" if zh else "Suggest",C+"hint",g.MINT)
   if valid:g.button(x+13,y+219,156,58,"确认摆放" if zh else "Place ball",C+"place",g.GOLD)
  return
 var bar=gauge(g)
 g.txt("力度" if zh else "Power",x+17,y+82,17,LIGHT)
 g.txt("%d%%"%roundi(f.power*100.),x+165,y+82,19,g.WHITE,2)
 g.card(bar,NIGHT,7,0)
 var fill=bar.size.x*f.power
 g.card(Rect2(bar.position,Vector2(maxf(fill,12.),14)),g.GOLD,7,0)
 var thumb=bar.position+Vector2(fill,7)
 Art.dot(g,thumb,10.,g.WHITE)
 Art.dot(g,thumb,6.,g.TEAL)
 if f.ready():
  g.txt("微调角度" if zh else "Fine aim",mid,y+155,16,LIGHT,1)
  g.button(x+13,y+173,73,47,"←",C+"left")
  g.button(x+96,y+173,73,47,"→",C+"right")
  if hint_text=="":hint_text="瞄准提示" if zh else "Hint"
  g.button(x+13,y+232,156,48,hint_text,C+"hint",g.MINT)
  g.button(x+13,y+294,156,62,"击球" if zh else "Shoot",C+"shoot",g.GOLD,"",23)
 elif not game.table.moving:
  Faces.portrait(g,Book.RIVALS[f.level],mid-56,y+148,112)
  g.txt("正在瞄准" if zh else "Lining up...",mid,y+291,18,g.WHITE,1)
  g.bar(x+26,y+320,130,clampf(1.-f.wait/1.15,0.,1.),g.GOLD)
 elif game.table.potted.is_empty():
  var hit=game.table.first
  if hit>0:
   g.txt("最先碰到" if zh else "First contact",mid,y+183,17,LIGHT,1)
   Art.ball(g,Vector2(mid,y+240),24.,hit)
  else:g.txt("击球中" if zh else "In play",mid,y+183,17,LIGHT,1)
 else:
  var balls=game.table.potted
  g.txt("本杆进袋" if zh else "Potted this shot",mid,y+174,17,LIGHT,1)
  for i in balls.size():
   Art.ball(g,Vector2(x+31+(i%5)*30,y+210+int(i/5)*32),12.,balls[i])

static func players(g,f,box):
 var game=f.game
 var zh=f.translated
 var y=box.position.y-53.
 for i in 2:
  var x=box.position.x-17.+i*(box.size.x*.5+39)
  var who=g.sim.Daily.name_of(g.s) if i==0 else f.name_of(g)
  var ink=g.GOLD if i==game.turn else LIGHT
  Faces.portrait(g,0 if i==0 else Book.RIVALS[f.level],x,y-23,46)
  g.txt(who,x+53,y,20,ink,0,76)
  var group=game.groups[i]
  if group==0:g.txt("尚未分组" if zh else "Open table",x+139,y,16,LIGHT)
  else:
   var start=1 if group==1 else 9
   var count=0
   for j in 7:
    var n=start+j
    var p=Vector2(x+143+25*j,y)
    if game.table.sunk[n]:Art.dot(g,p,4,INSET)
    else:
     count+=1
     Art.ball(g,p,11.,n)
   if count==0:Art.ball(g,Vector2(x+218,y),12.,8)
 var lower=box.end.y+47.
 var status=FLAGS[game.reason] if zh else game.status
 if game.reason=="break" and game.turn==1:status=f.name_of(g)+(" 开球" if zh else " breaks.")
 if game.hand and zh:status=FLAGS[game.reason].get_slice("，",0)+"，"+("你" if game.turn==0 else f.name_of(g))+"获自由球"
 g.txt(status,box.position.x-16,lower,16,g.CREAM,0,box.size.x*.55)
 if f.ready() and not game.hand:
  g.txt("点按或拖动瞄准" if zh else "Tap or drag to aim",box.end.x+16,lower,16,LIGHT,2)
 else:g.txt(("总杆数  %d" if zh else "Shots  %d")%game.shots,box.end.x+16,lower,16,LIGHT,2)

static func draw(g,f):
 if f.mode=="lobby":lobby(g,f)
 elif f.mode in ["invite","result"]:chat(g,f)
 elif f.mode=="rules":rules(g,f)
 elif f.mode=="play":
  var box=cloth(g)
  g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),NIGHT)
  Art.draw(g,f,box)
  players(g,f,box)
  side(g,f,box)

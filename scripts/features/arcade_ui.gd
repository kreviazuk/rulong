extends RefCounted

const Faces=preload("res://scripts/features/friend_story_ui.gd")
const Prize=preload("res://scripts/features/claw_prize.gd")
const Round=preload("res://scripts/features/claw_round.gd")
const C="screen/arcade/"
const NIGHT=Color("233451")
const MILK=Color("fff4da")

static func overhead(g,r,x,y):
 g.card(g.rect(x,y,204,148),NIGHT,19,4)
 g.txt("TOP VIEW",x+15,y+22,15,MILK)
 if r.phase=="aim" and r.aim.distance_to(r.TOYS[r.nearest()])<=r.HOLD:g.txt("Ready",x+186,y+22,15,g.GOLD,2)
 g.card(g.rect(x+10,y+41,184,97),Color("126f7c"),11,0)
 var center=Vector2(x+102,y+89)
 var bin=center+Round.BIN*41.
 g.card(g.rect(bin.x-19,bin.y-19,38,38),g.GOLD,6,0)
 g.txt("OUT",bin.x,bin.y,13,NIGHT,1)
 for i in Round.TOYS.size():
  var pos=center+Round.TOYS[i]*41.
  if i==r.toy:pos=center+Vector2(r.feet.x,r.feet.z)*41.
  for k in [-1.,1.]:
   g.ui.draw_circle(pos+Vector2(7*k,-6),4.3,g.GOLD,true,-1,true)
  g.ui.draw_circle(pos,9.8,Color("ff973f"),true,-1,true)
  g.ui.draw_circle(pos+Vector2(0,3),4.1,MILK,true,-1,true)
 var mark=center+(r.aim if r.phase=="aim" else r.carriage)*41.
 g.ui.draw_circle(mark,14.,g.WHITE,false,2.2,true)
 for k in 4:
  var d=Vector2.from_angle(k*PI*.5)
  g.ui.draw_line(mark+10.*d,mark+17.*d,g.WHITE,2.1,true)

static func action(g,x,y,label,id):
 g.button(x,y,69,52,label,C+id,g.PAPER,"",17)

static func chat(g,f,x,y):
 g.card(g.rect(x,y,270,256),MILK,21,4)
 Faces.portrait(g,14,x+9,y+6,58)
 g.txt("Eli",x+77,y+34,21,NIGHT)
 g.button(x+200,y+10,55,46,"",C+"listen",g.GOLD,"sound")
 var line=Prize.QUESTION if f.mode=="chat" else Prize.LINES[f.reply]
 g.txt(line[0],x+15,y+86,20,NIGHT,0,240)
 if f.translated:g.txt(line[1],x+15,y+113,16,g.TEAL,0,238)
 if f.mode=="chat":
  for i in 2:g.button(x+12,y+133+57*i,246,50,Prize.LINES[i][1 if f.translated else 0],C+["shelf","bed"][i],g.MINT,"",17)
 else:
  g.txt("Apartment  ·  Furnish  →  More",x+135,y+157,16,g.TEAL,1,243)
  g.button(x+12,y+187,246,54,"Play again" if f.translated else "Play again",C+"again",g.GOLD)

static func draw(g,f):
 var left=g.margin
 var right=g.view.x-left
 var bottom=g.view.y-19
 if f.mode=="walk":
  g.card(g.rect(left,16,205,46),NIGHT,16,3)
  g.txt("Arcade",left+102,39,18,MILK,1)
  g.button(left+215,16,193,46,"Pier Arcade",C+"lanes",g.GOLD,"",18)
  g.button(right-96,16,96,46,"Exit",C+"exit")
  g.quiet.stick(g)
  if f.nearby(g):g.quiet.action_button(g,"Play",C+"use")
  elif f.at_pool(g):g.quiet.action_button(g,"8-Ball",C+"pool")
  elif g.path.is_empty():
   g.card(g.rect(g.view.x*.5-135,bottom-44,270,43),NIGHT,20,2)
   g.txt("Tap the claw machine or pool table to walk over and play",g.view.x*.5,bottom-23,16,MILK,1)
  return
 g.button(left,16,100,45,"Back" if f.translated else "Back","back")
 g.button(right-92,16,92,45,"Brief" if f.translated else "Tips",C+"translate",g.PAPER,"",16)
 if f.mode in ["chat","done"]:
  chat(g,f,right-270,g.view.y*.5-108)
  return
 var r=f.play
 overhead(g,r,left,82)
 var cn=f.translated
 if f.mode=="play" and r.phase=="aim":
  var y=bottom-170
  action(g,left+75,y,"Back" if cn else "Far","far")
  action(g,left,y+58,"Left" if cn else "Left","left")
  action(g,left+150,y+58,"Right" if cn else "Right","right")
  action(g,left+75,y+116,"Forward" if cn else "Near","near")
  g.button(right-173,bottom-74,173,71,"Drop" if cn else "Drop",C+"drop",g.GOLD,"",27)
  var label="Practice  ·  Collected" if cn else "Practice  /  Collected"
  if not Prize.owned(g.s):label="Prize  ·  Maple Fox" if cn else "Maple fox plush"
  g.card(g.rect(right-194,bottom-133,194,46),NIGHT,16,3)
  g.txt(label,right-97,bottom-110,17,MILK,1,174)
 elif f.mode in ["won","result"]:
  var win=f.mode=="won"
  var line=["Clean grab!","Got it!"] if win else (["It slipped! Aim for the center.","Slipped away! Move closer to the center."] if r.phase=="lost" else ["A little wide. Try again!","Missed! Use the top-left view to line up the dot."])
  if win and not f.first:line=["Great catch! Already yours.","Got it! Maple Fox added to your collection."]
  var w=241
  g.card(g.rect(right-w,bottom-145,w,144),NIGHT,20,3)
  g.txt(line[int(cn)],right-w*.5,bottom-109,18,MILK,1,w-21)
  var label=("Claim plush" if cn else "Take it") if win else ("Try again" if cn else "Try again")
  g.button(right-w+13,bottom-75,w-26,61,label,C+("take" if win else "again"),g.GOLD,"",21)

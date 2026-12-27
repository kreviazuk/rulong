extends SceneTree

# --headless --audio-driver Dummy -s tools/bay_mahjong_test.gd -- --smoke
const Game=preload("res://scripts/features/bay_mahjong.gd")
const Rules=Game.Rules
const READY=[0,1,2,3,4,5,9,10,11,18,19,20,27]
var checks=0
var failures=0

# Check every hit area in panel coordinates without opening a display or
# loading game scenes. The parent owns the top right corner and the frame.
class StageProbe:
 var tables=[]
 var tiles=0
 var invalid=[]
 func table(_g,m):tables.append(m)
 func tile(x,y,w,h,key):
  tiles+=1
  var box=Rect2(x,y,w,h)
  if not box.has_area() or not Rect2(14,62,898,390).encloses(box) or key not in ["lit","ivory","reverse"]:
   invalid.append([box,key])

class Probe:
 const TEAL=Color.TEAL
 const MINT=Color.AQUAMARINE
 const PAPER=Color.WHITE
 const INK=Color.BLACK
 const GOLD=Color.GOLD
 var origin=Vector2(37,17)
 var hits={}
 var overlaps=[]
 var bounds=[]
 var venues={"bay_games":{"stage":StageProbe.new()}}
 var ui
 func rect(x,y,w,h):return Rect2(origin+Vector2(x,y),Vector2(w,h))
 func card(box,_color,_r=0,_depth=0,_line=null,_width=1):
  if not rect(14,62,898,392).encloses(box) and not rect(300,12,408,44).encloses(box):bounds.append(box)
 func txt(_text,_x,_y,_size=18,_col=INK,_align=0,_width=520):pass
 func hit(box,id):
  for key in hits:
   if box.intersects(hits[key]):overlaps.append([key,id])
  hits[id]=box
 func button(x,y,w,h,_label,id,_bg=PAPER,_icon="",_size=18):
  var box=rect(x,y,w,h)
  card(box,PAPER)
  if id!="":hit(box,id)

class Ink:
 func draw_circle(_pos,_radius,_color,_fill,_thick,_aa):pass
 func draw_line(_a,_b,_color,_width,_aa):pass
 func draw_colored_polygon(_points,_color):pass

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<=15:printerr("FAIL mahjong ",label)
 return ok

func shapes():
 for i in 34:check(not Rules.label(i).is_empty(),"tile name")
 check(Rules.winning(READY+[27])=="Mahjong","four runs and a pair")
 check(Rules.winning([0,0,0,1,1,1,2,2,2,3,4,5,7,7])!="","ambiguous sets")
 check(Rules.winning([0,0],4)!="" and Rules.winning([0,1],4)=="","four open melds")
 check(Rules.winning([7,8,9,27,27],3)=="","no suit crossing")
 check(Rules.winning([27,28,29,31,31],3)=="","no honor sequence")
 check(Rules.winning([1,1,1,1,1],3)=="","fifth copy")
 check(Rules.winning([34,34],4)=="" and Rules.winning([-1,-1],4)=="","out of range")
 check(Rules.winning([0,0,0,0,2,2,9,9,12,12,27,27,33,33])=="Seven Pairs","seven pairs")
 check(Rules.winning(Rules.ENDS+[33])=="Thirteen Orphans" and Rules.winning(Rules.ENDS+[2])=="","orphans")
 check(Rules.winning(READY)=="" and Rules.distance(READY,0)==0,"ready hand")
 var seen=Rules.counts(READY)
 check(Rules.waits(READY,0,seen)==[27],"single wait")
 seen[27]=4
 check(Rules.waits(READY,0,seen).is_empty(),"no fifth copy")
 var opts=Rules.choices([1,2,4,5],3,3,true,true)
 check(opts.size()==3 and opts[2].tiles==[3,4,5],"all chow choices")
 check(Rules.choices([1,2,4,5],3,3,false,true).is_empty(),"chow upstream only")
 check(Rules.choices([3,3,3,8],3,3,false,false).is_empty(),"no claims after final draw except win")
 var hand=READY+[33]
 var hint=Rules.best_discard(hand,0,Rules.counts(hand))
 check(hint.distance==0 and hint.waits.size()==1,"hint keeps a live wait")
 check(Rules.distance(Rules.ENDS,0)==0 and Rules.waits(Rules.ENDS,0,Rules.counts(Rules.ENDS))==Rules.ENDS,"all thirteen waits")

func panel(m):
 var g=Probe.new()
 g.ui=Ink.new()
 m.draw(g)
 var stage=g.venues.bay_games.stage
 var expected=int(m.phase=="claim" or (m.phase!="end" and m.last>=0 and not (m.phase=="play" and m.turn==0)))
 for seat in 4:
  expected+=m.hands[seat].size()+m.rivers[seat].size()
  for meld in m.melds[seat]:expected+=meld.tiles.size()
 check(stage.tables==[m] and stage.tiles==expected,"draw the table and every tile")
 check(stage.invalid.is_empty(),"stage tile bounds and materials "+str(stage.invalid))
 check(g.overlaps.is_empty(),"separate controls "+str(g.overlaps))
 check(g.bounds.is_empty(),"drawing bounds "+str(g.bounds))
 for key in g.hits:check(key.begins_with(Game.C),"game command namespace")
 return g.hits

func touch():
 var m=Game.new()
 m.start()
 for start in [0,9,20]:
  m.hands[0]=range(start,start+14)
  m._play(0,start+13)
  var hits=panel(m)
  check(hits.has(Game.C+"hint") and not hits.has(Game.C+"discard"),"needs a selection")
  for i in 14:check(hits.has(Game.C+"tile:"+str(i)),"touch tile "+str(i))
 m.command("tile:6")
 check(panel(m).has(Game.C+"discard"),"discard active after selection")
 m.command("speed")
 m.command("discard")
 m.tick(.17)
 check(m.fast and m.phase!="discard","fast play")
 m=table_for(3,3,[0,1,2,3,3,3,4,5,7,7,7,28,28])
 m.tick(1.)
 var hits=panel(m)
 check(m.options.size()==6 and hits.has(Game.C+"win") and hits.has(Game.C+"pass"),"full claim menu")
 for i in range(1,6):check(hits.has(Game.C+"claim:"+str(i)),"claim button")
 m.command("claim:3")
 check(m.melds[0][0].tiles==[1,2,3],"first chow choice")
 panel(m)
 m.start()
 m.hands[0]=[0,0,0,0,3,3,3,3,6,6,6,6,29,29]
 m._play(0,29)
 hits=panel(m)
 check(hits.has(Game.C+"kong:2") and hits.has(Game.C+"win"),"separate kong and winning choices")
 m.command("win")
 check(panel(m).is_empty(),"no game actions behind result")

func table_for(source,tile,hand,wall=[26,25,24]):
 var m=Game.new()
 m.start()
 m.wall=wall.duplicate()
 m.hands=[hand.duplicate(),[1],[5],[9]]
 m.hands[source].append(tile)
 m._play(source,tile)
 m._discard(1)
 return m

func calls():
 var m=table_for(3,3,[1,2,4,5])
 m.tick(1.)
 check(m.phase=="claim" and m.options.size()==3,"offer chow")
 m.command("claim:9")
 m.command("claim:1")
 check(m.phase=="play" and m.turn==0 and m.drawn==-1 and m.hands[0]==[1,5],"chow consumes two, skips draw")
 check(m.rivers[3].is_empty() and m.melds[0][0].tiles==[2,3,4],"claimed tile leaves river")
 m=table_for(2,8,[2,8,8,8])
 m.tick(1.)
 check(m.options.size()==2,"kong and pung options")
 m.command("claim:1")
 check(m.hands[0]==[2,8] and m.melds[0][0].kind=="pon","pung without draw")
 m._play(0,8)
 m.command("kong:0")
 check(m.melds[0].size()==1 and m.melds[0][0].kind=="add" and m.melds[0][0].tiles.size()==4,"upgrade pung")
 check(m.drawn==26 and m.wall.size()==2,"replacement tile")
 m=table_for(1,8,[2,8,8,8])
 m.tick(1.)
 m.command("claim:0")
 check(m.melds[0][0].kind=="kan" and m.hands[0]==[2,26],"open kong")
 m.hands[0]=[1,1,1,1]
 m._play(0,1)
 m.command("kong:0")
 check(m.melds[0][1].kind=="hidden" and m.drawn==25,"concealed kong")
 m=table_for(2,27,READY,[])
 m.tick(1.)
 m.command("win")
 check(m.outcome()=="win" and m.winner==0 and m.summary()!="" and m.hands[0].size()==14,"last discard win")
 m=table_for(2,27,READY,[])
 m.tick(1.)
 m.command("pass")
 check(m.outcome()=="draw","pass last discard")
 m=table_for(3,27,READY)
 m.hands[1]=READY.duplicate()
 m.tick(1.)
 check(m.phase=="claim","nearest winner has priority")
 m.command("pass")
 check(m.outcome()=="loss" and m.winner==1,"pass preserves next winner")
 m=table_for(1,27,[27,27])
 m.hands[2]=READY.duplicate()
 m.tick(1.)
 check(m.outcome()=="loss" and m.winner==2,"win before pung")
 m=table_for(3,3,[1,2,4,5])
 m.hands[1]=[3,3,7,8,9,10,11,18,19,20,24,24,27]
 m.tick(1.)
 check(m.turn==1 and m.phase=="play" and m.melds[1][0].kind=="pon","pung before chow")
 m.start()
 m.hands[0]=[0,0,0,0,1,2,3,9,10,11,18,19,20,27]
 m.wall=[27]
 m._play(0,27)
 m.command("kong:0")
 check(m.can_win and m.wall.is_empty() and m.drawn==27,"winning replacement on final tile")
 m.command("win")
 check(m.outcome()=="win","win after kong")
 m.start()
 m.hands[0]=READY+[27]
 m._play(0,27)
 m.command("win")
 check(m.outcome()=="win" and "Self-draw" in m.summary(),"self draw")
 m.start()
 m.hands[0]=[27]
 m.hands[1]=READY.duplicate()
 m.command("tile:0")
 m.command("tile:0")
 m.tick(1.)
 check(m.outcome()=="loss" and m.winner==1 and "You dealt in" in m.summary(),"player deals in")

func inventory(m):
 var counts=Rules.counts(m.wall)
 for seat in 4:
  var extra=int((m.phase=="play" and m.turn==seat) or m.winner==seat)
  if m.hands[seat].size()+3*m.melds[seat].size()!=13+extra:return false
  for t in m.hands[seat]+m.rivers[seat]:counts[t]+=1
  for meld in m.melds[seat]:
   for t in meld.tiles:counts[t]+=1
 return counts.count(4)==34

func games():
 seed(25719)
 var m=Game.new()
 var results={"win":0,"loss":0,"draw":0}
 for deal in 24:
  m.start()
  check(m.turn==0 and m.drawn>=0 and m.hands[0].size()==14 and m.wall.size()==83,"fresh deal")
  check(m.summary()=="" and m.outcome()=="" and m.selected<0,"reset")
  var before=m.hands.duplicate(true)
  for op in ["discard","tile:-1","tile:14","tile:x","claim:0","pass","kong:99"]:m.command(op)
  m.tick(2.)
  check(m.hands==before and m.selected<0,"no automatic player action")
  for i in 450:
   if not check(inventory(m),"tile inventory deal %d step %d"%[deal,i]):break
   if m.outcome()!="":break
   if m.phase=="play" and m.turn==0:
    if m.can_win:m.command("win")
    elif not m.options.is_empty():m.command("kong:0")
    else:
     m.command("hint")
     check(m.selected>=0 and m.hint!="","hint selects")
     m.command("discard")
   elif m.phase=="claim":
    if m.options[0].kind=="win":m.command("win")
    else:m.command("claim:0" if deal%2==0 else "pass")
   else:m.tick(1.)
  if not check(m.outcome() in results and m.summary()!="","round terminates"):continue
  results[m.outcome()]+=1
  if m.winner>=0:
   check(Rules.winning(m.hands[m.winner],m.melds[m.winner].size())!="","legal winning hand")
  var summary=m.summary()
  m.command("win")
  m.command("discard")
  m.tick(4.)
  check(m.summary()==summary and inventory(m),"end is stable")
 print("Mahjong rounds ",results)

# Exercise the full wall and long rivers. Every seat declines all claims
# and discards only the drawn tile, including on the final turn.
func exhaustion():
 var m=Game.new()
 m.start()
 for i in 84:
  check(m.phase=="play" and m.turn==i%4 and inventory(m),"wall draw "+str(i))
  m._discard(m.hands[m.turn].size()-1)
  if i==83:panel(m)
  m._claim({})
 check(m.outcome()=="draw" and inventory(m) and m.wall.is_empty(),"wall exhaustion")
 for river in m.rivers:check(river.size()==21,"full river")
 panel(m)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 shapes()
 touch()
 calls()
 games()
 exhaustion()
 print("Bay mahjong: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

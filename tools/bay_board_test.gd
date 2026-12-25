extends SceneTree

# --headless --audio-driver Dummy -s tools/bay_board_test.gd -- --smoke
const Board=preload("res://scripts/features/bay_board.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  if failures<16:printerr("FAIL board ",label)
 return ok

func fresh(kind):
 var b=Board.new()
 b.start(kind)
 return b

func five():
 var b=fresh("gomoku")
 check(b.size==15 and b.cells.size()==225 and b.legal().size()==225,"gomoku initial")
 check(b.best(false)==112 and b.best(true)==112,"open in center")
 var blank=b.snapshot()
 for bad in [-1,225,1.1,"112",null,true]:
  check(not b.play(bad) and b.snapshot()==blank,"invalid move")
 check(b.play(112) and b.last==112 and b.turn==2 and not b.play(112),"placement and occupied")
 for path in [[0,1,2,3,4],[14,29,44,59,74],[0,16,32,48,64],[14,28,42,56,70],[6,7,8,9,10,11]]:
  b.restore(blank)
  for i in path:
   if i!=path[2]:b.cells[i]=2
  b.turn=2
  check(b.play(path[2]) and b.winner==2 and b.line==path,"line "+str(path))
  check(b.legal().is_empty() and not b.play(99) and b.best(true)==-1,"closed game")
  check(blank.cells.count(0)==225 and blank.line.is_empty(),"snapshot isolated")
 b.restore(blank)
 for i in [13,14,15,16]:b.cells[i]=1
 check(b.play(17) and b.winner==-1 and b.line.is_empty(),"no wrapping")
 b.restore(blank)
 for i in [45,46,47,48]:b.cells[i]=2
 check(b.best(true)==49 and b.best(false)==49,"block immediate win")
 for i in [0,16,48,64]:b.cells[i]=1
 check(b.best(true)==32 and b.best(false)==32,"own win before block")
 b.restore(blank)
 for i in [110,111,82,97]:b.cells[i]=1
 check(b.best(true)==112,"double three")
 b.restore(blank)
 for i in 225:b.cells[i]=1+(i%15+i/30)%2
 b.cells[0]=0
 check(b.legal()==[0] and b.play(0) and b.winner==0 and b.line.is_empty(),"full board draw")

func perft(b,depth):
 if depth==0:return 1
 var before=b.snapshot()
 var total=0
 for i in b.legal():
  if b.play(i):total+=perft(b,depth-1)
  b.restore(before)
 return total

func discs():
 var b=fresh("reversi")
 check(b.size==8 and b.cells.size()==64 and b.legal()==[19,26,37,44],"reversi opening")
 var initial=b.snapshot()
 check(not b.play(0) and not b.play(27) and b.snapshot()==initial,"illegal square or occupied")
 check(perft(b,5)==1396 and b.snapshot()==initial,"all valid five-move openings")
 check(b.play(19) and b.flips==[27] and b.cells[27]==1 and b.turn==2,"single capture")
 check(b.legal()==[18,20,34],"white replies")
 var moved=b.snapshot()
 b.play(b.best(true))
 b.restore(moved)
 check(b.snapshot()==moved,"undo exact turn")
 moved.flips.clear()
 moved.cells.fill(2)
 check(b.flips==[27] and b.cells[19]==1,"undo copy isolated")
 b.restore(initial)
 b.cells.fill(0)
 b.cells[8]=2
 b.cells[9]=1
 check(not b.play(7),"row boundary")
 b.cells.fill(0)
 for i in [9,11,13,25,29,41,43,45]:b.cells[i]=1
 for i in [18,19,20,26,28,34,35,36]:b.cells[i]=2
 check(b.play(27) and b.flips.size()==8 and b.cells.count(2)==0,"flip all directions")
 check(b.winner==1 and b.legal().is_empty() and b.best(false)==-1,"no moves with space left")
 b.restore(initial)
 b.cells.fill(1)
 b.cells[0]=0
 b.cells[1]=2
 b.cells[62]=2
 b.cells[63]=0
 check(b.play(0) and b.turn==1 and b.passed==2 and b.legal()==[63],"white must pass")
 var skipped=b.snapshot()
 check(not b.play(7) and b.snapshot()==skipped,"invalid move preserves pass")
 check(b.play(63) and b.passed==0 and b.winner==1,"same side plays twice")
 b.restore(skipped)
 check(b.best(true)==63 and b.passed==2,"restore after automatic pass")
 b.restore(initial)
 b.cells.fill(2)
 b.cells[0]=0
 for i in range(2,32):b.cells[i]=1
 check(b.play(0) and b.winner==0 and b.cells.count(1)==32,"equal discs")
 b.start("gomoku")
 check(b.flips.is_empty() and b.last==-1 and b.passed==0 and b.turn==1 and b.winner==-1,"start resets")
 b.restore(initial)
 b.cells[1]=2
 b.cells[2]=1
 check(b.best(true)==0,"corner opportunity")

# Verify complete matches independently using x/y steps rather than rays.
func reference(cells,i,color):
 var taken=[]
 if cells[i]!=0:return taken
 for x in range(-1,2):
  for y in range(-1,2):
   if x==0 and y==0:continue
   var path=[]
   var col=i%8+x
   var row=i/8+y
   while col>=0 and col<8 and row>=0 and row<8:
    var j=row*8+col
    if not cells[j]:break
    if cells[j]==color:
     taken.append_array(path)
     break
    path.append(j)
    col+=x
    row+=y
 taken.sort()
 return taken

# Solve a small endgame by raw disc difference, without search pruning,
# positional bonuses or the production move generator.
func endgame(cells,color,skipped=false):
 var score=-100
 for i in 64:
  if cells[i]:continue
  var path=reference(cells,i,color)
  if path.is_empty():continue
  var next=cells.duplicate()
  next[i]=color
  for j in path:next[j]=color
  score=maxi(score,-endgame(next,3-color))
 if score!=-100:return score
 if skipped:return cells.count(color)-cells.count(3-color)
 return -endgame(cells,3-color,true)

func match_play(kind,black_hard,white_hard):
 var b=fresh(kind)
 var count=0
 var peak=0
 var total=0
 var passes=0
 while b.winner==-1 and count<b.cells.size():
  var before=b.snapshot()
  var moves=b.legal()
  var time=Time.get_ticks_usec()
  var i=b.best(black_hard if b.turn==1 else white_hard)
  var elapsed=Time.get_ticks_usec()-time
  peak=maxi(peak,elapsed)
  total+=elapsed
  if not check(i in moves and before==b.snapshot(),"legal non-mutating advice"):break
  if not check(b.play(i) and b.last==i and b.cells[i]==before.turn,"best move accepted"):break
  if kind=="reversi":
   var expected=[]
   for j in 64:
    if not reference(before.cells,j,before.turn).is_empty():expected.append(j)
   var flips=b.flips.duplicate()
   flips.sort()
   check(expected==moves and flips==reference(before.cells,i,before.turn),"independent legal moves and flips")
   check(b.cells.count(before.turn)==before.cells.count(before.turn)+1+flips.size(),"disc totals")
   if before.cells.count(0)==6 and (black_hard if before.turn==1 else white_hard):
    check(endgame(before.cells,before.turn)==-endgame(b.cells,3-before.turn),"optimal endgame move")
   if b.passed:
    passes+=1
    for j in 64:check(reference(b.cells,j,b.passed).is_empty(),"forced pass")
  count+=1
 check(b.winner!=-1 and b.legal().is_empty(),"match completes")
 if kind=="reversi":
  for j in 64:check(reference(b.cells,j,1).is_empty() and reference(b.cells,j,2).is_empty(),"neither player can move")
  var diff=b.cells.count(1)-b.cells.count(2)
  check(b.winner==(1 if diff>0 else (2 if diff<0 else 0)),"correct final score")
 elif b.winner>0:
  check(b.line.size()>=5 and b.last in b.line,"winning line contains move")
  for i in b.line:check(b.cells[i]==b.winner,"unbroken line")
 else:check(0 not in b.cells,"full draw")
 print(kind," hard=",black_hard,"/",white_hard," turns=",count," winner=",b.winner," passes=",passes," average_us=",total/maxi(count,1)," peak_us=",peak)

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 five()
 discs()
 for kind in ["gomoku","reversi"]:
  match_play(kind,false,true)
  match_play(kind,true,false)
  match_play(kind,true,true)
 print("Bay board: ",checks," checks, failures=",failures)
 quit(mini(failures,1))

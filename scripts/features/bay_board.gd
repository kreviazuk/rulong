extends RefCounted

const DIRS=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),
            Vector2i(1,1),Vector2i(-1,-1),Vector2i(-1,1),Vector2i(1,-1)]
const CORNERS=[0,7,56,63]
const WEIGHTS=[
 110,-24,14,5,5,14,-24,110,
 -24,-44,-4,-3,-3,-4,-44,-24,
 14,-4,8,2,2,8,-4,14,
 5,-3,2,1,1,2,-3,5,
 5,-3,2,1,1,2,-3,5,
 14,-4,8,2,2,8,-4,14,
 -24,-44,-4,-3,-3,-4,-44,-24,
 110,-24,14,5,5,14,-24,110]

# Rays stop at the physical edges. Adjacent pairs point in opposite
# directions, and the same geometry supports both placement games.
static var _rays={}
static var _windows=[]
var kind=""
var size=0
var cells=[]
var turn=1
var last=-1
var line=[]
var flips=[]
var passed=0
var winner=-1

func start(game:String):
 kind=game
 size=15 if kind=="gomoku" else 8
 _geometry(size)
 cells=[]
 cells.resize(size*size)
 cells.fill(0)
 turn=1
 last=-1
 line=[]
 flips=[]
 passed=0
 winner=-1
 if kind=="reversi":
  cells[27]=2
  cells[28]=1
  cells[35]=1
  cells[36]=2

static func _geometry(n):
 if _rays.has(n):return
 var rays=[]
 var bounds=Rect2i(0,0,n,n)
 for i in n*n:
  var from=Vector2i(i%n,i/n)
  var directions=[]
  for d in DIRS:
   var ray=[]
   var p=from+d
   while bounds.has_point(p):
    ray.append(p.x+n*p.y)
    p+=d
   if n==15 or ray.size()>=2:directions.append(ray)
  rays.append(directions)
  if n==15:_windows.append([[],[],[],[]])
 _rays[n]=rays
 if n!=15:return
 for i in n*n:
  for axis in 4:
   var ray=rays[i][axis*2]
   if ray.size()<4:continue
   var five=[i]+ray.slice(0,4)
   for point in five:_windows[point][axis].append(five)

func legal():
 var result=[]
 if winner!=-1:return result
 for i in cells.size():
  if cells[i]!=0:continue
  if kind=="gomoku" or _can_flip(cells,i,turn):result.append(i)
 return result

func play(index)->bool:
 if winner!=-1 or not index is int or index<0 or index>=cells.size() or cells[index]!=0:return false
 var taken=[]
 if kind=="reversi":
  taken=_captures(cells,index,turn)
  if taken.is_empty():return false
 last=index
 passed=0
 flips=taken
 cells[index]=turn
 var other=3-turn
 if kind=="gomoku":
  line=_connected(index)
  if not line.is_empty():winner=turn
  elif 0 not in cells:winner=0
  else:turn=other
 else:
  for i in flips:cells[i]=turn
  if _any_move(cells,other):turn=other
  elif _any_move(cells,turn):passed=other
  else:
   var diff=cells.count(1)-cells.count(2)
   winner=1 if diff>0 else (2 if diff<0 else 0)
 return true

func best(hard:bool):
 if winner!=-1 or cells.is_empty():return -1
 return _five_move(hard) if kind=="gomoku" else _disk_move(hard)

func snapshot()->Dictionary:
 return {"kind":kind,"size":size,"cells":cells.duplicate(),"turn":turn,"last":last,
         "line":line.duplicate(),"flips":flips.duplicate(),"passed":passed,"winner":winner}

func restore(data):
 kind=data.kind
 size=data.size
 _geometry(size)
 cells=data.cells.duplicate()
 turn=data.turn
 last=data.last
 line=data.line.duplicate()
 flips=data.flips.duplicate()
 passed=data.passed
 winner=data.winner

# Free-style five in a row. A line longer than five is a win too.
func _connected(index):
 var rays=_rays[size][index]
 for axis in 4:
  var run=[]
  for i in rays[axis*2+1]:
   if cells[i]!=turn:break
   run.append(i)
  run.reverse()
  run.append(index)
  for i in rays[axis*2]:
   if cells[i]!=turn:break
   run.append(i)
  if run.size()>=5:return run
 return []

func _five_move(hard):
 if cells.count(0)==225:return 112
 var best_index=-1
 var best_score=-1
 for i in 225:
  if cells[i]!=0:continue
  var near=false
  for ray in _rays[15][i]:
   if (not ray.is_empty() and cells[ray[0]]) or (ray.size()>1 and cells[ray[1]]):
    near=true
    break
  if not near:continue
  var attack=_five_score(i,turn,hard)
  if attack>=100000000:return i
  var defense=_five_score(i,3-turn,hard)
  var score=attack+defense*(.89 if hard else .43)
  score+=14-absi(i%15-7)-absi(i/15-7)
  if score>best_score:
   best_score=score
   best_index=i
 return best_index

# In each unblocked window, pretend to place the candidate. Distinct open
# endpoints matter more than the number of overlapping windows. An open
# three has a continuation that would create two different winning moves.
func _five_score(index,color,hard):
 var score=0
 var fours=0
 var threes=0
 for windows in _windows[index]:
  var ends=[]
  var continuations={}
  var open_three=false
  for window in windows:
   var stones=0
   var a=-1
   var b=-1
   for i in window:
    if cells[i]==color:stones+=1
    elif cells[i]!=0:
     stones=-1
     break
    elif i!=index:
     if a<0:a=i
     else:b=i
   if stones==4:return 100000000
   if stones<1:continue
   var strength=[0,3,28,290][stones]
   if not hard:
    score=maxi(score,strength)
    continue
   score+=strength
   if stones==3 and a not in ends:ends.append(a)
   elif stones==2 and not open_three:
    open_three=(continuations.has(a) and continuations[a]!=b) or (continuations.has(b) and continuations[b]!=a)
    continuations[a]=b
    continuations[b]=a
  fours+=ends.size()
  threes+=int(open_three)
 if fours>=2:return score+6000000
 if fours and threes:return score+900000
 if threes>=2:return score+120000
 return score+fours*26000+threes*7000

# Reversi. An uninterrupted string of opposing discs must terminate in a
# friendly disc. Collect all eight directions before flipping anything.
static func _can_flip(board,index,color):
 for ray in _rays[8][index]:
  if board[ray[0]]!=3-color:continue
  for j in range(1,ray.size()):
   if board[ray[j]]==color:return true
   if not board[ray[j]]:break
 return false

static func _captures(board,index,color):
 var result=[]
 for ray in _rays[8][index]:
  if board[ray[0]]!=3-color:continue
  for j in range(1,ray.size()):
   if board[ray[j]]==color:
    result.append_array(ray.slice(0,j))
    break
   if not board[ray[j]]:break
 return result

static func _any_move(board,color):
 for i in 64:
  if not board[i] and _can_flip(board,i,color):return true
 return false

static func _moves(board,color):
 var moves=[]
 for i in 64:
  if not board[i] and _can_flip(board,i,color):
   if i in CORNERS:moves.push_front(i)
   else:moves.append(i)
 return moves

static func _after(board,index,color,taken):
 var next=board.duplicate()
 next[index]=color
 for i in taken:next[i]=color
 return next

func _disk_move(hard):
 var moves=_moves(cells,turn)
 if moves.is_empty():return -1
 if moves.size()==1:return moves[0]
 var best_index=-1
 var value=-INF
 var empty=cells.count(0)
 # Branching is largest in the middle game. Search deeper when the tree
 # narrows, then score the last six placements exactly, including passes.
 var depth=empty if empty<=6 else (3 if moves.size()<=3 or empty<=9 else 2)
 for i in moves:
  var taken=_captures(cells,i,turn)
  var score=taken.size()*10+WEIGHTS[i]*.2
  if hard:score=-_search(_after(cells,i,turn,taken),3-turn,depth-1,-INF,-value,false)
  if score>value:
   value=score
   best_index=i
 return best_index

# Count both sides' mobility in a single scan. A ray starting in black and
# ending in white gives white a move on this empty square, and vice versa.
static func _evaluate(board:Array,color:int):
 var black=0
 var white=0
 var value=0
 var late=board.count(0)<12
 for i in 64:
  if board[i]:
   var weight=WEIGHTS[i]
   if weight<=-24:
    var corner=(0 if i%8<4 else 7)+(0 if i<32 else 56)
    if board[corner]:weight=6
   if late:weight+=5
   value+=weight if board[i]==1 else -weight
   continue
  var mask=0
  for ray in _rays[8][i]:
   var first=board[ray[0]]
   if not first or mask&first:continue
   for pos in ray:
    if not board[pos]:break
    if board[pos]!=first:
     mask|=first
     break
   if mask==3:break
  if mask&1:white+=1
  if mask&2:black+=1
 if black+white==0:
  var diff=board.count(1)-board.count(2)
  value=signi(diff)*10000+diff
 else:value+=(black-white)*7
 return value if color==1 else -value

static func _search(board,color,depth,alpha,beta,skipped):
 if depth==0:return _evaluate(board,color)
 var moves=_moves(board,color)
 if moves.is_empty():
  if skipped:
   var diff=board.count(color)-board.count(3-color)
   return signi(diff)*10000+diff
  return -_search(board,3-color,depth,-beta,-alpha,true)
 var best_value=-INF
 for i in moves:
  var next=_after(board,i,color,_captures(board,i,color))
  var score=-_search(next,3-color,depth-1,-beta,-alpha,false)
  best_value=maxf(best_value,score)
  alpha=maxf(alpha,score)
  if alpha>=beta:break
 return best_value

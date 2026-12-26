extends RefCounted

# A proposal uses one private copy of the current floor. The preview and
# the committed house share the same grid, fixtures, routes and stairway.
const P=preload("res://scripts/features/lights/build_plan.gd")
const FLOORS=[1,2,3,4,6]
const SUITES=[[2,16,32,8,9],[29,27,8,25,1],[3,6,7,31,32],[5,4,26,8],[23,28,10,14]]
const YARDS=["Orchard","Koi pond","Pool deck","Tea patio","Flower beds","Pet run","Footpath","Fountain"]
const PLANTS=[[18,17,18,21,18],[19,17,21,18,17],[20,21,21,8,17],[32,2,17,8,7],[17,17,18,17,21],[22,30,25,17,18],[],[24,17,8,17,21]]
const TRIM=[1,7,3,6]
const BORDERS=[0,4,5]
const SIDES=["South","West","North","East"]
const DELTA=[9,-1,-9,1]
const SITE_YARD=[2,4,1,7,0,3,5,2]
const SITE_PATH=[11,8,10,9,8,10,9,11]
const SITE_WALL=[0,2,2,1,0,3,1,3]
const MODES=["Add room","Extend","Open plan","Clear plot"]
const FILL=["Keep items","Furnish","Empty"]
const BUILD=0
const EXTEND=1
const JOIN=2
const CLEAR=3
var yard=false
var kind=BUILD
var garden=0
var surface=8
var fence=0
var room=0
var finish=0
var side=0
var fit=0

func defaults(site):
 garden=SITE_YARD[site]
 surface=SITE_PATH[site]
 finish=SITE_WALL[site]

static func selection(first,last):
 var a=Vector2i(first%9,first/9)
 var b=Vector2i(last%9,last/9)
 return Rect2i(a.min(b),(a-b).abs()+Vector2i.ONE)

static func neighbor(i,dir):
 var j=i+DELTA[dir]
 if j<0 or j>=54 or (abs(i-j)==1 and i/9!=j/9):return -1
 return j

# Single flood fill per layout. Occupied tiles may be approached but
# never traversed. Test individual room keys when checking an occupant.
static func access(rows,locks={},base=0,who=""):
 var reach={P.ENTRY:true}
 var stack=[P.ENTRY]
 while not stack.is_empty():
  var i=stack.pop_back()
  for d in 4:
   var j=neighbor(i,d)
   if j<0 or reach.has(j) or P.closed(rows[i],rows[j],i,j):continue
   if not locks.is_empty():
    var carrier=maxi(i,j)
    var row=rows[carrier]
    if row[1] not in [1,29] and row[2 if d%2==0 else 3]==2 and locks.get(str(base+carrier),who)!=who:continue
   reach[j]=true
   if rows[j][1]==0:stack.append(j)
 return reach

static func safe(rows,level,hearth):
 var base=level*54
 var reach=access(rows)
 var locks=hearth.get("locks",{})
 for k in hearth.get("actors",{}):
  var i=int(hearth.actors[k].cell)-base
  if i<0 or i>=54:continue
  if rows[i][1]!=0 or not reach.has(i):return "Someone is here. Move them first."
  if not locks.is_empty() and not access(rows,locks,base,k).has(i):return "Unlock a door for the family."
 for i in 54:
  if rows[i][1]!=0 and not reach.has(i):return "No path to the "+P.STUFF[rows[i][1]].to_lower()+"."
 return ""

static func edge(rows,i,d,material):
 var j=neighbor(i,d)
 var row=rows[maxi(i,j)]
 var slot=2+d%2
 if j<0 and d in [0,3]:
  slot=5 if d==0 else 4
  if row.size()==4:
   if material==0:return
   row.append_array([0,0])
 row[slot]=material
 if row.size()==6 and row[4]==0 and row[5]==0:row.resize(4)

static func boundary(i,d,rect):
 var j=neighbor(i,d)
 return j<0 or not rect.has_point(Vector2i(j%9,j/9))

# Prefer the middle of the selected side. Insert another exit only where
# the new walls separated an existing wing from the landing.
static func open_routes(rows,edges):
 var reach=access(rows)
 var count=0
 while reach.size()<54:
  var door=[]
  for e in edges:
   var a=e[1]
   var b=neighbor(a,e[2])
   if b<0 or reach.has(a)==reach.has(b):continue
   if rows[a if reach.has(a) else b][1]!=0:continue
   if not P.closed(rows[a],rows[b],a,b):continue
   if rows[a][1]==0 and rows[b][1]==0:
    door=e
    break
   if door.is_empty():door=e
  if door.is_empty():break
  edge(rows,door[1],door[2],2)
  var next=access(rows)
  if next.size()<=reach.size():break
  reach=next
  count+=1
 return count

func _shell(rows,area,rect):
 var borders=[]
 var centre=Vector2(rect.position)+(Vector2(rect.size)-Vector2.ONE)*.5
 for i in area:
  var x=i%9
  var y=i/9
  for d in 4:
   if not boundary(i,d,rect):
    if d in [0,3]:edge(rows,i,d,0)
    continue
   if not yard and kind==JOIN:continue
   var wall=TRIM[finish]
   if yard:wall=BORDERS[fence]
   elif kind==CLEAR:wall=0
   elif kind==EXTEND and d==side and neighbor(i,d)>=0:wall=0
   elif wall in [3,6] and (x+y)%2==1:wall=1
   edge(rows,i,d,wall)
   if wall:
    var priority=absf(x-centre.x) if d%2==0 else absf(y-centre.y)
    borders.append([priority+(0 if d==side else 12),i,d])
 borders.sort_custom(func(a,b):return a[0]<b[0])
 return open_routes(rows,borders)

func _furnish(rows,area,rect,hearth,base):
 var skip=[P.ENTRY]
 for person in hearth.get("actors",{}).values():skip.append(int(person.cell)-base)
 var candidates=[]
 for i in area:
  if i in skip:continue
  var x=i%9
  var y=i/9
  var door=false
  var score=0
  for d in 4:
   if boundary(i,d,rect):score+=16
   var j=neighbor(i,d)
   if j>=0 and rows[maxi(i,j)][2+d%2]==2:door=true
  if door:continue
  # Prefer corners opposite the chosen entrance.
  score+=[5-y,x,y,8-x][side]
  candidates.append([score,i])
 candidates.sort_custom(func(a,b):return a[0]>b[0])
 var pieces=PLANTS[garden] if yard else SUITES[room]
 var n=0
 var limit=mini(pieces.size(),maxi(1,(area.size()+1)/2))
 var before=access(rows).size()
 for slot in candidates:
  if n>=limit:break
  var i=slot[1]
  rows[i][1]=pieces[n]
  if access(rows).size()<before:
   rows[i][1]=0
   continue
  n+=1
 return n

func propose(cells,level,first,last,hearth):
 var base=54*level
 var rows=cells.slice(base,base+54,1,true)
 var rect=selection(first,last)
 var area=[]
 var bare=not yard and kind==CLEAR
 for y in range(rect.position.y,rect.end.y):
  for x in range(rect.position.x,rect.end.x):
   var i=y*9+x
   area.append(i)
   rows[i][0]=surface if yard else (0 if bare else FLOORS[room])
   if yard or bare or fit!=0:rows[i][1]=0
 var doors=_shell(rows,area,rect)
 var placed=0
 if yard or (not bare and fit==1):placed=_furnish(rows,area,rect,hearth,base)
 var issue=safe(rows,level,hearth)
 var changed={}
 var removed=0
 for i in 54:
  var old=cells[base+i]
  if old==rows[i]:continue
  changed[base+i]=old
  if old[1]!=0 and old[1]!=rows[i][1]:removed+=1
 if issue=="":
  # Unmodified older layouts can have empty corners behind a tree or a bed.
  # A room itself still needs a reachable floor or piece of furniture.
  var reachable=access(rows)
  if not area.any(func(i):return reachable.has(i)):issue="No path. Try a different outline."
 if issue=="" and changed.is_empty():issue="This area already matches."
 return {"rows":rows,"rect":rect,"changed":changed,"doors":doors,"removed":removed,"placed":placed,"issue":issue}

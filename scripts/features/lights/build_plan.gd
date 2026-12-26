extends RefCounted

const Num=preload("res://scripts/features/learning_book.gd")
const SIZE=54
const ENTRY=49
const SITES=[
 ["Beach Cabin",180,"e1b678","fbdbad"],["Garden Villa",270,"83bd82","b8d891"],
 ["Houseboat",350,"63c1ce","85d3d7"],["Hilltop Manor",440,"7c9e86","bad596"],
 ["Maple Farm",250,"c4965d","e5b46c"],["Ocean Loft",380,"6299b3","a5cfdf"],
 ["Studio",125,"69ad95","94d2a9"],["Private Island",800,"45bcb0","95e3ce"]]
const FLOORS=["1st floor","2nd floor","Basement"]
const GROUPS=["Floors","Walls","Living","Hobbies","Garden"]
const TILES=["Lawn","Lounge","Bedroom","Kitchen","Bath","Patio","Garage","Path","Meadow","Pebbles","Cedar","Sand"]
const EDGES=["Erase","Wood wall","Door","Bay window","Hedge","Railing","Lit window","Brick wall"]
const STUFF=["Remove","Bed","Sofa","Stove","Tub","Toilet","Fridge","Dining table","Floor lamp",
 "Cinema","Treadmill","Console","Piano","Easel","PC","Fish tank","Bookcase",
 "Flower bed","Fruit tree","Pond","Pool","Lounger","Kennel","Car","Fountain",
 "Toy box","Washer","Wardrobe","Desk","Double bed","Cat tree","Oven","Coffee table"]
# Caption, minutes, drain, need changes, skill and shared wear group.
const USE=[
 ["Stroll",10,1,{"fun":3},"",0],["Nap",45,-28,{"fun":6},"",0],
 ["Watch TV",25,-8,{"fun":22},"",0],["Cook a meal",30,-15,{"hunger":56},"cooking",1],
 ["Take a bath",25,-4,{"hygiene":85,"fun":12},"",0],["Use toilet",5,0,{"bladder":100},"",0],
 ["Grab a snack",10,-8,{"hunger":34},"",2],["Have tea",20,-4,{"fun":14,"hunger":6},"",0],
 ["Read at night",15,1,{"fun":10},"",0],["Watch a movie",70,-5,{"fun":53},"",3],
 ["Work out",25,8,{"fun":15,"hygiene":-15},"sport",4],["Play games",30,3,{"fun":33},"",5],
 ["Play a tune",30,3,{"fun":19},"music",0],["Paint scenery",35,3,{"fun":17},"painting",0],
 ["Write code",45,5,{"fun":12},"coding",6],["Feed fish",10,1,{"fun":12},"",0],
 ["Read a novel",20,1,{"fun":16},"",0],["Prune flowers",15,2,{"fun":17},"",0],
 ["Water",15,3,{"fun":15},"",0],["Watch koi",15,-2,{"fun":12},"",0],
 ["Swim",30,7,{"fun":27,"hygiene":13},"sport",0],["Sunbathe",20,-11,{"fun":6},"",0],
 ["Play with dog",15,2,{"fun":18},"",0],["Service car",30,4,{"fun":14},"",0],
 ["Listen to water",10,-2,{"fun":12},"",7],
 ["Stack blocks",15,1,{"fun":23},"",0],["Do laundry",20,2,{"hygiene":21},"",2],
 ["Try outfits",10,0,{"fun":10},"",0],["Keep a diary",25,2,{"fun":14},"",0],
 ["Take a nap",40,-40,{"fun":5},"",0],["Play with cat",15,1,{"fun":17},"",0],
 ["Bake cookies",30,2,{"hunger":18},"cooking",1],["Brew tea",15,-5,{"fun":11},"",0]]
const FRIENDS=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]
const FIELDS=["owned","style","cells","wear","clean","invite","host","until","water","harvest","bond"]
const LIMITS=[11,32,7,7,7,7]

# Cells hold surface, furniture, north edge, west edge. Only perimeter
# cells may carry two extra edges (east, south) where no neighbor exists.
static func create(style):
 var cells=[]
 for level in 3:
  for i in SIZE:
   var x=i%9
   var y=i/9
   var t=0
   if x>0 and x<8 and y<4:
    if x<4:t=2 if y<2 else 4
    else:t=3 if x>5 and y<2 else 1
   elif y>=4 and (x==4 or x==5):t=7
   if level==1:t=5 if x==0 or x==8 or y==5 else 2
   if level==2:t=6 if x<4 else 1
   if level==0 and x>4 and y==4:t=5
   var north=(6 if x%3==2 else (3 if x%3==1 else 1)) if y==0 and t!=0 else 0
   var west=0
   if level==0:
    if y==2 and x>0 and x<4:north=1
    if y==4 and x>0 and x<8:north=2 if x==4 else 3
    if y<4 and x in [1,4,8]:west=2 if y%2==1 else 1
    if y==4 and x!=0 and x!=8 and x!=4:north=5
   if level==1 and y==5:north=5 if x!=4 else 2
   if level==2 and x==4:west=2 if y==3 else 7
   cells.append([t,0,north,west])
 var objects=[
  {0:18,1:1,2:8,5:2,6:3,7:6,8:18,18:17,19:4,20:5,24:7,26:17,27:18,35:18,36:19,42:21,43:20,44:17,46:22,32:24},
  {1:16,2:1,4:16,5:12,7:8,9:17,16:8,19:14,22:13,26:18,29:15,34:2,45:21,52:17},
  {1:23,2:23,5:9,6:11,7:10,24:2,28:15,32:10,35:8,43:11}]
 match style:
  1:
   for k in [8,27,35,46]:objects[0][k]=17
   objects[0][43]=19
  2:
   objects[0][36]=20
   objects[0][43]=19
   objects[1][29]=19
  3:
   objects[0][5]=12
   objects[0][43]=17
   objects[1][5]=9
  4:
   objects[0][43]=18
   objects[0][46]=18
  5:
   objects[0][5]=14
   objects[0][42]=2
   objects[0][32]=15
  6:
   for k in [2,8,18,26,32,35,43,46]:objects[0].erase(k)
  7:
   objects[0][36]=20
   objects[0][35]=21
   objects[0][46]=21
 for z in 3:
  for k in objects[z]:cells[SIZE*z+k][1]=objects[z][k]
 return {"owned":false,"style":style,"cells":cells,"wear":[0,0,0,0,0,0,0,0],"clean":0,
 "invite":0,"host":0,"until":0,"water":0,"harvest":0,"bond":false}

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=FIELDS.size() or not d.get("owned") is bool:return false
 if not Num.integer(d.get("style"),0,7) or not d.get("cells") is Array or d.cells.size()!=SIZE*3:return false
 for i in d.cells.size():
  var row=d.cells[i]
  if not row is Array or row.size() not in [4,6]:return false
  for j in row.size():
   if not Num.integer(row[j],0,LIMITS[j]):return false
  if row.size()==6:
   if row[4]==2 or row[5]==2 or (row[4]==0 and row[5]==0):return false
   if (row[4]!=0 and i%9!=8) or (row[5]!=0 and i%SIZE<45):return false
  if i%SIZE==ENTRY and row[1]!=0:return false
 if not d.get("wear") is Array or d.wear.size()!=8:return false
 for n in d.wear:
  if not Num.integer(n,0,4):return false
  if not d.owned and n>0:return false
 if d.wear[0]!=0:return false
 for k in ["clean","invite","water","harvest"]:
  if not Num.integer(d.get(k),0,s.day):return false
  if not d.owned and d[k]>0:return false
 if d.harvest>d.water or (d.owned and d.clean==0):return false
 if not Num.integer(d.get("until"),0,1439) or not Num.integer(d.get("host"),0,20):return false
 if not d.get("bond") is bool:return false
 if d.invite==0:return d.host==0 and d.until==0 and not d.bond
 return int(d.host) in FRIENDS and d.until>0

static func closed(a,b,i,j):
 if j<0 or j>=SIZE or (abs(i-j)==1 and i/9!=j/9):return true
 var edge=b[3] if j==i+1 else (a[3] if j==i-1 else (b[2] if j>i else a[2]))
 return edge!=0 and edge!=2

# Furniture is approached from a free side. Doors are traversable both ways.
static func route(cells,level,from,to):
 var base=level*SIZE
 var prev={from:-1}
 var todo=[from]
 var found=-1
 while not todo.is_empty():
  var i=int(todo.pop_front())
  if i==to:
   found=i
   break
  for j in [i-9,i+9,i-1,i+1]:
   if j<0 or j>=SIZE or prev.has(j):continue
   var next=cells[base+j]
   if closed(cells[base+i],next,i,j):continue
   if next[1]!=0:
    if j==to:found=i
    continue
   prev[j]=i
   todo.append(j)
  if found>=0:break
 var result=[]
 while found>=0:
  result.push_front(found)
  found=prev[found]
 return result

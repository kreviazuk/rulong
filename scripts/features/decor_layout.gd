extends RefCounted

# The save uses stable catalog/lesson IDs. Positions are [left, back, clockwise quarter turns].
const W=12
const H=9
const PAGE_SIZE=6
const ICON_PX=144
const FURNITURE={
 "plant":["Houseplant","Plant",0,1,1],"desk":["Desk","Desk",0,3,2],
 "chair":["Chair","Chair",0,1,1],"rug":["Rug","Rug",0,4,3],
 "sofa":["Sofa","Sofa",0,4,2],"bed":["Bed","Bed",0,3,4],
 "lamp":["Floor lamp","Floor lamp",18,1,1],"bookshelf":["Bookshelf","Bookcase",32,2,1],
 "table":["Coffee table","Coffee table",26,2,1],"armchair":["Armchair","Armchair",45,2,2],
 "stand":["Nightstand","Nightstand",23,1,1],"wardrobe":["Wardrobe","Wardrobe",62,2,1],
 "tv":["TV","TV",85,3,1],"tank":["Fish tank","Fish tank",41,2,1],
 "piano":["Piano","Piano",95,3,1],"bear":["Teddy bear","Teddy bear",12,1,1],
 "canvas":["Easel","Easel",36,1,1],"dresser":["Dresser","Vanity",54,2,1],
 "globe":["Globe","Globe",24,1,1],"cart":["Book cart","Book cart",29,2,1],
 "kitty":["Cat cushion","Cat cushion",16,1,1]}

static func page_count():
 return ceili(FURNITURE.size()/float(PAGE_SIZE))
static func catalog_page(index):
 var start=index*PAGE_SIZE
 return FURNITURE.keys().slice(start,start+PAGE_SIZE)
static func icon_rect(index):
 return Rect2((index%PAGE_SIZE)*ICON_PX,(index/PAGE_SIZE)*ICON_PX,ICON_PX,ICON_PX)

const BASE={"bed":[0,1,0],"sofa":[4,1,0],"desk":[9,2,0],"plant":[2,6,0],"chair":[9,6,2],"rug":[4,5,0]}
const THEMES={"honey":"Apricot sun","ocean":"Sea mint","plum":"Wisteria dusk"}
const LESSONS={
 "beside":["Put the plant next to the desk.","Put · plant · desk","plant","desk"],
 "on":["Put the chair on the rug.","Put · chair · rug","chair","rug"],
 "corner":["Move the bed into the back left corner.","Move · bed · corner","bed",""],
 "against":["Place the sofa against the back wall.","Place · sofa · wall","sofa",""],
 "front":["Put the rug in front of the sofa.","Put · rug · sofa","rug","sofa"],
 "left":["Put the plant just to the left of the sofa.","Put · plant · sofa","plant","sofa"],
 "right":["Move the desk to the right of the sofa.","Move · desk · sofa","desk","sofa"],
 "under":["Slide the rug under the chair.","Slide · rug · chair","rug","chair"]}
const SLOTS=["A","B","C"]

static func size_for(id,turn):
 var f=FURNITURE[id]
 return Vector2i(f[3],f[4]) if int(turn)%2==0 else Vector2i(f[4],f[3])

static func bounds(id,p):
 return Rect2i(Vector2i(p[0],p[1]),size_for(id,p[2]))

static func clear(placed,id,p):
 var area=bounds(id,p)
 if not Rect2i(0,0,W,H).encloses(area):return false
 if id!="rug":
  for key in placed:
   if key!=id and key!="rug" and area.intersects(bounds(key,placed[key])):return false
 return true

static func locate(placed,id,turn=0):
 # Prefer a free area near the front, rotated if necessary.
 for q in 2:
  for z in range(H-1,-1,-1):
   for x in W:
    var candidate=[x,z,(turn+q)%4]
    if clear(placed,id,candidate):return candidate
 return [0,0,turn]

static func _valid_vec(value):
 if not value is Array or value.size()!=3:return false
 for n in value:
  if not (n is float or n is int) or n<0 or n>W or n!=int(n):return false
 return value[2]<4

static func _sanitize_plan(raw,owned):
 var plan={"theme":"honey","placed":{}}
 if not raw is Dictionary:return plan
 if raw.get("theme") in THEMES:plan.theme=raw.theme
 if not raw.get("placed") is Dictionary:return plan
 for key in raw.placed:
  var pos=raw.placed[key]
  if key in owned and _valid_vec(pos) and clear(plan.placed,key,pos):
   plan.placed[key]=[int(pos[0]),int(pos[1]),int(pos[2])]
 return plan

static func state(sim):
 var d=sim.extension_state("decor")
 var owned=BASE.keys()
 if d.get("owned") is Array:
  for id in d.owned:
   if id in FURNITURE and id not in owned:owned.append(id)
 d.owned=owned
 if not d.get("placed") is Dictionary:d.placed=BASE.duplicate(true)
 var active=_sanitize_plan(d,owned)
 d.placed=active.placed
 d.theme=active.theme
 var done=[]
 if d.get("completed") is Array:
  for id in d.completed:
   if id in LESSONS and id not in done:done.append(id)
 d.completed=done
 var plans={}
 if d.get("plans") is Dictionary:
  for slot in SLOTS:
   var val=d.plans.get(slot)
   if val is Dictionary and val.get("placed") is Dictionary:plans[slot]=_sanitize_plan(val,owned)
 d.plans=plans
 return d

static func matches(placed,id):
 var l=LESSONS[id]
 if not placed.has(l[2]) or (l[3]!="" and not placed.has(l[3])):return false
 var a=bounds(l[2],placed[l[2]])
 if id=="corner":return a.position==Vector2i.ZERO
 if id=="against":return a.position.y==0
 var b=bounds(l[3],placed[l[3]])
 var across=a.position.x<b.end.x and a.end.x>b.position.x
 var row=a.position.y<b.end.y and a.end.y>b.position.y
 match id:
  "beside":return (row and (a.end.x==b.position.x or a.position.x==b.end.x)) or (across and (a.end.y==b.position.y or a.position.y==b.end.y))
  "on":return b.encloses(a)
  "under":return a.encloses(b)
  "left":return row and a.end.x==b.position.x
  "right":return row and a.position.x>=b.end.x
  "front":
   match placed[l[3]][2]:
    0:return across and a.position.y-b.end.y in [0,1]
    1:return row and b.position.x-a.end.x in [0,1]
    2:return across and b.position.y-a.end.y in [0,1]
    3:return row and a.position.x-b.end.x in [0,1]
 return false

static func hint_for(placed,id):
 var key=LESSONS[id][2]
 var temp=placed.duplicate()
 var origin=placed.get(key,BASE[key])
 var start=origin[2]
 var best=[]
 var score=100
 for q in 2:
  for z in H:
   for x in W:
    var proposal=[x,z,(start+q)%4]
    if not clear(placed,key,proposal):continue
    temp[key]=proposal
    if not matches(temp,id):continue
    var cost=abs(origin[0]-x)+abs(origin[1]-z)+q*20
    if cost<score:
     best=proposal
     score=cost
 return best

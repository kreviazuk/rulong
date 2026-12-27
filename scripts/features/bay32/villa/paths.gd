extends RefCounted

# Footprint of each fixture, including a little room for the walker's feet.
const LIMITS=Rect2(-11.52,.62,23.04,12.91)
const WATER=Rect2(2.14,4.39,8.72,5.72)
const BED=Rect2(-10.36,4.39,6.72,4.22)
const DOOR=Vector2(0,1.5)
const STOPS={"home":DOOR,"garage":Vector2(-9,1.32),"pool":Vector2(4.7,4.03),
 "garden":Vector2(-6.1,4.03),"decor":Vector2(0,10.59)}
var blocks=[]
var corners=[]
var edges=[]

static func slot(i):
 return Vector2(i*3.-9.,12.)

func layout(spec):
 blocks.clear()
 if spec.pool:blocks.append(WATER)
 if spec.garden:blocks.append(BED)
 for i in spec.items.size():
  if spec.items[i]:blocks.append(Rect2(slot(i)-Vector2.ONE*1.01,Vector2.ONE*2.02))
 # Connect visible corners once per layout, then add the two endpoints on tap.
 corners.clear()
 edges.clear()
 for box in blocks:
  var r=box.grow(.045)
  for p in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
   if free_at(p):
    var links=[]
    for j in corners.size():
     if clear_line(p,corners[j]):
      links.append(j)
      edges[j].append(corners.size())
    corners.append(p)
    edges.append(links)

func free_at(p:Vector2):
 if not p.is_finite() or not LIMITS.has_point(p):return false
 for box in blocks:
  if box.has_point(p):return false
 return true

static func closest(p:Vector2,box:Rect2):
 return p.clamp(box.position,box.end)

func snap(p:Vector2):
 var q=closest(p,LIMITS.grow(-.003))
 if free_at(q):return q
 var best=DOOR
 for box in blocks:
  if not box.has_point(q):continue
  var r=box.grow(.12)
  for v in [Vector2(r.position.x,q.y),Vector2(r.end.x,q.y),Vector2(q.x,r.position.y),Vector2(q.x,r.end.y)]:
   if free_at(v) and q.distance_to(v)<q.distance_to(best):best=v
 return best

func clear_line(a:Vector2,b:Vector2):
 # Slab intersection. Do not slip diagonally through corners on long frames.
 for r in blocks:
  if maxf(a.x,b.x)<r.position.x or minf(a.x,b.x)>r.end.x:continue
  if maxf(a.y,b.y)<r.position.y or minf(a.y,b.y)>r.end.y:continue
  var d=b-a
  if absf(d.x)<.000001 or absf(d.y)<.000001:return false
  var lo=(r.position-a)/d
  var hi=(r.end-a)/d
  if maxf(minf(lo.x,hi.x),minf(lo.y,hi.y))<=minf(maxf(lo.x,hi.x),maxf(lo.y,hi.y)):return false
 return true

func slide(a,delta):
 var q=a+delta
 if free_at(q) and clear_line(a,q):return q
 for axis in [Vector2.RIGHT,Vector2.DOWN]:
  q=a+axis*delta
  if free_at(q) and clear_line(a,q):return q
 return a

func path(a:Vector2,b:Vector2):
 if not free_at(a) or not free_at(b):return []
 if clear_line(a,b):return [b]
 var open=[]
 var costs=[]
 var previous=[]
 var solution=-1
 var distance=INF
 for i in corners.size():
  open.append(i)
  costs.append(a.distance_to(corners[i]) if clear_line(a,corners[i]) else INF)
  previous.append(-1)
 while not open.is_empty():
  var next=-1
  for i in open:
   if costs[i]<distance and (next<0 or costs[i]<costs[next]):next=i
  if next<0:break
  open.erase(next)
  var p=corners[next]
  var total=costs[next]+p.distance_to(b)
  if total<distance and clear_line(p,b):
   distance=total
   solution=next
  for i in edges[next]:
   var through=costs[next]+p.distance_to(corners[i])
   if through<costs[i]:
    costs[i]=through
    previous[i]=next
 if solution<0:return []
 var result=[b]
 while solution>=0:
  result.push_front(corners[solution])
  solution=previous[solution]
 return result

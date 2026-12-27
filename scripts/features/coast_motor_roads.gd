extends RefCounted

const Bay=preload("res://scripts/features/coast_bay.gd")
const District=preload("res://scripts/features/coast_district.gd")
const SIZE=.77
const WIDTH=1.096*SIZE
const LENGTH=2.41*SIZE
const CROSSING=-29.

static func forward(yaw):
 return Vector2(-sin(yaw),-cos(yaw))

static func right(yaw):
 return Vector2(cos(yaw),-sin(yaw))

static func bounds(yaw):
 return forward(yaw).abs()*LENGTH+right(yaw).abs()*WIDTH

# Outer lanes on the original asphalt, four bent shopping streets and
# four inner links. The boardwalk, parks and island bridges stay pedestrian.
static func road(p):
 if p.x< -6.39:return false
 if p.x<6.39:return p.y>=-83.48 and p.y<=17.54
 var z=p.y-Bay.bend(p.x)
 if p.x>143.39 or z< -81.4 or z>15.45:return false
 for row in District.ZS:
  if absf(z-row)<3.35:return true
 for i in range(1,District.XS.size()):
  if absf(p.x-District.XS[i])<3.28:return true
 return false

static func nearest(items,value):
 var best=items[0]
 for item in items:
  if absf(item-value)<absf(best-value):best=item
 return best

# Return an anchor on the nearest lane, its local tangent and normal.
static func lane(p):
 var z=p.y-Bay.bend(p.x)
 var row=nearest(District.ZS,z)
 var col=nearest([0.,32.,68.,104.,140.],p.x)
 if p.x<6.45 or (p.x<11.8 and absf(z-row)>3.4):
  return [Vector2(0,clampf(p.y,-80.,14.)),0.,0]
 if col!=0 and absf(col-p.x)<absf(z-row):
  return [Bay.along(Vector2(col,clampf(z,-78.,12.))),0.,1]
 var x=clampf(p.x,8.7,140.)
 var slope=Bay.bend(x+.5)-Bay.bend(x-.5)
 return [Bay.along(Vector2(x,row)),-PI*.5-atan(slope),2]

static func overlaps(at,yaw,pos,radius):
 var gap=pos-at
 return absf(gap.dot(forward(yaw)))<LENGTH+radius and absf(gap.dot(right(yaw)))<WIDTH+radius

static func blocked(stage,at,yaw):
 var axis=forward(yaw)
 var side=right(yaw)
 var half=bounds(yaw)
 for car in stage.traffic.cars:
  var pos=car.body.position
  var gap=Vector2(pos.x,pos.z)-at
  if absf(gap.x)>half.x+car.half.x+.09 or absf(gap.y)>half.y+car.half.y+.09:continue
  if absf(gap.dot(axis))>LENGTH+axis.abs().dot(car.half)+.09:continue
  if absf(gap.dot(side))>WIDTH+side.abs().dot(car.half)+.09:continue
  return "Traffic"
 for item in stage.obstacles:
  if item[0].distance_squared_to(at)>18.:continue
  var gap=item[0]-at
  var dx=maxf(0.,absf(gap.dot(side))-WIDTH)
  var dz=maxf(0.,absf(gap.dot(axis))-LENGTH)
  if dx*dx+dz*dz<item[1]:return "Obstacle"
 for d in [0.,LENGTH,-LENGTH]:
  var centre=at+axis*d
  for x in [-WIDTH,WIDTH,0.]:
   var probe=centre+side*x
   if not road(probe) or not stage.district.contains(probe):return "Curb"
   for box in stage.clip_boxes:
    if box.has_point(probe):return "Obstacle"
 return ""

static func pedestrians(c):
 var spots=[]
 for actor in c.town.actors+c.neighbors.actors.values()+c.neighbors.crowd.active.values()+c.stage.family.crowd:
  if actor.body.visible:
   var p=actor.body.position
   if c.point.distance_squared_to(Vector2(p.x,p.z))<64.:spots.append(Vector2(p.x,p.z))
 return spots

static func pedestrian(at,yaw,people):
 for p in people:
  if overlaps(at,yaw,p,.4):return true
 return false

static func space(c,parking):
 var d=lane(c.point)
 var pivot=d[0]
 var yaw=d[1]
 var major=d[2]==0
 var along=forward(yaw)
 var side=right(yaw)
 var side_sign=1. if (c.point-pivot).dot(side)>=0. else -1.
 var offset=(5.04 if major else 1.9) if parking else (1.86 if major else .48)
 var people=pedestrians(c)
 for n in 17:
  var move=along*float((n+1)/2)*(1. if n%2==0 else -1.)
  for curb in [side_sign,-side_sign]:
   var pos=pivot+move+side*curb*offset
   var direction=yaw if curb>0 else yaw+PI
   if major and absf(pos.y-CROSSING)<5.:continue
   if parking and major and curb>0 and absf(pos.y-nearest(District.ZS,pos.y))<5.4:continue
   if blocked(c.stage,pos,direction)!="" or pedestrian(pos,direction,people):continue
   if not parking:return [pos,direction]
   var walk=pos+side*curb*(3.14 if major else 2.34)
   if not c.stage.can_stand(walk,direction) or pedestrian(walk,direction,people):continue
   return [pos,direction,walk]
 return []

static func sidewalk(c,resume_yaw=null):
 # A full block can be occupied. Leave the car at the garage and put
 # the driver on the closest reachable pavement instead of trapping them.
 var d=lane(c.point)
 var sides=[-1.,1.]
 if resume_yaw!=null and (c.point-d[0]).dot(right(d[1]))>0.:sides.reverse()
 for n in 18:
  for curb in sides:
   var pos=d[0]+right(d[1])*curb*(8.14 if d[2]==0 else 3.65)
   pos+=forward(d[1])*(n/2)*(1. if n%2 else -1.)
   if resume_yaw!=null and road(pos):continue
   if absf(pos.x)>6.88 and c.stage.can_stand(pos,d[1] if resume_yaw==null else resume_yaw):return pos
 return Vector2(9.04,0.)

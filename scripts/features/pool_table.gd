extends RefCounted

# Coordinates are on the cloth. The cue ball is 0, and 8 is in the centre.
const SIZE=Vector2(1000,500)
const R=15.
const POCKET_R=35.
const POCKETS=[Vector2(0,0),Vector2(500,0),Vector2(1000,0),
 Vector2(0,500),Vector2(500,500),Vector2(1000,500)]
const ORDER=[1,10,2,3,8,11,12,4,13,5,6,14,7,9,15]
const SPEED=1850.
const DRAG=410.
const STEP=1./90.
const CUSHION=.81
const ELASTICITY=.97
var pos=PackedVector2Array()
var vel=PackedVector2Array()
var sunk=[]
var moving=false
var first=-1
var potted=[]
var rail=false
var rails=[]
var accumulator=0.

func _init():
 rack()

func rack():
 pos.resize(16)
 vel.resize(16)
 vel.fill(Vector2.ZERO)
 sunk.resize(16)
 sunk.fill(false)
 pos[0]=Vector2(250,250)
 var index=0
 for row in 5:
  for j in row+1:
   pos[ORDER[index]]=Vector2(700.,250.)+Vector2(row*sqrt(3.)*.5,j-row*.5)*(2.*R+.05)
   index+=1
 moving=false
 _clear_shot()

func _clear_shot():
 first=-1
 rail=false
 rails.clear()
 potted.clear()
 accumulator=0.

func can_place(p:Vector2)->bool:
 if moving or not p.is_finite() or p.x<R or p.y<R or p.x>SIZE.x-R or p.y>SIZE.y-R:return false
 for pocket in POCKETS:
  if p.distance_squared_to(pocket)<=POCKET_R*POCKET_R:return false
 for i in range(1,16):
  if not sunk[i] and p.distance_squared_to(pos[i])<4.*R*R:return false
 return true

func place(p:Vector2)->bool:
 if not can_place(p):return false
 pos[0]=p
 vel[0]=Vector2.ZERO
 sunk[0]=false
 return true

func shoot(dir:Vector2,power:float)->bool:
 if moving or sunk[0] or not dir.is_finite() or not is_finite(power) or power<=0. or power>1.:return false
 var axis=dir.normalized()
 if not axis.is_normalized():return false
 _clear_shot()
 vel[0]=axis*(SPEED*power)
 moving=true
 return true

# First time that a moving point enters a circle. Use relative velocity
# for two moving balls, or a unit vector to get the aiming distance.
static func _hit(delta:Vector2,v:Vector2,radius:float,limit:float)->float:
 var along=delta.dot(v)
 if along>=0.:return INF
 var gap=delta.length_squared()-radius*radius
 if gap<=0.:return 0.
 if gap+2.*along*limit>0.:return INF
 var disc=along*along-v.length_squared()*gap
 if disc<=0.:return INF
 return gap/(sqrt(disc)-along)

static func _edge(x:float,v:float,size:float)->float:
 if v>0.:return maxf(0.,(size-R-x)/v)
 if v<0.:return maxf(0.,(R-x)/v)
 return INF

func trace(dir:Vector2,source=0)->Dictionary:
 var axis=dir.normalized()
 var cue=pos[source]
 if sunk[source] or not axis.is_normalized():return {"point":cue,"ball":-1}
 var d=minf(_edge(cue.x,axis.x,SIZE.x),_edge(cue.y,axis.y,SIZE.y))
 var ball=-1
 for pocket in POCKETS:d=minf(d,_hit(cue-pocket,axis,POCKET_R,d))
 for i in range(1,16):
  if sunk[i] or source==i:continue
  var t=_hit(cue-pos[i],axis,2.*R,d)
  if t<d:
   d=t
   ball=i
 return {"point":cue+axis*d,"ball":ball}

func _collide(i:int,j:int):
 var delta=pos[j]-pos[i]
 var normal=delta.normalized()
 var impulse=(vel[i]-vel[j]).dot(normal)*(.5+.5*ELASTICITY)
 if impulse<=0.:return
 if i==0 and first<0:first=j
 vel[i]-=normal*impulse
 vel[j]+=normal*impulse

# Process contacts in time order within a fixed step. A ball can travel
# through a pocket or hit several packed balls inside one display frame.
func _step():
 var remaining=STEP
 for iteration in 96:
  var time=remaining
  var striker=-1
  var other=-1
  for i in 16:
   if sunk[i]:continue
   var p=pos[i]
   var v=vel[i]
   if v!=Vector2.ZERO:
    var tx=_edge(p.x,v.x,SIZE.x)
    var ty=_edge(p.y,v.y,SIZE.y)
    if minf(tx,ty)<time:
     time=minf(tx,ty)
     striker=i
     other=-1 if tx<=ty else -2
    for pocket in POCKETS:
     var t=_hit(p-pocket,v,POCKET_R,time)
     if t<time:
      time=t
      striker=i
      other=-3
   for j in range(i+1,16):
    if sunk[j] or v==vel[j]:continue
    var t=_hit(p-pos[j],v-vel[j],2.*R,time)
    if t<time:
     time=t
     striker=i
     other=j
  for i in 16:pos[i]+=vel[i]*time
  if striker<0:break
  remaining-=time
  if other>=0:_collide(striker,other)
  elif other==-3:
   sunk[striker]=true
   vel[striker]=Vector2.ZERO
   potted.append(striker)
  else:
   if first>=0:rail=true
   var v=vel[striker]
   if other==-1:
    rails.append([striker,Vector2.LEFT if v.x<0. else Vector2.RIGHT])
    v.x*=-CUSHION
   else:
    rails.append([striker,Vector2.UP if v.y<0. else Vector2.DOWN])
    v.y*=-CUSHION
   vel[striker]=v
 moving=false
 for i in 16:
  if vel[i]==Vector2.ZERO:continue
  vel[i]=vel[i].move_toward(Vector2.ZERO,DRAG*STEP)
  if vel[i]!=Vector2.ZERO:moving=true

func tick(dt:float):
 if not moving or dt<=0. or not is_finite(dt):return
 accumulator+=dt
 while moving and accumulator+1e-9>=STEP:
  accumulator-=STEP
  _step()

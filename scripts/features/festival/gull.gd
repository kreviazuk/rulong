extends RefCounted
var live=preload("res://scripts/features/festival/gull_bay.gd").new()

func mount(_h,g):
 live.mount(g)

func release():
 live.release()

const Art=preload("res://scripts/features/festival/hide_art.gd")
const NEST=Vector2(119,151)
const WIDTH=2030.
const FOOD=["Fries","Cake","Fish"]
const TYPES=["Fry Stand","Maple Café","Fishing Pier"]
const OWNERS=[3,1,2]
const VALUES=[100,160,220]
const COLORS=["fdd55d","ff9fa3","a5f2ec"]
const WIN=6
const FLOOR_Y=379
const GOAL_Y=305
var bird=Vector2(140,95)
var velocity=Vector2.ZERO
var facing=1
var offset=0.
var goal=bird
var held=false
var pointer=Vector2.ZERO
var left=75.
var delivered=0
var strikes=0
var score=0
var cargo=-1
var chase=0.
var safe=0.
var helpers=0
var refreshed=[0.,0.,0.]
var message=""
var until=0.
var wind=0.
var trail=[]
var running=false

static func valid(d)->bool:
 if not d is Dictionary:return false
 if d.is_empty():return true
 var n=d.get("menu")
 return d.size()==1 and (n is int or n is float) and n>=0 and n<=7 and n==floor(n)

func start(_h):
 wind=randf_range(0.,TAU)

func _tell(msg,dt=1.7):
 message=msg
 until=dt

func _table(i):
 return Vector2(560+625*i,GOAL_Y)

func _kite(t,i):
 return Vector2(353+554*i+sin(wind+t*2.4+i)*49,191+sin(t*1.95-i+wind)*64)

func _aim(p):
 return Vector2(clampf(p.x+offset,45.,WIDTH-45),clampf(p.y,82.,334.))

func input(_h,kind,p):
 if kind=="down":held=true
 if kind=="up" or kind=="cancel":
  held=false
  return
 if not held:return
 if not running:
  running=true
  _tell("Grab food, then fly left to the nest!",2.8)
 pointer=p
 goal=_aim(p)

func _drop(h,chaser):
 if helpers>0:
  helpers-=1
  safe=1.6
  _tell("Your friend blocked it!")
  return
 strikes+=1
 if cargo>=0:refreshed[cargo]=2.5
 cargo=-1
 safe=2.
 _tell("Hit by a broom! Take off faster." if chaser else "Watch out for kites!")
 if strikes==3:_end(h)

func _end(h):
 var win=delivered==WIN
 var suffix="Time to eat!" if win else ("Tired wings!" if strikes==3 else "Sunset!")
 h.finish(score+ceili(maxf(0.,left))*5 if win else score,"%s Brought home %d snacks"%[suffix,delivered])

func _deliver(h):
 delivered+=1
 score+=VALUES[cargo]
 var bit=1<<cargo
 if not (int(h.data.get("menu",0))&bit):
  h.data.menu=int(h.data.get("menu",0))|bit
  h.save()
 refreshed[cargo]=6.
 _tell("%s delivered! +%d pts"%[FOOD[cargo],VALUES[cargo]])
 if delivered%2==0:
  helpers=1
  _tell("A friend! They'll shield you once.",2.2)
 cargo=-1
 if delivered==WIN:_end(h)

func tick(h,dt):
 if not running:return
 left-=dt
 until-=dt
 safe-=dt
 if left<=0.:
  _end(h)
  return
 for i in 3:refreshed[i]=maxf(0.,refreshed[i]-dt)
 if held:goal=_aim(pointer)
 # Accelerate into a dive, then flare to land instead of orbiting the target.
 var delta=goal-bird
 var max_speed=302. if cargo<0 else 264.
 var wanted=delta.limit_length(max_speed/6.)*6.
 velocity=velocity.move_toward(wanted,dt*1550.)
 bird+=velocity*dt
 bird=bird.clamp(Vector2(43,76),Vector2(WIDTH-43,343))
 if absf(velocity.x)>6:facing=int(signf(velocity.x))
 offset=clampf(bird.x-495.,0.,WIDTH-1000)
 if trail.is_empty() or bird.distance_to(trail.back())>11:
  trail.append(bird)
  if trail.size()>12:trail.pop_front()
 if safe<=0.:
  for i in 3:
   if bird.distance_to(_kite(h.time,i))<40:
    _drop(h,false)
    return
 if cargo==-1:
  for i in 3:
   if refreshed[i]<=0 and bird.distance_to(_table(i))<47:
    cargo=i
    chase=0.
    _tell("Quick! Take the %s to the nest on the left"%FOOD[i])
    break
  return
 chase+=dt
 if chase>.81 and safe<=0 and bird.distance_to(_broom())<59:
  _drop(h,true)
  return
 if bird.distance_to(NEST)<58:_deliver(h)

func _owner(i):
 if cargo!=i:return _table(i).x+76
 return _table(i).x+76-minf(maxf(chase-.55,0.)*175.,_table(i).x+32.)

func _broom():
 return Vector2(_owner(cargo)-37,FLOOR_Y-93-maxf(0.,sin(chase*7.3))*37)

func _bird(h,x,y,s,dir,phase,with_food=-1):
 var wing=sin(phase)
 var feather=Vector2(x-20*s*dir,y-(22+21*wing)*s)
 var tail=Vector2(x-dir*s*38,y-s*6)
 h.line(x,y,tail.x,tail.y,"425771",8*s)
 h.oval(x,y,25*s,14*s,"fff8dc")
 h.oval(x-6*s*dir,y+4*s,17*s,8*s,"e0e5e3")
 h.line(x-5*s*dir,y-s,feather.x,feather.y,"b1d1d7",15*s)
 h.line(feather.x,feather.y,feather.x-dir*s*9,feather.y-6*s,"3b4762",7*s)
 h.dot(x+17*s*dir,y-9*s,14*s,"fff8dc")
 h.dot(x+20*s*dir,y-11*s,3.5*s,"263442")
 h.dot(x+21*s*dir,y-12*s,1*s,"ffffff")
 h.dot(x+15*s*dir,y-6*s,2.5*s,"ffb487")
 h.oval(x+32*s*dir,y-5*s,8*s,4*s,"f59324")
 if with_food!=-1:_food(h,x+32*s*dir,y+12*s,.54,with_food)

func _food(h,x,y,s,i):
 match i:
  0:
   for j in 5:
    h.line(x+(j-2)*s*4,y,x+(j-2)*s*6,y-(17+sin(j*7)*5)*s,"ffcb33",5*s)
   h.box(x-13*s,y-4*s,26*s,21*s,"da3f37",4*s)
   h.dot(x,y+7*s,5*s,"fff5ce")
  1:
   h.box(x-18*s,y-6*s,36*s,22*s,"e9885d",4*s)
   h.box(x-18*s,y+3*s,36*s,4*s,"fbdec1")
   for j in 4:h.dot(x-13*s+j*9*s,y-7*s,6*s,"fff5e4")
   h.dot(x,y-15*s,7*s,"ee4240")
   h.dot(x-3*s,y-17*s,1.5*s,"ffffff")
  2:
   h.poly([Vector2(x+12*s,y),Vector2(x+28*s,y-11*s),Vector2(x+28*s,y+11*s)],"2d727d")
   h.oval(x,y,21*s,13*s,"33879d")
   h.oval(x,y+5*s,19*s,7*s,"aeefe1")
   h.dot(x-11*s,y-3*s,3*s,"172e46")
   h.oval(x+4*s,y,6*s,4*s,"62d8cb")

func _nest(h):
 var x=NEST.x-offset
 var y=NEST.y
 if x< -130:return
 h.box(x-73,y+51,146,193,"faf0cb")
 h.box(x-82,y+29,164,27,"b36b45",7)
 h.box(x-50,y+78,100,62,"37627a",9)
 for j in 3:h.box(x-42+j*30,y+85,22,46,"6bbdc6",5)
 for j in 6:
  h.line(x-69+j*10,y+11,x-39+j*21,y+36,"74412c",7)
 h.oval(x,y+16,60,20,"a46136")
 h.oval(x,y+8,58,16,"f1ad4e")
 h.oval(x,y+7,48,9,"8d512d")
 for i in 3:
  if int(h.data.get("menu",0))&(1<<i):_food(h,x-30+i*30,y,.7,i)
 h.box(x-60,y+152,120,38,"874b36",9)
 h.text("Nest  %d/%d"%[delivered,WIN],x,y+171,18,"fff7d6")
 if cargo>=0:
  for i in 3:h.oval(x,y+20,65+i*7+sin(h.time*5)*3,28+i*2,"ffdc5430")

func _station(h,i):
 var x=_table(i).x-offset
 if x>1350 or x< -300:return
 if i<2:Art.cafe(h,x+71,345,244,TYPES[i],"db6256" if i==0 else "4f9b7d")
 else:
  h.line(x+55,364,x+180,243,"885336",6)
  h.line(x+180,243,x+196,369,"eae8c3",1)
  h.box(x-225,245,142,43,"a45d38",5)
  h.text(TYPES[i],x-154,265,20,"fff7d6")
  h.line(x-155,288,x-155,355,"805131",9)
 h.box(x-10,327,20,56,"774634")
 h.oval(x,382,36,8,"81432d")
 h.oval(x,334,63,15,"b15336")
 h.oval(x,327,63,14,"fff0cc")
 if cargo!=i and refreshed[i]<=0.:
  var bounce=sin(h.time*3+i)*4
  h.dot(x,299,33,"fff6c890")
  _food(h,x,GOAL_Y+bounce,1.13,i)
  h.box(x-47,229,94,33,"193f50df",12)
  h.text("%s %d"%[FOOD[i],VALUES[i]],x,245,16,COLORS[i])
 if i!=cargo:Art.doll(h,x+76,FLOOR_Y,OWNERS[i],1.19)

func _pursuit(h):
 var x=_owner(cargo)-offset
 var broom=_broom()-Vector2(offset,0)
 Art.doll(h,x,FLOOR_Y,OWNERS[cargo],1.27,sin(18*chase),1.)
 h.line(x-12,FLOOR_Y-46,broom.x,broom.y,"814835",6)
 h.oval(broom.x,broom.y,16,23,"d97e34")
 h.line(broom.x-13,broom.y+8,broom.x+14,broom.y+2,"b8382a",6)
 h.dot(x+30,285,15,"d0413a")
 h.text("!",x+30,285,22,"fff7d5")

func _kites(h):
 for i in 3:
  var p=_kite(h.time,i)-Vector2(offset,0)
  if p.x< -65 or p.x>1065:continue
  var last=p+Vector2(0,34)
  for j in 6:
   var next=last+Vector2(sin(h.time*6-i-j)*6,7)
   h.line(last.x,last.y,next.x,next.y,"be3a43",3)
   last=next
  var top=p+Vector2(0,-30)
  var bottom=p+Vector2(0,34)
  var l=p+Vector2(-24,-7)
  var r=p+Vector2(24,-7)
  h.poly([top,r,bottom,l],"d73a4c")
  h.poly([top,r,p],"ffce62")
  h.poly([l,p,bottom],"ffce62")
  h.line(l.x,l.y,r.x,r.y,"813b49",2)
  h.line(top.x,top.y,bottom.x,bottom.y,"813b49",2)

func draw(h):
 if live.host:
  live.render(h,self)
  for i in 3:
   var x=_table(i).x-offset
   if x<74 or x>926 or Vector2(x+offset,198).distance_to(bird)<91.:continue
   h.box(x-68,182,136,31,"173a49e9",12)
   var label=FOOD[i]+"  "+str(VALUES[i])
   if refreshed[i]>0:label="Back in %d s"%ceili(refreshed[i])
   h.text(label,x,197,16,COLORS[i],126)
 else:
  Art.bay(h,offset)
  Art.tower(h,987-offset*.38,201)
  Art.deck(h,0,1000,342)
  _nest(h)
  for i in 3:_station(h,i)
  if cargo>=0:_pursuit(h)
  _kites(h)
  if helpers:
   _bird(h,bird.x-offset-facing*73,bird.y+10,.58,facing,h.time*17)
 if held:
  var p=_aim(pointer)
  h.dot(p.x-offset,p.y,10,"ffffffb0")
  h.dot(p.x-offset,p.y,6,"447280")
 for i in trail.size():
  var p=trail[i]
  h.dot(p.x-offset,p.y+6,i*.28,"fffdf78c")
 if not live.host and (safe<=0 or int(h.time*8)%2==0):
  _bird(h,bird.x-offset,bird.y+sin(h.time*5)*2,1.06,facing,h.time*12,cargo)
 h.box(12,8,976,47,"133749ea",18)
 h.text("%d s    %d pts"%[ceili(left),score],109,31,20,"ffdc74")
 var tip="Tap food to fly out. Carry it back to the nest on the left."
 if running:tip="Dodge kites. Cake and fish are farther right." if cargo<0 else "Fly left to the nest!"
 h.text(message if until>0 else tip,498,31,19,"fff9dc",535)
 h.text("Delivered %d/%d   Lives × %d"%[delivered,WIN,3-strikes],868,31,18,"ffc889",218)
 h.box(13,393,974,48,"173a49eb",16)
 h.text("Hold and drag to fly",120,416,18,"fff7dd")
 h.line(244,416,779,416,"59949b",5)
 for i in 3:
  var x=244+_table(i).x/WIDTH*535
  h.dot(x,416,10,"4f666d" if refreshed[i]>0. or cargo==i else COLORS[i])
 h.box(244+offset/WIDTH*535,401,1000./WIDTH*535,29,"fdf6cf25",10)
 h.box(244+NEST.x/WIDTH*535-9,408,18,16,"dd9851",4)
 h.dot(244+bird.x/WIDTH*535,416,7,"ffffff")
 h.text("In the nest",836,416,16,"ffc77c")
 for i in 3:
  var x=891+32*i
  if int(h.data.get("menu",0))&(1<<i):_food(h,x,416,.63,i)
  else:h.dot(x,416,7,"629699")

extends RefCounted

const RULES=[
 ["Petal Relay","Drag your basket to catch falling petals","Gold scores more. Avoid pine cones."],
 ["Twin Lanterns","Flip lanterns to match six pairs","Study for two seconds, then match from memory"],
 ["Pumpkin Rush","Tap golden pumpkins. Leave green ones.","Ripe for a moment. Be quick!"],
 ["Snowman Stack","Tap to drop a snowball at the center","Stack three to score. Off-center balls break."]]
const PAPER="fff8e4"
const INK="143644"
const GOLD="ffcf52"
const TINT=["ee95af","ee7352","fda72b","7cdeef"]
const SYMBOLS=["Moon","Boat","Wind","Rose","Star","Snow"]
const PAIRS=["fc8167","ffd47c","87ded4","e89fbd","f9bbac","b3c7ee"]
var season=0
var day=0
var score=0
var seconds=0.
var duration=20.
var elapsed=0.
var finished=false
var rng=RandomNumberGenerator.new()
# Spring, horizontal basket in a shower of petals.
var basket=500.
var objects=[]
var held=false
var spawn=0.
# Summer, memory cards.
var deck=[]
var found=[]
var first=-1
var second=-1
var flip=0.
# Autumn, ripening cycles in the patch.
var crops=[]
# Winter, moving snowballs.
var snow=[]
var drop=0.
var x=0.
var target=500.
var toast=""
var left=0.

func begin(season_id,today,limit):
 day=today
 season=season_id
 seconds=limit
 duration=float(limit)
 rng.randomize()
 match season:
  0:
   for j in 4:objects.append([145.+j*226,90.+j*56,136.+j*7,j%3])
  1:
   var spare=[0,0,1,1,2,2,3,3,4,4,5,5]
   while not spare.is_empty():deck.append(spare.pop_at(rng.randi_range(0,spare.size()-1)))
  2:
   for j in 8:crops.append(float(j)*.32)
  3:x=218.

func _note(text):
 toast=text
 left=1.

func tick(dt):
 if finished:return
 elapsed+=dt
 seconds=maxf(0.,seconds-dt)
 left=maxf(0.,left-dt)
 match season:
  0:
   spawn-=dt
   if spawn<=0.:
    objects.append([rng.randf_range(62.,938.),28.,rng.randf_range(138.,223.),rng.randi_range(0,4)])
    spawn=.45
   for j in range(objects.size()-1,-1,-1):
    var item=objects[j]
    item[1]+=item[2]*dt
    if item[1]>=337 and absf(item[0]-basket)<83:
     var add=13 if item[3]==0 else (-7 if item[3]==2 else 8)
     score=clampi(score+add,0,100)
     _note("+%d"%add if add>0 else "Pine cone -7")
     objects.remove_at(j)
    elif item[1]>364:objects.remove_at(j)
  1:
   if flip>0:
    flip=maxf(0.,flip-dt)
    if flip<=0:
     first=-1
     second=-1
  2:
   for i in crops.size():
    crops[i]+=dt
    if crops[i]>=2.95:crops[i]=-rng.randf_range(.1,1.4)
  3:
   if drop>0:
    drop=maxf(0.,drop-dt)
    if drop<=0 and snow.size()==3:finished=true
   else:x=500.+281*sin(elapsed*(1.35+snow.size()*.31)-PI*.5)
 if seconds<=0. or score>=100:finished=true

static func card(i):
 return Rect2(84+(i%4)*213,66+(i/4)*108,192,97)

static func crop(i):return Vector2(150+(i%4)*232,153+(i/4)*151)

func input(kind,p):
 if finished:return
 if kind in ["cancel","up"]:
  held=false
  return
 if season==0:
  if kind=="down":held=true
  if held:basket=clampf(p.x,90.,910.)
  return
 if kind!="down":return
 match season:
  1:
   if elapsed<2. or flip>0:return
   for i in 12:
    if not card(i).has_point(p) or i in found or i==first:continue
    if first<0:first=i
    elif deck[first]==deck[i]:
     found.append(first)
     found.append(i)
     first=-1
     score=roundi(found.size()*100./12.)
     _note("Match!")
    else:
     second=i
     flip=.52
    break
  2:
   for i in 8:
    if crop(i).distance_to(p)>73. or crops[i]<0:continue
    if crops[i]>=1.8:
     score=mini(100,score+10)
     _note("Picked +10")
    else:
     _note("Unripe! -3")
     score=maxi(0,score-3)
    crops[i]=-rng.randf_range(.3,1.7)
    break
  3:
   if drop>0. or snow.size()>=3:return
   if absf(x-target)>66:
    _note("Snowball broke. Try again.")
    return
   var reward=34-floori(absf(x-target)*.31)
   score=mini(100,score+reward)
   snow.append(x)
   target=x
   drop=.47
   _note("Landed   +%d"%reward)
 if score>=100 and season!=3:finished=true

func _petal(h,item):
 var k=item[3]
 var px=item[0]
 var py=item[1]
 if k==2:
  h.oval(px,py,14,19,"985539")
  for i in 3:h.line(px-8,py-10+i*8,px+8,py-6+i*8,"dd9857",3)
  h.oval(px,py-13,17,7,"5b442f")
  return
 for i in 5:
  var v=Vector2.from_angle(i*TAU/5.+elapsed)*12.
  h.dot(px+v.x,py+v.y,10,GOLD if k==0 else "ff97b0")
 h.dot(px,py,9,"bb6b2a" if k==0 else "fff0a1")
 h.dot(px-2,py-2,3,PAPER)

func _spring(h):
 for j in 5:
  h.oval(43+j*261,330,173,90+cos(j*2.)*23,"74ad82")
  h.oval(154+j*252,390,181,93,"9ed68c")
 for j in 2:
  var xx=21+j*939
  h.box(xx-16,118,32,220,"9b5d53",13)
  for k in 6:
   var v=Vector2.from_angle(k*TAU/6.)*60
   h.dot(xx+v.x,96+v.y,70,"f7bfc1" if k%2 else "ffc8d0")
 for item in objects:_petal(h,item)
 h.oval(basket,357,89,36,"865239")
 h.box(basket-84,340,168,47,"b87339",19)
 for j in 5:h.line(basket-79,343+j*9,basket+79,343+j*9,"edb769",4)
 h.oval(basket,340,88,15,"f3cc8d")
 h.oval(basket,340,79,10,"825137")

func _summer(h):
 for j in 43:h.dot(22+posmod(j*173,974),58+posmod(j*87,310),1+j%3,"ffffffa3")
 for i in 12:
  var rect=card(i)
  var p=rect.get_center()
  var z=deck[i]
  h.box(rect.position.x,rect.position.y,192,97,"162c49" if i not in found else "267467",18)
  h.line(p.x,p.y-44,p.x,p.y+42,GOLD,3)
  var faceup=elapsed<2. or i in found or i in [first,second]
  h.oval(p.x,p.y,44,37,PAIRS[z] if faceup else "e76142")
  h.oval(p.x,p.y,29,37,"ffcf836b")
  for sign_ in [-1,1]:h.box(p.x-20,p.y+sign_*34-4,40,8,"884643",3)
  h.text(SYMBOLS[z] if faceup else "?",p.x,p.y,28,INK if faceup else PAPER)
  if i in found:h.text("✓",p.x+66,p.y,21,GOLD)

func _autumn(h):
 for j in 2:
  h.box(22,88+j*151,956,139,"bf7645",42)
  h.box(30,97+j*151,940,120,"925436",43)
 for j in 8:
  var p=crop(j)
  var age=crops[j]
  h.oval(p.x,p.y+31,77,19,"5636308c")
  for i in [-1,1]:h.oval(p.x+51*i,p.y+19,36,16,"658347")
  if age<0:continue
  var grow=clampf(.54+age*.31,.55,1.)
  h.line(p.x,p.y,p.x+9*grow,p.y-56*grow,"396c49",11*grow)
  var ripe=age>=1.8
  for i in [-1,1,0]:
   var color="eb862e" if ripe else "548b48"
   if i==0:color="ffbf37" if ripe else "75aa4d"
   h.oval(p.x+i*32*grow,p.y,29*grow,(42-5*abs(i))*grow,color)
  if ripe:h.text("★",p.x,p.y,26,PAPER)

func _winter(h):
 for j in 70:h.dot(posmod(j*127,999),fposmod(elapsed*42.+j*17,410.),2+j%3,"fffdf8")
 h.oval(500,410,795,57,"eaf3f6")
 h.line(target,62,target,386,"577eae",4)
 var ys=[312.,206.,125.]
 var sizes=[64.,48.,38.]
 for j in 3:
  var r=sizes[j]
  if j>snow.size() or (j==snow.size() and drop>0):continue
  var px=snow[j] if j<snow.size() else x
  var y=ys[j]
  if j==snow.size()-1 and drop>0:y=lerpf(y,y-26.,drop/.47)
  h.dot(px,y,r+3,"92bfd9")
  h.dot(px,y,r,"fffdf3")
  h.dot(px-11,y-9,r*.59,"ffffff")
  if j<2:
   for k in [-1,1]:h.dot(px,y+k*15,6,"415474")
  else:
   for k in [-1,1]:h.dot(px+k*13,y-5,5,INK)
   h.poly([Vector2(px-2,y),Vector2(px+21,y+8),Vector2(px-2,y+11)],"f57b3f")
   h.box(px-38,y+26,76,13,"d84d44",6)
   h.box(px+13,y+33,17,34,"c03a4a",6)

func draw(h,arena=null):
 if arena and arena.host:arena.render(h,self)
 else:
  h.box(0,0,1000,450,["c3efee","375982","f7c280","a5c7e5"][season])
  match season:
   0:_spring(h)
   1:_summer(h)
   2:_autumn(h)
   3:_winter(h)
 h.box(0,0,1000,56,INK)
 h.text(RULES[season][0],124,27,22,PAPER)
 h.box(260,19,420,17,"366672",8)
 h.box(260,19,420*minf(seconds/duration,1.),17,TINT[season],8)
 h.text("%d sec left"%ceili(seconds),757,27,18,PAPER)
 h.text("%d pts"%score,898,27,22,GOLD)
 h.box(0,400,1000,50,INK)
 var hint="Remember the lanterns!" if season==1 and elapsed<2. else RULES[season][1]
 h.text(toast if left>0 else hint,500,425,19,GOLD if left>0 else PAPER)

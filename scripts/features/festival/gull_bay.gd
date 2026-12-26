extends "res://scripts/features/lights/live_stage.gd"
const People=preload("res://scripts/features/festival/hide_street.gd")
const Mini=preload("res://scripts/features/lights/models/mini.gd")
const Marina=preload("res://scripts/features/lights/models/marina.gd")
const MILK="fffbec"
const TEAL="234256"
const BEAK="ffa538"
var crew=[]
var motion=People.Motion.new()

# Orthographic side view: the depth of the pier, food and kites
# can vary without moving the game's hand or collision targets.
func at(v,z=0.):
 return Vector3((v.x-500.)*.02,(225.-v.y)*.02+z*.12,z)

func gull(p,id):
 var root=Node3D.new()
 room.add_child(root)
 nodes[id]=root
 p.oval(0,0,0,.506,.266,.239,MILK)
 p.oval(.308,.143,0,.236,.226,.216,MILK)
 p.oval(.599,.123,0,.164,.062,.074,BEAK)
 p.oval(.585,.069,0,.124,.038,.061,"e88334")
 p.oval(-.424,.012,0,.281,.09,.147,"9db4cf",-16)
 p.oval(-.649,.067,0,.122,.061,.154,TEAL,-16)
 for side in [-1,1]:
  p.oval(.382,.197,side*.202,.049,.058,.027,TEAL)
  p.oval(.391,.223,side*.218,.016,.017,.013,MILK)
  p.oval(.246,.112,side*.217,.061,.029,.017,"ffb594")
  p.oval(-.188,-.238,side*.086,.104,.043,.038,BEAK)
 put(id+"body",p,Vector3.ZERO,root)
 for side in [-1,1]:
  p.oval(-.035,.042,.342*side,.266,.066,.395,"e6eef5",0,0,-side*8)
  p.oval(-.178,.079,.686*side,.156,.052,.33,"a6b8d6",0,-side*31.,0)
  p.oval(-.291,.088,.861*side,.099,.041,.155,TEAL,0,-side*31.,0)
  put(id+str(side),p,Vector3(0,.05,.07*side),root)

func build(g):
 var p=painter()
 p.b(10,-3.76,-8,74,.135,18,"41b4bd")
 for i in 24:
  var x=i*2.-13
  p.oval(x,-3.011,-11,2.377,1.729+sin(i*3.27),1.72,"6eac9b" if i%2 else "559597")
  p.oval(x,2.08+sin(i)*.616,-12,1.452,.275,.802,"f9fffc")
  if i%4==1:p.oval(x-.44,2.3+sin(i)*.61,-12,.51,.351,.53,"f9fffc")
 p.b(10,-3.443,0,53,.466,5.6,"9a5737")
 for j in 76:
  var x=j*.681-15.
  p.b(x,-3.177,0,.674,.201,5.61,"f6c88b" if j%2 else "e7b076")
  if j%3==1:
   p.tube(x,-2.48,-2.311,.147,1.231,"955b45")
   p.tube(x,-1.864,-2.311,.149,.133,"ffd689")
 p.b(10,-2.109,-2.31,52,.076,.071,"ffecab")
 var nest=at(g.NEST)
 p.tube(nest.x,-.78,0,.197,4.708,"af7349")
 p.tube(nest.x,1.38,0,.856,.11,"ad6739")
 for i in 16:
  p.oval(nest.x+cos(i*TAU/16)*.564,1.535,sin(i*TAU/16)*.534,.351,.112,.094,"d78c37" if i%2 else "ebb353",0,90.-i*22.5)
 for side in [-1.,1.]:
  p.oval(nest.x+side*.198,1.693,0,.179,.215,.15,"ffedbc")
  p.oval(nest.x+side*.198,1.71,.171,.083,.056,.058,BEAK)
  for dx in [-.065,.065]:p.oval(nest.x+side*.198+dx,1.786,.11,.026,.031,.03,TEAL)
 put("boardwalk",p)
 Marina.boat(p)
 put("boat",p,Vector3(4.62,-3.385,-6.84))
 Mini.store(p)
 put("cafe",p,at(g._table(1),-2.)+Vector3(.25,-1.4,0)).scale=Vector3.ONE*1.48
 Mini.palm(p)
 put("palm",p,Vector3(-1.896,-3.,-1.324)).scale=Vector3.ONE*1.68
 copy("palm2","palm",Vector3(22.05,-3.,-1.324)).scale=Vector3.ONE*1.63
 crew=[]
 for i in 3:
  var tone=g.COLORS[i]
  p.b(0,-.98,0,2.291,1.05,.998,"257878")
  p.b(0,-.595,0,2.55,.162,1.134,"fff4da")
  for j in 6:p.b(-.95+j*.38,-1.125,.499,.371,.734,.063,tone if j%2 else "ffeed6")
  for side in [-1.,1.]:p.tube(side*.973,.229,-.436,.054,2.359,"d27a46")
  for j in 8:
   var x=-1.151+j*.329
   p.b(x,1.417,-.061,.325,.101,1.57,tone if j%2 else MILK,0,0,12)
   p.oval(x,1.213,.667,.169,.123,.072,tone if j%2 else MILK)
  put("stall"+str(i),p,at(g._table(i),-.33))
  if i==0:
   p.b(0,-.093,0,.466,.45,.28,"de4d3f")
   for j in 6:p.b(-.183+.075*j,.205,0,.068,.283+.079*sin(j),.093,"ffbf36",j*5-13)
   p.oval(0,-.051,.154,.111,.104,.034,"ffe072")
  elif i==1:
   p.tube(0,-.128,0,.331,.291,"d57b46")
   p.tube(0,.051,0,.337,.092,"fff1d9")
   for j in 6:p.oval(.21*cos(j),.153,.21*sin(j),.069,.079,.069,"ec544d")
  else:Marina.fish(p,"61c6d6","ffe185")
  put("food"+str(i),p)
  crew.append(People.cast_actor(motion,room,g.OWNERS[i]))
  p.b(0,0,0,.611,.611,.062,["f67557","ffce48","b276d6"][i],45)
  p.b(0,0,.046,.765,.032,.045,MILK)
  p.b(0,0,.046,.034,.803,.041,MILK)
  for j in 4:p.b(.064*sin(j*3),-.452-j*.13,.023,.126,.121,.051,MILK if j%2 else "db604a",45)
  put("kite"+str(i),p)
 p.b(.265,-.319,0,.049,.876,.067,"894b2e",39)
 for j in 5:p.b(-.229+j*.061,.027,0,.053,.385,.109,"efc369",42)
 put("broom",p)
 for j in 8:
  var t=TAU*j/8.
  p.oval(.974*cos(t),.658*sin(t),0,.044,.047,.041,"fff196" if j%2 else MILK)
 put("shield",p)
 gull(p,"hero")
 gull(p,"friend")
 finish(p)

func fly(key,point,facing,phase,size):
 var bird=nodes[key]
 bird.position=at(point,1.57)
 bird.rotation.y=0. if facing>0 else PI
 bird.scale=Vector3.ONE*size
 for side in [-1,1]:nodes[key+str(side)].rotation.x=sin(phase)*side*1.05

func render(h,g):
 if begin("pier",Rect2(0,0,1000,450),"91d6ef"):build(g)
 var center=Vector3(g.offset*.02,0,0)
 ortho(9.,center+Vector3(0.,2.4,20.),center)
 motion.clock=h.time
 for i in 3:
  var actor=crew[i]
  var running=g.cargo==i and g.chase>.55
  actor.body.position=at(Vector2(g._owner(i),g.FLOOR_Y),.754)
  actor.body.rotation.y=1.42 if running else PI+.152*sin(h.time+i)
  actor.phase=fmod(h.time*2.01,1.)
  actor.body.scale=Vector3.ONE*1.343
  motion._pose(actor,1. if running else 0.,true,true,.077*sin(h.time+i),.077,running)
  var kite=nodes["kite"+str(i)]
  kite.position=at(g._kite(h.time,i),1.07)
  kite.rotation.z=.216*sin(h.time*1.49+i)
  var food=nodes["food"+str(i)]
  food.visible=g.refreshed[i]<=0. or g.cargo==i
  var scale_value=.573 if i==2 else 1.
  if g.cargo==i:
   food.position=at(g.bird+Vector2(g.facing*23,17),1.68)
   scale_value*=.58
  else:food.position=at(g._table(i)+Vector2(0,4+3*sin(h.time*3.+i)),.31)
  food.scale=Vector3.ONE*scale_value
 nodes.broom.visible=g.cargo>=0 and g.chase>.55
 if nodes.broom.visible:nodes.broom.position=at(g._broom(),1.377)
 nodes.shield.visible=g.safe>0
 nodes.shield.position=at(g.bird,1.95)
 nodes.shield.scale=Vector3.ONE*(1.+.088*sin(h.time*13))
 fly("hero",g.bird,g.facing,h.time*12.,1.21)
 nodes.friend.visible=g.helpers>0
 if g.helpers:fly("friend",g.bird+Vector2(-g.facing*73,10),g.facing,h.time*17.,.69)
 paint(h)

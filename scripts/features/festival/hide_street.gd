extends "res://scripts/features/lights/live_stage.gd"
const Motion=preload("res://scripts/features/coast_motion.gd")
const Mini=preload("res://scripts/features/lights/models/mini.gd")
const Town=preload("res://scripts/features/lights/models/town.gd")
const Marina=preload("res://scripts/features/lights/models/marina.gd")
const LEAF="519456"
const OAK="b36d41"
const CREAM="fff1d0"
var people=[]
var motion=Motion.new()

static func cast_actor(driver,world,id):
 var key="alex" if not id else ("mia" if id==1 else "neighbor_"+str(id))
 var coat=ShaderMaterial.new()
 coat.shader=preload("res://assets/coast/actors.gdshader")
 coat.set_shader_parameter("role",7)
 coat.set_shader_parameter("grain",preload("res://assets/coast/grain.res"))
 coat.set_shader_parameter("variant",.23*id)
 coat.set_shader_parameter("hour",0)
 var actor=driver._spawn(world,load(Motion.ACTORS+"mini_"+key+".glb"),key,coat)
 actor.body.rotation.y=PI
 actor.phase=fmod(.39*id,1.)
 return actor

func prop(p,kind):
 p.oval(0,.01,0,1.39,.013,.455,"bb8a61")
 match kind:
  0:
   p.b(0,.385,0,2.59,.77,.717,"dd7854")
   p.b(0,.727,0,2.74,.136,.79,"f89364")
   for i in 10:
    var x=-1.125+i*.25
    var y=1.13+sin(i*31)*.14
    p.oval(x,.93,0,.3,.3,.28,LEAF)
    p.oval(x,y,.097,.211,.227,.224,["ffc84b","f67769","ffddce"][i%3])
    p.oval(x,y,.286,.093,.099,.074,"fff09a")
  1:
   p.b(0,.753,0,2.313,1.497,.79,"975537")
   for i in 6:p.b(-.935+i*.374,.75,.397,.344,1.473,.06,"e3a260")
   for y in [.127,1.381]:p.b(0,y,.434,2.39,.192,.128,OAK)
   for side in [-1,1]:
    p.b(0,.731,.461,2.31,.14,.082,"be7449",side*28)
    for y in [.128,1.382]:p.oval(side*1.021,y,.521,.043,.046,.024,"ffe1a6")
  2:
   for i in [-1,1]:
    p.b(i*1.07,.681,0,.153,1.35,.304,"34545a")
    p.b(i*1.11,.816,.293,.174,.134,.711,"297278")
   for i in 3:p.b(0,.83+i*.219,.105,2.756,.191,.158,"ec9855")
   p.b(0,.475,.251,2.687,.15,.771,OAK)
   p.b(0,.596,.26,2.615,.112,.681,"f2ba73")
  3:
   p.b(0,.69,0,.294,1.348,.308,"327683")
   p.b(0,1.101,0,1.841,1.119,.645,"ce4940")
   p.oval(0,1.618,0,.955,.281,.386,"eb5e49")
   p.b(0,1.409,.341,1.345,.105,.019,"432d33")
   p.b(0,.967,.349,.82,.438,.027,CREAM)
   for side in [-1,1]:p.b(side*.18,1.011,.384,.466,.026,.028,OAK,side*28)
  4:
   p.tube(0,.87,0,.065,1.692,OAK)
   for i in 10:
    var a=i*TAU/10
    p.oval(sin(a)*.69,1.59,cos(a)*.69,.495,.302,.817,CREAM if i%2 else "f6685d",0,rad_to_deg(a),17)
   p.oval(0,1.846,0,.798,.261,.759,"f66b5d")
   p.oval(0,2.104,0,.089,.109,.089,"ffca4c")
   p.b(0,.353,0,2.209,.674,.822,"479790")
   for i in 5:p.oval(-.8+i*.4,.78,.033,.258,.245,.252,"ffe56f" if i%2 else "ee7752")

func build(g):
 ortho(9.,Vector3(0,5,24),Vector3.ZERO)
 var p=painter()
 p.b(0,-3.009,0,30,.84,8,"ad744b")
 for i in 31:p.b(-10.65+i*.71,-2.537,0,.694,.105,8,"f6c38a" if i%2 else "edb579")
 p.b(0,-3.4,-11,62,.58,16,"46b6c0")
 for i in 9:
  p.oval(-12+i*3,-1.61,-13,4.,1.66+cos(i*24)*1.55,3.08,"61abb2")
  p.oval(-12+i*3,1.224+sin(i),-11.,1.632,.411,.901,"fffef1")
 for j in 6:
  var x=j*4-10.
  p.tube(x,-1.709,-2.4,.118,1.72,"598483")
  p.oval(x,-.876,-2.4,.187,.186,.174,"fafeeb")
 p.b(0,-1.17,-2.4,20.5,.13,.141,"e9f4d5")
 if g.area==4:
  for j in 7:p.tube(0,-2.+j*.737,-5.,1.26-j*.078,.749,"fff9ec" if j%2 else "ef6559")
  p.tube(0,3.06,-5.,1.1,.18,"2c6977")
  p.tube(0,3.61,-5.,.674,1.04,"ffe498")
  p.oval(0,4.159,-5.,.986,.525,.912,"d04843")
 put("pier",p)
 for i in 3:
  var x=(i-1)*7.
  match g.area:
   0:Mini.store(p)
   1:Mini.tree(p)
   2:Town.shop(p)
   3:Town.news(p)
   _:Mini.palm(p)
  var facade=put("house"+str(i),p,Vector3(x,-2.41,-4.19))
  facade.scale=Vector3.ONE*([1.51,2.1,1.701,1.787,1.19][g.area])
  if i==1 and g.area==4:facade.visible=false
 for j in 5:
  prop(p,(g.area+j)%5)
  put(j,p,Vector3(-8+j*4,-2.48,.18))
 people=[]
 if g.mode=="hide":people.append(cast_actor(motion,room,0))
 else:
  for i in 2:people.append(cast_actor(motion,room,g.guests[g.area*2+i]))
 finish(p)

func render(h,g):
 if begin([g.area,g.mode],Rect2(0,0,1000,450),"a6deeb"):build(g)
 motion.clock=h.time
 for i in people.size():
  var actor=people[i]
  var slot=g.area*2+i
  var j=g.hiding if g.mode=="hide" else int(g.spots[slot])
  var known=g.mode!="hide" and slot in g.found
  actor.body.visible=j>=0 and not g.disguised
  if not actor.body.visible:continue
  var cover=[1.23,1.51,1.37,1.73,1.92][(j+g.area)%5]
  var rise=.51+.47*sin(h.time*2.5+i*3)
  var offset=0. if known else cover-1.78+rise
  actor.body.scale=Vector3.ONE*1.22
  actor.body.position=Vector3(j*4-8+(.52 if known else 0.),-2.473+offset,1.01 if known else -.559)
  actor.body.rotation.y=PI+.244*sin(h.time*2.+i)
  motion._pose(actor,0.,true,true,.121*sin(h.time),.09)
 paint(h)
 for j in 5:
  var x=100+j*200
  if g.mode=="hide":
   if j in g.targets:
    h.poly([Vector2(x-14,65),Vector2(x+14,65),Vector2(x+88,345),Vector2(x-88,345)],"ec3d444f")
    h.oval(x,338,89,17,"fe565c91")
    h.dot(x,151,18,"cc3849")
    h.text("!",x,151,25,"fff9de")
   if j==g.hiding:
    h.box(x-54,342,108,31,"1f5960",13)
    h.text("Disguised" if g.disguised else "You",x,357,17,"fff5d7")
  else:
   for i in 2:
    var slot=g.area*2+i
    if g.spots[slot]==j and slot in g.found:
     h.box(x-54,345,108,29,"23575a",13)
     h.text(g.Art.PEOPLE[g.guests[slot]],x,360,17,"fff5d7")

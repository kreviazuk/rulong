extends "res://scripts/features/lights/live_stage.gd"
const Models=preload("res://scripts/features/lights/models/craft.gd")
const FIELD=Rect2(14,68,584,365)
const SKY="a2dfef"
const RED="dc6452"
const HONEY="ffbe49"
const WOOD="aa6746"
const TEAL="358478"
const IVORY="fff5dd"
const INK="36465b"
var clay=[]
var prize=-2

func show(h,f,a):
 var index=f.tab
 var n=int(h.data.prize) if h.data.prize>=0 else f.toy
 var key=index if index!=2 or n<0 else 4
 if begin(key,FIELD,["f4ceaa",SKY,"f6dec7",SKY,"f4c997"][key]):
  var p=painter()
  match key:
   0:
    clay=[]
    ortho(3.65,Vector3(0,3.25,12),Vector3(0,1.,0))
    p.b(0,-.22,0,11,.28,8,WOOD)
    p.b(0,1.55,-2.,10.,4.,.13,"f8d0a5")
    for side in [-1,1]:
     p.b(side*2.23,1.5,-1.84,1.38,2.33,.176,WOOD)
     p.b(side*2.23,1.5,-1.737,1.23,2.15,.076,SKY)
     p.b(side*2.23,1.5,-1.632,.062,2.23,.088,WOOD)
     p.b(side*2.23,1.55,-1.632,1.29,.058,.088,WOOD)
     p.tapered(side*2.26,.113,0,.28,.487,RED)
     for j in 5:p.oval(side*2.26+.15*cos(j),.48+sin(j)*.125,0,.094,.281,.097,TEAL,j*49)
    put("studio",p)
    p.tube(0,-.012,0,1.876,.185,TEAL)
    p.tube(0,.089,0,1.819,.065,IVORY)
    p.tube(0,.132,0,1.69,.027,"90cbb3")
    for j in 12:p.b(1.588*sin(j*PI/6),.153,1.588*cos(j*PI/6),.066,.015,.178,IVORY,0,j*30)
    put("wheel",p)
    p.tube(0,.2,0,.51,.082,WOOD)
    put("clay",p)
   1:train(p)
   2:
    ortho(3.82,Vector3(2.34,3.08,12),Vector3(0,1.72,0))
    p.tube(0,-.065,0,1.55,.131,"dc9669")
    put("stand",p)
    Models.vending(p)
    put("machine",p)
    p.b(0,0,0,.424,.105,.077,TEAL)
    p.oval(.175,0,.04,.08,.078,.058,HONEY)
    put("dial",p,Vector3(-.18,1.10,.84))
   3:yard(p)
   4:
    ortho(3.64,Vector3(0,4.,12),Vector3(0,1.1,0))
    p.tube(0,-.04,0,1.373,.139,TEAL)
    p.tube(0,.046,0,1.249,.054,IVORY)
    put("stand",p)
    prize=-2
    p.tube(0,.1,0,.4,.1,RED)
    put("toy",p)
  finish(p)
 match key:
  0:shape(h,f,a)
  1:route(h,f,a)
  2:
   nodes.dial.rotation.z=lerp_angle(nodes.dial.rotation.z,-h.data.turns*TAU/3.,.22)
   nodes.machine.position.y=sin(h.time*9.)*.017 if h.data.turns else 0.
  3:dig(f,a)
  4:
   if n!=prize:
    var p=painter()
    figure(p,n)
    nodes.toy.mesh=p._mesh()
    finish(p)
    prize=n
   nodes.toy.rotation.y=sin(h.time*.91)*.68
 paint(h)
 match key:
  0:
   if a and a.stage==0:
    for i in 5:
     var y=153+i*44
     var goal=f.RADII[a.shape][i]
     for side in [-1,1]:
      var x=304+side*goal
      h.dot(x,y,13,f.INK)
      h.dot(x,y,10,f.MINT if absf(a.r[i]-goal)<=9 else f.GOLD)
      h.dot(x,y,5,f.INK)
      if absf(a.r[i]-goal)>9:h.dot(304+side*a.r[i],y,7,f.MILK)
   f.tag(h,"Drag the clay to the gold rings" if a and a.stage==0 else ("Fire in the green zone" if a and a.stage==2 else "The potter's wheel"))
  1:
   f.tag(h,"Next   /   "+f.STOPS[a.stop] if a else "The Seaglass Line")
   h.poly([Vector2(262,384),Vector2(280,384),Vector2(271,365)],f.INK)
  2:
   if h.data.shelf.size()<12:f.hot.append([Rect2(213,248,135,103),"spin",null])
   f.tag(h,"Pier collection   /   2 tickets")
  3:
   f.tag(h,"Drag the bucket to the gold ring" if a else "Pier sandworks")
   if a:
    var center=f.target(a)
    for j in 15:h.dot(center.x+39*cos(j*TAU/15),center.y+26*sin(j*TAU/15),4.3,HONEY)
  4:f.tag(h,f.TOYS[n])

func shape(h,f,a):
 var last=h.data.last if f.result else []
 var r=a.r if a else (last[2] if last else f.RADII[f.shape])
 var glaze=(3 if a.glaze<0 else a.glaze) if a else (last[1] if last else f.shape)
 var hot=a and a.stage==2
 var signature=[r.duplicate(),glaze,hot]
 if signature!=clay:
  clay=signature
  var p=painter()
  var c=f.COLORS[glaze]
  for i in 32:
   var k=mini(3,i/8)
   var w=cubic_interpolate(r[k],r[k+1],r[maxi(k-1,0)],r[mini(k+2,4)],(i-8*k)/8.)*.01
   var y=1.984-i*.056
   var tone=c if i not in [0,14,16,30] or glaze==3 else HONEY
   p.tube(0,y,0,w,.083,tone)
   if i==0:p.tube(0,y+.051,0,w*.885,.029,"673e36")
   if i==22 and glaze!=3:
    for j in 18:p.oval(w*sin(j*PI/9),y,w*cos(j*PI/9),.085,.092,.085,IVORY)
  nodes.clay.mesh=p._mesh()
  finish(p)
 nodes.wheel.rotation.y=h.time*2.27
 nodes.clay.rotation.y=nodes.wheel.rotation.y if a and not a.stage else h.time*.7
 nodes.clay.material_override=null
 if hot:
  var mat=nodes.clay.mesh.surface_get_material(0)
  mat.emission_enabled=true
  mat.emission=Color("f25b20")
  mat.emission_energy_multiplier=.39+.32*sin(a.heat)

func shore(p):
 p.b(0,-.3,-4,19,.21,9,"55b7bd")
 for i in 22:
  p.b(sin(i*1.31)*4.,-.173,-2.-(i%4)*1.25,.37,.03,.05,IVORY)
 for i in 5:
  p.oval(sin(i*4.)*3.,-.22,-7.-i*.26,1.4,.49+cos(i)*.33,1.29,TEAL)
 for i in 3:
  for j in 3:p.oval(-2.27+i*2.1+j*.179,1.266+.22*sin(i*1.96)+.089*sin(j*2.),-5.,.234,.116,.145,IVORY)

func train(p):
 ortho(3.65,Vector3(0,3.8,12.),Vector3(0,.99,0))
 shore(p)
 p.b(0,-.136,.3,12,.22,2.48,"89b96c")
 for side in [-1,1]:p.b(0,.062,.467+.34*side,11.,.076,.097,INK)
 put("base",p)
 for j in 26:p.b(-4.+j*.316,.018,.467,.14,.074,1.214,WOOD)
 put("rails",p)
 Models.engine(p)
 put("engine",p,Vector3(-.361,.104,.467)).scale=Vector3.ONE*1.195
 p.b(0,.389,0,1.62,.273,.792,RED)
 p.b(0,1.023,0,1.69,.093,.839,HONEY)
 for side in [-1,1]:
  p.b(side*.721,.76,0,.08,.57,.79,TEAL)
  for k in [-1,1]:p.tube(side*.529,.19,.349*k,.19,.099,INK,0,90)
 put("carriage",p,Vector3(-2.178,.104,.467))
 for j in 4:
  p.oval(0,.813,0,.166,.167,.156,"ebac85")
  p.oval(0,.923,0,.185,.104,.162,[INK,WOOD,TEAL,RED][j])
  p.b(0,.597,0,.248,.207,.25,TEAL)
  for s in [-1,1]:p.oval(s*.059,.824,.148,.021,.026,.017,INK)
  put("p"+str(j),p,Vector3(-2.69+j*.331,.104,.467))
 p.b(0,.096,-.603,1.513,.234,.773,DECK_COLOR)
 p.b(0,.855,-.916,.091,1.625,.112,WOOD)
 p.b(0,1.67,-.896,1.461,.526,.089,TEAL)
 p.b(0,1.981,-.896,1.689,.125,.651,RED)
 p.b(0,.015,1.511,.713,.053,.219,HONEY)
 put("station",p)
 for i in 8:
  p.tube(0,.417,0,.055,.819,WOOD)
  p.oval(0,.838,0,.333,.461,.314,TEAL if i%2 else "79bf69")
  put("tree"+str(i),p)

const DECK_COLOR="e9b275"
func route(h,f,a):
 var distance=a.x if a else 0.
 var stop=a.stop if a else 0
 nodes.rails.position.x=-fposmod(distance*.057,.316)
 nodes.station.position.x=-.35+(f.DIST[stop]-distance)*.038
 for j in 4:nodes["p"+str(j)].visible=j<f.BOARD[maxi(stop-1,0)]
 for j in 8:nodes["tree"+str(j)].position=Vector3(fposmod(j*1.27-distance*.041,10.16)-5.08,0,-1.217)
 nodes.engine.position.y=.116+.008*sin(distance*3.7)

func yard(p):
 ortho(3.65,Vector3(0,3.51,12),Vector3(0,1.03,0))
 shore(p)
 p.b(0,-.117,.357,9,.216,2.99,"edba83")
 Models.digger(p)
 put("yard",p)
 for i in 3:
  p.oval(0,0,0,.542,.338,.431,WOOD)
  for j in 7:p.oval(.334*cos(j*1.957),.205,.248*sin(j*1.957),.112,.124,.124,DECK_COLOR)
  put("pile"+str(i),p,Vector3(([-213,-88,-157][i])*.01,.016,.694))
 p.b(2.106,.433,.21,1.525,.312,.912,TEAL)
 p.b(2.587,.881,.21,.512,.612,.846,TEAL)
 p.b(2.587,.981,.634,.412,.283,.045,SKY)
 for i in 2:
  p.tube(1.645+i*.876,.228,.612,.232,.123,INK,0,90)
  p.tube(1.645+i*.876,.228,.692,.147,.044,IVORY,0,90)
  p.b(1.794,.828,-.163+i*.794,1.076,.515,.098,RED)
 put("truck",p)
 for i in 3:
  p.oval(0,0,0,.479,.207,.316,WOOD)
  put("load"+str(i),p,Vector3(1.799,1.+i*.127,.217))
 for j in 2:
  p.b(.5,0,0,1.,.147,.153,HONEY)
  p.b(.5,.028,.085,.816,.037,.042,IVORY)
  p.tube(0,0,0,.128,.224,INK,0,90)
  p.tube(0,0,0,.079,.238,HONEY,0,90)
  put("rod"+str(j),p)
 p.b(0,-.121,0,.458,.095,.4,INK)
 p.b(.173,0,0,.11,.28,.393,INK)
 for side in [-1,1]:p.b(0,0,.185*side,.441,.232,.058,INK)
 p.tube(0,.09,0,.08,.481,HONEY,0,90)
 put("bucket",p)
 p.oval(0,0,0,.178,.163,.179,WOOD)
 put("sand",p)

func dig(f,a):
 var x=(a.x-306)*.01 if a else -1.76
 var y=(250.5-a.y)*.01021+1.242 if a else 1.35
 var tip=Vector3(x,y,1.045)
 var pivot=Vector3(.17,.849,.721)
 var mid=Vector3(.14+x*.414,maxf(1.9,y+.34),.88)
 for j in 2:
  var line=nodes["rod"+str(j)]
  var u=pivot if j==0 else mid
  var diff=(mid if j==0 else tip)-u
  line.position=u
  line.rotation.z=atan2(diff.y,diff.x)
  line.scale.x=Vector2(diff.x,diff.y).length()
 nodes.bucket.position=tip
 nodes.sand.position=tip+Vector3.UP*.153
 nodes.sand.visible=bool(a and a.full)
 var amount=a.load if a else (3 if f.result else 0)
 for i in 3:
  nodes["pile"+str(i)].visible=i>=amount+int(a and a.full)
  nodes["load"+str(i)].visible=i<amount

func figure(p,n):
 var tone=[DECK_COLOR,"b5a48f","80c7aa","c47479",RED,TEAL,TEAL,IVORY,HONEY,WOOD,"ffd04e",RED][n]
 if n<4:
  p.oval(0,.527,0,.446,.504,.395,tone)
  p.oval(0,1.213,0,.721,.573,.566,tone)
  p.oval(0,1.023,.466,.409,.237,.112,IVORY)
  for side in [-1,1]:
   p.oval(side*.43,1.532 if n!=1 else 1.175,0,.204,[.394,.382,.579,.211][n],.209,tone,side*[-24,26,-15,3][n])
   p.oval(side*.419,1.536 if n!=1 else 1.161,.13,.126,[.27,.278,.437,.119][n],.11,"e5a6a1")
   p.oval(side*.258,1.239,.509,.081,.108,.067,INK)
   p.oval(side*.238,1.281,.571,.023,.028,.018,IVORY)
   p.oval(side*.361,.256,.15,.214,.161,.228,tone)
  p.oval(0,1.106,.576,.076,.049,.056,INK)
  p.tube(0,.71,0,.413,.151,RED)
 elif n==4:
  p.oval(0,.361,0,1.17,.292,.573,RED)
  p.b(0,.796,0,1.432,.611,.637,IVORY)
  p.b(0,1.124,0,1.52,.128,.754,TEAL)
  p.tube(.382,1.322,0,.18,.42,INK)
  for i in 4:p.b(-.508+i*.328,.83,.321,.218,.283,.112,SKY)
 elif n==5:
  p.oval(.094,.621,0,.931,.581,.601,TEAL)
  p.oval(.173,.401,0,.774,.296,.608,IVORY)
  for i in [-1,1]:
   p.oval(-.848,.837,.217*i,.357,.133,.219,TEAL,-36)
   p.oval(.651,.703,.479*i,.064,.082,.067,INK)
   p.oval(.015,.566,.586*i,.246,.122,.157,SKY)
  for i in 3:p.oval(.077+i*.154,1.563-.156*i,0,.067,.078,.071,SKY)
 elif n==6:Models.engine(p)
 elif n==7:
  for j in 6:p.tube(0,.201+j*.232,0,.462-.027*j,.243,IVORY if j%2 else RED)
  p.tube(0,1.593,0,.278,.356,HONEY)
  p.tapered(0,1.872,0,.445,.243,TEAL)
 elif n==8:
  p.tapered(0,.577,0,.622,1.087,tone)
  p.tube(0,1.134,0,.389,.058,WOOD)
  for j in 10:p.oval(.585+.302*cos(j*TAU/10),.743+.322*sin(j*TAU/10),0,.126,.127,.123,tone)
 elif n==9:
  p.tapered(0,.358,0,.858,.521,WOOD)
  p.oval(0,.58,0,.771,.251,.781,HONEY)
  for j in 5:p.oval(.331*cos(j*1.257),.871,.33*sin(j*1.257),.242,.224,.233,IVORY)
  p.oval(0,1.132,0,.172,.176,.166,RED)
 else:
  p.tapered(0,.294,0,.474,.432,TEAL)
  p.tube(0,.99,0,.066,1.084,WOOD)
  for j in 7:p.oval(.422*cos(j*TAU/7),1.388+.422*sin(j*TAU/7),0,.297,.351,.328,tone)
  p.oval(0,1.383,.326,.308,.312,.281,WOOD if n==10 else HONEY)

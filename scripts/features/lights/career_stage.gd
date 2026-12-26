extends "res://scripts/features/lights/live_stage.gd"

const Mini=preload("res://scripts/features/lights/models/mini.gd")
const Team=preload("res://scripts/features/lights/hearth_3d_family.gd")
const CREAM="fff1ca"
const GOLD="ffbc39"
const NAVY="203456"
const STEEL="82a5b3"
const FRAME=Rect2(30,98,600,252)
const BENCH=Rect2(24,89,612,336)
var graduates=[]
var team
var lamp

func clear():
 graduates.clear()
 team=null
 lamp=null
 super.clear()

func oven(p):
 ortho(2.52,Vector3(0,2.06,10.),Vector3(0,.57,0))
 p.b(0,.52,-1.28,6.4,3,.25,"492937")
 for i in 10:
  for j in 4:p.b((j%2)*.33+i*.68-3.42,j*.53-.36,-1.11,.634,.485,.08,"854038" if i%2 else "773439")
 for j in 2:
  p.b(0,1.42+j*.15,-.73,5.48,.05,.061,"ffb454")
  for i in 9:p.tube((i-4)*.58,1.42+j*.15,-.73,.051,.32,"eb7641",90)
 for side in [-1,1]:
  p.b(2.88*side,.54,.03,.36,3,3,"d4764b")
  p.b(2.72*side,.54,1.59,.079,3,.14,CREAM)
  for i in 4:p.tube(2.878*side,.01+i*.5,1.55,.064,.07,STEEL,0,90)
  p.b(0,.81+side*1.09,1.47,6,.18,.28,"e8894d")
 for j in 11:p.b(0,-.162,(j-5)*.234,5.8,.066,.062,STEEL)
 p.tube(0,-.041,0,1.73,.135,"af593c")
 p.tube(0,.027,0,1.684,.066,"ffba74")
 p.oval(0,.065,0,1.368,.012,.722,"bf793c")
 put("oven",p)
 for k in 3:
  p.oval(0,.312,0,1.51,.525,.71,["fde0a6","f4ad49","a5502b"][k])
  for i in 4:
   var x=(i-1.5)*.54
   var z=.558-.10*x*x
   p.oval(x,.561,z,.082,.304,.118,CREAM,25)
   p.oval(x+.006,.559,z+.044,.052,.268,.095,["f5b665","df863b","933723"][k],25)
  for i in 16:
   var x=sin(i*1.93)*.962
   var z=.17*cos(i*4.)
   p.oval(x,.321+.525*sqrt(1.-pow(x/1.51,2.)-pow(z/.71,2.)),z,.034,.02,.023,CREAM)
  put(k,p)
 p.oval(0,0,0,.026,.042,.027,"ffc056")
 for i in 14:
  if not i:put("ember0",p)
  else:copy("ember"+str(i),"ember0")
 lamp=OmniLight3D.new()
 lamp.light_color=Color("ffb450")
 lamp.omni_range=4.
 lamp.position=Vector3(0,1.45,1.)
 room.add_child(lamp)

func bake(h,g):
 var a=g.heat()
 for i in 3:
  nodes[i].visible=i==(0 if a<.35 else (1 if a<.79 else 2))
  nodes[i].scale=Vector3(.78+.29*a,.73+.44*a,.82+.21*a)
 lamp.light_energy=.17+.82*a
 for i in 14:
  var s=fposmod(i*.41+h.time*.58,1.)
  var node=nodes["ember"+str(i)]
  node.position=Vector3((i-6.5)*.361+.08*sin(i+s*6),s*1.56,-.418)
  node.scale=Vector3.ONE*(.04+sin(PI*s)*a)

func class_photo(p,g):
 team=Team.new()
 p.b(0,-.176,0,25,.33,5,"dc955b")
 for i in 14:p.b(0,.001,-2.11+i*.328,25,.026,.306,"f2bf7b")
 for i in 17:
  var x=(i-8)*1.23
  p.b(x,.394,-2.14,.12,.789,.12,CREAM)
  p.oval(x,.832,-2.14,.095,.098,.095,GOLD)
  p.oval(x,.41,-8.14,1.37,.56+sin(i*3.61)*.38,.72,"60a786")
 for i in 2:p.b(0,.25+i*.47,-2.14,24,.089,.117,CREAM)
 p.b(0,-.232,-5.31,24,.16,6.4,"40afbe")
 for i in 37:p.oval(sin(i*13.2)*8.78,-.132,-4.81+2.1*sin(i),.24,.013,.064,"91e3d7")
 p.oval(3.14,2.12,-10,.51,.51,.44,CREAM)
 for i in 3:
  for k in 4:p.oval(-6.+i*5.+k*.51,2.+i*.47,-8.52,.69,.26+.12*sin(k),.3,"fff9e7")
 for side in [-1,1]:
  p.tube(side*2.88,.344,.14,.43,.687,"d77952")
  p.tube(side*2.88,.63,.14,.47,.147,CREAM)
  for j in 8:
   var x=side*2.88+sin(j*3.52)*.311
   var z=.14+.252*cos(j)
   p.oval(x,.82,z,.136,.29,.152,"57aa67",j*36.)
   p.oval(x,1.03+.09*cos(j),z,.14,.153,.155,"ff997a" if j%2 else GOLD)
 for j in 3:p.oval((j-1)*1.16,.023,0,.43,.013,.213,"ba7b47")
 put("promenade",p)
 for j in 3:
  var id=2+g.round_index*3+j
  var person=team._new_actor(room,{"key":"graduate"+str(id),"id":id,"age":22},[])
  person.yaw=PI+(1-j)*.195
  person.scale=1.
  graduates.append(person)
  var top=1.915 if id==5 else 1.73
  p.tube(0,top-.085,0,.344,.196,NAVY)
  p.b(0,top+.043,0,.738,.073,.738,NAVY,0,45.)
  p.tube(0,top+.092,0,.063,.035,GOLD)
  p.b(.227,top+.085,.028,.454,.025,.036,GOLD)
  p.tube(.456,top-.077,.028,.021,.315,GOLD)
  p.tapered(.456,top-.241,.028,.055,.123,GOLD)
  Team.Wardrobe.new()._wear(person.actor,"Mortarboard",p._mesh(),p.mat,Team.Motion.HEAD)

func pose(h,g):
 # The three graduates stay planted. Track the original moving focus
 # point with a pan of the camera in its image plane, 50 px per unit.
 var shift=(g.focus-FRAME.get_center())/50.
 var center=Vector3(-shift.x,.96+shift.y*sqrt(1.+.16*.16),0)
 ortho(5.04,center+Vector3(0,1.92,12.),center)
 team.animation.clock=h.time
 for i in 3:
  team._move(graduates[i],{"pose":"listen" if i==1 else "talk","x":4.+(i-1)*.58,"y":2.5,"target":-1},{},12,.033)

func at(point,depth):
 var pos=(point-BENCH.get_center())*.01
 return Vector3(pos.x,-pos.y,depth)

func garage(p,g):
 ortho(3.36,Vector3(0,0,10))
 p.b(0,.0,-.72,6.3,3.56,.16,"21384c")
 for j in 21:p.b((j-10)*.308,.05,-.59,.032,3.5,.055,"324c61")
 p.b(0,.027,-.486,5.62,1.692,.19,"496578")
 p.b(0,.027,-.372,5.37,1.506,.07,"13283b")
 p.b(0,.029,-.246,4.52,.269,.176,STEEL)
 for side in [-1,1]:
  for j in [-1,1]:
   p.tube(side*2.604,.038+j*.663,-.315,.054,.05,CREAM,0,90)
  for i in 8:p.b(side*(1.47+i*.163),-1.43,-.36,.074,.159,.08,GOLD,-31)
 p.b(1.77,.923,-.499,2.18,.078,1.54,STEEL)
 for i in 3:
  var x=(i-1)*1.77
  p.tube(x,.03,-.168,.291,.202,"365368",0,90)
  p.tube(x,.03,-.042,.134,.224,"c9dae2",0,90)
  p.tube(x,.03,.072,.064,.046,"547481",0,90)
 put("bench",p)
 Mini.car(p,"fb6143")
 put("racer",p,Vector3(1.803,.973,-.074)).scale=Vector3.ONE*.819
 for i in 3:
  var r=.4+i*.11
  var color=g.PAINT[i]
  for j in g.SIZES[i]:
   var a=j*TAU/g.SIZES[i]
   p.b(cos(a)*r,sin(a)*r,0,.157,.096,.131,color,rad_to_deg(a))
  p.tube(0,0,0,r,.157,color,0,90)
  p.tube(0,0,.088,r-.076,.042,"324a60",0,90)
  for j in 6:
   var a=j*PI/3.
   p.b(cos(a)*r*.558,sin(a)*r*.558,.12,r*.75,.077,.043,color,rad_to_deg(a))
  p.tube(0,0,.153,.24,.081,STEEL,0,90)
  p.tube(0,0,.199,.202,.041,CREAM,0,90)
  put(i,p)
  p.tube(0,0,-.099,r+.124,.021,GOLD,0,90)
  put("halo"+str(i),p)

func fit(h,g):
 nodes.racer.rotation.y=.32*sin(h.time*1.88)+.29
 for j in 3:
  var i=g.arr[j]
  var grabbed=g.selected==j
  var pos=at(g.pointer if grabbed else g.socket(j),.89 if grabbed else .19)
  var item=nodes[i]
  item.position=pos
  item.rotation.z=g.elapsed*(.52 if j!=1 else -.52)*12./g.SIZES[i]
  item.rotation.x=-.235 if grabbed else -.091
  var halo=nodes["halo"+str(i)]
  halo.position=pos
  halo.visible=grabbed

func show(h,g):
 var field=BENCH if g.kind==2 else FRAME
 var key=g.round_index if g.kind==1 else -1-g.kind
 if begin(key,field,"99dbea"):
  var p=painter()
  match g.kind:
   0:oven(p)
   1:class_photo(p,g)
   2:garage(p,g)
  finish(p)
 match g.kind:
  0:bake(h,g)
  1:pose(h,g)
  2:fit(h,g)
 paint(h)

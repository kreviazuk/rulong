extends RefCounted

const Shapes=preload("shapes.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const ZERO=Vector3.ZERO
const AQUA="1d938c"
const MILK="fff6dc"
const BRASS="f5ad50"
const ROSE="ed7062"

var kit:Dictionary={}
var jets:Dictionary={}
var quality:=1

func mount(studio):
 quality=studio.quality
 for op in ["soap","rinse","dryer","brush"]:
  var p:=Shapes.new(quality)
  match op:
   "soap":_sponge(p)
   "rinse":_shower(p)
   "dryer":_blower(p)
   "brush":_comb(p)
  var prop:=p.finish(studio.root,op,.38)
  prop.visible=false
  kit[op]=prop
  if op in ["rinse","dryer"]:_stream(op,prop)

func _sponge(p):
 p.box(Y*.044,Vector3(.177,.082,.149),"f5aa32",.038)
 p.box(Y*.067,Vector3(.171,.047,.144),"ffdc72",.023)
 p.box(Y*.032,Vector3(.183,.021,.153),"ed934c",.009)
 for i in 7:
  var center:=Vector3((i-3)*.02,.064+.009*cos(i*4.),.069)
  p.oval(center,Vector3.ONE*(.006+.002*cos(i*5.)),"dd8d3e")
 for i in 12:
  var a:=i*2.4
  var v:=Vector3(.084*cos(a),.034+.025*cos(3.*a),.062*sin(a))
  var r:=.015+.006*sin(4.*i)
  p.oval(v,Vector3.ONE*r,"d5f6ff")
  p.oval(v+Vector3(0,r*.56,r*.69),Vector3.ONE*r*.26,"ffffff")
 # Wash mitt with a rolled cuff.
 p.oval(Vector3(.023,.117,0),Vector3(.085,.043,.061),AQUA,.43)
 for i in 3:
  p.oval(Vector3(-.038,.102,(i-1)*.035),Vector3(.047,.028,.024),"5dd0bc",.55)
 p.oval(Vector3(.029,.09,.058),Vector3(.041,.022,.024),"5dd0bc",.14)
 p.disc(Vector3(.099,.154,-.01),.061,.046,MILK,Basis(Z,-1.034))

func _shower(p):
 p.disc(Y*.188,.087,.034,AQUA)
 p.disc(Y*.174,.089,.014,BRASS)
 p.disc(Y*.164,.077,.009,MILK)
 p.oval(Y*.203,Vector3(.082,.036,.082),"63ded0")
 p.disc(Y*.236,.034,.019,BRASS)
 p.disc(Y*.245,.023,.011,MILK)
 p.pipe([Vector3(0,.215,0),Vector3(.071,.215,0),Vector3(.135,.184,0),Vector3(.269,.143,0)],.023,BRASS)
 p.box(Vector3(.184,.17,0),Vector3(.172,.062,.07),AQUA,.029,Basis(Z,-.271))
 p.box(Vector3(.17,.201,0),Vector3(.052,.013,.03),ROSE,.006,Basis(Z,-.271))
 p.disc(Vector3(.266,.147,0),.034,.028,BRASS,Basis(Z,1.3))

func _blower(p):
 var axis:=Basis(Z,-PI*.5)
 p.disc(X*.195,.078,.191,ROSE,axis)
 p.disc(X*.253,.081,.024,BRASS,axis)
 p.disc(X*.294,.069,.028,AQUA,axis)
 p.disc(X*.308,.053,.014,"234955",axis)
 for i in range(-2,3):
  p.box(Vector3(.317,.016*i,0),Vector3(.006,.006,.062),MILK,.002)
 p.box(Vector3(.215,-.092,-.012),Vector3(.061,.163,.066),ROSE,.027,Basis(Z,.187))
 p.box(Vector3(.183,-.091,.006),Vector3(.021,.041,.044),AQUA,.009)
 p.disc(X*.112,.059,.064,MILK,axis)
 p.disc(X*.079,.044,.028,AQUA,axis)
 for i in 3:
  p.oval(Vector3(.161+i*.022,.006,.079),Vector3(.006,.014,.003),MILK,.2)

func _comb(p):
 p.oval(Y*.067,Vector3(.113,.027,.079),"a45b3d",0.,0.,5)
 p.box(Vector3(.181,.081,0),Vector3(.221,.044,.057),"edab61",.02,Basis(Z,.128))
 p.oval(Y*.082,Vector3(.104,.03,.073),"e89956",0.,0.,5)
 p.oval(Y*.098,Vector3(.093,.021,.058),AQUA,0.,0.,5)
 for i in range(-3,4):
  for j in range(-2,3):
   if abs(i)+abs(j)>4:continue
   var pos:=Vector3(i*.025,.027,j*.021)
   p.disc(pos,.006,.054,MILK,Basis.IDENTITY,7)
   p.oval(pos-Y*.024,Vector3.ONE*.009,BRASS)
 for i in 4:
  p.disc(Vector3(.176+.012*i,.079+.002*i,0),.033,.009,BRASS,Basis(Z,-1.45),12)
 p.oval(Y*.12,Vector3(.019,.006,.013),MILK)
 for i in range(-1,2):
  p.oval(Vector3(-.021,.118,i*.016),Vector3(.009,.005,.006),MILK)

func _stream(op:String,prop:MeshInstance3D):
 var p:=Shapes.new(quality)
 if op=="rinse":
  for j in 9:
   var off:=Vector3(cos(j*2.4),0,sin(j*2.4))*(.058 if j>3 else .029)
   p.pipe([off+Y*.161,off*.96+Y*.099,off*1.21+Y*.036],.004,"6ed5ff",X)
   p.oval(off*1.21+Y*.03,Vector3(.007,.016,.007),"dcffff")
 else:
  for j in range(-1,2):
   var path:=PackedVector3Array()
   for i in 10:
    path.append(Vector3(.061-i*.016,j*(.022+i*.004)+.007*sin(i*.67+j),.014))
   p.pipe(path,.004,"bbfafa")
 jets[op]=p.finish(prop,"Flow",.28)

func pose(studio,s:Dictionary):
 var zone:String=s.get("hover","")
 for op in kit:kit[op].visible=false
 if not kit.has(s.tool) or s.tense:return
 var prop:MeshInstance3D=kit[s.tool]
 var time:float=studio.model.t
 if not s.dragging or zone not in studio.joints:return
 var forward:Basis=studio.camera.global_basis
 var sign_x:float=-1. if sin(studio.facing)>0. else 1.
 var goal:Vector3=studio.anchor(zone,s.pointer)
 var wav:=sin(time*3.)
 # Project the finger onto the tangent plane of the moving body region.
 # Curve away at its edges and keep the nozzle clear of the coat.
 var delta:Vector2=(s.pointer-studio._screen(goal))/studio.span
 delta=delta.limit_length(.149)
 goal+=forward*Vector3(delta.x,-delta.y,.074-minf(.06,delta.length_squared()*2.))
 if zone=="tail":goal+=forward.z*.045
 var angle:=.12+.06*wav
 match s.tool:
  "soap":angle=.19*sin(time*10.)
  "rinse":angle=-.29
  "dryer":
   angle=.53 if s.direction==1 else .96
   goal+=forward*Vector3(sign_x*.067,.059,.022)
  "brush":
   angle=-atan2(studio.grain(zone).y,studio.grain(zone).x*sign_x)
   if absf(angle)>PI*.5:angle=wrapf(angle+PI,-PI,PI)
 var basis:=forward*Basis.from_scale(Vector3(sign_x,1.,1.))*Basis(Z,angle)
 # Tilt the tool so the bristles, jets or sponge reach down toward the fur.
 basis*=Basis(X,.47 if s.tool!="dryer" else -.22)
 prop.transform=Transform3D(basis,goal)
 prop.visible=true
 if jets.has(s.tool):
  jets[s.tool].position=(Y if s.tool=="rinse" else X)*(.009*sin(time*35.))

func release():
 kit.clear()
 jets.clear()

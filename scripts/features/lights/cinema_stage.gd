extends "res://scripts/features/lights/live_stage.gd"
const Craft=preload("res://scripts/features/lights/models/craft.gd")
const Marine=preload("res://scripts/features/lights/models/marina.gd")

func show(h,film,ending):
 if begin(str([film,ending]),Rect2(86,14,828,241),["e89478","463963","f5b28b"][film]):
  var p=painter()
  ortho(5.5,Vector3(1.71,3.12,18),Vector3(0,.86,0))
  p.oval(4.,2.03,-6.,.8,.8,.74,"fff5c7")
  for i in 21:
   var x=i*1.29-13.
   p.oval(x,-1.02,-5.,1.27,1.32+.53*sin(i*2.7),1.07,["927692","654a71","729ead"][film])
   if film==1:
    p.b(x,-.77,-3.,1.05,1.1+.3*sin(i),1.25,"403645")
    if ending==1 or i%4==1:
     for j in 3:p.b(x-.33+j*.27,-.54,-2.28,.14,.2,.1,"ffdf75")
  p.b(0,-.78,.0,35,1.15,16,["ad6880","463856","3685a3"][film])
  for i in 66:p.oval(fposmod(i*2.15,20.)-10.,-.196,fposmod(i*4.8,13.)-5.,.185,.029,.07,"f7cda3" if film!=1 else "79678b")
  put("set",p)
  match film:
   0:
    p.oval(.18,.0,.0,1.42,.39,.39,"f05b43")
    p.oval(.31,.16,0,.62,.37,.34,"b5edff")
    p.oval(-.09,0,.0,.47,.088,2.46,"ffd67c")
    p.oval(-.96,.32,.0,.24,.47,.093,"fff6dd",32)
    p.oval(-.99,.06,0,.22,.058,.64,"f4ac68")
    p.oval(1.47,0,0,.2,.2,.22,"f3da8a")
    var plane=put("plane",p)
    p.oval(0,0,0,.052,.74,.09,"5d4f68")
    put("blade",p,Vector3(1.54,0,0),plane)
    for i in 8:
     p.oval(i*2.75-9.,1.87+.4*sin(i),-2.,1.4,.38,.56,"ffe4d7")
     p.oval(i*2.75-8.8,2.13+.4*sin(i),-2.,.58,.44,.56,"fff0e3")
    put("clouds",p)
    p.b(0,.19,0,1.12,.67,.58,"c1c6d4")
    p.b(0,.25,.33,.86,.12,.09,"433654")
    p.oval(0,.07,0,.58,.48,.54,"ffe0c6")
    put("mail",p,Vector3(5.4,2.1 if ending==0 else .04,0)).visible=ending>=0
   1:
    p.b(0,.44,0,26,.19,1.64,"c98365")
    for j in 13:p.b(2.*j-12.,-.38,.0,.39,1.74,1.4,"8d6b63")
    for z in [-.49,.49]:p.b(0,.57,z,26,.08,.075,"e3bc7a")
    p.tube(4.42,1.68,-1.,.087,2.45,"201f32")
    p.oval(4.42,2.63,-.93,.31,.31,.24,"ef594a" if ending!=1 else "64ffbb")
    put("bridge",p)
    Craft.engine(p)
    var engine=put("engine",p)
    for j in 3:
     var x=-1.79-1.74*j
     p.b(x,.68,0,1.68,.73,.85,"ba4f42")
     p.b(x,1.12,0,1.7,.16,.97,"543949")
     for k in 4:p.b(x-.58+k*.385,.77,.44,.26,.37,.04,"ffcf59")
     for k in [-1,1]:p.tube(x+k*.52,.21,0,.21,.87,"252234",0,90)
    put("cars",p,Vector3.ZERO,engine)
   2:
    Marine.boat(p)
    put("boat",p)
    p.oval(0,0,0,1.19,.58,.53,"385b85")
    p.oval(.19,-.19,.16,.91,.41,.46,"b2d9e3")
    p.oval(.67,.01,.45,.068,.068,.07,"292147")
    for j in [-1,1]:p.oval(-1.15,.14,.28*j,.42,.09,.24,"47729a",-24,j*22)
    p.oval(-.28,-.16,.47,.41,.12,.122,"385b85",19)
    put(0,p)
    for i in [1,2]:copy(i,0).scale=Vector3.ONE*1.38
    for j in 9:p.oval(.061*j,.15*sin(j*.37),0,.044,.044,.044,"eafaff")
    put("spray",p)
  finish(p)
 var t=h.time
 match film:
  0:
   nodes.plane.position=Vector3(3.23*sin(t*.51),1.43+.62*sin(t*.87),1.)
   nodes.plane.rotation=Vector3(.48*cos(t),.21*sin(t*.81),.15*cos(t*.87))
   nodes.blade.rotation.x=t*23.
   nodes.clouds.position.x=-2.*sin(t*.37)
  1:nodes.engine.position=Vector3(3.1 if ending==0 else fposmod(2.45*t,24.)-9.,.61,0)
  2:
   nodes.boat.position=Vector3(3.6+sin(t*.74),.07*sin(t),.36)
   nodes.boat.rotation.z=.062*sin(t*2.)
   for i in 3:
    nodes[i].visible=i==0 or ending!=-1
    nodes[i].position=Vector3(-.84+sin(t*.67)-i*3.,.23+.54*absf(sin(t*1.9+i)),1.27-i*.51)
    nodes[i].rotation.z=.34*cos(t*1.9+i)
   nodes.spray.position=nodes[0].position+Vector3.UP*(.67+.61*absf(cos(t*1.9)))
 paint(h)

extends "res://scripts/features/lights/live_stage.gd"

const Puppy=preload("res://scripts/features/pastimes_walk.gd")
const IVORY="fff5d8"
const LEAF="357549"
const NIGHT="19374a"
var pet

class Kennel extends Node3D:
 var mats={}
 func pigment(tone):
  if not mats.has(tone):
   var mat=StandardMaterial3D.new()
   mat.albedo_color=Color(tone)
   mats[tone]=mat
  return mats[tone]

func clear():
 pet=null
 super.clear()

func show(g):
 view.render_target_update_mode=SubViewport.UPDATE_ONCE
 g.ui.draw_texture_rect(view.get_texture(),Rect2(g.origin+rect.position,rect.size),false)

func fishing(g,f):
 if not host:mount(g)
 if begin("fish",Rect2(30,155,319,133),"6ac3ce"):
  ortho(1.33,Vector3(0,0,6))
  var p=painter()
  for k in 22:
   p.oval(fposmod(k*.87,3.7)-1.8,fposmod(k*.31,1.54)-.77,-.9,.21,.016,.015,"b2eeee" if k%2 else "48a7be")
  for k in 7:
   var x=(k-3)*.56
   p.tube(x,-.69,-.51,.029,.39,"368d77",cos(k*2.)*24.)
   p.oval(x+.047,-.51,-.48,.064,.16,.04,"48a789",26)
  p.b(-1.28,.55,0,.82,.089,.11,"8a5337",-27)
  for k in 4:p.tube(-1.46+.13*k,.64-.066*k,.01,.053,.034,IVORY,62)
  put("lagoon",p)
  p.tube(0,0,0,.011,1,NIGHT)
  put("line",p)
  p.oval(0,0,0,.102,.176,.098,IVORY)
  p.oval(0,.058,.006,.108,.121,.106,"df4e3e")
  p.tube(0,.196,0,.018,.12,NIGHT)
  put("float",p)
  for i in 4:
   var tone=["467996","d95246","278474","3456a5"][i]
   for side in [-1,1]:
    p.oval(-.34,side*.048,0,.136,.067,.06,tone,side*-33.)
   p.oval(-.035,.16,0,.113,.067,.03,tone,-28.)
   p.oval(0,0,0,.304,.165,.121,tone)
   p.oval(.032,-.082,.025,.229,.085,.089,IVORY)
   p.oval(.153,.031,.113,.049,.052,.034,IVORY)
   p.oval(.169,.032,.138,.029,.031,.018,NIGHT)
   for j in 3:p.oval(-.161+j*.078,.043,.106,.023,.055,.018,"edbc62",-12)
   put(i,p)
  finish(p)
 var bite=f.fishing and f.timer>=f.bite
 var at=Vector3(.5+sin(f.timer*1.6)*.16,-.122 if bite else .126+.048*sin(g.time*4.),.06)
 nodes.float.position=at
 var start=Vector3(-.932,.376,.087)
 var diff=at-start
 nodes.line.position=start.lerp(at,.5)
 nodes.line.scale.y=diff.length()
 nodes.line.rotation.z=atan2(-diff.x,diff.y)
 var fish=2 if f.fishing else maxi(f.last,0)
 for i in 4:nodes[i].visible=i==fish
 var approach=clampf(f.timer/maxf(.01,f.bite),0.,1.) if f.fishing else 0.
 nodes[fish].position=Vector3(lerpf(-.78,at.x-.405,approach),at.y-.244,.13)
 nodes[fish].rotation.y=sin(g.time*5.)*.29
 show(g)

func garden(g,f,r):
 if not host:mount(g)
 var beds=r.get("plots",{})
 var key=str([g.s.day,beds])
 if begin(key,Rect2(32,155,858,95),"c2e5c2"):
  ortho(.95,Vector3(0,2.1,7.))
  var p=painter()
  for i in 3:
   var x=(i-1)*2.98
   var b=beds.get(str(i))
   var ripe=b!=null and b.count>b.crop and b.water<g.s.day
   var wet=b!=null and b.water==g.s.day
   p.b(x,-.231,0,2.13,.219,.733,"995937")
   p.b(x,-.142,0,2.19,.097,.783,"dc9564")
   p.b(x,-.098,0,2.044,.083,.68,"673729" if wet else "a16a44")
   for j in 3:
    var px=x+(j-1)*.566
    p.oval(px,-.069,0,.227,.078,.186,"503325" if wet else "8d5436")
    if b==null:continue
    var ht=.27 if ripe else .13+.032*b.count
    p.tube(px,ht*.5,0,.021,ht,LEAF)
    for side in [-1.,1.]:p.oval(px+.104*side,ht,0,.161,.068,.091,LEAF if side>0 else "68a63c",side*34)
    if ripe:
     if b.crop==2:
      for arm in [-1.,1.,0.]:p.oval(px+.111*arm,.083,.08,.114,.166,.127,"f18b26" if arm else "ffb936")
     else:
      if b.crop==0:p.oval(px,-.032,.147,.098,.114,.081,IVORY)
      p.oval(px,.094,.116,.165,.149,.131,"d8395b" if b.crop==0 else "ed4226")
      p.oval(px-.06,.164,.228,.042,.024,.016,IVORY)
    if wet:
     for side in [-1.,1.]:p.oval(px+.21*side,.032,.18,.028,.044,.027,"6bdbef")
  put("beds",p)
  finish(p)
 show(g)

func song(g,f):
 if not host:mount(g)
 if begin("beat",Rect2(30,154,864,151),"443464"):
  ortho(1.51,Vector3(0,1.6,7.))
  var p=painter()
  for i in 6:
   var x=-3.43+i*1.36
   p.b(x,-.166,-.053,1.24,.729,.21,"2c2548")
   p.b(x,-.207,-.051,1.23,.63,.224,"5e4c84")
  for side in [-1,1]:
   for i in 7:p.oval(side*4.15,i*.199-.609,.091,.046,.046,.04,"f2d383")
  put("deck",p)
  for shade in ["736398","ffc142","7fd9bd"]:
   p.b(0,0,0,1.168,.581,.119,shade)
   p.b(0,.238,.062,1.09,.023,.017,"e5d7fa")
   put(shade,p)
   for i in range(1,6):copy(shade+str(i),shade)
  p.oval(0,0,0,.119,.119,.119,"ffbf39")
  p.oval(-.041,.041,.095,.034,.029,.021,IVORY)
  put("beat",p)
  finish(p)
 var beat=f.timer/f.BEAT-2.
 for i in 6:
  var on=f.singing and absf(beat-i)<.23/f.BEAT
  var hue="7fd9bd" if i in f.hits else ("ffc142" if on else "736398")
  for shade in ["736398","ffc142","7fd9bd"]:
   var tile=nodes[shade+(str(i) if i else "")]
   tile.visible=shade==hue
   tile.position=Vector3(-3.43+i*1.36,-.091,.071 if i in f.hits else (.29 if on else .128))
 nodes.beat.visible=f.singing and beat>=-.51
 nodes.beat.position=Vector3(-3.43+1.36*beat,.478+.119*absf(sin(beat*PI)),.29)
 show(g)

func puppy(g,id):
 if not host:mount(g)
 if begin("dog"+str(id),Rect2(42,156,173,159),"ffefce"):
  ortho(.97,Vector3(0,.58,3.),Vector3(0,.36,0))
  var yard=Kennel.new()
  room.add_child(yard)
  pet=Puppy.new()
  pet.build(yard,id)
  var p=painter()
  p.oval(0,0,.09,.49,.06,.44,"4b9983")
  p.oval(0,.021,.09,.396,.061,.35,"7dc69a")
  put("mat",p)
  finish(p)
 pet.pup.position.y=.057+.012*sin(g.time*3.)
 pet.pup.rotation.y=-.54+.39*sin(g.time*1.83)
 pet.tail.rotation.y=.76*sin(g.time*8.)
 show(g)

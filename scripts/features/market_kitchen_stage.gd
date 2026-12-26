extends "res://scripts/features/lights/live_stage.gd"

# A recipe preview. The pantry still owns all ingredients, time and rewards.
# Draw the base before the garnish even when the printed list starts with sauce.
const ORDER=[
 [0,1,2],[0,1,2],[0,1,2],[2,0,1],[0,2,1],[1,0,2],[1,0,2],[0,1,2],
 [0,2,1],[0,1,2],[0,1,2],[0,1,2],[0,1,2],[1,0,2],[0,1,2],[0,1,2]]
const GOLD="ffb634"
const RED="d94134"
const CREAM="fff3ce"
const LEAF="57a345"
const HERB="368554"
const CRUST="d87630"
const HONEY="f4a123"
const OAT="edc386"
const BROWN="824231"
const PORK="be5742"
const CORAL="fa8060"
const PLATE="fffcf0"
const FIELD=Rect2(21,174,392,194)
var plate
var count=3
var angle=0.
var target=0.
var dropped=-1.
var last=-1.

func clear():
 plate=null
 count=3
 dropped=-1.
 last=-1.
 angle=0.
 target=0.
 super.clear()

func turn(dir):
 target+=dir*PI*.25

func add(t):
 if count>=3:return
 count+=1
 dropped=t
 last=-1.

func compose(p,soup):
 for i in 12:p.b(0,-.13,(i-6)*.4,8,.224,.391,"d8995f" if i%2 else "edaf72")
 for side in [-1,1]:
  var x=side*1.928
  p.b(x,.007,0,.86,.036,4.2,"8ac0a6")
  for j in [-1,1]:
   p.b(x+j*.31,.028,0,.041,.018,4.2,"d8f0cf")
   p.b(x+j*.25,.027,0,.013,.015,4.2,CREAM)
  p.b(x,.085,.27,.08,.08,1.117,"86563e")
  p.b(x,.105,-.32,.087,.047,.41,"d2dfd9")
  if side==1:p.oval(x,.121,-.65,.169,.052,.271,"e1ebec")
  else:
   p.b(x,.117,-.52,.24,.043,.14,"d2dfd9")
   for j in 4:p.b(x+(j-1.5)*.071,.131,-.707,.036,.042,.346,"e3e5da")
 p.oval(0,.006,0,1.355,.017,1.355,"b57750")
 put("counter",p)
 plate=Node3D.new()
 room.add_child(plate)
 p.tube(0,.069,0,1.253,.103,"64a89c")
 p.tube(0,.119,0,1.261,.063,PLATE)
 p.tube(0,.148,0,1.18,.021,"42a399")
 p.tube(0,.155,0,1.15,.022,CREAM)
 if soup:
  p.tube(0,.23,0,1.066,.188,"de7d51")
  p.tube(0,.32,0,1.092,.05,CREAM)
  p.tube(0,.347,0,1.047,.02,"ae6644")
  p.tube(0,.355,0,1.012,.012,CREAM)
 for i in 28:
  var a=i*TAU/28.
  p.oval(1.208*cos(a),.157,1.208*sin(a),.022,.01,.022,"4d9386")
 put("china",p,Vector3.ZERO,plate)

func scatter(p,n,h,shade,r=.86,size=.05):
 for i in n:
  var a=i*2.4
  var d=r*sqrt((i+.5)/n)
  p.oval(cos(a)*d,h,sin(a)*d,size,.72*size,size*.89,shade)

func drizzle(p,y,shade,x0=0.,length=.76):
 for j in 22:
  var a=j*PI/4.
  p.oval(x0+length*(j/10.5-1.),y,.127*sin(a),.066,.035,.075,shade)

func dip(p,color):
 p.tube(.632,.23,-.49,.263,.123,"f3bb78")
 p.tube(.632,.298,-.49,.27,.043,PLATE)
 p.tube(.632,.321,-.49,.228,.027,color)

func pieces(p,id,k):
 match id:
  0:
   if k==0:
    p.oval(-.262,.327,.02,.688,.177,.812,BROWN)
    p.oval(-.262,.446,.02,.572,.076,.694,"b75c38")
    for j in 5:p.oval(-.662+j*.192,.505,.021,.035,.019,.391,"73372c",0,-13)
   elif k==1:
    for i in 5:
     var z=(i-2)*.329
     var x=.762-.56*z*z
     p.oval(x,.258,z,.207,.122,.168,CRUST)
     p.oval(x,.323,z,.194,.089,.14,"f1bd58")
   else:
    for i in 22:p.b(-.25+.412*sin(i*2.33),.524,.432*cos(i*4),.031,.027,.034,PLATE,i*37)
  1,2:
   if k==0:
    for i in 8:
     var a=i*2.39
     p.oval(.523*cos(a)-.225,.29,.669*sin(a),.256,.134,.202,OAT if id==1 else BROWN,0,i*43.)
     p.oval(.523*cos(a)-.225,.391,.669*sin(a),.142,.046,.087,"b67537" if id==1 else "b05c3a")
   elif k==1:
    for i in 5:
     var x=.645-.053*pow(i-2,2.)
     var z=(i-2)*.346
     if id==1:
      p.tube(x,.276,z,.085,.22,"a0cd63")
      for j in 4:p.oval(x+.11*cos(j*1.57),.399,z+.096*sin(j*1.57),.131,.124,.111,LEAF if j%2 else HERB)
     else:
      p.tube(x,.258,z,.235,.172,"643e78")
      p.tube(x,.348,z,.199,.031,"e8cd8c")
   else:drizzle(p,.429,"ffc651" if id==1 else "602d24",-.216,.552)
  3:
   if k==0:
    for i in 82:p.oval(.898*sqrt(i/82.)*sin(2.4*i),.244,.898*sqrt(i/82.)*cos(2.4*i),.112,.088,.107,GOLD if i%3 else HONEY)
   elif k==1:
    for j in 12:p.b(.77*sin(j*2.4),.367,.56*cos(j*1.72),.202,.066,.114,PORK,0,j*29.)
   else:p.b(0,.386,0,.432,.153,.317,"ffe780",0,22)
  4:
   if k==0:
    p.tube(0,.269,0,1.037,.2,CRUST)
    p.tube(0,.361,0,.955,.056,RED)
   elif k==1:
    p.tube(0,.384,0,.9,.058,"ffdc78")
    scatter(p,19,.409,CREAM,.775,.078)
   else:
    for j in 6:
     for n in 9:
      var a=n*TAU/9.
      p.oval(.578*cos(j*PI/3.)+.18*cos(a),.477,.578*sin(j*PI/3.)+.17*sin(a),.084,.043,.068,RED if j%2 else LEAF)
  5:
   if k==0:
    for side in [-1,1]:
     p.oval(0,.35,side*.195,1.01,.2,.276,CRUST)
     p.oval(0,.432,side*.182,.96,.156,.235,OAT)
   elif k==1:p.oval(0,.536,0,1.063,.16,.165,PORK)
   else:drizzle(p,.681,GOLD)
  6,11,14:
   var h=.37 if id==14 else .17
   if k==0:
    p.tube(0,h+.055,0,.985,.108,"f3a754" if id==14 else ("fff4cb" if id==6 else CRUST))
    if id==6:
     for i in 114:p.oval(.89*sqrt(i/114.)*sin(i*2.4),h+.125,.89*sqrt(i/114.)*cos(i*2.4),.087,.051,.054,PLATE if i%3 else CREAM,0,33*i)
    else:
     for i in 96:
      var a=i*.342
      var r=.167+i*.0074
      p.oval(r*cos(a),h+.136,r*sin(a),.076,.056,.186,OAT if id==14 else GOLD,0,-rad_to_deg(a))
   elif k==1:
    for j in 6:
     var a=j*TAU/6.
     var x=.643*cos(a)
     var z=.643*sin(a)
     if id==6:
      for n in 6:p.oval(x+.124*cos(a+n*.619),h+.249,z+.124*sin(a+n*.619),.092,.081,.097,CORAL if n%2 else "ffb485")
     elif id==11:p.b(x,h+.247,z,.226,.149,.207,RED,0,j*34.)
     else:p.oval(x,h+.221,z,.238,.056,.141,"ffe995",0,j*60.)
   elif id==11:
    for i in 7:p.b(.275*sin(i*2.),h+.313,.309*cos(i*2.),.342,.143,.191,CORAL,0,i*31.)
   else:scatter(p,17,h+.271,LEAF if id==6 else HONEY,.79,.072)
  7,8,9:
   if k==0:
    if id==7:
     p.oval(-.387,.319,-.139,.439,.161,.815,CRUST,0,19.)
     for j in 27:p.oval(-.387+.258*cos(j*1.44)+.176*sin(j),.438,-.139+.55*sin(j),.082,.046,.051,OAT)
    else:
     for j in 6:
      var x=-.59+.544*(j%3)
      var z=.49-(j/3)*.61
      p.oval(x,.318,z,.28,.17,.235,CREAM if id==9 else CRUST)
      if id==9:
       for n in 6:p.oval(x+.08*(n-2.5),.452,z,.048,.081,.082,"ffddb0",-16.)
      else:p.oval(x,.416,z,.204,.082,.157,HONEY)
   elif k==1:
    if id==7:
     for j in 9:p.b(.526+.274*cos(j*1.52),.231+.043*j,.331+.124*sin(j),.09,.091,.876,GOLD if j%2 else OAT,0,-18+j*5.)
    elif id==8:dip(p,GOLD)
    else:
     for j in 5:
      p.tube(-.583+.177*j,.219+j*.052,-.633,.237,.103,HERB)
      p.tube(-.583+.177*j,.278+j*.052,-.633,.195,.021,"c2e181")
   elif id==8:
    for i in 8:p.oval(.632+.139*cos(i*.74),.346,-.49+.12*sin(i*.74),.055,.021,.04,"c27922")
   else:dip(p,RED if id==7 else BROWN)
  10:
   if k==0:
    p.b(0,.271,0,1.423,.195,1.423,CRUST)
    for j in 8:
     p.b((j-3.5)*.19,.389,0,.059,.088,1.417,OAT)
     p.b(0,.389,(j-3.5)*.19,1.417,.088,.059,OAT)
   elif k==1:p.oval(.13,.442,.013,.541,.061,.442,"c32a53")
   else:
    for j in 4:
     var x=(j-1.5)*.309
     var z=sin(j*2.32)*.248
     p.oval(x,.591,z,.164,.193,.167,RED)
     for n in 3:p.oval(x,.773,z,.141,.033,.046,LEAF,0,n*63.)
  12:
   if k==0:
    for i in 4:p.tube(0,.204+i*.078,0,.842-i*.018,.078,OAT if i%2 else "e2a34e")
   elif k==1:
    for i in 7:p.oval(.51*sin(i),.479,.51*cos(i),.097,.033,.112,GOLD)
   else:drizzle(p,.494,PLATE,0,.59)
  13:
   if k==0:
    p.tube(0,.378,0,.998,.041,OAT)
    scatter(p,72,.41,"f6d3a3",.918,.079)
   elif k==1:
    for j in 7:
     var x=(j-3)*.216
     var z=.52*sin(j*PI/6.)-.197
     p.tube(x,.482+j*.019,z,.209,.093,"ffcf5c")
     p.tube(x,.534+j*.019,z,.178,.019,"fff0ad")
     p.tube(x,.548+j*.019,z,.043,.012,"cf9350")
   else:scatter(p,29,.484,CREAM,.883,.033)
  15:
   if k==0:
    p.b(0,.27,0,1.256,.21,1.418,CRUST)
    p.b(0,.361,0,1.135,.069,1.305,OAT)
   elif k==1:
    for j in 27:p.oval(.498*sin(j*2.43),.423,.55*cos(j*1.924),.148,.089,.166,"dc8464" if j%2 else "d4a07e")
   else:
    p.b(0,.531,0,1.114,.091,1.109,"ffc444",0,-12.)
    scatter(p,12,.571,"ffe376",.48,.065)

func draw(g,id):
 if not host:mount(g)
 if begin(id,FIELD):
  ortho(2.44,Vector3(0,7.17,6.),Vector3(0,.26,0))
  var p=painter()
  compose(p,id in [13,14])
  for k in 3:
   pieces(p,id,k)
   put(k,p,Vector3.ZERO,plate)
  finish(p)
 var t=clampf((g.time-dropped)/.36,0.,1.)
 var dt=clampf(g.time-last,0.,.1)
 if last<0 or t<1. or (last-dropped<.36 and dropped>=0.) or angle!=target:
  angle=move_toward(angle,target,dt*4.4)
  plate.rotation.y=angle
  for k in 3:
   nodes[k].visible=k<count
   nodes[k].position.y=.72*pow(1.-t,2.) if k==count-1 else 0.
  view.render_target_update_mode=SubViewport.UPDATE_ONCE
 last=g.time
 g.ui.draw_texture_rect(view.get_texture(),g.rect(rect.position.x,rect.position.y,rect.size.x,rect.size.y),false)

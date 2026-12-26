extends "res://scripts/features/lights/live_stage.gd"

const Marina=preload("res://scripts/features/lights/models/marina.gd")
const WATER=Rect2(322,179,634,119)
const ROOM=Rect2(322,166,634,107)

# Calibrate the horizontal axis to the actual viewport after pixel rounding.
func frame(field,eye):
 ortho(field.size.x*.01*view.size.y/view.size.x,eye)

func harbor(h,phase,zone):
 if begin("harbor"+str(zone),WATER,"6bc5d1"):
  frame(WATER,Vector3(0,4,8))
  var p=painter()
  p.b(0,-.12,0,7,.08,3.6,"39a0b5")
  p.b(0,-.087,0,5.4*zone,.04,3.6,"ffd266")
  for side in [-1,1]:
   var limit=side*2.7*zone
   p.b(limit,-.06,0,.028,.012,3.6,"fff4b2")
   for z in [-1.,1.]:
    p.oval(limit,-.04,z,.058,.083,.058,"e45736")
    p.tube(limit,-.015,z,.059,.024,"fff7d3")
   for i in 18:
    var x=side*(1.19+fmod(i*.773,2.))
    p.oval(x,-.079,sin(i*7.9+side)*1.23,.05+.025*(i%3),.009,.025,"9de1df")
  put("water",p)
  p.oval(0,-.077,.25,.46,.009,.23,"286078")
  for side in [-1,1]:
   for i in 4:p.oval(side*(.29+i*.072),-.066,.24+sin(i*3.)*.17,.063,.018,.038,"fff6e2")
  put("wake",p)
  Marina.boat(p)
  put("boat",p).scale=Vector3.ONE*.238
  finish(p)
 var x=sin(phase)*2.7
 nodes.boat.position=Vector3(x,-.048+.013*sin(h.time*5.),.25)
 nodes.boat.rotation.z=.04*cos(h.time*3.)
 nodes.wake.position.x=x
 paint(h)
 # The pointer, unlike the bow, is exactly at the measured center.
 var px=639.+x*100.
 h.poly([Vector2(px-9,281),Vector2(px+9,281),Vector2(px,268)],"173f54")

func reunion(h,seats,meal,game):
 if begin("reunion",ROOM,"f4c78d"):
  frame(ROOM,Vector3(0,5,8))
  var p=painter()
  p.b(0,-.44,0,7,.08,5,"d68a56")
  for i in 13:p.b((i-6)*.54,-.394,0,.52,.015,5,"e5ad75")
  p.oval(0,-.14,.46,3.,.14,.96,"874528")
  p.oval(0,-.06,.46,2.94,.102,.93,"bf6b39")
  for i in 3:
   var x=(i-1)*1.58
   p.b(x,.04,.49,1.18,.016,.7,"ffe8b7",0,0,0)
   p.tube(x,.064,.45,.233,.046,"fafff5")
   p.tube(x+.39,.128,.37,.074,.19,"468c94")
   p.tube(x+.39,.226,.37,.061,.012,"733821")
   p.b(x-.34,.066,.49,.028,.025,.3,"adb8ac")
   p.oval(x-.34,.071,.32,.046,.021,.075,"e7ebde")
  for side in [-1,1]:
   p.tapered(side*2.56,.105,.36,.116,.25,"508276")
   for j in 5:
    var a=TAU*j/5.
    p.oval(side*2.56+sin(a)*.093,.27+cos(a)*.042,.36,.072,.11,.072,"ea6447" if j%2 else "ffe7a2",sin(a)*-43)
  put("table",p)
  for j in 2:
   p.b(0,-.086,-.35,.94,.66,.14,"834629")
   p.b(0,-.074,-.255,.85,.57,.08,["378b80","ac5849"][j])
   put("host" if j==0 else "friend",p)
  copy("guest","friend",Vector3(1.58,0,0))
  for j in 3:
   if j==2:p.tube(0,.115,0,.185,.092,"fff2c7")
   p.tube(0,.136 if j==2 else .108,0,.158,.06,["bd6431","d94c29","e78324"][j])
   for i in 4:
    p.b((i-1.5)*.052,.15 if j!=2 else .176,0,.026,.014,.20 if j!=2 else .054,["ffba46","ffe296","599944"][j],0,12*i if j else 0)
   var key="dish"+str(j)
   put(key,p,Vector3(-1.58,0,.45))
   for i in [1,2]:copy(key+str(i),key,Vector3((i-1)*1.58,0,.45))
   p.b(.79,.052,.46,.28,.06,.36,["8d3145","2c8788","784574"][j],0,13)
   p.b(.79,.088,.46,.19,.02,.26,"fff4cd",0,13)
   p.tube(.79,.107,.46,.056,.02,["ba3c4a","347b86","8254a4"][j])
   put("play"+str(j),p)
  finish(p)
 nodes.host.position.x=0. if seats[1]==0 else -1.58
 nodes.friend.position.x=-1.58-nodes.host.position.x
 for j in 3:
  for suffix in ["","1","2"]:nodes["dish"+str(j)+suffix].visible=j==meal
  nodes["play"+str(j)].visible=j==game
 paint(h)

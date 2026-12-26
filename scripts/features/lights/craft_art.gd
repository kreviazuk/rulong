extends "res://scripts/features/lights/craft_book.gd"

const RUST="a4513a"
const OAK="b8734b"
const SKY="a6d9d5"
const FOAM="fff5d9"
const PINE="38675c"

func studio(h,a):
 var forming=not a.is_empty()
 var fresh=not forming and not result
 var show_last=not forming and not fresh and h.data.last
 var radii=a.r if forming else (h.data.last[2] if show_last else RADII[shape])
 var glaze=a.glaze if forming and a.glaze>=0 else (h.data.last[1] if show_last else (3 if forming else shape))
 var spin=h.time*2.8 if forming and a.stage==0 else h.time*.3
 var firing=forming and a.stage==2
 h.box(14,68,584,365,"f0cf9f",18)
 for i in 2:
  var x=35+i*418
  h.box(x,89,123,158,OAK,8)
  h.box(x+7,96,109,144,SKY if not firing else "574754")
  if i:h.dot(x+79,131,18,"ffdd86")
  else:
   for j in 4:h.dot(x+27+11*j,145+sin(.7*j)*9,9,FOAM)
  for k in 4:
   h.oval(x+24+23*k,212,20,27+sin(k*4)*13,"76aa85")
  h.box(x+57,92,8,149,OAK)
  h.box(x+5,163,115,8,OAK)
  h.box(x-6,238,135,12,RUST,6)
 h.box(15,296,582,136,"c28054",15)
 h.box(15,296,582,24,"d8996d")
 for i in 4:h.line(21,321+i*29,591,321+i*29,"ab6647",1.5)
 V.potted(h,88,221)
 V.mug(h,516,219,h.time)
 h.oval(303,389,212,25,"8d5344")
 h.box(115,350,378,28,TEAL,12)
 h.oval(304,376,189,28,TEAL)
 h.oval(304,351,189,31,MINT)
 h.oval(304,351,166,25,"75b3a2")
 for i in 8:
  var angle=spin+TAU*i/8
  h.line(304+149*cos(angle),351+22*sin(angle),304+179*cos(angle),351+27*sin(angle),MILK,4)
 h.oval(304,347,radii[4],14,COLORS[glaze])
 # Smooth the silhouette between the five touchable bands.
 var edges=[]
 for i in 33:
  var k=mini(i/8,3)
  var f=(i-k*8)/8.
  var r=cubic_interpolate(radii[k],radii[k+1],radii[maxi(k-1,0)],radii[mini(k+2,4)],f)
  edges.append(r)
 for i in 32:
  var y=153+i*5.5
  var r=edges[i]
  var rn=edges[i+1]
  h.poly([Vector2(304-r,y),Vector2(304+r,y),Vector2(304+rn,y+6),Vector2(304-rn,y+6)],COLORS[glaze])
  h.poly([Vector2(304+r*.76,y),Vector2(304+r*.98,y),Vector2(304+rn*.98,y+5.5),Vector2(304+rn*.76,y+5.5)],"4e28362b")
  h.poly([Vector2(304-r*.71,y),Vector2(304-r*.47,y),Vector2(304-rn*.47,y+5.5),Vector2(304-rn*.71,y+5.5)],"fff2bf49")
  if i%4==3:h.line(304-r,y,304+r,y,"ffffff31",1.6)
 for i in 4:
  var y=327+i*5
  h.oval(304,y,radii[4],12,COLORS[glaze])
 if glaze!=3:
  for k in [2,4]:
   var y=151+44*k
   h.line(304-radii[k],y,304+radii[k],y,GOLD,6)
   h.line(304-radii[k],y+7,304+radii[k],y+7,MILK,2)
  for i in 14:
   var phase=spin+i*TAU/14
   if sin(phase)<.26:continue
   var cx=304+cos(phase)*edges[21]*.87
   var cy=265+6*sin(phase)
   h.oval(cx,cy,11*sin(phase),11,SHINE[glaze])
   h.dot(cx,cy,3.5,GOLD)
 h.oval(304,153,radii[0]+4,18,SHINE[glaze])
 h.oval(304,153,radii[0]-7,11,"694737")
 h.oval(304,157,radii[0]-16,6,"8d5b45")
 if forming and a.stage==0:
  for i in 5:
   var y=153+i*44
   var goal=RADII[a.shape][i]
   var reached=absf(goal-radii[i])<=9
   for sign_x in [-1,1]:
    h.dot(304+sign_x*goal,y,13,INK)
    h.dot(304+sign_x*goal,y,10,MINT if reached else GOLD)
    h.dot(304+sign_x*goal,y,5,INK)
    if not reached:
     h.dot(304+sign_x*radii[i],y,9,TEAL)
     h.dot(304+sign_x*radii[i],y,5,MILK)
  tag(h,"Drag the clay to the gold rings")
 elif firing:
  for i in 19:
   var f=fposmod(h.time*1.4+i*.27,1.)
   h.oval(149+i*17,384-77*f,17*(1-f),39*(1-f),"ff7a35ca")
   h.oval(149+i*17,386-66*f,11*(1-f),23*(1-f),"ffe173cb")
  tag(h,"Kiln   /   Stop at the green mark")
 else:tag(h,SHAPES[a.shape if forming else (h.data.last[0] if show_last else shape)])

func tag(h,label):
 h.box(123,79,364,42,INK,14)
 h.text(label,305,100,18,MILK,345)

func seafront(h,travel):
 h.box(14,68,584,364,SKY,18)
 h.dot(499,133,36,"ffefa8")
 for i in 3:
  var x=51+fposmod(i*155-8*h.time+100,497)
  var y=137+i%2*27
  for j in 4:h.oval(x+j*10,y+4*cos(j*2.5),13,7,FOAM)
 h.box(14,212,584,170,"55afae")
 for i in 3:
  var x=92+i*210
  h.oval(x,209,76,22+10*sin(i),"75a889")
  h.oval(x+18,218,57,14,"558370")
 h.box(14,215,584,7,"9bd2c2")
 for i in 32:
  var x=37+fposmod(134*i-travel*.2+sin(h.time+i)*7,540)
  h.line(x,230+(87*i)%55,x+15+i%5,230+(87*i)%55,"d6fdfa94",2)
 var boat=58+fposmod(10*h.time-travel*.22+263.,487)
 h.poly([Vector2(boat-31,246),Vector2(boat+28,246),Vector2(boat+19,257),Vector2(boat-20,257)],RUST)
 h.line(boat,246,boat,198,OAK,3)
 h.poly([Vector2(boat+1,199),Vector2(boat+1,241),Vector2(boat+26,241)],MILK)
 h.poly([Vector2(boat-3,216),Vector2(boat-3,241),Vector2(boat-23,241)],GOLD)
 h.box(14,302,584,130,"87b781",14)
 h.box(14,286,584,42,"94c688")

func locomotive(h,a):
 var distance=a.x if a else 0.
 var stop=int(a.stop) if a else 0
 seafront(h,distance)
 for j in 4:
  var x=49+fposmod(116+j*150-1.5*distance,512)
  h.box(x-5,271,10,47,OAK,4)
  h.dot(x,264,24,PINE)
  h.dot(x+4,248,18,"61905f")
  h.dot(x-7,245,7,"8dc572")
 var gap=DIST[stop]-distance
 var station=271+gap*2.35
 if station<555:
  for side in [-1,1]:h.box(station+side*38-5,186,10,135,RUST)
  var sx=clampf(station,114.,494.)
  h.box(sx-88,159,176,43,TEAL,9)
  h.text(STOPS[stop],sx,180,18,MILK,167)
  for i in BOARD[stop]:
   var x=station+73+i*27
   if x>574:break
   h.box(x-9,278,18,38,[OAK,TEAL,RUST,INK][i],5)
   h.face(i+4*stop+1,x,269,43)
 h.box(15,335,582,48,"826852")
 for i in 17:
  var x=28+fposmod(i*34-distance*2.35,558)
  h.box(x,332,11,53,"604734",2)
 for y in [337,370]:
  h.box(14,y,584,8,INK)
  h.box(14,y,584,2,MINT)
 if station<555:
  h.box(station-35,336,70,45,"ffda738a",3)
  h.box(station-14,337,28,43,"75edb096",3)
 # Connected passenger carriage and steam engine.
 h.box(67,308,237,30,INK,7)
 h.box(46,248,112,77,"b84d43",10)
 h.box(40,243,124,13,"903633",6)
 for i in 3:
  h.box(53+i*34,259,29,39,MINT,5)
  if i<BOARD[maxi(0,stop-1)]:h.face(2+i*3+stop,67+i*34,281,35)
 h.box(47,302,109,9,GOLD)
 h.box(185,227,78,94,"bf5243",9)
 h.box(178,220,91,12,RUST,5)
 h.box(197,237,49,49,MINT,6)
 h.face(0,221,261,51)
 h.box(265,230,24,43,INK,4)
 h.box(260,222,34,13,INK,4)
 h.box(237,262,90,52,TEAL,14)
 h.box(295,262,8,52,GOLD)
 h.box(181,310,153,17,"c4513e",8)
 h.dot(320,279,14,INK)
 h.dot(320,279,9,GOLD)
 for i in 3:
  var f=fposmod(h.time*.56+i/3.,1.)
  h.oval(273-63*f,217-82*f,9+f*9,7+f*6,"fff3d999")
 for x in [70,133,209,260,307]:
  h.dot(x,333,19,INK)
  h.dot(x,333,13,"87aba3")
  var t=distance*.13
  h.line(x-12*sin(t),333-12*cos(t),x+12*sin(t),333+12*cos(t),GOLD,4)
  h.dot(x,333,4,RUST)
 h.poly([Vector2(261,386),Vector2(281,386),Vector2(271,369)],INK)
 h.text("Align the arrow with the platform" if a else "Bay Pier   ·   Three riders waiting",306,405,19,INK,524)
 tag(h,("Next   /   "+STOPS[stop]) if a else "The Seaglass Line")

func excavator(h,a):
 seafront(h,0.)
 h.box(14,303,584,129,"dfb576",16)
 h.box(14,302,584,41,"f6d692")
 for i in 36:h.oval(31+(73*i)%545,313+(83*i)%110,3+i%5,2,"c69761")
 var load_count=int(a.load) if a else (3 if result else 0)
 var full=a and a.full
 for i in range(load_count+int(full),3):
  var x=PILES[i]
  h.oval(x,337,55,19,"9a613f")
  h.oval(x+3,326,42,26,"b97b51")
  for j in 6:h.dot(x-20+(j*37)%47,311+(j*33)%26,4+j%4,"da9c5b")
 for i in 2:
  h.box(430+i*72,272,78,60,TEAL,12)
  h.dot(466+i*71,333,22,INK)
  h.dot(466+i*71,333,13,MINT)
 h.box(534,241,46,65,TEAL,6)
 h.box(540,248,33,33,MINT,5)
 for i in load_count:h.oval(480,268-15*i,44,24,OAK)
 h.box(424,255,105,54,"d36c47",7)
 for i in 5:h.box(432+20*i,260,7,41,GOLD,4)
 h.box(245,310,160,47,INK,22)
 for i in 6:
  h.dot(263+i*25,333,14,"75857c")
  h.dot(263+i*25,333,6,INK)
 h.box(255,241,135,74,"db8946",13)
 h.box(255,255,127,48,GOLD,10)
 h.box(299,190,82,82,INK,12)
 h.box(306,198,68,67,MINT,7)
 h.face(0,340,236,64)
 h.box(290,182,97,13,"f1954e",5)
 h.box(275,272,86,9,RUST,4)
 var center=target(a) if a else Vector2(94,319)
 if not result:
  h.oval(center.x,center.y+10,46,18,GOLD)
  h.oval(center.x,center.y+10,37,12,"8b563b")
  h.dot(center.x,center.y+10,6,MILK)
 var end=Vector2(a.x,a.y) if a else Vector2(147,226)
 var elbow=Vector2(297+(end.x-298)*.34,132+maxf(0.,end.y-195)*.26)
 var base=Vector2(300,269)
 for pair in [[base,elbow],[elbow,end]]:
  var u=pair[0]
  var v=pair[1]
  h.line(u.x,u.y,v.x,v.y,INK,24)
  h.line(u.x,u.y,v.x,v.y,GOLD,17)
  h.line(u.x+4,u.y,v.x+4,v.y,RUST,4)
  h.dot(u.x,u.y,16,OAK)
  h.dot(u.x,u.y,8,INK)
 h.oval(end.x,end.y+6,29,20,INK)
 h.box(end.x-35,end.y-6,68,9,"6d7d75",3)
 if full:h.oval(end.x,end.y-5,26,14,OAK)
 h.dot(end.x,end.y,5,GOLD)
 tag(h,"Drag the bucket to the gold ring" if a else "Pier sandworks")
 h.text("Load %d of 3    /    %s"%[load_count+1,"Aim above the truck" if full else "Scoop the marked pile"] if a else "Three loads for the new breakwater",305,396,19,INK,539)

func figurine(h,i,x,y,s):
 var color=["de7756","b6a485","74c5ab","b56765","e17458","438d9c","62927e","d08155","dfa149","b6774a","f6be4f","c75e4c"][i]
 h.oval(x,y+16*s,24*s,5*s,"754d3638")
 if i<4:
  for side in [-1,1]:
   var edge=x+side*12*s
   if i==0:h.poly([Vector2(edge-6*s,y),Vector2(edge+6*s,y),Vector2(edge+side*6*s,y-20*s)],color)
   else:h.oval(edge,y+[-10,-3,-16,-12][i]*s,7*s,[6,12,11,7][i]*s,color)
  h.oval(x,y+8*s,13*s,11*s,color)
  h.oval(x,y-2*s,16*s,14*s,color)
  h.oval(x,y+3*s,11*s,7*s,MILK)
  for sign_x in [-1,1]:
   h.dot(x+sign_x*7*s,y-3*s,2.5*s,INK)
   h.dot(x+sign_x*7*s+.8*s,y-4*s,.85*s,MILK)
   h.dot(x+sign_x*10*s,y+2*s,2*s,CORAL)
  h.dot(x,y+2*s,2.3*s,INK)
  h.box(x-10*s,y+10*s,20*s,4*s,GOLD,2)
  return
 match i:
  4,6:
   h.box(x-14*s,y-12*s,27*s,16*s,TEAL,3)
   for j in 3:h.box(x+(-11+j*8)*s,y-9*s,5*s,8*s,MILK,2)
   h.box(x-15*s,y-15*s,21*s,4*s,RUST,2)
   if i==4:
    h.poly([Vector2(x-23*s,y),Vector2(x+23*s,y),Vector2(x+14*s,y+14*s),Vector2(x-15*s,y+14*s)],color)
    h.line(x-18*s,y+5*s,x+18*s,y+5*s,MILK,3*s)
   else:
    h.box(x-20*s,y-1*s,41*s,13*s,RUST,4)
    h.dot(x+17*s,y+2*s,4*s,GOLD)
    for j in 3:
     h.dot(x+(j-1)*13*s,y+12*s,6*s,INK)
     h.dot(x+(j-1)*13*s,y+12*s,3*s,GOLD)
  5:
   h.poly([Vector2(x-14*s,y),Vector2(x-24*s,y-10*s),Vector2(x-22*s,y+9*s)],TEAL)
   h.oval(x+3*s,y+2*s,19*s,14*s,color)
   h.oval(x+4*s,y+9*s,15*s,6*s,MINT)
   h.dot(x+14*s,y,2.5*s,INK)
   for j in 3:h.dot(x+(j-1)*7*s,y-(18+5*(j%2))*s,3*s,SKY)
  7:
   h.box(x-9*s,y-11*s,18*s,28*s,MILK,2)
   for j in 2:h.box(x-9*s,y+j*12*s,18*s,6*s,color)
   h.box(x-8*s,y-13*s,16*s,11*s,GOLD,2)
   h.poly([Vector2(x-14*s,y-12*s),Vector2(x,y-22*s),Vector2(x+14*s,y-12*s)],RUST)
  8:
   h.dot(x+13*s,y+3*s,10*s,color)
   h.dot(x+13*s,y+3*s,6*s,MILK)
   h.box(x-17*s,y-10*s,32*s,27*s,color,8)
   h.oval(x-s,y-9*s,16*s,6*s,FOAM)
   h.oval(x-s,y-9*s,12*s,4*s,RUST)
   h.dot(x-s,y+4*s,6*s,FOAM)
  9:
   h.box(x-19*s,y,38*s,15*s,color,5)
   h.oval(x,y,22*s,9*s,GOLD)
   for j in 3:h.dot(x+(j-1)*8*s,y-6*s,7*s,FOAM)
   h.dot(x,y-14*s,5*s,RUST)
  10,11:
   h.box(x-4*s,y-3*s,8*s,22*s,OAK,2)
   for j in 6:
    var u=Vector2.from_angle(TAU*j/6.)
    h.dot(x+u.x*10*s,y-6*s+u.y*10*s,8*s,color if j%2 else CORAL)
   h.dot(x,y-6*s,8*s,GOLD if i==10 else RUST)
   h.oval(x+6*s,y+13*s,8*s,4*s,PINE)

func machine(h):
 var d=h.data
 var n=int(d.prize) if d.prize>=0 else toy
 h.box(14,68,584,365,"f7dec0",19)
 for i in 17:h.box(23+i*34,74,17,352,"f4d1ad",6)
 h.oval(305,405,196,16,"c59a77")
 if n>=0:
  h.dot(306,246,126,"fdd78a")
  h.dot(306,246,109,MILK)
  for i in 12:
   var angle=TAU*i/12+h.time*.24
   h.dot(306+121*cos(angle),246+121*sin(angle),3+sin(angle*4),MILK)
  figurine(h,n,306,256+sin(h.time*2)*6,4.)
  tag(h,"New on the pier!" if d.prize>=0 else "From your shelf")
  h.text(TOYS[n],306,391,24,INK)
  return
 h.box(128,100,352,304,"ad4641",37)
 h.box(137,94,334,287,"d36555",29)
 h.box(150,113,309,153,TEAL,21)
 for i in 13:
  var x=188+(i*53)%257
  var y=238-(i/5)*41
  h.dot(x,y,23,INK)
  h.dot(x,y-1,21,["82bf9a","f4bf60","f19375","9ac6d9"][i%4])
  h.oval(x,y-7,20,14,MILK)
  h.dot(x-7,y-14,4,"ffffff")
 h.box(165,139,18,92,"ffffff6b",9)
 h.box(197,129,8,79,"ffffff6b",4)
 h.box(297,289,147,69,RUST,12)
 h.box(305,299,131,48,INK,10)
 h.text("2 tickets",371,323,19,MILK)
 h.dot(220,319,51,OAK)
 h.dot(220,316,46,GOLD)
 h.dot(220,316,36,FOAM)
 var joint=Vector2.from_angle(d.turns*TAU/3.)*31
 h.line(220-joint.x,316-joint.y,220+joint.x,316+joint.y,TEAL,16)
 h.dot(220+joint.x,316+joint.y,12,INK)
 h.dot(220+joint.x,316+joint.y,6,TEAL)
 h.box(275,371,138,24,RUST,9)
 for i in 3:h.dot(306+i*37,383,7,MINT if i<d.turns else "663c35")
 if d.shelf.size()<12:hot.append([Rect2(163,263,114,107),"spin",null])
 tag(h,"The pier collection   /   12 minis")

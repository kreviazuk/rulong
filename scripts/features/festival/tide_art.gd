extends RefCounted

static func beach(h,spots,selected):
 h.box(0,0,1000,450,"164959")
 h.box(0,0,740,450,"efcd95")
 for i in 81:
  var x=i*9.3
  var y=73+12*sin(i*.14+h.time*.9)+6*sin(i*.37)
  for layer in [[0,"fff2cb"],[-7,"9de2d3"],[-20,"65c7c7"],[-41,"35acbf"]]:
   h.box(x,0,minf(10,740-x),y+layer[0],layer[1])
 for j in 118:
  h.dot(6+posmod(j*67,719),96+posmod(j*j*11,342),1+j%3,["c6916880","fff4d270"][j%2])
 for i in spots.size():
  var s=spots[i]
  var x=s.pos.x
  var y=s.pos.y
  if i==selected:
   h.dot(x,y,50,"ffe569")
   h.dot(x,y,45,"fff8dc")
  if s.open:
   h.oval(x,y+8,33,16,"c8976e")
   h.oval(x,y+12,30,13,"e5b580")
   continue
  if s.id in [0,1,6]:
   h.oval(x,y+20,41,12,"a96d4c82")
   h.oval(x,y+3,36,26,"77665c")
   h.oval(x-4,y-5,32,22,"aa9680")
   h.oval(x-12,y-11,17,11,"c3af94")
   h.oval(x+24,y+14,17,12,"756457")
   h.oval(x+22,y+10,15,9,"b39879")
   for j in 3:h.dot(x+12+j*7,y-13-3*j+3*sin(h.time*3+i),3+j,"fffcdf")
  else:
   h.oval(x,y+4,46,29,"fff1cc")
   h.oval(x,y,44,29,"56b5b9")
   h.oval(x,y+3,41,25,"7ed7cb")
   var w=4*sin(i*4+h.time*2)
   h.oval(x+w,y,15,6,"268e99")
   h.poly([Vector2(x+w-9,y),Vector2(x+w-23,y-6),Vector2(x+w-23,y+6)],"268e99")
   h.line(x+13,y-12,x+27,y-12,"fffada",3)
   h.line(x-20,y+14,x-7,y+14,"fffada",2)
  if s.id>=5:
   var r=7+sin(h.time*3)*3
   h.dot(x+25,y-18,13,"ffbe45ad")
   h.line(x+25-r,y-18,x+25+r,y-18,"fff5c3",3)
   h.line(x+25,y-18-r,x+25,y-18+r,"fff5c3",3)

static func animal(h,i,x,y,s,direction,baby):
 var paint="ffcc49" if baby else ["e19a85","ee6944","ef7651","ff7838","3984d9","63599b","cf9fe3","ffbe36"][i]
 var light="ffffd8"
 var ink="163844"
 var side=direction*s
 h.oval(x,y+22*s,24*s,5*s,"18304446")
 if i in [0,6]:
  h.oval(x,y+7*s,29*s,14*s,paint)
  for j in 7:
   var v=Vector2.from_angle(-PI+.32+.415*j)*s
   h.line(x,y+12*s,x+v.x*23,y+v.y*26,paint,12*s)
   h.dot(x+v.x*23,y+v.y*26,6*s,paint)
   h.line(x,y+12*s,x+v.x*23,y+v.y*26,light,1.5*s)
  if i==6:
   h.dot(x,y+2*s,13*s,"fff5fa")
   h.dot(x-5*s,y-2*s,4*s,"ffffff")
  else:h.oval(x,y+11*s,14*s,4*s,paint)
  return
 if i==2:
  for j in 5:
   var v=Vector2.from_angle(j*TAU/5-1.57)*s
   h.line(x,y,x+v.x*24,y+v.y*24,paint,14*s)
   h.dot(x+v.x*24,y+v.y*24,7*s,paint)
   h.dot(x+v.x*21,y+v.y*21,2*s,light)
  h.dot(x,y,17*s,paint)
 elif i==1:
  h.dot(x-8*s,y-7*s,21*s,"965740")
  for radius in [15,10,5]:h.dot(x-8*s,y-7*s,radius*s,"e3a367" if radius!=10 else "ad664c")
  h.oval(x,y+6*s,22*s,14*s,paint)
  for sign_ in [-1,1]:
   for j in 3:h.line(x+sign_*11*s,y+4*s,x+sign_*(20+j*5)*s,y+(20-j*4)*s,paint,4*s)
   h.dot(x+sign_*26*s,y-2*s,9*s,paint)
 elif i==7:
  h.oval(x-3*side,y+7*s,11*s,17*s,paint)
  h.dot(x,y-10*s,14*s,paint)
  h.line(x,y-9*s,x+side*22,y-7*s,paint,8*s)
  h.dot(x-13*side,y+20*s,8*s,paint)
  h.dot(x-13*side,y+20*s,3*s,ink)
  h.dot(x+3*side,y-12*s,3*s,ink)
  return
 else:
  h.poly([Vector2(x-16*side,y),Vector2(x-38*side,y-17*s),Vector2(x-38*side,y+17*s)],"ffc654" if i==4 else paint)
  h.oval(x-2*side,y-11*s,14*s,11*s,paint)
  h.oval(x,y,29*s,19*s,paint)
  if i==3:
   for a in [-13,6]:h.oval(x+a*side,y,4*s,17*s,light)
  if i==4:
   h.oval(x-5*side,y-4*s,18*s,9*s,"223859")
   h.oval(x-5*side,y-4*s,10*s,5*s,paint)
  if i==5:
   h.line(x,y-14*s,x+18*side,y-30*s,paint,3*s)
   h.dot(x+18*side,y-30*s,11*s,"ffe36340")
   h.dot(x+18*side,y-30*s,6*s,light)
  h.dot(x+16*side,y-3*s,4.5*s,ink)
  h.dot(x+17*side,y-4*s,1.6*s,light)
  return
 for sign_ in [-1,1]:h.dot(x+sign_*7*s,y,3*s,ink)

static func at(h,i,bite):
 var x=[87,259,559,163,420,621,433,290][i]
 var y=[322,302,330,183,164,94,342,91][i]
 var speed=.52+i*.083
 var p=Vector2(x+sin(i+h.time*speed)*(68 if i in [3,4,5,7] else 12),y+9*sin(i*4+h.time*1.7))
 var t=clampf((h.time-bite)/2.8,0.,1.)
 return p.lerp(Vector2(374,171)+Vector2.from_angle(i*TAU/8)*96,sin(PI*t)*.84)

static func tank(h,d,decor,bite,shine):
 var theme=int(d.theme)
 h.box(0,0,1000,450,"14394c")
 var top=Color(["4bbdc9","5bb89e","385883"][theme])
 for i in 36:h.box(0,i*11,740,11,top.lerp(Color("123354"),i/36.))
 for j in 5:
  var x=120+123*j+15*sin(h.time*.45+j)
  h.poly([Vector2(x,0),Vector2(x+50,0),Vector2(x-55,380),Vector2(x-120,380)],"bcfdff0a")
 for j in 34:
  var x=18+posmod(j*107,694)
  var y=385-fposmod(h.time*(12+j%8)+j*77,384)
  h.dot(x,y,2+j%5,"ccffff55")
  h.dot(x-1,y-1,1,"e7ffff")
 h.box(0,351,740,39,"bf9470")
 for j in 36:h.oval(13+20*j,365,24,10+j%7,"ecc895")
 for j in 20:
  var x=25+posmod(j*139,686)
  var base=Vector2(x,358)
  var tint=["ed8a85","58c79a","ae9fe1"][theme] if j%2 else "349b90"
  for k in 5+j%6:
   var tip=base+Vector2(4*sin(k*.75+j+h.time),-8)
   h.line(base.x,base.y,tip.x,tip.y,tint,9)
   h.dot(tip.x,tip.y,5,tint)
   base=tip
 var m=decor
 h.line(m.x,m.y,m.x,m.y-65,"704640",6)
 h.poly([m+Vector2(3,-60),m+Vector2(33,-18),m+Vector2(3,-18)],"eed7b6")
 h.poly([m+Vector2(-46,-13),m+Vector2(46,-13),m+Vector2(26,18),m+Vector2(-25,18)],"995840")
 h.line(m.x-45,m.y-12,m.x+44,m.y-12,"df9d61",6)
 for j in 3:h.dot(m.x-22+j*22,m.y,5,"402f37")
 for i in 8:
  if d.counts[i]==0:continue
  var p=at(h,i,bite)
  var turn=1 if cos(i+h.time*(.52+i*.083))>=0 else -1
  animal(h,i,p.x,p.y,1.,turn,false)
  if d.counts[i]>=2 and d.meals>=3:animal(h,i,p.x-42*turn,p.y+13,.49,turn,true)
 if h.time-bite<2.2:
  for j in 13:h.dot(317+posmod(j*89,130),10+(h.time-bite)*(64+j*4),3,"ffde88")
 if h.time-shine<2.:
  for j in 15:h.text("★",75+j*41,145+j%3*20-(h.time-shine)*54,20,"ffdf86")
 h.text("My underwater home",104,33,22,"fffadd")

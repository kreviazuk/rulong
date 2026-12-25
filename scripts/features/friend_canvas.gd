extends RefCounted

# The same little bay in three palettes, sampled from the flowers and bow.
const SKY=["91c8e2","ffa361","f59996"]
const HAZE=["fffbe6","fff1ac","ffebcb"]
const SEA=["438ec0","3e9596","887fa8"]
const PETALS=["fffdf1","ffcd34","ff98ab"]
const BOW=["336bb0","e8921c","bd3447"]
const CREAM=Color("fff8d5")
const ROCK=Color("404865")

static func poly(c,coords,color):
 var p=PackedVector2Array()
 for i in range(0,coords.size(),2):p.append(Vector2(coords[i],coords[i+1]))
 c.draw_colored_polygon(p,color)

static func hill(c,x,y,r,ink):
 c.draw_circle(Vector2(x,y),r,ink,true,-1,true)

static func paint(g,x,y,index,k=1.):
 var c=g.ui
 var o=g.origin+Vector2(x,y)
 c.draw_set_transform(o,0,Vector2.ONE*k)
 var sky=Color(SKY[index])
 var haze=Color(HAZE[index])
 var sea=Color(SEA[index])
 var bow=Color(BOW[index])
 for i in 34:
  c.draw_rect(Rect2(0,i*4,516,5),sky.lerp(haze,i/34.))
 hill(c,156,79,42,Color("fff6c54c"))
 hill(c,156,79,33,CREAM)
 for cloud in [[42,55],[211,73],[339,30]]:
  var p=Vector2(cloud[0],cloud[1])
  for d in [[0,0,7],[11,-3,10],[26,0,6],[40,2,4]]:
   hill(c,p.x+d[0],p.y+d[1],d[2],Color("fff7e897"))
  c.draw_line(p+Vector2(-18,5),p+Vector2(58,5),Color("fff8d6c0"),3,true)
 poly(c,[0,93,40,101,103,128,185,122,241,105,285,114,361,87,441,98,516,75,516,140,0,140],sky.darkened(.17))
 c.draw_rect(Rect2(0,135,516,116),sea)
 for i in 67:
  var px=9+(i*91)%451
  var py=140+(i*29)%86
  var a=Vector2(px,py)
  c.draw_line(a,a+Vector2(8+i%20,0),Color("fffde96b"),1+i%2,true)
 for i in 14:
  var dx=sin(i*1.4)*12.
  var w=29-i
  c.draw_line(Vector2(156+dx-w,138+i*5),Vector2(156+dx+w,138+i*5),haze,3,true)
 poly(c,[0,110,54,111,123,136,91,145,0,147],Color("456765"))
 poly(c,[277,164,314,132,365,120,409,85,496,95,516,104,516,170],ROCK)
 poly(c,[291,152,327,126,364,113,407,81,474,83,516,99,516,131,440,111,365,126],Color("49816d"))
 for t in [313,339,367,471,497]:
  var h=132-(t-313)*.22
  poly(c,[t-9,h,t,h-24,t+10,h],Color("2b5e55"))
 for t in [12,44,74,337,369,453]:
  var h=114 if t<100 else (98 if t>400 else 121)
  c.draw_rect(Rect2(t,h-17,24,18),CREAM)
  poly(c,[t-4,h-16,t+10,h-28,t+28,h-16],bow)
  c.draw_rect(Rect2(t+9,h-12,6,13),ROCK)
 poly(c,[391,102,402,36,422,36,433,102],CREAM)
 poly(c,[397,66,400,50,424,50,426,66],bow)
 c.draw_rect(Rect2(396,24,32,16),ROCK)
 c.draw_rect(Rect2(400,27,24,10),haze)
 poly(c,[391,25,412,9,433,25],bow)
 c.draw_line(Vector2(390,41),Vector2(434,41),ROCK,4)
 c.draw_rect(Rect2(408,84,8,18),ROCK)
 c.draw_line(Vector2(228,110),Vector2(228,184),ROCK,3)
 poly(c,[223,122,223,174,183,174],CREAM)
 poly(c,[233,115,264,172,233,172],Color("fffbea"))
 poly(c,[179,179,270,179,252,192,192,192],bow)
 c.draw_line(Vector2(176,193),Vector2(285,193),CREAM,2)
 for pos in [Vector2(257,45),Vector2(281,38),Vector2(296,56)]:
  c.draw_polyline(PackedVector2Array([pos-Vector2(9,4),pos,pos+Vector2(8,-5)]),ROCK,2.1,true)
 poly(c,[0,160,90,197,164,227,273,219,375,188,516,151,516,258,0,258],Color("245659"))
 poly(c,[0,188,85,219,244,240,405,207,516,176,516,258,0,258],Color("4e8860"))
 for i in 40:
  var u=11+(i*29)%489
  var v=249-absf(u-258)*.20+i%4
  hill(c,u,v-5-(i*23)%15,2+i%3,Color(PETALS[index]))
 for i in 14:
  var u=27+35*i
  var v=230-absf(u-258)*.20+sin(i*3.9)*10
  c.draw_set_transform(o+Vector2(u,v)*k,0,Vector2.ONE*k)
  c.draw_line(Vector2(0,0),Vector2(0,256-v),Color("9eb658"),3,true)
  poly(c,[0,21,13,11,16,11,11,21,0,24],Color("abd265"))
  var petals=Color(PETALS[index])
  if index==2:
   poly(c,[-13,-12,-5,-5,0,-16,6,-4,14,-10,10,7,0,14,-9,8],petals)
   poly(c,[-13,-12,6,11,0,14,-9,8],bow)
  else:
   for j in 10:
    var p=Vector2.from_angle(j*TAU/10.)*(10+i%4)
    hill(c,p.x,p.y,5+i%3,petals)
   hill(c,0,0,7+index*2,Color("754031") if index else Color("ffa520"))
   hill(c,-2,-2,2,haze)
 c.draw_set_transform(o,0,Vector2.ONE*k)
 c.draw_rect(Rect2(0,0,516,258),Color("42234447"),false,3)
 c.draw_line(Vector2(476,235),Vector2(495,229),CREAM,2,true)
 c.draw_line(Vector2(482,225),Vector2(487,241),CREAM,2,true)
 c.draw_set_transform(Vector2.ZERO)

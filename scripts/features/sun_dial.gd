extends RefCounted

# The gold tips, blue bands and turquoise lozenges match the courtyard pillars.
const NAVY=Color("123e51")
const TEAL=Color("168783")
const BRONZE=Color("93552f")
const SAND=Color("ffd592")
const LIGHT=Color("fff2be")
const GOLD=Color("ffbe31")
const AMBER=Color("e47a27")
const SHADE=Color("48252140")
const O=Vector2.ZERO

static func draw(g,center:Vector2,left:float,right:float):
 var c=g.ui
 c.draw_set_transform(center)
 c.draw_rect(Rect2(-54,-15,108,34),BRONZE)
 c.draw_rect(Rect2(-54,-15,108,29),SAND)
 c.draw_rect(Rect2(-54,-9,108,18),NAVY)
 for i in 2:
  var hand=1 if i==0 else -1
  var here=center-Vector2(131*hand,0)
  var turn=left if i==0 else right
  var aligned=is_zero_approx(wrapf(turn,-2.,2.))
  c.draw_set_transform(here,0.,Vector2(hand,1))
  _pillar(c)
  _rim(c)
  c.draw_set_transform(here,turn*PI*.5,Vector2(hand,1))
  _face(c,aligned)
  c.draw_set_transform(here,0.,Vector2(hand,1))
  _link(c,aligned)
 c.draw_set_transform(center)
 c.draw_circle(Vector2(0,3),34,BRONZE,true,-1,true)
 c.draw_circle(O,34,LIGHT,true,-1,true)
 c.draw_circle(O,32,GOLD,true,-1,true)
 c.draw_circle(O,29,NAVY,true,-1,true)
 for i in 2:
  c.draw_set_transform(center,0.,Vector2(1 if i==0 else -1,1))
  var aligned=is_zero_approx(wrapf(left if i==0 else right,-2.,2.))
  _half(c,aligned)
 c.draw_set_transform(O)

static func _fill(c,points,tint):
 c.draw_colored_polygon(PackedVector2Array(points),tint)

static func _pillar(c):
 c.draw_line(Vector2(-151,141),Vector2(76,141),SHADE,7,true)
 _fill(c,[Vector2(-44,-108),Vector2(44,-108),Vector2(69,110),Vector2(-69,110)],SAND)
 _fill(c,[Vector2(-44,-108),Vector2(-23,-108),Vector2(-44,111),Vector2(-69,111)],Color("dfa05d"))
 _fill(c,[Vector2(-44,-108),Vector2(0,-146),Vector2(44,-108)],GOLD)
 _fill(c,[Vector2(-44,-108),Vector2(0,-146),Vector2(-21,-108)],AMBER)
 _fill(c,[Vector2(-4,-142),Vector2(0,-146),Vector2(17,-131)],LIGHT)
 c.draw_rect(Rect2(-45,-109,90,8),NAVY)
 c.draw_rect(Rect2(-47,-98,94,6),TEAL)
 for z in [[69,101,8,TEAL],[73,109,6,LIGHT],[77,115,13,NAVY],[84,128,6,SAND],[84,134,6,BRONZE]]:
  c.draw_rect(Rect2(-z[0],z[1],2*z[0],z[2]),z[3])
 for i in range(-3,4):
  var p=Vector2(i*19,121)
  _fill(c,[p+Vector2(-6,0),p+Vector2(0,-5),p+Vector2(6,0),p+Vector2(0,5)],GOLD if i%2==0 else TEAL)
 var root=Vector2(-105,132)
 for leaf in [[-52,-23],[-36,-58],[-13,-73],[5,-48],[22,-30]]:
  var tip=Vector2(leaf[0],leaf[1])
  var side=tip.orthogonal().normalized()*9.
  var mid=root+tip*.53
  _fill(c,[root,mid-side,root+tip,mid+side],TEAL)
  _fill(c,[root,mid-side,root+tip],NAVY)
 for stone in [[-102,139,21],[-133,141,12],[-156,138,5]]:
  var p=Vector2(stone[0],stone[1])
  var d=Vector2.RIGHT*stone[2]
  var top=p-Vector2(0,stone[2]*.72)
  _fill(c,[p-d,p-d*.8+Vector2(0,-5),top,p+d*.71+Vector2(0,-5),p+d],Color("d69356"))
  _fill(c,[p-d,p-d*.8+Vector2(0,-5),top,p-d*.3],SAND)

static func _rim(c):
 c.draw_circle(Vector2(0,7),112,SHADE,true,-1,true)
 c.draw_circle(Vector2(0,4),110,BRONZE,true,-1,true)
 c.draw_circle(O,110,LIGHT,true,-1,true)
 c.draw_circle(O,107,BRONZE,true,-1,true)
 for i in 20:
  var a=i*PI/10.
  c.draw_arc(O,99,a-.145,a+.145,10,SAND if i%2==0 else Color("efb771"),14,true)
  var u=Vector2.from_angle(a)
  var p=u*99.
  var v=u.orthogonal()*7.
  _fill(c,[p-u*5.,p-v,p+u*5.,p+v],TEAL if i%2==0 else NAVY)
 c.draw_circle(O,91,NAVY,true,-1,true)
 c.draw_circle(O,87,GOLD,true,-1,true)
 c.draw_circle(O,84,Color("0d2d3a"),true,-1,true)
 c.draw_circle(Vector2(0,2),81,Color("19586a"),true,-1,true)
 c.draw_arc(O,78,0.,TAU,96,Color("53948d"),1.6,true)

static func _face(c,aligned):
 for i in 9:
  var axis=Vector2.from_angle(PI*.5+PI*(i+.5)/9.)
  var side=axis.orthogonal()*7.
  var tip=axis*(74. if i%2==0 else 63.)
  var p=axis*49.
  _fill(c,[p-side,tip,p+side,p-axis*3.],GOLD)
  _fill(c,[p-side,tip,p],LIGHT)
  _fill(c,[p+side,tip,p],AMBER)
  if i%2:c.draw_circle(axis*71.,2.4,GOLD,true,-1,true)
 c.draw_arc(O,44,PI*.5,PI*1.5,48,AMBER,4,true)
 c.draw_arc(O,39,PI*.5,PI*1.5,48,LIGHT,3,true)
 c.draw_arc(O,28,PI*.5,PI*1.5,48,GOLD,16,true)
 c.draw_arc(O,18,PI*.5,PI*1.5,42,AMBER,3,true)
 c.draw_arc(O,8,PI*.5,PI*1.5,34,LIGHT if aligned else GOLD,16,true)
 c.draw_line(Vector2(0,-47),Vector2(0,47),LIGHT,3,true)
 for y in [-14,14]:
  c.draw_polyline(PackedVector2Array([Vector2(0,y),Vector2(26,y),Vector2(40,0)]),Color("4da696"),3,true)
 c.draw_line(O,Vector2(81,0),LIGHT if aligned else GOLD,5,true)
 _fill(c,[Vector2(47,0),Vector2(58,-10),Vector2(69,0),Vector2(58,10)],GOLD)
 c.draw_circle(Vector2(58,0),4,LIGHT if aligned else AMBER,true,-1,true)

static func _link(c,aligned):
 c.draw_line(Vector2(81,0),Vector2(107,0),NAVY,15,true)
 c.draw_line(Vector2(81,0),Vector2(107,0),LIGHT if aligned else Color("40767a"),5,true)

static func _half(c,aligned):
 var tone=GOLD if aligned else Color("36727b")
 c.draw_arc(O,6,PI*.5,PI*1.5,20,tone,12,true)
 for i in 6:
  var u=Vector2.from_angle(PI*.5+PI*(i+.5)/6.)
  var v=u.orthogonal()*3.5
  _fill(c,[u*14.-v,u*25.,u*14.+v],LIGHT if aligned else tone)

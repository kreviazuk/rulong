extends RefCounted

const Table=preload("res://scripts/features/pool_table.gd")
const IVORY=Color("fffce9")
const PAINT=[IVORY,Color("ffcb30"),Color("3271ed"),Color("fc4a46"),Color("994de1"),
 Color("ff882e"),Color("15b982"),Color("b52252"),Color("192133")]
const BRASS=Color("efb669")

static func dot(g,p,r,c):
 g.ui.draw_circle(p,r,c,true,-1,true)

static func ball(g,p,r,n):
 var color=PAINT[n if n<=8 else n-8]
 dot(g,p+Vector2(.09,.23)*r,r*1.03,Color("00232178"))
 dot(g,p,r,IVORY if n>8 else color)
 if n>8:
  var stripe=PackedVector2Array()
  for a in [0.,PI]:
   for j in 11:stripe.append(p+Vector2.from_angle(a+.14*(j-5))*r)
  g.ui.draw_colored_polygon(stripe,color)
 g.ui.draw_arc(p,r*.89,-.22,PI-.45,16,Color("34182e4a"),r*.22,true)
 g.ui.draw_arc(p,r*.84,PI,TAU-.44,16,Color("ffffff41"),r*.25,true)
 if n>0:
  dot(g,p,r*.56,IVORY)
  g.txt(n,p.x-g.origin.x,p.y-g.origin.y,maxi(9,roundi(r*(.88 if n>9 else 1.05))),PAINT[8],1,2*r)
 dot(g,p-Vector2(.43,.55)*r,r*.14,Color("ffffffdb"))

static func rail(g,box):
 var a=box.position
 var b=box.end
 var mid=box.get_center()
 var scale=box.size.x/Table.SIZE.x
 g.card(box.grow(27),Color("4a2630"),24,8,BRASS,2)
 g.card(box.grow(23),Color("ac5534"),21,0,Color("ed9859"),2)
 g.card(box.grow(13),Color("0d5146"),12,0,Color("59252b"),3)
 g.card(box.grow(8),Color("22876b"),10,0,Color("439d75"),1)
 g.ui.draw_rect(box.grow(1),Color("114b49"))
 # A soft pool of overhead light on the baize.
 var corners=[a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]
 var colors=PackedColorArray([Color("2ca881"),Color("137760"),Color("137760")])
 for i in 4:g.ui.draw_polygon(PackedVector2Array([mid,corners[i],corners[(i+1)%4]]),colors)
 for i in 3:
  var offset=Vector2(1,1)*(i+1)
  g.ui.draw_rect(Rect2(a+offset,box.size-2*offset),Color("002d3524"),false,2)
 var x=a.x+box.size.x*.25
 g.ui.draw_line(Vector2(x,a.y),Vector2(x,b.y),Color("fff3c641"),1.3,true)
 for side in [-1.,1.]:
  dot(g,mid+Vector2(box.size.x*.25*side,0),2.6,Color("fff3c660"))
  var edge=mid+side*(box.size*.5+Vector2(17.5,17.5))
  for i in range(1,8):
   if i==4:continue
   dot(g,Vector2(a.x+box.size.x*i/8.,edge.y),2.2,IVORY)
  for i in range(1,4):dot(g,Vector2(edge.x,a.y+box.size.y*i/4.),2.2,IVORY)
 for pocket in Table.POCKETS:
  var p=a+pocket*scale
  var radius=Table.POCKET_R*scale
  dot(g,p,radius,BRASS)
  dot(g,p,radius-1.6,Color("43232a"))
  dot(g,p,radius-4.,Color("0c1a23"))
  g.ui.draw_arc(p,radius-4.,.2,2.94,24,Color("916141"),2.,true)

static func ray_end(bounds,p,d,length):
 for i in 2:
  if absf(d[i])<.0001:continue
  var limit=bounds.end[i] if d[i]>0 else bounds.position[i]
  length=minf(length,(limit-p[i])/d[i])
 return p+d*length

static func cue(g,f,box,scale):
 var game=f.game
 var t=game.table
 var axis=f.aim
 var r=Table.R*scale
 var p=box.position+t.pos[0]*scale
 var hit=t.trace(axis)
 var ghost=box.position+hit.point*scale
 var color=Color("ff9276") if hit.ball>0 and hit.ball not in game.legal_targets() else Color("fffadc")
 if p.distance_to(ghost)>r*2:
  g.ui.draw_dashed_line(p+axis*r,ghost-axis*r,color,1.6,6.,true,true)
 g.ui.draw_circle(ghost,r,Color(color,.84),false,1.7,true)
 if hit.ball>0:
  var q=box.position+t.pos[hit.ball]*scale
  # The object path stops at the next collision, even on a packed break.
  var path=t.trace(ghost.direction_to(q),hit.ball)
  var end=q+((path.point-t.pos[hit.ball])*scale).limit_length(100.)
  if end.distance_to(q)>r:
   g.ui.draw_line(q,end,Color(color,.85),2.,true)
   dot(g,end,2.6,color)
 # Pull back the tip on the opponent's windup and keep it inside the frame.
 var pull=f.power*14.
 if game.turn==1:pull*=sin(clampf(f.wait/.8,0.,1.)*PI)
 var tip=p-axis*(r+5.+pull)
 var butt=ray_end(box.grow_individual(100.,28.,38.,28.),p,-axis,241.)
 if (tip-butt).dot(axis)<12.:return
 var shift=Vector2(1,4)
 g.ui.draw_line(tip+shift,butt+shift,Color("00162255"),7.,true)
 g.ui.draw_line(tip,butt,Color("874125"),6.,true)
 g.ui.draw_line(tip,butt,Color("f9ce86"),4.3,true)
 g.ui.draw_line(butt,butt.lerp(tip,.27),Color("622c30"),8,true)
 g.ui.draw_line(butt.lerp(tip,.24),butt.lerp(tip,.27),BRASS,8,true)
 g.ui.draw_line(tip,tip-axis*8.,IVORY,5.,true)
 g.ui.draw_line(tip,tip-axis*3.,Color("76e4ea"),5.,true)

static func draw(g,f,box):
 var scale=box.size.x/Table.SIZE.x
 var r=Table.R*scale
 var t=f.game.table
 rail(g,box)
 if not t.moving:
  if f.game.hand:
   var p=box.position+f.spot*scale
   var color=g.GOLD if t.can_place(f.spot) else Color("ff644e")
   g.ui.draw_circle(p,r+5.,color,false,2.5,true)
   if t.can_place(f.spot):ball(g,p,r,0)
  else:cue(g,f,box,scale)
 for n in 16:
  if t.sunk[n] or (n==0 and f.game.hand):continue
  ball(g,box.position+t.pos[n]*scale,r,n)

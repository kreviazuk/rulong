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

static func draw(g,f,box):
 var scale=box.size.x/Table.SIZE.x
 var r=Table.R*scale
 var t=f.game.table
 f.stage.draw(g,f,box,f.UI.Art)
 if not t.moving:
  if f.game.hand:
   var p=box.position+f.spot*scale
   var color=g.GOLD if t.can_place(f.spot) else Color("ff644e")
   g.ui.draw_circle(p,r+5.,color,false,2.5,true)
  else:cue(g,f,box,scale)
 # Upright number badges stay readable as the 3D striped balls roll.
 for n in range(1,16):
  if t.sunk[n]:continue
  var p=box.position+t.pos[n]*scale
  dot(g,p,r*.57,IVORY)
  g.txt(n,p.x-g.origin.x,p.y-g.origin.y,maxi(9,roundi(r*(.88 if n>9 else 1.05))),PAINT[8],1,r*2)

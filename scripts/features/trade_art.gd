extends RefCounted

const INK="344656"
const CREAM="fff5d9"
const GOLD="f8b54f"
const CORAL="eb5e59"
const TEAL="259f92"
const LEAF="579c6a"
const SHADE="643b312d"
const WHITE="fffdf5"
const STEAM="569d9b"
const CINNAMON="b06639"

# Paper, rim and ink for the seven shop stamps. The artwork uses a 100-unit radius.
const PALETTES={
 0:["ffe5cb","d98865","743d38"],
 2:["e6f4d8","8bba7f","365d49"],
 4:["ffefc2","e2a14f","84472b"],
 7:["d8f3ee","6bb5af","235767"],
 10:["ffe1de","e69792","803e4c"],
 11:["ffebd6","e59569","773e35"],
 15:["dfefff","80aed5","365484"],
}

static func draw(canvas:Control,npc:int,center:Vector2,radius:float)->void:
 if canvas==null or radius<=0. or not PALETTES.has(npc):return
 var brush:=Brush.new(canvas,center,radius)
 var tones=PALETTES[npc]
 var rim=Color(tones[1])
 brush.circle(Vector2.ZERO,97.,Color(tones[0]))
 brush.circle(Vector2.ZERO,92.,Color("fffbee"),10.)
 brush.circle(Vector2.ZERO,97.,Color(tones[2]),4.6)
 brush.circle(Vector2.ZERO,86.,rim,2.)
 if radius>=31.:
  for i in 24:
   brush.circle(Vector2.from_angle(TAU*i/24.)*91.,2.1,rim)
 brush.resize(1.035 if npc==7 else 1.11)
 match npc:
  0:_coffee(brush)
  2:_bag(brush)
  4:_bread(brush)
  7:_bike(brush)
  10:_flowers(brush)
  11:_dinner(brush)
  15:_cards(brush)

# Map geometry to screen units before drawing so antialiasing stays one pixel
# wide even at pocket size, without changing the caller's canvas transform.
class Brush:
 var canvas:Control
 var xf:Transform2D
 var scale:float
 var weight:float

 func _init(c:Control,center:Vector2,radius:float):
  canvas=c
  scale=radius*.01
  xf=Transform2D(0.,Vector2.ONE*scale,0.,center)
  weight=scale

 func resize(factor:float):
  scale*=factor
  xf=Transform2D(0.,Vector2.ONE*scale,0.,xf.origin)
  weight=scale*clampf(.68+scale*.4,.79,1.)

 func circle(p:Vector2,r:float,col:Color,w:float=0.):
  canvas.draw_circle(xf*p,r*scale,col,w<=0.,w*weight if w>0. else -1.,true)

 func stroke(p:PackedVector2Array,col:Color,w:float):
  canvas.draw_polyline(xf*p,col,w*weight,true)

 func fill(p:PackedVector2Array,col:Color):
  canvas.draw_colored_polygon(xf*p,col)

static func _points(a:Array)->PackedVector2Array:
 var p:=PackedVector2Array()
 for i in range(0,a.size(),2):p.append(Vector2(a[i],a[i+1]))
 return p

static func _paint(c:Brush,p:PackedVector2Array,fill:String,ink:String,w:float):
 if not fill.is_empty():c.fill(p,Color(fill))
 if not ink.is_empty() and w>0.:
  p.append(p[0])
  c.stroke(p,Color(ink),w)

static func _poly(c:Brush,a:Array,fill:String,ink:String="",w:float=4.5):
 _paint(c,_points(a),fill,ink,w)

static func _stroke(c:Brush,p:PackedVector2Array,ink:String,w:float):
 var color:=Color(ink)
 c.stroke(p,color,w)
 c.circle(p[0],w*.5,color)
 c.circle(p[-1],w*.5,color)

static func _line(c:Brush,a:Array,ink:String,w:float=4.5):
 _stroke(c,_points(a),ink,w)

static func _oval(c:Brush,x:float,y:float,rx:float,ry:float,fill:String,ink:String="",w:float=4.5,angle:float=0.):
 var center:=Vector2(x,y)
 if rx==ry:
  if not fill.is_empty():c.circle(center,rx,Color(fill))
  if not ink.is_empty() and w>0.:c.circle(center,rx,Color(ink),w)
  return
 var xf:=Transform2D(deg_to_rad(angle),Vector2(rx,ry),0.,center)
 var count:=32 if maxf(rx,ry)>23. else 18
 var p:=PackedVector2Array()
 for i in count:p.append(xf*Vector2.from_angle(TAU*i/count))
 _paint(c,p,fill,ink,w)

static func _arc(c:Brush,x:float,y:float,rx:float,ry:float,start:float,end:float,ink:String,w:float=4.5):
 var p:=PackedVector2Array()
 var count:=maxi(8,ceili(absf(end-start)/10.))
 for i in count+1:
  var angle:=lerpf(start,end,float(i)/count)
  p.append(Vector2(x,y)+Vector2.from_angle(deg_to_rad(angle))*Vector2(rx,ry))
 _stroke(c,p,ink,w)

static func _curve(c:Brush,a:Array,ink:String,w:float=4.5):
 var b:=_points(a)
 var p:=PackedVector2Array()
 for i in 17:p.append(b[0].bezier_interpolate(b[1],b[2],b[3],i/16.))
 _stroke(c,p,ink,w)

static func _gleam(c:Brush,x:float,y:float,r:float,tint:String):
 _poly(c,[x-r,y,x-r*.26,y-r*.3,x,y-r*1.22,x+r*.26,y-r*.3,
  x+r,y,x+r*.26,y+r*.3,x,y+r*1.22,x-r*.26,y+r*.3],tint)

static func _bloom(c:Brush,x:float,y:float,r:float,petals:String,edge:String):
 var points:=PackedVector2Array()
 for i in 40:
  var angle:=i*TAU/40.
  points.append(Vector2(x,y)+Vector2.from_angle(angle)*r*(.84+.16*cos(angle*5.+1.3)))
 _paint(c,points,petals,edge,2.7)
 _oval(c,x,y,r*.34,r*.34,GOLD,"b66839",1.8)

static func _coffee(c:Brush):
 var cream_shd="e7d6b5"
 var latte="a96c42"
 var espresso="6e3f24"
 _oval(c,2,40,61,21,SHADE)
 _oval(c,0,33,61,23,cream_shd,INK,4.5)
 _oval(c,0,30,59,21,CREAM,INK,4.5)
 _oval(c,0,31,34,12,SHADE)
 _arc(c,0,30,50,16,18,162,TEAL,3.5)
 _curve(c,[38,-2,67,-6,65,25,35,22],INK,14)
 _curve(c,[38,-2,67,-6,65,25,35,22],CREAM,6.5)
 _curve(c,[44,-2,60,-1,60,12,48,17],WHITE,2.5)
 _poly(c,[-42,-8,-41,5,-36,18,-27,28,-14,33,0,34,14,33,27,28,36,18,41,5,42,-8],CREAM,INK,4.5)
 _poly(c,[14,8,28,4,39,-4,38,7,33,18,25,27,13,31,2,32,12,22],cream_shd)
 _curve(c,[-38,8,-15,20,15,20,38,8],TEAL,5.5)
 _curve(c,[-31,3,-29,14,-24,21,-18,25],WHITE,4.5)
 _oval(c,0,-8,42,19,CREAM,INK,4.5)
 _oval(c,0,-7,36,14.5,latte,espresso,3)
 _arc(c,0,-7,32,11.5,200,340,espresso,4.5)
 _oval(c,-9,-10.3,10.7,7,WHITE,"",0,22)
 _oval(c,9,-10.3,10.7,7,WHITE,"",0,-22)
 _poly(c,[-18,-8,0,-11,18,-8,11,-2,0,4,-11,-2],WHITE)
 _arc(c,0,-8,40,17.5,22,75,WHITE,3)
 _curve(c,[-10,-35,-25,-46,-1,-49,-12,-62],STEAM,5)
 _curve(c,[11,-36,-3,-47,22,-51,9,-69],STEAM,5)
 _gleam(c,-36,-39,9,"dd894c")
 _gleam(c,32,-45,7,WHITE)

static func _bread(c:Brush):
 var crust="d98d3c"
 var roll_gold="e7a446"
 var gold_hi="f8c86c"
 _oval(c,-4,6,64,22,SHADE,"",0,-36)
 _oval(c,28,37,27,16,SHADE)
 _oval(c,-4,-4,65,23,crust,INK,4.5,-36)
 _curve(c,[-41,32,-12,18,18,-3,42,-27],CINNAMON,10)
 _curve(c,[-44,14,-20,-8,8,-28,34,-42],gold_hi,8)
 _oval(c,-31,15,12,4.5,CREAM,"",0,-10)
 _curve(c,[-42,18,-34,13,-28,12,-20,13],"975232",2.7)
 _oval(c,-13,2,13,4.8,CREAM,"",0,-10)
 _curve(c,[-25,5,-16,0,-10,-1,-1,0],"975232",2.7)
 _oval(c,5,-11,13,4.8,CREAM,"",0,-10)
 _curve(c,[-7,-8,2,-13,8,-14,17,-13],"975232",2.7)
 _oval(c,23,-24,11.5,4.2,CREAM,"",0,-10)
 _curve(c,[12,-21,20,-26,25,-27,33,-26],"975232",2.7)
 _oval(c,-45,23,3.5,2.5,WHITE,"",0,-30)
 _oval(c,36,-32,3.5,2.5,WHITE,"",0,-30)
 _oval(c,26,27,26,21,roll_gold,INK,4.5)
 _arc(c,26,27,21,16,18,158,CINNAMON,6.5)
 _arc(c,26,27,19,14,205,290,gold_hi,5.5)
 _oval(c,25,23,11,3.8,CREAM,"",0,28)
 _oval(c,25,23,11,3.8,CREAM,"",0,-28)
 _curve(c,[15,19,22,21,28,24,35,28],"975232",2.5)
 _curve(c,[16,28,22,24,28,21,34,18],"975232",2.5)
 _gleam(c,-40,-28,10,"e38a34")
 _gleam(c,-17,-49,6,"e38a34")

static func _dinner(c:Brush):
 var turq_dk="1a786e"
 var turq_hi="60c4b7"
 var stew="e17737"
 var stew_dk="96421d"
 var leaf_hi="77ba86"
 _oval(c,2,50,48,15,SHADE)
 _curve(c,[-43,-1,-66,-4,-66,17,-41,15],INK,12.5)
 _curve(c,[-43,-1,-66,-4,-66,17,-41,15],TEAL,5.5)
 _curve(c,[43,-1,66,-4,66,17,41,15],INK,12.5)
 _curve(c,[43,-1,66,-4,66,17,41,15],TEAL,5.5)
 _poly(c,[-46,-4,-48,10,-45,26,-36,40,-22,48,0,50,22,48,36,40,45,26,48,10,46,-4],TEAL,INK,4.5)
 _poly(c,[18,12,34,6,45,-1,45,14,41,27,33,38,20,46,2,48,14,35],turq_dk)
 _curve(c,[-35,10,-35,23,-28,34,-19,40],turq_hi,6)
 _curve(c,[-41,24,-15,36,15,36,41,24],CREAM,4)
 _oval(c,0,-4,47,21,CREAM,INK,4.5)
 _oval(c,0,-3,40,15,stew,stew_dk,2.5)
 _oval(c,-25,-2,8,6,"ffd05d",stew_dk,2,-15)
 _oval(c,24,-4,10,8,"e84935",stew_dk,2,17)
 _oval(c,-5,4,8,4,CREAM)
 _oval(c,14,5,5,3,GOLD)
 _oval(c,-9,-9,13,7,LEAF,"264f3b",2.4,30)
 _oval(c,7,-11,12,7,leaf_hi,"264f3b",2.4,-39)
 _arc(c,0,-4,43,18,25,80,WHITE,2)
 _curve(c,[-18,-31,-30,-43,-7,-48,-16,-61],STEAM,5)
 _curve(c,[0,-35,14,-45,-10,-52,4,-69],STEAM,5)
 _curve(c,[18,-31,6,-40,28,-46,18,-60],STEAM,5)

static func _cards(c:Brush):
 var cream_shd="e7d6b5"
 var cherry_hi="f58f8a"
 var turq_hi="60c4b7"
 var gold_hi="fde099"
 var rule_red="e88d86"
 var rule_blue="9bc5c0"
 _oval(c,2,48,54,16,SHADE)
 _poly(c,[-56,-32,-48,-40,10,-55,19,-49,40,28,33,37,-26,52,-36,46],CORAL,INK,4.5)
 _line(c,[-44,-33,-25,-38],cherry_hi,4)
 _poly(c,[-16,-52,-7,-57,51,-44,58,-35,40,43,31,50,-27,37,-34,28],TEAL,INK,4.5)
 _line(c,[24,-43,44,-38],turq_hi,4)
 _poly(c,[-37,-38,-30,-45,30,-45,37,-38,37,42,30,49,-30,49,-37,42],CREAM,INK,4.5)
 _poly(c,[34,-38,34,41,28,46,-28,46,-24,42,26,42,30,38,30,-36],cream_shd)
 _line(c,[-31,-25,31,-25],rule_red,2.5)
 _line(c,[-28,32,18,32],rule_blue,2.2)
 _curve(c,[0,-18,-6,-4,-13,12,-20,26],INK,7.5)
 _curve(c,[0,-18,6,-4,13,12,20,26],INK,7.5)
 _curve(c,[-13,11,-4,9.5,4,9.5,13,11],INK,6.5)
 _oval(c,-23.5,-35.5,4.8,4.2,CORAL,"",0,25)
 _oval(c,-16.5,-35.5,4.8,4.2,CORAL,"",0,-25)
 _poly(c,[-27.5,-34,-20,-35,-12.5,-34,-20,-27],CORAL)
 _oval(c,-24.5,-36.5,1.8,1.3,WHITE)
 _oval(c,35,38,17,15,SHADE)
 _poly(c,[30,12,38,25,53,24,44,35,50,49,36,44,24,54,25,39,12,31,27,27],GOLD,INK,4)
 _poly(c,[31,19,35,28,44,28,37,34,30,31],gold_hi)

static func _bag(c:Brush):
 var kraft="d69c62"
 var kraft_mid="c28349"
 var kraft_light="e6b781"
 var bag_in="7a4626"
 var bread="d98b3a"
 var bread_hi="f8c46c"
 var leaf_dark="3b754f"
 var leaf_hi="8fd196"
 _oval(c,0,56,48,10,SHADE)
 _poly(c,[-41,-14,-34,-24,26,-24,42,-10,30,-10],bag_in,INK,4)
 _poly(c,[-26,-12,-42,-26,-46,-44,-32,-46,-18,-30,-14,-12],leaf_dark,INK,4)
 _poly(c,[-18,-12,-30,-36,-24,-64,-10,-58,-4,-34,-6,-12],LEAF,INK,4.5)
 _curve(c,[-14,-18,-18,-34,-20,-46,-21,-56],leaf_hi,3)
 _poly(c,[-6,-12,-8,-42,2,-52,8,-40,6,-12],leaf_hi,INK,4)
 _oval(c,22,-32,14,35,bread,INK,4.5,26)
 _curve(c,[14,-16,18,-32,25,-46,33,-56],bread_hi,3.8)
 _line(c,[24,-52,35,-45],CREAM,3.5)
 _line(c,[18,-40,30,-33],CREAM,3.5)
 _line(c,[12,-28,24,-21],CREAM,3.5)
 _oval(c,-20,-17,17.5,15.5,CORAL,INK,4.5)
 _arc(c,-21,-18,11,9.5,195,255,CREAM,3.2)
 _poly(c,[-26,-30,-20,-26,-14,-31,-18,-24,-23,-24],LEAF,INK,3)
 _poly(c,[-43,-14,-47,20,-44,50,-36,56,24,56,32,50,34,18,30,-14],kraft,INK,4.5)
 _poly(c,[-42,42,-36,54,23,54,31,48,32,22,20,44],kraft_mid)
 _poly(c,[30,-14,44,-10,48,20,45,46,32,50,34,18],CINNAMON,INK,4.5)
 _line(c,[39,-8,41,20,39,45],bag_in,3)
 _curve(c,[-38,2,-41,18,-40,32,-36,44],kraft_light,4)
 _line(c,[-43,0,32,0],CINNAMON,4)
 _poly(c,[-45,-14,32,-14,34,-3,-46,-3],kraft_light,INK,4)
 _oval(c,-7,25,19,18,CREAM,CINNAMON,2)
 _oval(c,-13,22,9,4.8,LEAF,"",0,38)
 _oval(c,-2,20,10,5,"296953","",0,-46)
 _line(c,[-7,23,-7,35],"296953",3)

static func _bike(c:Brush):
 var wicker="d99e5b"
 _oval(c,0,48,58,9,SHADE)
 for x in [-38,38]:
  _oval(c,x,22,24,24,"",INK,5.5)
  _oval(c,x,22,19,19,"",CREAM,3.5)
  _arc(c,x,22,28.5,28.5,205,335,INK,7)
  _arc(c,x,22,28.5,28.5,208,332,TEAL,3.5)
 _line(c,[-38,22,-6,24,-20,-14,-38,22],INK,8.5)
 _curve(c,[24,-8,14,20,2,24,-6,24],INK,8.5)
 _line(c,[38,22,21,-20],INK,8.5)
 _line(c,[-38,22,-6,24,-20,-14,-38,22],TEAL,4.2)
 _curve(c,[24,-8,14,20,2,24,-6,24],TEAL,4.2)
 _line(c,[38,22,21,-20],TEAL,4.2)
 _oval(c,-38,22,4.5,4.5,INK)
 _oval(c,38,22,4.5,4.5,INK)
 _oval(c,-6,24,7.5,7.5,CREAM,INK,3.5)
 _curve(c,[21,-20,20,-32,14,-34,4,-30],INK,4.5)
 _line(c,[11,-32,3,-29.5],CINNAMON,5.5)
 _line(c,[-20,-14,-24,-24],INK,4.5)
 _poly(c,[-40,-28,-36,-33,-14,-29,-11,-24,-28,-21,-39,-23],CINNAMON,INK,4)
 _curve(c,[-35,-29,-28,-30,-22,-29,-16,-27.5],GOLD,2.8)
 _curve(c,[42,-25,43,-33,45,-39,48,-45],LEAF,3.8)
 _oval(c,40,-35,6.5,3.8,LEAF,INK,2.8,30)
 _bloom(c,45,-46,12,CORAL,"a54538")
 _line(c,[21,-18,35,-18],INK,4)
 _poly(c,[28,-26,56,-26,52,-4,31,-4],wicker,INK,4)
 _line(c,[30,-18,54,-18],CINNAMON,2.8)
 _line(c,[31,-11,53,-11],CINNAMON,2.8)

static func _flowers(c:Brush):
 var kraft="d69c62"
 var kraft_dark="c28349"
 var kraft_light="e6b781"
 var kraft_hi="f3cfa0"
 var cherry_hi="f58c84"
 var coral="f27266"
 var leaf_dark="3b754f"
 _oval(c,0,62,32,8,SHADE)
 _poly(c,[-46,-14,-24,-58,26,-56,48,-12,12,30,-12,30],kraft_dark,INK,4.5)
 _poly(c,[-38,-14,-20,-50,22,-48,40,-12,10,24,-10,24],kraft_hi)
 _oval(c,2,-54,9,16,leaf_dark,INK,4,5)
 _oval(c,-40,-24,16,8,LEAF,INK,4,32)
 _oval(c,41,-22,16,8,LEAF,INK,4,-28)
 _poly(c,[-36,-46,-28,-56,-22,-45,-15,-57,-9,-45,-6,-32,-14,-21,-28,-22,-37,-34],CORAL,INK,4)
 _curve(c,[-31,-36,-29,-42,-27,-46,-25,-50],cherry_hi,3)
 _poly(c,[10,-44,16,-56,22,-45,30,-54,38,-42,37,-28,26,-18,14,-20,8,-32],GOLD,INK,4)
 _curve(c,[14,-34,16,-40,18,-45,20,-49],CREAM,3)
 _bloom(c,-26,-11,14,"ffa8b3","9d4448")
 _bloom(c,25,-11,14,"fa8068","9d4448")
 _bloom(c,0,-16,21,WHITE,INK)
 _poly(c,[-12,28,12,28,18,58,0,62,-18,58],kraft_dark,INK,4.5)
 _poly(c,[-40,-6,6,10,12,28,-12,28,-28,10],kraft,INK,4.5)
 _poly(c,[40,-4,28,12,12,28,-12,28,-14,12],kraft_light,INK,4.5)
 _curve(c,[31,2,22,10,14,17,6,22],kraft_hi,3.2)
 _poly(c,[-4,30,-14,44,-22,55,-12,53,-2,36],coral,INK,3.8)
 _poly(c,[4,30,16,44,24,53,14,55,2,36],coral,INK,3.8)
 _oval(c,-14,25,12,7.5,coral,INK,4,-18)
 _oval(c,14,25,12,7.5,coral,INK,4,18)
 _oval(c,0,27,6.5,6,CORAL,INK,4)

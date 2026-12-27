extends RefCounted

# Small ink studies on the field notes. Coordinates are relative to the
# centre of the paper circle, independent of the working 3D projection.
var center: Vector2
var k: float
var ink: Color
var paper: Color

func _pt(x, y):
 return center + Vector2(x, y) * k

func _shape(h, pairs, c):
 var p := PackedVector2Array()
 for i in range(0, pairs.size(), 2):
  p.append(_pt(pairs[i], pairs[i+1]))
 h.ui.draw_colored_polygon(p, c)

func _stroke(h, pairs, weight = 2.0):
 var p := PackedVector2Array()
 for i in range(0, pairs.size(), 2):
  p.append(_pt(pairs[i], pairs[i+1]))
 h.ui.draw_polyline(p, ink, k * weight, true)

func _dot(h, x, y, r, c):
 h.ui.draw_circle(_pt(x,y), r*k, c, true, -1, true)

func _bone(h, x, y, xx, yy, size = 2.0):
 _stroke(h,[x,y,xx,yy],size)
 _dot(h,x,y,size*.83,ink)
 _dot(h,xx,yy,size*.83,ink)

func draw(h, p:Vector2, scale:float, symbol:String, color:String, base:String):
 center=p
 k=scale
 ink=h.ink(color)
 paper=h.ink(base)
 match symbol:
  "Skull","Head":
   _shape(h,[-19,4, -12,-1, -8,-8, -2,-12, 9,-12, 14,-8, 16,-3, 14,4, 6,6, 4,9, -17,9],ink)
   _dot(h,5,-4,4,paper)
   _dot(h,-11,3,1.7,paper)
   _shape(h,[-17,6, 7,2, 3,5],paper)
  "Neck","Tail":
   var n=6 if symbol=="Tail" else 4
   for i in n:
    var x=(i-(n-1)*.5)*(34./n)
    var y=sin(i*1.15)*4
    var s=(1.-i*.13) if symbol=="Tail" else 1.16
    _dot(h,x,y,3.*s,ink)
    _shape(h,[x-2*s,y,x-2*s,y-6*s,x+s*2,y],ink)
    if i>0:_stroke(h,[x-34./n,y-2,x,y],2.4*s)
  "Ribs","Trunk":
   _stroke(h,[-16,-8, -7,-10, 4,-10, 17,-8],3)
   for i in 5:
    var x=i*6.-13
    var y=10.-absf(i-2)*2.
    _stroke(h,[x,-9, x-2,-5, x-2,1, x,y-3, x+4,y],2.7)
  "Hips":
   _shape(h,[-19,-10, -14,-13, -4,-10, -3,-8, 4,-8, 8,-12, 18,-11, 16,-2, 9,4, 5,11, -6,11, -8,4, -16,-1],ink)
   for side in [-1,1]:
    _dot(h,10*side,-5,3,paper)
    _dot(h,4*side,5,2,paper)
  "Limbs","Front legs","Hind legs":
   var sign_x=1 if symbol=="Hind legs" else -1
   var size=4. if sign_x==1 else 3.
   for x in [-6,6]:
    _bone(h,x,-13,x-sign_x*4,0,size)
    _bone(h,x-sign_x*4,0,x,11,size*.77)
    _stroke(h,[x,11,x-6,13],size)
  "Plates":
   for i in 3:
    var x=i*11-11
    var y=-10 if i!=1 else -16
    _shape(h,[x-3,9, x-5,-1, x+2,y, x+5,-3, x+3,8],ink)
   _stroke(h,[-16,12, 2,11, 16,12],2)
  "Horns":
   _shape(h,[-18,-16, -14,6, -8,10, -5,7],ink)
   _shape(h,[18,-16, 14,6, 8,10, 5,7],ink)
   _shape(h,[0,-2, 4,13, -4,13],ink)
  "brush":
   _bone(h,1,-2,13,-14,5)
   _shape(h,[-17,5,-5,-2,2,5,-5,16],ink)
   _stroke(h,[-6,-5,5,5],3.3)
  "tap":
   _bone(h,-12,13,5,-5,5)
   _shape(h,[-2,-16,16,2,10,8,-8,-10],ink)
   _stroke(h,[-16,-4,-11,-4],2)
   _stroke(h,[-13,-12,-10,-9],2)
  "pick":
   _stroke(h,[-15,11,-2,-11,3,-14,9,-14,13,-10,13,-6,10,-1,-10,15],3.6)
   _dot(h,-14,-3,3.2,ink)
  "spiral":
   for i in 22:
    var t=i*.42
    var r=1.5+t*1.55
    _stroke(h,[cos(t)*r,sin(t)*r,cos(t+.46)*(r+.7),sin(t+.46)*(r+.7)],2.5)
    if i>11:_stroke(h,[cos(t)*r,sin(t)*r,cos(t-.14)*(r+4),sin(t-.14)*(r+4)],1.6)
  "check":
   _stroke(h,[-13,-2,-4,8,14,-11],5)
  "left","right","undo":
   var side=1 if symbol=="right" else -1
   var start=2.25 if side==1 else PI+.13
   h.ui.draw_arc(p,12*k,start,start+(PI-.13)+.89,25,ink,3*k,true)
   _shape(h,[5*side,-3, 12*side,6, 19*side,-3],ink)
  "plus","minus":
   _stroke(h,[-13,0,13,0],3.5)
   if symbol=="plus":_stroke(h,[0,-13,0,13],3.5)

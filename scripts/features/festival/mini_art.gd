extends RefCounted

# Pre-bake the kerbs and lane dividers once per track selection.
var line=PackedVector2Array()
var shade=PackedVector2Array()
var rails=[]
var flags=[]
var meadow=[]
var turn_marks=[]

func pave(game):
 line.clear()
 shade.clear()
 rails.clear()
 flags.clear()
 meadow.clear()
 turn_marks.clear()
 for lane in [-1.5,-.5,.5,1.5]:
  var points=PackedVector2Array()
  for i in 281:
   var d=i*game.length/280.
   var p=game.route_at(d)
   points.append(p+game.heading(d).orthogonal()*lane*21.)
   if lane==-1.5:
    line.append(p)
    shade.append(p+Vector2(0,7))
  rails.append(points)
  if absf(lane)>1:
   for j in range(0,280,6):
    flags.append(points.slice(j,j+3))
 for i in 56:
  var d=game.length*i/56.
  if game.bend(d)>.48:turn_marks.append(game.route_at(d)+game.heading(d).orthogonal()*39.)
 var rng=RandomNumberGenerator.new()
 rng.seed=172+game.track
 for i in 175:
  var p=Vector2(rng.randf_range(29,616),rng.randf_range(60,378))
  if game.circuit.get_closest_point(p).distance_to(p)>57:
   meadow.append([p,rng.randf_range(.55,1.1),rng.randi_range(0,6)])
 meadow.sort_custom(func(a,b):return a[0].y<b[0].y)

func _tree(h,p,s,variant):
 var x=p.x
 var y=p.y
 h.oval(x+3*s,y+8*s,16*s,6*s,"35675e5a")
 h.line(x,y,x,y+10*s,"834e39",6*s)
 h.dot(x,y-5*s,14*s,"2f7767")
 h.dot(x-1*s,y-10*s,13*s,["449f76","6ab565","ee9b56"][variant])
 h.dot(x-4*s,y-14*s,8*s,["69c286","95d478","ffc76f"][variant])
 h.dot(x-7*s,y-16*s,3*s,"ffffff57")

func _garden(h,game):
 h.box(0,0,1000,450,["aadd94","95d9d1","94b4c2"][game.track])
 for i in range(-12,660,32):
  h.line(maxi(i,0),0,mini(i+60,660),450,"ffffff10",12)
 for item in meadow:
  var p=item[0]
  var s=item[1]
  if item[2]<3:_tree(h,p,s,item[2])
  elif item[2]==3:
   h.dot(p.x,p.y,5*s,"fffce1")
   h.dot(p.x,p.y,2.5*s,"f9b347")
  else:
   h.line(p.x,p.y,p.x+7*s,p.y-1,"ffffff50",3)
   h.line(p.x+4,p.y+3,p.x+8*s,p.y+2,"39737635",2)

func _track(h):
 h.ui.draw_polyline(shade,Color("42695581"),76,true)
 h.ui.draw_polyline(line,Color("254652"),75,true)
 h.ui.draw_polyline(line,Color("7895a0"),71,true)
 h.ui.draw_polyline(line,Color("53737d"),62,true)
 h.ui.draw_polyline(line,Color("415763"),21,true)
 for i in 4:h.ui.draw_polyline(rails[i],Color("ffefcd"),5 if i in [0,3] else 1.6,true)
 for stripe in flags:h.ui.draw_polyline(stripe,Color("ff745f"),5,true)
 for p in turn_marks:h.dot(p.x,p.y,3,"f14438")

func _starting_line(h,game):
 var pos=game.route_at(42.)
 var axis=game.heading(42.)
 var across=axis.orthogonal()
 for x in 3:
  for y in range(-5,5):
   var p=pos+x*6.3*axis+y*6.3*across
   h.poly([p,p+axis*6.35,p+axis*6.35+across*6.35,p+across*6.35],"fcf6dd" if (x+y)%2==0 else "233543")

func _shape(h,t,x,y,w,height,color):
 var a=t*Vector2(x,y)
 var b=t*Vector2(x+w,y)
 var c=t*Vector2(x+w,y+height)
 var d=t*Vector2(x,y+height)
 h.poly([a,b,c,d],color)

func car(h,p,angle,s,paint):
 var t=Transform2D(angle,Vector2(s,s),0.,p)
 var color=Color(paint)
 _shape(h,t,-15,-7,31,15,"203445")
 for x in [-13,5]:
  for y in [-10,6]:
   _shape(h,t,x,y,8,4,"142732")
   _shape(h,t,x+2,y,2,4,"728090")
 _shape(h,t,-16,-5,25,10,color)
 _shape(h,t,-9,-7,14,14,color.darkened(.17))
 for side in [-1,1]:
  h.poly([t*Vector2(-10,side*6),t*Vector2(4,side*7),t*Vector2(15,side*4),t*Vector2(6,side)],color.lightened(.18))
  _shape(h,t,10,side*3-1,4,2,"fff9ca")
  for x in [-16,16]:
   var roller=t*Vector2(x,side*8)
   h.dot(roller.x,roller.y,s*2.1,"223850")
   h.dot(roller.x,roller.y,s,"fdd14b")
 _shape(h,t,3,-3.5,12,7,color)
 _shape(h,t,-9,-1.2,24,2.4,"fff8d3")
 _shape(h,t,-8,-4,9,8,"283b50")
 _shape(h,t,-3,-3,5,6,"73cddd")
 _shape(h,t,-3,-3,5,2,"c7f8ff")
 _shape(h,t,-16,-8,3,16,color)
 _shape(h,t,-15,-5,1,10,"fff3cc")

func draw(h,game):
 _garden(h,game)
 _track(h)
 _starting_line(h,game)
 for i in [1,2,0]:
  var d=game.progress[i]+60.
  var axis=game.heading(d)
  var p=game.route_at(d)+axis.orthogonal()*[0.,21.,-21.][i]
  var angle=axis.angle()
  if i==0 and game.spin>0:
   var jump=sin(game.spin/.85*PI)
   angle+=game.spin*TAU*2./.85
   p+=axis.orthogonal()*44.*jump*clampf((p.y-35.)/75.,0.,1.)
  if i==0 and game.boost and game.spin<=0 and game.boost_wait<=0 and game.elapsed>0:
   var v=p-axis*19.
   h.poly([v-axis*(21.+6.*sin(h.time*26.)),v+axis.orthogonal()*5.,v-axis.orthogonal()*5.],"ff8b27")
   h.poly([v-axis*14.,v+axis.orthogonal()*3.,v-axis.orthogonal()*3.],"ffef94")
  h.oval(p.x,p.y+5,16,10,"1822305c")
  car(h,p,angle,.99,game.PAINT[(i+game.paints)%3])
  if i==0:
   var y=maxf(42.,p.y-29.+sin(h.time*6.)*2)
   h.poly([Vector2(p.x-9,y),Vector2(p.x+9,y),Vector2(p.x,y+10)],"ffbd4f")
   h.dot(p.x,y-9,12,"ffdb69")
   h.text("Me",p.x,y-10,15,"273549")
 h.box(647,0,355,450,"25495838")
 h.box(653,0,347,450,"dfefe1")

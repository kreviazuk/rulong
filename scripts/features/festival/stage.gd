extends RefCounted

# A round owns a copy of just its own JSON progress. All positions are in
# the 1000 x 450 playfield below the common toolbar, independent of DPI.
const LegacyEnglish=preload("res://scripts/features/legacy_english.gd")
const FONT=preload("res://assets/maple.ttf")
const FIELD=Rect2(0,0,1000,450)
var game
var data={}
var time=0.
var done=false
var score=0
var summary=""
var ui
var persist=Callable()
var styles={}
var colors={}

func begin(script,progress):
 data=progress.duplicate(true)
 time=0.
 done=false
 score=0
 summary=""
 game=script.new()
 game.start(self)

func step(dt):
 if done or game==null:return
 var delta=clampf(dt,0.,.05)
 time+=delta
 game.tick(self,delta)

func event(kind,p):
 if not done and game!=null:game.input(self,kind,p)

func save():
 if persist.is_valid():persist.call()

func finish(points,reason):
 if done:return
 done=true
 score=clampi(int(points),0,999999999)
 summary=str(reason)
 save()

func ink(c):
 if c is Color:return c
 if not colors.has(c):colors[c]=Color(c)
 return colors[c]

func box(x,y,w,height,color,radius=0):
 if w<=0 or height<=0:return
 var rect=Rect2(x,y,w,height)
 var shade=ink(color)
 if radius<=0:
  ui.draw_rect(rect,shade)
  return
 # Cap the cache, since games can also animate their colours.
 var key=[shade,int(radius)]
 if not styles.has(key):
  if styles.size()>256:styles.clear()
  var style=StyleBoxFlat.new()
  style.bg_color=shade
  style.set_corner_radius_all(int(radius))
  style.corner_detail=5
  styles[key]=style
 ui.draw_style_box(styles[key],rect)

func dot(x,y,radius,color):
 if radius>0:ui.draw_circle(Vector2(x,y),radius,ink(color),true,-1,true)

func oval(x,y,rx,ry,color):
 if rx<=0 or ry<=0:return
 var path=PackedVector2Array()
 var n=clampi(ceili(maxf(rx,ry)*.65),16,64)
 path.resize(n)
 for i in n:path[i]=Vector2(x,y)+Vector2.from_angle(i*TAU/n)*Vector2(rx,ry)
 ui.draw_colored_polygon(path,ink(color))

func line(x1,y1,x2,y2,color,width=2):
 ui.draw_line(Vector2(x1,y1),Vector2(x2,y2),ink(color),width,true)

func poly(points,color):
 if points.size()>=3:ui.draw_colored_polygon(PackedVector2Array(points),ink(color))

func in_quay():return false

func localized(value):
 if ui is Control and ui.has_meta("maple_language"):
  return ui.get_meta("maple_language").display(value,in_quay())
 return LegacyEnglish.display(value)

func text(value,x,y,size=18,color="183a43",width=900):
 var t=localized(value)
 var px=int(size)
 var w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 if w>width:
  px=maxi(10,floori(px*width/w))
  w=FONT.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
 var p=Vector2(x-w*.5,y+(FONT.get_ascent(px)-FONT.get_descent(px))*.5)
 ui.draw_string(FONT,p.round(),t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,ink(color))

func btn(x,y,w,height,label,bg="ffca52",fg="183a43",size=18):
 var r=mini(15,int(height*.4))
 box(x,y+3,w,height,"102d404d",r)
 box(x,y,w,height,bg,r)
 box(x+4,y+2,w-8,3,"ffffff33",1)
 text(label,x+w*.5,y+height*.5-1,size,fg,w-12)

extends RefCounted

# A single map, not a separate coordinate system for each neighbourhood.
const ROOT="screen/coast/"
const DEEP=Color("216564")
const WHITE=Color("fff9df")
var view=preload("res://scripts/features/atlas/camera.gd").new()
var directory=preload("res://scripts/features/atlas/directory.gd").new()
var gestures=preload("res://scripts/features/atlas/gestures.gd").new()
var terrain=preload("res://scripts/features/atlas/terrain.gd").new()
var markers=preload("res://scripts/features/atlas/markers.gd").new()
var panel=preload("res://scripts/features/atlas/panel.gd").new()
var list_rect=Rect2()
var rows=7
var area=""
var scroll=0.
var _language=false
var _visible={}
var _valid=false

func invalidate():
 _valid=false
 gestures.reset()
 _visible.clear()

func _layout(g,f,guide):
 if not _valid or g.language.chinese!=_language:
  directory.populate(g,f,guide)
  panel.refresh(g,guide)
  _valid=true
  _language=g.language.chinese
  if not directory.regions.has(area):area=""
 panel.layout(g,self)

func open(g,f,guide):
 invalidate()
 area=""
 _layout(g,f,guide)
 view.fit()

func first():
 return roundi(scroll/panel.ROW)

func scroll_by(amount):
 var count=directory.regions.get(area,[]).size()
 scroll=clampf(scroll+amount,0.,maxi(0,count-rows)*panel.ROW)

func moved():
 # The selected directory is still available while looking across a border.
 _visible.clear()

func focus_region(g,key):
 if key!="" and not directory.regions.has(key):return
 area=key
 scroll=0.
 gestures.reset()
 panel.layout(g,self)
 if key=="":view.fit()
 else:view.frame(directory.REGIONS[key][4])
 moved()
 g.focus=-1

func back(g):
 if area=="":return false
 focus_region(g,"")
 return true

func tap(g,id,_point):
 if id.begins_with(ROOT):g.activate(id)

func controls(g,f,op):
 var key=directory.region_for(op)
 if key!="":
  focus_region(g,key)
  return true
 if not op.begins_with("atlas_"):return false
 match op:
  "atlas_fit":focus_region(g,"")
  "atlas_locate":
   view.center=f.point
   view.scale=maxf(view.scale,4.6)
  "atlas_in","atlas_out":
   view.zoom_by(1.45 if op=="atlas_in" else 1./1.45,view.bounds.get_center())
  "atlas_prev","atlas_next":
   scroll_by((1 if op=="atlas_next" else -1)*rows*panel.ROW)
  "atlas_close":f.show(g,"walk")
 moved()
 g.focus=-1
 return true

func offered(op):
 if not directory.places.has(op):return false
 if _visible.has(op):return true
 # Also allow a directory selection in the same frame as focusing a region.
 return directory.places[op].area==area and directory.regions[area].find(op) in range(first(),first()+rows)

func _stories(g,guide):
 var hints={}
 var sun=g.venues.sun.destination(g) if g.venues.get("sun") else -1
 var clue=g.venues.dawn.destination(g) if g.venues.get("dawn") else -1
 var camp=g.venues.camp.Book.pending(g.s).get("site",-1) if g.venues.get("camp") else -1
 for pair in [[sun,"明信片","Postcards"],[clue,"神秘邻居","Mystery"],[camp,"露营","Camp"]]:
  var id=int(pair[0])
  if id<0 or id>=guide.NAMES.size():continue
  var title=pair[1] if g.language.chinese else pair[2]
  hints["route:"+str(id)]=title+" · "+g.language.display(guide.NAMES[id])
 return hints

func draw(g,f,guide):
 g.origin=Vector2.ZERO
 _layout(g,f,guide)
 var hints=_stories(g,guide)
 var map=view.bounds
 g.ui.draw_rect(map,Color("86cfce"))
 terrain.draw(g,f,guide,view)
 var reserved=[Rect2(g.margin-4,panel.HEIGHT,57,67),Rect2(g.margin-4,g.view.y-261,58,211),Rect2(g.margin-10,g.view.y-48,123,48)]
 markers.draw(g,f,guide,self,reserved,hints)
 panel.controls(g,self)
 panel.sidebar(g,f,self)
 panel.header(g,f,self,hints)
 _visible.clear()
 for hit in g.hitboxes:
  if hit[1].begins_with(ROOT):_visible[hit[1].trim_prefix(ROOT)]=true

# The camp itinerary cards use the same small landmark illustrations.
static func _peak(g,ctr,r):
 var top=ctr+Vector2(0,-r)
 var foot=ctr+Vector2(0,r*.71)
 var left=foot+Vector2(-r*1.2,0)
 var right=foot+Vector2(r*1.2,0)
 g.ui.draw_colored_polygon(PackedVector2Array([left,top,right]),Color("467b77"))
 g.ui.draw_colored_polygon(PackedVector2Array([top,foot+Vector2(-r*.24,0),right]),Color("285b65"))
 g.ui.draw_colored_polygon(PackedVector2Array([top,top.lerp(left,.47),ctr+Vector2(-.18,-.35)*r,ctr+Vector2(.02,-.08)*r,ctr+Vector2(.24,-.4)*r,top.lerp(right,.46)]),WHITE)

static func _icon(g,pos,index):
 var ctr=g.origin+pos
 g.ui.draw_circle(ctr,15.,Color("1b534e"),true,-1,true)
 g.ui.draw_circle(ctr,13.5,WHITE,true,-1,true)
 if index==21:
  var top=ctr+Vector2(0,-7)
  var base=ctr+Vector2(3,8)
  g.ui.draw_circle(ctr+Vector2(5,-5),4.,Color("f4b03e"),true,-1,true)
  g.ui.draw_colored_polygon(PackedVector2Array([ctr+Vector2(-11,6),top,base]),Color("e99434"))
  g.ui.draw_colored_polygon(PackedVector2Array([base,top,ctr+Vector2(11,5)]),Color("a15433"))
 elif index==20:
  _peak(g,ctr,9.1)
 elif index==19:
  var plane=PackedVector2Array()
  for p in [[0,-11],[2,-8],[2,-3],[10,2],[10,4],[2,2],[1,7],[4,9],[4,10],[-4,10],[-4,9],[-1,7],[-2,2],[-10,4],[-10,2],[-2,-3],[-2,-8]]:
   plane.append(ctr+Vector2(p[0],p[1]).rotated(.73))
  g.ui.draw_colored_polygon(plane,DEEP)
 elif index==18:
  for i in 4:
   var w=3.+i*.7
   g.ui.draw_rect(Rect2(ctr+Vector2(-w,-5.+3.4*i),Vector2(w*2.,3.4)),Color("dc6448") if i%2 else DEEP)
  g.ui.draw_circle(ctr+Vector2(0,-8),2.6,Color("f9a53c"),true,-1,true)
 elif index==16:
  g.ui.draw_line(ctr+Vector2(-4,8),ctr+Vector2(1,-5),DEEP,2.,true)
  g.ui.draw_arc(ctr+Vector2(0,2),6.,-2.9,-.02,18,Color("ef7552"),6.,true)
 else:
  g.ui.draw_line(ctr+Vector2(0,8),ctr,DEEP,2.5,true)
  for off in [Vector2(5,0),Vector2(-5,0),Vector2(0,-5)]:g.ui.draw_circle(ctr+off,5.,Color("519e65"),true,-1,true)

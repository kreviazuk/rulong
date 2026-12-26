extends RefCounted

# A walkable test double, with just a polygon and two bridge decks. Delegate
# the old streets, heights and materials to the live bay already on stage.
const Bay=preload("res://scripts/features/coast_bay.gd")
const GOALS=Bay.GOALS
const SPANS=Bay.SPANS

class Quay:
 const NAMES=["Ring Toss","Star Catch","Harbor Dash","Pin Break","Pier Hoops","Mole Meadow","Sky Wheel","Lantern Hall"]
 const GOALS=[Vector2(-63,29),Vector2(-44,29),Vector2(-29,29),Vector2(-63,44),Vector2(-44,44),Vector2(-29,44),Vector2(-54,44),Vector2(-36,36)]
 const SPANS=[[Vector2(-54,0),Vector2(-54,24),"Lantern Bridge"],[Vector2(-8,11),Vector2(-24,27),"Ribbon Pier"]]
 var polygons=[PackedVector2Array([Vector2(-72,21),Vector2(-24,21),Vector2(-20,25),Vector2(-20,48),Vector2(-26,53),Vector2(-66,53),Vector2(-72,47)])]
 var decks=[]

 func _init():
  for span in SPANS:
   var n=(span[1]-span[0]).normalized().orthogonal()*2.35
   decks.append(PackedVector2Array([span[0]+n,span[1]+n,span[1]-n,span[0]-n]))

 func nearby(p):
  for i in GOALS.size():
   if p.distance_squared_to(GOALS[i])<2.25:return i
  return -1

var quay=Quay.new()
var real
var highlands
var peninsula
var shores

func _init(bay):
 real=bay
 highlands=bay.highlands
 peninsula=bay.peninsula
 shores=bay.shores

static func install(f):
 var d=f.stage.district
 var original=d.bay
 d.bay=new(original)
 f.guide.bind_district(d)
 return original

static func restore(f,original):
 f.stage.district.bay=original
 f.guide.bind_district(f.stage.district)

func bend(x):
 return Bay.bend(x)

func label(p):
 for i in quay.decks.size():
  if Geometry2D.is_point_in_polygon(p,quay.decks[i]):return quay.SPANS[i][2]
 if Geometry2D.is_point_in_polygon(p,quay.polygons[0]):return "Lantern Quay"
 return real.label(p)

func contains(p):
 return real.contains(p) or Geometry2D.is_point_in_polygon(p,quay.polygons[0]) or Geometry2D.is_point_in_polygon(p,quay.decks[0]) or Geometry2D.is_point_in_polygon(p,quay.decks[1])

func open_grid(grid,step):
 real.open_grid(grid,step)
 for area in quay.polygons+quay.decks:
  var inset=Geometry2D.offset_polygon(area,-.32)[0]
  var bounds=Rect2(area[0],Vector2.ZERO)
  for p in area:bounds=bounds.expand(p)
  for x in range(ceili(bounds.position.x/step),floori(bounds.end.x/step)+1):
   for z in range(ceili(bounds.position.y/step),floori(bounds.end.y/step)+1):
    if Geometry2D.is_point_in_polygon(Vector2(x,z)*step,inset):grid.set_point_solid(Vector2i(x,z),false)

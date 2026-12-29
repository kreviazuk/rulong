extends RefCounted

# All places, including both piers, share the street's X/Z metre grid.
# View changes never move the character, street camera or route cursor.
const WORLD=Rect2(-195.,-239.,363.,297.)
const DETAIL=16.
var bounds=Rect2()
var center=WORLD.get_center()
var scale=1.
var minimum=1.

func layout(rect:Rect2):
 if bounds==rect:return
 var overview=bounds.size==Vector2.ZERO or is_equal_approx(scale,minimum) and center.is_equal_approx(WORLD.get_center())
 bounds=rect
 minimum=minf((bounds.size.x-118.)/WORLD.size.x,(bounds.size.y-39.)/WORLD.size.y)
 if overview:fit()
 else:
  scale=clampf(scale,minimum,DETAIL)
  _limit()

func screen(p:Vector2)->Vector2:
 return bounds.get_center()+(p-center)*scale

func world(p:Vector2)->Vector2:
 return center+(p-bounds.get_center())/scale

func fit():
 center=WORLD.get_center()
 scale=minimum

func frame(rect:Rect2):
 scale=clampf(minf((bounds.size.x-134.)/rect.size.x,(bounds.size.y-66.)/rect.size.y),minimum,DETAIL)
 center=rect.get_center()
 _limit()

func _limit():
 # Keep some real coastline in reach, even when pinching near its edges.
 var half=bounds.size*.5/scale
 center=center.clamp(WORLD.position-half*.22,WORLD.end+half*.22)

func pan(pixels:Vector2):
 center-=pixels/scale
 _limit()

func zoom_by(factor:float,anchor:Vector2):
 if not is_finite(factor) or factor<=0.:return
 var point=world(anchor)
 scale=clampf(scale*factor,minimum,DETAIL)
 center+=point-world(anchor)
 _limit()

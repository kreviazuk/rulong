extends RefCounted

# Drive the live directory. Tests must not depend on the set of labels
# that happen to fit on a particular phone, or skip pages by setting state.
const C="screen/coast/"
const Harbor=preload("res://scripts/features/harbor/directory.gd")

static func area_for(op):
 if op=="woods":return "forest"
 if op in ["rov_post","swim"]:return "shore"
 if op.begins_with("walk_to:"):
  return "pier" if op.trim_prefix("walk_to:") in Harbor.PIER else "shops"
 var id=int(op.trim_prefix("route:"))
 if id>=25:return "quay"
 if id in [20,21]:return "peak"
 if id in [16,17,18,19]:return "shore"
 return "town"

static func area_command(area):
 return {"pier":"harbor_map","quay":"quay_map"}.get(area,"area:"+area)

static func find(g,op,in_list=false):
 var atlas=g.venues.coast.guide.atlas
 for hit in g.hitboxes:
  if hit[1]==C+op and (not in_list or atlas.list_rect.has_point(hit[0].get_center())):
   return hit[0]
 return Rect2()

static func _draw(test):
 test.g.ui.queue_redraw()
 await test.process_frame
 RenderingServer.force_draw(false)

static func _touch(test,op,in_list=false):
 var g=test.g
 var rect=find(g,op,in_list)
 var p=rect.get_center()
 var ok=rect.has_area() and Rect2(Vector2.ZERO,g.view).encloses(rect) and g.get_hit(p)==C+op
 test.check(ok,"reachable atlas entry "+op)
 if not ok:return false
 for down in [true,false]:
  var e=InputEventScreenTouch.new()
  e.index=1
  e.position=p
  e.pressed=down
  g._input(e)
 return true

static func choose(test,target):
 var op="route:"+str(target) if target is int else target
 var area=area_for(op)
 var f=test.g.venues.coast
 var start=f.point
 await _draw(test)
 if f.guide.atlas.area!=area:
  if not _touch(test,area_command(area)):return false
  await _draw(test)
 for page in 8:
  if f.mode!="guide" or f.point!=start or f.guide.destination>=0 or f.guide.atlas.area!=area:
   test.check(false,"opening "+area+" should only move the map")
   return false
  if find(test.g,op,true).has_area():return _touch(test,op,true)
  if not find(test.g,"atlas_next").has_area() or not _touch(test,"atlas_next"):break
  await _draw(test)
 test.check(false,"missing directory entry "+op+" in "+area)
 return false

static func check_hits(test):
 var g=test.g
 var visible=Rect2(Vector2.ZERO,g.view)
 for i in g.hitboxes.size():
  var hit=g.hitboxes[i]
  var clear=visible.encloses(hit[0]) and g.get_hit(hit[0].get_center())==hit[1]
  for j in i:
   if hit[0].intersects(g.hitboxes[j][0]):
    printerr("Map overlap: ",hit," / ",g.hitboxes[j])
    clear=false
  test.check(clear,"unobstructed atlas control "+hit[1])

# The map pin and list row may both invoke the same destination. Count
# directory entries only, allowing the final page to share the previous tail.
static func directory(test,expected):
 var g=test.g
 var atlas=g.venues.coast.guide.atlas
 var seen=[]
 for page in 8:
  check_hits(test)
  var rows={}
  var unique=true
  for hit in g.hitboxes:
   if not atlas.list_rect.has_point(hit[0].get_center()):continue
   var op=hit[1].trim_prefix(C)
   if not (op.begins_with("route:") or op.begins_with("walk_to:") or op in ["woods","swim","rov_post"]):continue
   if rows.has(op):unique=false
   rows[op]=true
   if op not in seen:seen.append(op)
  test.check(not rows.is_empty() and unique,"unique visible list rows in "+atlas.area)
  if not find(g,"atlas_next").has_area() or seen.size()>=expected.size():break
  if not _touch(test,"atlas_next"):break
  await _draw(test)
  test.check(find(g,"atlas_prev").has_area(),"list can return to previous entries")
 seen.sort()
 expected.sort()
 test.check(seen==expected,"atlas "+atlas.area+" destinations "+str(seen))

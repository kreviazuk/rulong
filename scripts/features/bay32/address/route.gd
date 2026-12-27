extends RefCounted

# A story route in the existing Apartments district. The west bank leg
# belongs to CoastGuide so the actual traffic lights still control crossing.
# No new station, names, collision geometry or saved navigation state.
const APARTMENTS=1
const PREFIX="address:walk:"

static func start(g,f,row):
 if absf(f.point.x)<6.5:return false
 var guide=f.guide
 var story=PREFIX+str(row.id)
 if f.point.x<0.:
  guide.start(g,f,APARTMENTS,false,story)
  return guide.story==story and guide.crossing
 if not guide.grid:guide._build(f.stage)
 var origin=guide._nearest(f.point)
 var end=guide._nearest(row.target)
 for cell in [origin,end]:
  if not guide.grid.is_in_boundsv(cell) or guide.grid.is_point_solid(cell):return false
 var path=guide.grid.get_point_path(origin,end)
 if path.is_empty():return false
 path.append(row.target)
 guide.clear()
 guide.path=path
 guide.destination=APARTMENTS
 guide.story=story
 f.show(g,"walk")
 f._travel(g)
 f.stage.zoom=6.8
 f.stage.elevation=.31
 return true

static func frame(f,row,close):
 f.heading=0. if row.normal.z>0 else PI
 f.stage.orbit=f.heading+(-.53 if close else .16)
 f.stage.zoom=4.3 if close else 5.2
 if close:
  var toward=f.point-Vector2(row.pos.x,row.pos.z)
  f.heading=atan2(toward.x,toward.y)
 f.stage.elevation=.13
 f.guide.dismount=1.5

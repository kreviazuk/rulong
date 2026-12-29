extends RefCounted

# Only resume free movement. Temporary venues, lessons and rides retain the
# host's street anchor. Never replay an entry fee or an unfinished activity.
const KEY="coast_position"
const Roads=preload("res://scripts/features/coast_motor_roads.gd")

static func _triple(values):
 if not values is Array or values.size()!=3:return false
 for v in values:
  if not (v is int or v is float) or not is_finite(v) or absf(v)>1000.:return false
 return true

static func _lens(stage):
 return [wrapf(stage.orbit,-PI,PI),stage.elevation,stage.zoom]

static func _apply_lens(stage,lens,inside=false):
 if not _triple(lens):return
 stage.orbit=clampf(lens[0],-.64,.64) if inside else wrapf(lens[0],-PI,PI)
 stage.elevation=clampf(lens[1],.145 if inside else -.16,.94)
 stage.zoom=clampf(lens[2],3.55 if inside else 3.,8.7 if inside else 9.)

static func remember(g,f):
 if not f.loaded or not g.sim.local or not g.sim.is_solo() or g.sim.source=="blocked":return
 var street=[f.point.x,f.point.y,wrapf(f.heading,-PI,PI)]
 if not _triple(street):return
 # Never restore a session-only boat, dive, rider or swimmer in deep water.
 if is_instance_valid(f.stage) and f.stage.swim.wet(f.point):
  var bank=f.stage.swim.SHORE
  street=[bank.x,bank.y,0.]
 if is_instance_valid(f.stage) and f.stage.district.forest.riding and not f.stage.district.forest.contains(f.point):
  var at=f.stage.district.forest._last_safe
  street=[at.x,at.y,wrapf(f.heading,-PI,PI)]
 var data={"street":street}
 var lens=_lens(f.stage) if is_instance_valid(f.stage) else f.lens_state
 if f.pending_position!=null and _triple(f.pending_position.get("street")):
  data.street=f.pending_position.street
  lens=f.pending_position.get("lens")
 if _triple(lens):data.lens=lens
 if f.mode=="motor":data.driving=true
 var room=f.home.stage
 if f.mode=="home" and is_instance_valid(room) and not f.home.editor.trial and g.sim.housed():
  var at=room.spots[0]
  var pose=[at.x,at.y,wrapf(room.yaws[0],-PI,PI)]
  if _triple(pose):data.home=pose
  if not room.editing and _triple(_lens(room)):data.home_lens=_lens(room)
 # House and yard transactions temporarily save a candidate instead of g.s.
 var ext=g.sim.s.extensions
 if not ext.get(KEY) is Dictionary or ext[KEY]!=data:
  ext[KEY]=data
  g.sim.dirty=true

static func _safe(f,at,yaw,driving):
 var stage=f.stage
 if not stage.district.contains(at):return null
 if (driving or absf(at.x)<6.6) and Roads.road(at):
  # Resolve against today's traffic, after all street obstacles are attached.
  return Roads.sidewalk({"stage":stage,"point":at},yaw)
 if stage.can_stand(at,yaw):return at
 # A parked vehicle, new furniture or a bicycle axle may block the exact spot.
 for radius in [.35,.7,1.2,2.,3.]:
  for index in 12:
   var near=at+Vector2.from_angle(index*TAU/12.)*radius
   if absf(near.x)>=6.6 and stage.can_stand(near,yaw):return near
 return null

static func restore(g,f,data):
 if not _triple(data.get("street")):return
 var yaw=wrapf(data.street[2],-PI,PI)
 var at=_safe(f,Vector2(data.street[0],data.street[1]),yaw,is_same(data.get("driving"),true))
 if at==null:
  f.stage.traffic.offset=f.stage.family.companion_offset(f.heading)
  return
 f.point=at
 f.heading=yaw
 _apply_lens(f.stage,data.get("lens"))
 f.stage.update(0.,at,yaw,false,true)
 f.town.update(g,f,0.)

static func prepare(g,f):
 var data=g.sim.s.extensions.get(KEY)
 if not data is Dictionary:return
 # Build only the room we actually need. Check the outdoor anchor against
 # the real district when we first go outside, even if we save again at home.
 f.pending_position=data
 if not _triple(data.get("home")) or not g.sim.housed():return
 f.enter_home(g)
 var room=f.home.stage
 # If mounting a room fails, keep the validated outdoor anchor.
 if f.mode!="home" or not is_instance_valid(room):return
 var pos=Vector2(data.home[0],data.home[1])
 if f.home.nav.allowed(pos) and not f.home.nav.route(pos,f.home.editor.Layout.ENTRY).is_empty():
  room.spots[0]=pos
  room.yaws[0]=wrapf(data.home[2],-PI,PI)
 _apply_lens(room,data.get("home_lens"),true)
 room.update_room(0.,[0.,0.],false,true)

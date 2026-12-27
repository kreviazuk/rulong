extends RefCounted

# The host owns its calendar, previews, sky and single precipitation field.
# Only reversible tree materials and this sibling of CoastHorizon belong to us.
const Climate = preload("res://scripts/features/climate.gd")
const Profile = preload("rules/profile.gd")
const Canopy = preload("art/canopy.gd")
const Weather = preload("feedback/weather.gd")
enum Source { CALENDAR, SEASONS, LIGHTING }
const LIGHT_MINUTES = [780, 1050, 1230]
const PREVIEW_MINUTES_PER_SECOND = 2.0

var _root: Node3D
var _game: WeakRef
var _art = Canopy.new()
var _weather = Weather.new()
var _state: Dictionary = {}
var _source := Source.CALENDAR
var _day := -1
var _clock := 0.0
var _preview_age := -1.0
var _paused := false
var _reduced := false

func attach(g, f) -> void:
 if is_instance_valid(_root) and _root.get_parent() == f.stage:
  tick(g, f, 0.0)
  return
 release()
 if not is_instance_valid(f.stage):
  return
 _game = weakref(g)
 _root = Node3D.new()
 _root.name = "BaySeasons"
 f.stage.add_child(_root)
 _art.attach(_root, f.stage)
 _weather.attach(_root, f.stage)
 tick(g, f, 0.0)

func set_reduced_motion(enabled: bool) -> void:
 _reduced = enabled

func suspend() -> void:
 _paused = true

func resume() -> void:
 _paused = false

func tick(g, f, dt: float) -> void:
 if not is_instance_valid(_root):
  return
 var stage = f.stage
 if not is_instance_valid(stage) or _root.get_parent() != stage:
  release()
  return
 if _paused or not _root.is_inside_tree() or _root.get_tree().paused:
  return
 if stage.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED:
  return
 dt = maxf(0.0, dt)
 if not _reduced:
  _clock += dt
 _sample(g, f, dt)
 _art.tick(stage, _state, _clock)
 _weather.tick(stage, _state, _clock)

static func _hour(minutes: int) -> int:
 if minutes < 360 or minutes >= 1170:
  return 2
 return 1 if minutes >= 1020 or minutes < 405 else 0

# Use the street's own lighting pass. Climate previews also have a period
# (unlike the live Coast.sync_light clock). Never change g.s or either selector.
func _season_light(stage, minutes: int, sky: String, season: int, outage: bool) -> void:
 stage.weather_light(2 if outage else _hour(minutes), sky, season, outage)
 stage.district.night_lights(stage, minutes)
 stage.horizon.set_time(minutes)
 # A period override after Stage.update resets lamp visibility. Reapply
 # its distance gate immediately so a night preview keeps the terrace lit.
 if stage.hours > 0 and stage.lamp_clock <= 0.0 and not outage:
  var radius: float = [13.0, 22.0, 42.0][stage.quality]
  for pair in stage.lights:
   var lamp = pair[0]
   lamp.visible = lamp.position.distance_squared_to(stage.cam.position) < radius * radius

func _sample(g, f, dt: float) -> void:
 var stage = f.stage
 var day := int(g.s.day)
 var season := int(g.sky.current_season(g.s))
 var minutes := int(g.sky.current_time(g.s))
 var sky: String = g.sky.weather(g.s)
 var source := Source.CALENDAR
 var outage: bool = stage.blackout
 if f.preview >= 0:
  # The coast's Daytime, Sunset and Rainy night override the calendar sky.
  source = Source.LIGHTING
  minutes = LIGHT_MINUTES[f.preview]
  sky = "Light rain" if f.preview == 2 else "Clear"
  outage = false
 elif g.sky.preview or _source == Source.SEASONS:
  if g.sky.preview:
   source = Source.SEASONS
  outage = g.sim.is_solo() and f.bulletin.News.blackout(g.s)
  _season_light(stage, minutes, sky, season, outage)

 # A live rain front comes from Forecast.changes, even after a time skip.
 # For a frozen preview only a wet-to-dry toggle in the same view counts.
 var same_view: bool = source == _source and not _state.is_empty() and \
  season == _state.season and minutes == _state.minutes
 if source != Source.SEASONS or not same_view:
  _preview_age = -1.0
 elif sky != _state.weather:
  _preview_age = 0.0 if _state.weather == "Light rain" else -1.0
 elif _preview_age >= 0.0:
  _preview_age = minf(180.0, _preview_age + dt * PREVIEW_MINUTES_PER_SECOND)
 if same_view and day == _day and sky == _state.weather and outage == _state.blackout \
  and stage.quality == _state.quality and _reduced == _state.reduced_motion \
  and (_preview_age < 0.0 or _preview_age == _state.age):
  return
 _source = source
 _day = day
 _state = Profile.derive(day, minutes, season, sky, source != Source.CALENDAR,
  outage, stage.quality, "Light rain" if _preview_age >= 0.0 else "", _preview_age)
 _state.reduced_motion = _reduced

func stats() -> Dictionary:
 var active := is_instance_valid(_root)
 return {"attached": active, "clock": _clock, "state": _state.duplicate(),
  "art": _art.stats() if active else {}, "feedback": _weather.stats() if active else {}}

func release() -> void:
 if _game == null:
  return
 var g = _game.get_ref()
 var stage = _root.get_parent() if is_instance_valid(_root) else null
 if _source == Source.SEASONS and is_instance_valid(stage) and is_instance_valid(g):
  var f = g.venues.coast
  if f.stage == stage and f.preview < 0:
   var minutes := int(g.s.time)
   _season_light(stage, minutes, Climate.at_time(g.s.day, minutes),
    Climate.season(g.s.day), g.sim.is_solo() and f.bulletin.News.blackout(g.s))
 _weather.release()
 _art.release()
 if is_instance_valid(_root):
  _root.free()
 _root = null
 _game = null
 _state = {}
 _clock = 0.0
 _day = -1
 _preview_age = -1.0
 _source = Source.CALENDAR
 _paused = false
